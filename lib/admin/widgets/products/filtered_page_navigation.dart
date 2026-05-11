import 'package:flutter/material.dart';
import 'package:shopperman_mobile/admin/widgets/products/widgets/brands_to_product.dart';
import 'package:shopperman_mobile/admin/widgets/products/widgets/product_brief_description_tile.dart';
import 'package:shopperman_mobile/widgets/appBar.dart';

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
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    _populateDemoProducts();
  }

  void _populateDemoProducts() {
    // Create demo product pages (2x3 grid per page = 6 products per page)
    for (int page = 0; page < 3; page++) {
      _productPages.add(
        GridView.count(
          crossAxisCount: 2,
          childAspectRatio: 0.65,
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          padding: const EdgeInsets.all(8),
          physics: const NeverScrollableScrollPhysics(),
          children: List.generate(
            6,
            (index) => const ProductBriefDescriptionTile(),
          ),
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
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isSmallScreen = screenWidth <= 375;
    final isVerySmallScreen = screenWidth <= 320;

    return Scaffold(
      appBar: appBarWidgetGoBack(context, screenWidth, isSmallScreen, isVerySmallScreen),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            // Space reserved for babybio card at top
            const BrandsToProduct(),
            // Filter and New Sales buttons
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  ElevatedButton(
                    onPressed: () {
                      // TODO: Implement filter functionality
                    },
                    child: const Text('Filter'),
                  ),
                  ElevatedButton(
                    onPressed: () {
                      // TODO: Implement new sales functionality
                    },
                    child: const Text('New Sales'),
                  ),
                ],
              ),
            ),
            // Product grid with snap scrolling
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                scrollDirection: Axis.vertical,
                onPageChanged: (index) {
                  setState(() {
                    _currentPage = index;
                  });
                },
                itemCount: _productPages.length,
                itemBuilder: (context, index) {
                  return _productPages[index];
                },
              ),
            ),
            // Page indicator
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  _productPages.length,
                  (index) => AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    height: 8,
                    width: _currentPage == index ? 24 : 8,
                    decoration: BoxDecoration(
                      color: _currentPage == index ? Colors.blue : Colors.grey,
                      borderRadius: BorderRadius.circular(4),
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
}
