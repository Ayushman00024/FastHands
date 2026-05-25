import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

// ─────────────────────────────────────────
// MODELS
// ─────────────────────────────────────────

enum MessageType { text, contactRequest, contactShared, contactDeclined, system }

enum ContactRequestStatus { none, pending, shared, declined }

class ChatMessage {
  final String id;
  final String senderId;
  final String text;
  final MessageType type;
  final DateTime timestamp;
  final bool isMe;

  ChatMessage({
    required this.id,
    required this.senderId,
    required this.text,
    required this.type,
    required this.timestamp,
    required this.isMe,
  });

  factory ChatMessage.fromFirestore(DocumentSnapshot doc, String currentUserId) {
    final data = doc.data() as Map<String, dynamic>;
    return ChatMessage(
      id: doc.id,
      senderId: data['senderId'] ?? '',
      text: data['text'] ?? '',
      type: MessageType.values.firstWhere(
            (e) => e.name == (data['type'] ?? 'text'),
        orElse: () => MessageType.text,
      ),
      timestamp: (data['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
      isMe: data['senderId'] == currentUserId,
    );
  }
}

// ─────────────────────────────────────────
// PHONE NUMBER MASK UTIL
// ─────────────────────────────────────────

class PhoneMask {
  static final _phoneRegex = RegExp(
    r'(\+91[\-\s]?)?[6-9]\d{9}',
  );

  static String mask(String text) {
    return text.replaceAllMapped(_phoneRegex, (_) {
      return '[Please use the Request Contact button]';
    });
  }

  static bool containsPhone(String text) => _phoneRegex.hasMatch(text);
}

// ─────────────────────────────────────────
// FIRESTORE SERVICE
// ─────────────────────────────────────────

class ChatService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String get currentUserId => _auth.currentUser!.uid;

  static String buildChatId(String userId1, String userId2, String itemId) {
    final sorted = [userId1, userId2]..sort();
    return '${sorted[0]}_${sorted[1]}_$itemId';
  }

  Stream<List<ChatMessage>> messagesStream(String chatId) {
    return _db
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .orderBy('timestamp', descending: false)
        .snapshots()
        .map((snap) => snap.docs
        .map((doc) => ChatMessage.fromFirestore(doc, currentUserId))
        .toList());
  }

  Future<void> sendText(String chatId, String text) async {
    final masked = PhoneMask.mask(text.trim());
    if (masked.isEmpty) return;
    await _sendMessage(chatId, masked, MessageType.text);
  }

  Future<void> sendContactRequest(String chatId) async {
    final existing = await _db
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .where('type', isEqualTo: MessageType.contactRequest.name)
        .where('status', isEqualTo: ContactRequestStatus.pending.name)
        .limit(1)
        .get();

    if (existing.docs.isNotEmpty) return;

    await _db
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .add({
      'senderId': currentUserId,
      'text': 'Requested your contact number',
      'type': MessageType.contactRequest.name,
      'status': ContactRequestStatus.pending.name,
      'timestamp': FieldValue.serverTimestamp(),
    });

    await _updateChatMeta(chatId, 'Requested contact number');
  }

  Future<void> acceptContactRequest(
      String chatId, String messageId, String phoneNumber) async {
    final batch = _db.batch();

    final reqRef = _db
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .doc(messageId);
    batch.update(reqRef, {'status': ContactRequestStatus.shared.name});

    final msgRef = _db
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .doc();
    batch.set(msgRef, {
      'senderId': currentUserId,
      'text': phoneNumber,
      'type': MessageType.contactShared.name,
      'timestamp': FieldValue.serverTimestamp(),
    });

    await batch.commit();
    await _updateChatMeta(chatId, 'Shared contact number');
  }

  Future<void> declineContactRequest(String chatId, String messageId) async {
    await _db
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .doc(messageId)
        .update({'status': ContactRequestStatus.declined.name});

    await _sendMessage(chatId, 'Contact request declined', MessageType.contactDeclined);
  }

  Future<void> _sendMessage(String chatId, String text, MessageType type) async {
    await _db
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .add({
      'senderId': currentUserId,
      'text': text,
      'type': type.name,
      'timestamp': FieldValue.serverTimestamp(),
    });
    await _updateChatMeta(chatId, text);
  }

  Future<void> _updateChatMeta(String chatId, String lastMessage) async {
    await _db.collection('chats').doc(chatId).set({
      'lastMessage': lastMessage,
      'lastMessageAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }
}

// ─────────────────────────────────────────
// MAIN CHAT SCREEN
// ─────────────────────────────────────────

class ChatSection extends StatefulWidget {
  final String chatId;
  final String otherUserId;
  final String otherUserName;
  final String itemTitle;
  final int itemPrice;
  final bool isSeller;
  final String sellerPhone;

  const ChatSection({
    super.key,
    required this.chatId,
    required this.otherUserId,
    required this.otherUserName,
    required this.itemTitle,
    required this.itemPrice,
    required this.isSeller,
    required this.sellerPhone,
  });

  @override
  State<ChatSection> createState() => _ChatSectionState();
}

class _ChatSectionState extends State<ChatSection> {
  final ChatService _chatService = ChatService();
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  String? _selectedQuickReply;
  bool _showQuickReplies = true;

  // ── UPDATED quick replies list ──────────
  final List<String> _quickReplies = [
    'Is it still available?',
    'Can I get your contact no. for further details on WhatsApp?', // ← NEW
    'Can you do ₹500 less?',
    'Any scratches or damage?',
    'What\'s the battery health?',
    'Can we meet today?',
    'I\'ll take it. How do I pay?',
    'Can you share more photos?',
  ];

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _sendMessage() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;

    if (PhoneMask.containsPhone(text)) {
      _showPhoneWarningSnackbar();
    }

    _controller.clear();
    await _chatService.sendText(widget.chatId, text);
    _scrollToBottom();
  }

  Future<void> _sendQuickReply(String text) async {
    setState(() => _showQuickReplies = false);
    await _chatService.sendText(widget.chatId, text);
    _scrollToBottom();
  }

  Future<void> _sendContactRequest() async {
    await _chatService.sendContactRequest(widget.chatId);
    _scrollToBottom();
  }

  void _showPhoneWarningSnackbar() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Phone numbers are hidden. Use "Request Contact" button.'),
        backgroundColor: Colors.orange.shade700,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void _showAcceptDialog(String messageId) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _AcceptContactSheet(
        phoneNumber: widget.sellerPhone,
        onAccept: () async {
          Navigator.pop(context);
          await _chatService.acceptContactRequest(
              widget.chatId, messageId, widget.sellerPhone);
        },
        onDecline: () async {
          Navigator.pop(context);
          await _chatService.declineContactRequest(widget.chatId, messageId);
        },
      ),
    );
  }

  // ── Build ──────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: _buildAppBar(),
      body: Column(
        children: [
          _buildItemBanner(),
          Expanded(child: _buildMessageList()),
          if (_showQuickReplies && !widget.isSeller) _buildQuickReplies(),
          if (!widget.isSeller) _buildContactRequestButton(),
          _buildInputBar(),
        ],
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: Colors.white,
      elevation: 0.5,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back, color: Colors.black87),
        onPressed: () => Navigator.pop(context),
      ),
      title: Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: const Color(0xFFCECBF6),
            child: Text(
              widget.otherUserName.isNotEmpty
                  ? widget.otherUserName[0].toUpperCase()
                  : '?',
              style: const TextStyle(
                color: Color(0xFF3C3489),
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.otherUserName,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                ),
                Text(
                  widget.isSeller ? 'Buyer' : 'Seller',
                  style: const TextStyle(
                    fontSize: 11,
                    color: Colors.grey,
                    fontWeight: FontWeight.normal,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.more_vert, color: Colors.black54),
          onPressed: () {},
        ),
      ],
    );
  }

  Widget _buildItemBanner() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          const Icon(Icons.inventory_2_outlined, size: 18, color: Color(0xFF534AB7)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              widget.itemTitle,
              style: const TextStyle(fontSize: 13, color: Colors.black87),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '₹${widget.itemPrice.toStringAsFixed(0)}',
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: Color(0xFF534AB7),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageList() {
    return StreamBuilder<List<ChatMessage>>(
      stream: _chatService.messagesStream(widget.chatId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return _buildEmptyState();
        }

        final messages = snapshot.data!;
        _scrollToBottom();

        return ListView.builder(
          controller: _scrollController,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          itemCount: messages.length,
          itemBuilder: (_, i) {
            final msg = messages[i];
            final showDate = i == 0 ||
                !_isSameDay(messages[i - 1].timestamp, msg.timestamp);

            return Column(
              children: [
                if (showDate) _buildDateDivider(msg.timestamp),
                _buildMessageBubble(msg),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.chat_bubble_outline, size: 48, color: Colors.grey.shade300),
          const SizedBox(height: 12),
          Text(
            'Start the conversation!',
            style: TextStyle(color: Colors.grey.shade500, fontSize: 14),
          ),
          const SizedBox(height: 4),
          Text(
            'Ask about the item or make an offer.',
            style: TextStyle(color: Colors.grey.shade400, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildDateDivider(DateTime date) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          const Expanded(child: Divider()),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Text(
              _formatDate(date),
              style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
            ),
          ),
          const Expanded(child: Divider()),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(ChatMessage msg) {
    switch (msg.type) {
      case MessageType.contactRequest:
        return _buildContactRequestBubble(msg);
      case MessageType.contactShared:
        return _buildContactSharedBubble(msg);
      case MessageType.contactDeclined:
        return _buildSystemBubble('Contact request was declined');
      case MessageType.system:
        return _buildSystemBubble(msg.text);
      default:
        return _buildTextBubble(msg);
    }
  }

  Widget _buildTextBubble(ChatMessage msg) {
    return Align(
      alignment: msg.isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 6),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.72,
        ),
        child: Column(
          crossAxisAlignment:
          msg.isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: msg.isMe ? const Color(0xFF534AB7) : Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(16),
                  topRight: const Radius.circular(16),
                  bottomLeft: Radius.circular(msg.isMe ? 16 : 4),
                  bottomRight: Radius.circular(msg.isMe ? 4 : 16),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 4,
                    offset: const Offset(0, 1),
                  ),
                ],
              ),
              child: Text(
                msg.text,
                style: TextStyle(
                  fontSize: 14,
                  color: msg.isMe ? Colors.white : Colors.black87,
                  height: 1.4,
                ),
              ),
            ),
            const SizedBox(height: 3),
            Text(
              _formatTime(msg.timestamp),
              style: TextStyle(fontSize: 10, color: Colors.grey.shade500),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContactRequestBubble(ChatMessage msg) {
    final isPending = true;

    return Align(
      alignment: msg.isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 6),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.78,
        ),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: const Color(0xFFAFA9EC), width: 1),
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 4,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEEEDFE),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.phone_outlined,
                      size: 18, color: Color(0xFF534AB7)),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Contact number request',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                          color: Colors.black87,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Wants to discuss further',
                        style: TextStyle(fontSize: 11, color: Colors.grey),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (widget.isSeller && isPending) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => _showAcceptDialog(msg.id),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF0F6E56),
                        side: const BorderSide(color: Color(0xFF5DCAA5)),
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: const Text('Share', style: TextStyle(fontSize: 13)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () =>
                          _chatService.declineContactRequest(widget.chatId, msg.id),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red.shade400,
                        side: BorderSide(color: Colors.red.shade200),
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: const Text('Decline', style: TextStyle(fontSize: 13)),
                    ),
                  ),
                ],
              ),
            ],
            if (!widget.isSeller && isPending) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFFAEEDA),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Text(
                  'Waiting for seller to respond',
                  style: TextStyle(fontSize: 11, color: Color(0xFF854F0B)),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildContactSharedBubble(ChatMessage msg) {
    return Align(
      alignment: msg.isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 6),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFFE1F5EE),
          border: Border.all(color: const Color(0xFF5DCAA5), width: 0.5),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.phone, size: 18, color: Color(0xFF0F6E56)),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Contact number shared',
                  style: TextStyle(
                    fontSize: 11,
                    color: Color(0xFF0F6E56),
                  ),
                ),
                const SizedBox(height: 2),
                GestureDetector(
                  onTap: () {
                    Clipboard.setData(ClipboardData(text: msg.text));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Number copied!')),
                    );
                  },
                  child: Text(
                    msg.text,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF085041),
                      letterSpacing: 1,
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                const Text(
                  'Tap to copy',
                  style: TextStyle(fontSize: 10, color: Color(0xFF0F6E56)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSystemBubble(String text) {
    return Center(
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(
          color: Colors.grey.shade200,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          text,
          style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
        ),
      ),
    );
  }

  Widget _buildQuickReplies() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 6, left: 2),
            child: Text(
              'Quick replies',
              style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: _quickReplies
                  .map((reply) => Padding(
                padding: const EdgeInsets.only(right: 8),
                child: GestureDetector(
                  onTap: () => _sendQuickReply(reply),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 7),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border.all(
                          color: const Color(0xFFAFA9EC), width: 0.8),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      reply,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF534AB7),
                      ),
                    ),
                  ),
                ),
              ))
                  .toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContactRequestButton() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 6),
      child: SizedBox(
        width: double.infinity,
        child: OutlinedButton.icon(
          onPressed: _sendContactRequest,
          icon: const Icon(Icons.phone_outlined, size: 16),
          label: const Text('Request Contact Number'),
          style: OutlinedButton.styleFrom(
            foregroundColor: const Color(0xFF534AB7),
            side: const BorderSide(color: Color(0xFFAFA9EC)),
            padding: const EdgeInsets.symmetric(vertical: 10),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
          ),
        ),
      ),
    );
  }

  Widget _buildInputBar() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      child: Row(
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFFF5F5F5),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: TextField(
                controller: _controller,
                onSubmitted: (_) => _sendMessage(),
                decoration: const InputDecoration(
                  hintText: 'Type a message...',
                  hintStyle: TextStyle(fontSize: 14, color: Colors.grey),
                  contentPadding:
                  EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  border: InputBorder.none,
                ),
                style: const TextStyle(fontSize: 14),
                maxLines: 4,
                minLines: 1,
              ),
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: _sendMessage,
            child: Container(
              width: 42,
              height: 42,
              decoration: const BoxDecoration(
                color: Color(0xFF534AB7),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.send_rounded, color: Colors.white, size: 18),
            ),
          ),
        ],
      ),
    );
  }

  // ── Helpers ────────────────────────────

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  String _formatDate(DateTime d) {
    final now = DateTime.now();
    if (_isSameDay(d, now)) return 'Today';
    if (_isSameDay(d, now.subtract(const Duration(days: 1)))) return 'Yesterday';
    return '${d.day}/${d.month}/${d.year}';
  }

  String _formatTime(DateTime d) {
    final h = d.hour.toString().padLeft(2, '0');
    final m = d.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }
}

// ─────────────────────────────────────────
// ACCEPT CONTACT BOTTOM SHEET
// ─────────────────────────────────────────

class _AcceptContactSheet extends StatelessWidget {
  final String phoneNumber;
  final VoidCallback onAccept;
  final VoidCallback onDecline;

  const _AcceptContactSheet({
    required this.phoneNumber,
    required this.onAccept,
    required this.onDecline,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.only(bottom: 20),
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const Icon(Icons.phone_outlined, size: 36, color: Color(0xFF534AB7)),
          const SizedBox(height: 12),
          const Text(
            'Share your contact number?',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          Text(
            'The buyer will see your number:\n$phoneNumber',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: Colors.grey.shade600, height: 1.5),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: onAccept,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF534AB7),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text('Yes, share number'),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: TextButton(
              onPressed: onDecline,
              child: Text(
                'Decline',
                style: TextStyle(color: Colors.grey.shade600),
              ),
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────
// USAGE EXAMPLE
// ─────────────────────────────────────────
//
// final chatId = ChatService.buildChatId(buyerId, sellerId, itemId);
//
// Navigator.push(context, MaterialPageRoute(
//   builder: (_) => ChatSection(
//     chatId: chatId,
//     otherUserId: sellerId,
//     otherUserName: 'Rahul Kumar',
//     itemTitle: 'iPhone 13 Pro 256GB',
//     itemPrice: 32000,
//     isSeller: false,
//     sellerPhone: '',   // empty for buyer
//   ),
// ));
//
// ─────────────────────────────────────────
// FIRESTORE RULES (paste in Firebase Console)
// ─────────────────────────────────────────
//
// rules_version = '2';
// service cloud.firestore {
//   match /databases/{database}/documents {
//     match /chats/{chatId} {
//       allow read, write: if request.auth != null
//         && chatId.matches(request.auth.uid + '.*|.*' + request.auth.uid + '.*');
//
//       match /messages/{messageId} {
//         allow read: if request.auth != null;
//         allow create: if request.auth != null
//           && request.resource.data.senderId == request.auth.uid;
//         allow update: if request.auth != null;
//       }
//     }
//   }
// }
//
// ─────────────────────────────────────────
// pubspec.yaml dependencies needed:
// ─────────────────────────────────────────
//
// dependencies:
//   flutter:
//     sdk: flutter
//   firebase_core: ^3.0.0
//   firebase_auth: ^5.0.0
//   cloud_firestore: ^5.0.0
