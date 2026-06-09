import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shopperman_mobile/services/wishlist_service.dart';
import 'package:shopperman_mobile/services/cart_service.dart';

class WishlistPage extends StatefulWidget {
  const WishlistPage({super.key});

  @override
  State<WishlistPage> createState() => _WishlistPageState();
}

class _WishlistPageState extends State<WishlistPage> {
  bool _loading = true;
  List<Map<String, dynamic>> _items = [];
  Map<String, dynamic>? productData = {};
  String? productCatName;

  @override
  void initState() {
    super.initState();
    _fetch();
    if (productData != null) {
    }
  } 
  
  Future<void> _fetch() async {
    setState(() => _loading = true);
    try {
      final data = await WishlistService.getWishlist();
      if (mounted) setState(() { _items = data; _loading = false; });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _fmt(double v) {
    final s = v.toStringAsFixed(0);
    final buf = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write(',');
      buf.write(s[i]);
    }
    return '$buf₮';
  }

  Future<void> _remove(String productUuid) async {
    final messenger = ScaffoldMessenger.of(context);
    await WishlistService.removeFromWishlist(productUuid);
    if (mounted) {
      setState(() {
        _items.removeWhere((i) {
          final p = i['products'] as Map<String, dynamic>?;
          return p?['uuid'] == productUuid;
        });
      });
      messenger.showSnackBar(
        const SnackBar(content: Text('Хүслийн жагсаалтаас хасагдлаа'), behavior: SnackBarBehavior.floating, backgroundColor: Color(0xFF1E293B), duration: Duration(seconds: 1)),
      );
    }
  }

  Future<void> _addToCart(Map<String, dynamic> product) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await CartService.addToCart(
        productUuid: product['uuid'] as String,
        productName: product['name'] as String? ?? '',
        storeFrontUuid: product['created_by_storefront_uuid'] as String?,
        basePrice: (product['base_price'] as num?)?.toDouble() ?? 0,
        discountPrice: (product['discount_price'] as num?)?.toDouble(),
        thumbnailUrl: product['thumbnail_url'] as String?,
        sku: product['sku'] as String?,
      );
      if (mounted) {
        messenger.showSnackBar(
          const SnackBar(content: Text('Сагсанд нэмэгдлээ'), behavior: SnackBarBehavior.floating, backgroundColor: Color(0xFF1E293B), duration: Duration(seconds: 1)),
        );
      }
    } catch (e) {
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(content: Text('Алдаа: $e'), behavior: SnackBarBehavior.floating, backgroundColor: const Color(0xFFEF4444)),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E293B),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded, color: Colors.white, size: 20),
          onPressed: () => context.pop(),
        ),
        title: Row(children: [
          const Text('Хүслийн жагсаалт', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 18)),
          if (_items.isNotEmpty) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(color: const Color(0xFFFF5A7D), borderRadius: BorderRadius.circular(10)),
              child: Text('${_items.length}', style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
            ),
          ],
        ]),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF2563EB), strokeWidth: 2.5))
          : _items.isEmpty
              ? Center(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Container(
                      width: 64, height: 64,
                      decoration: BoxDecoration(color: const Color(0xFFE2E8F0), borderRadius: BorderRadius.circular(18)),
                      child: const Icon(Icons.favorite_border_rounded, size: 30, color: Color(0xFF94A3B8)),
                    ),
                    const SizedBox(height: 14),
                    const Text('Хүслийн жагсаалт хоосон байна', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFF94A3B8))),
                    const SizedBox(height: 6),
                    const Text('Таалагдсан бараагаа нэмээрэй', style: TextStyle(fontSize: 12, color: Color(0xFFCBD5E1))),
                  ]),
                )
              : RefreshIndicator(
                  onRefresh: _fetch,
                  color: const Color(0xFF2563EB),
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _items.length,
                    itemBuilder: (_, i) => _buildWishlistCard(_items[i]),
                  ),
                ),
    );
  }

  Widget _buildWishlistCard(Map<String, dynamic> item) {
    final product = item['products'] as Map<String, dynamic>? ?? {};
    final name = product['name'] as String? ?? '';
    final base = (product['base_price'] as num?)?.toDouble() ?? 0;
    final disc = (product['discount_price'] as num?)?.toDouble();
    final thumb = product['thumbnail_url'] as String?;
    final stock = (product['stock_quantity'] as num?)?.toInt() ?? 0;
    final brand = product['brands'] as Map<String, dynamic>?;
    final brandName = brand?['brand_name'] as String?;
    final productUuid = product['uuid'] as String? ?? '';

    return Dismissible(
      key: Key(productUuid),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(color: const Color(0xFFEF4444), borderRadius: BorderRadius.circular(14)),
        child: const Icon(Icons.delete_rounded, color: Colors.white),
      ),
      onDismissed: (_) => _remove(productUuid),
      child: GestureDetector(
        onTap: () {
          context.push('/product_detail', 
            extra: {'productData': product,
                    'categoryName': product['category']?['cat_name'] as String?,
                    }
          );
        },
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(14),
            boxShadow: const [BoxShadow(color: Color(0x0A000000), blurRadius: 8, offset: Offset(0, 2))],
          ),
          child: Row(children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: thumb != null && thumb.isNotEmpty
                  ? Image.network(thumb, width: 72, height: 72, fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => _imgPlaceholder())
                  : _imgPlaceholder(),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                if (brandName != null && brandName.isNotEmpty)
                  Text(brandName, style: TextStyle(fontSize: 11, color: Theme.of(context).textTheme.titleSmall?.color, fontWeight: FontWeight.w600)),
                Text(name, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Theme.of(context).textTheme.labelLarge?.color)),
                const SizedBox(height: 6),
                Row(children: [
                  Text(disc != null ? _fmt(disc) : _fmt(base),
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Color(0xFFFF5A7D))),
                  if (disc != null) ...[
                    const SizedBox(width: 6),
                    Text(_fmt(base), style: TextStyle(fontSize: 12, color: Theme.of(context).textTheme.labelSmall?.color, decoration: TextDecoration.lineThrough)),
                  ],
                ]),
                const SizedBox(height: 4),
                Text(stock > 0 ? '$stock ширхэг' : 'Дууссан',
                    style: TextStyle(fontSize: 11, color: stock > 0 ? const Color(0xFF059669) : const Color(0xFFEF4444), fontWeight: FontWeight.w600)),
              ]),
            ),
            Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              GestureDetector(
                onTap: stock > 0 ? () => _addToCart(product) : null,
                child: Container(
                  width: 38, height: 38,
                  decoration: BoxDecoration(
                    color: stock > 0 ? const Color(0xFF2563EB).withValues(alpha: 0.1) : const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(Icons.shopping_cart_rounded, size: 18, color: stock > 0 ? const Color(0xFF2563EB) : const Color(0xFFCBD5E1)),
                ),
              ),
              const SizedBox(height: 6),
              GestureDetector(
                onTap: () => _remove(productUuid),
                child: Container(
                  width: 38, height: 38,
                  decoration: BoxDecoration(color: const Color(0xFFFEF2F2), borderRadius: BorderRadius.circular(10)),
                  child: const Icon(Icons.favorite_rounded, size: 18, color: Color(0xFFFF5A7D)),
                ),
              ),
            ]),
          ]),
        ),
      ),
    );
  }

  Widget _imgPlaceholder() => Container(
    width: 72, height: 72,
    decoration: BoxDecoration(color: const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(10)),
    child: const Icon(Icons.image_outlined, size: 24, color: Color(0xFFCBD5E1)),
  );
}
