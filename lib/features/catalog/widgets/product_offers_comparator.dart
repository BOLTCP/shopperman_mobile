import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../services/product_service.dart';
import '../../../services/storefront_service.dart';

/// Multi-seller price comparator. Shows every seller (platform + storefronts)
/// offering the same canonical product, cheapest first — so a shopper can see
/// e.g. iPhone 14 Pro Max at ₮1,450,000 (Store B) vs ₮1,500,000 (Store A).
class ProductOffersComparator extends StatefulWidget {
  final String productPrice;
  final String productUuid;

  /// When arriving from a storefront homepage, pass its UUID here so that
  /// storefront's offer row is visually highlighted (violet border + badge).
  final String? highlightStorefrontUuid;

  const ProductOffersComparator({
    super.key,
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

  final _money = NumberFormat.decimalPattern('mn_MN');

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {

    final offers = await ProductService.getProductOffers(widget.productUuid, widget.highlightStorefrontUuid);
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

    final cheapest = _offers.first;
    final cheapestPrice = (cheapest['effective_price'] as num?)?.toDouble() ?? 0;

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
          ..._offers.asMap().entries.map((e) => _offerRow(e.value, e.key == 0, cheapestPrice)),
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

  Widget _offerRow(Map<String, dynamic> o, bool isCheapest, double cheapestPrice) {
    final isPlatform = o['entity_type'] == 'platform';
    final price = (o['price'] as num?)?.toDouble() ?? 0;
    final hasDiscount = o['discount_price'] != null;
    final stock = (o['stock_quantity'] as num?)?.toInt() ?? 0;
    final diff = price - cheapestPrice;

    // Calculate savings compared to widget.productPrice
    final basePrice = double.tryParse(widget.productPrice) ?? 0;
    final savingsAmount = basePrice - price;
    final savingsPercent = basePrice > 0 ? ((savingsAmount / basePrice) * 100).round() : 0;
    final hasSavings = savingsAmount > 0;

    final sellerStorefrontUuid = o['storefront_uuid'] as String?;
    final isHighlighted = !isPlatform &&
        widget.highlightStorefrontUuid != null &&
        sellerStorefrontUuid == widget.highlightStorefrontUuid;

    final borderColor = isHighlighted
        ? const Color(0xFF7C3AED)
        : isCheapest
            ? Colors.green.withValues(alpha: 0.5)
            : Theme.of(context).dividerColor;
    final bgColor = isHighlighted
        ? const Color(0xFF7C3AED).withValues(alpha: 0.05)
        : isCheapest
            ? Colors.green.withValues(alpha: 0.06)
            : Theme.of(context).scaffoldBackgroundColor;

    return GestureDetector(
      onTap: isHighlighted && sellerStorefrontUuid != null
          ? () async {
              final router = GoRouter.of(context);
              final sf = await StorefrontService.getStorefrontByUuid(sellerStorefrontUuid);
              if (sf != null && mounted) {
                router.push('/storefront_home', extra: sf);
              }
            }
          : null,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: borderColor, width: isHighlighted ? 1.8 : (isCheapest ? 1.4 : 1)),
        ),
        child: Row(children: [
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
            Row(children: [
              Flexible(
                child: Text(o['store_front']['store_name'],
                    maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Theme.of(context).textTheme.titleMedium?.color)),
              ),
              if (isCheapest) ...[
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                  decoration: BoxDecoration(color: Colors.green, borderRadius: BorderRadius.circular(20)),
                  child: const Text('Хамгийн хямд', style: TextStyle(fontSize: 9, color: Colors.white, fontWeight: FontWeight.bold)),
                ),
              ],
              if (isHighlighted) ...[
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [Color(0xFF7C3AED), Color(0xFF4F46E5)]),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text('Таны дэлгүүр', style: TextStyle(fontSize: 9, color: Colors.white, fontWeight: FontWeight.bold)),
                ),
              ],
            ]),
            const SizedBox(height: 2),
            Row(children: [
              Text(stock > 0 ? 'Нөөцтэй ($stock)' : 'Дууссан',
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
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(_fmt(price),
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800,
                  color: isCheapest ? Colors.green.shade700 : Theme.of(context).textTheme.titleLarge?.color)),
          if (hasDiscount)
            Text(_fmt(o['price'] as num?),
                style: TextStyle(fontSize: 10, decoration: TextDecoration.lineThrough, color: Theme.of(context).hintColor)),
          if (!isCheapest && diff > 0)
            Text('+${_fmt(diff)}', style: const TextStyle(fontSize: 10, color: Colors.redAccent)),
          if (hasSavings)
            Container(
              margin: const EdgeInsets.only(top: 2),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: Colors.green.shade200, width: 0.5),
              ),
              child: Text('-$savingsPercent%', style: TextStyle(fontSize: 9, color: Colors.green.shade700, fontWeight: FontWeight.w600)),
            ),
        ]),
      ]),
    ),
    );
  }
}
