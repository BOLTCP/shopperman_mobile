import 'dart:convert';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Service for all storefront-related queries used by the mobile app.
///
/// NOTE: The store_front table currently has these columns:
///   uuid, store_name, business_name, slug, contact,
///   thumbnail_url, membership_type, status, created_at, docs
///
/// Run the following SQL migration to enable splash-page / featured functionality:
///   ALTER TABLE store_front
///     ADD COLUMN IF NOT EXISTS banner_url     text,
///     ADD COLUMN IF NOT EXISTS description    text,
///     ADD COLUMN IF NOT EXISTS tagline        text,
///     ADD COLUMN IF NOT EXISTS is_featured    boolean DEFAULT false,
///     ADD COLUMN IF NOT EXISTS images_url     text[];
///
/// Until that migration is applied, banner_url / description / tagline /
/// is_featured are read from the `docs` JSON field as a fallback.
class StorefrontService {
  static final _db = Supabase.instance.client;

  static const _storefrontSelect = '''
    uuid,
    store_name,
    business_name,
    slug,
    contact,
    email,
    website_url,
    thumbnail_url,
    banner_url,
    tagline,
    description,
    intro_video_url,
    membership_type,
    status,
    created_at,
    docs
  ''';

  // ─── Helpers ────────────────────────────────────────────────────────────────

  /// Normalises a raw store_front row, falling back to the `docs` JSON field
  /// for columns that may not yet exist in the DB.
  static Map<String, dynamic> _normalise(Map<String, dynamic> row) {
    Map<String, dynamic> docs = {};
    try {
      final raw = row['docs'];
      if (raw is String && raw.isNotEmpty && raw.startsWith('{')) {
        docs = Map<String, dynamic>.from(jsonDecode(raw) as Map);
      } else if (raw is Map) {
        docs = Map<String, dynamic>.from(raw);
      }
    } catch (_) {}

    return {
      ...row,
      'banner_url':   row['banner_url']   ?? docs['banner_url'],
      'description':  row['description']  ?? docs['description'],
      'tagline':      row['tagline']       ?? docs['tagline'],
      'is_featured':  row['is_featured']  ?? docs['is_featured'] ?? false,
      'images_url':   row['images_url']   ?? docs['images_url']  ?? <dynamic>[],
    };
  }

  // ─── Public API ─────────────────────────────────────────────────────────────

  /// Fetch all active storefronts ordered by newest first.
  static Future<List<Map<String, dynamic>>> getActiveStorefronts() async {
    try {
      final response = await _db
          .from('store_front')
          .select(_storefrontSelect)
          .eq('status', 'active')
          .order('created_at', ascending: false);
      return List<Map<String, dynamic>>.from(response)
          .map(_normalise)
          .toList();
    } catch (e) {
      print('StorefrontService.getActiveStorefronts error: $e');
      return [];
    }
  }

  /// Fetch storefronts flagged as featured.
  /// Falls back to the newest 6 active storefronts if no `is_featured` column exists.
  static Future<List<Map<String, dynamic>>> getFeaturedStorefronts() async {
    try {
      // Try with is_featured column first
      try {
        final response = await _db
            .from('store_front')
            .select(_storefrontSelect)
            .eq('status', 'active')
            .eq('is_featured', true)
            .order('created_at', ascending: false)
            .limit(8);
        final list = List<Map<String, dynamic>>.from(response).map(_normalise).toList();
        if (list.isNotEmpty) return list;
      } catch (_) {}

      // Fallback: newest active storefronts
      final response = await _db
          .from('store_front')
          .select(_storefrontSelect)
          .eq('status', 'active')
          .order('created_at', ascending: false)
          .limit(8);
      return List<Map<String, dynamic>>.from(response).map(_normalise).toList();
    } catch (e) {
      print('StorefrontService.getFeaturedStorefronts error: $e');
      return [];
    }
  }

  /// Search storefronts by name, slug, or business name.
  static Future<List<Map<String, dynamic>>> searchStorefronts(String query) async {
    try {
      if (query.trim().isEmpty) return getActiveStorefronts();
      final q = query.trim().toLowerCase();
      final response = await _db
          .from('store_front')
          .select(_storefrontSelect)
          .eq('status', 'active')
          .or('store_name.ilike.%$q%,business_name.ilike.%$q%,slug.ilike.%$q%')
          .order('created_at', ascending: false)
          .limit(30);
      return List<Map<String, dynamic>>.from(response).map(_normalise).toList();
    } catch (e) {
      print('StorefrontService.searchStorefronts error: $e');
      return [];
    }
  }

  /// Fetch a single storefront by UUID.
  static Future<Map<String, dynamic>?> getStorefrontByUuid(String uuid) async {
    try {
      final response = await _db
          .from('store_front')
          .select(_storefrontSelect)
          .eq('uuid', uuid)
          .single();
      return _normalise(response);
    } catch (e) {
      print('StorefrontService.getStorefrontByUuid error: $e');
      return null;
    }
  }

  /// Fetch products created by (or listed under) this storefront.
  /// [featuredOnly] filters to products that have a discount_price (proxy for "featured/sale").
  static Future<List<Map<String, dynamic>>> getStorefrontProducts(
    String storefrontUuid, {
    bool featuredOnly = false,
    int limit = 20,
  }) async {
    try {
      var query = _db
          .from('products')
          .select('''
            uuid,
            name,
            slug,
            brand_uuid,
            category_path,
            base_price,
            discount_price,
            currency_text,
            stock_quantity,
            sku,
            specs,
            thumbnail_url,
            images_url,
            tags,
            description,
            created_at,
            updated_at,
            created_by_entity_type,
            created_by_storefront_uuid,
            brands(uuid, brand_name, logo_url, slug),
            category_path_string
          ''')
          .eq('created_by_storefront_uuid', storefrontUuid)
          .eq('created_by_entity_type', 'store_front');

      if (featuredOnly) {
        query = query.not('discount_price', 'is', null);
      }

      final response = await query
          .order('created_at', ascending: false)
          .limit(limit);
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      print('StorefrontService.getStorefrontProducts error: $e');
      return [];
    }
  }

  /// Fetch best-selling products for a storefront (highest stock movement proxy:
  /// products in order_items for this storefront, limited).
  static Future<List<Map<String, dynamic>>> getStorefrontBestSellers(
    String storefrontUuid, {
    int limit = 10,
  }) async {
    try {
      // order_items has seller_storefront_uuid; group by product_uuid
      final response = await _db
          .from('order_items')
          .select('product_uuid, quantity')
          .eq('seller_storefront_uuid', storefrontUuid)
          .limit(200);

      if (response.isEmpty) {
        return getStorefrontProducts(storefrontUuid, limit: limit);
      }

      // Sum quantities per product
      final Map<String, int> qtySums = {};
      for (final r in List<Map<String, dynamic>>.from(response)) {
        final uuid = r['product_uuid'] as String? ?? '';
        final qty = (r['quantity'] as num?)?.toInt() ?? 1;
        qtySums[uuid] = (qtySums[uuid] ?? 0) + qty;
      }
      final topUuids = (qtySums.entries.toList()
            ..sort((a, b) => b.value.compareTo(a.value)))
          .take(limit)
          .map((e) => e.key)
          .toList();

      if (topUuids.isEmpty) return [];

      final prods = await _db
          .from('products')
          .select('''
            uuid, name, slug, brand_uuid, category_path, base_price, discount_price,
            currency_text, stock_quantity, sku, thumbnail_url, images_url,
            created_by_storefront_uuid, brands(uuid, brand_name, logo_url, slug),
            category_path_string
          ''')
          .inFilter('uuid', topUuids);
      return List<Map<String, dynamic>>.from(prods);
    } catch (e) {
      print('StorefrontService.getStorefrontBestSellers error: $e');
      return getStorefrontProducts(storefrontUuid, limit: limit);
    }
  }

  /// Fetch categories owned by this storefront.
  static Future<List<Map<String, dynamic>>> getStorefrontCategories(
    String storefrontUuid,
  ) async {
    try {
      final response = await _db
          .from('storefront_categories')
          .select('uuid, cat_name, path_string, level, icon_url, is_active, is_platform, spec_schema')
          .eq('created_by_storefront_uuid', storefrontUuid)
          .eq('is_active', true)
          .order('level', ascending: true);

      print(response);
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      print('StorefrontService.getStorefrontCategories error: $e');
      return [];
    }
  }

  /// Fetch storefront_categories that inherit (via global_categories_uuid) from
  /// the given platform category UUID, grouped by their owning storefront.
  /// Only includes storefronts whose status is active.
  ///
  /// Result shape:
  /// ```
  /// [
  ///   {
  ///     'storefrontUuid': String,
  ///     'storefrontName': String,
  ///     'storefrontThumbnail': String?,
  ///     'categories': [{'uuid', 'cat_name', 'path_string', 'slug', 'level'}, ...]
  ///   },
  ///   ...
  /// ]
  /// ```
  static Future<List<Map<String, dynamic>>> getStorefrontsInheritingCategory(
    String globalCategoryUuid,
  ) async {
    try {
      final sfCatRes = await _db
          .from('storefront_categories')
          .select('uuid, cat_name, path_string, slug, level, created_by_storefront_uuid')
          .eq('global_categories_uuid', globalCategoryUuid);

      final rows = List<Map<String, dynamic>>.from(sfCatRes);
      if (rows.isEmpty) return [];

      final sfUuids = rows
          .map((r) => r['created_by_storefront_uuid'] as String?)
          .whereType<String>()
          .toSet()
          .toList();
      if (sfUuids.isEmpty) return [];

      final sfRes = await _db
          .from('store_front')
          .select('uuid, store_name, thumbnail_url')
          .inFilter('uuid', sfUuids)
          .eq('status', 'active');

      final Map<String, Map<String, dynamic>> sfMap = {
        for (final sf in List<Map<String, dynamic>>.from(sfRes))
          sf['uuid'] as String: sf,
      };

      final Map<String, Map<String, dynamic>> grouped = {};
      for (final cat in rows) {
        final sfUuid = cat['created_by_storefront_uuid'] as String? ?? '';
        if (sfUuid.isEmpty || !sfMap.containsKey(sfUuid)) continue;
        if (!grouped.containsKey(sfUuid)) {
          final sf = sfMap[sfUuid]!;
          grouped[sfUuid] = {
            'storefrontUuid': sfUuid,
            'storefrontName': sf['store_name'] as String? ?? sfUuid,
            'storefrontThumbnail': sf['thumbnail_url'],
            'categories': <Map<String, dynamic>>[],
          };
        }
        (grouped[sfUuid]!['categories'] as List<Map<String, dynamic>>).add({
          'uuid': cat['uuid'],
          'cat_name': cat['cat_name'],
          'path_string': cat['path_string'],
          'slug': cat['slug'],
          'level': cat['level'],
        });
      }

      return grouped.values.toList();
    } catch (e) {
      print('StorefrontService.getStorefrontsInheritingCategory error: $e');
      return [];
    }
  }

  /// Fetch all active members of a storefront with their profile data.
  static Future<List<Map<String, dynamic>>> getStorefrontMembers(
    String storefrontUuid,
  ) async {
    try {
      final membersRes = await _db
          .from('storefront_members')
          .select('uuid, user_uuid, role_key, is_active, created_at, invited_by')
          .eq('storefront_uuid', storefrontUuid);
      final members = List<Map<String, dynamic>>.from(membersRes);
      if (members.isEmpty) return [];

      final userUuids = members
          .map((m) => m['user_uuid'] as String?)
          .whereType<String>()
          .toList();

      final profilesRes = await _db
          .from('profiles')
          .select('uuid, name, surname, login_name, pfp_url')
          .inFilter('uuid', userUuids);

      final profileMap = <String, Map<String, dynamic>>{
        for (final p in List<Map<String, dynamic>>.from(profilesRes))
          p['uuid'] as String: p,
      };

      return members.map((m) {
        final profile = profileMap[m['user_uuid'] as String?];
        return {...m, 'profile': profile};
      }).toList();
    } catch (e) {
      print('StorefrontService.getStorefrontMembers error: $e');
      return [];
    }
  }

  /// Fetch member count for a storefront.
  static Future<int> getStorefrontMemberCount(String storefrontUuid) async {
    try {
      final response = await _db
          .from('storefront_members')
          .select('uuid')
          .eq('storefront_uuid', storefrontUuid)
          .eq('is_active', true);
      return List.from(response).length;
    } catch (e) {
      return 0;
    }
  }
}
