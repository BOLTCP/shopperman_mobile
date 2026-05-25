import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shopperman_mobile/features/admin/widgets/catalogue_tree.dart';
import 'package:shopperman_mobile/features/catalog/widgets/brands_strip.dart';
import 'package:shopperman_mobile/features/catalog/widgets/product_tile.dart';
import 'package:shopperman_mobile/services/guest_service.dart';
import 'package:shopperman_mobile/services/payment_service.dart';
import 'package:shopperman_mobile/services/product_service.dart';
import 'package:shopperman_mobile/services/wishlist_service.dart';
import 'package:shopperman_mobile/shared/widgets/payment_choice_dialog.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _selectedIndex = 0;
  String? _userUuid;
  bool _showSearch = false;
  bool _searchByTag = false;
  final TextEditingController _searchCtrl = TextEditingController();
  List<Map<String, dynamic>> _searchResults = [];
  bool _searching = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final state = GoRouterState.of(context);
    _userUuid = state.extra as String?;
  }

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<Widget> _pages() {
    return [
      const _DashboardPage(),
      const _SearchPage(),
      ProfilePage(userUuid: _userUuid),
    ];
  }

  void _onItemTapped(int index) {
    // Require login for profile tab
    if (index == 2 && !GuestService.isLoggedIn) {
      GuestService.showLoginPrompt(context, message: 'Бүртгэл хэсгийг ашиглахын тулд нэвтэрнэ үү.');
      return;
    }
    setState(() => _selectedIndex = index);
  }

  Future<void> _performSearch(String query) async {

    if (query.trim().isEmpty) {
      setState(() { _searchResults = []; _searching = false; });
      return;
    }
    setState(() => _searching = true);
    try {
      final results = _searchByTag
          ? await ProductService.searchProductsByTag(query.trim())
          : await ProductService.searchProducts(query.trim());
      if (mounted) setState(() { _searchResults = results; _searching = false; });
    } catch (_) {
      if (mounted) setState(() => _searching = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E293B),
        elevation: 0,
        automaticallyImplyLeading: false,
        titleSpacing: 0,
        title: _showSearch
            ? Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(children: [
                  GestureDetector(
                    onTap: () => setState(() { _showSearch = false; _searchResults = []; _searchCtrl.clear(); }),
                    child: const Icon(Icons.arrow_back_ios_rounded, color: Colors.white, size: 18),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Container(
                      height: 36,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: TextField(
                        controller: _searchCtrl,
                        autofocus: true,
                        style: const TextStyle(color: Colors.white, fontSize: 14),
                        decoration: InputDecoration(
                          hintText: _searchByTag ? 'Таг хайх...' : 'Бүтээгдэхүүн хайх...',
                          hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.5), fontSize: 13),
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          isDense: true,
                          suffixIcon: IconButton(
                            icon: const Icon(Icons.search, color: Colors.white70, size: 18),
                            onPressed: () => _performSearch(_searchCtrl.text),
                          ),
                        ),
                        onSubmitted: _performSearch,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () {
                      setState(() => _searchByTag = !_searchByTag);
                      if (_searchCtrl.text.isNotEmpty) _performSearch(_searchCtrl.text);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                      decoration: BoxDecoration(
                        color: _searchByTag ? const Color(0xFFF59E0B) : const Color(0xFF2563EB),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        _searchByTag ? 'Таг' : 'Нэр',
                        style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ]),
              )
            : Padding(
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
                      _iconBtn(Icons.search_rounded, () => setState(() => _showSearch = true)),
                      const SizedBox(width: 6),
                      _iconBtn(Icons.notifications_outlined, () {
                        if (!GuestService.requireAuth(context, message: 'Мэдэгдэл харахын тулд нэвтэрнэ үү.')) return;
                        context.push('/notifications');
                      }),
                      const SizedBox(width: 6),
                      _iconBtn(Icons.shopping_cart_outlined, () {
                        if (!GuestService.requireAuth(context, message: 'Сагс ашиглахын тулд нэвтэрнэ үү.')) return;
                        context.push('/cart');
                      }),
                    ]),
                  ],
                ),
              ),
      ),
      body: _showSearch && (_searchResults.isNotEmpty || _searching || _searchCtrl.text.isNotEmpty)
          ? _buildSearchResults()
          : _pages()[_selectedIndex],
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          boxShadow: [BoxShadow(color: Color(0x15000000), blurRadius: 16, offset: Offset(0, -2))],
        ),
        child: BottomNavigationBar(
          backgroundColor: Theme.of(context).cardColor,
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
            BottomNavigationBarItem(
              icon: Icon(Icons.home_rounded), 
              label: 'Нүүр'),
            BottomNavigationBarItem(
              icon: Icon(Icons.shopping_basket_rounded), 
              label: 'Дэлгүүр хэсэх'),
            BottomNavigationBarItem(
              icon: Icon(Icons.person_rounded), 
              label: 'Бүртгэл'),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchResults() {
    if (_searching) {
      return const Center(child: CircularProgressIndicator(color: Color(0xFF2563EB), strokeWidth: 2.5));
    }
    if (_searchResults.isEmpty) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.search_off_rounded, size: 48, color: Colors.grey[300]),
          const SizedBox(height: 12),
          Text('Илэрц олдсонгүй', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.grey[400])),
        ]),
      );
    }
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.60,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemCount: _searchResults.length,
      itemBuilder: (_, i) => UserProductBriefDescriptionTile(productData: _searchResults[i]),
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

class _DashboardPage extends StatefulWidget {
  const _DashboardPage();

  @override
  State<_DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<_DashboardPage> {
  List<Map<String, dynamic>> _products = [];
  bool _isLoading = true;
  bool _onSaleOnly = false;
  Set<String> _selectedCategories = {};
  List<String> _items = [];

  static const List<Map<String, String>> _availableCategories = [
    {'path': 'electronics.smartphone', 'name': 'Ухаалаг утас'},
    {'path': 'electronics.computer.gaming_laptop', 'name': 'Зөөврийн компьютер'},
    {'path': 'fashion.mens', 'name': 'Эрэгтэй хувцас'},
    {'path': 'fashion.womens.outerwear', 'name': 'Эмэгтэй гадуур хувцас'},
    {'path': 'beauty.skincare', 'name': 'Арьс засах'},
    {'path': 'beauty.perfume', 'name': 'Үнэртэй ус'},
    {'path': 'home.furniture', 'name': 'Тавилга'},
    {'path': 'home.kitchen', 'name': 'Гал тогооны хэрэгсэл'},
    {'path': 'health.supplements', 'name': 'Нэмэлт тэжээл'},
    {'path': 'health.fitness', 'name': 'Тамирын хэрэгсэл'},
    {'path': 'vehicles.bicycle', 'name': 'Дугуй'},
    {'path': 'vehicles.ev', 'name': 'Цахилгаан машин'},
  ];

  @override
  void initState() {
    super.initState();
    _fetchProducts();
    _fetchFavourites();
  }

  Future<void> _fetchProducts() async {
    setState(() => _isLoading = true);
    try {
      final results = await ProductService.getHomeProducts(
        categoryFilters: _selectedCategories.isNotEmpty ? _selectedCategories.toList() : null,
        onSaleOnly: _onSaleOnly,
      );
      if (mounted) setState(() { _products = results; _isLoading = false; });
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _fetchFavourites() async {
    if (!GuestService.isLoggedIn) return;
    try {
      final data = await WishlistService.getWishlist();
      
      _items = data.map((item) => item['product_uuid'] as String).toList();
   
      final prefs = await SharedPreferences.getInstance();
      if (_items.isNotEmpty) {
        await prefs.setStringList('productUuid', _items);
      } else {
        await prefs.remove('productUuid');
      }

    } catch (_) {
      // favourites fetch failed silently
    }
  }

  void _toggleSale() {
    setState(() => _onSaleOnly = !_onSaleOnly);
    _fetchProducts();
  }

  void _showFilterDialog() {
    final tempSelected = Set<String>.from(_selectedCategories);
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSt) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
          contentPadding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
          actionsPadding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          title: Row(children: [
            Container(width: 32, height: 32, decoration: BoxDecoration(color: const Color(0xFFDBEAFE), borderRadius: BorderRadius.circular(8)), child: const Icon(Icons.filter_list_rounded, size: 16, color: Color(0xFF2563EB))),
            const SizedBox(width: 10),
            const Text('Ангилалаар шүүх', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
          ]),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _availableCategories.map((cat) {
                  final path = cat['path']!;
                  final isSelected = tempSelected.contains(path);
                  return GestureDetector(
                    onTap: () => setSt(() {
                      if (isSelected) { tempSelected.remove(path); }
                      else { tempSelected.add(path); }
                    }),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: isSelected ? const Color(0xFF2563EB) : Theme.of(context).cardColor,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: isSelected ? const Color(0xFF2563EB) : const Color(0xFFE2E8F0)),
                      ),
                      child: Text(cat['name']!, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: isSelected ? Colors.white : Theme.of(context).textTheme.labelSmall?.color)),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
          actions: [
            OutlinedButton(
              style: OutlinedButton.styleFrom(foregroundColor: const Color(0xFF64748B), side: const BorderSide(color: Color(0xFFE2E8F0)), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
              onPressed: () {
                setSt(() => tempSelected.clear());
              },
              child: Text('Цэвэрлэх', style: TextStyle(color: Theme.of(context).textTheme.titleSmall?.color)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF2563EB), foregroundColor: Colors.white, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
              onPressed: () {
                Navigator.pop(ctx);
                setState(() => _selectedCategories = tempSelected);
                _fetchProducts();
              },
              child: const Text('Шүүх'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Row(children: [
              Expanded(
                child: GestureDetector(
                  onTap: _showFilterDialog,
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: _selectedCategories.isNotEmpty ? const Color(0xFF1D4ED8) : const Color(0xFF2563EB),
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [BoxShadow(color: const Color(0xFF2563EB).withValues(alpha: 0.3), blurRadius: 8, offset: const Offset(0, 3))],
                    ),
                    child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      const Icon(Icons.filter_list_rounded, color: Colors.white, size: 18),
                      const SizedBox(width: 6),
                      Text(
                        _selectedCategories.isNotEmpty ? 'Шүүлт (${_selectedCategories.length})' : 'Шүүлт',
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 14),
                      ),
                    ]),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: GestureDetector(
                  onTap: _toggleSale,
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: _onSaleOnly ? const Color(0xFFD97706) : const Color(0xFFF59E0B),
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [BoxShadow(color: const Color(0xFFF59E0B).withValues(alpha: 0.3), blurRadius: 8, offset: const Offset(0, 3))],
                    ),
                    child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Icon(_onSaleOnly ? Icons.local_offer : Icons.local_offer_rounded, color: Colors.white, size: 18),
                      const SizedBox(width: 6),
                      Text(_onSaleOnly ? 'Хямдрал ✓' : 'Хямдрал', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 14)),
                    ]),
                  ),
                ),
              ),
            ]),
          ),
          if (_selectedCategories.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: SizedBox(
                height: 30,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: _selectedCategories.map((path) {
                    final name = _availableCategories.firstWhere((c) => c['path'] == path, orElse: () => {'name': path})['name']!;
                    return Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: Chip(
                        label: Text(name, style: TextStyle(color: Theme.of(context).textTheme.titleSmall?.color, fontSize: 10, fontWeight: FontWeight.w600)),
                        deleteIcon: const Icon(Icons.close, size: 14),
                        onDeleted: () {
                          setState(() => _selectedCategories.remove(path));
                          _fetchProducts();
                        },
                        visualDensity: VisualDensity.compact,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        backgroundColor: Theme.of(context).cardColor,
                        side: BorderSide.none,
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: Color(0xFF2563EB), strokeWidth: 2.5))
                : _products.isEmpty
                    ? Center(
                        child: Column(mainAxisSize: MainAxisSize.min, children: [
                          Container(
                            width: 64, height: 64,
                            decoration: BoxDecoration(color: const Color(0xFFE2E8F0), borderRadius: BorderRadius.circular(18)),
                            child: const Icon(Icons.inventory_2_outlined, size: 30, color: Color(0xFF94A3B8)),
                          ),
                          const SizedBox(height: 14),
                          const Text('Бүтээгдэхүүн олдсонгүй', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFF94A3B8))),
                        ]),
                      )
                    : GridView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          childAspectRatio: 0.80,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                        ),
                        itemCount: _products.length,
                        itemBuilder: (_, index) => 
                          UserProductBriefDescriptionTile(
                            productData: _products[index],
                            categoryName: _availableCategories.firstWhere((cat) => cat['path'] == _products[index]['category_path_string'], orElse: () => const <String, String>{})['name'],
                          ),
                      ),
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
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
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
                ? UserBrandsToProduct()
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
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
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
  Map<String, dynamic>? _paymentMethod;
  bool _paymentLoading = true;

  String? get _bestAddress {
    final addr = profile?['address'] as String? ?? '';
    final manual = profile?['address_manual_input'] as String? ?? '';
    final gps = profile?['gps_location'] as String? ?? '';
    if (addr.isNotEmpty) return addr;
    if (manual.isNotEmpty) return manual;
    if (gps.isNotEmpty) return 'GPS: $gps';
    return null;
  }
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
        content: Text('Та системээс гарахдаа итгэлтэй байна уу?', style: TextStyle(fontSize: 13, color: Theme.of(context).textTheme.titleSmall?.color)),
        actions: [
          OutlinedButton(
            style: OutlinedButton.styleFrom(foregroundColor: const Color(0xFF64748B), side: const BorderSide(color: Color(0xFFE2E8F0)), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
            onPressed: () => Navigator.of(context).pop(),
            child: Text('Буцах', style: TextStyle(color: Theme.of(context).textTheme.titleSmall?.color)),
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

      setState(() {
        profile = data;
      });
    } catch (e) {
      // profile fetch failed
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

      setState(() {
        _pfpLoading = false;
      });

      if (!mounted) return;
      setState(() {
        _pfpUrl = response;
      });
    } catch (e) {
      // PFP fetch failed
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
            
          } catch (e) {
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

  Future<void> _fetchPaymentMethod() async {
    setState(() => _paymentLoading = true);
    try {
      final data = await PaymentService.getPaymentMethod();
      if (mounted) setState(() { _paymentMethod = data; _paymentLoading = false; });
    } catch (_) {
      if (mounted) setState(() => _paymentLoading = false);
    }
  }

  Future<void> _removePaymentMethod() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
        contentPadding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
        actionsPadding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
        title: Row(children: [
          Container(width: 32, height: 32, decoration: BoxDecoration(color: const Color(0xFFFEF2F2), borderRadius: BorderRadius.circular(8)), child: const Icon(Icons.delete_outline_rounded, size: 16, color: Color(0xFFEF4444))),
          const SizedBox(width: 10),
          const Flexible(child: Text('Төлбөр арилгах', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700))),
        ]),
        content: const Text('Та энэ төлбөрийн хэрэгслийг устгахдаа итгэлтэй байна уу?', style: TextStyle(fontSize: 13, color: Color(0xFF64748B))),
        actions: [
          OutlinedButton(
            style: OutlinedButton.styleFrom(foregroundColor: const Color(0xFF64748B), side: const BorderSide(color: Color(0xFFE2E8F0)), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Болих'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFEF4444), foregroundColor: Colors.white, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Устгах'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await PaymentService.deletePaymentMethod();
      await _fetchPaymentMethod();
    }
  }

  @override
  void initState() {
    super.initState();
    fetchData();
    _fetchPfp();
    _fetchPaymentMethod();
  }

  @override
  Widget build(BuildContext context) {
    final name = profile?['name'] as String? ?? '';
    final displayName = name.isNotEmpty ? name : 'Хэрэглэгч';
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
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
                if (_bestAddress != null) ...[
                  const SizedBox(height: 10),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.location_on_rounded, size: 13, color: Colors.white.withValues(alpha: 0.7)),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          _bestAddress!,
                          style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 12),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
              child: Column(children: [
                _buildPaymentSection(),
                const SizedBox(height: 16),
                _profileCard([
                  _profileTile(Icons.person_outline_rounded, 'Хувийн мэдээлэл', const Color(0xFF2563EB), isLast: false, onTap: () {
                    context.push('/profile', extra: widget.userUuid).then((_) => _fetchPfp());
                  }),
                  _profileTile(Icons.settings_outlined, 'Тохиргоо', const Color(0xFF7C3AED), isLast: false, onTap: () {
                    context.push('/settings');
                  }),
                  _profileTile(Icons.history_rounded, 'Захиалгын түүх', const Color(0xFF22C55E), isLast: false, onTap: () {
                    context.push('/order_history');
                  }),
                  _profileTile(Icons.favorite_border_rounded, 'Хүслийн жагсаалт', const Color(0xFFFF5A7D), isLast: true, onTap: () {
                    context.push('/wishlist');
                  }),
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

  // ── Payment section ──────────────────────────────────────────────────────
  Widget _buildPaymentSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(left: 2, bottom: 10),
          child: Text('Төлбөрийн хэрэгсэл', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF64748B), letterSpacing: 0.3)),
        ),
        _paymentLoading
            ? Container(
                height: 90,
                decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 2))]),
                child: const Center(child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF2563EB))),
              )
            : _paymentMethod == null
                ? _buildPaymentNullState()
                : _buildPaymentFilledState(_paymentMethod!),
      ],
    );
  }

  Widget _buildPaymentNullState() {
    return GestureDetector(
      onTap: () => showPaymentSetupDialog(context, onComplete: _fetchPaymentMethod),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Theme.of(context).dividerColor, width: 1.5),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 2))],
        ),
        child: Column(children: [
          Container(
            width: 52, height: 52,
            decoration: BoxDecoration(color: const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(14)),
            child: const Icon(Icons.payments_outlined, size: 26, color: Color(0xFF94A3B8)),
          ),
          const SizedBox(height: 12),
          const Text('Төлбөрийн хэрэгсэл холбогдоогүй', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF1E293B))),
          const SizedBox(height: 6),
          const Text('Банкны карт эсвэл хэтэвч сонгоно уу', style: TextStyle(fontSize: 12, color: Color(0xFF94A3B8))),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(
              child: _paymentOptionPill(
                icon: Icons.credit_card_rounded,
                label: 'Банк / Карт',
                color: const Color(0xFF2563EB),
                bgColor: const Color(0xFFEFF6FF),
                onTap: () => showPaymentSetupDialog(context, onComplete: _fetchPaymentMethod),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _paymentOptionPill(
                icon: Icons.account_balance_wallet_rounded,
                label: 'Хэтэвч',
                color: const Color(0xFF059669),
                bgColor: const Color(0xFFECFDF5),
                onTap: () => showPaymentSetupDialog(context, onComplete: _fetchPaymentMethod),
              ),
            ),
          ]),
        ]),
      ),
    );
  }

  Widget _paymentOptionPill({required IconData icon, required String label, required Color color, required Color bgColor, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.25)),
        ),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 6),
          Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: color)),
        ]),
      ),
    );
  }

  Widget _buildPaymentFilledState(Map<String, dynamic> method) {
    final isBankCard = method['type'] == 'bank_card';
    return isBankCard ? _buildBankCardWidget(method) : _buildWalletWidget(method);
  }

  Widget _buildBankCardWidget(Map<String, dynamic> m) {
    final name = m['cardholder_name'] as String? ?? '—';
    final masked = m['card_masked'] as String? ?? '**** **** **** ????';
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color.fromARGB(255, 47, 54, 66), Color(0xFF2563EB)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [BoxShadow(color: const Color(0xFF2563EB).withValues(alpha: 0.35), blurRadius: 16, offset: const Offset(0, 6))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.credit_card_rounded, color: Colors.white, size: 20),
          const SizedBox(width: 8),
          const Text('Банкны карт', style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
          const Spacer(),
          _pillBtn('Засах', const Color(0xFF3B82F6), () => showPaymentSetupDialog(context, onComplete: _fetchPaymentMethod)),
          const SizedBox(width: 6),
          _pillBtn('Устгах', const Color(0xFFEF4444), _removePaymentMethod),
        ]),
        const SizedBox(height: 18),
        Text(
          masked,
          style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700, letterSpacing: 3),
        ),
        const SizedBox(height: 12),
        Text(name, style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 13, fontWeight: FontWeight.w500, letterSpacing: 1)),
      ]),
    );
  }

  Widget _buildWalletWidget(Map<String, dynamic> m) {
    final rawId = (m['wallet_id'] as String? ?? '').replaceAll('-', '');
    final walletId = rawId.length >= 8 ? rawId.substring(0, 8).toUpperCase() : rawId.toUpperCase();
    final balRaw = m['wallet_balance'];
    final balance = balRaw == null ? 0.0 : (balRaw is num ? balRaw.toDouble() : double.tryParse(balRaw.toString()) ?? 0.0);
    final fmtBalance = '${balance.toStringAsFixed(0)}₮';
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF064E3B), Color(0xFF059669)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [BoxShadow(color: const Color(0xFF059669).withValues(alpha: 0.35), blurRadius: 16, offset: const Offset(0, 6))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.account_balance_wallet_rounded, color: Colors.white, size: 20),
          const SizedBox(width: 8),
          const Text('Хэтэвч', style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
          const Spacer(),
          _pillBtn('Нэмэх', const Color(0xFF34D399), () => showTopUpDialog(context, onComplete: _fetchPaymentMethod)),
          const SizedBox(width: 6),
          _pillBtn('Устгах', const Color(0xFFEF4444), _removePaymentMethod),
        ]),
        const SizedBox(height: 18),
        Text(
          fmtBalance,
          style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 4),
        Text('ID: $walletId', style: TextStyle(color: Colors.white.withValues(alpha: 0.65), fontSize: 11, letterSpacing: 1.5)),
      ]),
    );
  }

  Widget _pillBtn(String label, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.22),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withValues(alpha: 0.45)),
        ),
        child: Text(label, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w700)),
      ),
    );
  }

  Widget _profileCard(List<Widget> children) => Container(
    decoration: BoxDecoration(
      color: Theme.of(context).cardColor,
      borderRadius: BorderRadius.circular(14),
      boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 2))],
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
        title: Text(title, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Theme.of(context).colorScheme.onSurface)),
        trailing: const Icon(Icons.chevron_right_rounded, size: 16, color: Color(0xFF94A3B8)),
        onTap: onTap,
      ),
      if (!isLast) Divider(height: 1, indent: 70, color: Theme.of(context).dividerColor),
    ]);
  }
}
