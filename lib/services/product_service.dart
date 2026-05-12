import 'package:supabase_flutter/supabase_flutter.dart';

class ProductService {
  static Future<List<Map<String, dynamic>>> getProductsByCategoryPath(String categoryPath) async {
    try {
      if (categoryPath.isEmpty) {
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
            brands(uuid, brand_name, logo_url),
            category_path_string
          ''')
          .eq('category_path_string', categoryPath)
          .order('created_at', ascending: false);


      return response;
    } catch (e) {
      print('Error fetching products by category path: $e');
      return [];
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
            brands(uuid, brand_name, logo_url)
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
            brands(uuid, brand_name, logo_url)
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
            brands(uuid, brand_name, logo_url)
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
            brands(uuid, brand_name, logo_url)
          ''')
          .textSearch('search_vector', query, config: 'simple')
          .order('created_at', ascending: false);

      return response;
    } catch (e) {
      print('Error searching products: $e');
      return [];
    }
  }
}
