const Map<String, String> _brandSlugToSkuPrefix = {
  'apple': 'APL',
  'samsung': 'SAM',
  'gobi-cashmere': 'GBC',
  'michel-amazonka': 'MCH',
  'byd': 'BYD',
  'lhamour': 'LHM',
  'эхлэл': 'EKH',
  'zara clothes': 'ZAR',
  'tesla': 'TSL',
};

String? skuPrefixForBrand(String slug) =>
    _brandSlugToSkuPrefix[slug.toLowerCase()];

List<Map<String, dynamic>> filterProductsByBrandSlug(
  List<Map<String, dynamic>> products,
  String? slug,
) {
  if (slug == null || slug.isEmpty) return products;
  
  // Filter by brand_uuid directly instead of SKU prefix matching
  // This works for both platform and storefront products
  products = products.where((product) {
    final brandUuid = product['brand_uuid'] as String?;
    return brandUuid == slug;
  }).toList();

  return products;
}
