import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shopperman_mobile/services/guest_service.dart';
import 'package:shopperman_mobile/services/product_service.dart';
import 'package:palette_generator/palette_generator.dart';

class UserProductBriefDescriptionTile extends StatefulWidget {
  final Map<String, dynamic>? productData;
  final String? categoryName;
  final bool? onSaleOnly;
  final String? originStorefrontUuid;
  final String? originStorefrontName;
  const UserProductBriefDescriptionTile({
    super.key,
    this.productData,
    this.categoryName,
    this.onSaleOnly,
    this.originStorefrontUuid,
    this.originStorefrontName,
  });

  @override
  State<UserProductBriefDescriptionTile> createState() =>
      _UserProductBriefDescriptionTileState();
}

class _UserProductBriefDescriptionTileState
    extends State<UserProductBriefDescriptionTile> {
  String? productName;
  String? imageUrl;
  double? basePrice;
  double? discountPrice;
  int discountPercentage = 0;
  bool isFavourited = false;
  String? sku;
  int? stockQuantity;
  String? description;
  String? brandName;
  Color dominantColor = const Color(0xFFF5F5F5);
  String? brandLogo;

  @override
  void initState() {
    super.initState();
    _loadProductData();
  }

  @override
  void didUpdateWidget(UserProductBriefDescriptionTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.productData?['uuid'] == widget.productData?['uuid']) {
      final newStock = (widget.productData?['stock_quantity'] as num?)?.toInt();
      if (newStock != stockQuantity) setState(() => stockQuantity = newStock);
    } else {
      _loadProductData();
    }
  }

  Future<void> _refreshTileStock() async {
    final uuid = widget.productData?['uuid'] as String?;
    if (uuid == null || uuid.isEmpty) return;
    try {
      final stock = await ProductService.getProductStock(productUuid: uuid);
      if (mounted) setState(() => stockQuantity = stock);
    } catch (_) {}
  }

  Future<void> _loadProductData() async {
    final product = widget.productData;
    if (product == null) return;
    final bp = (product['base_price'] as num?)?.toDouble() ?? 0.0;
    final dp = (product['discount_price'] as num?)?.toDouble();
    final brands = product['brands'] as Map<String, dynamic>?;
    final prefs = await SharedPreferences.getInstance();
    final productUuids = prefs.getStringList('productUuid') ?? [];

    if (!mounted) return;
    setState(() {
      if (brands != null) {
        brandLogo = brands['slug'] as String?;
      }
      productName = product['name'] as String?;
      final rawImages = product['images_url'];
      imageUrl = (product['thumbnail_url'] as String?) ??
          (rawImages is List && rawImages.isNotEmpty ? rawImages[0].toString() : null);
      basePrice = bp;
      discountPrice = dp;
      discountPercentage = dp != null && bp > 0
          ? ((bp - dp) / bp * 100).round()
          : 0;
      brandName = brands?['brand_name'] as String?;
      sku = product['sku'] as String?;
      stockQuantity = (product['stock_quantity'] as num?)?.toInt();
      description = product['description'] as String?;
      isFavourited = productUuids.contains(product['uuid']);
    });
    
    if (imageUrl != null && imageUrl!.isNotEmpty) {
      await _extractDominantColor(imageUrl!);
    }
  }

  Future<void> _extractDominantColor(String imageUrl) async {
    try {
      final PaletteGenerator paletteGenerator = await PaletteGenerator.fromImageProvider(
        NetworkImage(imageUrl),
      );
      if (mounted && paletteGenerator.colors.isNotEmpty) {
        setState(() {
          dominantColor = paletteGenerator.dominantColor?.color ?? Colors.grey[300]!;
        });
      }
    } catch (e) {
      // Fallback to a neutral color if extraction fails
      if (mounted) {
        setState(() {
          dominantColor = Colors.grey[300]!;
        });
      }
    }
  }


  void _copyProductPath() {
    final text = '${widget.productData?['category_path_string'] ?? ''}/${widget.productData?['uuid'] ?? ''}';
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Хуулсан'),
        duration: Duration(seconds: 1),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  String _formatPrice(double price) {
    if (price >= 1000000) return '${(price / 1000000).toStringAsFixed(1)}M₮';
    if (price >= 1000) return '${(price / 1000).toStringAsFixed(0)}K₮';
    return '${price.toStringAsFixed(0)}₮';
  }

  @override
  Widget build(BuildContext context) {
    final bool hasDiscount = discountPrice != null && discountPercentage > 0;
    final bool showBothPrices = discountPrice != null;
    double screenWidth = 0.0;
    try {
      final mediaQueryData = MediaQuery.of(context);
      screenWidth = mediaQueryData.size.width;
    } catch (e) {
      screenWidth = 390.0;
    }
    
    final isSmallScreen = screenWidth <= 380; 
    final isLargeScreen = screenWidth >= 414; 
    // Responsive scaling factors
    final brandLogoSize = isSmallScreen ? 28.0 : (isLargeScreen ? 36.0 : 34.0);
    final brandIconSize = isSmallScreen ? 14.0 : 16.0;
    final discountBadgeFontSize = isSmallScreen ? 9.0 : 11.0;
    final discountBannerFontSize = isSmallScreen ? 8.0 : 10.0;
    final productNameFontSize = isSmallScreen ? 9.0 : 12.0;
    final categoryNameFontSize = isSmallScreen ? 7.0 : 10.0;
    final priceFontSize = isSmallScreen ? 11.0 : 12.0;
    final oldPriceFontSize = isSmallScreen ? 9.0 : 12.0;
    final actionIconSize = isSmallScreen ? 12.0 : 24.0;
    
    // Responsive positioning
    final brandLogoOffset = isSmallScreen ? 5.0 : 7.0;
    final discountBadgeOffset = isSmallScreen ? 6.0 : 8.0;
    final discountBannerPadding = isSmallScreen ? 3.0 : 5.0;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () async {
          await context.pushNamed(
            'product_detail',
            extra: {
              'productData': widget.productData,
              'categoryName': widget.categoryName,
              if (widget.originStorefrontUuid != null)
                'originStorefrontUuid': widget.originStorefrontUuid,
              if (widget.originStorefrontName != null)
                'originStorefrontName': widget.originStorefrontName,
            },
          );
          if (mounted) _refreshTileStock();
        },
        borderRadius: BorderRadius.circular(14),
        child: Container(
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.07),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Image ──────────────────────────────────
              Expanded(
                flex: 10,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ClipRRect(
                      borderRadius:
                          const BorderRadius.vertical(top: Radius.circular(14)),
                      child: Container(
                        color: dominantColor,
                        child: imageUrl != null && imageUrl!.isNotEmpty
                            ? Image.network(
                                imageUrl!,
                                fit: BoxFit.contain,
                                errorBuilder: (context, error, stackTrace) => _placeholder(),
                                loadingBuilder: (context, child, loadingProgress) {
                                  if (loadingProgress == null) return child;
                                  return _placeholder();
                                },
                              )
                            : _placeholder(),
                      ),
                    ),
                    ClipRRect(
                      borderRadius:
                          const BorderRadius.vertical(top: Radius.circular(14)),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.transparent,
                              Colors.black.withValues(alpha: 0.15),
                            ],
                            stops: const [0.6, 1.0],
                          ),
                        ),
                      ),
                    ),
                    if (brandLogo != null && brandLogo!.isNotEmpty && widget.productData?['brand_uuid'] != null)
                      Positioned(
                        top: brandLogoOffset,
                        left: brandLogoOffset,
                        child: Container(
                          width: brandLogoSize,
                          height: brandLogoSize,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(8),
                            boxShadow: [
                              BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.14),
                                  blurRadius: 5),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: brandLogo != null &&
                                (brandLogo as String).isNotEmpty
                                ? Image.network('https://logos-api.apistemic.com/domain:${brandLogo}.com?fallback=404',
                                  fit: BoxFit.contain,
                                  errorBuilder: (_, _, _) => Center(
                                    child: Text(
                                      (brandLogo as String).isNotEmpty 
                                          ? (brandLogo as String)[0].toUpperCase()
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
                      ),
                    if (hasDiscount)
                      Positioned(
                        top: discountBadgeOffset,
                        right: discountBadgeOffset,
                        child: Container(
                          padding: EdgeInsets.symmetric(
                              horizontal: isSmallScreen ? 6 : 8, 
                              vertical: isSmallScreen ? 3 : 4),
                          decoration: BoxDecoration(
                              color: const Color(0xFFEF4444),
                              borderRadius: BorderRadius.circular(8)),
                          child: Text('-$discountPercentage%',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                  fontSize: discountBadgeFontSize)),
                        ),
                      ),
                    if (hasDiscount)
                      Positioned(
                        bottom: 0,
                        left: 0,
                        right: 0,
                        child: Container(
                          color: const Color(0xFFEF4444),
                          padding: EdgeInsets.symmetric(vertical: discountBannerPadding),
                          child: Text('Хямдрал идэвхтэй',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  color: Colors.white,
                                  fontSize: discountBannerFontSize,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.3)),
                        ),
                      ),
                  ],
                ),
              ),
              SizedBox(
                height: 32,
                child: Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        onTap: _copyProductPath,
                        child: Container(
                          decoration: const BoxDecoration(
                            border: Border(
                              top: BorderSide(color: Color(0xFFE2E8F0)),
                              right: BorderSide(color: Color(0xFFE2E8F0), width: 0.5),
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            Icons.content_copy_rounded,
                            size: actionIconSize,
                            color: const Color(0xFF64748B),
                          ),
                        ),
                      ),
                    ),
                    // Favourites button
                    Expanded(
                      child: InkWell(
                        onTap: () {
                          if (!GuestService.requireAuth(context, message: 'Хүслийн жагсаалт ашиглахын тулд нэвтэрнэ үү.')) return;
                          final productUuid = widget.productData?['uuid'];
                          if (productUuid == null) return;
                          final currentUser = Supabase.instance.client.auth.currentUser;
                          if (currentUser == null) return;
                          ProductService.addToFavorites(userUuid: currentUser.id, productUuid: productUuid); 
                          setState(() {
                            isFavourited = !isFavourited;
                          }); 
                        },
                        child: Container(
                          decoration: const BoxDecoration(
                            border: Border(
                              top: BorderSide(color: Color(0xFFE2E8F0)),
                              left: BorderSide(color: Color(0xFFE2E8F0), width: 0.5),
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            isFavourited
                                ? Icons.favorite_rounded
                                : Icons.favorite_border_rounded,
                            size: actionIconSize,
                            color: isFavourited
                                ? const Color(0xFFEF4444)
                                : const Color(0xFF64748B),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              // ── Info ───────────────────────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 5, 8, 5),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2.0,
                  children: [
                    Text(
                      productName ?? 'Нэр байхгүй',
                      style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: productNameFontSize,
                          color: Theme.of(context).colorScheme.onSurface,
                          height: 1.3),
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (stockQuantity != null)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (sku != null && sku!.isNotEmpty)
                            Text(
                              'SKU: $sku',
                              style: TextStyle(
                                  fontSize: categoryNameFontSize,
                                  color: Colors.grey[500],
                                  fontWeight: FontWeight.w400,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          Row(
                              children: [
                                Icon(
                                  stockQuantity! > 0 ? Icons.inventory_2_outlined : Icons.inventory,
                                  size: categoryNameFontSize + 2,
                                  color: stockQuantity! > 0 ? Colors.green : Colors.red,
                                ),
                                const SizedBox(width: 3),
                                Text(
                                  stockQuantity! > 0 ? 'Агуулахад ($stockQuantity)' : 'Дууссан',
                                  style: TextStyle(
                                      overflow: TextOverflow.ellipsis,
                                      fontSize: categoryNameFontSize,
                                      color: stockQuantity! > 0 ? Colors.green : Colors.red,
                                      fontWeight: FontWeight.w500),
                                ),
                              ],
                            ),
                        ],
                      ),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        if (showBothPrices) ...[
                          Text(_formatPrice(discountPrice ?? 0),
                              style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: priceFontSize,
                                  color: Color(0xFFEF4444))),
                          const SizedBox(width: 5),
                          Text(_formatPrice(basePrice ?? 0),
                              style: TextStyle(
                                  fontSize: oldPriceFontSize,
                                  color: Colors.grey[500],
                                  decoration: TextDecoration.lineThrough,
                                  decorationColor: Colors.grey[500])),
                        ] else ...[
                          Text(_formatPrice(basePrice ?? 0),
                              style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: priceFontSize,
                                  color: Theme.of(context).colorScheme.onSurface)),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _placeholder() {
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFFF1F5F9),
        borderRadius: BorderRadius.vertical(top: Radius.circular(14)),
      ),
      child: Center(
          child: Icon(Icons.image_outlined, size: 36, color: Colors.grey[300])),
    );
  }
}
