import 'package:flutter/material.dart';
import 'package:shopperman_mobile/services/brand_service.dart';

/// [horizontal] = true  → compact horizontal strip (for filtered page header)
/// [horizontal] = false → full 3-column grid (for search page Брэнд tab)
class UserBrandsToProduct extends StatefulWidget {
  final bool horizontal;
  const UserBrandsToProduct({super.key, this.horizontal = false});

  @override
  State<UserBrandsToProduct> createState() => _UserBrandsToProductState();
}

class _UserBrandsToProductState extends State<UserBrandsToProduct> {
  List<Map<String, dynamic>> _brands = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadBrands();
  }

  Future<void> _loadBrands() async {
    setState(() => _isLoading = true);
    try {
      final brands = await BrandService.getBrands();
      if (mounted) setState(() { _brands = brands; _isLoading = false; });
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(
            color: Color(0xFF2563EB), strokeWidth: 2),
      );
    }
    if (_brands.isEmpty) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
                color: const Color(0xFFEFF6FF),
                borderRadius: BorderRadius.circular(18)),
            child: const Icon(Icons.storefront_rounded,
                size: 30, color: Color(0xFF93C5FD)),
          ),
          const SizedBox(height: 12),
          const Text('Брэнд олдсонгүй',
              style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF64748B))),
        ]),
      );
    }

    return widget.horizontal ? _buildHorizontal() : _buildGrid();
  }

  Widget _buildHorizontal() {
    return SizedBox(
      height: 88,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _brands.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (_, index) {
          final brand = _brands[index];
          return GestureDetector(
            onTap: () {},
            child: SizedBox(
              width: 72,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: brand['logo_url'] != null &&
                              (brand['logo_url'] as String).isNotEmpty
                          ? Image.network(brand['logo_url'],
                              fit: BoxFit.contain,
                              errorBuilder: (_, _, _) => const Icon(
                                  Icons.storefront_rounded,
                                  size: 24,
                                  color: Color(0xFFCBD5E1)))
                          : const Icon(Icons.storefront_rounded,
                              size: 24, color: Color(0xFFCBD5E1)),
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    brand['brand_name'] ?? '',
                    style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFF475569)),
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildGrid() {
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        childAspectRatio: 0.85,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemCount: _brands.length,
      itemBuilder: (_, index) {
        final brand = _brands[index];
        return GestureDetector(
          onTap: () {},
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              boxShadow: const [
                BoxShadow(
                    color: Color(0x0A000000),
                    blurRadius: 8,
                    offset: Offset(0, 2))
              ],
            ),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE2E8F0))),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: brand['logo_url'] != null &&
                          (brand['logo_url'] as String).isNotEmpty
                      ? Image.network(brand['logo_url'],
                          fit: BoxFit.contain,
                          errorBuilder: (_, _, _) => const Icon(
                              Icons.storefront_rounded,
                              size: 26,
                              color: Color(0xFFCBD5E1)))
                      : const Icon(Icons.storefront_rounded,
                          size: 26, color: Color(0xFFCBD5E1)),
                ),
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Text(
                  brand['brand_name'] ?? 'Нэр байхгүй',
                  style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF1E293B)),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ]),
          ),
        );
      },
    );
  }
}
