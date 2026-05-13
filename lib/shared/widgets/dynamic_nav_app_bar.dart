import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

enum NavLocation { home, search, notifications, cart, profile, other }

class DynamicNavAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final String? subtitle;
  final bool showBackButton;
  final NavLocation currentLocation;

  const DynamicNavAppBar({
    super.key,
    required this.title,
    this.subtitle,
    this.showBackButton = true,
    this.currentLocation = NavLocation.other,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: const Color(0xFF1E293B),
      elevation: 0,
      automaticallyImplyLeading: false,
      titleSpacing: 0,
      title: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(children: [
          if (showBackButton) ...[
            GestureDetector(
              onTap: () => context.pop(),
              child: Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: const Icon(Icons.arrow_back_ios_rounded,
                    color: Colors.white, size: 16),
              ),
            ),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w700),
                ),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.65),
                        fontSize: 11,
                        fontWeight: FontWeight.w500),
                  ),
              ],
            ),
          ),
          // Action icons — current location's icon is omitted
          if (currentLocation != NavLocation.search)
            _iconBtn(Icons.search_rounded, () {}),
          if (currentLocation != NavLocation.notifications) ...[
            const SizedBox(width: 6),
            _iconBtn(Icons.notifications_outlined,
                () => context.push('/notifications')),
          ],
          if (currentLocation != NavLocation.cart) ...[
            const SizedBox(width: 6),
            _iconBtn(Icons.shopping_cart_outlined, () => context.push('/cart')),
          ],
        ]),
      ),
    );
  }

  Widget _iconBtn(IconData icon, VoidCallback onTap) => GestureDetector(
        onTap: onTap,
        child: Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(9),
          ),
          child: Icon(icon, color: Colors.white, size: 18),
        ),
      );
}
