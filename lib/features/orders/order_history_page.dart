import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shopperman_mobile/services/order_service.dart';

class OrderHistoryPage extends StatefulWidget {
  const OrderHistoryPage({super.key});

  @override
  State<OrderHistoryPage> createState() => _OrderHistoryPageState();
}

class _OrderHistoryPageState extends State<OrderHistoryPage> {
  bool _loading = true;
  List<Map<String, dynamic>> _orders = [];

  static const _statusMeta = <String, Map<String, dynamic>>{
    'pending': {'label': 'Хүлээгдэж буй', 'icon': Icons.hourglass_empty_rounded, 'color': Color(0xFFF59E0B)},
    'confirmed': {'label': 'Баталгаажсан', 'icon': Icons.receipt_long_rounded, 'color': Color(0xFF2563EB)},
    'shipped': {'label': 'Хүргэлтэнд гарсан', 'icon': Icons.local_shipping_rounded, 'color': Color(0xFF0891B2)},
    'delivered': {'label': 'Хүргэгдсэн', 'icon': Icons.check_circle_rounded, 'color': Color(0xFF059669)},
    'cancelled': {'label': 'Цуцлагдсан', 'icon': Icons.cancel_rounded, 'color': Color(0xFFEF4444)},
    'refund_requested': {'label': 'Буцаалт хүссэн', 'icon': Icons.undo_rounded, 'color': Color(0xFFF59E0B)},
    'refunded': {'label': 'Буцаагдсан', 'icon': Icons.savings_rounded, 'color': Color(0xFF059669)},
  };

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  Future<void> _fetch() async {
    setState(() => _loading = true);
    try {
      final data = await OrderService.getUserOrders();
      if (mounted) setState(() { _orders = data; _loading = false; });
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

  String _formatDate(String? iso) {
    if (iso == null) return '';
    final dt = DateTime.tryParse(iso)?.toLocal();
    if (dt == null) return '';
    return '${dt.year}.${dt.month.toString().padLeft(2, '0')}.${dt.day.toString().padLeft(2, '0')} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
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
        title: const Text('Захиалгын түүх', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 18)),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF2563EB), strokeWidth: 2.5))
          : _orders.isEmpty
              ? Center(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Container(
                      width: 64, height: 64,
                      decoration: BoxDecoration(color: const Color(0xFFE2E8F0), borderRadius: BorderRadius.circular(18)),
                      child: const Icon(Icons.receipt_long_outlined, size: 30, color: Color(0xFF94A3B8)),
                    ),
                    const SizedBox(height: 14),
                    const Text('Захиалга байхгүй', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFF94A3B8))),
                  ]),
                )
              : RefreshIndicator(
                  onRefresh: _fetch,
                  color: const Color(0xFF2563EB),
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _orders.length,
                    itemBuilder: (_, i) => _buildOrderCard(_orders[i]),
                  ),
                ),
    );
  }

  Widget _buildOrderCard(Map<String, dynamic> order) {
    final status = order['status'] as String? ?? 'confirmed';
    final meta = _statusMeta[status] ?? _statusMeta['confirmed']!;
    final color = meta['color'] as Color;
    final icon = meta['icon'] as IconData;
    final label = meta['label'] as String;
    final total = (order['grand_total'] as num?)?.toDouble() ?? 0;
    final createdAt = _formatDate(order['created_at'] as String?);

    return GestureDetector(
      onTap: () => context.push('/order_detail', extra: order['uuid'] as String),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.2)),
          boxShadow: const [BoxShadow(color: Color(0x0A000000), blurRadius: 8, offset: Offset(0, 2))],
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
              width: 40, height: 40,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 20, color: color),
            ),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: color)),
              const SizedBox(height: 2),
              Text(createdAt, style: TextStyle(fontSize: 11, color: Theme.of(context).textTheme.titleMedium?.color)),
            ])),
            Text(_fmt(total), style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Theme.of(context).textTheme.titleMedium?.color)),
          ]),
          const SizedBox(height: 10),
          const Divider(height: 1, color: Color(0xFFF1F5F9)),
          const SizedBox(height: 10),
          Row(children: [
            const Icon(Icons.tag_rounded, size: 13, color: Color(0xFF94A3B8)),
            const SizedBox(width: 4),
            Expanded(
              child: Text(  
                (order['uuid'] as String? ?? '').substring(0, 8).toUpperCase(),
                style: TextStyle(fontSize: 11, color: Theme.of(context).textTheme.titleMedium?.color, fontWeight: FontWeight.w600, letterSpacing: 1),
              ),
            ),
            const Icon(Icons.chevron_right_rounded, size: 18, color: Color(0xFF94A3B8)),
          ]),
        ]),
      ),
    );
  }
}
