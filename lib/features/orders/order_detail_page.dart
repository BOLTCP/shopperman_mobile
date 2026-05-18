import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shopperman_mobile/services/order_service.dart';

class OrderDetailPage extends StatefulWidget {
  final String orderUuid;
  const OrderDetailPage({super.key, required this.orderUuid});

  @override
  State<OrderDetailPage> createState() => _OrderDetailPageState();
}

class _OrderDetailPageState extends State<OrderDetailPage> {
  bool _loading = true;
  bool _acting = false;
  Map<String, dynamic>? _order;
  List<Map<String, dynamic>> _items = [];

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
      final order = await OrderService.getOrderDetail(widget.orderUuid);
      final items = await OrderService.getOrderItems(widget.orderUuid);
      if (mounted) setState(() { _order = order; _items = items; _loading = false; });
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

  Future<void> _cancelOrder() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
        contentPadding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
        actionsPadding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
        title: Row(children: [
          Container(width: 32, height: 32, decoration: BoxDecoration(color: const Color(0xFFFEF2F2), borderRadius: BorderRadius.circular(8)), child: const Icon(Icons.cancel_rounded, size: 16, color: Color(0xFFEF4444))),
          const SizedBox(width: 10),
          const Text('Захиалга цуцлах', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
        ]),
        content: const Text('Та энэ захиалгыг цуцлахдаа итгэлтэй байна уу?', style: TextStyle(fontSize: 13, color: Color(0xFF64748B))),
        actions: [
          OutlinedButton(
            style: OutlinedButton.styleFrom(foregroundColor: const Color(0xFF64748B), side: const BorderSide(color: Color(0xFFE2E8F0)), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Болих'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFEF4444), foregroundColor: Colors.white, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Цуцлах'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() => _acting = true);
    try {
      await OrderService.cancelOrder(widget.orderUuid);
      await _fetch();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Захиалга цуцлагдлаа'), behavior: SnackBarBehavior.floating, backgroundColor: Color(0xFF1E293B)),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Алдаа: $e'), behavior: SnackBarBehavior.floating, backgroundColor: const Color(0xFFEF4444)),
        );
      }
    } finally {
      if (mounted) setState(() => _acting = false);
    }
  }

  Future<void> _requestRefund() async {
    final reasonCtrl = TextEditingController();
    final reason = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
        contentPadding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
        actionsPadding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
        title: Row(children: [
          Container(width: 32, height: 32, decoration: BoxDecoration(color: const Color(0xFFFFF7ED), borderRadius: BorderRadius.circular(8)), child: const Icon(Icons.undo_rounded, size: 16, color: Color(0xFFF59E0B))),
          const SizedBox(width: 10),
          const Text('Буцаалт хүсэх', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
        ]),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('Буцаалтын шалтгаанаа бичнэ үү:', style: TextStyle(fontSize: 13, color: Color(0xFF64748B))),
          const SizedBox(height: 12),
          TextField(
            controller: reasonCtrl,
            maxLines: 3,
            decoration: InputDecoration(
              hintText: 'Шалтгаан...',
              hintStyle: const TextStyle(fontSize: 13, color: Color(0xFF94A3B8)),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFF2563EB))),
            ),
          ),
        ]),
        actions: [
          OutlinedButton(
            style: OutlinedButton.styleFrom(foregroundColor: const Color(0xFF64748B), side: const BorderSide(color: Color(0xFFE2E8F0)), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Болих'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFF59E0B), foregroundColor: Colors.white, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
            onPressed: () {
              if (reasonCtrl.text.trim().isNotEmpty) {
                Navigator.pop(ctx, reasonCtrl.text.trim());
              }
            },
            child: const Text('Илгээх'),
          ),
        ],
      ),
    );
    if (reason == null || reason.isEmpty) return;

    setState(() => _acting = true);
    try {
      await OrderService.requestRefund(orderUuid: widget.orderUuid, reason: reason);
      await _fetch();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Буцаалтын хүсэлт илгээгдлээ'), behavior: SnackBarBehavior.floating, backgroundColor: Color(0xFF1E293B)),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Алдаа: $e'), behavior: SnackBarBehavior.floating, backgroundColor: const Color(0xFFEF4444)),
        );
      }
    } finally {
      if (mounted) setState(() => _acting = false);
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
        title: const Text('Захиалгын дэлгэрэнгүй', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 18)),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF2563EB), strokeWidth: 2.5))
          : _order == null
              ? const Center(child: Text('Захиалга олдсонгүй', style: TextStyle(color: Color(0xFF94A3B8))))
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    _buildStatusCard(),
                    const SizedBox(height: 16),
                    _buildItemsList(),
                    const SizedBox(height: 16),
                    _buildPriceSummary(),
                    const SizedBox(height: 16),
                    _buildAddressSection(),
                    if (_canCancel || _canRefund) ...[
                      const SizedBox(height: 16),
                      _buildActionButtons(),
                    ],
                    const SizedBox(height: 40),
                  ]),
                ),
    );
  }

  bool get _canCancel {
    final s = _order?['status'] as String? ?? '';
    return s == 'confirmed' || s == 'pending';
  }

  bool get _canRefund {
    final s = _order?['status'] as String? ?? '';
    final refundable = _order?['refundable'] == true;
    return refundable && (s == 'delivered' || s == 'confirmed');
  }

  Widget _buildStatusCard() {
    final status = _order!['status'] as String? ?? 'confirmed';
    final meta = _statusMeta[status] ?? _statusMeta['confirmed']!;
    final color = meta['color'] as Color;
    final icon = meta['icon'] as IconData;
    final label = meta['label'] as String;
    final createdAt = _formatDate(_order!['created_at'] as String?);
    final orderId = (_order!['uuid'] as String? ?? '').substring(0, 8).toUpperCase();

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.25)),
        boxShadow: const [BoxShadow(color: Color(0x0A000000), blurRadius: 8, offset: Offset(0, 2))],
      ),
      child: Column(children: [
        Container(
          width: 56, height: 56,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Icon(icon, size: 28, color: color),
        ),
        const SizedBox(height: 12),
        Text(label, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: color)),
        const SizedBox(height: 4),
        Text('Захиалгын дугаар: #$orderId', style: TextStyle(fontSize: 12, color: Theme.of(context).textTheme.titleMedium?.color, fontWeight: FontWeight.w600, letterSpacing: 0.5)),
        const SizedBox(height: 4),
        Text(createdAt, style: TextStyle(fontSize: 11, color: Theme.of(context).textTheme.titleMedium?.color)),
      ]),
    );
  }

  Widget _buildItemsList() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(14),
        boxShadow: const [BoxShadow(color: Color(0x0A000000), blurRadius: 8, offset: Offset(0, 2))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Бүтээгдэхүүнүүд (${_items.length})', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF1E293B))),
        const SizedBox(height: 12),
        ...List.generate(_items.length, (i) {
          final item = _items[i];
          final name = item['snapshot_name'] as String? ?? '';
          final qty = (item['quantity'] as num?)?.toInt() ?? 1;
          final lineTotal = (item['line_total'] as num?)?.toDouble() ?? 0;
          final thumb = item['snapshot_thumbnail_url'] as String?;

          return Container(
            margin: EdgeInsets.only(bottom: i < _items.length - 1 ? 10 : 0),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: thumb != null && thumb.isNotEmpty
                    ? Image.network(thumb, width: 48, height: 48, fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => _imgPlaceholder())
                    : _imgPlaceholder(),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(name, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Theme.of(context).textTheme.titleMedium?.color)),
                  const SizedBox(height: 4),
                  Text('x$qty', style: TextStyle(fontSize: 12, color: Theme.of(context).textTheme.bodyMedium?.color)),
                ]),
              ),
              Text(_fmt(lineTotal), style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Theme.of(context).textTheme.titleMedium?.color)),
            ]),
          );
        }),
      ]),
    );
  }

  Widget _imgPlaceholder() => Container(
    width: 48, height: 48,
    decoration: BoxDecoration(color: const Color(0xFFE2E8F0), borderRadius: BorderRadius.circular(8)),
    child: const Icon(Icons.image_outlined, size: 20, color: Color(0xFF94A3B8)),
  );

  Widget _buildPriceSummary() {
    final totalAmount = (_order!['total_amount'] as num?)?.toDouble() ?? 0;
    final deliveryFee = (_order!['delivery_fee'] as num?)?.toDouble() ?? 0;
    final grandTotal = (_order!['grand_total'] as num?)?.toDouble() ?? 0;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(14),
        boxShadow: const [BoxShadow(color: Color(0x0A000000), blurRadius: 8, offset: Offset(0, 2))],
      ),
      child: Column(children: [
        _summaryRow('Бүтээгдэхүүний нийт', _fmt(totalAmount)),
        const SizedBox(height: 8),
        _summaryRow('Хүргэлтийн төлбөр', _fmt(deliveryFee)),
        const Padding(padding: EdgeInsets.symmetric(vertical: 10), child: Divider(height: 1, color: Color(0xFFE2E8F0))),
        _summaryRow('Нийт дүн', _fmt(grandTotal), bold: true),
      ]),
    );
  }

  Widget _summaryRow(String label, String value, {bool bold = false}) {
    return Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Text(label, style: TextStyle(fontSize: 13, fontWeight: bold ? FontWeight.w700 : FontWeight.w500, color: bold ? Theme.of(context).textTheme.titleLarge?.color : Theme.of(context).textTheme.bodyMedium?.color)),
      Text(value, style: TextStyle(fontSize: bold ? 16 : 13, fontWeight: bold ? FontWeight.w800 : FontWeight.w600, color: Theme.of(context).textTheme.titleMedium?.color)),
    ]);
  }

  Widget _buildAddressSection() {
    final addr = _order!['shipping_address'] as Map<String, dynamic>? ?? {};
    final addrText = addr['address'] as String? ?? '';
    final notes = _order!['delivery_notes'] as String? ?? '';
    final payType = _order!['payment_method_type'] as String? ?? '';

    if (addrText.isEmpty && notes.isEmpty && payType.isEmpty) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(14),
        boxShadow: const [BoxShadow(color: Color(0x0A000000), blurRadius: 8, offset: Offset(0, 2))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Хүргэлтийн мэдээлэл', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Theme.of(context).textTheme.titleLarge?.color)),
        if (addrText.isNotEmpty) ...[
          const SizedBox(height: 10),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Icon(Icons.location_on_outlined, size: 16, color: Color(0xFF64748B)),
            const SizedBox(width: 6),
            Expanded(child: Text(addrText, style: TextStyle(fontSize: 13, color: Theme.of(context).textTheme.titleMedium?.color))),
          ]),
        ],
        if (payType.isNotEmpty) ...[
          const SizedBox(height: 8),
          Row(children: [
            const Icon(Icons.payment_rounded, size: 16, color: Color(0xFF64748B)),
            const SizedBox(width: 6),
            Text(payType == 'bank_card' ? 'Банкны карт' : 'Хэтэвч', style: TextStyle(fontSize: 13, color: Theme.of(context).textTheme.titleMedium?.color)),
          ]),
        ],
        if (notes.isNotEmpty) ...[
          const SizedBox(height: 8),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Icon(Icons.notes_rounded, size: 16, color: Color(0xFF94A3B8)),
            const SizedBox(width: 6),
            Expanded(child: Text(notes, style: const TextStyle(fontSize: 12, color: Color(0xFF94A3B8)))),
          ]),
        ],
      ]),
    );
  }

  Widget _buildActionButtons() {
    return Column(children: [
      if (_canCancel)
        SizedBox(
          width: double.infinity,
          height: 48,
          child: OutlinedButton.icon(
            onPressed: _acting ? null : _cancelOrder,
            icon: _acting
                ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFFEF4444)))
                : const Icon(Icons.cancel_outlined, size: 18),
            label: const Text('Захиалга цуцлах', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFFEF4444),
              side: const BorderSide(color: Color(0xFFEF4444)),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ),
      if (_canCancel && _canRefund) const SizedBox(height: 10),
      if (_canRefund)
        SizedBox(
          width: double.infinity,
          height: 48,
          child: OutlinedButton.icon(
            onPressed: _acting ? null : _requestRefund,
            icon: _acting
                ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFFF59E0B)))
                : const Icon(Icons.undo_rounded, size: 18),
            label: const Text('Буцаалт хүсэх', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFFF59E0B),
              side: const BorderSide(color: Color(0xFFF59E0B)),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ),
    ]);
  }
}
