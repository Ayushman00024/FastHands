import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:geolocator/geolocator.dart';

class ItemDetailScreen extends StatefulWidget {
  final String docId;
  final Map<String, dynamic> data;

  const ItemDetailScreen({
    super.key,
    required this.docId,
    required this.data,
  });

  @override
  State<ItemDetailScreen> createState() => _ItemDetailScreenState();
}

class _ItemDetailScreenState extends State<ItemDetailScreen> {
  bool _isInterested = false;
  bool _loadingInterest = false;
  double? _distanceKm;

  final Map<String, Color> _conditionColors = {
    'New': const Color(0xFF0F6E56),
    'Good': const Color(0xFF185FA5),
    'Fair': const Color(0xFFF5A623),
    'Worn': const Color(0xFFAAAAAA),
  };

  @override
  void initState() {
    super.initState();
    _checkIfInterested();
    _calculateDistance();
    _incrementViews();
  }

  Future<void> _incrementViews() async {
    await FirebaseFirestore.instance
        .collection('items')
        .doc(widget.docId)
        .update({'views': FieldValue.increment(1)});
  }

  Future<void> _checkIfInterested() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final doc = await FirebaseFirestore.instance
        .collection('items')
        .doc(widget.docId)
        .collection('interested')
        .doc(user.uid)
        .get();

    if (mounted) setState(() => _isInterested = doc.exists);
  }

  Future<void> _calculateDistance() async {
    final loc = widget.data['location'];
    if (loc == null) return;

    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return;

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) return;

      final pos = await Geolocator.getCurrentPosition();
      final dist = Geolocator.distanceBetween(
        pos.latitude,
        pos.longitude,
        (loc['lat'] as num).toDouble(),
        (loc['lng'] as num).toDouble(),
      );

      if (mounted) {
        setState(() => _distanceKm = dist / 1000);
      }
    } catch (_) {}
  }

  Future<void> _toggleInterest() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      _showSnack('Please sign in to show interest');
      return;
    }

    if (user.uid == widget.data['userId']) {
      _showSnack('This is your own listing');
      return;
    }

    setState(() => _loadingInterest = true);

    final intRef = FirebaseFirestore.instance
        .collection('items')
        .doc(widget.docId)
        .collection('interested')
        .doc(user.uid);

    final itemRef =
    FirebaseFirestore.instance.collection('items').doc(widget.docId);

    if (_isInterested) {
      await intRef.delete();
      await itemRef.update({'interestedCount': FieldValue.increment(-1)});
    } else {
      await intRef.set({'userId': user.uid, 'at': Timestamp.now()});
      await itemRef.update({'interestedCount': FieldValue.increment(1)});
    }

    if (mounted) {
      setState(() {
        _isInterested = !_isInterested;
        _loadingInterest = false;
      });
    }

    _showSnack(_isInterested ? '🙋 Marked as interested!' : 'Removed interest');
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: GoogleFonts.dmSans(fontSize: 13)),
        backgroundColor: const Color(0xFF0A0A0A),
        behavior: SnackBarBehavior.floating,
        shape:
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        margin: const EdgeInsets.all(16),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final condition = data['condition'] ?? 'Good';
    final condColor = _conditionColors[condition] ?? const Color(0xFFAAAAAA);
    final price = data['price'];
    final isReserved = data['isReserved'] == true;
    final isSold = data['isSold'] == true;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F1EC),
      body: CustomScrollView(
        slivers: [
          // ── App bar / Hero ──
          SliverAppBar(
            expandedHeight: 240,
            pinned: true,
            backgroundColor: const Color(0xFF0A0A0A),
            leading: GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                margin: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.arrow_back_ios_new_rounded,
                  color: Colors.white,
                  size: 16,
                ),
              ),
            ),
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                color: const Color(0xFF0A0A0A),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Text(
                      _categoryEmoji(data['category']),
                      style: const TextStyle(fontSize: 80),
                    ),
                    if (isSold)
                      Container(
                        color: Colors.black.withOpacity(0.6),
                        child: Center(
                          child: Text(
                            'SOLD',
                            style: GoogleFonts.sora(
                              color: Colors.white,
                              fontSize: 28,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 4,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Title + Price ──
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          data['title'] ?? '',
                          style: GoogleFonts.sora(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF1A1A1A),
                            height: 1.25,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        '₹${price is double ? price.toStringAsFixed(price.truncateToDouble() == price ? 0 : 2) : price}',
                        style: GoogleFonts.sora(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF0F6E56),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 10),

                  // ── Badges ──
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      _badge(label: condition, color: condColor),
                      _badge(
                        label: data['category'] ?? '',
                        color: const Color(0xFF185FA5),
                      ),
                      if ((data['courseCode'] ?? '').toString().isNotEmpty)
                        _badge(
                          label: data['courseCode'],
                          color: const Color(0xFF7B2FBE),
                        ),
                      if (isReserved)
                        _badge(
                            label: 'Reserved',
                            color: const Color(0xFFF5A623)),
                      if (isSold)
                        _badge(
                            label: 'Sold', color: const Color(0xFFCC2E2E)),
                    ],
                  ),

                  const SizedBox(height: 20),

                  // ── Description ──
                  _sectionLabel("About this item"),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border:
                      Border.all(color: Colors.black.withOpacity(0.06)),
                    ),
                    child: Text(
                      data['description'] ?? '',
                      style: GoogleFonts.dmSans(
                        fontSize: 14,
                        color: const Color(0xFF444444),
                        height: 1.6,
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // ── Seller info ──
                  _sectionLabel("Seller"),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border:
                      Border.all(color: Colors.black.withOpacity(0.06)),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            color: const Color(0xFFF4F1EC),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.black.withOpacity(0.08),
                            ),
                          ),
                          child: (data['sellerPhoto'] ?? '')
                              .toString()
                              .isNotEmpty
                              ? ClipOval(
                            child: Image.network(
                              data['sellerPhoto'],
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => const Icon(
                                  Icons.person_rounded,
                                  color: Color(0xFFAAAAAA)),
                            ),
                          )
                              : const Icon(Icons.person_rounded,
                              color: Color(0xFFAAAAAA)),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                data['sellerName'] ?? 'Seller',
                                style: GoogleFonts.sora(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: const Color(0xFF1A1A1A),
                                ),
                              ),
                              if ((data['sellerCollege'] ?? '')
                                  .toString()
                                  .isNotEmpty)
                                Text(
                                  data['sellerCollege'],
                                  style: GoogleFonts.dmSans(
                                    fontSize: 12,
                                    color: const Color(0xFFAAAAAA),
                                  ),
                                ),
                              if ((data['sellerCity'] ?? '')
                                  .toString()
                                  .isNotEmpty)
                                Text(
                                  data['sellerCity'],
                                  style: GoogleFonts.dmSans(
                                    fontSize: 12,
                                    color: const Color(0xFFAAAAAA),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // ── Stats row ──
                  Row(
                    children: [
                      _statCard(
                        icon: Icons.visibility_outlined,
                        value: '${data['views'] ?? 0}',
                        label: 'views',
                        color: const Color(0xFF185FA5),
                      ),
                      const SizedBox(width: 10),
                      _statCard(
                        icon: Icons.people_outline_rounded,
                        value: '${data['interestedCount'] ?? 0}',
                        label: 'interested',
                        color: const Color(0xFF7B2FBE),
                      ),
                      const SizedBox(width: 10),
                      if (_distanceKm != null)
                        _statCard(
                          icon: Icons.near_me_outlined,
                          value: _distanceKm! < 1
                              ? '${(_distanceKm! * 1000).toStringAsFixed(0)}m'
                              : '${_distanceKm!.toStringAsFixed(1)}km',
                          label: 'away',
                          color: const Color(0xFF0F6E56),
                        ),
                    ],
                  ),

                  const SizedBox(height: 28),

                  // ── Action buttons ──
                  if (!isSold) ...[
                    _verificationNotice(),
                    const SizedBox(height: 14),
                    _interestButton(),
                  ] else
                    _soldBanner(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Verification notice ───────────────────────────────────────────────────

  Widget _verificationNotice() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF8EC),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFF5A623).withOpacity(0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.verified_user_outlined,
                  size: 14, color: Color(0xFFF5A623)),
              const SizedBox(width: 6),
              Text(
                'HOW TO BUY SAFELY',
                style: GoogleFonts.dmSans(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFFF5A623),
                  letterSpacing: 1.0,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _verificationStep(
            icon: Icons.phone_outlined,
            color: const Color(0xFF185FA5),
            title: 'Contact on the number provided',
            subtitle:
            'The seller\'s phone number is shared in chat — reach out directly to connect.',
          ),
          _verificationStep(
            icon: Icons.videocam_outlined,
            color: const Color(0xFF7B2FBE),
            title: 'Verify via photos or video call',
            subtitle:
            'Ask for additional photos or hop on a quick video call to inspect the item before committing.',
          ),
          _verificationStep(
            icon: Icons.handshake_outlined,
            color: const Color(0xFF0F6E56),
            title: 'Confirm delivery details',
            subtitle:
            'Agree on pickup location, timing, and delivery terms once you\'re fully satisfied.',
          ),
          _verificationStep(
            icon: Icons.currency_rupee_rounded,
            color: const Color(0xFFCC2E2E),
            title: 'Pay only after confirming',
            subtitle:
            'Never pay in advance. Complete payment only after verifying the item in person or on call.',
            isLast: true,
          ),
        ],
      ),
    );
  }

  Widget _verificationStep({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    bool isLast = false,
  }) {
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: color.withOpacity(0.10),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(icon, size: 16, color: color),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.sora(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF1A1A1A),
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: GoogleFonts.dmSans(
                    fontSize: 11,
                    color: const Color(0xFF888888),
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Helpers ───────────────────────────────────────────────────────────────

  Widget _badge({required String label, required Color color}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Text(
        label,
        style: GoogleFonts.dmSans(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }

  Widget _statCard({
    required IconData icon,
    required String value,
    required String label,
    required Color color,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.black.withOpacity(0.06)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 18),
            const SizedBox(height: 4),
            Text(
              value,
              style: GoogleFonts.sora(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF1A1A1A),
              ),
            ),
            Text(
              label,
              style: GoogleFonts.dmSans(
                fontSize: 10,
                color: const Color(0xFFAAAAAA),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _interestButton() {
    return GestureDetector(
      onTap: _loadingInterest ? null : _toggleInterest,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: _isInterested
              ? const Color(0xFFF4F1EC)
              : const Color(0xFFF5A623),
          borderRadius: BorderRadius.circular(14),
          border: _isInterested
              ? Border.all(
              color: Colors.black.withOpacity(0.12), width: 1.5)
              : null,
        ),
        child: Center(
          child: _loadingInterest
              ? const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              color: Color(0xFF1A1A1A),
            ),
          )
              : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                _isInterested
                    ? Icons.check_circle_rounded
                    : Icons.favorite_border_rounded,
                color: const Color(0xFF1A1A1A),
                size: 18,
              ),
              const SizedBox(width: 8),
              Text(
                _isInterested
                    ? "Marked as interested"
                    : "I'm interested",
                style: GoogleFonts.sora(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF1A1A1A),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _soldBanner() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        color: const Color(0xFFCC2E2E).withOpacity(0.1),
        borderRadius: BorderRadius.circular(14),
        border:
        Border.all(color: const Color(0xFFCC2E2E).withOpacity(0.3)),
      ),
      child: Center(
        child: Text(
          'This item has been sold',
          style: GoogleFonts.sora(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: const Color(0xFFCC2E2E),
          ),
        ),
      ),
    );
  }

  Widget _sectionLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(left: 2),
      child: Text(
        text.toUpperCase(),
        style: GoogleFonts.dmSans(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: const Color(0xFFAAAAAA),
          letterSpacing: 1.0,
        ),
      ),
    );
  }

  String _categoryEmoji(String? category) {
    switch (category) {
      case 'Notes':
        return '📄';
      case 'Books':
        return '📚';
      case 'Gadgets':
        return '📱';
      case 'Hostel':
        return '🏠';
      default:
        return '📦';
    }
  }
}