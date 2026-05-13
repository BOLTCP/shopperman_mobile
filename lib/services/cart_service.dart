import 'package:supabase_flutter/supabase_flutter.dart';

class CartService {
  static final _db = Supabase.instance.client;

  // ── Add / increment an item in the current user's cart ──────────────────
  // Strategy: upsert the cart row, then merge the item into the JSONB array.
  // If the product is already in items → increment quantity.
  // If not → append a new item object.
  static Future<void> addToCart({
    required String productUuid,
    required String productName,
    required double basePrice,
    double? discountPrice,
    String? thumbnailUrl,
    String? sku,
    int quantity = 1,
  }) async {
    final userId = _db.auth.currentUser?.id;
    if (userId == null) throw Exception('Нэвтрэх шаардлагатай');

    // 1. Fetch current cart (if any)
    final existing = await _db
        .from('carts')
        .select('uuid, items')
        .eq('user_uuid', userId)
        .maybeSingle();

    List<dynamic> items = [];
    if (existing != null) {
      items = List<dynamic>.from(existing['items'] as List? ?? []);
    }

    // 2. Merge: find existing entry for this product
    final idx =
        items.indexWhere((e) => (e as Map)['product_uuid'] == productUuid);

    if (idx >= 0) {
      // Increment quantity
      final current = Map<String, dynamic>.from(items[idx] as Map);
      current['quantity'] = (current['quantity'] as int) + quantity;
      current['updated_at'] = DateTime.now().toIso8601String();
      items[idx] = current;
    } else {
      // Append new item
      items.add({
        'product_uuid': productUuid,
        'name': productName,
        'base_price': basePrice,
        'discount_price': discountPrice,
        'thumbnail_url': thumbnailUrl,
        'sku': sku,
        'quantity': quantity,
        'added_at': DateTime.now().toIso8601String(),
      });
    }

    // 3. Upsert cart row (insert or update on user_uuid conflict)
    await _db.from('carts').upsert(
      {
        'user_uuid': userId,
        'items': items,
        'last_active_at': DateTime.now().toIso8601String(),
      },
      onConflict: 'user_uuid',
    );
  }

  // ── Fetch the current user's full cart ──────────────────────────────────
  static Future<Map<String, dynamic>?> getCart() async {
    final userId = _db.auth.currentUser?.id;
    if (userId == null) return null;

    return await _db
        .from('carts')
        .select('uuid, items, last_active_at, created_at')
        .eq('user_uuid', userId)
        .maybeSingle();
  }

  // ── Update quantity of one item ─────────────────────────────────────────
  static Future<void> updateItemQuantity({
    required String productUuid,
    required int newQty,
  }) async {
    if (newQty <= 0) return removeItem(productUuid: productUuid);
    final userId = _db.auth.currentUser?.id;
    if (userId == null) throw Exception('Нэвтрэх шаардлагатай');

    final existing = await _db
        .from('carts')
        .select('items')
        .eq('user_uuid', userId)
        .maybeSingle();
    if (existing == null) return;

    final items = List<dynamic>.from(existing['items'] as List? ?? []);
    final idx =
        items.indexWhere((e) => (e as Map)['product_uuid'] == productUuid);
    if (idx < 0) return;

    final item = Map<String, dynamic>.from(items[idx] as Map);
    item['quantity'] = newQty;
    item['updated_at'] = DateTime.now().toIso8601String();
    items[idx] = item;

    await _db.from('carts').upsert(
      {
        'user_uuid': userId,
        'items': items,
        'last_active_at': DateTime.now().toIso8601String(),
      },
      onConflict: 'user_uuid',
    );
  }

  // ── Remove one item from cart ────────────────────────────────────────────
  static Future<void> removeItem({required String productUuid}) async {
    final userId = _db.auth.currentUser?.id;
    if (userId == null) throw Exception('Нэвтрэх шаардлагатай');

    final existing = await _db
        .from('carts')
        .select('items')
        .eq('user_uuid', userId)
        .maybeSingle();
    if (existing == null) return;

    final items = List<dynamic>.from(existing['items'] as List? ?? []);
    items.removeWhere((e) => (e as Map)['product_uuid'] == productUuid);

    await _db.from('carts').upsert(
      {
        'user_uuid': userId,
        'items': items,
        'last_active_at': DateTime.now().toIso8601String(),
      },
      onConflict: 'user_uuid',
    );
  }

  // ── Clear entire cart ────────────────────────────────────────────────────
  static Future<void> clearCart() async {
    final userId = _db.auth.currentUser?.id;
    if (userId == null) throw Exception('Нэвтрэх шаардлагатай');

    await _db.from('carts').upsert(
      {
        'user_uuid': userId,
        'items': <dynamic>[],
        'last_active_at': DateTime.now().toIso8601String(),
      },
      onConflict: 'user_uuid',
    );
  }

  // ── Total item count badge helper ────────────────────────────────────────
  static Future<int> getCartItemCount() async {
    final cart = await getCart();
    if (cart == null) return 0;
    final items = cart['items'] as List? ?? [];
    return items.fold<int>(
        0, (sum, e) => sum + ((e as Map)['quantity'] as int? ?? 1));
  }
}
