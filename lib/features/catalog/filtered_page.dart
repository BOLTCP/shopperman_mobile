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

  const UserFilteredPageNavigation({
    super.key,
    required this.categoryId,
    required this.categoryName,
    this.categoryPath,
    this.selectedBrand,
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
  String _sortOrder = 'asc';

  List<Map<String, dynamic>> get _displayProducts {
    final filtered = filterProductsByBrandSlug(_allProducts, _activeBrandSlug);
    filtered.sort((a, b) {
      final aPrice = (a['base_price'] as num?)?.toDouble() ?? 0.0;
      final bPrice = (b['base_price'] as num?)?.toDouble() ?? 0.0;
      return _sortOrder == 'desc' ? aPrice.compareTo(bPrice) : bPrice.compareTo(aPrice);
    });
    return filtered;
  }

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  Future<void> _loadProducts() async {

    setState(() => _isLoading = true);
    try {
      final products = await ProductService.getProductsByCategoryPath(
          widget.categoryPath ?? '', widget.selectedBrand ?? '');
      if (mounted) {
        setState(() {
          _allProducts
            ..clear()
            ..addAll(products);
          _isLoading = false;
        });
      }

      if (widget.selectedBrand != null) {
        await _resolveBrandSlug(widget.selectedBrand!);
      }

      final data = await WishlistService.getWishlist();
      
      if (mounted) setState(() { _itemsFav = data.map((item) => item['product_uuid'] as String).toList(); });

    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content:
                  Text('Бүтээгдэхүүнийг ачааллахад алдаа гарлаа: $e')),
        );
      }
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
            padding: const EdgeInsets.fromLTRB(16, 0, 10, 6),
            child: UserBrandsToProduct(
              horizontal: true,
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
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: [
                _pill(Icons.tune_rounded, 'Шүүлтүүр'),
                const SizedBox(width: 8),
                _pill(Icons.bolt_rounded, 'Шинэ'),
                const SizedBox(width: 8),
                _pill(Icons.arrow_upward_rounded, 'Үнэ', onTap: () => _sortProducts('asc')),
                const SizedBox(width: 8),
                _pill(Icons.arrow_downward_rounded, 'Үнэ', onTap: () => _sortProducts('desc')),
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
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          childAspectRatio: 0.60,
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 12,
                        ),
                        itemCount: _displayProducts.length,
                        itemBuilder: (_, i) {
                          final product = _displayProducts[i];
                          return UserProductBriefDescriptionTile(
                            key: ValueKey(product['uuid'] ?? i),
                            productData: product,
                            categoryName: widget.categoryName,
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }

  Widget _pill(IconData icon, String label, {VoidCallback? onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFE2E8F0), width: 1.2),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 14, color: const Color(0xFF64748B)),
          const SizedBox(width: 5),
          Text(label,
              style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF475569))),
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
}
