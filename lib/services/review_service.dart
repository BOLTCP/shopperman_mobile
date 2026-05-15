import 'package:supabase_flutter/supabase_flutter.dart';

class ReviewService {
  static final _db = Supabase.instance.client;

  static Future<List<Map<String, dynamic>>> getProductReviews(
      String productUuid) async {
    final data = await _db
        .from('product_reviews')
        .select('uuid, product_uuid, user_uuid, rating, title, body, is_verified_purchase, created_at')
        .eq('product_uuid', productUuid)
        .order('created_at', ascending: false);
    print(data);
    return List<Map<String, dynamic>>.from(data);
  }

  static Future<Map<String, dynamic>?> getUserReview(
      String productUuid) async {
    final userId = _db.auth.currentUser?.id;
    if (userId == null) return null;

    return await _db
        .from('product_reviews')
        .select()
        .eq('product_uuid', productUuid)
        .eq('user_uuid', userId)
        .maybeSingle();
  }

  static Future<void> submitReview({
    required String productUuid,
    required int rating,
    String? title,
    String? body,
  }) async {
    final userId = _db.auth.currentUser?.id;
    if (userId == null) throw Exception('Нэвтрэх шаардлагатай');

    // Check if user has purchased this product (verified purchase)
    final orderItems = await _db
        .from('order_items')
        .select('uuid, order_uuid')
        .eq('product_uuid', productUuid);

    bool isVerified = false;
    if (orderItems.isNotEmpty) {
      final orderUuids =
          (orderItems as List).map((e) => e['order_uuid'] as String).toList();
      final userOrders = await _db
          .from('orders')
          .select('uuid')
          .eq('user_uuid', userId)
          .inFilter('uuid', orderUuids);
      isVerified = (userOrders as List).isNotEmpty;
    }

    await _db.from('product_reviews').upsert(
      {
        'product_uuid': productUuid,
        'user_uuid': userId,
        'rating': rating,
        'title': title?.isEmpty == true ? null : title,
        'body': body?.isEmpty == true ? null : body,
        'is_verified_purchase': isVerified,
        'updated_at': DateTime.now().toIso8601String(),
      },
      onConflict: 'product_uuid, user_uuid',
    );
  }

  static Future<void> deleteReview(String productUuid) async {
    final userId = _db.auth.currentUser?.id;
    if (userId == null) throw Exception('Нэвтрэх шаардлагатай');

    await _db
        .from('product_reviews')
        .delete()
        .eq('product_uuid', productUuid)
        .eq('user_uuid', userId);
  }

  static Future<Map<String, dynamic>> getProductRatingSummary(
      String productUuid) async {
    final reviews = await _db
        .from('product_reviews')
        .select('rating')
        .eq('product_uuid', productUuid);

    final list = List<Map<String, dynamic>>.from(reviews);
    if (list.isEmpty) {
      return {'average': 0.0, 'count': 0, 'distribution': <int, int>{}};
    }

    final ratings = list.map((r) => (r['rating'] as num).toInt()).toList();
    final avg = ratings.reduce((a, b) => a + b) / ratings.length;
    final dist = <int, int>{};
    for (final r in ratings) {
      dist[r] = (dist[r] ?? 0) + 1;
    }

    return {'average': avg, 'count': ratings.length, 'distribution': dist};
  }
}
