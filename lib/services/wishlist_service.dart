import 'package:supabase_flutter/supabase_flutter.dart';

class WishlistService {
  static final _db = Supabase.instance.client;

  static Future<List<Map<String, dynamic>>> getWishlist() async {
    final userId = _db.auth.currentUser?.id;
    if (userId == null) return [];
    final data = await _db
        .from('wishlists')
        .select('uuid, product_uuid, created_at, products(uuid, name, base_price, discount_price, thumbnail_url, sku, category_path_string, stock_quantity, specs, images_url, brands(uuid, brand_name, logo_url))')
        .eq('user_uuid', userId)
        .order('created_at', ascending: false);
        
    return List<Map<String, dynamic>>.from(data);
  }

  static Future<bool> isInWishlist(String productUuid) async {
    final userId = _db.auth.currentUser?.id;
    if (userId == null) return false;

    final data = await _db
        .from('wishlists')
        .select('uuid')
        .eq('user_uuid', userId)
        .eq('product_uuid', productUuid)
        .maybeSingle();

    return data != null;
  }

  static Future<void> addToWishlist(String productUuid) async {
    final userId = _db.auth.currentUser?.id;
    if (userId == null) throw Exception('Нэвтрэх шаардлагатай');

    await _db.from('wishlists').upsert(
      {
        'user_uuid': userId,
        'product_uuid': productUuid,
      },
      onConflict: 'user_uuid, product_uuid',
    );
  }

  static Future<void> removeFromWishlist(String productUuid) async {
    final userId = _db.auth.currentUser?.id;
    if (userId == null) throw Exception('Нэвтрэх шаардлагатай');

    await _db
        .from('wishlists')
        .delete()
        .eq('user_uuid', userId)
        .eq('product_uuid', productUuid);
  }

  static Future<void> toggleWishlist(String productUuid) async {
    final exists = await isInWishlist(productUuid);
    if (exists) {
      await removeFromWishlist(productUuid);
    } else {
      await addToWishlist(productUuid);
    }
  }

  static Future<int> getWishlistCount() async {
    final userId = _db.auth.currentUser?.id;
    if (userId == null) return 0;

    final data = await _db
        .from('wishlists')
        .select('uuid')
        .eq('user_uuid', userId);

    return (data as List).length;
  }
}
