import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shopperman_mobile/services/guest_service.dart';
import 'package:shopperman_mobile/services/product_service.dart';

class UserProductBriefDescriptionTile extends StatefulWidget {
  final Map<String, dynamic>? productData;
  final String? categoryName;
  final bool? onSaleOnly;
  const UserProductBriefDescriptionTile({super.key, this.productData, this.categoryName, this.onSaleOnly});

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
  String? brandLogoUrl;

  @override
  void initState() {
    super.initState();
    _loadProductData();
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
      productName = product['name'] as String?;
      final rawImages = product['images_url'];
      imageUrl = (product['thumbnail_url'] as String?) ??
          (rawImages is List && rawImages.isNotEmpty ? rawImages[0].toString() : null);
      basePrice = bp;
      discountPrice = dp;
      discountPercentage = dp != null && bp > 0
          ? ((bp - dp) / bp * 100).round()
          : 0;
      brandLogoUrl = brands?['logo_url'] as String?;
      isFavourited = productUuids.contains(product['uuid']);
    });
  }


  void _copyProductPath() {
    final text = '${widget.productData!['category_path_string'] ?? ''}/${widget.productData!['uuid'] ?? ''}';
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

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          context.pushNamed(
            'product_detail',
            extra: {
              'productData': widget.productData,
              'categoryName': widget.categoryName,
            },
          );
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
                      child: imageUrl != null && imageUrl!.isNotEmpty
                          ? Image.network(
                              imageUrl!,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) => _placeholder(),
                              loadingBuilder: (context, child, loadingProgress) {
                                if (loadingProgress == null) return child;
                                return _placeholder();
                              },
                            )
                          : _placeholder(),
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
                    if (brandLogoUrl != null && brandLogoUrl!.isNotEmpty)
                      Positioned(
                        top: 7,
                        left: 7,
                        child: Container(
                          width: 34,
                          height: 34,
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
                            child: Image.network(
                                brandLogoUrl!,
                                fit: BoxFit.contain,
                                errorBuilder: (context, error, stackTrace) => Icon(
                                    Icons.storefront_outlined,
                                    size: 16,
                                    color: Colors.grey[400])),
                          ),
                        ),
                      ),
                    if (hasDiscount)
                      Positioned(
                        top: 8,
                        right: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                              color: const Color(0xFFEF4444),
                              borderRadius: BorderRadius.circular(8)),
                          child: Text('-$discountPercentage%',
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 11)),
                        ),
                      ),
                    if (hasDiscount)
                      Positioned(
                        bottom: 0,
                        left: 0,
                        right: 0,
                        child: Container(
                          color: const Color(0xFFEF4444),
                          padding: const EdgeInsets.symmetric(vertical: 5),
                          child: const Text('Хямдрал идэвхтэй',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.3)),
                        ),
                      ),
                  ],
                ),
              ),
              SizedBox(
                height: 38,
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
                          child: const Icon(
                            Icons.content_copy_rounded,
                            size: 15,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ),
                    ),
                    // Favourites button
                    Expanded(
                      child: InkWell(
                        onTap: () {
                          if (!GuestService.requireAuth(context, message: 'Хүслийн жагсаалт ашиглахын тулд нэвтэрнэ үү.')) return;
                          ProductService.addToFavorites(userUuid: Supabase.instance.client.auth.currentUser!.id, productUuid: widget.productData!['uuid']); 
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
                            size: 15,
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
              Expanded(
                flex: 5,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(10, 7, 10, 7),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 4.0,
                    children: [
                      Text(
                        productName ?? 'Нэр байхгүй',
                        style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 10,
                            color: Theme.of(context).colorScheme.onSurface,
                            height: 1.3),
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        widget.categoryName ?? 'Ангилалгүй',
                        style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 8,
                            color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7),
                            height: 1.3),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          if (showBothPrices) ...[
                            Text(_formatPrice(discountPrice!),
                                style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 12,
                                    color: Color(0xFFEF4444))),
                            const SizedBox(width: 5),
                            Text(_formatPrice(basePrice ?? 0),
                                style: TextStyle(
                                    fontSize: 10,
                                    color: Colors.grey[500],
                                    decoration: TextDecoration.lineThrough,
                                    decorationColor: Colors.grey[500])),
                          ] else ...[
                            Text(_formatPrice(basePrice ?? 0),
                                style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 12,
                                    color: Theme.of(context).colorScheme.onSurface)),
                          ],
                        ],
                      ),
                    ],
                  ),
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
