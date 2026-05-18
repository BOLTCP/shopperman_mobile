import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class GuestService {
  static bool _isGuest = false;

  static bool get isGuest => _isGuest;

  static void enterGuestMode() => _isGuest = true;

  static void exitGuestMode() => _isGuest = false;

  static bool get isLoggedIn =>
      !_isGuest &&
      Supabase.instance.client.auth.currentSession != null;

  /// Returns true if the user can proceed, false if they need to log in.
  static bool requireAuth(BuildContext context, {String? message}) {
    if (isLoggedIn) return true;

    showLoginPrompt(context, message: message);
    return false;
  }

  static void showLoginPrompt(BuildContext context, {String? message}) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
        contentPadding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
        actionsPadding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
        title: Row(children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: const Color(0xFFEFF6FF),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.login_rounded, size: 16, color: Color(0xFF2563EB)),
          ),
          const SizedBox(width: 10),
          const Text('Нэвтрэх шаардлагатай', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
        ]),
        content: Text(
          message ?? 'Энэ үйлдлийг ашиглахын тулд нэвтэрнэ үү.',
          style: const TextStyle(fontSize: 13, color: Color(0xFF64748B)),
        ),
        actions: [
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFF64748B),
              side: const BorderSide(color: Color(0xFFE2E8F0)),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Буцах'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2563EB),
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () {
              Navigator.of(ctx).pop();
              exitGuestMode();
              context.go('/login');
            },
            child: const Text('Нэвтрэх'),
          ),
        ],
      ),
    );
  }
}
