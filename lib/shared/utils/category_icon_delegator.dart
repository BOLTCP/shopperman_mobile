import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

class CategoryIconMeta {
  final IconData icon;
  final Color backgroundColor;
  final Color iconColor;

  const CategoryIconMeta({
    required this.icon,
    required this.backgroundColor,
    required this.iconColor,
  });
}

CategoryIconMeta getCategoryIcon(String nameOrSlug) {
  final key = nameOrSlug.toLowerCase();

  if (key.contains('laptop') || key.contains('notebook')) {
    return const CategoryIconMeta(
      icon: Icons.laptop_mac_rounded,
      backgroundColor: Color(0xFFEDE9FE),
      iconColor: Color(0xFF7C3AED),
    );
  }
  if (key.contains('computer') || key.contains('desktop') || key.contains('pc')) {
    return const CategoryIconMeta(
      icon: Icons.computer_rounded,
      backgroundColor: Color(0xFFE0E7FF),
      iconColor: Color(0xFF4F46E5),
    );
  }
  if (key.contains('beauty') || key.contains('cosmetic') || key.contains('makeup') || key.contains('skin')) {
    return const CategoryIconMeta(
      icon: Icons.face_retouching_natural,
      backgroundColor: Color(0xFFFCE7F3),
      iconColor: Color(0xFFEC4899),
    );
  }
  if (key.contains('electronic') || key.contains('gadget') || key.contains('device') || key.contains('tech')) {
    return const CategoryIconMeta(
      icon: Icons.devices_rounded,
      backgroundColor: Color(0xFFDBEAFE),
      iconColor: Color(0xFF2563EB),
    );
  }
  if (key.contains('cloth') || key.contains('fashion') || key.contains('wear') ||
      key.contains('apparel') || key.contains('shirt') || key.contains('dress')) {
    return const CategoryIconMeta(
      icon: Icons.checkroom_rounded,
      backgroundColor: Color(0xFFFFEDD5),
      iconColor: Color(0xFFF97316),
    );
  }
  if (key.contains('home') || key.contains('furniture') || key.contains('house') ||
      key.contains('kitchen') || key.contains('living')) {
    return const CategoryIconMeta(
      icon: Icons.home_rounded,
      backgroundColor: Color(0xFFCCFBF1),
      iconColor: Color(0xFF0D9488),
    );
  }
  if (key.contains('phone') || key.contains('mobile') || key.contains('smartphone')) {
    return const CategoryIconMeta(
      icon: Icons.smartphone_rounded,
      backgroundColor: Color(0xFFD1FAE5),
      iconColor: Color(0xFF059669),
    );
  }
  if (key.contains('camera') || key.contains('photo') || key.contains('lens')) {
    return const CategoryIconMeta(
      icon: Icons.camera_alt_rounded,
      backgroundColor: Color(0xFFFEF9C3),
      iconColor: Color(0xFFCA8A04),
    );
  }
  if (key.contains('sport') || key.contains('fitness') || key.contains('gym')) {
    return const CategoryIconMeta(
      icon: Icons.fitness_center_rounded,
      backgroundColor: Color(0xFFFFE4E6),
      iconColor: Color(0xFFE11D48),
    );
  }
  if (key.contains('book') || key.contains('education') || key.contains('stationery')) {
    return const CategoryIconMeta(
      icon: Icons.menu_book_rounded,
      backgroundColor: Color(0xFFF0FDF4),
      iconColor: Color(0xFF16A34A),
    );
  }
  if (key.contains('toy') || key.contains('kids') || key.contains('children') || key.contains('baby')) {
    return const CategoryIconMeta(
      icon: Icons.toys_rounded,
      backgroundColor: Color(0xFFFEF3C7),
      iconColor: Color(0xFFD97706),
    );
  }
  if (key.contains('food') || key.contains('grocery') || key.contains('drink')) {
    return const CategoryIconMeta(
      icon: Icons.lunch_dining_rounded,
      backgroundColor: Color(0xFFFFEDD5),
      iconColor: Color(0xFFEA580C),
    );
  }
  if (key.contains('audio') || key.contains('headphone') || key.contains('speaker') || key.contains('music')) {
    return const CategoryIconMeta(
      icon: Icons.headphones_rounded,
      backgroundColor: Color(0xFFF3E8FF),
      iconColor: Color(0xFF9333EA),
    );
  }
  if (key.contains('watch') || key.contains('accessori')) {
    return const CategoryIconMeta(
      icon: Icons.watch_rounded,
      backgroundColor: Color(0xFFFFF7ED),
      iconColor: Color(0xFFC2410C),
    );
  }
  if (key.contains('game') || key.contains('gaming') || key.contains('console')) {
    return const CategoryIconMeta(
      icon: Icons.sports_esports_rounded,
      backgroundColor: Color(0xFFEDE9FE),
      iconColor: Color(0xFF6D28D9),
    );
  }
  if (key.contains('mens')) {
    return const CategoryIconMeta(
      icon: Icons.male_rounded,
      backgroundColor: Color(0xFFF0FDF4),
      iconColor: Color(0xFF16A34A),
    );
  }
  if (key.contains('womens')) {
    return const CategoryIconMeta(
      icon: Icons.female_rounded,
      backgroundColor: Color.fromARGB(255, 62, 62, 62),
      iconColor: Color(0xFF16A34A),
    );
  }

  return const CategoryIconMeta(
    icon: Icons.folder_open_rounded,
    backgroundColor: Color(0xFFF1F5F9),
    iconColor: Color(0xFF64748B),
  );
}
