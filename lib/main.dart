import 'package:flutter/material.dart';
import 'package:shopperman_mobile/features/admin/pages/admin_personal_information.dart';
import 'package:shopperman_mobile/services/theme_controller.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:go_router/go_router.dart';
import 'features/auth/login_page.dart';
import 'features/auth/signup_page.dart';
import 'features/home/home_page.dart';
import 'features/profile/personal_information.dart';
import 'features/notifications/notifications_page.dart';
import 'features/admin/pages/admin_dashboard.dart';
import 'features/admin/widgets/filtered_page.dart';
import 'features/catalog/filtered_page.dart';
import 'features/catalog/product_detail_page.dart';
import 'features/cart/cart_page.dart';
import 'services/guest_service.dart';
import 'features/checkout/checkout_page.dart';
import 'features/splash/splash_page.dart';
import 'features/orders/order_history_page.dart';
import 'features/orders/order_detail_page.dart';
import 'features/wishlist/wishlist_page.dart';
import 'features/settings/settings_page.dart';
import 'features/storefronts/storefront_home_page.dart';

final themeController = ThemeController();

Future<void> main() async {
  await dotenv.load(fileName: ".env");
  await Supabase.initialize(
    url: dotenv.env['SUPABASE_URL']!,
    anonKey: dotenv.env['SUPABASE_ANON_KEY']!,
  );
  runApp(const MyApp());
}

final GoRouter router = GoRouter(
  initialLocation: '/',
  redirect: (context, state) {
    final session = Supabase.instance.client.auth.currentSession;
    final isLoggedIn = session != null;
    final loc = state.matchedLocation;
    final isAuthRoute = loc == '/login' || loc == '/signup';
    final isSplash = loc == '/';

    // Public routes — accessible without login and in guest mode
    const publicRoutes = {
      '/home',
      '/product_detail',
      '/user_filtered_page_navigation',
      '/filtered_page_navigation',
      '/storefront_home',
    };

    if (isSplash) return null;

    // If user just logged in, clear guest mode
    if (isLoggedIn && GuestService.isGuest) {
      GuestService.exitGuestMode();
    }

    if (isLoggedIn && isAuthRoute) return '/home';

    // Allow guests to browse public routes
    if (GuestService.isGuest && publicRoutes.contains(loc)) {
      return null;
    }

    if (!isLoggedIn && !isAuthRoute && !publicRoutes.contains(loc)) {
      return '/login';
    }
    return null;
  },
  routes: [
    GoRoute(
      path: '/',
      name: 'splash',
      builder: (context, state) => const SplashPage(),
    ),
    GoRoute(
      path: '/login',
      name: 'login',
      builder: (context, state) => const LoginPage(),
    ),
    GoRoute(
      path: '/signup',
      name: 'signup',
      builder: (context, state) => const SignupPage(),
    ),
    GoRoute(
      path: '/home',
      name: 'home',
      builder: (context, state) => const HomePage(),
    ),
    GoRoute(
      path: '/profile',
      name: 'profile',
      builder: (context, state) => PersonalInformation(
        userUuid: (state.extra as String?) ?? Supabase.instance.client.auth.currentUser?.id ?? '',
      ),
    ),
    GoRoute(
      path: '/notifications',
      name: 'notifications',
      builder: (context, state) => const NotificationsPage(),
    ),
    GoRoute(
      path: '/admin_dashboard',
      name: 'admin_dashboard',
      builder: (context, state) => const AdminDashboard(),
    ),
    GoRoute(
      path: '/admin_personal_information',
      name: 'admin_personal_information',
      builder: (context, state) {
        String adminUuid;
        if (state.extra is Map<String, dynamic>) {
          adminUuid = (state.extra as Map<String, dynamic>)['adminUuid'] as String;
        } else if (state.extra is String) {
          adminUuid = state.extra as String;
        } else {
          adminUuid = '';
        }
        return AdminPersonalInformation(adminUuid: adminUuid);
      },
    ),
    GoRoute(
      path: '/filtered_page_navigation',
      name: 'filtered_page_navigation',
      builder: (context, state) {
        String categoryId;
        String categoryName;
        String? categoryPath;
        
        if (state.extra is Map<String, dynamic>) {
          final extra = state.extra as Map<String, dynamic>;
          categoryId = extra['categoryId'] as String? ?? '';
          categoryName = extra['categoryName'] as String? ?? '';
          categoryPath = extra['categoryPath'] as String?;
        } else {
          categoryId = '';
          categoryName = '';
          categoryPath = null;
        }
        
        return FilteredPageNavigation(
          categoryId: categoryId,
          categoryName: categoryName,
          categoryPath: categoryPath,
        );
      },
    ),
    GoRoute(
      path: '/cart',
      name: 'cart',
      builder: (context, state) => const CartPage(),
    ),
    GoRoute(
      path: '/checkout',
      name: 'checkout',
      builder: (context, state) => const CheckoutPage(),
    ),
    GoRoute(
      path: '/product_detail',
      name: 'product_detail',
      builder: (context, state) {
        final extra = state.extra as Map<String, dynamic>? ?? {};
        return ProductDetailPage(
          productData: extra['productData'] as Map<String, dynamic>? ?? {},
          categoryName: extra['categoryName'] as String? ?? '',
          originStorefrontUuid: extra['originStorefrontUuid'] as String?,
          originStorefrontName: extra['originStorefrontName'] as String?,
        );
      },
    ),
    GoRoute(
      path: '/user_filtered_page_navigation',
      name: 'user_filtered_page_navigation',
      builder: (context, state) {
        final extra = state.extra as Map<String, dynamic>? ?? {};
        return UserFilteredPageNavigation(
          categoryId: extra['categoryId'] as String? ?? '',
          categoryName: extra['categoryName'] as String? ?? '',
          categoryPath: extra['categoryPath'] as String?,
          selectedBrand: extra['selectedBrand'] as String? ?? '',
          storefrontUuid: extra['storefrontUuid'] as String?,
          storefrontName: extra['storefrontName'] as String?,
        );
      },
    ),
    GoRoute(
      path: '/order_history',
      name: 'order_history',
      builder: (context, state) => const OrderHistoryPage(),
    ),
    GoRoute(
      path: '/order_detail',
      name: 'order_detail',
      builder: (context, state) => OrderDetailPage(
        orderUuid: state.extra as String,
      ),
    ),
    GoRoute(
      path: '/wishlist',
      name: 'wishlist',
      builder: (context, state) => const WishlistPage(),
    ),
    GoRoute(
      path: '/settings',
      name: 'settings',
      builder: (context, state) => const SettingsPage(),
    ),
    GoRoute(
      path: '/storefront_home',
      name: 'storefront_home',
      builder: (context, state) {
        final extra = state.extra as Map<String, dynamic>? ?? {};
        return StorefrontHomePage(storefrontData: extra);
      },
    ),
  ],
);

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: themeController,
      builder: (context, _) {
        return MaterialApp.router(
          title: 'Shopperman',
          routerConfig: router,
          debugShowCheckedModeBanner: false,
          theme: ThemeController.lightTheme,
          darkTheme: ThemeController.darkTheme,
          themeMode: themeController.themeMode,
        );
      },
    );
  }
}
