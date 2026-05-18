import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shopperman_mobile/main.dart' show themeController;

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  bool _notificationsEnabled = true;
  String _defaultCurrency = 'MNT';
  bool _loading = true;

  String? get _userUuid => Supabase.instance.client.auth.currentUser?.id;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    if (_userUuid == null) {
      setState(() => _loading = false);
      return;
    }
    try {
      final data = await Supabase.instance.client
          .from('profiles')
          .select('app_theme, notifications_enabled, default_currency')
          .eq('uuid', _userUuid!)
          .maybeSingle();
      if (data != null && mounted) {
        setState(() {
          _notificationsEnabled = data['notifications_enabled'] as bool? ?? true;
          _defaultCurrency = data['default_currency'] as String? ?? 'MNT';
        });
      }
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _updateProfile(Map<String, dynamic> fields) async {
    if (_userUuid == null) return;
    try {
      await Supabase.instance.client
          .from('profiles')
          .update(fields)
          .eq('uuid', _userUuid!);
    } catch (_) {}
  }

  // ── Dark mode ───────────────────────────────────────────────────────────
  Future<void> _onThemeToggle(bool dark) async {
    await themeController.setTheme(dark ? ThemeMode.dark : ThemeMode.light);
    await _updateProfile({'app_theme': dark ? 'dark' : 'light'});
  }

  // ── Notifications ───────────────────────────────────────────────────────
  Future<void> _onNotificationsToggle(bool value) async {
    setState(() => _notificationsEnabled = value);
    await _updateProfile({'notifications_enabled': value});
  }

  // ── Currency picker ─────────────────────────────────────────────────────
  Future<void> _pickCurrency() async {
    const currencies = ['MNT', 'USD', 'EUR', 'CNY', 'KRW', 'JPY'];
    final picked = await showModalBottomSheet<String>(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Text('Валют сонгох', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            ),
            ...currencies.map((c) => ListTile(
                  leading: Icon(Icons.monetization_on_rounded, color: c == _defaultCurrency ? const Color(0xFF2563EB) : const Color(0xFF94A3B8), size: 20),
                  title: Text(c, style: TextStyle(fontWeight: c == _defaultCurrency ? FontWeight.w700 : FontWeight.w500)),
                  trailing: c == _defaultCurrency ? const Icon(Icons.check_circle_rounded, color: Color(0xFF2563EB), size: 20) : null,
                  onTap: () => Navigator.pop(ctx, c),
                )),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (picked != null && picked != _defaultCurrency) {
      setState(() => _defaultCurrency = picked);
      await _updateProfile({'default_currency': picked});
    }
  }

  // ── Change password ─────────────────────────────────────────────────────
  Future<void> _handleChangePassword() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user?.email == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
        contentPadding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
        actionsPadding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
        title: Row(children: [
          Container(width: 32, height: 32, decoration: BoxDecoration(color: const Color(0xFFEFF6FF), borderRadius: BorderRadius.circular(8)), child: const Icon(Icons.lock_reset_rounded, size: 16, color: Color(0xFF22C55E))),
          const SizedBox(width: 10),
          const Text('Нууц үг өөрчлөх', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
        ]),
        content: Text('${user!.email} хаяг руу нууц үг сэргээх линк илгээх үү?', style: const TextStyle(fontSize: 13, color: Color(0xFF64748B))),
        actions: [
          OutlinedButton(
            style: OutlinedButton.styleFrom(foregroundColor: const Color(0xFF64748B), side: const BorderSide(color: Color(0xFFE2E8F0)), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Болих'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF22C55E), foregroundColor: Colors.white, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Илгээх'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      try {
        await Supabase.instance.client.auth.resetPasswordForEmail(user!.email!);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Нууц үг сэргээх линк илгээгдлээ'), backgroundColor: Color(0xFF059669), behavior: SnackBarBehavior.floating));
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Алдаа: $e'), backgroundColor: const Color(0xFFEF4444), behavior: SnackBarBehavior.floating));
        }
      }
    }
  }

  // ── Logout ──────────────────────────────────────────────────────────────
  void _handleLogout() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
        contentPadding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
        actionsPadding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
        title: Row(children: [
          Container(width: 32, height: 32, decoration: BoxDecoration(color: const Color(0xFFFEF2F2), borderRadius: BorderRadius.circular(8)), child: const Icon(Icons.logout_rounded, size: 16, color: Color(0xFFEF4444))),
          const SizedBox(width: 10),
          const Text('Системээс гарах', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
        ]),
        content: const Text('Та системээс гарахдаа итгэлтэй байна уу?', style: TextStyle(fontSize: 13, color: Color(0xFF64748B))),
        actions: [
          OutlinedButton(
            style: OutlinedButton.styleFrom(foregroundColor: const Color(0xFF64748B), side: const BorderSide(color: Color(0xFFE2E8F0)), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Болих'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFEF4444), foregroundColor: Colors.white, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
            onPressed: () async {
              Navigator.pop(ctx);
              await Supabase.instance.client.auth.signOut();
              if (mounted) context.go('/login');
            },
            child: const Text('Гарах'),
          ),
        ],
      ),
    );
  }

  // ── About dialog ────────────────────────────────────────────────────────
  void _showAbout() {
    showAboutDialog(
      context: context,
      applicationName: 'Shopperman',
      applicationVersion: '1.0.0',
      applicationIcon: Container(
        width: 48, height: 48,
        decoration: BoxDecoration(color: const Color(0xFF2563EB), borderRadius: BorderRadius.circular(12)),
        child: const Icon(Icons.shopping_bag_rounded, color: Colors.white, size: 28),
      ),
      children: const [Text('Shopperman — таны худалдан авалтын туслах.')],
    );
  }

  // ── Build ───────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final isDark = themeController.isDark;
    final bgColor = Theme.of(context).scaffoldBackgroundColor;
    final cardColor = Theme.of(context).cardColor;
    final titleColor = isDark ? Colors.white : const Color(0xFF1E293B);
    final subtitleColor = isDark ? const Color(0xFF94A3B8) : const Color(0xFF94A3B8);
    final dividerColor = isDark ? const Color(0xFF334155) : const Color(0xFFF1F5F9);

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E293B),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded, color: Colors.white, size: 20),
          onPressed: () => context.pop(),
        ),
        title: const Text('Тохиргоо', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 18)),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 40),
              children: [
                // ── Appearance & General ──
                _sectionLabel('Ерөнхий', Icons.tune_rounded, const Color(0xFF2563EB), titleColor),
                const SizedBox(height: 8),
                _card(cardColor, [
                  _switchTile(Icons.dark_mode_rounded, 'Харанхуй горим', 'Харанхуй горим ашиглах', const Color(0xFF475569), isDark, _onThemeToggle, titleColor, subtitleColor),
                  _dividerW(dividerColor),
                  _switchTile(Icons.notifications_rounded, 'Мэдэгдэл', 'Пуш мэдэгдэл хүлээн авах', const Color(0xFF2563EB), _notificationsEnabled, _onNotificationsToggle, titleColor, subtitleColor),
                  _dividerW(dividerColor),
                  _navTile(Icons.monetization_on_rounded, 'Валют', _defaultCurrency, const Color(0xFF7C3AED), _pickCurrency, titleColor, subtitleColor),
                  _dividerW(dividerColor),
                  _navTile(Icons.language_rounded, 'Хэл', 'Монгол', const Color(0xFF7C3AED), () {}, titleColor, subtitleColor),
                ]),

                const SizedBox(height: 20),

                // ── Privacy & Security ──
                _sectionLabel('Нууцлал & Аюулгүй байдал', Icons.shield_rounded, const Color(0xFF22C55E), titleColor),
                const SizedBox(height: 8),
                _card(cardColor, [
                  _navTile(Icons.lock_rounded, 'Нууц үг өөрчлөх', null, const Color(0xFF22C55E), _handleChangePassword, titleColor, subtitleColor),
                  _dividerW(dividerColor),
                  _navTile(Icons.privacy_tip_rounded, 'Нууцлалын бодлого', null, const Color(0xFF22C55E), () {}, titleColor, subtitleColor),
                  _dividerW(dividerColor),
                  _navTile(Icons.description_rounded, 'Үйлчилгээний нөхцөл', null, const Color(0xFF22C55E), () {}, titleColor, subtitleColor),
                ]),

                const SizedBox(height: 20),

                // ── Support ──
                _sectionLabel('Дэмжлэг', Icons.help_rounded, const Color(0xFFF59E0B), titleColor),
                const SizedBox(height: 8),
                _card(cardColor, [
                  _navTile(Icons.help_outline_rounded, 'Тусламжийн төв', null, const Color(0xFFF59E0B), () {}, titleColor, subtitleColor),
                  _dividerW(dividerColor),
                  _navTile(Icons.contact_support_rounded, 'Холбоо барих', null, const Color(0xFFF59E0B), () {}, titleColor, subtitleColor),
                  _dividerW(dividerColor),
                  _navTile(Icons.info_outline_rounded, 'Тухай', 'Version 1.0.0', const Color(0xFFF59E0B), _showAbout, titleColor, subtitleColor),
                ]),

                const SizedBox(height: 20),

                // ── Logout ──
                Container(
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 2))],
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    leading: Container(
                      width: 38, height: 38,
                      decoration: BoxDecoration(color: const Color(0xFFFEF2F2), borderRadius: BorderRadius.circular(10)),
                      child: const Icon(Icons.logout_rounded, size: 18, color: Color(0xFFEF4444)),
                    ),
                    title: const Text('Системээс гарах', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFFEF4444))),
                    trailing: const Icon(Icons.chevron_right_rounded, size: 18, color: Color(0xFFEF4444)),
                    onTap: _handleLogout,
                  ),
                ),
              ],
            ),
    );
  }

  // ── Helpers ─────────────────────────────────────────────────────────────

  Widget _sectionLabel(String title, IconData icon, Color color, Color textColor) {
    return Row(children: [
      Container(
        width: 28, height: 28,
        decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(7)),
        child: Icon(icon, size: 14, color: color),
      ),
      const SizedBox(width: 8),
      Text(title, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: textColor)),
    ]);
  }

  Widget _card(Color cardColor, List<Widget> children) => Container(
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 2))],
        ),
        child: Column(children: children),
      );

  Widget _dividerW(Color color) => Divider(height: 1, indent: 62, color: color);

  Widget _navTile(IconData icon, String title, String? subtitle, Color color, VoidCallback onTap, Color titleColor, Color subtitleColor) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      leading: Container(
        width: 36, height: 36,
        decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
        child: Icon(icon, size: 17, color: color),
      ),
      title: Text(title, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: titleColor)),
      subtitle: subtitle != null ? Text(subtitle, style: TextStyle(fontSize: 12, color: subtitleColor)) : null,
      trailing: Icon(Icons.chevron_right_rounded, size: 16, color: subtitleColor),
      onTap: onTap,
    );
  }

  Widget _switchTile(IconData icon, String title, String subtitle, Color color, bool value, ValueChanged<bool> onChanged, Color titleColor, Color subtitleColor) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      leading: Container(
        width: 36, height: 36,
        decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
        child: Icon(icon, size: 17, color: color),
      ),
      title: Text(title, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: titleColor)),
      subtitle: Text(subtitle, style: TextStyle(fontSize: 12, color: subtitleColor)),
      trailing: Switch(
        value: value,
        onChanged: onChanged,
        activeThumbColor: const Color(0xFF2563EB),
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
    );
  }
}
