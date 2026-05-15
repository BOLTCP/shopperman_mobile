import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4FF),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E293B),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded, color: Colors.white, size: 20),
          onPressed: () => context.pop(),
        ),
        title: const Text('Тохиргоо', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 18)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 40),
        children: [
          _sectionLabel('Бүртгэл', Icons.person_rounded, const Color(0xFF2563EB)),
          const SizedBox(height: 8),
          _card([
            _switchTile(Icons.notifications_rounded, 'Мэдэгдэл', 'Пуш мэдэгдэл хүлээн авах', const Color(0xFF2563EB), true, (_) {}),
            _divider(),
            _navTile(Icons.language_rounded, 'Хэл', 'Монгол', const Color(0xFF7C3AED), () {}),
            _divider(),
            _switchTile(Icons.dark_mode_rounded, 'Хар гарнал', 'Хар гарнал ашиглах', const Color(0xFF475569), false, (_) {}),
          ]),
          const SizedBox(height: 20),
          _sectionLabel('Нууцлал & Аюлгуур', Icons.shield_rounded, const Color(0xFF22C55E)),
          const SizedBox(height: 8),
          _card([
            _navTile(Icons.lock_rounded, 'Нууц үг өөрчлөх', null, const Color(0xFF22C55E), () {}),
            _divider(),
            _switchTile(Icons.fingerprint_rounded, 'Биометр нэвтрэлт', 'Хуруу дараалт / нүүр таних', const Color(0xFF22C55E), false, (_) {}),
            _divider(),
            _navTile(Icons.privacy_tip_rounded, 'Нууцлалын бодлого', null, const Color(0xFF22C55E), () {}),
            _divider(),
            _navTile(Icons.description_rounded, 'Үйлчилгээний нөхцөл', null, const Color(0xFF22C55E), () {}),
          ]),
          const SizedBox(height: 20),
          _sectionLabel('Дэмжлэлгээ', Icons.help_rounded, const Color(0xFFF59E0B)),
          const SizedBox(height: 8),
          _card([
            _navTile(Icons.help_outline_rounded, 'Тусламжлахын төв', null, const Color(0xFFF59E0B), () {}),
            _divider(),
            _navTile(Icons.contact_support_rounded, 'Холбоо барих', null, const Color(0xFFF59E0B), () {}),
            _divider(),
            _navTile(Icons.info_outline_rounded, 'Тухай', 'Version 1.0.0', const Color(0xFFF59E0B), () {}),
          ]),
          const SizedBox(height: 20),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              boxShadow: const [BoxShadow(color: Color(0x0A000000), blurRadius: 8, offset: Offset(0, 2))],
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
              onTap: () => showDialog(
                context: context,
                builder: (context) => AlertDialog(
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
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Болих'),
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFEF4444), foregroundColor: Colors.white, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                      onPressed: () async {
                        Navigator.pop(context);
                        await Supabase.instance.client.auth.signOut();
                        if (context.mounted) context.go('/login');
                      },
                      child: const Text('Гарах'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionLabel(String title, IconData icon, Color color) {
    return Row(children: [
      Container(
        width: 28, height: 28,
        decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(7)),
        child: Icon(icon, size: 14, color: color),
      ),
      const SizedBox(width: 8),
      Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF1E293B))),
    ]);
  }

  Widget _card(List<Widget> children) => Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: const [BoxShadow(color: Color(0x0A000000), blurRadius: 8, offset: Offset(0, 2))],
        ),
        child: Column(children: children),
      );

  Widget _divider() => const Divider(height: 1, indent: 62, color: Color(0xFFF1F5F9));

  Widget _navTile(IconData icon, String title, String? subtitle, Color color, VoidCallback onTap) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      leading: Container(
        width: 36, height: 36,
        decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
        child: Icon(icon, size: 17, color: color),
      ),
      title: Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFF1E293B))),
      subtitle: subtitle != null ? Text(subtitle, style: const TextStyle(fontSize: 12, color: Color(0xFF94A3B8))) : null,
      trailing: const Icon(Icons.chevron_right_rounded, size: 16, color: Color(0xFF94A3B8)),
      onTap: onTap,
    );
  }

  Widget _switchTile(IconData icon, String title, String subtitle, Color color, bool value, ValueChanged<bool> onChanged) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      leading: Container(
        width: 36, height: 36,
        decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
        child: Icon(icon, size: 17, color: color),
      ),
      title: Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFF1E293B))),
      subtitle: Text(subtitle, style: const TextStyle(fontSize: 12, color: Color(0xFF94A3B8))),
      trailing: Switch(
        value: value,
        onChanged: onChanged,
        activeThumbColor: const Color(0xFF2563EB),
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  final String title;

  const SectionHeader({super.key, required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: Colors.grey[700],
        ),
      ),
    );
  }
}
