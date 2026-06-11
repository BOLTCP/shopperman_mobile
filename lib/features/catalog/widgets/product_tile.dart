import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:shopperman_mobile/services/guest_service.dart';
import 'package:shopperman_mobile/services/product_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class UserProductBriefDescriptionTile extends StatefulWidget {
  final Map<String, dynamic>? productData;
  final String? categoryName;
  final bool? onSaleOnly;
  final String? originStorefrontUuid;
  final String? originStorefrontName;
  
  // Optimization: Pass the favorited state DOWN from the parent list/provider 
  // instead of having every single tile look it up inside disk storage independently.
  final bool isInitiallyFavourited;

  const UserProductBriefDescriptionTile({
    super.key,
    this.productData,
    this.categoryName,
    this.onSaleOnly,
    this.originStorefrontUuid,
    this.originStorefrontName,
    this.isInitiallyFavourited = false,
  });

  @override
  State<UserProductBriefDescriptionTile> createState() =>
      _UserProductBriefDescriptionTileState();
}

class _UserProductBriefDescriptionTileState
    extends State<UserProductBriefDescriptionTile> {
  // Optimization: Local variables initialized once to reduce runtime map lookups
  late final Map<String, dynamic>? _brands;
  late final String? _productName;
  late final String? _imageUrl;
  late final double _basePrice;
  late final double? _discountPrice;
  late final int _discountPercentage;
  late final String? _brandName;
  late final String? _sku;
  late final String? _brandLogo;
  
  int? _stockQuantity;
  bool _isFavourited = false;

  @override
  void initState() {
    super.initState();
    _isFavourited = widget.isInitiallyFavourited;
    print(widget.isInitiallyFavourited);
    _processStaticData();
  }

  @override
  void didUpdateWidget(UserProductBriefDescriptionTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.productData?['uuid'] == widget.productData?['uuid']) {
      final newStock = (widget.productData?['stock_quantity'] as num?)?.toInt();
      if (newStock != _stockQuantity) {
        setState(() => _stockQuantity = newStock);
      }
    } else {
      _processStaticData();
    }
  }

  // Optimization: Parse all data synchronously in initState.
  // CRITICAL: Completely removed PaletteGenerator. Tiles now use a uniform lightweight fallback 
  // color layer to keep scrolling fast.
  void _processStaticData() {
    final product = widget.productData;
    if (product == null) return;

    _basePrice = (product['base_price'] as num?)?.toDouble() ?? 0.0;
    _discountPrice = (product['discount_price'] as num?)?.toDouble();
    _brands = product['brands'] as Map<String, dynamic>?;
    _brandLogo = _brands?['slug'] as String?;
    _productName = product['name'] as String?;
    
    final rawImages = product['images_url'];
    _imageUrl = (product['thumbnail_url'] as String?) ??
        (rawImages is List && rawImages.isNotEmpty ? rawImages[0].toString() : null);

    _discountPercentage = _discountPrice != null && _basePrice > 0
        ? ((_basePrice - _discountPrice!) / _basePrice * 100).round()
        : 0;
        
    _brandName = _brands?['brand_name'] as String?;
    _sku = product['sku'] as String?;
    _stockQuantity = (product['stock_quantity'] as num?)?.toInt();
  }

  Future<void> _refreshTileStock() async {
    final uuid = widget.productData?['uuid'] as String?;
    if (uuid == null || uuid.isEmpty) return;
    try {
      final stock = await ProductService.getProductStock(productUuid: uuid);
      if (mounted) setState(() => _stockQuantity = stock);
    } catch (_) {}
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
    final bool hasDiscount = _discountPrice != null && _discountPercentage > 0;
    final bool showBothPrices = _discountPrice != null;
    
    // Optimization: Cache Theme details to avoid multi-lookup lookups across deep widget subtrees
    final theme = Theme.of(context);
    final onSurfaceColor = theme.colorScheme.onSurface;

    // Optimization: Use basic layout benchmarks instead of wrapping MediaQuery targets in try-catches
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isSmallScreen = screenWidth <= 380;
    final isLargeScreen = screenWidth >= 414;

    final brandLogoSize = isSmallScreen ? 28.0 : (isLargeScreen ? 36.0 : 34.0);
    final discountBadgeFontSize = isSmallScreen ? 9.0 : 11.0;
    final discountBannerFontSize = isSmallScreen ? 8.0 : 10.0;
    final productNameFontSize = isSmallScreen ? 9.0 : 12.0;
    final categoryNameFontSize = isSmallScreen ? 7.0 : 10.0;
    final priceFontSize = isSmallScreen ? 11.0 : 12.0;
    final oldPriceFontSize = isSmallScreen ? 9.0 : 12.0;
    final actionIconSize = isSmallScreen ? 12.0 : 24.0;
    
    final brandLogoOffset = isSmallScreen ? 5.0 : 7.0;
    final discountBadgeOffset = isSmallScreen ? 6.0 : 8.0;
    final discountBannerPadding = isSmallScreen ? 3.0 : 5.0;

    return RepaintBoundary(
      child: Material(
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
              color: theme.cardColor,
              borderRadius: BorderRadius.circular(14),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x12000000), // Pre-baked 7% black alpha
                  blurRadius: 10,
                  offset: Offset(0, 4),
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
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
                        child: Container(
                          color: const Color(0xFFF5F5F5), // Fast static uniform background
                          child: _imageUrl != null && _imageUrl!.isNotEmpty
                              ? Image.network(
                                  _imageUrl!,
                                  fit: BoxFit.contain,
                                  errorBuilder: (_, __, ___) => _placeholder(),
                                  // Optimization: Removed progress loaders that invoke high-frequency frame redraws
                                )
                              : _placeholder(),
                        ),
                      ),
                      ClipRRect(
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
                        child: const DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [Colors.transparent, Color(0x26000000)], // Baked 15% black transparency
                              stops: [0.6, 1.0],
                            ),
                          ),
                        ),
                      ),
                      if (_brandLogo != null && _brandLogo!.isNotEmpty && widget.productData?['brand_uuid'] != null)
                        Positioned(
                          top: brandLogoOffset,
                          left: brandLogoOffset,
                          child: Container(
                            width: brandLogoSize,
                            height: brandLogoSize,
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.all(Radius.circular(8)),
                              boxShadow: [
                                BoxShadow(color: Color(0x24000000), blurRadius: 5), // Baked 14% alpha
                              ],
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.network(
                                'https://logos-api.apistemic.com/domain:$_brandLogo.com?fallback=404',
                                fit: BoxFit.contain,
                                errorBuilder: (_, __, ___) => Center(
                                  child: Text(
                                    _brandLogo!.isNotEmpty ? _brandLogo![0].toUpperCase() : '',
                                    style: const TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF64748B),
                                    ),
                                  ),
                                ),
                              ),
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
                            child: Text('-$_discountPercentage%',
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
                // ── Control Row ─────────────────────────────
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
                              _isFavourited = !_isFavourited;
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
                              _isFavourited ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                              size: actionIconSize,
                              color: _isFavourited ? const Color(0xFFEF4444) : const Color(0xFF64748B),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                // ── Info Content ────────────────────────────
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 5, 8, 5),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _productName ?? 'Нэр байхгүй',
                        style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: productNameFontSize,
                            color: onSurfaceColor,
                            height: 1.3),
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      if (_stockQuantity != null) ...[
                        if (_sku != null && _sku!.isNotEmpty)
                          Text(
                            'SKU: $_sku',
                            style: TextStyle(
                                fontSize: categoryNameFontSize,
                                color: Colors.grey[500],
                                fontWeight: FontWeight.w400),
                            overflow: TextOverflow.ellipsis,
                          ),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            Icon(
                              _stockQuantity! > 0 ? Icons.inventory_2_outlined : Icons.inventory,
                              size: categoryNameFontSize + 2,
                              color: _stockQuantity! > 0 ? Colors.green : Colors.red,
                            ),
                            const SizedBox(width: 3),
                            Expanded(
                              child: Text(
                                _stockQuantity! > 0 ? 'Агуулахад ($_stockQuantity)' : 'Дууссан',
                                style: TextStyle(
                                    overflow: TextOverflow.ellipsis,
                                    fontSize: categoryNameFontSize,
                                    color: _stockQuantity! > 0 ? Colors.green : Colors.red,
                                    fontWeight: FontWeight.w500),
                              ),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 2),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          if (showBothPrices) ...[
                            Text(_formatPrice(_discountPrice ?? 0),
                                style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: priceFontSize,
                                    color: const Color(0xFFEF4444))),
                            const SizedBox(width: 5),
                            Expanded(
                              child: Text(_formatPrice(_basePrice),
                                  style: TextStyle(
                                      fontSize: oldPriceFontSize,
                                      color: Colors.grey[500],
                                      decoration: TextDecoration.lineThrough,
                                      decorationColor: Colors.grey[500]),
                                  overflow: TextOverflow.ellipsis),
                            ),
                          ] else ...[
                            Text(_formatPrice(_basePrice),
                                style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: priceFontSize,
                                    color: onSurfaceColor)),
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