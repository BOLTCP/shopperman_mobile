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
  late List<String>? brandsSpecificity;
  UserBrandsToProduct({super.key, this.horizontal = false, this.onBrandSelected, this.onBrandUuidSelected, this.showSelectedBrand, this.brandsSpecificity});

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

  @override
  void didUpdateWidget(covariant UserBrandsToProduct oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldIds = List<String>.from(oldWidget.brandsSpecificity ?? [])..sort();
    final newIds = List<String>.from(widget.brandsSpecificity ?? [])..sort();
    if (oldIds.join() != newIds.join()) {
      _loadBrands();
    }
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
                      child: brand['slug'] != null &&
                              (brand['slug'] as String).isNotEmpty
                          ? Image.network('https://logos-api.apistemic.com/domain:${brand['slug']}.com?fallback=404',
                              fit: BoxFit.contain,
                              errorBuilder: (_, _, _) => Center(
                                child: Text(
                                  (brand['slug'] as String).isNotEmpty 
                                      ? (brand['slug'] as String)[0].toUpperCase()
                                      : '',
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF64748B),
                                  ),
                                ),
                              ))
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
    return SingleChildScrollView(
      child: Column(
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
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOut,
                  decoration: BoxDecoration(
                    color: isSelected ? const Color(0xFFEFF6FF) : Theme.of(context).cardColor,
                    borderRadius: BorderRadius.circular(14),
                    border: isSelected
                        ? Border.all(color: const Color(0xFF2563EB), width: 1.5)
                        : Border.all(color: Theme.of(context).dividerColor, width: 0.8),
                    boxShadow: isSelected
                        ? const [BoxShadow(color: Color(0x1A2563EB), blurRadius: 10, offset: Offset(0, 3))]
                        : const [BoxShadow(color: Color(0x0A000000), blurRadius: 8, offset: Offset(0, 2))],
                  ),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                          color: isSelected ? Colors.white : const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isSelected ? const Color(0xFFBFDBFE) : const Color(0xFFE2E8F0),
                          )),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: brand['slug'] != null &&
                                (brand['slug'] as String).isNotEmpty
                            ? Image.network('https://logos-api.apistemic.com/domain:${brand['slug']}.com?fallback=404',
                              fit: BoxFit.contain,
                              errorBuilder: (_, _, _) => Center(
                                child: Text(
                                  (brand['slug'] as String).isNotEmpty 
                                      ? (brand['slug'] as String)[0].toUpperCase()
                                      : '',
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF64748B),
                                  ),
                                ),
                              ))
                          : const Icon(Icons.storefront_rounded,
                              size: 24, color: Color(0xFFCBD5E1)),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Text(
                        brand['brand_name'] ?? 'Нэр байхгүй',
                        style: TextStyle(
                            fontSize: 11,
                            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                            color: isSelected
                                ? const Color(0xFF2563EB)
                                : Theme.of(context).textTheme.labelMedium?.color),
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
            AnimatedSize(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOut,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                child: Container(
                  decoration: BoxDecoration(
                    color: Theme.of(context).cardColor,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                    boxShadow: const [
                      BoxShadow(color: Color(0x0D000000), blurRadius: 16, offset: Offset(0, 4)),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                        decoration: BoxDecoration(
                          color: Theme.of(context).scaffoldBackgroundColor,
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: const Color(0xFFEFF6FF),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(Icons.grid_view_rounded, size: 14, color: Color(0xFF2563EB)),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                '${_brands.firstWhere((b) => b['uuid'] == selectedBrand, orElse: () => <String, dynamic>{})['brand_name'] ?? ''} ангилалууд',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: Theme.of(context).textTheme.titleSmall?.color,
                                  letterSpacing: -0.2,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: const Color(0xFF2563EB),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                '${_brandsCats.length}',
                                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(14, 12, 14, 16),
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: _brandsCats.map((cat) {
                            final catInfo = cat['categories'] as Map<String, dynamic>?;
                            final catName = catInfo?['cat_name'] ?? 'Нэр байхгүй';
                            final iconMeta = getCategoryIcon(catInfo?['slug'] ?? '');
                            return GestureDetector(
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
                              child: Container(
                                padding: const EdgeInsets.fromLTRB(10, 8, 12, 8),
                                decoration: BoxDecoration(
                                  color: iconMeta.backgroundColor,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: iconMeta.iconColor.withOpacity(0.18),
                                    width: 1,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(iconMeta.icon, size: 15, color: iconMeta.iconColor),
                                    const SizedBox(width: 7),
                                    Text(
                                      catName,
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: iconMeta.iconColor,
                                      ),
                                    ),
                                    const SizedBox(width: 5),
                                    Icon(Icons.arrow_forward_ios_rounded, size: 9, color: iconMeta.iconColor.withOpacity(0.5)),
                                  ],
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          if (selectedBrand != null && _brandsCats.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardColor,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.folder_open_rounded, size: 16, color: Color(0xFF94A3B8)),
                    SizedBox(width: 8),
                    Text(
                      'Ангилал байхгүй',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: Color(0xFF94A3B8)),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
