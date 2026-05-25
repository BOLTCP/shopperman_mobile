import 'package:flutter/material.dart';
import 'package:shopperman_mobile/features/admin/widgets/brands_strip.dart';
import 'package:shopperman_mobile/features/admin/widgets/product_tile.dart';
import 'package:shopperman_mobile/services/product_service.dart';
import 'package:shopperman_mobile/shared/widgets/app_bar.dart';

class FilteredPageNavigation extends StatefulWidget {
  final String categoryId;
  final String categoryName;
  final String? categoryPath;

  const FilteredPageNavigation({
    super.key,
    required this.categoryId,
    required this.categoryName,
    this.categoryPath,
  });

  @override
  State<FilteredPageNavigation> createState() => _FilteredPageNavigationState();
}

class _FilteredPageNavigationState extends State<FilteredPageNavigation> {
  final PageController _pageController = PageController(viewportFraction: 1.0);
  final List<Widget> _productPages = [];
  final List<Map<String, dynamic>> _allProducts = [];
  int _currentPage = 0;
  bool _isLoading = true;

  Future<void> _loadProducts() async {
    setState(() => _isLoading = true);
    try {
      final categoryPath = widget.categoryPath ?? '';
      final products = await ProductService.getProductsByCategoryPath(categoryPath, '');
      setState(() {
        _allProducts.clear();
        _allProducts.addAll(products);
        _populateProductPages();
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Бүтээгдэхүүнийг ачааллахад алдаа гарлаа: $e')),
        );
      }
    }
  }

  void _populateProductPages() {
    _productPages.clear();
    const productsPerPage = 6;

    for (int page = 0; page < (_allProducts.length / productsPerPage).ceil(); page++) {
      final startIndex = page * productsPerPage;
      final endIndex = (startIndex + productsPerPage).clamp(0, _allProducts.length);
      final pageProducts = _allProducts.sublist(startIndex, endIndex);

      _productPages.add(
        GridView.count(
          crossAxisCount: 2,
          childAspectRatio: 0.60,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          padding: const EdgeInsets.fromLTRB(16, 8, 28, 16),
          physics: const NeverScrollableScrollPhysics(),
          children: pageProducts
              .map((product) => ProductBriefDescriptionTile(productData: product))
              .toList(),
        ),
      );
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isSmallScreen = screenWidth <= 375;
    final isVerySmallScreen = screenWidth <= 320;

    return Scaffold(
      backgroundColor: const Color(0xFFF0F4FF),
      appBar: appBarWidgetGoBack(context, screenWidth, isSmallScreen, isVerySmallScreen),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Category header ──────────────────────────────
          Container(
            width: double.infinity,
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(
                bottom: BorderSide(color: Color(0xFFE2E8F0), width: 1),
              ),
            ),
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        widget.categoryName.isNotEmpty
                            ? widget.categoryName
                            : 'Бүтээгдэхүүн',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF1E293B),
                          letterSpacing: -0.3,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (!_isLoading)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEFF6FF),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '${_allProducts.length} бүтээгдэхүүн байна',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF2563EB),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                // ── Brand chips ───────────────────────────
                const BrandsToProduct(),
              ],
            ),
          ),
          // ── Filter chips ───────────────────────────────
          Container(
            width: double.infinity,
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _FilterPill(icon: Icons.tune_rounded, label: 'Шүүлтүүр', filled: false),
                  const SizedBox(width: 8),
                  _FilterPill(icon: Icons.bolt_rounded, label: 'Шинэ', filled: false),
                  const SizedBox(width: 8),
                  _FilterPill(icon: Icons.arrow_upward_rounded, label: 'Үнэ', filled: false),
                  const SizedBox(width: 8),
                  _FilterPill(icon: Icons.arrow_downward_rounded, label: 'Үнэ', filled: false),
                ],
              ),
            ),
          ),
          const SizedBox(height: 2),
          // ── Product grid ──────────────────────────────
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(
                      color: Color(0xFF2563EB),
                      strokeWidth: 2.5,
                    ),
                  )
                : _productPages.isEmpty
                    ? _buildEmptyState()
                    : Stack(
                        children: [
                          PageView.builder(
                            controller: _pageController,
                            scrollDirection: Axis.vertical,
                            onPageChanged: (index) =>
                                setState(() => _currentPage = index),
                            itemCount: _productPages.length,
                            itemBuilder: (_, index) => _productPages[index],
                          ),
                          // ── Slim page dots ──────────────────
                          if (_productPages.length > 1)
                            Positioned(
                              right: 8,
                              top: 0,
                              bottom: 0,
                              child: Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: List.generate(
                                    _productPages.length,
                                    (index) => AnimatedContainer(
                                      duration: const Duration(milliseconds: 280),
                                      curve: Curves.easeInOut,
                                      margin: const EdgeInsets.symmetric(vertical: 3),
                                      width: 5,
                                      height: _currentPage == index ? 22 : 5,
                                      decoration: BoxDecoration(
                                        color: _currentPage == index
                                            ? const Color(0xFF2563EB)
                                            : const Color(0xFFCBD5E1),
                                        borderRadius: BorderRadius.circular(4),
                                      ),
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
    );
  }

  // ignore: non_constant_identifier_names
  Widget _FilterPill({required IconData icon, required String label, required bool filled}) {
    return GestureDetector(
      onTap: () {},
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: filled ? const Color(0xFF2563EB) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: filled ? const Color(0xFF2563EB) : const Color(0xFFE2E8F0),
            width: 1.2,
          ),
          boxShadow: filled
              ? [
                  BoxShadow(
                    color: const Color(0xFF2563EB).withValues(alpha: 0.25),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ]
              : [],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 14,
              color: filled ? Colors.white : const Color(0xFF64748B),
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: filled ? Colors.white : const Color(0xFF475569),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: const Color(0xFFEFF6FF),
              borderRadius: BorderRadius.circular(40),
            ),
            child: const Icon(
              Icons.inventory_2_outlined,
              size: 36,
              color: Color(0xFF93C5FD),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Бүтээгдэхүүн олдсонгүй',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Энэ ангилалд бүтээгдэхүүн байхгүй байна',
            style: TextStyle(fontSize: 13, color: Colors.grey[400]),
          ),
        ],
      ),
    );
  }
}
