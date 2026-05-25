import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_fonts/google_fonts.dart';

class SellItemScreen extends StatefulWidget {
  const SellItemScreen({super.key});

  @override
  State<SellItemScreen> createState() => _SellItemScreenState();
}

class _SellItemScreenState extends State<SellItemScreen> {
  final _titleController = TextEditingController();
  final _priceController = TextEditingController();
  final _descController = TextEditingController();
  final _conditionController = TextEditingController();
  final _courseCodeController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();

  String category = 'Notes';
  String condition = 'Good';
  bool isLoading = false;
  double? lat;
  double? lng;

  final List<Map<String, String>> _categories = [
    {'label': 'Notes', 'emoji': '📄'},
    {'label': 'Books', 'emoji': '📚'},
    {'label': 'Gadgets', 'emoji': '📱'},
    {'label': 'Hostel', 'emoji': '🏠'},
    {'label': 'Other', 'emoji': '📦'},
  ];

  final List<String> _conditions = ['New', 'Good', 'Fair', 'Worn'];

  @override
  void dispose() {
    _titleController.dispose();
    _priceController.dispose();
    _descController.dispose();
    _conditionController.dispose();
    _courseCodeController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _getLocation() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      _showSnack('Please enable location services');
      return;
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.deniedForever) {
      _showSnack('Location permission permanently denied');
      return;
    }

    final position = await Geolocator.getCurrentPosition();
    setState(() {
      lat = position.latitude;
      lng = position.longitude;
    });
    _showSnack('📍 Location added');
  }

  Future<void> _postItem() async {
    // ── Validation ──
    if (_titleController.text.trim().isEmpty) {
      _showSnack('Please add a title');
      return;
    }
    if (_priceController.text.trim().isEmpty ||
        double.tryParse(_priceController.text) == null ||
        double.parse(_priceController.text) <= 0) {
      _showSnack('Please enter a valid price');
      return;
    }
    if (_descController.text.trim().isEmpty) {
      _showSnack('Please add a description');
      return;
    }
    if (_addressController.text.trim().isEmpty) {
      _showSnack('Please add a pickup address');
      return;
    }
    if (lat == null) {
      _showSnack('Please add your location');
      return;
    }

    setState(() => isLoading = true);

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      _showSnack('Please sign in first');
      setState(() => isLoading = false);
      return;
    }

    // ── Fetch seller profile ──
    final sellerDoc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();

    final sellerData = sellerDoc.data() ?? {};

    // ── Save to Firestore ──
    await FirebaseFirestore.instance.collection('items').add({
      // Item details
      'title': _titleController.text.trim(),
      'price': double.parse(_priceController.text.trim()),
      'description': _descController.text.trim(),
      'category': category,
      'condition': condition,
      'courseCode': _courseCodeController.text.trim(),
      'phoneNumber': _phoneController.text.trim(),
      'address': _addressController.text.trim(),

      // Seller info
      'userId': user.uid,
      'sellerName': sellerData['name'] ?? '',
      'sellerCollege': sellerData['college'] ?? '',
      'sellerCity': sellerData['city'] ?? '',
      'sellerEmail': sellerData['email'] ?? user.email ?? '',
      'sellerPhoto': sellerData['profilePicUrl'] ?? '',

      // Status
      'status': 'available',
      'isSold': false,
      'isReserved': false,

      // Location
      'location': {'lat': lat, 'lng': lng},

      // Meta
      'createdAt': Timestamp.now(),
      'views': 0,
      'interestedCount': 0,
    });

    setState(() => isLoading = false);

    // ── FIX: Pop immediately and pass true so parent can refresh ──
    // Do NOT delay before popping — that caused the white screen.
    if (mounted) {
      Navigator.pop(context, true);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '✅ Listing posted successfully!',
            style: GoogleFonts.dmSans(fontSize: 13),
          ),
          backgroundColor: const Color(0xFF0A0A0A),
          behavior: SnackBarBehavior.floating,
          shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          margin: const EdgeInsets.all(16),
          duration: const Duration(seconds: 2),
        ),
      );
    }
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
    return Scaffold(
      backgroundColor: const Color(0xFFF4F1EC),
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(child: _buildHero()),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 32),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                _sectionLabel("Item details"),
                const SizedBox(height: 10),
                _detailsCard(),
                const SizedBox(height: 16),
                _sectionLabel("Category"),
                const SizedBox(height: 10),
                _categorySelector(),
                const SizedBox(height: 16),
                _sectionLabel("Condition"),
                const SizedBox(height: 10),
                _conditionSelector(),
                const SizedBox(height: 16),
                _sectionLabel("Pickup address"),
                const SizedBox(height: 10),
                _addressCard(),
                const SizedBox(height: 16),
                _sectionLabel("Contact number"),
                const SizedBox(height: 10),
                _phoneCard(),
                const SizedBox(height: 16),
                _locationButton(),
                const SizedBox(height: 14),
                _postButton(),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHero() {
    return Container(
      color: const Color(0xFF0A0A0A),
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 36),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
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
                const SizedBox(height: 14),
                Text(
                  "List your item",
                  style: GoogleFonts.sora(
                    color: Colors.white,
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  "Help your campus. Earn instantly.",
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
              child:
              Container(height: 28, color: const Color(0xFFF4F1EC)),
            ),
          ),
        ],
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

  Widget _detailsCard() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.black.withOpacity(0.06)),
      ),
      child: Column(
        children: [
          _fieldRow(
            icon: Icons.notes_rounded,
            iconBg: const Color(0xFFFFF0D6),
            iconColor: const Color(0xFFF5A623),
            label: "Title",
            controller: _titleController,
            hint: "e.g. Physics Notes Sem 3",
            showDivider: true,
          ),
          _fieldRow(
            icon: Icons.info_outline_rounded,
            iconBg: const Color(0xFFE6F0FB),
            iconColor: const Color(0xFF185FA5),
            label: "Description",
            controller: _descController,
            hint: "What condition is it in? Any details?",
            showDivider: true,
            maxLines: 3,
          ),
          _fieldRow(
            icon: Icons.currency_rupee_rounded,
            iconBg: const Color(0xFFE6F5EE),
            iconColor: const Color(0xFF0F6E56),
            label: "Price (₹)",
            controller: _priceController,
            hint: "Set your price",
            keyboardType: TextInputType.number,
            showDivider: false,
          ),
        ],
      ),
    );
  }

  Widget _addressCard() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.black.withOpacity(0.06)),
      ),
      child: _fieldRow(
        icon: Icons.home_outlined,
        iconBg: const Color(0xFFE6F0FB),
        iconColor: const Color(0xFF185FA5),
        label: "Pickup Address",
        controller: _addressController,
        hint: "e.g. Block C Room 204, Boys Hostel",
        showDivider: false,
        maxLines: 2,
      ),
    );
  }

  Widget _phoneCard() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.black.withOpacity(0.06)),
      ),
      child: _fieldRow(
        icon: Icons.phone_outlined,
        iconBg: const Color(0xFFE6F5EE),
        iconColor: const Color(0xFF0F6E56),
        label: "Phone Number",
        controller: _phoneController,
        hint: "e.g. 9876543210",
        keyboardType: TextInputType.phone,
        showDivider: false,
      ),
    );
  }

  Widget _fieldRow({
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
    required String label,
    required TextEditingController controller,
    required String hint,
    bool showDivider = true,
    int maxLines = 1,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(icon, color: iconColor, size: 17),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: GoogleFonts.dmSans(
                        fontSize: 10,
                        color: const Color(0xFFAAAAAA),
                        fontWeight: FontWeight.w500,
                        letterSpacing: 0.4,
                      ),
                    ),
                    TextField(
                      controller: controller,
                      maxLines: maxLines,
                      keyboardType: keyboardType,
                      style: GoogleFonts.dmSans(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: const Color(0xFF1A1A1A),
                      ),
                      decoration: InputDecoration(
                        hintText: hint,
                        hintStyle: GoogleFonts.dmSans(
                          color: const Color(0xFFBBBBBB),
                          fontSize: 14,
                        ),
                        isDense: true,
                        contentPadding: EdgeInsets.zero,
                        border: InputBorder.none,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (showDivider)
          Divider(
              height: 1,
              thickness: 1,
              color: Colors.black.withOpacity(0.05)),
      ],
    );
  }

  Widget _categorySelector() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: _categories.map((cat) {
          final isActive = category == cat['label'];
          return GestureDetector(
            onTap: () => setState(() => category = cat['label']!),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              margin: const EdgeInsets.only(right: 8),
              padding:
              const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
              decoration: BoxDecoration(
                color:
                isActive ? const Color(0xFF0A0A0A) : Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: isActive
                      ? const Color(0xFF0A0A0A)
                      : Colors.black.withOpacity(0.07),
                  width: 1.5,
                ),
              ),
              child: Column(
                children: [
                  Text(cat['emoji']!,
                      style: const TextStyle(fontSize: 16)),
                  const SizedBox(height: 3),
                  Text(
                    cat['label']!,
                    style: GoogleFonts.dmSans(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: isActive
                          ? const Color(0xFFF5A623)
                          : const Color(0xFF666666),
                    ),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _conditionSelector() {
    return Row(
      children: _conditions.map((c) {
        final isActive = condition == c;
        final colors = {
          'New': const Color(0xFF0F6E56),
          'Good': const Color(0xFF185FA5),
          'Fair': const Color(0xFFF5A623),
          'Worn': const Color(0xFFAAAAAA),
        };
        return Expanded(
          child: GestureDetector(
            onTap: () => setState(() => condition = c),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              margin: EdgeInsets.only(
                  right: c == _conditions.last ? 0 : 8),
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                color: isActive
                    ? colors[c]!.withOpacity(0.1)
                    : Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: isActive
                      ? colors[c]!
                      : Colors.black.withOpacity(0.07),
                  width: 1.5,
                ),
              ),
              child: Center(
                child: Text(
                  c,
                  style: GoogleFonts.dmSans(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: isActive
                        ? colors[c]!
                        : const Color(0xFF888888),
                  ),
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _locationButton() {
    return GestureDetector(
      onTap: _getLocation,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding:
        const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: lat != null
              ? const Color(0xFFE6F5EE)
              : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: lat != null
                ? const Color(0xFF0F6E56).withOpacity(0.3)
                : Colors.black.withOpacity(0.12),
            width: 1.5,
          ),
        ),
        child: Row(
          children: [
            Icon(
              lat != null
                  ? Icons.location_on_rounded
                  : Icons.location_on_outlined,
              color: lat != null
                  ? const Color(0xFF0F6E56)
                  : const Color(0xFFF5A623),
              size: 20,
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  lat != null
                      ? "Location added ✓"
                      : "Add your location",
                  style: GoogleFonts.dmSans(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: lat != null
                        ? const Color(0xFF0F6E56)
                        : const Color(0xFF1A1A1A),
                  ),
                ),
                Text(
                  lat != null
                      ? "${lat!.toStringAsFixed(4)}, ${lng!.toStringAsFixed(4)}"
                      : "Help buyers find nearby listings",
                  style: GoogleFonts.dmSans(
                    fontSize: 11,
                    color: const Color(0xFFAAAAAA),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _postButton() {
    return GestureDetector(
      onTap: isLoading ? null : _postItem,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: const Color(0xFFF5A623),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Center(
          child: isLoading
              ? const SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(
              color: Color(0xFF1A1A1A),
              strokeWidth: 2.5,
            ),
          )
              : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.arrow_upward_rounded,
                  color: Color(0xFF1A1A1A), size: 18),
              const SizedBox(width: 8),
              Text(
                "Post listing",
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
}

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
