import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'auth_service.dart';
import 'edit_profile_screen.dart';
import 'user_model.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final AuthService _authService = AuthService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  bool _isLoading = false;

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
      // New user → go to EditProfileScreen
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => EditProfileScreen(
            uid: uid,
            email: userCredential.user!.email ?? '',
            photoUrl: userCredential.user!.photoURL ?? '',
          ),
        ),
      );
    }
    // Existing user → stays on ProfileScreen, StreamBuilder rebuilds
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: _authService.authStateChanges,
      builder: (context, authSnapshot) {
        // Not logged in — show Google Sign In
        if (authSnapshot.data == null) {
          return _buildSignInScreen();
        }

        // Logged in — fetch profile from Firestore
        final uid = authSnapshot.data!.uid;
        return StreamBuilder<DocumentSnapshot>(
          stream: _firestore.collection('users').doc(uid).snapshots(),
          builder: (context, profileSnapshot) {
            if (profileSnapshot.connectionState == ConnectionState.waiting) {
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            }

            if (!profileSnapshot.hasData || !profileSnapshot.data!.exists) {
              return _buildSignInScreen();
            }

            final user = UserModel.fromMap(
              profileSnapshot.data!.data() as Map<String, dynamic>,
              uid,
            );

            return _buildProfileScreen(user);
          },
        );
      },
    );
  }

  // ── Sign In Screen ──
  Widget _buildSignInScreen() {
    return Scaffold(
      backgroundColor: const Color(0xFF0D1B2A),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              'Fasthands',
              style: TextStyle(
                fontSize: 36,
                fontWeight: FontWeight.bold,
                color: Color(0xFFF5A623),
                letterSpacing: -1,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Buy & Sell. Safe & Fast.',
              style: TextStyle(color: Colors.white54, fontSize: 14),
            ),
            const SizedBox(height: 48),
            _isLoading
                ? const CircularProgressIndicator(color: Color(0xFFF5A623))
                : _GoogleSignInButton(onTap: _handleGoogleSignIn),
          ],
        ),
      ),
    );
  }

  // ── Profile Screen ──
  Widget _buildProfileScreen(UserModel user) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9F7F2),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0D1B2A),
        title: const Text(
          'My Profile',
          style: TextStyle(color: Colors.white),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit, color: Color(0xFFF5A623)),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => EditProfileScreen(
                    uid: user.uid,
                    email: user.email,
                    photoUrl: user.profilePicUrl,
                    existingUser: user,
                  ),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.white54),
            onPressed: () => _authService.signOut(),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const SizedBox(height: 16),
            // Profile pic
            CircleAvatar(
              radius: 48,
              backgroundImage: user.profilePicUrl.isNotEmpty
                  ? NetworkImage(user.profilePicUrl)
                  : null,
              backgroundColor: const Color(0xFF0D1B2A),
              child: user.profilePicUrl.isEmpty
                  ? const Icon(Icons.person, size: 48, color: Colors.white)
                  : null,
            ),
            const SizedBox(height: 16),
            Text(
              user.name,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1C1C1C),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              user.college,
              style: const TextStyle(color: Colors.black54, fontSize: 14),
            ),
            const SizedBox(height: 32),
            // Details card
            _DetailCard(user: user),
          ],
        ),
      ),
    );
  }
}

// ── Detail Card ──
class _DetailCard extends StatelessWidget {
  final UserModel user;
  const _DetailCard({required this.user});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.black12),
      ),
      child: Column(
        children: [
          _DetailRow(icon: Icons.email_outlined, label: 'Email', value: user.email),
          _DetailRow(icon: Icons.phone_outlined, label: 'Phone', value: user.phone),
          _DetailRow(icon: Icons.school_outlined, label: 'College', value: user.college),
          _DetailRow(icon: Icons.location_on_outlined, label: 'City', value: user.city, isLast: true),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final bool isLast;

  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
    this.isLast = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        border: isLast
            ? null
            : const Border(bottom: BorderSide(color: Colors.black12)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: const Color(0xFFF5A623)),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: const TextStyle(fontSize: 11, color: Colors.black45)),
              Text(value,
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w500)),
            ],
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
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('G', style: TextStyle(
                fontSize: 20, fontWeight: FontWeight.bold, color: Colors.red)),
            SizedBox(width: 12),
            Text('Continue with Google',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
          ],
        ),
      ),
    );
  }
}
