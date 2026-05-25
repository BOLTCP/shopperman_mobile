import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shopperman_mobile/services/brand_service.dart';
import 'package:shopperman_mobile/shared/utils/category_icon_delegator.dart';

/// [horizontal] = true  → compact horizontal strip (for filtered page header)
/// [horizontal] = false → full 3-column grid (for search page Брэнд tab)
class UserBrandsToProduct extends StatefulWidget {
  final bool horizontal;
  final void Function(String? slug)? onBrandSelected;
  final void Function(String? uuid)? onBrandUuidSelected;
  final String? showSelectedBrand;
  final List<String>? brandsSpecificity;
  const UserBrandsToProduct({super.key, this.horizontal = false, this.onBrandSelected, this.onBrandUuidSelected, this.showSelectedBrand, this.brandsSpecificity});

  @override
  State<UserBrandsToProduct> createState() => _UserBrandsToProductState();
}

class _UserBrandsToProductState extends State<UserBrandsToProduct> {
  List<Map<String, dynamic>> _brands = [];
  List<Map<String, dynamic>> _brandsCats = [];
  String? selectedBrand;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadBrands();
    selectedBrand = widget.showSelectedBrand;
  }

  Future<void> _loadBrands() async {
    setState(() => _isLoading = true);
    try {
      final brands = await BrandService.getBrands();
      if (widget.brandsSpecificity?.isNotEmpty == true) {
        _brands = brands.where((brand) => widget.brandsSpecificity!.contains(brand['uuid'])).toList();
      } else {
        _brands = brands;
      } 
      if (mounted) setState(() { _isLoading = false; });
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _onBrandSelected(String brandUuid) async {
    setState(() {
      selectedBrand = brandUuid;
    });

    try {
      final brandsCats = await BrandService.getBrandsCats(brandUuid);
      if (mounted) {
        setState(() {
          _brandsCats = brandsCats;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Алдаа: $e')),
        );
      }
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
        child: Row(
          mainAxisSize: MainAxisSize.max, 
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
          const SizedBox(height: 12),
          const Text('Брэндгүй',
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
          final isSelected = selectedBrand == brand['uuid'];
          return GestureDetector(
            onTap: () {
              final newUuid = selectedBrand == brand['uuid'] ? null : brand['uuid'];
              setState(() => selectedBrand = newUuid);
              if (widget.onBrandUuidSelected != null) {
                widget.onBrandUuidSelected!(newUuid);
              } else if (widget.onBrandSelected != null) {
                final slug = brand['slug'] as String?;
                widget.onBrandSelected!(slug);
              } else {
                _onBrandSelected(brand['uuid']);
              }
            },
            child: SizedBox(
              width: 72,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: isSelected ? const Color(0xFFEFF6FF) : Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: isSelected 
                          ? Border.all(color: const Color(0xFF2563EB), width: 1.5)
                          : null,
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
                    style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w500,
                        color: Theme.of(context).textTheme.bodySmall?.color),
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
    return Column(
      children: [
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 4,
            childAspectRatio: 0.85,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
          ),
          itemCount: _brands.length,
          itemBuilder: (_, index) {
            final brand = _brands[index];
            final isSelected = selectedBrand == brand['uuid'];
            return GestureDetector(
              onTap: () {
                _onBrandSelected(brand['uuid']);
              },
              child: Container(
                decoration: BoxDecoration(
                  color: Theme.of(context).cardColor,
                  borderRadius: BorderRadius.circular(14),
                  border: isSelected
                      ? Border.all(color: const Color(0xFF2563EB), width: 1.5)
                      : null,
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
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Theme.of(context).textTheme.labelMedium?.color),
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ]),
              ),
            );
          },
        ),
        if (selectedBrand != null && _brandsCats.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: EdgeInsets.only(bottom: 8),
                  child: Text(
                    '${_brands.firstWhere((brand) => brand['uuid'] == selectedBrand, orElse: () => <String, dynamic>{})['brand_name'] ?? ''} брэндийн ангилалууд:',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: Theme.of(context).textTheme.titleSmall?.color,
                    ),
                  ),
                ),
                SizedBox(
                  height: 200,
                  child: ListView(
                  children: List.generate(_brandsCats.length, (index) { 
                    final iconMeta = getCategoryIcon(_brandsCats[index]['categories']['slug']);

                    final cat = _brandsCats[index];
                    final catInfo = cat['categories'] as Map<String, dynamic>?;
                    final catName = catInfo?['cat_name'] ?? 'Нэр байхгүй';
                    return ListTile(
                      onTap: () {
                        context.push(
                          '/user_filtered_page_navigation',
                          extra: {
                            'categoryId': catInfo?['category_id'],
                            'categoryName': catName,
                            'categoryPath': catInfo?['path_string'],
                            'selectedBrand': selectedBrand,
                          },
                        );
                      },
                      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                      leading: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: const Color(0xFFEFF6FF),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(iconMeta.icon, size: 18, color: iconMeta.iconColor),
                      ),
                      title: Text(
                        catName,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Theme.of(context).textTheme.bodyMedium?.color,
                        ),
                      ),
                    );
                  }),
                ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
