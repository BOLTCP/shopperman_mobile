import 'package:supabase_flutter/supabase_flutter.dart';

class CategoryService {
  static Future<Map<String, dynamic>?> addCategory({
    required String catName,
    String? slug,
    String? path,
    int? level,
    String? iconUrl,
    Map<String, dynamic>? specSchema,
  }) async {
    try {
      final response = await Supabase.instance.client
          .from('categories')
          .insert({
            'cat_name': catName,
            'slug': slug,
            'path': path,
            'level': level,
            'icon_url': iconUrl,
            'spec_schema': specSchema,
          })
          .select()
          .single();

      return response;
    } catch (e) {
      print('Error adding category: $e');
      return null;
    }
  }

  static Future<List<Map<String, dynamic>>> getCategories() async {
    try {
      final response = await Supabase.instance.client
          .from('categories')
          .select('uuid, cat_name, path, icon_url, level, slug')
          .order('created_at', ascending: false);

      return response;
    } catch (e) {
      print('Error fetching categories: $e');
      return [];
    }
  }

  static Future<List<Map<String, dynamic>>> searchCategories(String query) async {
    try {
      if (query.isEmpty) {
        return await getCategories();
      }
      
      final response = await Supabase.instance.client
          .from('categories')
          .select('uuid, cat_name, path, icon_url, level, slug')
          .ilike('cat_name', '$query%')
          .order('cat_name', ascending: true);

      return response;
    } catch (e) {
      print('Error searching categories: $e');
      return [];
    }
  }

  static Future<List<Map<String, dynamic>>> getChildrenByPath(String parentPath) async {
    try {
      final response = await Supabase.instance.client
          .from('categories')
          .select('uuid, cat_name, path, icon_url, level, slug')
          .ilike('path', '$parentPath%')
          .order('cat_name', ascending: true);

      return response;
    } catch (e) {
      print('Error fetching children: $e');
      return [];
    }
  }

  static Future<bool> deleteCategory(String uuid) async {
    try {
      await Supabase.instance.client
          .from('categories')
          .delete()
          .eq('uuid', uuid);

      return true;
    } catch (e) {
      print('Error deleting category: $e');
      return false;
    }
  }

  static Future<bool> updateCategory({
    required String uuid,
    String? catName,
    String? slug,
    String? path,
    int? level,
    String? iconUrl,
    Map<String, dynamic>? specSchema,
  }) async {
    try {
      final updateData = <String, dynamic>{};
      
      if (catName != null) updateData['cat_name'] = catName;
      if (slug != null) updateData['slug'] = slug;
      if (path != null) updateData['path'] = path;
      if (level != null) updateData['level'] = level;
      if (iconUrl != null) updateData['icon_url'] = iconUrl;
      if (specSchema != null) updateData['spec_schema'] = specSchema;

      await Supabase.instance.client
          .from('categories')
          .update(updateData)
          .eq('uuid', uuid);

      return true;
    } catch (e) {
      print('Error updating category: $e');
      return false;
    }
  }

  static Future<List<Map<String, dynamic>>?> generateSlug() async {
    try {
      final response = await Supabase.instance.client
          .from('categories')
          .select('path, level')
          .eq('level', 1);
      return response;
    } catch (e) {
      print('Error generating slug: $e');
      return null;
    }
  }

  static Future<List<Map<String, dynamic>>> fetchSearchData(String query) async {
    
    if (query.isEmpty) {
      return [];
    }
    try {
      final categoryResults = await CategoryService.searchCategories(query);

      return categoryResults ?? [];
    } catch (e) {
      print('Error searching: $e');
      return [];
    }
  }

}
