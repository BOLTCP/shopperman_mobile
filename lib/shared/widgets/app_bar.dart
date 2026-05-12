import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Widget _iconBtn(IconData icon, VoidCallback onTap) => GestureDetector(
  onTap: onTap,
  child: Container(
    width: 34, height: 34,
    decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(9)),
    child: Icon(icon, color: Colors.white, size: 18),
  ),
);

PreferredSizeWidget appBarWidget(BuildContext context, double screenWidth, bool isSmallScreen, bool isVerySmallScreen) {
  return AppBar(
    backgroundColor: const Color(0xFF1E293B),
    elevation: 0,
    automaticallyImplyLeading: false,
    titleSpacing: 0,
    title: Padding(
      padding: EdgeInsets.symmetric(horizontal: isSmallScreen ? 12 : 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(children: [
            Container(
              width: 32, height: 32,
              decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(8)),
              child: const Icon(Icons.shopping_bag_rounded, size: 18, color: Colors.white),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('shopperman', style: TextStyle(color: Colors.white, fontSize: isSmallScreen ? 13 : 15, fontWeight: FontWeight.w800, letterSpacing: 0.3)),
                if (!isVerySmallScreen)
                  Text('бараа нэмнэ.', style: TextStyle(color: Colors.white.withValues(alpha: 0.6), fontSize: 10)),
              ],
            ),
          ]),
          Row(children: [
            _iconBtn(Icons.search_rounded, () {}),
            SizedBox(width: isSmallScreen ? 5 : 6),
            _iconBtn(Icons.notifications_outlined, () => context.push('/notifications')),
            SizedBox(width: isSmallScreen ? 5 : 6),
            _iconBtn(Icons.shopping_cart_outlined, () => context.push('/cart')),
          ]),
        ],
      ),
    ),
  );
}

PreferredSizeWidget appBarWidgetGoBack(BuildContext context, double screenWidth, bool isSmallScreen, bool isVerySmallScreen) {
  return AppBar(
    backgroundColor: const Color(0xFF1E293B),
    elevation: 0,
    automaticallyImplyLeading: false,
    titleSpacing: 0,
    title: Padding(
      padding: EdgeInsets.symmetric(horizontal: isSmallScreen ? 12 : 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          GestureDetector(
            onTap: () {
              final user = Supabase.instance.client.auth.currentUser;
              final adminUuid = user?.id;
              context.go(
                '/admin_dashboard',
                extra: {
                  'adminUuid': adminUuid,
                  'selectedPageIndex': 0,
                },
              );
            },
            child: Container(
              width: isSmallScreen ? 30 : 34, height: isSmallScreen ? 30 : 34,
              decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(9)),
              child: const Icon(Icons.arrow_back_ios_rounded, color: Colors.white, size: 16),
            ),
          ),
          Row(children: [
            _iconBtn(Icons.search_rounded, () {}),
            SizedBox(width: isSmallScreen ? 5 : 6),
            _iconBtn(Icons.notifications_outlined, () => context.push('/notifications')),
            SizedBox(width: isSmallScreen ? 5 : 6),
            _iconBtn(Icons.shopping_cart_outlined, () => context.push('/cart')),
          ]),
        ],
      ),
    ),
  );
}

