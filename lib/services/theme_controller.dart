import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ThemeController extends ChangeNotifier {
  ThemeController() {
    _loadFromPrefs();
  }

  static const _key = 'app_theme';

  ThemeMode _themeMode = ThemeMode.light;
  ThemeMode get themeMode => _themeMode;

  bool get isDark => _themeMode == ThemeMode.dark;

  // ── Light theme ─────────────────────────────────────────────────────────
  static final ThemeData lightTheme = ThemeData(
    brightness: Brightness.light,
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: const Color(0xFF2563EB),
      brightness: Brightness.light,
    ),
    scaffoldBackgroundColor: const Color(0xFFF0F4FF),
    appBarTheme: const AppBarTheme(
      backgroundColor: Color(0xFF1E293B),
      foregroundColor: Colors.white,
      elevation: 0,
    ),
    cardColor: Colors.white,
    dividerColor: const Color(0xFFF1F5F9),
  );

  // ── Dark theme ──────────────────────────────────────────────────────────
  static final ThemeData darkTheme = ThemeData(
    brightness: Brightness.dark,
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: const Color(0xFF2563EB),
      brightness: Brightness.dark,
    ),
    scaffoldBackgroundColor: const Color(0xFF0F172A),
    appBarTheme: const AppBarTheme(
      backgroundColor: Color(0xFF1E293B),
      foregroundColor: Colors.white,
      elevation: 0,
    ),
    cardColor: const Color(0xFF1E293B),
    dividerColor: const Color(0xFF334155),
  );

  // ── Public API ──────────────────────────────────────────────────────────
  Future<void> setTheme(ThemeMode mode) async {
    if (_themeMode == mode) return;
    _themeMode = mode;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, mode == ThemeMode.dark ? 'dark' : 'light');
  }

  Future<void> toggle() async {
    await setTheme(isDark ? ThemeMode.light : ThemeMode.dark);
  }

  /// Call after successful login to sync the persisted server preference.
  Future<void> loadFromProfile(String userUuid) async {
    try {
      final data = await Supabase.instance.client
          .from('profiles')
          .select('app_theme')
          .eq('uuid', userUuid)
          .maybeSingle();
      if (data != null) {
        final theme = data['app_theme'] as String? ?? 'light';
        await setTheme(theme == 'dark' ? ThemeMode.dark : ThemeMode.light);
      }
    } catch (_) {
      // Silently fall back to local pref
    }
  }

  /// Persist current choice to server profile.
  Future<void> saveToProfile(String userUuid) async {
    try {
      await Supabase.instance.client.from('profiles').update({
        'app_theme': isDark ? 'dark' : 'light',
      }).eq('uuid', userUuid);
    } catch (_) {
      // Best-effort; local pref is the source of truth at runtime.
    }
  }

  // ── Private ─────────────────────────────────────────────────────────────
  Future<void> _loadFromPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final value = prefs.getString(_key);
    _themeMode = value == 'dark' ? ThemeMode.dark : ThemeMode.light;
    notifyListeners();
  }
}
