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
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
        title: const Text('Мэдэгдэл'),
        bottom: TabBar(
          controller: _tabController,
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
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: color.withOpacity(0.1),
          child: Icon(icon, color: color),
        ),
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: Text(
          time,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey[600],
          ),
        ),
      ),
    );
  }
}
