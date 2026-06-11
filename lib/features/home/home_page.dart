import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shopperman_mobile/features/admin/widgets/catalogue_tree.dart';
import 'package:shopperman_mobile/features/catalog/widgets/brands_strip.dart';
import 'package:shopperman_mobile/features/catalog/widgets/product_tile.dart';
import 'package:shopperman_mobile/services/brand_service.dart';
import 'package:shopperman_mobile/services/category_service.dart';
import 'package:shopperman_mobile/services/guest_service.dart';
import 'package:shopperman_mobile/shared/utils/category_icon_delegator.dart';
import 'package:shopperman_mobile/services/payment_service.dart';
import 'package:shopperman_mobile/services/product_service.dart';
import 'package:shopperman_mobile/services/wishlist_service.dart';
import 'package:shopperman_mobile/shared/widgets/payment_choice_dialog.dart';
import 'package:shopperman_mobile/features/home/widgets/events_carousel.dart';
import 'package:shopperman_mobile/features/home/profile_page.dart';
import 'package:shopperman_mobile/features/storefronts/storefronts_browser_page.dart';
import 'package:shopperman_mobile/shared/widgets/voice_search_sheet.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _selectedIndex = 0;
  String? _userUuid;
  bool _showSearch = false;
  String _searchMode = 'product';
  final TextEditingController _searchCtrl = TextEditingController();
  List<Map<String, dynamic>> _searchResults = [];
  List<Map<String, dynamic>> _brandResults = [];
  List<Map<String, dynamic>> _categoryResults = [];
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
      const StorefrontsBrowserPage(),
      ProfilePage(userUuid: _userUuid),
    ];
  }

  void _onItemTapped(int index) {
    // Require login for profile tab (now index 3)
    if (index == 3 && !GuestService.isLoggedIn) {
      GuestService.showLoginPrompt(context, message: 'Бүртгэл хэсгийг ашиглахын тулд нэвтэрнэ үү.');
      return;
    }
    setState(() => _selectedIndex = index);
  }

  Future<void> _startVoiceSearch() async {
    // Mongolian default; the sheet lets the user switch to English.
    final text = await showVoiceSearch(context, lang: 'mn');
    print('Voice search result: "$text"');
    if (text == null || text.trim().isEmpty) {
      print('Voice search returned null or empty, returning early');
      return;
    }
    try {
      _searchCtrl.text = text.trim();
      setState(() {});
      await _performSearch(text.trim());
    } catch (e) {
      print('Error in voice search: $e');
    }
  }

  Future<void> _performSearch(String query) async {
    if (query.trim().isEmpty) {
      setState(() { _searchResults = []; _brandResults = []; _categoryResults = []; _searching = false; });
      return;
    }
    setState(() => _searching = true);
    final q = query.trim().toLowerCase();
    try {
      switch (_searchMode) {
        case 'brand':
          final allBrands = await BrandService.getBrands(query.trim());
          final br = allBrands.where((b) => (b['brand_name'] as String? ?? '').toLowerCase().contains(q)).toList();
          if (mounted) setState(() { _brandResults = br; _searching = false; });
          break;
        case 'category':
          final allCats = await CategoryService.getCategories();
          final cr = allCats.where((c) => (c['cat_name'] as String? ?? '').toLowerCase().contains(q)).toList();
          if (mounted) setState(() { _categoryResults = cr; _searching = false; });
          break;
        case 'tag':
          final tr = await ProductService.searchProductsByTag(query.trim());
          if (mounted) setState(() { _searchResults = tr; _searching = false; });
          break;
        default:
          final pr = await ProductService.searchProducts(query.trim());
          if (mounted) setState(() { _searchResults = pr; _searching = false; });
      }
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
        bottom: _showSearch
            ? PreferredSize(
                preferredSize: const Size.fromHeight(42),
                child: Container(
                  color: const Color(0xFF1E293B),
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(children: [
                      _searchModeChip('product', Icons.inventory_2_rounded, 'Бүтээгдэхүүн'),
                      const SizedBox(width: 6),
                      _searchModeChip('brand', Icons.verified_rounded, 'Брэнд'),
                      const SizedBox(width: 6),
                      _searchModeChip('category', Icons.category_rounded, 'Ангилал'),
                      const SizedBox(width: 6),
                      _searchModeChip('tag', Icons.local_offer_rounded, 'Таг'),
                    ]),
                  ),
                ),
              )
            : null,
        title: _showSearch
            ? Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(children: [
                  GestureDetector(
                    onTap: () => setState(() {
                      _showSearch = false;
                      _searchResults = [];
                      _brandResults = [];
                      _categoryResults = [];
                      _searchCtrl.clear();
                    }),
                    child: const Icon(Icons.arrow_back_ios_rounded, color: Colors.white, size: 18),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Container(
                      height: 38,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
                      ),
                      child: TextField(
                        controller: _searchCtrl,
                        autofocus: true,
                        style: const TextStyle(color: Colors.white, fontSize: 14),
                        decoration: InputDecoration(
                          hintText: _searchModeHint(),
                          hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.45), fontSize: 13),
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          isDense: true,
                          prefixIcon: const Icon(Icons.search_rounded, color: Colors.white54, size: 18),
                          suffixIcon: _searchCtrl.text.isNotEmpty
                              ? GestureDetector(
                                  onTap: () {
                                    _searchCtrl.clear();
                                    setState(() { _searchResults = []; _brandResults = []; _categoryResults = []; });
                                  },
                                  child: const Icon(Icons.close_rounded, color: Colors.white54, size: 18),
                                )
                              : GestureDetector(
                                  onTap: _startVoiceSearch,
                                  child: const Icon(Icons.mic_rounded, color: Colors.white70, size: 18),
                                ),
                        ),
                        onChanged: (v) => setState(() {}),
                        onSubmitted: _performSearch,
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
      body: _showSearch && (_searchResults.isNotEmpty || _brandResults.isNotEmpty || _categoryResults.isNotEmpty || _searching || _searchCtrl.text.isNotEmpty)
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
              icon: Icon(Icons.storefront_rounded),
              label: 'Дэлгүүрүүд'),
            BottomNavigationBarItem(
              icon: Icon(Icons.person_rounded),
              label: 'Бүртгэл'),
          ],
        ),
      ),
    );
  }

  String _searchModeHint() {
    switch (_searchMode) {
      case 'brand': return 'Брэнд хайх...';
      case 'category': return 'Ангилал хайх...';
      case 'tag': return 'Таг хайх...';
      default: return 'Бүтээгдэхүүн хайх...';
    }
  }

  Widget _searchModeChip(String mode, IconData icon, String label) {
    final isActive = _searchMode == mode;
    return GestureDetector(
      onTap: () {
        setState(() { _searchMode = mode; _searchResults = []; _brandResults = []; _categoryResults = []; });
        if (_searchCtrl.text.isNotEmpty) _performSearch(_searchCtrl.text);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: isActive ? Colors.white : Colors.white.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: isActive ? Colors.transparent : Colors.white.withValues(alpha: 0.15)),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 12, color: isActive ? const Color(0xFF1E293B) : Colors.white70),
          const SizedBox(width: 4),
          Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: isActive ? const Color(0xFF1E293B) : Colors.white70)),
        ]),
      ),
    );
  }

  Widget _buildSearchResults() {
    if (_searching) {
      return const Center(child: CircularProgressIndicator(color: Color(0xFF2563EB), strokeWidth: 2.5));
    }
    if (_searchMode == 'brand') return _buildBrandResults();
    if (_searchMode == 'category') return _buildCategoryResults();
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
      padding: const EdgeInsets.all(8),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.58,
        crossAxisSpacing: 6,
        mainAxisSpacing: 6,
      ),
      itemCount: _searchResults.length,
      itemBuilder: (_, i) => UserProductBriefDescriptionTile(productData: _searchResults[i]),
    );
  }

  Widget _buildBrandResults() {
    if (_brandResults.isEmpty) {
      return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.storefront_outlined, size: 48, color: Colors.grey[300]),
        const SizedBox(height: 12),
        Text('Брэнд олдсонгүй', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.grey[400])),
      ]));
    }
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: _brandResults.length,
      itemBuilder: (_, i) {
        final brand = _brandResults[i];
        final slug = brand['slug'] as String? ?? '';
        return GestureDetector(
          onTap: () {
            setState(() { _showSearch = false; _searchResults = []; _brandResults = []; _categoryResults = []; _searchCtrl.clear(); });
            context.push('/user_filtered_page_navigation', extra: {
              'categoryId': '',
              'categoryName': brand['name'] ?? '',
              'categoryPath': null,
            });
          },
          child: Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE2E8F0)),
              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 2))],
            ),
            child: Row(children: [
              Container(
                width: 44, height: 44,
                decoration: BoxDecoration(color: const Color(0xFFF8FAFC), borderRadius: BorderRadius.circular(10)),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: slug.isNotEmpty
                      ? Image.network('https://logos-api.apistemic.com/domain:$slug.com?fallback=404',
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) => Center(child: Text(slug[0].toUpperCase(), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Color(0xFF64748B)))))
                      : const Icon(Icons.business_rounded, color: Color(0xFF94A3B8)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(brand['name'] ?? '', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Theme.of(context).textTheme.titleMedium?.color)),
                  if (slug.isNotEmpty) Text(slug, style: const TextStyle(fontSize: 12, color: Color(0xFF94A3B8))),
                ],
              )),
              const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: Color(0xFF94A3B8)),
            ]),
          ),
        );
      },
    );
  }

  Widget _buildCategoryResults() {
    if (_categoryResults.isEmpty) {
      return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.category_outlined, size: 48, color: Colors.grey[300]),
        const SizedBox(height: 12),
        Text('Ангилал олдсонгүй', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.grey[400])),
      ]));
    }
    return GridView.builder(
      padding: const EdgeInsets.all(12),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 2.5,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
      ),
      itemCount: _categoryResults.length,
      itemBuilder: (_, i) {
        final cat = _categoryResults[i];
        final iconMeta = getCategoryIcon(cat['path'] as String? ?? cat['cat_name'] as String? ?? '');
        return GestureDetector(
          onTap: () {
            setState(() { _showSearch = false; _searchResults = []; _brandResults = []; _categoryResults = []; _searchCtrl.clear(); });
            context.push('/user_filtered_page_navigation', extra: {
              'categoryId': cat['uuid'] ?? '',
              'categoryName': cat['cat_name'] ?? '',
              'categoryPath': cat['path'],
            });
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: iconMeta.backgroundColor,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: iconMeta.iconColor.withValues(alpha: 0.2)),
            ),
            child: Row(children: [
              Icon(iconMeta.icon, size: 20, color: iconMeta.iconColor),
              const SizedBox(width: 8),
              Expanded(child: Text(cat['cat_name'] ?? '', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: iconMeta.iconColor), maxLines: 1, overflow: TextOverflow.ellipsis)),
            ]),
          ),
        );
      },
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

class _CategoryGridWidget extends StatefulWidget {
  final Map<String, List<Map<String, dynamic>>> groupedProducts;
  final Map<String, String> categoryNameCache;
  final List<Map<String, String>> availableCategories;
  final Map<String, String?> selectedBrandByCategory;
  final Function(String, String?) onBrandSelected;
  final Function(String, String?, String) onNavigateToCategory;
  final bool onSaleOnly;
  final ScrollController scrollController;
  final List<String> favouritedProductUuids;

  const _CategoryGridWidget({
    required this.groupedProducts,
    required this.categoryNameCache,
    required this.availableCategories,
    required this.selectedBrandByCategory,
    required this.onBrandSelected,
    required this.onNavigateToCategory,
    required this.onSaleOnly,
    required this.scrollController,
    required this.favouritedProductUuids,
  });

  @override
  State<_CategoryGridWidget> createState() => _CategoryGridWidgetState();
}

class _CategoryGridWidgetState extends State<_CategoryGridWidget> {
  @override
  Widget build(BuildContext context) {
    final categoryKeys = widget.groupedProducts.keys.toList();

    return LayoutBuilder(
      builder: (context, constraints) {
        final tileWidth = (constraints.maxWidth - 32 - 12) / 2;
        final tileHeight = tileWidth / 0.85;

        return ListView.builder(
          controller: widget.scrollController,
          padding: const EdgeInsets.only(bottom: 8),
          itemCount: categoryKeys.length,
          itemBuilder: (context, index) {
            final catPath = categoryKeys[index];
            final products = widget.groupedProducts[catPath]!;
            final catName = widget.categoryNameCache[catPath]
                ?? widget.availableCategories.firstWhere(
                     (cat) => cat['path'] == catPath,
                     orElse: () => {'path': catPath, 'name': catPath},
                   )['name'];
            final catId = widget.availableCategories.firstWhere(
              (cat) => cat['name'] == catName,
              orElse: () => {'name': catName!, 'uuid': ''}
            )['uuid'] ?? '';
            final selectedBrandUuid = widget.selectedBrandByCategory[catPath];
            final displayProducts = selectedBrandUuid != null
                ? products.where((p) => p['brand_uuid'] == selectedBrandUuid).toList()
                : products;
            final pageCount = (displayProducts.length / 4).ceil();
            final rowCount = ((displayProducts.length.clamp(1, 4)) / 2).ceil();
            final sectionHeight = rowCount * tileHeight + (rowCount - 1) * 12.0;

            return RepaintBoundary(
              child: Padding(
                padding: const EdgeInsets.only(top: 8.0, bottom: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                      child: Row(
                        children: [
                          Container(
                            width: 4,
                            height: 16,
                            decoration: BoxDecoration(
                              color: const Color(0xFF2563EB),
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            catName ?? catPath,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: Theme.of(context).textTheme.titleMedium?.color,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '(${products.length})',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: Color(0xFF94A3B8),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(
                            flex: 3,
                            child: UserBrandsToProduct(
                              horizontal: true,
                              brandsSpecificity: products.map((product) => (product['brand_uuid'] as String?) ?? '').toList(),
                              showSelectedBrand: widget.selectedBrandByCategory[catPath],
                              onBrandUuidSelected: (uuid) {
                                widget.onBrandSelected(catPath, uuid);
                              },
                            ),
                          ),
                          Expanded(
                            flex: 1,
                            child: GestureDetector(
                              onTap: () {
                                widget.onNavigateToCategory(catId, catName, catPath);
                              },
                              child: Container(
                                alignment: Alignment.centerRight,
                                padding: const EdgeInsets.all(8.0),
                                child: Text(
                                  'Бүгдийг үзэх >',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: Theme.of(context).colorScheme.primary,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    displayProducts.isEmpty
                        ? Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            child: Text(
                              'Энэ ангилалд сонгосон брэндийн бараа байхгүй',
                              style: TextStyle(fontSize: 12, color: Theme.of(context).textTheme.bodySmall?.color),
                            ),
                          )
                        : SizedBox(
                            key: ValueKey('${catPath}_$selectedBrandUuid'),
                            height: sectionHeight,
                            child: PageView.builder(
                              pageSnapping: true,
                              itemCount: pageCount,
                              itemBuilder: (_, pageIndex) {
                                final start = pageIndex * 4;
                                final end = (start + 4).clamp(0, displayProducts.length);
                                final pageProducts = displayProducts.sublist(start, end);
                                return Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 16),
                                  child: GridView.count(
                                    physics: const NeverScrollableScrollPhysics(),
                                    padding: EdgeInsets.zero,
                                    crossAxisCount: 2,
                                    crossAxisSpacing: 12,
                                    mainAxisSpacing: 12,
                                    childAspectRatio: 0.85,
                                    children: pageProducts.map((p) => UserProductBriefDescriptionTile(
                                      productData: p,
                                      categoryName: catName,
                                      onSaleOnly: widget.onSaleOnly,
                                      isInitiallyFavourited: widget.favouritedProductUuids.contains(p['uuid']),
                                    )).toList(),
                                  ),
                                );
                              },
                            ),
                          ),
                    const SizedBox(height: 8.0),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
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
  final ScrollController _scrollController = ScrollController();
  double _lastScrollOffset = 0.0;
  Map<String, String?> _selectedBrandByCategory = {};
  bool _walletExpanded = false;
  bool _walletInfoVisible = false;
  bool _carouselVisible = false;
  Map<String, dynamic>? _paymentMethod;
  bool _paymentLoading = false;
  List<Map<String, String>> _availableCategories = [];
  Map<String, String> _categoryNameCache = {};
  Map<String, List<Map<String, dynamic>>> _groupedProducts = {};
  bool _routeIsActive = false;
  double _lastStockRefreshOffset = 0;
  final ValueNotifier<bool> _buttonsVisibleNotifier = ValueNotifier<bool>(true);
  List<String> _favouriteProductUuids = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
    await _fetchFavourites();
    
    await Future.delayed(const Duration(milliseconds: 100));
    await _fetchCategories(); 
    
    await Future.delayed(const Duration(milliseconds: 100));
    await _fetchProducts();
    
  });
  
  _scrollController.addListener(_onScroll);
  if (GuestService.isLoggedIn) {
    Future.delayed(const Duration(milliseconds: 300), () => _fetchPaymentMethod());
  }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final isActive = ModalRoute.of(context)?.isCurrent ?? false;
    if (isActive && !_routeIsActive && _products.isNotEmpty) {
      _refreshStockForAll();
    }
    _routeIsActive = isActive;
  }

  Future<void> _fetchCategories() async {
    try {
      final categories = await CategoryService.getCategories();
      if (mounted) {
        setState(() {
          _availableCategories = categories
              .map((cat) => {
                    'path': cat['path'] as String,
                    'name': cat['cat_name'] as String,
                  })
              .toList();
        });
      }
    } catch (e) {
      print('Error fetching categories: $e');
    }
  }

  void _onScroll() {
    final offset = _scrollController.offset;
    
    if (offset <= 0) {
      _buttonsVisibleNotifier.value = true;
    } 
    else if (offset > _lastScrollOffset + 5 && _buttonsVisibleNotifier.value) {
      _buttonsVisibleNotifier.value = false;
    } 
    else if (offset < _lastScrollOffset - 5 && !_buttonsVisibleNotifier.value) {
      _buttonsVisibleNotifier.value = true;
    }
    
    _lastScrollOffset = offset;

    if (offset > _lastStockRefreshOffset + 600 && _products.isNotEmpty) {
      _lastStockRefreshOffset = offset;
      
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _refreshStockForAll();
      });
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _refreshStockForAll() async {
    if (_products.isEmpty) return;
    final uuids = _products.map((p) => p['uuid'] as String).toList();
    final stocks = await ProductService.getBatchStock(uuids);
    if (!mounted || stocks.isEmpty) return;
    setState(() {
      for (final p in _products) {
        final uuid = p['uuid'] as String?;
        if (uuid != null && stocks.containsKey(uuid)) {
          p['stock_quantity'] = stocks[uuid];
        }
      }
    });
  }

  Future<void> _fetchProducts() async {
    setState(() => _isLoading = true);
    try {
      final results = await ProductService.getHomeProducts(
        categoryFilters: _selectedCategories.isNotEmpty ? _selectedCategories.toList() : null,
        onSaleOnly: _onSaleOnly,
      );
      if (mounted) {
        setState(() { _products = results; _isLoading = false; });
        _resolveStorefrontCategories(results);
        _updateGrouping(results);
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _resolveStorefrontCategories(List<Map<String, dynamic>> products) async {
    final sfPaths = products
        .where((p) => p['created_by_storefront_uuid'] != null)
        .map((p) => p['category_path_string'] as String?)
        .whereType<String>()
        .toSet();
    if (sfPaths.isEmpty) return;

    final db = Supabase.instance.client;
    final res = await db
        .from('storefront_categories')
        .select('path_string, cat_name')
        .inFilter('path_string', sfPaths.toList());

    if (mounted) {
      final cache = <String, String>{};
      for (final row in res) {
        final path = row['path_string'] as String?;
        final name = row['cat_name'] as String?;
        if (path != null && name != null) cache[path] = name;
      }
      setState(() => _categoryNameCache = {..._categoryNameCache, ...cache});
    }
  }

  void _updateGrouping(List<Map<String, dynamic>> products) {
    final grouped = <String, List<Map<String, dynamic>>>{};
    for (final product in products) {
      final catPath = product['category_path_string'] as String? ?? '';
      grouped.putIfAbsent(catPath, () => []).add(product);
    }
    setState(() => _groupedProducts = grouped);
  }

  Future<void> _fetchFavourites() async {
    if (!GuestService.isLoggedIn) return;
    try {
      final data = await WishlistService.getWishlist();
      
      _favouriteProductUuids = data.map((item) => item['product_uuid'] as String).toList();
      setState(() => _favouriteProductUuids = _favouriteProductUuids);
      
      final prefs = await SharedPreferences.getInstance();
      if (_favouriteProductUuids.isNotEmpty) {
        await prefs.setStringList('productUuid', _favouriteProductUuids);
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
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
          contentPadding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
          actionsPadding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          title: Row(children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF1D4ED8), Color(0xFF3B82F6)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(10),
                boxShadow: const [BoxShadow(color: Color(0x331D4ED8), blurRadius: 8, offset: Offset(0, 2))],
              ),
              child: const Icon(Icons.filter_list_rounded, size: 18, color: Colors.white),
            ),
            const SizedBox(width: 12),
            const Text('Ангилалаар шүүх', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Color(0xFF1E293B))),
          ]),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: Wrap(
                spacing: 10,
                runSpacing: 10,
                children: _availableCategories.asMap().entries.map((entry) {
                  final index = entry.key;
                  final cat = entry.value;
                  final path = cat['path']!;
                  final isSelected = tempSelected.contains(path);
                  
                  final gradients = [
                    [const Color(0xFF1D4ED8), const Color(0xFF3B82F6)],
                    [const Color(0xFFD97706), const Color(0xFFF59E0B)],
                    [const Color(0xFF0F766E), const Color(0xFF14B8A6)],
                    [const Color(0xFF7C3AED), const Color(0xFF8B5CF6)],
                    [const Color(0xFFBE123C), const Color(0xFFE11D48)],
                  ];
                  final gradient = gradients[index % gradients.length];
                  
                  return GestureDetector(
                    onTap: () => setSt(() {
                      if (isSelected) { tempSelected.remove(path); }
                      else { tempSelected.add(path); }
                    }),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        gradient: isSelected 
                            ? LinearGradient(colors: gradient, begin: Alignment.topLeft, end: Alignment.bottomRight)
                            : null,
                        color: isSelected ? null : Theme.of(context).cardColor,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isSelected ? gradient[0] : const Color(0xFFE2E8F0),
                          width: isSelected ? 1.5 : 1,
                        ),
                        boxShadow: isSelected
                            ? [BoxShadow(color: gradient[0].withValues(alpha: 0.25), blurRadius: 12, offset: const Offset(0, 4))]
                            : null,
                      ),
                      child: Text(
                        cat['name']!,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                          color: isSelected ? Colors.white : Theme.of(context).textTheme.labelSmall?.color,
                          letterSpacing: -0.2,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
          actions: [
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF64748B),
                side: const BorderSide(color: Color(0xFFE2E8F0), width: 1.5),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              ),
              onPressed: () {
                setSt(() => tempSelected.clear());
                Navigator.pop(ctx);
              },
              child: const Text('Цэвэрлэх', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2563EB),
                foregroundColor: Colors.white,
                elevation: 0,
                shadowColor: const Color(0x332563EB),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              ),
              onPressed: () {
                Navigator.pop(ctx);
                setState(() => _selectedCategories = tempSelected);
                _fetchProducts();
              },
              child: const Text('Шүүх', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      ),
    );
  }

  static const List<Map<String, dynamic>> _sectionBanners = [
    {
      'title': 'Шинэ бараа',
      'subtitle': 'Шинэ ирсэн бүтээгдэхүүнүүд',
      'icon': Icons.new_releases_rounded,
      'gradientStart': Color(0xFF1D4ED8),
      'gradientEnd': Color(0xFF3B82F6),
      'accentColor': Color(0xFF93C5FD),
    },
    {
      'title': 'Онцлох санал',
      'subtitle': 'Хязгаарлагдмал хугацааны хямдрал',
      'icon': Icons.local_fire_department_rounded,
      'gradientStart': Color(0xFFD97706),
      'gradientEnd': Color(0xFFF59E0B),
      'accentColor': Color(0xFFFDE68A),
    },
    {
      'title': 'Хурдан хүргэлт',
      'subtitle': 'Өдрийн дотор хүргэнэ',
      'icon': Icons.delivery_dining_rounded,
      'gradientStart': Color(0xFF0F766E),
      'gradientEnd': Color(0xFF14B8A6),
      'accentColor': Color(0xFF99F6E4),
    },
    {
      'title': 'Борлуулалт',
      'subtitle': '50% хүртэл хямдрал',
      'icon': Icons.percent_rounded,
      'gradientStart': Color(0xFF7C3AED),
      'gradientEnd': Color(0xFF8B5CF6),
      'accentColor': Color(0xFFDDD6FE),
    },
    {
      'title': 'Шилдэг брэнд',
      'subtitle': 'Итгэмжлэгдсэн борлуулагчид',
      'icon': Icons.verified_rounded,
      'gradientStart': Color(0xFFBE123C),
      'gradientEnd': Color(0xFFE11D48),
      'accentColor': Color(0xFFFDA4AF),
    },
  ];

  Widget _buildSectionSpacer(int index) {
    final banner = _sectionBanners[index % _sectionBanners.length];
    final gradStart = banner['gradientStart'] as Color;
    final gradEnd = banner['gradientEnd'] as Color;
    final accent = banner['accentColor'] as Color;
    final icon = banner['icon'] as IconData;
    final title = banner['title'] as String;
    final subtitle = banner['subtitle'] as String;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      height: 68,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [gradStart, gradEnd],
        ),
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: gradStart.withValues(alpha: 0.35),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -10,
            top: -14,
            child: Container(
              width: 90,
              height: 90,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.07),
              ),
            ),
          ),
          Positioned(
            right: 30,
            bottom: -20,
            child: Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.05),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: Colors.white, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.2,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.8),
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: accent.withValues(alpha: 0.5), width: 1),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Үзэх',
                        style: TextStyle(
                          color: accent,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: 3),
                      Icon(Icons.arrow_forward_ios_rounded, size: 9, color: accent),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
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

  Widget _buildCollapsibleWallet() {
    if (!GuestService.isLoggedIn) return const SizedBox.shrink();
    final isBankCard = _paymentMethod?['type'] == 'bank_card';
    final isWallet = _paymentMethod?['type'] == 'wallet';
    final List<Color> gradColors;
    final Color shadowColor;
    if (isBankCard) {
      gradColors = [const Color(0xFF1E293B), const Color(0xFF2563EB)];
      shadowColor = const Color(0xFF2563EB);
    } else if (isWallet) {
      gradColors = [const Color(0xFF064E3B), const Color(0xFF059669)];
      shadowColor = const Color(0xFF059669);
    } else {
      gradColors = [const Color(0xFF1E293B), const Color(0xFF334155)];
      shadowColor = const Color(0xFF1E293B);
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
      child: GestureDetector(
        onTap: () => setState(() => _walletExpanded = !_walletExpanded),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeInOut,
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: gradColors, begin: Alignment.topLeft, end: Alignment.bottomRight),
            borderRadius: BorderRadius.circular(14),
            boxShadow: [BoxShadow(color: shadowColor.withValues(alpha: 0.28), blurRadius: 10, offset: const Offset(0, 4))],
          ),
          child: _paymentLoading
              ? const Padding(
                  padding: EdgeInsets.all(14),
                  child: Center(child: SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))),
                )
              : _walletExpanded
                  ? _buildWalletExpanded()
                  : _buildWalletCollapsed(),
        ),
      ),
    );
  }

  Widget _buildWalletCollapsed() {
    if (_paymentMethod == null) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(children: [
          Container(
            width: 32, height: 32,
            decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(9)),
            child: const Icon(Icons.account_balance_wallet_rounded, color: Colors.white, size: 16),
          ),
          const SizedBox(width: 10),
          const Expanded(child: Text('Хэтэвч холбоогүй', style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600))),
          const Icon(Icons.keyboard_arrow_down_rounded, color: Colors.white70, size: 20),
        ]),
      );
    }
    final isBankCard = _paymentMethod!['type'] == 'bank_card';
    final String sublabel;
    if (isBankCard) {
      sublabel = _paymentMethod!['card_masked'] as String? ?? '**** ????';
    } else {
      final rawId = (_paymentMethod!['wallet_id'] as String? ?? '').replaceAll('-', '');
      final wId = rawId.length >= 8 ? rawId.substring(0, 8).toUpperCase() : rawId.toUpperCase();
      final balRaw = _paymentMethod!['wallet_balance'];
      final balance = balRaw == null ? 0.0 : (balRaw is num ? balRaw.toDouble() : double.tryParse(balRaw.toString()) ?? 0.0);
      sublabel = '${balance.toStringAsFixed(0)}₮  •  $wId';
    }
    final maskedSublabel = isBankCard ? '**** **** **** ****' : '•••••₮  •  ••••••••';
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(children: [
        Container(
          width: 32, height: 32,
          decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(9)),
          child: Icon(isBankCard ? Icons.credit_card_rounded : Icons.account_balance_wallet_rounded, color: Colors.white, size: 16),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Text(isBankCard ? 'Банкны карт' : 'Хэтэвч', style: const TextStyle(color: Colors.white70, fontSize: 10, fontWeight: FontWeight.w500)),
            Text(_walletInfoVisible ? sublabel : maskedSublabel, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700)),
          ]),
        ),
        GestureDetector(
          onTap: () => setState(() => _walletInfoVisible = !_walletInfoVisible),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Icon(_walletInfoVisible ? Icons.visibility_rounded : Icons.visibility_off_rounded, color: Colors.white70, size: 18),
          ),
        ),
        const Icon(Icons.keyboard_arrow_down_rounded, color: Colors.white70, size: 20),
      ]),
    );
  }

  Widget _buildWalletExpanded() {
    if (_paymentMethod == null) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Icon(Icons.account_balance_wallet_rounded, color: Colors.white, size: 20),
            const SizedBox(width: 8),
            const Expanded(child: Text('Хэтэвч', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700))),
            const Icon(Icons.keyboard_arrow_up_rounded, color: Colors.white70, size: 20),
          ]),
          const SizedBox(height: 12),
          const Text('Хэтэвч холбогдоогүй байна.', style: TextStyle(color: Colors.white70, fontSize: 12)),
          const SizedBox(height: 12),
          GestureDetector(
            onTap: () => showPaymentSetupDialog(context, onComplete: _fetchPaymentMethod),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(10)),
              child: const Center(child: Text('Хэтэвч нэмэх', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13))),
            ),
          ),
        ]),
      );
    }
    final isBankCard = _paymentMethod!['type'] == 'bank_card';
    if (isBankCard) {
      final name = _paymentMethod!['cardholder_name'] as String? ?? '—';
      final masked = _paymentMethod!['card_masked'] as String? ?? '**** **** **** ????';
      return Padding(
        padding: const EdgeInsets.all(18),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Icon(Icons.credit_card_rounded, color: Colors.white, size: 20),
            const SizedBox(width: 8),
            const Expanded(child: Text('Банкны карт', style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600))),
            GestureDetector(
              onTap: () => setState(() => _walletInfoVisible = !_walletInfoVisible),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Icon(_walletInfoVisible ? Icons.visibility_rounded : Icons.visibility_off_rounded, color: Colors.white70, size: 18),
              ),
            ),
            const Icon(Icons.keyboard_arrow_up_rounded, color: Colors.white70, size: 20),
          ]),
          const SizedBox(height: 16),
          Text(_walletInfoVisible ? masked : '**** **** **** ****', style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700, letterSpacing: 3)),
          const SizedBox(height: 8),
          Text(_walletInfoVisible ? name : '••••••••', style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 13, fontWeight: FontWeight.w500)),
        ]),
      );
    } else {
      final rawId = (_paymentMethod!['wallet_id'] as String? ?? '').replaceAll('-', '');
      final walletId = rawId.length >= 8 ? rawId.substring(0, 8).toUpperCase() : rawId.toUpperCase();
      final balRaw = _paymentMethod!['wallet_balance'];
      final balance = balRaw == null ? 0.0 : (balRaw is num ? balRaw.toDouble() : double.tryParse(balRaw.toString()) ?? 0.0);
      final fmtBalance = '${balance.toStringAsFixed(0)}₮';
      return Padding(
        padding: const EdgeInsets.all(18),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Icon(Icons.account_balance_wallet_rounded, color: Colors.white, size: 20),
            const SizedBox(width: 8),
            const Expanded(child: Text('Хэтэвч', style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600))),
            GestureDetector(
              onTap: () => setState(() => _walletInfoVisible = !_walletInfoVisible),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Icon(_walletInfoVisible ? Icons.visibility_rounded : Icons.visibility_off_rounded, color: Colors.white70, size: 18),
              ),
            ),
            GestureDetector(
              onTap: () => showTopUpDialog(context, onComplete: _fetchPaymentMethod),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF34D399).withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFF34D399).withValues(alpha: 0.5)),
                ),
                child: const Text('Нэмэх', style: TextStyle(color: Color(0xFF34D399), fontSize: 11, fontWeight: FontWeight.w700)),
              ),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.keyboard_arrow_up_rounded, color: Colors.white70, size: 20),
          ]),
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(_walletInfoVisible ? fmtBalance : '•••••₮', style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w800)),
              Text('ID: ${_walletInfoVisible ? walletId : '••••••••'}', style: TextStyle(color: Colors.white.withValues(alpha: 0.65), fontSize: 11, letterSpacing: 1.5)),
            ],
          ),
        ]),
      );
    }
  }


  Widget _buildCategoryGrid() {
    return _CategoryGridWidget(
      groupedProducts: _groupedProducts,
      categoryNameCache: _categoryNameCache,
      availableCategories: _availableCategories,
      selectedBrandByCategory: _selectedBrandByCategory,
      onBrandSelected: (catPath, uuid) {
        setState(() => _selectedBrandByCategory[catPath] = uuid);
      },
      onNavigateToCategory: (catId, catName, catPath) {
        context.push(
          '/user_filtered_page_navigation',
          extra: {
            'categoryId': catId,
            'categoryName': catName,
            'categoryPath': catPath,
          },
        );
      },
      onSaleOnly: _onSaleOnly,
      scrollController: _scrollController,
      favouritedProductUuids: _favouriteProductUuids,
    );
  }

  Widget _buildEventsCarousel() {
    return AnimatedSize(
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeInOut,
      child: _carouselVisible
          ? Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Column(
                children: [
                  const HomeEventsCarousel(),
                  GestureDetector(
                    onTap: () => setState(() => _carouselVisible = false),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: Theme.of(context).hintColor,
                        size: 20,
                      ),
                    ),
                  ),
                ],
              ),
            )
          : GestureDetector(
              onTap: () => setState(() => _carouselVisible = true),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Icon(
                  Icons.keyboard_arrow_up_rounded,
                  color: Theme.of(context).hintColor,
                  size: 20,
                ),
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
          ValueListenableBuilder(
            valueListenable: _buttonsVisibleNotifier,
            builder: (context, value, child) {
              return AnimatedSize(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeInOut,
                child: value ? child! : const SizedBox.shrink(),
              );
            },
            child: Column(
              mainAxisSize: MainAxisSize.min,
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
                                      _selectedCategories.isNotEmpty ? 'Ангилал (${_selectedCategories.length})' : 'Ангилах',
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
                                    Text(_onSaleOnly ? 'Featured ✓' : 'Featured', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 14)),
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
                  ],
            ),
          ),
          _buildCollapsibleWallet(),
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
                    : Column(
                        children: [
                          Expanded(child: _buildCategoryGrid()),
                          _buildEventsCarousel(),
                        ],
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

