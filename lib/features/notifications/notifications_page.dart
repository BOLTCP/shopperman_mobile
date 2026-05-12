import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4FF),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E293B),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded, color: Colors.white, size: 20),
          onPressed: () => context.pop(),
        ),
        title: const Text('Мэдэгдэл', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 18)),
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white60,
          labelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
          unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w400, fontSize: 13),
          indicatorColor: const Color(0xFF2563EB),
          indicatorWeight: 3,
          tabs: const [
            Tab(text: 'Төлбөрийн'),
            Tab(text: 'Хүргэлтийн'),
            Tab(text: 'Ерөнхий'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: const [
          _PaymentNotificationsTab(),
          _DeliveryNotificationsTab(),
          _GeneralNotificationsTab(),
        ],
      ),
    );
  }
}

class _PaymentNotificationsTab extends StatelessWidget {
  const _PaymentNotificationsTab();

  @override
  Widget build(BuildContext context) {
    return ListView(
      children: [
        _NotificationCard(
          title: 'Төлбөр амжилттай',
          subtitle: 'Таны захиалгын төлбөр амжилттай төлөгдлөө',
          time: '2 цаг өмнө',
          icon: Icons.check_circle,
          color: Colors.green,
        ),
        _NotificationCard(
          title: 'Төлбөр төлөгдөөгүй',
          subtitle: 'Таны захиалгын төлбөрийг хийх шаардлагатай',
          time: '5 цаг өмнө',
          icon: Icons.error,
          color: Colors.red,
        ),
      ],
    );
  }
}

class _DeliveryNotificationsTab extends StatelessWidget {
  const _DeliveryNotificationsTab();

  @override
  Widget build(BuildContext context) {
    return ListView(
      children: [
        _NotificationCard(
          title: 'Хүргэлт эхэллээ',
          subtitle: 'Таны захиалга хүргэлтийн замд гарлаа',
          time: '30 минут өмнө',
          icon: Icons.local_shipping,
          color: Colors.blue,
        ),
        _NotificationCard(
          title: 'Хүргэлт хийгдлээ',
          subtitle: 'Таны захиалга амжилттай хүргэгдлээ',
          time: '1 өдөр өмнө',
          icon: Icons.check_circle,
          color: Colors.green,
        ),
      ],
    );
  }
}

class _GeneralNotificationsTab extends StatelessWidget {
  const _GeneralNotificationsTab();

  @override
  Widget build(BuildContext context) {
    return ListView(
      children: [
        _NotificationCard(
          title: 'Шинэ хөрөнгө',
          subtitle: 'Шинэ бүтээгдэхүүн нэмэгдлээ',
          time: '3 цаг өмнө',
          icon: Icons.new_releases,
          color: Colors.orange,
        ),
        _NotificationCard(
          title: 'Урамшуулал',
          subtitle: 'Тусгай урамшуулал эхэллээ',
          time: '1 өдөр өмнө',
          icon: Icons.local_offer,
          color: Colors.purple,
        ),
      ],
    );
  }
}

class _NotificationCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final String time;
  final IconData icon;
  final Color color;

  const _NotificationCard({
    required this.title,
    required this.subtitle,
    required this.time,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: const [BoxShadow(color: Color(0x0A000000), blurRadius: 8, offset: Offset(0, 2))],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          width: 42, height: 42,
          decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
          child: Icon(icon, color: color, size: 20),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: Color(0xFF1E293B))),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 3),
          child: Text(subtitle, style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
        ),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(color: const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(8)),
          child: Text(time, style: const TextStyle(fontSize: 11, color: Color(0xFF64748B), fontWeight: FontWeight.w500)),
        ),
      ),
    );
  }
}
