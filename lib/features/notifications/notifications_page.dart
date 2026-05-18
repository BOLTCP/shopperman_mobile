import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shopperman_mobile/services/notification_service.dart';
import 'package:shopperman_mobile/services/payment_service.dart';
import 'package:shopperman_mobile/shared/widgets/payment_choice_dialog.dart';

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _loading = true;
  List<Map<String, dynamic>> _all = [];

  static const _paymentTypes = {
    'order_confirmed', 'refund_requested', 'refund_approved'
  };
  static const _deliveryTypes = {
    'order_shipped', 'order_delivered', 'order_cancelled'
  };

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _fetch();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _fetch() async {
    setState(() => _loading = true);
    try {
      final data = await NotificationService.getNotifications();
      if (mounted) setState(() { _all = data; _loading = false; });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _markRead(String uuid) async {
    await NotificationService.markAsRead(uuid);
    if (mounted) {
      setState(() {
        final idx = _all.indexWhere((n) => n['uuid'] == uuid);
        if (idx != -1) _all[idx] = {..._all[idx], 'is_read': true};
      });
    }
  }

  Future<void> _markAllRead() async {
    await NotificationService.markAllAsRead();
    if (mounted) {
      setState(() {
        _all = _all.map((n) => {...n, 'is_read': true}).toList();
      });
    }
  }

  int get _unreadCount => _all.where((n) => n['is_read'] == false).length;

  List<Map<String, dynamic>> _forTab(int tab) {
    if (tab == 0) return _all.where((n) => _paymentTypes.contains(n['type'])).toList();
    if (tab == 1) return _all.where((n) => _deliveryTypes.contains(n['type'])).toList();
    return _all.where((n) => n['type'] == 'general').toList();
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
          const Text('Мэдэгдэл',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 18)),
          if (_unreadCount > 0) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: const Color(0xFFEF4444),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text('$_unreadCount',
                  style: const TextStyle(
                      color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
            ),
          ],
        ]),
        actions: [
          if (_unreadCount > 0)
            TextButton(
              onPressed: _markAllRead,
              child: const Text('Бүгдийг уншсан',
                  style: TextStyle(color: Colors.white70, fontSize: 12)),
            ),
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white60,
          labelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
          unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w400, fontSize: 13),
          indicatorColor: const Color(0xFF2563EB),
          indicatorWeight: 3,
          tabs: [
            _buildTab('Төлбөрийн', 0),
            _buildTab('Хүргэлтийн', 1),
            _buildTab('Ерөнхий', 2),
          ],
        ),
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(
                  color: Color(0xFF2563EB), strokeWidth: 2.5))
          : TabBarView(
              controller: _tabController,
              children: [
                _PaymentTab(items: _forTab(0), onMarkRead: _markRead, onRefresh: _fetch),
                _DeliveryTab(items: _forTab(1), onMarkRead: _markRead, onRefresh: _fetch),
                _NotifTab(items: _forTab(2), onMarkRead: _markRead, onRefresh: _fetch),
              ],
            ),
    );
  }

  Tab _buildTab(String label, int tabIdx) {
    final unread = _forTab(tabIdx).where((n) => n['is_read'] == false).length;
    return Tab(
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Text(label),
        if (unread > 0) ...[
          const SizedBox(width: 5),
          Container(
            width: 7, height: 7,
            decoration: const BoxDecoration(
              color: Color(0xFFEF4444), shape: BoxShape.circle),
          ),
        ],
      ]),
    );
  }
}

// ── Payment Tab with CRUD ─────────────────────────────────────────────────────
class _PaymentTab extends StatefulWidget {
  final List<Map<String, dynamic>> items;
  final Future<void> Function(String uuid) onMarkRead;
  final Future<void> Function() onRefresh;

  const _PaymentTab({required this.items, required this.onMarkRead, required this.onRefresh});

  @override
  State<_PaymentTab> createState() => _PaymentTabState();
}

class _PaymentTabState extends State<_PaymentTab> {

  @override
  void initState() {
    super.initState();
  }


  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () async { await widget.onRefresh(); },
      color: const Color(0xFF2563EB),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const SizedBox(height: 16),
          if (widget.items.isNotEmpty) ...[
            Padding(
              padding: EdgeInsets.only(left: 2, bottom: 8),
              child: Text('Төлбөрийн мэдэгдлүүд', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Theme.of(context).textTheme.titleLarge?.color)),
            ),
            ...widget.items.map((n) => _NotifCard(n: n, onTap: () => widget.onMarkRead(n['uuid'] as String))),
          ] else
            const Center(child: Padding(
              padding: EdgeInsets.only(top: 40),
              child: Text('Төлбөрийн мэдэгдэл байхгүй', style: TextStyle(fontSize: 13, color: Color(0xFF94A3B8))),
            )),
        ],
      ),
    );
  }
}

// ── Delivery Tab — active shipments + notifications ─────────────────────────
class _DeliveryTab extends StatefulWidget {
  final List<Map<String, dynamic>> items;
  final Future<void> Function(String uuid) onMarkRead;
  final Future<void> Function() onRefresh;

  const _DeliveryTab({required this.items, required this.onMarkRead, required this.onRefresh});

  @override
  State<_DeliveryTab> createState() => _DeliveryTabState();
}

class _DeliveryTabState extends State<_DeliveryTab> {
  List<Map<String, dynamic>> _activeOrders = [];
  List<Map<String, dynamic>> _ordersItems = [];
  bool _loading = true;

  static const _statusMeta = <String, Map<String, dynamic>>{
    'confirmed':  {'label': 'Баталгаажсан',        'icon': Icons.receipt_long_rounded,     'color': Color(0xFF2563EB)},
    'shipped':    {'label': 'Хүргэлтэнд гарсан',   'icon': Icons.local_shipping_rounded,   'color': Color(0xFF0891B2)},
    'delivered':  {'label': 'Хүргэгдсэн',           'icon': Icons.check_circle_rounded,     'color': Color(0xFF059669)},
    'cancelled':  {'label': 'Цуцлагдсан',           'icon': Icons.cancel_rounded,           'color': Color(0xFFEF4444)},
  };

  @override
  void initState() {
    super.initState();
    _fetchOrders();
  }

  Future<void> _fetchOrders() async {
    setState(() => _loading = true);
    try {
      final userId = Supabase.instance.client.auth.currentUser?.id;
      if (userId == null) { if (mounted) setState(() => _loading = false); return; }
      final data = await Supabase.instance.client
          .from('orders')
          .select('uuid, status, shipping_address, delivery_notes, grand_total, created_at')
          .eq('user_uuid', userId)
          .order('created_at', ascending: false);

      final itemsData = await Supabase.instance.client
          .from('order_items')
          .select('order_uuid, quantity, snapshot_name, line_total')
          .inFilter('order_uuid', data.map((e) => e['uuid']).toList());

      if (mounted) {
        setState(() {
          _activeOrders = List<Map<String, dynamic>>.from(data);
          _ordersItems = List<Map<String, dynamic>>.from(itemsData);
          _loading = false;
        });
      }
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

  String _relativeTime(String? iso) {
    if (iso == null) return '';
    final dt = DateTime.tryParse(iso)?.toLocal();
    if (dt == null) return '';
    final diff = DateTime.now().difference(dt);
    if (diff.inSeconds < 60) return 'Дөнгөж сая';
    if (diff.inMinutes < 60) return '${diff.inMinutes} мин өмнө';
    if (diff.inHours < 24) return '${diff.inHours} цаг өмнө';
    if (diff.inDays == 1) return 'Өчигдөр';
    if (diff.inDays < 7) return '${diff.inDays} өдөр өмнө';
    return '${diff.inDays ~/ 7} долоо хоног өмнө';
  }

  @override
  Widget build(BuildContext context) {
    final active = _activeOrders.where((o) {
      final s = o['status'] as String? ?? '';
      return s == 'confirmed' || s == 'shipped';
    }).toList();
    final past = _activeOrders.where((o) {
      final s = o['status'] as String? ?? '';
      return s == 'delivered' || s == 'cancelled';
    }).toList();

    return RefreshIndicator(
      onRefresh: () async { await widget.onRefresh(); await _fetchOrders(); },
      color: const Color(0xFF2563EB),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // ── Active shipments ──
          if (_loading)
            Container(
              height: 80,
              decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(16)),
              child: const Center(child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF2563EB))),
            )
          else if (active.isEmpty)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(children: [
                Container(
                  width: 44, height: 44,
                  decoration: BoxDecoration(color: const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(12)),
                  child: const Icon(Icons.local_shipping_outlined, size: 22, color: Color(0xFF94A3B8)),
                ),
                const SizedBox(height: 8),
                const Text('Идэвхтэй хүргэлт байхгүй', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF94A3B8))),
              ]),
            )
          else
            ...active.map((o) => _buildShipmentCard(o, _ordersItems.where((item) => item['order_uuid'] == o['uuid']).toList())),

          // ── Delivery notifications ──
          if (widget.items.isNotEmpty) ...[
            const Padding(
              padding: EdgeInsets.only(left: 2, bottom: 8, top: 16),
              child: Text('Хүргэлтийн мэдэгдлүүд', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF64748B))),
            ),
            ...widget.items.map((n) => _NotifCard(n: n, onTap: () => widget.onMarkRead(n['uuid'] as String))),
          ],

          // ── Past shipments ──
          if (past.isNotEmpty) ...[
            const Padding(
              padding: EdgeInsets.only(left: 2, bottom: 8, top: 16),
              child: Text('Өмнөх хүргэлтүүд', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF64748B))),
            ),
            ...past.map((o) => _buildShipmentCard(o, _ordersItems, compact: true)),
          ],
        ],
      ),
    );
  }

  Widget _buildShipmentCard(Map<String, dynamic> order, _ordersItems, {bool compact = false}) {
    final status = order['status'] as String? ?? 'confirmed';
    final meta = _statusMeta[status] ?? _statusMeta['confirmed']!;
    final color = meta['color'] as Color;
    final icon = meta['icon'] as IconData;
    final label = meta['label'] as String;
    final addr = order['shipping_address'] as Map<String, dynamic>? ?? {};
    final addrText = addr['address'] as String? ?? '';
    final addrName = addr['name'] as String? ?? '';
    final addrPhone = addr['phone'] as String? ?? '';
    final notes = order['delivery_notes'] as String? ?? '';
    final total = (order['grand_total'] as num?)?.toDouble() ?? 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(14),
        border: compact ? null : Border.all(color: color.withValues(alpha: 0.25)),
        boxShadow: const [BoxShadow(color: Color(0x0A000000), blurRadius: 8, offset: Offset(0, 2))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // header
        Row(children: [
          Container(
            width: 36, height: 36,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: color),
          ),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: color)),
            Text(_relativeTime(order['created_at'] as String?),
                style: TextStyle(fontSize: 10, color: Theme.of(context).textTheme.labelSmall?.color)),
          ])),
          Text(_fmt(total), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF1E293B))),
        ]),
        // address
        if (addrText.isNotEmpty) ...[
          const SizedBox(height: 10),
          const Divider(height: 1, color: Color(0xFFF1F5F9)),
          const SizedBox(height: 10),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Icon(Icons.location_on_outlined, size: 15, color: Color(0xFF64748B)),
            const SizedBox(width: 6),
            Expanded(child: Text('Хүргэлтийн хаяг: $addrText', style: TextStyle(fontSize: 12, color: Theme.of(context).textTheme.labelMedium?.color, height: 1.4))),
          ]),
          if (addrName.isNotEmpty || addrPhone.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(left: 21, top: 3),
              child: Text(
                [if (addrName.isNotEmpty) addrName, if (addrPhone.isNotEmpty) addrPhone].join(' · '),
                style: TextStyle(fontSize: 11, color: Theme.of(context).textTheme.labelSmall?.color),
              ),
            ),
        ],
        if (_ordersItems.isNotEmpty) ...[
          const SizedBox(height: 10),
          const Divider(height: 1, color: Color(0xFFF1F5F9)),
          const SizedBox(height: 10),
          Row(children: [
            const Icon(Icons.shopping_bag_outlined, size: 15, color: Color(0xFF64748B)),
            const SizedBox(width: 6),
            Text('Бүтээгдэхүүнүүд', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Theme.of(context).textTheme.titleLarge?.color)),
          ]),
          const SizedBox(height: 6),
          ...(_ordersItems as List).map<Widget>((item) {
            final name = item['snapshot_name'] as String? ?? '';
            final qty = item['quantity'] as num? ?? 0;
            final lineTotal = (item['line_total'] as num?)?.toDouble() ?? 0;
            return Padding(
              padding: const EdgeInsets.only(left: 21, bottom: 4),
              child: Row(children: [
                Expanded(child: Text(name, style: TextStyle(fontSize: 12, color: Theme.of(context).textTheme.bodyMedium?.color), overflow: TextOverflow.ellipsis)),
                const SizedBox(width: 8),
                Text('x$qty', style: TextStyle(fontSize: 11, color: Theme.of(context).textTheme.bodySmall?.color)),
                const SizedBox(width: 8),
                Text(_fmt(lineTotal), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Theme.of(context).textTheme.bodyLarge?.color)),
              ]),
            );
          }),
        ],
        // notes
        if (notes.isNotEmpty && !compact) ...[
          const SizedBox(height: 8),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Icon(Icons.notes_rounded, size: 15, color: Color(0xFF94A3B8)),
            const SizedBox(width: 6),
            Expanded(child: Text(notes, style: const TextStyle(fontSize: 11, color: Color(0xFF94A3B8), height: 1.4))),
          ]),
        ],
      ]),
    );
  }
}

// ── Tab body ──────────────────────────────────────────────────────────────────
class _NotifTab extends StatelessWidget {
  final List<Map<String, dynamic>> items;
  final Future<void> Function(String uuid) onMarkRead;
  final Future<void> Function() onRefresh;

  const _NotifTab({
    required this.items,
    required this.onMarkRead,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 64, height: 64,
            decoration: BoxDecoration(
              color: const Color(0xFFE2E8F0),
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Icon(Icons.notifications_none_rounded,
                size: 30, color: Color(0xFF94A3B8)),
          ),
          const SizedBox(height: 14),
          const Text('Мэдэгдэл байхгүй',
              style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF94A3B8))),
        ]),
      );
    }

    return RefreshIndicator(
      onRefresh: onRefresh,
      color: const Color(0xFF2563EB),
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
        itemCount: items.length,
        itemBuilder: (ctx, i) {
          final n = items[i];
          return _NotifCard(n: n, onTap: () => onMarkRead(n['uuid'] as String));
        },
      ),
    );
  }
}

// ── Notification card (expandable) ────────────────────────────────────────────
class _NotifCard extends StatefulWidget {
  final Map<String, dynamic> n;
  final VoidCallback onTap;

  const _NotifCard({required this.n, required this.onTap});

  @override
  State<_NotifCard> createState() => _NotifCardState();
}

class _NotifCardState extends State<_NotifCard> with SingleTickerProviderStateMixin {
  bool _expanded = false;

  static const _meta = <String, Map<String, dynamic>>{
    'order_confirmed': {'icon': Icons.receipt_long_rounded,  'color': Color(0xFF2563EB), 'label': 'Захиалга баталгаажсан'},
    'order_shipped':   {'icon': Icons.local_shipping_rounded, 'color': Color(0xFF0891B2), 'label': 'Хүргэлтэнд гарсан'},
    'order_delivered': {'icon': Icons.check_circle_rounded,   'color': Color(0xFF059669), 'label': 'Хүргэгдсэн'},
    'order_cancelled': {'icon': Icons.cancel_rounded,         'color': Color(0xFFEF4444), 'label': 'Цуцлагдсан'},
    'refund_requested':{'icon': Icons.undo_rounded,           'color': Color(0xFFF59E0B), 'label': 'Буцаалт хүссэн'},
    'refund_approved': {'icon': Icons.savings_rounded,        'color': Color(0xFF059669), 'label': 'Буцаалт зөвшөөрөгдсөн'},
    'general':         {'icon': Icons.info_rounded,           'color': Color(0xFF6366F1), 'label': 'Ерөнхий'},
  };

  String _relativeTime(String? iso) {
    if (iso == null) return '';
    final dt = DateTime.tryParse(iso)?.toLocal();
    if (dt == null) return '';
    final diff = DateTime.now().difference(dt);
    if (diff.inSeconds < 60) return 'Дөнгөж сая';
    if (diff.inMinutes < 60) return '${diff.inMinutes} минут өмнө';
    if (diff.inHours < 24) return '${diff.inHours} цаг өмнө';
    if (diff.inDays == 1) return 'Өчигдөр';
    if (diff.inDays < 7) return '${diff.inDays} өдрийн өмнө';
    if (diff.inDays < 30) return '${diff.inDays ~/ 7} долоо хоног өмнө';
    return '${diff.inDays ~/ 30} сар өмнө';
  }

  String _formatDate(String? iso) {
    if (iso == null) return '';
    final dt = DateTime.tryParse(iso)?.toLocal();
    if (dt == null) return '';
    return '${dt.year}.${dt.month.toString().padLeft(2, '0')}.${dt.day.toString().padLeft(2, '0')} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final n = widget.n;
    final type = n['type'] as String? ?? 'general';
    final m = _meta[type] ?? _meta['general']!;
    final icon = m['icon'] as IconData;
    final color = m['color'] as Color;
    final label = m['label'] as String;
    final isUnread = n['is_read'] == false;
    final body = n['body'] as String? ?? '';
    final title = n['title'] as String? ?? '';

    return GestureDetector(
      onTap: () {
        if (isUnread) widget.onTap();
        setState(() => _expanded = !_expanded);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeInOut,
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: _expanded
              ? Theme.of(context).cardColor
              : isUnread
                  ? Theme.of(context).cardColor
                  : Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(14),
          border: isUnread && !_expanded
              ? Border.all(color: const Color(0xFF2563EB).withValues(alpha: 0.2))
              : _expanded
                  ? Border.all(color: color.withValues(alpha: 0.3))
                  : null,
          boxShadow: [
            BoxShadow(
              color: _expanded ? const Color(0x14000000) : const Color(0x0A000000),
              blurRadius: _expanded ? 16 : 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
              child: Row(children: [
                Stack(children: [
                  Container(
                    width: 44, height: 44,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(icon, color: color, size: 20),
                  ),
                  if (isUnread)
                    Positioned(
                      right: 0, top: 0,
                      child: Container(
                        width: 9, height: 9,
                        decoration: BoxDecoration(
                          color: const Color(0xFF2563EB),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 1.5),
                        ),
                      ),
                    ),
                ]),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                        style: TextStyle(
                          fontWeight: isUnread ? FontWeight.w700 : FontWeight.w600,
                          fontSize: 13,
                          color: Theme.of(context).textTheme.titleLarge?.color,
                        ),
                      ),
                      if (!_expanded && body.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 3),
                          child: Text(body,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 11, color: Theme.of(context).textTheme.labelSmall?.color, height: 1.4),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        _relativeTime(n['created_at'] as String?),
                        style: const TextStyle(fontSize: 10, color: Color(0xFF94A3B8), fontWeight: FontWeight.w500),
                      ),
                    ),
                    const SizedBox(height: 4),
                    AnimatedRotation(
                      turns: _expanded ? 0.5 : 0,
                      duration: const Duration(milliseconds: 250),
                      child: const Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: Color(0xFF94A3B8)),
                    ),
                  ],
                ),
              ]),
            ),
            // ── Expanded content ──
            AnimatedCrossFade(
              firstChild: const SizedBox.shrink(),
              secondChild: Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Divider(height: 1, color: Color(0xFFE2E8F0)),
                    const SizedBox(height: 12),
                    if (body.isNotEmpty)
                      Text(body,
                        style: TextStyle(fontSize: 13, color: Theme.of(context).textTheme.labelMedium?.color, height: 1.6),
                      ),
                    const SizedBox(height: 12),
                    Row(children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          Icon(icon, size: 12, color: color),
                          const SizedBox(width: 4),
                          Text(label, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: Theme.of(context).textTheme.labelSmall?.color)),
                        ]),
                      ),
                      const Spacer(),
                      Icon(Icons.access_time_rounded, size: 12, color: Colors.grey[400]),
                      const SizedBox(width: 4),
                      Text(
                        _formatDate(n['created_at'] as String?),
                        style: TextStyle(fontSize: 10, color: Theme.of(context).textTheme.labelSmall?.color, fontWeight: FontWeight.w500),
                      ),
                    ]),
                  ],
                ),
              ),
              crossFadeState: _expanded ? CrossFadeState.showSecond : CrossFadeState.showFirst,
              duration: const Duration(milliseconds: 250),
            ),
          ],
        ),
      ),
    );
  }
}
