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
  final prefix = skuPrefixForBrand(slug);
  if (prefix == null) return products;
  final prefixLower = prefix.toLowerCase();

  products = products.where((product) {
    final sku = (product['sku'] as String?)?.toLowerCase() ?? '';
    return sku.split('-').contains(prefixLower);
  }).toList();

  return products;
}
