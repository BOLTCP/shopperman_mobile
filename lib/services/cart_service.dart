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
    String? storeFrontUuid,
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
        'storefront_uuid': storeFrontUuid,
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
  // Enriches each item with `category_path_string` and `category_name`
  // by crawling storefront_categories via the product's created_by_storefront_uuid.
  static Future<Map<String, dynamic>?> getCart() async {
    final userId = _db.auth.currentUser?.id;
    if (userId == null) return null;

    final cartRaw = await _db
        .from('carts')
        .select('uuid, items, last_active_at, created_at')
        .eq('user_uuid', userId)
        .maybeSingle();

    if (cartRaw == null) return null;

    final items = List<Map<String, dynamic>>.from(
      (cartRaw['items'] as List? ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map)),
    );

    if (items.isEmpty) return cartRaw;

    // 1. Batch-fetch category_path_string + created_by_storefront_uuid from products
    final productUuids =
        items.map((e) => e['product_uuid'] as String).toList();

    final productRows = await _db
        .from('products')
        .select('uuid, category_path_string, created_by_storefront_uuid')
        .inFilter('uuid', productUuids);

    final productMap = <String, Map<String, dynamic>>{
      for (final p in productRows) p['uuid'] as String: p,
    };

    // 2. Group (created_by_storefront_uuid → Set<path_string>) for batch fetch
    final sfToPathSet = <String, Set<String>>{};
    for (final item in items) {
      final pData = productMap[item['product_uuid'] as String? ?? ''];
      final sfUuid = pData?['created_by_storefront_uuid'] as String?;
      final pathStr = pData?['category_path_string'] as String?;
      if (sfUuid != null && pathStr != null) {
        sfToPathSet.putIfAbsent(sfUuid, () => {}).add(pathStr);
      }
    }

    // 3. Fetch storefront_categories per unique storefront
    final catMap = <String, Map<String, dynamic>>{};
    for (final entry in sfToPathSet.entries) {
      try {
        final catRows = await _db
            .from('storefront_categories')
            .select('cat_name, path_string, created_by_storefront_uuid')
            .eq('created_by_storefront_uuid', entry.key)
            .inFilter('path_string', entry.value.toList());
        for (final row in catRows) {
          final path = row['path_string'] as String;
          catMap['${entry.key}|$path'] = row;
        }
      } catch (_) {}
    }

    // 4. Inject category_path_string + category_name into each item
    final enrichedItems = items.map((item) {
      final pData = productMap[item['product_uuid'] as String? ?? ''];
      final sfUuid = pData?['created_by_storefront_uuid'] as String?;
      final pathStr = pData?['category_path_string'] as String?;
      if (sfUuid != null && pathStr != null) {
        final cat = catMap['$sfUuid|$pathStr'];
        return <String, dynamic>{
          ...item,
          'category_path_string': pathStr,
          if (cat != null) 'category_name': cat['cat_name'],
        };
      }
      if (pathStr != null) {
        return <String, dynamic>{...item, 'category_path_string': pathStr};
      }
      return item;
    }).toList();

    return <String, dynamic>{...cartRaw, 'items': enrichedItems};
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
