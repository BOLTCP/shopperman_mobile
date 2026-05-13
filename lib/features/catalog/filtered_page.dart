import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shopperman_mobile/features/catalog/widgets/brands_strip.dart';
import 'package:shopperman_mobile/features/catalog/widgets/product_tile.dart';
import 'package:shopperman_mobile/services/product_service.dart';

class UserFilteredPageNavigation extends StatefulWidget {
  final String categoryId;
  final String categoryName;
  final String? categoryPath;

  const UserFilteredPageNavigation({
    super.key,
    required this.categoryId,
    required this.categoryName,
    this.categoryPath,
  });

  @override
  State<UserFilteredPageNavigation> createState() =>
      _UserFilteredPageNavigationState();
}

class _UserFilteredPageNavigationState
    extends State<UserFilteredPageNavigation> {
  final PageController _pageController = PageController(viewportFraction: 1.0);
  final List<Widget> _productPages = [];
  final List<Map<String, dynamic>> _allProducts = [];
  int _currentPage = 0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _loadProducts() async {
    setState(() => _isLoading = true);
    try {
      final products = await ProductService.getProductsByCategoryPath(
          widget.categoryPath ?? '');
      if (mounted) {
        setState(() {
          _allProducts
            ..clear()
            ..addAll(products);
          _populateProductPages();
          _isLoading = false;
        });
      }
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

  void _populateProductPages() {
    _productPages.clear();
    const productsPerPage = 6;
    for (int page = 0;
        page < (_allProducts.length / productsPerPage).ceil();
        page++) {
      final start = page * productsPerPage;
      final end = (start + productsPerPage).clamp(0, _allProducts.length);
      final pageProducts = _allProducts.sublist(start, end);
      _productPages.add(GridView.count(
        crossAxisCount: 2,
        childAspectRatio: 0.60,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        padding: const EdgeInsets.fromLTRB(16, 8, 28, 16),
        physics: const NeverScrollableScrollPhysics(),
        children: pageProducts
            .map((p) => UserProductBriefDescriptionTile(productData: p, categoryName: widget.categoryName))
            .toList(),
      ));
    }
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
                child: Text('${_allProducts.length} бүтээгдэхүүн',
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
          // ── Brand strip ─────────────────────────────────
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: const UserBrandsToProduct(horizontal: true),
          ),
          // ── Filter pills ─────────────────────────────────
          Container(
            width: double.infinity,
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: [
                _pill(Icons.tune_rounded, 'Шүүлтүүр'),
                const SizedBox(width: 8),
                _pill(Icons.bolt_rounded, 'Шинэ'),
                const SizedBox(width: 8),
                _pill(Icons.arrow_upward_rounded, 'Үнэ'),
                const SizedBox(width: 8),
                _pill(Icons.arrow_downward_rounded, 'Үнэ'),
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
                : _productPages.isEmpty
                    ? _buildEmptyState()
                    : Stack(children: [
                        PageView.builder(
                          controller: _pageController,
                          scrollDirection: Axis.vertical,
                          onPageChanged: (i) =>
                              setState(() => _currentPage = i),
                          itemCount: _productPages.length,
                          itemBuilder: (_, i) => _productPages[i],
                        ),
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
                                  (i) => AnimatedContainer(
                                    duration:
                                        const Duration(milliseconds: 280),
                                    curve: Curves.easeInOut,
                                    margin: const EdgeInsets.symmetric(
                                        vertical: 3),
                                    width: 5,
                                    height: _currentPage == i ? 22 : 5,
                                    decoration: BoxDecoration(
                                      color: _currentPage == i
                                          ? const Color(0xFF2563EB)
                                          : const Color(0xFFCBD5E1),
                                      borderRadius:
                                          BorderRadius.circular(4),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ]),
          ),
        ],
      ),
    );
  }

  Widget _pill(IconData icon, String label) {
    return Container(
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
