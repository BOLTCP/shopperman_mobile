import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

PreferredSizeWidget appBarWidget(BuildContext context, double screenWidth, bool isSmallScreen, bool isVerySmallScreen) {
  return AppBar(
    primary: true,
    elevation: 10,
    backgroundColor: Colors.blue,
    titleTextStyle: TextStyle(color: Colors.white, fontSize: isSmallScreen ? 18 : 20),
    title: Row(
      mainAxisSize: MainAxisSize.max,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Row(
            spacing: isVerySmallScreen ? 2.0 : 4.0,
            children:[
              Text('shopperman',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: isVerySmallScreen ? 18 : isSmallScreen ? 20 : 24,
                  shadows: [
                    Shadow(
                      color: Colors.black,
                      offset: Offset(1, 1),
                      blurRadius: 1,
                    ),
                  ],
                ),
              ),
              if (!isVerySmallScreen) ...[
                Column(
                  children: [
                    SizedBox(
                      width: isSmallScreen ? 45 : 50,
                      child: Text('бараа нэмнэ.',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: isSmallScreen ? 10 : 12,
                          shadows: [
                          Shadow(
                            color: Colors.black,
                            offset: Offset(1, 1),
                            blurRadius: 1,
                          ),
                        ],
                        ),
                        softWrap: true,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ],
    ),
    actions: [
      Padding(
        padding: EdgeInsets.only(right: isSmallScreen ? 12.0 : 18.0),
        child: Row(
          spacing: isSmallScreen ? 6 : 10,
          children: [
            Container(
              width: isSmallScreen ? 32 : 40,
              height: isSmallScreen ? 32 : 40,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.white),
                color: Colors.white,
                borderRadius: BorderRadius.circular(isSmallScreen ? 32 : 40),
              ),
              child: IconButton(
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                iconSize: isSmallScreen ? 18 : 24,
                icon: const Icon(Icons.search),
                onPressed: () {
                  // Navigate to search
                },
              ),
            ),
            Container(
              width: isSmallScreen ? 32 : 40,
              height: isSmallScreen ? 32 : 40,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.white),
                color: Colors.white,
                borderRadius: BorderRadius.circular(isSmallScreen ? 32 : 40),
              ),
              child: IconButton(
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                iconSize: isSmallScreen ? 18 : 24,
                icon: const Icon(Icons.notifications_outlined),
                onPressed: () {
                  context.push('/notifications');
                },
              ),
            ),
            Container(
              width: isSmallScreen ? 32 : 40,
              height: isSmallScreen ? 32 : 40,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.white),
                color: Colors.white,
                borderRadius: BorderRadius.circular(isSmallScreen ? 32 : 40),
              ),
              child: IconButton(
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                iconSize: isSmallScreen ? 18 : 24,
                icon: const Icon(Icons.shopping_cart_outlined),
                onPressed: () {
                  context.push('/cart');
                },
              ),
            ),
          ],
        ),
      )
    ],
  );
}

PreferredSizeWidget appBarWidgetGoBack(BuildContext context, double screenWidth, bool isSmallScreen, bool isVerySmallScreen) {
  return AppBar(
    primary: true,
    elevation: 10,
    backgroundColor: Colors.blue,
    leading: IconButton(
      icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
      onPressed: () {
        final user = Supabase.instance.client.auth.currentUser;
        final adminUuid = user?.id;
        context.go(
          '/admin_dashboard', 
          extra: {
            'adminUuid': adminUuid,      // Key matches your extraction logic
            'selectedPageIndex': 1,      // Key matches your extraction logic
          },
        );
      },
    ),
    titleTextStyle: TextStyle(color: Colors.white, fontSize: isSmallScreen ? 18 : 20),
    title: Row(
      mainAxisSize: MainAxisSize.max,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Row(
            spacing: isVerySmallScreen ? 2.0 : 4.0,
            children:[
              Text('shopperman',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: isVerySmallScreen ? 18 : isSmallScreen ? 20 : 24,
                  shadows: [
                    Shadow(
                      color: Colors.black,
                      offset: Offset(1, 1),
                      blurRadius: 1,
                    ),
                  ],
                ),
              ),
              if (!isVerySmallScreen) ...[
                Column(
                  children: [
                    SizedBox(
                      width: isSmallScreen ? 45 : 50,
                      child: Text('бараа нэмнэ.',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: isSmallScreen ? 10 : 12,
                          shadows: [
                          Shadow(
                            color: Colors.black,
                            offset: Offset(1, 1),
                            blurRadius: 1,
                          ),
                        ],
                        ),
                        softWrap: true,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ],
    ),
    actions: [
      Padding(
        padding: EdgeInsets.only(right: isSmallScreen ? 12.0 : 18.0),
        child: Row(
          spacing: isSmallScreen ? 6 : 10,
          children: [
            Container(
              width: isSmallScreen ? 32 : 40,
              height: isSmallScreen ? 32 : 40,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.white),
                color: Colors.white,
                borderRadius: BorderRadius.circular(isSmallScreen ? 32 : 40),
              ),
              child: IconButton(
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                iconSize: isSmallScreen ? 18 : 24,
                icon: const Icon(Icons.search),
                onPressed: () {
                  // Navigate to search
                },
              ),
            ),
            Container(
              width: isSmallScreen ? 32 : 40,
              height: isSmallScreen ? 32 : 40,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.white),
                color: Colors.white,
                borderRadius: BorderRadius.circular(isSmallScreen ? 32 : 40),
              ),
              child: IconButton(
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                iconSize: isSmallScreen ? 18 : 24,
                icon: const Icon(Icons.notifications_outlined),
                onPressed: () {
                  context.push('/notifications');
                },
              ),
            ),
            Container(
              width: isSmallScreen ? 32 : 40,
              height: isSmallScreen ? 32 : 40,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.white),
                color: Colors.white,
                borderRadius: BorderRadius.circular(isSmallScreen ? 32 : 40),
              ),
              child: IconButton(
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                iconSize: isSmallScreen ? 18 : 24,
                icon: const Icon(Icons.shopping_cart_outlined),
                onPressed: () {
                  context.push('/cart');
                },
              ),
            ),
          ],
        ),
      )
    ],
  );
}

