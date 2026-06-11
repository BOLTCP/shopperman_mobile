import 'package:supabase_flutter/supabase_flutter.dart';

class BrandService {
  static Future<Map<String, dynamic>?> addBrand({
    required String brandName,
    String? slug,
    String? logoUrl,
    String? brandWebsite,
  }) async {
    try {
      final response = await Supabase.instance.client
          .from('brands')
          .insert({
            'brand_name': brandName,
            'slug': slug,
            'logo_url': logoUrl,
            'brand_website': brandWebsite,
          })
          .select()
          .single();

      return response;
    } catch (e) {
      print('Error adding brand: $e');
      return null;
    }
  }

  static Future<List<Map<String, dynamic>>> searchBrands(String query) async {
    try {
      if (query.isEmpty) {
        return await getBrands();
      }
      
      final response = await Supabase.instance.client
          .from('brands')
          .select()
          .ilike('brand_name', '$query%')
          .order('brand_name', ascending: true);
      return response;
    } catch (e) {
      print('Error searching brands: $e');
      return [];
    }
  }

  static Future<List<Map<String, dynamic>>> getBrands([String? query]) async {
    try {

      var queryBuilder = Supabase.instance.client
          .from('brands')
          .select();
      
      if (query != null && query.isNotEmpty) {
        queryBuilder = queryBuilder.ilike('brand_name', '%$query%');
      }
      
      final response = await queryBuilder
          .order('created_at', ascending: false);
      print(response);
      return response;
    } catch (e) {
      print('Error fetching brands: $e');
      return [];
    }
  }

  static Future<List<Map<String, dynamic>>> getBrandsCats(String uuid) async {
    try {
      final response = await Supabase.instance.client
          .from('brand_categories')
          .select('*, categories(cat_name, slug, path_string)')
          .eq('brand_id', uuid)
          .order('created_at', ascending: false);

      return response;
    } catch (e) {
      print('Error fetching brands: $e');
      return [];
    }
  }

  static Future<bool> deleteBrand(String uuid) async {
    try {
      await Supabase.instance.client
          .from('brands')
          .delete()
          .eq('uuid', uuid);

      return true;
    } catch (e) {
      print('Error deleting brand: $e');
      return false;
    }
  }

  static Future<bool> updateBrand({
    required String uuid,
    String? brandName,
    String? slug,
    String? logoUrl,
    String? brandWebsite,
    bool? isFeatured,
    Map<String, dynamic>? metadata,
  }) async {
    try {
      final updateData = <String, dynamic>{};
      
      if (brandName != null) updateData['brand_name'] = brandName;
      if (slug != null) updateData['slug'] = slug;
      if (logoUrl != null) updateData['logo_url'] = logoUrl;
      if (brandWebsite != null) updateData['brand_website'] = brandWebsite;
      if (isFeatured != null) updateData['is_featured'] = isFeatured;
      if (metadata != null) updateData['metadata'] = metadata;

      await Supabase.instance.client
          .from('brands')
          .update(updateData)
          .eq('uuid', uuid);

      return true;
    } catch (e) {
      print('Error updating brand: $e');
      return false;
    }
  }
}
