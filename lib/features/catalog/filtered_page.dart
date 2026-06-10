import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shopperman_mobile/features/catalog/widgets/brands_strip.dart';
import 'package:shopperman_mobile/features/catalog/widgets/product_tile.dart';
import 'package:shopperman_mobile/services/brand_service.dart';
import 'package:shopperman_mobile/services/product_service.dart';
import 'package:shopperman_mobile/services/wishlist_service.dart';
import 'package:shopperman_mobile/shared/utils/product_filter_utils.dart';

class UserFilteredPageNavigation extends StatefulWidget {
  final String categoryId;
  final String categoryName;
  final String? categoryPath;
  final String? selectedBrand;
  final String? storefrontUuid;
  final String? storefrontName;

  const UserFilteredPageNavigation({
    super.key,
    required this.categoryId,
    required this.categoryName,
    this.categoryPath,
    this.selectedBrand,
    this.storefrontUuid,
    this.storefrontName,
  });

  @override
  State<UserFilteredPageNavigation> createState() =>
      _UserFilteredPageNavigationState();
}

class _UserFilteredPageNavigationState
    extends State<UserFilteredPageNavigation> {
  final List<Map<String, dynamic>> _allProducts = [];
  List<String> _itemsFav = [];
  String? _activeBrandSlug;
  bool _isLoading = true;
  String _sortOrder = '';
  
  // Filter states — ceiling is set to 1B initially so no product is hidden
  // before _collectAvailableTags runs and discovers the real max price.
  RangeValues _priceRange = const RangeValues(0, 1000000000);
  bool _onlyInStock = false;
  bool _onlyDiscounted = false;
  Set<String> _selectedTags = {};
  final Set<String> _availableTags = {};
  final ScrollController _scrollController = ScrollController();
  bool _routeIsActive = false;
  double _lastStockRefreshOffset = 0;

  List<Map<String, dynamic>> get _displayProducts {
    var filtered = filterProductsByBrandSlug(_allProducts, _activeBrandSlug);
    
    // Apply price range filter
    filtered = filtered.where((p) {
      final price = (p['base_price'] as num?)?.toDouble() ?? 0.0;
      return price >= _priceRange.start && price <= _priceRange.end;
    }).toList();
    
    // Apply in-stock filter
    if (_onlyInStock) {
      filtered = filtered.where((p) {
        final stock = (p['stock_quantity'] as int?) ?? 0;
        return stock > 0;
      }).toList();
    }
    
    // Apply discount filter
    if (_onlyDiscounted) {
      filtered = filtered.where((p) {
        return p['discount_price'] != null;
      }).toList();
    }
    
    // Apply tags filter
    if (_selectedTags.isNotEmpty) {
      filtered = filtered.where((p) {
        final productTags = p['tags'] as List?;
        if (productTags == null) return false;
        final tagSet = productTags.whereType<String>().toSet();
        return _selectedTags.every((t) => tagSet.contains(t));
      }).toList();
    }
    
    // Apply sorting
    filtered.sort((a, b) {
      final aPrice = (a['base_price'] as num?)?.toDouble() ?? 0.0;
      final bPrice = (b['base_price'] as num?)?.toDouble() ?? 0.0;
      return _sortOrder == 'desc' ? aPrice.compareTo(bPrice) : bPrice.compareTo(aPrice);
    });
    
    return filtered;
  }

  @override
  void initState() {
    print(widget.storefrontUuid);
    print(widget.storefrontName);
    super.initState();
    _loadProducts();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final isActive = ModalRoute.of(context)?.isCurrent ?? false;
    if (isActive && !_routeIsActive && _allProducts.isNotEmpty) {
      _refreshStockForAll();
    }
    _routeIsActive = isActive;
  }

  void _onScroll() {
    final offset = _scrollController.offset;
    if (offset > _lastStockRefreshOffset + 600 && _allProducts.isNotEmpty) {
      _lastStockRefreshOffset = offset;
      _refreshStockForAll();
    }
  }

  Future<void> _refreshStockForAll() async {
    if (_allProducts.isEmpty) return;
    final uuids = _allProducts.map((p) => p['uuid'] as String).toList();
    final stocks = await ProductService.getBatchStock(uuids);
    if (!mounted || stocks.isEmpty) return;
    setState(() {
      for (int i = 0; i < _allProducts.length; i++) {
        final uuid = _allProducts[i]['uuid'] as String?;
        if (uuid != null && stocks.containsKey(uuid)) {
          _allProducts[i]['stock_quantity'] = stocks[uuid];
        }
      }
    });
  }

  Future<void> _loadProducts() async {
    setState(() => _isLoading = true);
    try {
      final products = await ProductService.getProductsByCategoryPath(
          widget.categoryPath ?? '', widget.selectedBrand ?? '',
          storefrontUuid: widget.storefrontUuid);

      if (mounted) {
        setState(() {
          _allProducts
            ..clear()
            ..addAll(products);
          _isLoading = false;
          _collectAvailableTags(); // always update price range after loading
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Бүтээгдэхүүнийг ачааллахад алдаа гарлаа: $e')),
        );
      }
      return;
    }

    // Brand slug + wishlist are secondary — errors here must not affect the grid
    if (widget.selectedBrand != null && widget.selectedBrand!.isNotEmpty) {
      await _resolveBrandSlug(widget.selectedBrand!);
    }
    try {
      final data = await WishlistService.getWishlist();
      if (mounted) {
        setState(() {
          _itemsFav = data.map((item) => item['product_uuid'] as String).toList();
        });
      }
    } catch (_) {
      // Not authenticated — wishlist unavailable; products still display
    }
  }

  void _collectAvailableTags() {
    final tags = <String>{};
    for (final product in _allProducts) {
      final productTags = product['tags'] as List?;
      if (productTags != null) {
        for (final tag in productTags) {
          if (tag is String && tag.isNotEmpty) {
            tags.add(tag);
          }
        }
      }
    }
    _availableTags.clear();
    _availableTags.addAll(tags);
    
    // Update price range max based on actual products
    if (_allProducts.isNotEmpty) {
      final maxPrice = _allProducts
          .map((p) => (p['base_price'] as num?)?.toDouble() ?? 0.0)
          .reduce((a, b) => a > b ? a : b);
      _priceRange = RangeValues(0, maxPrice);
    }
  }

  Future<void> _resolveBrandSlug(String brandUuid) async {
    try {
      final brands = await BrandService.getBrands();
      final match = brands.firstWhere(
        (b) => b['uuid'] == brandUuid,
        orElse: () => <String, dynamic>{},
      );
      if (mounted && match.isNotEmpty) {
        setState(() => _activeBrandSlug = match['slug'] as String?);
      }
    } catch (_) {}
  }
  
  void _sortProducts(String order) {
    if (_sortOrder == order) {
      setState(() {
        _sortOrder = '';
      });
      return;
    }
    setState(() {
      _sortOrder = order;
    });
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
        title: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(children: [
            GestureDetector(
              onTap: () => context.pop(),
              child: Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(9)),
                child: const Icon(Icons.arrow_back_ios_rounded,
                    color: Colors.white, size: 16),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                widget.categoryName.isNotEmpty
                    ? widget.categoryName
                    : 'Бүтээгдэхүүн',
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w700),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (!_isLoading)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12)),
                child: Text('${_displayProducts.length} бүтээгдэхүүн',
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w600)),
              ),
          ]),
        ),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Brand strip ──────────────────────────────────
          Container(
            color: Theme.of(context).cardColor,
            padding: const EdgeInsets.fromLTRB(12, 0, 8, 4),
            child: UserBrandsToProduct(
              horizontal: true,
              brandsSpecificity: _allProducts.map((product) => (product['brand_uuid'] as String?) ?? '').toList(),
              onBrandSelected: (slug) {
                setState(() {
                  _activeBrandSlug =
                      _activeBrandSlug == slug ? null : slug;
                });
              },
              showSelectedBrand: widget.selectedBrand
            ),
          ),
          // ── Filter pills ─────────────────────────────────
          Divider(height: 2, color: Theme.of(context).dividerColor),
          Container(
            width: double.infinity,
            color: Theme.of(context).cardColor,
            padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: [
                _pill(Icons.tune_rounded, 'Шүүлтүүр', onTap: _showFilterDialog),
                const SizedBox(width: 6),
                _pill(Icons.local_offer_rounded, 'Хямдрал', 
                  isActive: _onlyDiscounted,
                  onTap: () {
                    setState(() => _onlyDiscounted = !_onlyDiscounted);
                  }),
                const SizedBox(width: 6),
                _pill(Icons.arrow_upward_rounded, 'Үнэ', isActive: _sortOrder == 'asc', onTap: () => _sortProducts('asc')),
                const SizedBox(width: 6),
                _pill(Icons.arrow_downward_rounded, 'Үнэ', isActive: _sortOrder == 'desc', onTap: () => _sortProducts('desc')),
              ]),
            ),
          ),
          const SizedBox(height: 2),
          // ── Products ─────────────────────────────────────
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(
                        color: Color(0xFF2563EB), strokeWidth: 2.5))
                : _displayProducts.isEmpty
                    ? _buildEmptyState()
                    : GridView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          childAspectRatio: 0.58,
                          mainAxisSpacing: 6,
                          crossAxisSpacing: 6,
                        ),
                        itemCount: _displayProducts.length,
                        itemBuilder: (_, i) {
                          final product = _displayProducts[i];
                          return UserProductBriefDescriptionTile(
                            key: ValueKey(product['uuid'] ?? i),
                            productData: product,
                            categoryName: widget.categoryName,
                            originStorefrontUuid: widget.storefrontUuid,
                            originStorefrontName: widget.storefrontName,
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }

  Widget _pill(IconData icon, String label, {bool isActive = false, VoidCallback? onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: isActive ? const Color(0xFFF59E0B).withValues(alpha: 0.12) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isActive ? const Color(0xFFF59E0B) : const Color(0xFFE2E8F0), 
            width: isActive ? 1.5 : 1.2,
          ),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 14, color: isActive ? const Color(0xFFF59E0B) : const Color(0xFF64748B)),
          const SizedBox(width: 5),
          Text(label,
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: isActive ? const Color(0xFFF59E0B) : const Color(0xFF475569))),
        ]),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
              color: const Color(0xFFEFF6FF),
              borderRadius: BorderRadius.circular(40)),
          child: const Icon(Icons.inventory_2_outlined,
              size: 36, color: Color(0xFF93C5FD)),
        ),
        const SizedBox(height: 16),
        const Text('Бүтээгдэхүүн олдсонгүй',
            style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Color(0xFF64748B))),
        const SizedBox(height: 6),
        Text('Энэ ангилалд бүтээгдэхүүн байхгүй байна',
            style: TextStyle(fontSize: 13, color: Colors.grey[400])),
      ]),
    );
  }

  void _showFilterDialog() {
    showDialog(
      context: context,
      builder: (context) => _FilterDialog(
        initialPriceRange: _priceRange,
        initialOnlyInStock: _onlyInStock,
        initialOnlyDiscounted: _onlyDiscounted,
        initialSelectedTags: _selectedTags,
        availableTags: _availableTags,
        onApply: (priceRange, onlyInStock, onlyDiscounted, selectedTags) {
          setState(() {
            _priceRange = priceRange;
            _onlyInStock = onlyInStock;
            _onlyDiscounted = onlyDiscounted;
            _selectedTags = selectedTags;
          });
        },
      ),
    );
  }
}

class _FilterDialog extends StatefulWidget {
  final RangeValues initialPriceRange;
  final bool initialOnlyInStock;
  final bool initialOnlyDiscounted;
  final Set<String> initialSelectedTags;
  final Set<String> availableTags;
  final void Function(RangeValues, bool, bool, Set<String>) onApply;

  const _FilterDialog({
    required this.initialPriceRange,
    required this.initialOnlyInStock,
    required this.initialOnlyDiscounted,
    required this.initialSelectedTags,
    required this.availableTags,
    required this.onApply,
  });

  @override
  State<_FilterDialog> createState() => _FilterDialogState();
}

class _FilterDialogState extends State<_FilterDialog> {
  late RangeValues _priceRange;
  late bool _onlyInStock;
  late bool _onlyDiscounted;
  late Set<String> _selectedTags;

  @override
  void initState() {
    super.initState();
    _priceRange = widget.initialPriceRange;
    _onlyInStock = widget.initialOnlyInStock;
    _onlyDiscounted = widget.initialOnlyDiscounted;
    _selectedTags = Set.from(widget.initialSelectedTags);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        width: double.infinity,
        constraints: const BoxConstraints(maxHeight: 600),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF6366F1).withValues(alpha: isDark ? 0.25 : 0.12),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header with gradient accent
            Container(
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              ),
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.tune_rounded, color: Colors.white, size: 20),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'Шүүлтүүр',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.close_rounded, color: Colors.white, size: 18),
                    ),
                  ),
                ],
              ),
            ),
            // Filter sections
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Price range
                    _buildSectionTitle('Үнийн хязгаар'),
                    const SizedBox(height: 12),
                    _buildPriceRangeSection(),
                    const SizedBox(height: 20),
                    
                    // Toggles
                    _buildSectionTitle('Нэмэлт шүүлтүүр'),
                    const SizedBox(height: 12),
                    _buildToggleSection(),
                    const SizedBox(height: 20),
                    
                    // Tags
                    if (widget.availableTags.isNotEmpty) ...[
                      _buildSectionTitle('Тагууд'),
                      const SizedBox(height: 12),
                      _buildTagsSection(),
                    ],
                  ],
                ),
              ),
            ),
            // Footer buttons
            Container(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor,
                border: Border(
                  top: BorderSide(
                    color: Theme.of(context).dividerColor,
                    width: 1,
                  ),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () {
                        setState(() {
                          _priceRange = RangeValues(0, widget.initialPriceRange.end);
                          _onlyInStock = false;
                          _onlyDiscounted = false;
                          _selectedTags.clear();
                        });
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        decoration: BoxDecoration(
                          color: Colors.grey.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: Colors.grey.withValues(alpha: 0.3),
                          ),
                        ),
                        child: const Text(
                          'Цэвэрлэх',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: GestureDetector(
                      onTap: () {
                        widget.onApply(_priceRange, _onlyInStock, _onlyDiscounted, _selectedTags);
                        Navigator.pop(context);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF6366F1).withValues(alpha: 0.35),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: const Text(
                          'Хадгалах',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w700,
        color: Theme.of(context).textTheme.titleMedium?.color,
      ),
    );
  }

  Widget _buildPriceRangeSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: const Color(0xFF6366F1).withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: const Color(0xFF6366F1).withValues(alpha: 0.2),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Доод',
                    style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${_priceRange.start.toInt()}₮',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF6366F1),
                    ),
                  ),
                ],
              ),
              const Icon(Icons.remove_rounded, size: 16, color: Color(0xFF6366F1)),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Text(
                    'Дээд',
                    style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${_priceRange.end.toInt()}₮',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF6366F1),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        RangeSlider(
          values: _priceRange,
          min: 0,
          max: widget.initialPriceRange.end,
          divisions: 100,
          activeColor: const Color(0xFF6366F1),
          inactiveColor: const Color(0xFF6366F1).withValues(alpha: 0.2),
          onChanged: (values) {
            setState(() => _priceRange = values);
          },
        ),
      ],
    );
  }

  Widget _buildToggleSection() {
    return Column(
      children: [
        _buildToggleTile(
          icon: Icons.inventory_2_rounded,
          label: 'Зөвхөн бэлэн бүтээгдэхүүн',
          value: _onlyInStock,
          color: const Color(0xFF10B981),
          onChanged: (value) => setState(() => _onlyInStock = value),
        ),
        const SizedBox(height: 10),
        _buildToggleTile(
          icon: Icons.local_offer_rounded,
          label: 'Зөвхөн хямдралтай',
          value: _onlyDiscounted,
          color: const Color(0xFFF59E0B),
          onChanged: (value) => setState(() => _onlyDiscounted = value),
        ),
      ],
    );
  }

  Widget _buildToggleTile({
    required IconData icon,
    required String label,
    required bool value,
    required Color color,
    required ValueChanged<bool> onChanged,
  }) {
    return GestureDetector(
      onTap: () => onChanged(!value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: value ? color.withValues(alpha: 0.12) : Colors.grey.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: value ? color.withValues(alpha: 0.4) : Colors.grey.withValues(alpha: 0.2),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: value ? color : color.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 18, color: value ? Colors.white : color),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: value ? color : Theme.of(context).textTheme.bodyMedium?.color,
                ),
              ),
            ),
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 44,
              height: 24,
              decoration: BoxDecoration(
                color: value ? color : Colors.grey.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(12),
              ),
              child: AnimatedAlign(
                duration: const Duration(milliseconds: 200),
                alignment: value ? Alignment.centerRight : Alignment.centerLeft,
                child: Padding(
                  padding: const EdgeInsets.all(2),
                  child: Container(
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.15),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTagsSection() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: widget.availableTags.map((tag) {
        final isSelected = _selectedTags.contains(tag);
        return GestureDetector(
          onTap: () {
            setState(() {
              if (isSelected) {
                _selectedTags.remove(tag);
              } else {
                _selectedTags.add(tag);
              }
            });
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: isSelected 
                  ? const Color(0xFF8B5CF6).withValues(alpha: 0.15)
                  : Colors.grey.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isSelected 
                    ? const Color(0xFF8B5CF6).withValues(alpha: 0.4)
                    : Colors.grey.withValues(alpha: 0.2),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isSelected ? Icons.check_circle_rounded : Icons.circle_outlined,
                  size: 16,
                  color: isSelected ? const Color(0xFF8B5CF6) : Colors.grey[400],
                ),
                const SizedBox(width: 6),
                Text(
                  tag,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: isSelected 
                        ? const Color(0xFF8B5CF6)
                        : Theme.of(context).textTheme.bodyMedium?.color,
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}
