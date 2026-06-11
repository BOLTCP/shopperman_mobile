import 'package:supabase_flutter/supabase_flutter.dart';

class ProductService {
  static const _productSelect = '''
    uuid, name, slug, brand_uuid, category_path,
    base_price, discount_price, currency_text, stock_quantity, sku,
    specs, thumbnail_url, images_url, tags, description,
    created_at, updated_at, created_by_entity_type, created_by_storefront_uuid,
    brands(uuid, brand_name, logo_url, slug), category_path_string
  ''';

  static Future<List<Map<String, dynamic>>> getProductsByCategoryPath(
    String categoryPath,
    String selectedBrand, {
    String? storefrontUuid,
  }) async {
    try {
      if (categoryPath.isEmpty && (storefrontUuid == null || storefrontUuid.isEmpty)) {
        return [];
      }

      if (storefrontUuid != null && storefrontUuid.isNotEmpty) {
        var query = Supabase.instance.client
            .from('products')
            .select(_productSelect)
            .eq('created_by_storefront_uuid', storefrontUuid)
            .eq('created_by_entity_type', 'store_front');
        if (categoryPath.isNotEmpty) {
          query = query.or(
            'category_path_string.eq.$categoryPath,category_path_string.like.${categoryPath}.%',
          );
        }
        return await query.order('created_at', ascending: false);
      }

      if (selectedBrand != '') {
        return await Supabase.instance.client
            .from('products')
            .select(_productSelect)
            .eq('category_path_string', categoryPath)
            .eq('brand_uuid', selectedBrand)
            .order('created_at', ascending: false);
      } else {
        return await Supabase.instance.client
            .from('products')
            .select(_productSelect)
            .eq('category_path_string', categoryPath)
            .order('created_at', ascending: false);
      }
    } catch (e) {
      print('Error fetching products by category path: $e');
      return [];
    }
  }

  static Future<String?> getProductsBrand(String brandUuid) async {
    try {

      if (brandUuid == '') {
        final response = await Supabase.instance.client
            .from('brands')
            .select('log, slugo_url')
            .eq('uuid', brandUuid)
            .maybeSingle();

        return response?['logo_url'] as String?;
      }
      return null;

    } catch (e) {
      print("Error occured while trying to fetch products brand, $e");
      return null;
    }
  }

  static Future<List<Map<String, dynamic>>> getProductsByCategoryPathExact(String categoryPath) async {
    try {
      // Fetch products with exact category path match
      final response = await Supabase.instance.client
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
            created_at,
            updated_at,
            brands(uuid, brand_name, logo_url, slug)
          ''')
          .eq('category_path', categoryPath)
          .order('created_at', ascending: false);

      return response;
    } catch (e) {
      print('Error fetching products by exact category path: $e');
      return [];
    }
  }

  static Future<List<Map<String, dynamic>>> getProductsByCategoryPathWithChildren(String categoryPath) async {
    try {
      // Fetch products where category_path starts with the given path (includes all descendants)
      final response = await Supabase.instance.client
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
            created_at,
            updated_at,
            brands(uuid, brand_name, logo_url, slug)
          ''')
          .filter('category_path', 'cs', categoryPath)
          .order('created_at', ascending: false);

      return response;
    } catch (e) {
      print('Error fetching products by category path with children: $e');
      return [];
    }
  }

  static Future<Map<String, dynamic>?> getProductByUuid(String uuid) async {
    try {
      final response = await Supabase.instance.client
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
            created_at,
            updated_at,
            brands(uuid, brand_name, logo_url, slug)
          ''')
          .eq('uuid', uuid)
          .single();

      return response;
    } catch (e) {
      print('Error fetching product by UUID: $e');
      return null;
    }
  }

  static Future<List<Map<String, dynamic>>> searchProducts(String query) async {
    try {
      if (query.isEmpty) {
        return [];
      }

      final response = await Supabase.instance.client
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
            created_at,
            updated_at,
            brands(uuid, brand_name, logo_url, slug)
          ''')
          .textSearch('search_vector', query, config: 'simple')
          .order('created_at', ascending: false);

      return response;
    } catch (e) {
      print('Error searching products: $e');
      return [];
    }
  }

  static Future<List<Map<String, dynamic>>> searchProductsByTag(String tag) async {
    try {
      if (tag.isEmpty) {
        return [];
      }

      final response = await Supabase.instance.client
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
            brands(uuid, brand_name, logo_url, slug),
            category_path_string
          ''')
          .contains('tags', [tag])
          .order('created_at', ascending: false);
      return response;
    } catch (e) {
      print('Error searching products by tag: $e');
      return [];
    }
  }

  static Future<List<Map<String, dynamic>>> getHomeProducts({
    List<String>? categoryFilters,
    bool? onSaleOnly,
  }) async {
    try {
      var query = Supabase.instance.client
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
            category_path_string,
            created_by_storefront_uuid
          ''');

      if (categoryFilters != null && categoryFilters.isNotEmpty) {
        query = query.inFilter('category_path_string', categoryFilters);
      }

      if (onSaleOnly == true) {
        query = query.not('discount_price', 'is', null);
      }

      final response = await query.order('created_at', ascending: false);
      return response;
    } catch (e) {
      print('Error fetching home products: $e');
      return [];
    }
  }

  static Future<List<Map<String, dynamic>>> addToFavorites({
    required String userUuid,
    required String productUuid,
  }) async {
    try {
      var response = await Supabase.instance.client
          .from('wishlists')
          .insert({
            'user_uuid': userUuid,
            'product_uuid': productUuid,
          })
          .select();
          
      return response;
    } catch (e) {
      print('Error adding to favorites: $e');
      return [];
    }
  }

  static Future<List<Map<String, dynamic>>> getProductOffers(String productUuid, String? currentStorefrontUuid, String categoryPath) async {
    
    String? storeFrontUuid;
    try {
      final storeFrontData = await Supabase.instance.client
        .from('listings')
        .select()
        .eq('product_uuid', productUuid)
        .single();
      storeFrontUuid = storeFrontData['storefront_uuid'];

    } catch (e) {
      print("Error pulling product information: $e");
    }

    if (storeFrontUuid == null) {
      return [];
    }
    
    try {

      List<Map<String, dynamic>> similar = await Supabase.instance.client
        .from('listings')
        .select('*, products(*)')
        .neq('storefront_uuid', storeFrontUuid);

      similar = similar.where((item) => item['products']?['category_path_string']?.contains(categoryPath) == true).toList();

      List<Map<String, dynamic>> similarTruncatedForStoreFronts = similar.toSet().toList();
      
      for (var item in similarTruncatedForStoreFronts) {
        final storeFront = await Supabase.instance.client
          .from('store_front')
          .select('*')
          .eq('uuid', item['storefront_uuid'])
          .single();
        similar = similar.map((it) => {...it, 'store_front': storeFront}).toList();
      }

      return similar;
    } catch (e) {
      print('Error fetching product offers: $e');
      return [];
    }

  }

  /// Voice/text search across selectable fields: name, tags, category, sku.
  /// [field] one of 'all' | 'name' | 'tags' | 'category'.
  static Future<List<Map<String, dynamic>>> searchProductsAdvanced(
    String query, {
    String field = 'all',
  }) async {
    try {
      final q = query.trim();
      if (q.isEmpty) return [];

      const selectCols = '''
        uuid, name, slug, brand_uuid, category_path, base_price, discount_price,
        currency_text, stock_quantity, sku, specs, thumbnail_url, images_url, tags,
        description, created_at, updated_at, category_path_string,
        brands(uuid, brand_name, logo_url, slug)
      ''';

      final base = Supabase.instance.client.from('products').select(selectCols);

      if (field == 'tags') {
        final response = await base.contains('tags', [q]).order('created_at', ascending: false);
        return List<Map<String, dynamic>>.from(response);
      }

      if (field == 'category') {
        final response = await base
            .ilike('category_path_string', '%$q%')
            .order('created_at', ascending: false);
        return List<Map<String, dynamic>>.from(response);
      }

      if (field == 'name') {
        final response = await base
            .ilike('name', '%$q%')
            .order('created_at', ascending: false);
        return List<Map<String, dynamic>>.from(response);
      }

      // 'all' — match name OR sku OR category path; union with tag matches.
      final response = await base
          .or('name.ilike.%$q%,sku.ilike.%$q%,category_path_string.ilike.%$q%')
          .order('created_at', ascending: false);
      final results = List<Map<String, dynamic>>.from(response);

      // merge tag matches (dedupe by uuid)
      final tagResp = await Supabase.instance.client
          .from('products')
          .select(selectCols)
          .contains('tags', [q]);
      final seen = results.map((e) => e['uuid']).toSet();
      for (final r in List<Map<String, dynamic>>.from(tagResp)) {
        if (!seen.contains(r['uuid'])) results.add(r);
      }
      return results;
    } catch (e) {
      print('Error in advanced search: $e');
      return [];
    }
  }

  static Future<Map<String, int>> getBatchStock(List<String> uuids) async {
    if (uuids.isEmpty) return {};
    try {
      final response = await Supabase.instance.client
          .from('products')
          .select('uuid, stock_quantity')
          .inFilter('uuid', uuids);
      final result = <String, int>{};
      for (final row in response) {
        result[row['uuid'] as String] = (row['stock_quantity'] as num?)?.toInt() ?? 0;
      }
      return result;
    } catch (_) {
      return {};
    }
  }

  static Future<int> getProductStock({
    required String productUuid,
  }) async {
    try {
      var response = await Supabase.instance.client
          .from('products')
          .select('stock_quantity')
          .eq('uuid', productUuid)
          .single();
      
      return response['stock_quantity'] as int;
    } catch (e) {
      print('Error getting product stock: $e');
      return 0;
    }
  }

}
