import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shopperman_mobile/features/admin/widgets/product_tile.dart';
import 'package:shopperman_mobile/features/admin/widgets/catalogue_tree.dart';
import 'package:shopperman_mobile/features/catalog/widgets/brands_strip.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _selectedIndex = 0;
  String? _userUuid;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final state = GoRouterState.of(context);
    _userUuid = state.extra as String?;
  }

  List<Widget> _pages() {
    return [
      const _DashboardPage(),
      const _SearchPage(),
      ProfilePage(userUuid: _userUuid),
    ];
  }

  void _onItemTapped(int index) {
    setState(() => _selectedIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4FF),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E293B),
        elevation: 0,
        automaticallyImplyLeading: false,
        titleSpacing: 0,
        title: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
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
                    const Text('shopperman', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w800, letterSpacing: 0.3)),
                    Text('бараа нэмнэ.', style: TextStyle(color: Colors.white.withValues(alpha: 0.6), fontSize: 10)),
                  ],
                ),
              ]),
              Row(children: [
                _iconBtn(Icons.search_rounded, () {}),
                const SizedBox(width: 6),
                _iconBtn(Icons.notifications_outlined, () => context.push('/notifications')),
                const SizedBox(width: 6),
                _iconBtn(Icons.shopping_cart_outlined, () => context.push('/cart')),
              ]),
            ],
          ),
        ),
      ),
      body: _pages()[_selectedIndex],
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          boxShadow: [BoxShadow(color: Color(0x15000000), blurRadius: 16, offset: Offset(0, -2))],
        ),
        child: BottomNavigationBar(
          backgroundColor: Colors.white,
          selectedItemColor: const Color(0xFF2563EB),
          unselectedItemColor: const Color(0xFF94A3B8),
          selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 11),
          unselectedLabelStyle: const TextStyle(fontSize: 11),
          selectedIconTheme: const IconThemeData(size: 26),
          unselectedIconTheme: const IconThemeData(size: 22),
          elevation: 0,
          currentIndex: _selectedIndex,
          onTap: _onItemTapped,
          type: BottomNavigationBarType.fixed,
          items: const [
            BottomNavigationBarItem(icon: Icon(Icons.home_rounded), label: 'Нүүр'),
            BottomNavigationBarItem(icon: Icon(Icons.shopping_basket_rounded), label: 'Дэлгүүр хэсэх'),
            BottomNavigationBarItem(icon: Icon(Icons.person_rounded), label: 'Бүртгэл'),
          ],
        ),
      ),
    );
  }

  Widget _iconBtn(IconData icon, VoidCallback onTap) => GestureDetector(
    onTap: onTap,
    child: Container(
      width: 34, height: 34,
      decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(9)),
      child: Icon(icon, color: Colors.white, size: 18),
    ),
  );
}

class _DashboardPage extends StatelessWidget {
  const _DashboardPage();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4FF),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Row(children: [
              Expanded(
                child: GestureDetector(
                  onTap: () => _showFilterDialog(context),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: const Color(0xFF2563EB),
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [BoxShadow(color: const Color(0xFF2563EB).withValues(alpha: 0.3), blurRadius: 8, offset: const Offset(0, 3))],
                    ),
                    child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Icon(Icons.filter_list_rounded, color: Colors.white, size: 18),
                      SizedBox(width: 6),
                      Text('Шүүлт', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 14)),
                    ]),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: GestureDetector(
                  onTap: () {},
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF59E0B),
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [BoxShadow(color: const Color(0xFFF59E0B).withValues(alpha: 0.3), blurRadius: 8, offset: const Offset(0, 3))],
                    ),
                    child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Icon(Icons.local_offer_rounded, color: Colors.white, size: 18),
                      SizedBox(width: 6),
                      Text('Хямдрал', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 14)),
                    ]),
                  ),
                ),
              ),
            ]),
          ),
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                childAspectRatio: 0.72,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
              ),
              itemCount: 6,
              itemBuilder: (_, index) => const ProductBriefDescriptionTile(),
            ),
          ),
        ],
      ),
    );
  }

  void _showFilterDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
        contentPadding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
        actionsPadding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
        title: Row(children: [
          Container(width: 32, height: 32, decoration: BoxDecoration(color: const Color(0xFFDBEAFE), borderRadius: BorderRadius.circular(8)), child: const Icon(Icons.filter_list_rounded, size: 16, color: Color(0xFF2563EB))),
          const SizedBox(width: 10),
          const Text('Шүүлт', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
        ]),
        content: const Text('Шүүлтийн сонголтууд энд байх болно', style: TextStyle(fontSize: 13, color: Color(0xFF64748B))),
        actions: [
          OutlinedButton(
            style: OutlinedButton.styleFrom(foregroundColor: const Color(0xFF64748B), side: const BorderSide(color: Color(0xFFE2E8F0)), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
            onPressed: () => Navigator.pop(context),
            child: const Text('Болих'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF2563EB), foregroundColor: Colors.white, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
            onPressed: () => Navigator.pop(context),
            child: const Text('Хадгалах'),
          ),
        ],
      ),
    );
  }
}

class _SearchPage extends StatefulWidget {
  const _SearchPage();

  @override
  State<_SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<_SearchPage> with SingleTickerProviderStateMixin {
  bool _isBrandSearch = true;
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4FF),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
            child: Row(children: [
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _isBrandSearch = true),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: _isBrandSearch ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Icon(Icons.store_rounded, size: 15, color: _isBrandSearch ? Colors.white : const Color(0xFF64748B)),
                      const SizedBox(width: 5),
                      Text('Брэнд', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: _isBrandSearch ? Colors.white : const Color(0xFF64748B))),
                    ]),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _isBrandSearch = false),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: !_isBrandSearch ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Icon(Icons.category_rounded, size: 15, color: !_isBrandSearch ? Colors.white : const Color(0xFF64748B)),
                      const SizedBox(width: 5),
                      Text('Категори', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: !_isBrandSearch ? Colors.white : const Color(0xFF64748B))),
                    ]),
                  ),
                ),
              ),
            ]),
          ),
          Expanded(
            child: _isBrandSearch
                ? const UserBrandsToProduct()
                : CategoryInfoWidget(
                    onLeafTap: (id, name, path) => context.push(
                      '/user_filtered_page_navigation',
                      extra: {
                        'categoryId': id,
                        'categoryName': name,
                        'categoryPath': path,
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _CartPage extends StatelessWidget {
  const _CartPage();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4FF),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E293B),
        elevation: 0,
        title: const Text('Сагс', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 18)),
      ),
      body: Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 72, height: 72,
            decoration: BoxDecoration(color: const Color(0xFFDBEAFE), borderRadius: BorderRadius.circular(20)),
            child: const Icon(Icons.shopping_cart_outlined, size: 36, color: Color(0xFF2563EB)),
          ),
          const SizedBox(height: 16),
          const Text('Таны хоосон байна', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Color(0xFF1E293B))),
          const SizedBox(height: 6),
          const Text('Бүтээгдэхүүн нэмээрээгүй байна', style: TextStyle(fontSize: 13, color: Color(0xFF64748B))),
        ]),
      ),
    );
  }
}

class ProfilePage extends StatefulWidget {
  final String? userUuid;
  const ProfilePage({super.key, this.userUuid});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  String? _pfpUrl;
  bool _pfpLoading = true;
  Map<String, dynamic>? profile;
  Future<void> _handleLogout() async {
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
          const Text('Системээс гарах?', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
        ]),
        content: const Text('Та системээс гарахдаа итгэлтэй байна уу?', style: TextStyle(fontSize: 13, color: Color(0xFF64748B))),
        actions: [
          OutlinedButton(
            style: OutlinedButton.styleFrom(foregroundColor: const Color(0xFF64748B), side: const BorderSide(color: Color(0xFFE2E8F0)), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Буцах'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFEF4444), foregroundColor: Colors.white, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
            onPressed: () async {
              Navigator.of(ctx).pop();
              await Supabase.instance.client.auth.signOut();
              if (mounted) context.go('/login');
            },
            child: const Text('Гарах'),
          ),
        ],
      ),
    );
  }

  Future<void> fetchData() async {
    if (widget.userUuid == null) {
      return;
    }
    try {
      final data = await Supabase.instance.client
        .from('profiles')
        .select()
        .eq('uuid', widget.userUuid!)
        .maybeSingle();

      print(data);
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
          Container(width: 32, height: 32, decoration: BoxDecoration(color: const Color(0xFFFEF2F2), borderRadius: BorderRadius.circular(8)), child: const Icon(Icons.delete_rounded, size: 16, color: Color(0xFFEF4444))),
          const SizedBox(width: 10),
          const Flexible(child: Text('Бүртгэл устгах', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700))),
        ]),
        content: const Text('Та өөрийн бүртгэлийг бүр мөсөн устгахдаа итгэлтэй байна уу? Энэ үйлдлийг буцаах боломжгүй.', style: TextStyle(fontSize: 13, color: Color(0xFF64748B))),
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
        
        if (widget.userUuid != null) {
          try {
            await Supabase.instance.client
                .from('user_delete_requests')
                .insert({'user_uuid': widget.userUuid});

            await Supabase.instance.client
              .from('profiles')
              .delete()
              .eq('uuid', widget.userUuid!);

            await Supabase.instance.client.storage.from('avatars').remove(['${widget.userUuid}/profile.jpg']);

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
    final name = profile?['name'] as String? ?? '';
    final displayName = name.isNotEmpty ? name : 'Хэрэглэгч';
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4FF),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E293B),
        elevation: 0,
        automaticallyImplyLeading: false,
        title: const Text('Бүртгэл', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 18)),
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF1E293B), Color(0xFF2563EB)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
              child: Column(children: [
                Container(
                  width: 88, height: 88,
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
                                errorBuilder: (_, _, _) => const Icon(Icons.person_rounded, size: 52, color: Colors.white))
                            : const Icon(Icons.person_rounded, size: 52, color: Colors.white),
                  ),
                ),
                const SizedBox(height: 12),
                Text(displayName, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(12)),
                  child: const Text('Хэрэглэгч', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
                ),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
              child: Column(children: [
                _profileCard([
                  _profileTile(Icons.person_outline_rounded, 'Хувийн мэдээлэл', const Color(0xFF2563EB), isLast: false, onTap: () {
                    context.push('/profile', extra: widget.userUuid).then((_) => _fetchPfp());
                  }),
                  _profileTile(Icons.settings_outlined, 'Тохиргоо', const Color(0xFF7C3AED), isLast: false, onTap: () {
                    context.push('/profile');
                  }),
                  _profileTile(Icons.history_rounded, 'Захиалгын түүх', const Color(0xFF22C55E), isLast: true, onTap: () {}),
                ]),
                const SizedBox(height: 16),
                _profileCard([
                  _profileTile(Icons.delete_outline_rounded, 'Бүртгэл устгах', const Color(0xFFEF4444), isLast: false, onTap: _showDeleteConfirmation),
                  _profileTile(Icons.logout_rounded, 'Системээс гарах', const Color(0xFFF59E0B), isLast: true, onTap: _handleLogout),
                ]),
                const SizedBox(height: 60),
              ]),
            ),
          ],
        ),
      ),
    );
  }

  Widget _profileCard(List<Widget> children) => Container(
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      boxShadow: const [BoxShadow(color: Color(0x0A000000), blurRadius: 8, offset: Offset(0, 2))],
    ),
    child: Column(children: children),
  );

  Widget _profileTile(IconData icon, String title, Color color, {required bool isLast, required VoidCallback onTap}) {
    return Column(children: [
      ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        leading: Container(
          width: 38, height: 38,
          decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
          child: Icon(icon, size: 18, color: color),
        ),
        title: Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFF1E293B))),
        trailing: const Icon(Icons.chevron_right_rounded, size: 16, color: Color(0xFF94A3B8)),
        onTap: onTap,
      ),
      if (!isLast) const Divider(height: 1, indent: 70, color: Color(0xFFF1F5F9)),
    ]);
  }
}
