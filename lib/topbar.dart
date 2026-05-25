import 'package:flutter/material.dart';

class TopBar extends StatelessWidget implements PreferredSizeWidget {
  final int currentIndex;
  final Function(int) onTap;

  const TopBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  Widget _navItem(String label, int index) {
    final isActive = currentIndex == index;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: TextButton(
        onPressed: () => onTap(index),
        style: TextButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          backgroundColor:
          isActive ? const Color(0xFFFF6A3D).withOpacity(0.1) : Colors.transparent,
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isActive
                ? const Color(0xFFFF6A3D)
                : const Color(0xFF1A1A1A),
            fontWeight: isActive ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppBar(
      title: const Text(
        "Fasthands",
        style: TextStyle(
          color: Color(0xFF1A1A1A),
          fontWeight: FontWeight.bold,
        ),
      ),

      backgroundColor: Colors.white,
      elevation: 0,
      surfaceTintColor: Colors.transparent,

      // subtle bottom divider
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Container(
          height: 1,
          color: Colors.black.withOpacity(0.05),
        ),
      ),

      actions: [
        _navItem("Home", 0),
        _navItem("Browse", 1),
        _navItem("Sell", 2),

        const SizedBox(width: 8),

        // PROFILE BUTTON
        Padding(
          padding: const EdgeInsets.only(right: 8),
          child: GestureDetector(
            onTap: () => onTap(3),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: currentIndex == 3
                      ? const Color(0xFFFF6A3D)
                      : Colors.transparent,
                  width: 2,
                ),
              ),
              child: CircleAvatar(
                radius: 14,
                backgroundColor: currentIndex == 3
                    ? const Color(0xFFFF6A3D)
                    : Colors.grey.shade200,
                child: Icon(
                  Icons.person,
                  size: 16,
                  color: currentIndex == 3
                      ? Colors.white
                      : const Color(0xFF1A1A1A),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
