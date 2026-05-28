import 'package:supabase_flutter/supabase_flutter.dart';

class ProductService {
  static Future<List<Map<String, dynamic>>> getProductsByCategoryPath(
    String categoryPath,
    String selectedBrand,
    ) async {
    try {
      if (categoryPath.isEmpty) {
        return [];
      }
      if (selectedBrand != '') {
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
          .eq('category_path_string', categoryPath)
          .eq('brand_uuid', selectedBrand)
          .order('created_at', ascending: false);
          
        return response;
      } else {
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
          .eq('category_path_string', categoryPath)
          .order('created_at', ascending: false);
          
        return response;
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
            brands(uuid, brand_name, logo_url, slug),
            category_path_string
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
