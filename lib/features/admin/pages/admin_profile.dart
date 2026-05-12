import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AdminProfile extends StatefulWidget {
  final String? adminUuid;
  const AdminProfile({super.key, this.adminUuid});

  @override
  State<AdminProfile> createState() => _AdminProfileState();
}

class _AdminProfileState extends State<AdminProfile> {
  String? _pfpUrl;
  bool _pfpLoading = true;
  Map<String, dynamic>? profile;

  Future<void> _handleLogout() async {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
        contentPadding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
        actionsPadding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
        title: Row(children: [
          Container(width: 32, height: 32, decoration: BoxDecoration(color: const Color(0xFFFFF7ED), borderRadius: BorderRadius.circular(8)), child: const Icon(Icons.logout_rounded, size: 16, color: Color(0xFFF59E0B))),
          const SizedBox(width: 10),
          const Text('Системээс гарах?', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
        ]),
        content: const Text('Та системээс гарахдаа итгэлтэй байна уу?', style: TextStyle(fontSize: 13, color: Color(0xFF64748B))),
        actions: [
          OutlinedButton(
            style: OutlinedButton.styleFrom(foregroundColor: const Color(0xFF64748B), side: const BorderSide(color: Color(0xFFE2E8F0)), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
            onPressed: () async { context.pop(); },
            child: const Text('Буцах'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFF59E0B), foregroundColor: Colors.white, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
            onPressed: () async {
              await Supabase.instance.client.auth.signOut();
              if (mounted) context.go('/login');
            },
            child: const Text('Системээс гарах'),
          ),
        ],
      ),
    );
  }

  Future<void> fetchData() async {
    if (widget.adminUuid == null) {
      return;
    }
    try {
      final data = await Supabase.instance.client
        .from('system_admins')
        .select()
        .eq('uuid', widget.adminUuid!)
        .maybeSingle();
      setState(() {
        profile = data;
      });
    } catch (e) {
      debugPrint(e.toString());
    }
  }

  Future<void> _fetchPfp() async {
    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) return;
      
      final response = await Supabase.instance.client.storage
        .from('avatars')
        .createSignedUrl('${user.id}/profile.jpg', 60).timeout(const Duration(seconds: 5)).catchError((error) {
          if (error.statusCode == 404) {
            setState(() {
              _pfpUrl = null;
              _pfpLoading = false;
            });
            return '';
          }
          return '';
        });

      debugPrint(response.toString());

      setState(() {
        _pfpLoading = false;
      });

      if (!mounted) return;
      setState(() {
        _pfpUrl = response;
      });
    } catch (e) {
      debugPrint('Error fetching PFP: $e');
    }
  }
  
  Future<void> _showDeleteConfirmation() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
        contentPadding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
        actionsPadding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
        title: Row(children: [
          Container(width: 32, height: 32, decoration: BoxDecoration(color: const Color(0xFFFEF2F2), borderRadius: BorderRadius.circular(8)), child: const Icon(Icons.delete_forever_rounded, size: 16, color: Color(0xFFEF4444))),
          const SizedBox(width: 10),
          const Text('Бүртгэл устгах', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
        ]),
        content: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: const Color(0xFFFEF2F2), borderRadius: BorderRadius.circular(10), border: Border.all(color: const Color(0xFFFECACA))),
          child: const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.warning_amber_rounded, color: Color(0xFFEF4444), size: 18),
              SizedBox(width: 8),
              Expanded(child: Text('Та өөрийн бүртгэлийг бүр мөсөн устгахдаа итгэлтэй байна уу? Энэ үйлдлийг буцаах боломжгүй.', style: TextStyle(color: Color(0xFF7F1D1D), fontSize: 12))),
            ],
          ),
        ),
        actions: [
          OutlinedButton(
            style: OutlinedButton.styleFrom(foregroundColor: const Color(0xFF64748B), side: const BorderSide(color: Color(0xFFE2E8F0)), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Үгүй'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFEF4444), foregroundColor: Colors.white, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Устгах'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        
        if (widget.adminUuid != null) {
          try {
            await Supabase.instance.client
                .from('user_delete_requests')
                .insert({'user_uuid': widget.adminUuid});

            await Supabase.instance.client
              .from('system_admins')
              .delete()
              .eq('uuid', widget.adminUuid!);

            await Supabase.instance.client.storage.from('avatars').remove(['${widget.adminUuid}/profile.jpg']);

            await Supabase.instance.client.auth.signOut();
            
            debugPrint("Account deletion requested.");
          } catch (e) {
            debugPrint("Error requesting deletion: $e");
          }
        }

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Бүртгэл амжилттай устгагдлаа')),
          );
          context.go('/login');
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Алдаа гарлаа: $e')),
          );
        }
      }
    }
  }

  @override
  void initState() {
    super.initState();
    fetchData();
    _fetchPfp();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4FF),
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 230,
            pinned: true,
            backgroundColor: const Color(0xFF1E293B),
            automaticallyImplyLeading: false,
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFF1E293B), Color(0xFF2563EB)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: SafeArea(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const SizedBox(height: 16),
                      Container(
                        width: 84, height: 84,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withValues(alpha: 0.15),
                          border: Border.all(color: Colors.white.withValues(alpha: 0.6), width: 2.5),
                        ),
                        child: ClipOval(
                          child: _pfpLoading
                              ? const Padding(padding: EdgeInsets.all(22), child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                              : _pfpUrl != null
                                  ? Image.network(_pfpUrl!, fit: BoxFit.cover,
                                      errorBuilder: (_, _, _) => const Icon(Icons.person_rounded, size: 48, color: Colors.white))
                                  : const Icon(Icons.person_rounded, size: 48, color: Colors.white),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        profile?['name'] ?? 'Админ',
                        style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(12)),
                        child: const Text('Системийн Админ', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Container(width: 30, height: 30, decoration: BoxDecoration(color: const Color(0xFF2563EB).withValues(alpha: 0.12), borderRadius: BorderRadius.circular(8)), child: const Icon(Icons.manage_accounts_rounded, size: 15, color: Color(0xFF2563EB))),
                    const SizedBox(width: 8),
                    const Text('Тохиргоо', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Color(0xFF1E293B))),
                  ]),
                  const SizedBox(height: 12),
                  Container(
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), boxShadow: const [BoxShadow(color: Color(0x0A000000), blurRadius: 8, offset: Offset(0, 2))]),
                    child: Column(
                      children: [
                        _adminTile(Icons.person_outline_rounded, 'Хувийн мэдээлэл', 'Профайл засах', const Color(0xFF2563EB), isLast: false,
                            onTap: () => context.push('/admin_personal_information', extra: {'adminUuid': widget.adminUuid})),
                        _adminTile(Icons.settings_outlined, 'Тохиргоо', 'Апп тохиргоо', const Color(0xFF7C3AED), isLast: false,
                            onTap: () => context.push('/profile')),
                        _adminTile(Icons.history_rounded, 'Захиалгын түүх', 'Өмнөх захиалгууд', const Color(0xFF22C55E), isLast: true,
                            onTap: () {}),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(children: [
                    Container(width: 30, height: 30, decoration: BoxDecoration(color: const Color(0xFFEF4444).withValues(alpha: 0.12), borderRadius: BorderRadius.circular(8)), child: const Icon(Icons.warning_amber_rounded, size: 15, color: Color(0xFFEF4444))),
                    const SizedBox(width: 8),
                    const Text('Аюулгүй байдал', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Color(0xFF1E293B))),
                  ]),
                  const SizedBox(height: 12),
                  Container(
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), boxShadow: const [BoxShadow(color: Color(0x0A000000), blurRadius: 8, offset: Offset(0, 2))]),
                    child: Column(
                      children: [
                        _adminTile(Icons.delete_forever_rounded, 'Бүртгэл устгах', 'Бүр мөсөн устгах', const Color(0xFFEF4444), isLast: false,
                            onTap: _showDeleteConfirmation),
                        _adminTile(Icons.logout_rounded, 'Системээс гарах', 'Гарах', const Color(0xFFF59E0B), isLast: true,
                            onTap: _handleLogout),
                      ],
                    ),
                  ),
                  const SizedBox(height: 80),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _adminTile(IconData icon, String title, String subtitle, Color color,
      {required bool isLast, required VoidCallback onTap}) {
    return Column(
      children: [
        ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          leading: Container(
            width: 38, height: 38,
            decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, size: 18, color: color),
          ),
          title: Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFF1E293B))),
          subtitle: Text(subtitle, style: const TextStyle(fontSize: 12, color: Color(0xFF94A3B8))),
          trailing: Container(
            width: 28, height: 28,
            decoration: BoxDecoration(color: const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(8)),
            child: const Icon(Icons.chevron_right_rounded, size: 16, color: Color(0xFF64748B)),
          ),
          onTap: onTap,
        ),
        if (!isLast) const Divider(height: 1, indent: 70, color: Color(0xFFF1F5F9)),
      ],
    );
  }
}
