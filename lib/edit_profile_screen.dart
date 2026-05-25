import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'user_model.dart';

class EditProfileScreen extends StatefulWidget {
  final String uid;
  final String email;
  final UserModel? existingUser;

  const EditProfileScreen({
    super.key,
    required this.uid,
    required this.email,
    this.existingUser,
  });

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  bool _isSaving = false;

  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _streetController;
  late final TextEditingController _cityController;
  late final TextEditingController _stateController;
  late final TextEditingController _pincodeController;

  @override
  void initState() {
    super.initState();
    _nameController =
        TextEditingController(text: widget.existingUser?.name ?? '');
    _phoneController =
        TextEditingController(text: widget.existingUser?.phone ?? '');
    _streetController =
        TextEditingController(text: widget.existingUser?.street ?? '');
    _cityController =
        TextEditingController(text: widget.existingUser?.city ?? '');
    _stateController =
        TextEditingController(text: widget.existingUser?.state ?? '');
    _pincodeController =
        TextEditingController(text: widget.existingUser?.pincode ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _streetController.dispose();
    _cityController.dispose();
    _stateController.dispose();
    _pincodeController.dispose();
    super.dispose();
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    final user = UserModel(
      uid: widget.uid,
      name: _nameController.text.trim(),
      email: widget.email,
      phone: _phoneController.text.trim(),
      street: _streetController.text.trim(),
      city: _cityController.text.trim(),
      state: _stateController.text.trim(),
      pincode: _pincodeController.text.trim(),
      isProfileComplete: true,
    );

    await _firestore
        .collection('users')
        .doc(widget.uid)
        .set(user.toMap(), SetOptions(merge: true));

    setState(() => _isSaving = false);

    if (!mounted) return;
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9F7F2),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0D1B2A),
        title: const Text(
          'Complete Your Profile',
          style: TextStyle(color: Colors.white),
        ),
        automaticallyImplyLeading: widget.existingUser != null,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Tell us about yourself',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1C1C1C),
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'This helps buyers and sellers trust you on Fasthands',
                style: TextStyle(color: Colors.black45, fontSize: 13),
              ),
              const SizedBox(height: 32),

              // ── Personal Info ──
              _buildField(
                controller: _nameController,
                label: 'Full Name',
                icon: Icons.person_outline,
                validator: (v) =>
                v!.isEmpty ? 'Please enter your name' : null,
              ),
              _buildField(
                controller: _phoneController,
                label: 'Phone Number',
                icon: Icons.phone_outlined,
                keyboardType: TextInputType.phone,
                validator: (v) =>
                v!.length < 10 ? 'Enter valid phone number' : null,
              ),

              // ── Address Section ──
              _buildSectionHeader('Address Details', Icons.home_outlined),
              const SizedBox(height: 12),
              _buildField(
                controller: _streetController,
                label: 'Street / Locality',
                icon: Icons.streetview_outlined,
                validator: (v) =>
                v!.isEmpty ? 'Please enter your street/locality' : null,
              ),
              _buildField(
                controller: _cityController,
                label: 'City',
                icon: Icons.location_city_outlined,
                validator: (v) =>
                v!.isEmpty ? 'Please enter your city' : null,
              ),
              _buildField(
                controller: _stateController,
                label: 'State',
                icon: Icons.map_outlined,
                validator: (v) =>
                v!.isEmpty ? 'Please enter your state' : null,
              ),
              _buildField(
                controller: _pincodeController,
                label: 'Pincode',
                icon: Icons.pin_drop_outlined,
                keyboardType: TextInputType.number,
                validator: (v) =>
                v!.length != 6 ? 'Enter valid 6-digit pincode' : null,
              ),

              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _saveProfile,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFF5A623),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: _isSaving
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text(
                    'Save & Continue',
                    style: TextStyle(
                        fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, color: const Color(0xFF0D1B2A), size: 20),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: Color(0xFF0D1B2A),
            letterSpacing: 0.3,
          ),
        ),
        const SizedBox(width: 10),
        const Expanded(
          child: Divider(color: Colors.black12, thickness: 1),
        ),
      ],
    );
  }

  Widget _buildField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        validator: validator,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon, color: const Color(0xFFF5A623)),
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: Colors.black12),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: Colors.black12),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide:
            const BorderSide(color: Color(0xFFF5A623), width: 2),
          ),
        ),
      ),
    );
  }
}