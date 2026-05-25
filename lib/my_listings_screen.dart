import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart';

class MyListingsScreen extends StatelessWidget {
  const MyListingsScreen({super.key});

  // ── Category emoji map ──
  String _categoryEmoji(String cat) {
    const map = {
      'Notes': '📄',
      'Books': '📚',
      'Gadgets': '📱',
      'Hostel': '🏠',
      'Other': '📦',
    };
    return map[cat] ?? '📦';
  }

  // ── Condition color map ──
  Color _conditionColor(String cond) {
    const map = {
      'New': Color(0xFF0F6E56),
      'Good': Color(0xFF185FA5),
      'Fair': Color(0xFFF5A623),
      'Worn': Color(0xFFAAAAAA),
    };
    return map[cond] ?? const Color(0xFFAAAAAA);
  }

  Future<void> _deleteListing(BuildContext context, String docId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Delete listing?',
          style: GoogleFonts.sora(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF1A1A1A),
          ),
        ),
        content: Text(
          'This action cannot be undone. The listing will be permanently removed.',
          style: GoogleFonts.dmSans(
            fontSize: 13,
            color: const Color(0xFF888888),
            height: 1.5,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              'Cancel',
              style: GoogleFonts.dmSans(
                color: const Color(0xFF888888),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              'Delete',
              style: GoogleFonts.dmSans(
                color: Colors.red,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await FirebaseFirestore.instance.collection('items').doc(docId).delete();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '🗑️ Listing deleted',
              style: GoogleFonts.dmSans(fontSize: 13),
            ),
            backgroundColor: const Color(0xFF0A0A0A),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10)),
            margin: const EdgeInsets.all(16),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F1EC),
      body: CustomScrollView(
        slivers: [
          // ── Hero header ──
          SliverToBoxAdapter(child: _buildHero(context)),

          if (uid == null)
            SliverFillRemaining(
              child: Center(
                child: Text(
                  'Please sign in to view your listings.',
                  style: GoogleFonts.dmSans(color: const Color(0xFF888888)),
                ),
              ),
            )
          else
            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('items')
                  .where('userId', isEqualTo: uid)
                  .orderBy('createdAt', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return SliverFillRemaining(
                    child: Center(
                      child: const CircularProgressIndicator(
                        color: Color(0xFFF5A623),
                        strokeWidth: 2.5,
                      ),
                    ),
                  );
                }

                final docs = snapshot.data?.docs ?? [];

                if (docs.isEmpty) {
                  return SliverFillRemaining(
                    child: _buildEmptyState(),
                  );
                }

                return SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 18, 16, 32),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                          (context, index) {
                        final doc = docs[index];
                        final data = doc.data() as Map<String, dynamic>;
                        return _ListingCard(
                          docId: doc.id,
                          data: data,
                          categoryEmoji: _categoryEmoji(
                              data['category'] ?? 'Other'),
                          conditionColor: _conditionColor(
                              data['condition'] ?? 'Good'),
                          onDelete: () =>
                              _deleteListing(context, doc.id),
                        );
                      },
                      childCount: docs.length,
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _buildHero(BuildContext context) {
    return Container(
      color: const Color(0xFF0A0A0A),
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 56, 20, 36),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Back button row
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.arrow_back_ios_new_rounded,
                          color: Colors.white38, size: 14),
                      const SizedBox(width: 6),
                      Text(
                        'Profile',
                        style: GoogleFonts.dmSans(
                          color: Colors.white38,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                // Badge
                Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF5A623).withOpacity(0.15),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: const Color(0xFFF5A623).withOpacity(0.35),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: const BoxDecoration(
                          color: Color(0xFFF5A623),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'MY LISTINGS',
                        style: GoogleFonts.dmSans(
                          color: const Color(0xFFF5A623),
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Your active listings',
                  style: GoogleFonts.sora(
                    color: Colors.white,
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Manage, track and delete your posts.',
                  style: GoogleFonts.dmSans(
                    color: Colors.white.withOpacity(0.45),
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: ClipPath(
              clipper: _WaveClipper(),
              child: Container(height: 28, color: const Color(0xFFF4F1EC)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: const Color(0xFFF5A623).withOpacity(0.12),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Center(
              child: Text('📦', style: TextStyle(fontSize: 32)),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'No listings yet',
            style: GoogleFonts.sora(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF1A1A1A),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Items you post will appear here.',
            style: GoogleFonts.dmSans(
              fontSize: 13,
              color: const Color(0xFFAAAAAA),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Listing Card ──
class _ListingCard extends StatelessWidget {
  final String docId;
  final Map<String, dynamic> data;
  final String categoryEmoji;
  final Color conditionColor;
  final VoidCallback onDelete;

  const _ListingCard({
    required this.docId,
    required this.data,
    required this.categoryEmoji,
    required this.conditionColor,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final title = data['title'] ?? 'Untitled';
    final price = data['price'];
    final category = data['category'] ?? 'Other';
    final condition = data['condition'] ?? '—';
    final status = data['isSold'] == true ? 'Sold' : 'Available';
    final address = data['address'] ?? '';
    final createdAt = data['createdAt'] as Timestamp?;
    final dateStr = createdAt != null
        ? _formatDate(createdAt.toDate())
        : '—';

    final statusColor =
    status == 'Sold' ? Colors.red : const Color(0xFF0F6E56);
    final statusBg = status == 'Sold'
        ? Colors.red.withOpacity(0.08)
        : const Color(0xFF0F6E56).withOpacity(0.08);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.black.withOpacity(0.06)),
      ),
      child: Column(
        children: [
          // ── Top row: emoji + title + price + delete ──
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 10, 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Category emoji box
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF4F1EC),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Center(
                    child: Text(categoryEmoji,
                        style: const TextStyle(fontSize: 20)),
                  ),
                ),
                const SizedBox(width: 12),
                // Title + price
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: GoogleFonts.sora(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF1A1A1A),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        price != null ? '₹${price.toStringAsFixed(0)}' : '—',
                        style: GoogleFonts.dmSans(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFFF5A623),
                        ),
                      ),
                    ],
                  ),
                ),
                // Delete button
                GestureDetector(
                  onTap: onDelete,
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.red.withOpacity(0.07),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.delete_outline_rounded,
                        color: Colors.red, size: 18),
                  ),
                ),
              ],
            ),
          ),

          // ── Divider ──
          Divider(height: 1, thickness: 1, color: Colors.black.withOpacity(0.05)),

          // ── Bottom info row ──
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
            child: Column(
              children: [
                Row(
                  children: [
                    // Category chip
                    _Chip(
                      label: category,
                      color: const Color(0xFF185FA5),
                      bgColor: const Color(0xFFE6F0FB),
                    ),
                    const SizedBox(width: 6),
                    // Condition chip
                    _Chip(
                      label: condition,
                      color: conditionColor,
                      bgColor: conditionColor.withOpacity(0.08),
                    ),
                    const Spacer(),
                    // Status badge
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: statusBg,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 5,
                            height: 5,
                            decoration: BoxDecoration(
                              color: statusColor,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 5),
                          Text(
                            status,
                            style: GoogleFonts.dmSans(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: statusColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    // Address
                    if (address.isNotEmpty) ...[
                      const Icon(Icons.location_on_outlined,
                          size: 12, color: Color(0xFFAAAAAA)),
                      const SizedBox(width: 3),
                      Expanded(
                        child: Text(
                          address,
                          style: GoogleFonts.dmSans(
                            fontSize: 11,
                            color: const Color(0xFFAAAAAA),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ] else
                      const Spacer(),
                    // Date
                    const Icon(Icons.calendar_today_outlined,
                        size: 11, color: Color(0xFFCCCCCC)),
                    const SizedBox(width: 3),
                    Text(
                      dateStr,
                      style: GoogleFonts.dmSans(
                        fontSize: 11,
                        color: const Color(0xFFBBBBBB),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime dt) {
    final months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${dt.day} ${months[dt.month - 1]} ${dt.year}';
  }
}

// ── Small chip widget ──
class _Chip extends StatelessWidget {
  final String label;
  final Color color;
  final Color bgColor;

  const _Chip({
    required this.label,
    required this.color,
    required this.bgColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(6),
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
}

// ── Wave clipper (same as SellItemScreen) ──
class _WaveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    path.lineTo(0, size.height);
    path.lineTo(size.width, size.height);
    path.lineTo(size.width, size.height * 0.35);
    path.cubicTo(
      size.width * 0.75, 0,
      size.width * 0.5, size.height * 0.85,
      size.width * 0.25, size.height * 0.42,
    );
    path.cubicTo(
      size.width * 0.1, size.height * 0.1,
      0, size.height * 0.55,
      0, size.height,
    );
    return path;
  }

  @override
  bool shouldReclip(_WaveClipper oldClipper) => false;
}