import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../services/product_service.dart';
import '../../../services/storefront_service.dart';

/// Multi-seller price comparator. Shows every seller (platform + storefronts)
/// offering the same canonical product, cheapest first — so a shopper can see
/// e.g. iPhone 14 Pro Max at ₮1,450,000 (Store B) vs ₮1,500,000 (Store A).
class ProductOffersComparator extends StatefulWidget {
  final String categoryPath;
  final String productPrice;
  final String productUuid;

  /// When arriving from a storefront homepage, pass its UUID here so that
  /// storefront's offer row is visually highlighted (violet border + badge).
  final String? highlightStorefrontUuid;

  const ProductOffersComparator({
    super.key,
    required this.categoryPath,
    required this.productPrice,
    required this.productUuid,
    this.highlightStorefrontUuid,
  });

  @override
  State<ProductOffersComparator> createState() => _ProductOffersComparatorState();
}

class _ProductOffersComparatorState extends State<ProductOffersComparator> {
  bool _loading = true;
  List<Map<String, dynamic>> _offers = [];
  String? isHighlighted;

  final _money = NumberFormat.decimalPattern('mn_MN');

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {

    final offers = await ProductService.getProductOffers(widget.productUuid, widget.highlightStorefrontUuid, widget.categoryPath);
    if (mounted) {
      setState(() {
        _offers = offers;
        _loading = false;
      });
    }
  }

  String _fmt(num? v) => v == null ? '-' : '₮${_money.format(v)}';

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const SizedBox.shrink();
    }
    // Need at least 2 offers to be a meaningful comparison.
    if (_offers.isEmpty) {
      return _singleSeller();
    }

    final cheapest = _offers.reduce((a, b) {
      final aPrice = (a['base_price'] ?? a['discount_price']) as double? ?? double.infinity;
      final bPrice = (b['base_price'] ?? b['discount_price']) as double? ?? double.infinity;
      return aPrice < bPrice ? a : b;
    });

    _offers.sort((a, b) {
      final aPrice = (a['base_price'] ?? a['discount_price']) as double? ?? double.infinity;
      final bPrice = (b['base_price'] ?? b['discount_price']) as double? ?? double.infinity;
      return aPrice.compareTo(bPrice);
    });

    final cheapestPrice = (cheapest['base_price'] ?? cheapest['discount_price']) as double? ?? 0;

    return Container(
      margin: const EdgeInsets.only(top: 8),
      color: Theme.of(context).cardColor,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(Icons.compare_arrows_rounded, size: 20, color: Theme.of(context).colorScheme.primary),
            const SizedBox(width: 8),
            Text('Үнийн харьцуулалт',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Theme.of(context).textTheme.titleLarge?.color)),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text('${_offers.length} худалдагч',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Theme.of(context).colorScheme.primary)),
            ),
          ]),
          const SizedBox(height: 4),
          Text('Энэ бүтээгдэхүүнийг хэд хэдэн дэлгүүр зарж байна. Хамгийн хямд саналыг доор харууллаа.',
              style: TextStyle(fontSize: 12, color: Theme.of(context).hintColor)),
          const SizedBox(height: 12),
          ..._offers.asMap().entries.map((e) => _offerRow(e.value, cheapestPrice)),
        ],
      ),
    );
  }

  Widget _singleSeller() {
    if (_offers.isEmpty) return const SizedBox.shrink();
    final o = _offers.first;
    final isPlatform = o['entity_type'] == 'platform';
    return Container(
      margin: const EdgeInsets.only(top: 8),
      color: Theme.of(context).cardColor,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Row(children: [
        Icon(isPlatform ? Icons.verified_rounded : Icons.storefront_rounded,
            size: 18, color: Theme.of(context).colorScheme.primary),
        const SizedBox(width: 8),
        Text(isPlatform ? 'Платформоор зарагдаж байна' : 'Зарагч: ${o['seller_name'] ?? 'Дэлгүүр'}',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Theme.of(context).textTheme.titleMedium?.color)),
      ]),
    );
  }

  Widget _offerRow(Map<String, dynamic> o, double cheapestPrice) {
    final isPlatform = o['entity_type'] == 'platform';
    final price = (o['price'] as num?)?.toDouble() ?? 0;
    final hasDiscount = o['discount_price'] != null;
    final stock = (o['stock_quantity'] as num?)?.toInt() ?? 0;
    final currentPrice = o['base_price'] != null && o['discount_price'] != null && o['base_price'] == o['discount_price'] ? price : (o['discount_price'] as num?)?.toDouble() ?? price;
    
    final basePrice = double.tryParse(widget.productPrice) ?? 0;
    final savingsAmount = basePrice - currentPrice;
    final savingsPercent = basePrice > 0 ? ((savingsAmount / basePrice) * 100).round().abs() : 0;
    final hasSavings = savingsAmount > 0;
    final hasLosses = savingsAmount < 0;

    final sellerStorefrontUuid = o['storefront_uuid'] as String?;

    final borderColor = isHighlighted == o['uuid']
        ? const Color(0xFF7C3AED)
        : cheapestPrice > 0 && currentPrice == cheapestPrice
            ? Colors.green.withValues(alpha: 0.5)
            : Theme.of(context).dividerColor;
    final bgColor = isHighlighted == o['uuid']
        ? const Color(0xFF7C3AED).withValues(alpha: 0.05)
        : cheapestPrice > 0 && currentPrice == cheapestPrice
            ? Colors.green.withValues(alpha: 0.06)
            : Theme.of(context).scaffoldBackgroundColor;

    return GestureDetector(
      onTap: () {
        setState(() {
          isHighlighted = isHighlighted == o['uuid'] ? null : o['uuid'];
        });
      },
      child: Stack(
        clipBehavior: Clip.none,
        children: [
        Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: borderColor, width: isHighlighted == o['uuid'] ? 1.8 : (cheapestPrice > 0 && currentPrice == cheapestPrice ? 1.4 : 1)),
          ),
          child: Row(spacing: 2, children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: o['store_front']['thumbnail_url'] != null
                ? Image.network(o['store_front']['thumbnail_url'], fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const Icon(Icons.storefront_rounded, size: 28, color: Colors.white))
                : const Icon(Icons.storefront_rounded, size: 28, color: Colors.white),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (o['base_price'] != null && o['discount_price'] != null && o['base_price'] == o['discount_price']) ...[
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                  decoration: BoxDecoration(color: Colors.green, borderRadius: BorderRadius.circular(20)),
                  child: const Text('Хамгийн хямд', style: TextStyle(fontSize: 9, color: Colors.white, fontWeight: FontWeight.bold)),
                ),
              ],
              Row(children: [
                Flexible(
                  child: Text(o['store_front']['store_name'],
                      maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Theme.of(context).textTheme.titleMedium?.color)),
                ),
              ]),
              const SizedBox(height: 2),
              Text(o['products']['name'], 
                  maxLines: 1, 
                  style: TextStyle(fontSize: 10, color: Theme.of(context).hintColor)
              ),
              const SizedBox(height: 2),
              Row(children: [
                Text(stock > 0 ? 'Агуулахад ($stock)' : 'Дууссан',
                    style: TextStyle(fontSize: 10, color: stock > 0 ? Colors.green : Colors.red)),
                if (o['rating_avg'] != null) ...[
                  const SizedBox(width: 8),
                  const Icon(Icons.star_rounded, size: 12, color: Colors.amber),
                  Text('${o['rating_avg']}', style: TextStyle(fontSize: 10, color: Theme.of(context).hintColor)),
                ],
                if (o['membership_type'] != null) ...[
                  const SizedBox(width: 8),
                  Text(o['membership_type'].toString().toUpperCase(),
                      style: TextStyle(fontSize: 9, color: Theme.of(context).hintColor, fontWeight: FontWeight.w600)),
                ],
              ]),
            ]),
          ),
          const SizedBox(width: 8),
          if (o['products']['thumbnail_url'] != null && isHighlighted != o['uuid'])
            Column(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  margin: const EdgeInsets.only(bottom: 4),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Theme.of(context).dividerColor, width: 0.5),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.network(
                      o['products']['thumbnail_url'],
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                    ),
                  ),
                ),
              ],
            ),
            if (o['products']['thumbnail_url'] != null && isHighlighted == o['uuid'])
            Column(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  margin: const EdgeInsets.only(bottom: 4),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Theme.of(context).dividerColor, width: 0.5),
                  ),
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.all(8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    onPressed: () async {
                      final categoryName = await Supabase.instance.client
                        .from('storefront_categories')
                        .select('cat_name')
                        .eq('path_string', o['products']['category_path_string'])
                        .eq('created_by_storefront_uuid', o['storefront_uuid'])
                        .single();
                      if (!context.mounted) return;
                      await context.pushNamed(
                        'product_detail',
                        extra: {
                          'productData': o['products'],
                          'categoryName': categoryName['cat_name'],
                          if (o['storefront_uuid'] != null)
                            'originStorefrontUuid': o['storefront_uuid'],
                          if (o['store_front'] != null)
                            'originStorefrontName': o['store_front']['name'],
                        },
                      );
                    },
                    child: const Icon(Icons.arrow_forward_ios),
                  ),
                ),
              ],
            ),
          const SizedBox(width: 8),
          SizedBox(
            width: 100,
            child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              if (currentPrice == cheapestPrice) ...[
                Container(
                  margin: const EdgeInsets.only(top: 6),
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                  decoration: BoxDecoration(color: Colors.green, borderRadius: BorderRadius.circular(20)),
                  child: const Text('Хамгийн хямд', style: TextStyle(fontSize: 9, color: Colors.white, fontWeight: FontWeight.bold)),
                ),
              ],
              Text(hasDiscount ? _fmt(o['discount_price']) : _fmt(price),
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800,
                      color: cheapestPrice > 0 && currentPrice == cheapestPrice ? Colors.green.shade700 : Theme.of(context).textTheme.titleLarge?.color)),
              Text(!hasDiscount ? _fmt(o['discount_price']) : _fmt(price),
                  style: TextStyle(fontSize: 10, decoration: TextDecoration.lineThrough, color: Theme.of(context).hintColor)),
            ]),
          ),
        ]),
            ),
          if (hasSavings)
          Positioned(
            top: -10,
            right: -5,
            child: Container(
              margin: const EdgeInsets.only(top: 2),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: Colors.green.shade200, width: 0.5),
              ),
              child: Text('-$savingsPercent%', style: TextStyle(fontSize: 12, color: Colors.green.shade700, fontWeight: FontWeight.w600)),
            ),
          ),
          if (hasLosses)
          Positioned(
            top: -10,
            right: -5,
            child: Container(
              margin: const EdgeInsets.only(top: 2),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.red.shade50,
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: Colors.red.shade200, width: 0.5),
              ),
              child: Text('+$savingsPercent%', style: TextStyle(fontSize: 12, color: Colors.red.shade700, fontWeight: FontWeight.w600)),
            ),
          ),
        ],
      ),
    );
  }
}
