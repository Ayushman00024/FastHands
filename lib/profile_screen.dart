import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'auth_service.dart';
import 'edit_profile_screen.dart';
import 'user_model.dart';
import 'my_listings_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen>
    with SingleTickerProviderStateMixin {
  final AuthService _authService = AuthService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  bool _isLoading = false;
  bool _waitingForProfile = false;

  late AnimationController _shimmerController;

  @override
  void initState() {
    super.initState();
    _shimmerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();
  }

  @override
  void dispose() {
    _shimmerController.dispose();
    super.dispose();
  }

  Widget _buildAvatarIcon({double size = 88}) {
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        color: Color(0xFF1A1A1A),
        shape: BoxShape.circle,
      ),
      child: Center(
        child: Text(
          '🐻',
          style: TextStyle(fontSize: size * 0.52),
        ),
      ),
    );
  }

  Future<void> _handleGoogleSignIn() async {
    setState(() => _isLoading = true);
    final userCredential = await _authService.signInWithGoogle();

    if (userCredential == null) {
      setState(() => _isLoading = false);
      return;
    }

    final uid = userCredential.user!.uid;
    final isNew = await _authService.isNewUser(uid);
    setState(() => _isLoading = false);

    if (!mounted) return;

    if (isNew) {
      setState(() => _waitingForProfile = true);
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => EditProfileScreen(
            uid: uid,
            email: userCredential.user!.email ?? '',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: _authService.authStateChanges,
      builder: (context, authSnapshot) {
        if (authSnapshot.connectionState == ConnectionState.waiting) {
          return _buildSkeletonScreen();
        }
        if (authSnapshot.data == null) {
          return _buildSignInScreen();
        }

        final uid = authSnapshot.data!.uid;

        return StreamBuilder<DocumentSnapshot>(
          stream: _firestore.collection('users').doc(uid).snapshots(),
          builder: (context, profileSnapshot) {
            if (profileSnapshot.connectionState == ConnectionState.waiting ||
                _waitingForProfile) {
              return _buildSkeletonScreen(
                googleName: authSnapshot.data?.displayName,
              );
            }

            if (profileSnapshot.hasData &&
                profileSnapshot.data!.exists &&
                (profileSnapshot.data!.data()
                as Map<String, dynamic>)['isProfileComplete'] ==
                    true) {
              if (_waitingForProfile) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted) setState(() => _waitingForProfile = false);
                });
              }

              final user = UserModel.fromMap(
                profileSnapshot.data!.data() as Map<String, dynamic>,
                uid,
              );
              return _buildProfileScreen(user);
            }

            if (_waitingForProfile) {
              return _buildSkeletonScreen(
                googleName: authSnapshot.data?.displayName,
              );
            }

            return _buildSignInScreen();
          },
        );
      },
    );
  }

  Widget _shimmer({
    required double width,
    required double height,
    double radius = 8,
  }) {
    return AnimatedBuilder(
      animation: _shimmerController,
      builder: (context, _) {
        return Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(radius),
            gradient: LinearGradient(
              begin: Alignment(-1.5 + _shimmerController.value * 3, 0),
              end: Alignment(-0.5 + _shimmerController.value * 3, 0),
              colors: const [
                Color(0xFF1E1E1E),
                Color(0xFF2A2A2A),
                Color(0xFF1E1E1E),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSkeletonScreen({String? googleName}) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F1EC),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            color: const Color(0xFF0A0A0A),
            padding: const EdgeInsets.fromLTRB(20, 60, 20, 32),
            child: Column(
              children: [
                _buildAvatarIcon(size: 88),
                const SizedBox(height: 14),
                googleName != null
                    ? Text(
                  googleName,
                  style: GoogleFonts.sora(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                )
                    : _shimmer(width: 140, height: 20),
                const SizedBox(height: 8),
                _shimmer(width: 100, height: 13),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _SkeletonRow(),
                  const SizedBox(height: 16),
                  _SkeletonRow(),
                  const SizedBox(height: 16),
                  _SkeletonRow(),
                  const SizedBox(height: 16),
                  _SkeletonRow(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSignInScreen() {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0A),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: const Color(0xFFF5A623),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Icon(Icons.bolt_rounded,
                    color: Color(0xFF0A0A0A), size: 40),
              ),
              const SizedBox(height: 24),
              Text.rich(
                TextSpan(children: [
                  TextSpan(
                    text: 'fast',
                    style: GoogleFonts.sora(
                      fontSize: 34,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      letterSpacing: -0.5,
                    ),
                  ),
                  TextSpan(
                    text: 'hands',
                    style: GoogleFonts.sora(
                      fontSize: 34,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFFF5A623),
                      letterSpacing: -0.5,
                    ),
                  ),
                ]),
              ),
              const SizedBox(height: 8),
              Text(
                'Buy & Sell. Safe & Fast.',
                style:
                GoogleFonts.dmSans(color: Colors.white38, fontSize: 14),
              ),
              const SizedBox(height: 56),
              _isLoading
                  ? const CircularProgressIndicator(color: Color(0xFFF5A623))
                  : _GoogleSignInButton(onTap: _handleGoogleSignIn),
              const SizedBox(height: 20),
              Text(
                'Your data is safe. Payments are escrow-protected.',
                textAlign: TextAlign.center,
                style: GoogleFonts.dmSans(
                  color: Colors.white24,
                  fontSize: 11,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProfileScreen(UserModel user) {
    final addressParts = [user.city, user.state]
        .where((s) => s.isNotEmpty)
        .join(', ');

    return Scaffold(
      backgroundColor: const Color(0xFFF4F1EC),
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 260,
            pinned: true,
            backgroundColor: const Color(0xFF0A0A0A),
            elevation: 0,
            actions: [
              IconButton(
                icon: const Icon(Icons.edit_rounded,
                    color: Color(0xFFF5A623), size: 20),
                onPressed: () async => await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => EditProfileScreen(
                      uid: user.uid,
                      email: user.email,
                      existingUser: user,
                    ),
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.logout_rounded,
                    color: Colors.white38, size: 20),
                onPressed: () async => await _authService.signOut(),
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              collapseMode: CollapseMode.pin,
              background: Container(
                color: const Color(0xFF0A0A0A),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const SizedBox(height: 40),
                    _buildAvatarIcon(size: 88),
                    const SizedBox(height: 14),
                    Text(
                      user.name,
                      style: GoogleFonts.sora(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 4),
                    if (addressParts.isNotEmpty)
                      Text(
                        addressParts,
                        style: GoogleFonts.dmSans(
                            color: Colors.white38, fontSize: 13),
                      ),
                  ],
                ),
              ),
            ),
          ),

          // ── Contact Card ──
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: _SectionCard(
                label: 'Contact',
                children: [
                  _DetailRow(
                    icon: Icons.email_outlined,
                    iconBg: const Color(0xFFE6F0FB),
                    iconColor: const Color(0xFF185FA5),
                    label: 'Email',
                    value: user.email,
                  ),
                  _DetailRow(
                    icon: Icons.phone_outlined,
                    iconBg: const Color(0xFFE8F5E9),
                    iconColor: const Color(0xFF2E7D32),
                    label: 'Phone',
                    value: user.phone,
                    isLast: true,
                  ),
                ],
              ),
            ),
          ),

          // ── Address Card ──
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: _SectionCard(
                label: 'Address',
                children: [
                  _DetailRow(
                    icon: Icons.streetview_outlined,
                    iconBg: const Color(0xFFF3E5F5),
                    iconColor: const Color(0xFF6A1B9A),
                    label: 'Street / Locality',
                    value: user.street,
                  ),
                  _DetailRow(
                    icon: Icons.location_city_outlined,
                    iconBg: const Color(0xFFFFF0D6),
                    iconColor: const Color(0xFFF5A623),
                    label: 'City',
                    value: user.city,
                  ),
                  _DetailRow(
                    icon: Icons.map_outlined,
                    iconBg: const Color(0xFFE6F5EE),
                    iconColor: const Color(0xFF0F6E56),
                    label: 'State',
                    value: user.state,
                  ),
                  _DetailRow(
                    icon: Icons.pin_drop_outlined,
                    iconBg: const Color(0xFFFFEBEE),
                    iconColor: const Color(0xFFC62828),
                    label: 'Pincode',
                    value: user.pincode,
                    isLast: true,
                  ),
                ],
              ),
            ),
          ),

          // ── My Listings Card ──
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(left: 4, bottom: 8),
                    child: Text(
                      'MY LISTINGS',
                      style: GoogleFonts.dmSans(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: Colors.black38,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const MyListingsScreen(),
                      ),
                    ),
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border:
                        Border.all(color: Colors.black.withOpacity(0.06)),
                      ),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 14),
                      child: Row(
                        children: [
                          Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFF0D6),
                              borderRadius: BorderRadius.circular(9),
                            ),
                            child: const Icon(
                              Icons.storefront_outlined,
                              color: Color(0xFFF5A623),
                              size: 17,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'My Listings',
                                  style: GoogleFonts.dmSans(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: const Color(0xFF1A1A1A),
                                  ),
                                ),
                                Text(
                                  'View, manage & delete your posts',
                                  style: GoogleFonts.dmSans(
                                    fontSize: 11,
                                    color: const Color(0xFFAAAAAA),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(
                            Icons.chevron_right_rounded,
                            color: Color(0xFFCCCCCC),
                            size: 20,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── Sign Out ──
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 48),
              child: GestureDetector(
                onTap: () async => await _authService.signOut(),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                        color: Colors.black.withOpacity(0.06)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.logout_rounded,
                          color: Colors.red, size: 16),
                      const SizedBox(width: 8),
                      Text(
                        'Sign Out',
                        style: GoogleFonts.dmSans(
                          color: Colors.red,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Section Card ──
class _SectionCard extends StatelessWidget {
  final String label;
  final List<Widget> children;

  const _SectionCard({required this.label, required this.children});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            label.toUpperCase(),
            style: GoogleFonts.dmSans(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: Colors.black38,
              letterSpacing: 1.2,
            ),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.black.withOpacity(0.06)),
          ),
          child: Column(children: children),
        ),
      ],
    );
  }
}

// ── Skeleton Row ──
class _SkeletonRow extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.06),
            borderRadius: BorderRadius.circular(9),
          ),
        ),
        const SizedBox(width: 14),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
                width: 50,
                height: 10,
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.06),
                  borderRadius: BorderRadius.circular(4),
                )),
            const SizedBox(height: 6),
            Container(
                width: 130,
                height: 14,
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(4),
                )),
          ],
        ),
      ],
    );
  }
}

// ── Detail Row ──
class _DetailRow extends StatelessWidget {
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String label;
  final String value;
  final bool isLast;

  const _DetailRow({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.label,
    required this.value,
    this.isLast = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        border: isLast
            ? null
            : Border(
            bottom: BorderSide(color: Colors.black.withOpacity(0.05))),
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(icon, color: iconColor, size: 16),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: GoogleFonts.dmSans(
                    fontSize: 10,
                    color: Colors.black38,
                    letterSpacing: 0.3,
                  ),
                ),
                Text(
                  value.isNotEmpty ? value : '—',
                  style: GoogleFonts.dmSans(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: const Color(0xFF1A1A1A),
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Google Sign In Button ──
class _GoogleSignInButton extends StatelessWidget {
  final VoidCallback onTap;
  const _GoogleSignInButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 16,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'G',
              style: GoogleFonts.sora(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: Colors.red,
              ),
            ),
            const SizedBox(width: 12),
            Text(
              'Continue with Google',
              style: GoogleFonts.dmSans(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF1A1A1A),
              ),
            ),
          ],
        ),
      ),
    );
  }
}