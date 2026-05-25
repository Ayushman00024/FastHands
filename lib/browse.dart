import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'item_detail_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';

class BrowseScreen extends StatefulWidget {
  const BrowseScreen({super.key});

  @override
  State<BrowseScreen> createState() => _BrowseScreenState();
}

class _BrowseScreenState extends State<BrowseScreen> {
  String _selectedCategory = 'All';
  String _searchQuery = '';
  final _searchController = TextEditingController();

  final List<Map<String, String>> _categories = [
    {'label': 'All', 'emoji': '🔍'},
    {'label': 'Notes', 'emoji': '📄'},
    {'label': 'Books', 'emoji': '📚'},
    {'label': 'Gadgets', 'emoji': '📱'},
    {'label': 'Hostel', 'emoji': '🏠'},
    {'label': 'Other', 'emoji': '📦'},
  ];

  final Map<String, Color> _conditionColors = {
    'New': const Color(0xFF0F6E56),
    'Good': const Color(0xFF185FA5),
    'Fair': const Color(0xFFF5A623),
    'Worn': const Color(0xFFAAAAAA),
  };

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // Returns the raw collection stream — ALL filtering done client-side
  // to avoid any Firestore composite index requirements.
  Stream<QuerySnapshot> _buildStream() {
    return FirebaseFirestore.instance
        .collection('items')
        .snapshots();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F1EC),
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(child: _buildHero()),
          SliverToBoxAdapter(child: _buildSearchBar()),
          SliverToBoxAdapter(child: _buildCategoryFilter()),
          _buildItemGrid(),
        ],
      ),
    );
  }

  void _showLoginPrompt(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => Container(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 40),
        decoration: const BoxDecoration(
          color: Color(0xFFF4F1EC),
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle
            Container(
              width: 36, height: 4,
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.12),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 24),
            Container(
              width: 56, height: 56,
              decoration: BoxDecoration(
                color: const Color(0xFFF5A623).withOpacity(0.12),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.lock_outline_rounded,
                  color: Color(0xFFF5A623), size: 26),
            ),
            const SizedBox(height: 16),
            Text(
              "Sign in to view details",
              style: GoogleFonts.sora(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF1A1A1A),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              "Create a free account to contact sellers,\nmark interest, and more.",
              textAlign: TextAlign.center,
              style: GoogleFonts.dmSans(
                fontSize: 13,
                color: const Color(0xFFAAAAAA),
                height: 1.5,
              ),
            ),
            const SizedBox(height: 28),
            // Sign in button
            GestureDetector(
              onTap: () {
                Navigator.pop(context); // close sheet
                Navigator.pushNamed(context, '/login');
              },
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 16),
                decoration: BoxDecoration(
                  color: const Color(0xFFF5A623),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Center(
                  child: Text(
                    "Sign in",
                    style: GoogleFonts.sora(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF1A1A1A),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            // Continue browsing
            GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                  color: Colors.transparent,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: Colors.black.withOpacity(0.1),
                    width: 1.5,
                  ),
                ),
                child: Center(
                  child: Text(
                    "Continue browsing",
                    style: GoogleFonts.dmSans(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF555555),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHero() {
    return Container(
      color: const Color(0xFF0A0A0A),
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 54, 20, 36),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 5),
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
                            "CAMPUS MARKET",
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
                    // Live badge
                    StreamBuilder<QuerySnapshot>(
                      stream: FirebaseFirestore.instance
                          .collection('items')
                          .snapshots(),
                      builder: (context, snap) {
                        final count = snap.data?.docs
                            .where((d) => (d.data() as Map)['isSold'] != true)
                            .length ?? 0;
                        return Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.07),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            "$count live",
                            style: GoogleFonts.dmSans(
                              color: Colors.white.withOpacity(0.55),
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  "Browse items",
                  style: GoogleFonts.sora(
                    color: Colors.white,
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  "From students, for students.",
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

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.black.withOpacity(0.07)),
        ),
        child: Row(
          children: [
            const SizedBox(width: 12),
            Icon(Icons.search_rounded,
                color: Colors.black.withOpacity(0.3), size: 18),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: _searchController,
                onChanged: (val) => setState(() => _searchQuery = val.toLowerCase()),
                style: GoogleFonts.dmSans(
                  fontSize: 14,
                  color: const Color(0xFF1A1A1A),
                ),
                decoration: InputDecoration(
                  hintText: "Search items, books, gadgets…",
                  hintStyle: GoogleFonts.dmSans(
                    color: const Color(0xFFBBBBBB),
                    fontSize: 14,
                  ),
                  border: InputBorder.none,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
            if (_searchQuery.isNotEmpty)
              GestureDetector(
                onTap: () {
                  _searchController.clear();
                  setState(() => _searchQuery = '');
                },
                child: Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: Icon(Icons.close_rounded,
                      color: Colors.black.withOpacity(0.3), size: 16),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryFilter() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 0, 14),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: _categories.map((cat) {
            final isActive = _selectedCategory == cat['label'];
            return GestureDetector(
              onTap: () => setState(() => _selectedCategory = cat['label']!),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                margin: const EdgeInsets.only(right: 8),
                padding: const EdgeInsets.symmetric(
                    vertical: 8, horizontal: 14),
                decoration: BoxDecoration(
                  color: isActive ? const Color(0xFF0A0A0A) : Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: isActive
                        ? const Color(0xFF0A0A0A)
                        : Colors.black.withOpacity(0.07),
                    width: 1.5,
                  ),
                ),
                child: Row(
                  children: [
                    Text(cat['emoji']!,
                        style: const TextStyle(fontSize: 13)),
                    const SizedBox(width: 5),
                    Text(
                      cat['label']!,
                      style: GoogleFonts.dmSans(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: isActive
                            ? const Color(0xFFF5A623)
                            : const Color(0xFF555555),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildItemGrid() {
    return StreamBuilder<QuerySnapshot>(
      stream: _buildStream(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SliverFillRemaining(
            child: Center(
              child: CircularProgressIndicator(
                color: Color(0xFFF5A623),
                strokeWidth: 2,
              ),
            ),
          );
        }

        if (snapshot.hasError) {
          // Print to console so you can see the real Firestore error
          debugPrint('BrowseScreen Firestore error: \${snapshot.error}');
          return SliverFillRemaining(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('⚠️', style: TextStyle(fontSize: 36)),
                    const SizedBox(height: 12),
                    Text(
                      "Couldn't load listings",
                      style: GoogleFonts.sora(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF1A1A1A),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      "Check your connection and try again",
                      textAlign: TextAlign.center,
                      style: GoogleFonts.dmSans(
                        fontSize: 12,
                        color: const Color(0xFFAAAAAA),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        // All filtering client-side — no indexes needed
        final allDocs = List<QueryDocumentSnapshot>.from(snapshot.data?.docs ?? []);

        // Sort newest first
        allDocs.sort((a, b) {
          final aData = a.data() as Map<String, dynamic>;
          final bData = b.data() as Map<String, dynamic>;
          final aTime = (aData['createdAt'] as Timestamp?)?.millisecondsSinceEpoch ?? 0;
          final bTime = (bData['createdAt'] as Timestamp?)?.millisecondsSinceEpoch ?? 0;
          return bTime.compareTo(aTime);
        });

        final docs = allDocs.where((doc) {
          final data = doc.data() as Map<String, dynamic>;

          // Exclude sold items (treat missing field as not sold)
          if (data['isSold'] == true) return false;

          // Category filter
          if (_selectedCategory != 'All' && data['category'] != _selectedCategory) return false;

          // Search filter
          if (_searchQuery.isNotEmpty) {
            final title = (data['title'] ?? '').toString().toLowerCase();
            final desc = (data['description'] ?? '').toString().toLowerCase();
            final code = (data['courseCode'] ?? '').toString().toLowerCase();
            if (!title.contains(_searchQuery) &&
                !desc.contains(_searchQuery) &&
                !code.contains(_searchQuery)) return false;
          }

          return true;
        }).toList();

        if (docs.isEmpty) {
          return SliverFillRemaining(
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text("📭", style: const TextStyle(fontSize: 40)),
                  const SizedBox(height: 12),
                  Text(
                    "No listings found",
                    style: GoogleFonts.sora(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF1A1A1A),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    "Try a different category or search",
                    style: GoogleFonts.dmSans(
                      fontSize: 13,
                      color: const Color(0xFFAAAAAA),
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        return SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
          sliver: SliverGrid(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 0.78,
            ),
            delegate: SliverChildBuilderDelegate(
                  (context, i) {
                final data = docs[i].data() as Map<String, dynamic>;
                final docId = docs[i].id;
                return GestureDetector(
                  onTap: () {
                    final user = FirebaseAuth.instance.currentUser;
                    if (user == null) {
                      _showLoginPrompt(context);
                    } else {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ItemDetailScreen(
                            docId: docId,
                            data: data,
                          ),
                        ),
                      );
                    }
                  },
                  child: _ItemCard(data: data, conditionColors: _conditionColors),
                );
              },
              childCount: docs.length,
            ),
          ),
        );
      },
    );
  }
}

// ── Item Card ──────────────────────────────────────────────────────────────────

class _ItemCard extends StatelessWidget {
  final Map<String, dynamic> data;
  final Map<String, Color> conditionColors;

  const _ItemCard({required this.data, required this.conditionColors});

  @override
  Widget build(BuildContext context) {
    final title = data['title'] ?? '';
    final price = data['price'];
    final condition = data['condition'] ?? '';
    final category = data['category'] ?? '';
    final sellerName = data['sellerName'] ?? '';
    final sellerCollege = data['sellerCollege'] ?? '';
    final conditionColor =
        conditionColors[condition] ?? const Color(0xFFAAAAAA);

    final categoryEmojis = {
      'Notes': '📄',
      'Books': '📚',
      'Gadgets': '📱',
      'Hostel': '🏠',
      'Other': '📦',
    };

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.black.withOpacity(0.06)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Top: emoji placeholder + condition badge ──
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF4F1EC),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Center(
                    child: Text(
                      categoryEmojis[category] ?? '📦',
                      style: const TextStyle(fontSize: 22),
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(
                    color: conditionColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    condition,
                    style: GoogleFonts.dmSans(
                      fontSize: 9,
                      fontWeight: FontWeight.w600,
                      color: conditionColor,
                      letterSpacing: 0.3,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 10),

            // ── Title ──
            Text(
              title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.sora(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF1A1A1A),
                height: 1.3,
              ),
            ),

            const Spacer(),

            // ── Price ──
            Text(
              price != null ? "₹${price.toStringAsFixed(0)}" : "—",
              style: GoogleFonts.sora(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF0A0A0A),
              ),
            ),

            const SizedBox(height: 6),

            // ── Seller info ──
            Row(
              children: [
                Icon(Icons.person_outline_rounded,
                    size: 11, color: const Color(0xFFAAAAAA)),
                const SizedBox(width: 3),
                Expanded(
                  child: Text(
                    sellerCollege.isNotEmpty
                        ? sellerCollege
                        : sellerName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.dmSans(
                      fontSize: 10,
                      color: const Color(0xFFAAAAAA),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ── Wave Clipper ───────────────────────────────────────────────────────────────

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
