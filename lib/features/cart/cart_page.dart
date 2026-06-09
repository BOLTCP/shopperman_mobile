import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shopperman_mobile/services/cart_service.dart';
import 'package:shopperman_mobile/services/payment_service.dart';
import 'package:shopperman_mobile/shared/widgets/dynamic_nav_app_bar.dart';
import 'package:shopperman_mobile/shared/widgets/payment_choice_dialog.dart';
import 'package:shopperman_mobile/shared/widgets/payment_flow_dialog.dart';

// ── Data model ───────────────────────────────────────────────────────────────
class _CartItem {
  final String productUuid;
  final String name;
  final double basePrice;
  final double? discountPrice;
  final String? thumbnailUrl;
  final String? sku;
  int quantity;
  final int stock;
  final String? brandName;
  final String? categoryPathString;
  final String? storeFrontUuid;
  final String? categoryName;

  _CartItem({
    required this.productUuid,
    required this.name,
    required this.basePrice,
    this.discountPrice,
    this.thumbnailUrl,
    this.sku,
    required this.quantity,
    required this.stock,
    this.brandName,
    this.categoryPathString,
    this.storeFrontUuid,
    this.categoryName,
  });

  double get effectivePrice => discountPrice ?? basePrice;
  double get lineTotal => effectivePrice * quantity;
}

// ── Page ─────────────────────────────────────────────────────────────────────
class CartPage extends StatefulWidget {
  const CartPage({super.key});

  @override
  State<CartPage> createState() => _CartPageState();
}

class _CartPageState extends State<CartPage> {
  bool _loading = true;
  List<_CartItem> _items = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  // ── Load cart + merge product details ────────────────────────────────────
  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final cart = await CartService.getCart();
      if (cart == null || (cart['items'] as List).isEmpty) {
        setState(() {
          _items = [];
          _loading = false;
        });
        return;
      }

      final rawItems = List<Map<String, dynamic>>.from(
          (cart['items'] as List).map((e) => Map<String, dynamic>.from(e)));

      final uuids = rawItems
          .map((e) => e['product_uuid'] as String)
          .toList();

      // Batch fetch stock + brand + category_path from products table
      final productRows = await Supabase.instance.client
          .from('products')
          .select('uuid, stock_quantity, category_path_string, brands(brand_name)')
          .inFilter('uuid', uuids);

      final productMap = <String, Map<String, dynamic>>{
        for (final p in productRows) p['uuid'] as String: p,
      };

      final merged = rawItems.map((item) {
        final uuid = item['product_uuid'] as String;
        final pData = productMap[uuid];
        final brands = pData?['brands'] as Map<String, dynamic>?;
        // Prefer injected category_name from storefront_categories; fall back to path string
        final categoryDisplay = item['category_path_string'] as String?
            ?? pData?['category_path_string'] as String?;
        final categoryNameDisplay = item['category_name'] as String?;

        return _CartItem(
          productUuid: uuid,
          name: item['name'] as String? ?? '',
          basePrice: (item['base_price'] as num?)?.toDouble() ?? 0,
          discountPrice: (item['discount_price'] as num?)?.toDouble(),
          thumbnailUrl: item['thumbnail_url'] as String?,
          sku: item['sku'] as String?,
          quantity: (item['quantity'] as int?) ?? 1,
          stock: (pData?['stock_quantity'] as int?) ?? 0,
          brandName: brands?['brand_name'] as String?,
          categoryPathString: categoryDisplay,
          storeFrontUuid: item['storefront_uuid'] as String?, 
          categoryName: categoryNameDisplay,
        );
      }).toList();

      setState(() {
        _items = merged;
        _loading = false;
      });
    } catch (e) {
      setState(() => _loading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Сагс ачааллахад алдаа: $e'),
          backgroundColor: const Color(0xFFEF4444),
          behavior: SnackBarBehavior.floating,
        ));
      }
    }
  }

  // ── Helpers ──────────────────────────────────────────────────────────────
  String _itemCountLabel(int n) =>
      n == 1 ? '1 бараа' : '$n бүтээгдэхүүн';

  String _sectionLabel(int n) =>
      n == 1 ? 'Сагсан дахь бүтээгдэхүүн' : 'Сагсан дахь бүтээгдэхүүнүүд';

  // Full format — no K/M abbreviation, comma-separated thousands
  String _fmt(double v) {
    final s = v.toStringAsFixed(0);
    final buf = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write(',');
      buf.write(s[i]);
    }
    return '${buf}₮';
  }

  // Short format for unit prices inside item tiles
  String _fmtShort(double v) {
    if (v >= 1000000) return '${(v / 1000000).toStringAsFixed(1)}M₮';
    if (v >= 1000) return '${(v / 1000).toStringAsFixed(0)}K₮';
    return '${v.toStringAsFixed(0)}₮';
  }

  double get _grandTotal =>
      _items.fold(0.0, (s, item) => s + item.lineTotal);

  // ── Stock re-validation ─────────────────────────────────────────────────
  /// Re-fetches current stock from DB and adjusts cart quantities.
  /// Returns true if cart is valid (all items in stock), false otherwise.
  Future<bool> _revalidateStock() async {
    final uuids = _items.map((e) => e.productUuid).toList();
    if (uuids.isEmpty) return false;

    final rows = await Supabase.instance.client
        .from('products')
        .select('uuid, stock_quantity')
        .inFilter('uuid', uuids);

    final stockMap = <String, int>{
      for (final r in rows) r['uuid'] as String: (r['stock_quantity'] as int?) ?? 0,
    };

    final problems = <String>[];
    final removed = <String>[];

    for (int i = _items.length - 1; i >= 0; i--) {
      final item = _items[i];
      final currentStock = stockMap[item.productUuid] ?? 0;
      if (currentStock <= 0) {
        removed.add(item.name);
        await CartService.removeItem(productUuid: item.productUuid);
        _items.removeAt(i);
      } else if (item.quantity > currentStock) {
        problems.add('${item.name}: $currentStock ширхэг үлдсэн');
        item.quantity = currentStock;
        await CartService.updateItemQuantity(productUuid: item.productUuid, newQty: currentStock);
      }
    }

    if (removed.isNotEmpty || problems.isNotEmpty) {
      if (mounted) {
        setState(() {});
        final msgs = <String>[];
        if (removed.isNotEmpty) msgs.add('Дууссан: ${removed.join(', ')}');
        if (problems.isNotEmpty) msgs.add('Тоо хэмжээ өөрчлөгдсөн:\n${problems.join('\n')}');
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(msgs.join('\n')),
          backgroundColor: const Color(0xFFF59E0B),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 4),
        ));
      }
      return _items.isNotEmpty;
    }
    return true;
  }

  // ── Payment gate ──────────────────────────────────────────────────────────
  Future<void> _checkAndContinue() async {
    // Re-validate stock first
    final stockOk = await _revalidateStock();
    if (!mounted) return;
    if (!stockOk) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Сагсан дахь бүх бараа дууссан байна'),
        backgroundColor: Color(0xFFEF4444),
        behavior: SnackBarBehavior.floating,
      ));
      return;
    }

    final hasPayment = await PaymentService.hasPaymentMethod();
    if (!mounted) return;
    if (!hasPayment) {
      showPaymentSetupDialog(
        context,
        onComplete: () {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Төлбөрийн хэрэгсэл амжилттай нэмэгдлээ'),
                backgroundColor: Color(0xFF059669),
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
        },
      );
      return;
    }

    // Show payment flow choice dialog
    final choice = await showPaymentFlowDialog(context);
    if (!mounted || choice == null) return;

    if (choice == 'qpay') {
      await showQPayQrDialog(context, amount: _grandTotal);
    } else {
      context.push('/checkout');
    }
  }

  // ── Quantity controls (optimistic) ───────────────────────────────────────
  Future<void> _increment(int idx) async {
    final item = _items[idx];
    if (item.quantity >= item.stock) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(
          content: Text('Зөвхөн ${item.stock} ширхэг бэлэн байна'),
          backgroundColor: const Color(0xFFEF4444),
          behavior: SnackBarBehavior.floating,
        ));
      return;
    }
    setState(() => item.quantity++);
    await CartService.updateItemQuantity(
        productUuid: item.productUuid, newQty: item.quantity);
  }

  Future<void> _decrement(int idx) async {
    final item = _items[idx];
    if (item.quantity <= 1) {
      _confirmRemove(idx);
      return;
    }
    setState(() => item.quantity--);
    await CartService.updateItemQuantity(
        productUuid: item.productUuid, newQty: item.quantity);
  }

  void _confirmRemove(int idx) {
    final name = _items[idx].name;
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
        contentPadding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
        actionsPadding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
        title: Row(children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
                color: const Color(0xFFFEF2F2),
                borderRadius: BorderRadius.circular(8)),
            child: const Icon(Icons.delete_outline_rounded,
                size: 16, color: Color(0xFFEF4444)),
          ),
          const SizedBox(width: 10),
          const Flexible(
              child: Text('Бараа хасах',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700))),
        ]),
        content: Text('"$name"-г сагснаас хасах уу?',
            style: const TextStyle(fontSize: 13, color: Color(0xFF64748B))),
        actions: [
          OutlinedButton(
            style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF64748B),
                side: const BorderSide(color: Color(0xFFE2E8F0)),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10))),
            onPressed: () => Navigator.pop(context),
            child: const Text('Болих'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFEF4444),
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10))),
            onPressed: () async {
              Navigator.pop(context);
              final uuid = _items[idx].productUuid;
              setState(() => _items.removeAt(idx));
              await CartService.removeItem(productUuid: uuid);
            },
            child: const Text('Хасах'),
          ),
        ],
      ),
    );
  }

  void _confirmClearCart() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
        contentPadding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
        actionsPadding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
        title: Row(children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
                color: const Color(0xFFFEF2F2),
                borderRadius: BorderRadius.circular(8)),
            child: const Icon(Icons.delete_sweep_rounded,
                size: 16, color: Color(0xFFEF4444)),
          ),
          const SizedBox(width: 10),
          const Text('Сагс хоослох',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
        ]),
        content: const Text('Сагсан дахь бүх барааг хасах уу?',
            style: TextStyle(fontSize: 13, color: Color(0xFF64748B))),
        actions: [
          OutlinedButton(
            style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF64748B),
                side: const BorderSide(color: Color(0xFFE2E8F0)),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10))),
            onPressed: () => Navigator.pop(context),
            child: const Text('Болих'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFEF4444),
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10))),
            onPressed: () async {
              Navigator.pop(context);
              setState(() => _items = []);
              await CartService.clearCart();
            },
            child: const Text('Бүгдийг хасах'),
          ),
        ],
      ),
    );
  }

  void _navigateToDetail(_CartItem item) {
    context.push('/product_detail', extra: {
      'productData': {
        'categoryName': item.categoryName,
        'uuid': item.productUuid,
        'name': item.name,
        'base_price': item.basePrice,
        'discount_price': item.discountPrice,
        'thumbnail_url': item.thumbnailUrl,
        'images_url': item.thumbnailUrl != null ? [item.thumbnailUrl] : <String>[],
        'sku': item.sku,
        'category_path_string': item.categoryPathString,
        'stock_quantity': item.stock,
        'specs': <String, dynamic>{},
        'brands': {'brand_name': item.brandName, 'logo_url': null},
        'originStorefrontUuid': item.storeFrontUuid,
      },
    });
  }

  // ── BUILD ─────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final count = _items.fold<int>(0, (s, i) => s + i.quantity);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: DynamicNavAppBar(
        title: 'Миний сагс',
        subtitle: _loading ? null : _itemCountLabel(count),
        currentLocation: NavLocation.cart,
        showBackButton: true,
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(
                  color: Color(0xFF2563EB), strokeWidth: 2.5))
          : _items.isEmpty
              ? _buildEmptyState()
              : Column(children: [
                  Expanded(
                    child: ListView(
                      padding: EdgeInsets.zero,
                      children: [
                        _buildDeliverySection(),
                        _buildSectionHeader(),
                        ..._items.asMap().entries.map(
                            (e) => _buildCartItemTile(e.key, e.value)),
                        const SizedBox(height: 12),
                      ],
                    ),
                  ),
                  _buildBottomBar(count),
                ]),
    );
  }

  // ── Delivery section ─────────────────────────────────────────────────────
  Widget _buildDeliverySection() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: const [
          BoxShadow(
              color: Color(0x08000000), blurRadius: 8, offset: Offset(0, 2))
        ],
      ),
      child: Row(children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: const Color(0xFFEFF6FF),
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(Icons.local_shipping_outlined,
              size: 20, color: Color(0xFF2563EB)),
        ),
        const SizedBox(width: 12),
        const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Энгийн хүргэлт',
              style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1E293B))),
          SizedBox(height: 2),
          Text('24-48 цагийн хооронд хүргэгдэнэ.',
              style: TextStyle(fontSize: 12, color: Color(0xFF64748B))),
        ]),
      ]),
    );
  }

  // ── Section header ────────────────────────────────────────────────────────
  Widget _buildSectionHeader() {
    final totalQty = _items.fold<int>(0, (s, i) => s + i.quantity);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Row(children: [
        Text(
          _sectionLabel(_items.length),
          style: const TextStyle(
              fontSize: 15, fontWeight: FontWeight.w700, color: Color(0xFF1E293B)),
        ),
        const Spacer(),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: const Color(0xFF1E293B),
            borderRadius: BorderRadius.circular(20),
            boxShadow: const [BoxShadow(color: Color(0x22000000), blurRadius: 8, offset: Offset(0, 3))],
          ),
          child: Text(
            '${_items.length} төрөл · нийт ${totalQty}ш',
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white),
          ),
        ),
      ]),
    );
  }

  // ── Cart item tile ────────────────────────────────────────────────────────
  Widget _buildCartItemTile(int idx, _CartItem item) {
    final hasDiscount = item.discountPrice != null;
    final discPct = hasDiscount && item.basePrice > 0
        ? ((item.basePrice - item.discountPrice!) / item.basePrice * 100)
            .round()
        : 0;

    return Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: const [
            BoxShadow(
                color: Color(0x08000000), blurRadius: 8, offset: Offset(0, 2))
          ],
        ),
        child: Column(children: [
          Padding(
          padding: const EdgeInsets.all(12),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            // ── Image + stock ───────────────────────────────
            Column(children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: item.thumbnailUrl != null &&
                        item.thumbnailUrl!.isNotEmpty
                    ? Image.network(
                        item.thumbnailUrl!,
                        width: 82,
                        height: 82,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => _imgPlaceholder(),
                      )
                    : _imgPlaceholder(),
              ),
              const SizedBox(height: 5),
              Text(
                'Үлдэгдэл: ${item.stock}',
                style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFFEF4444)),
              ),
            ]),
            const SizedBox(width: 12),

            // ── Details ─────────────────────────────────────
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                // Brand / seller
                if (item.brandName != null && item.brandName!.isNotEmpty)
                  Text(
                    item.brandName!,
                    style: const TextStyle(
                        fontSize: 11, color: Color(0xFF94A3B8)),
                  )
                else
                  const SizedBox(height: 14),

                // Product name
                Text(
                  item.name,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1E293B),
                      height: 1.3),
                ),
                const SizedBox(height: 6),

                // Price
                Row(children: [
                  Text(
                    _fmtShort(item.effectivePrice),
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: hasDiscount
                            ? const Color(0xFFEF4444)
                            : const Color(0xFF1E293B)),
                  ),
                  if (hasDiscount) ...[
                    const SizedBox(width: 6),
                    Text(
                      _fmtShort(item.basePrice),
                      style: TextStyle(
                          fontSize: 11,
                          color: Colors.grey[400],
                          decoration: TextDecoration.lineThrough,
                          decorationColor: Colors.grey[400]),
                    ),
                    const SizedBox(width: 5),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 5, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF2F2),
                        borderRadius: BorderRadius.circular(5),
                      ),
                      child: Text(
                        '-$discPct%',
                        style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFFEF4444)),
                      ),
                    ),
                  ],
                ]),
                const SizedBox(height: 4),

                // Qty label + line total
                Text(
                  '${item.quantity} ширхэг × ${_fmtShort(item.effectivePrice)} = ${_fmtShort(item.lineTotal)}',
                  style: const TextStyle(
                      fontSize: 11, color: Color(0xFF64748B)),
                ),
                const SizedBox(height: 10),

                // ── +/- controls ──────────────────────────
                Row(children: [
                  _qtyBtn(Icons.remove_rounded, () => _decrement(idx)),
                  Container(
                    width: 36,
                    alignment: Alignment.center,
                    child: Text(
                      '${item.quantity}',
                      style: const TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w700),
                    ),
                  ),
                  _qtyBtn(Icons.add_rounded, () => _increment(idx)),
                ]),
              ]),
            ),
          ]),
          ),
          // ── Detail page button ─────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            child: SizedBox(
              width: double.infinity,
              height: 42,
              child: ElevatedButton.icon(
                onPressed: () => _navigateToDetail(item),
                icon: const Icon(Icons.open_in_new_rounded, size: 16),
                label: const Text('Бүтээгдэхүүний дэлгэрэнгүй хуудас',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF6366F1),
                  foregroundColor: Colors.white,
                  elevation: 3,
                  shadowColor: const Color(0x446366F1),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ),
          ),
        ]),
    );
  }

  Widget _qtyBtn(IconData icon, VoidCallback onTap) => GestureDetector(
        onTap: onTap,
        child: Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: const Color(0xFFF1F5F9),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Icon(icon, size: 15, color: const Color(0xFF1E293B)),
        ),
      );

  Widget _imgPlaceholder() => Container(
        width: 82,
        height: 82,
        decoration: BoxDecoration(
          color: const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(Icons.image_outlined, size: 28, color: Colors.grey[300]),
      );

  // ── Bottom bar ────────────────────────────────────────────────────────────
  Widget _buildBottomBar(int count) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
              color: Color(0x12000000), blurRadius: 16, offset: Offset(0, -4))
        ],
      ),
      padding: EdgeInsets.fromLTRB(
          16, 14, 16, MediaQuery.of(context).padding.bottom + 14),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        // Per-item price breakdown
        ..._items.map((item) => Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(children: [
                Expanded(
                  child: Text(
                    '${item.name} (${item.quantity}ш)',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 12, color: Color(0xFF64748B)),
                  ),
                ),
                Text(
                  _fmt(item.lineTotal),
                  style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF1E293B)),
                ),
              ]),
            )),
        const Divider(height: 16, color: Color(0xFFE2E8F0)),

        // Grand total
        Row(children: [
          const Text('Нийт төлөх дүн',
              style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1E293B))),
          const Spacer(),
          Text(
            _fmt(_grandTotal),
            style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: Color(0xFF1E293B)),
          ),
        ]),
        const SizedBox(height: 14),

        // Action buttons
        Row(children: [
          // Clear cart
          GestureDetector(
            onTap: _confirmClearCart,
            child: Container(
              width: 46,
              height: 50,
              decoration: BoxDecoration(
                color: const Color(0xFFFEF2F2),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFFFCDD2)),
              ),
              child: const Icon(Icons.delete_sweep_rounded,
                  size: 20, color: Color(0xFFEF4444)),
            ),
          ),
          const SizedBox(width: 10),

          // Continue button
          Expanded(
            child: SizedBox(
              height: 50,
              child: ElevatedButton(
                onPressed: _checkAndContinue,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF06B6D4),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
                child: const Text('Үргэлжлүүлэх',
                    style: TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w700)),
              ),
            ),
          ),
        ]),
      ]),
    );
  }

  // ── Empty state ────────────────────────────────────────────────────────────
  Widget _buildEmptyState() {
    return Center(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            color: const Color(0xFFDBEAFE),
            borderRadius: BorderRadius.circular(24),
          ),
          child: const Icon(Icons.shopping_cart_outlined,
              size: 38, color: Color(0xFF2563EB)),
        ),
        const SizedBox(height: 18),
        const Text('Таны сагс хоосон байна',
            style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1E293B))),
        const SizedBox(height: 6),
        const Text('Бүтээгдэхүүн нэмж эхэлнэ үү',
            style: TextStyle(fontSize: 13, color: Color(0xFF64748B))),
        const SizedBox(height: 24),
        ElevatedButton(
          onPressed: () => context.go('/home'),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF2563EB),
            foregroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12)),
            padding:
                const EdgeInsets.symmetric(horizontal: 28, vertical: 12),
          ),
          child: const Text('Дэлгүүр хэсэх',
              style:
                  TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
        ),
      ]),
    );
  }
}
