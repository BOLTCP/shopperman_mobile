import 'package:supabase_flutter/supabase_flutter.dart';

class OrderService {
  static final _db = Supabase.instance.client;

  static Future<String> createOrder({
    required List<Map<String, dynamic>> items,
    required double totalAmount,
    required double deliveryFee,
    required double grandTotal,
    required Map<String, dynamic> shippingAddress,
    required Map<String, dynamic> billingAddress,
    required bool useProfileAddress,
    required String paymentMethodType,
    required Map<String, dynamic> paymentMethodSnapshot,
    String? shippingZoneUuid,
    String? deliveryNotes,
    String? gpsLocation,
  }) async {
    final userId = _db.auth.currentUser?.id;
    if (userId == null) throw Exception('Нэвтрэх шаардлагатай');

    final orderRow = await _db.from('orders').insert({
      'user_uuid': userId,
      'status': 'confirmed',
      'total_amount': totalAmount,
      'delivery_fee': deliveryFee,
      'grand_total': grandTotal,
      'shipping_address': shippingAddress,
      'billing_address': billingAddress,
      'use_profile_address': useProfileAddress,
      'payment_method_type': paymentMethodType.isEmpty ? null : paymentMethodType,
      'payment_method_snapshot': paymentMethodSnapshot,
      'shipping_zone_uuid': shippingZoneUuid,
      'delivery_notes': deliveryNotes?.isEmpty == true ? null : deliveryNotes,
      'gps_location': gpsLocation?.isEmpty == true ? null : gpsLocation,
    }).select('uuid').single();

    final orderUuid = orderRow['uuid'] as String;

    final orderItems = items.map((item) {
      final basePrice =
          (item['base_price'] as num?)?.toDouble() ?? 0.0;
      final discountPrice =
          (item['discount_price'] as num?)?.toDouble();
      final effectivePrice = discountPrice ?? basePrice;
      final qty = (item['quantity'] as int?) ?? 1;
      return {
        'order_uuid': orderUuid,
        'product_uuid': item['product_uuid'],
        'quantity': qty,
        'unit_price': basePrice,
        'discount_price': discountPrice,
        'line_total': effectivePrice * qty,
        'snapshot_name': item['name'] ?? '',
        'snapshot_sku': item['sku'],
        'snapshot_thumbnail_url': item['thumbnail_url'],
        'snapshot_specs': <String, dynamic>{},
      };
    }).toList();

    await _db.from('order_items').insert(orderItems);

    await _db.from('notifications').insert({
      'user_uuid': userId,
      'type': 'order_confirmed',
      'title': 'Захиалга баталгаажлаа',
      'body':
          'Таны ${items.length} бүтээгдэхүүний захиалга амжилттай баталгаажлаа. Хүргэлт товлогдсон үед мэдэгдэл ирэх болно.',
      'order_uuid': orderUuid,
    });

    return orderUuid;
  }

  static Future<List<Map<String, dynamic>>> getUserOrders() async {
    final userId = _db.auth.currentUser?.id;
    if (userId == null) return [];

    final data = await _db
        .from('orders')
        .select()
        .eq('user_uuid', userId)
        .order('created_at', ascending: false);

    return List<Map<String, dynamic>>.from(data);
  }

  static Future<List<Map<String, dynamic>>> getOrderItems(
      String orderUuid) async {
    final data = await _db
        .from('order_items')
        .select()
        .eq('order_uuid', orderUuid);

    return List<Map<String, dynamic>>.from(data);
  }
}
