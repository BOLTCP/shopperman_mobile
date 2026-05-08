import 'package:supabase_flutter/supabase_flutter.dart';

/// Helper class for ltree operations on the client side
class LtreeHelper {
  /// Get the number of levels in an ltree path
  static int nlevel(String path) {
    if (path.isEmpty) return 0;
    return path.split('.').length;
  }

  /// Check if childPath is a descendant of ancestorPath
  static bool isDescendant(String ancestorPath, String descendantPath) {
    if (ancestorPath.isEmpty || descendantPath.isEmpty) return false;
    return descendantPath.startsWith('$ancestorPath.');
  }

  /// Check if childPath is a direct child of parentPath (exactly one level deeper)
  static bool isDirectChild(String parentPath, String childPath) {
    if (parentPath.isEmpty || childPath.isEmpty) return false;
    if (!isDescendant(parentPath, childPath)) return false;
    return nlevel(childPath) == nlevel(parentPath) + 1;
  }

  /// Check if two paths are related (one is ancestor of the other)
  static bool areRelated(String path1, String path2) {
    return isDescendant(path1, path2) || isDescendant(path2, path1);
  }

  /// Get the parent path from a child path (remove last level)
  static String? getParentPath(String childPath) {
    if (childPath.isEmpty) return null;
    final parts = childPath.split('.');
    if (parts.length <= 1) return null;
    return parts.sublist(0, parts.length - 1).join('.');
  }

  /// Get direct children from a list of categories based on parent path
  static List<Map<String, dynamic>> getDirectChildren(
    List<Map<String, dynamic>> allCategories,
    String parentPath,
  ) {
    return allCategories
        .where((cat) {
          final catPath = cat['path']?.toString() ?? cat['slug']?.toString() ?? cat['uuid']?.toString();
          if (catPath == null || catPath.isEmpty) return false;
          return isDirectChild(parentPath, catPath);
        })
        .toList();
  }
}

class EntityRelationsService {
  /// Initialize path for a category if it's null
  /// This is useful for existing categories created before the ltree implementation
  static Future<bool> initializeCategoryPath(String categoryId) async {
    try {
      final category = await Supabase.instance.client
          .from('categories')
          .select('uuid, slug, path')
          .eq('uuid', categoryId)
          .single();

      if (category['path'] != null && category['path'].toString().isNotEmpty) {
        return true; // Already has a path
      }

      final newPath = category['slug']?.toString() ?? category['uuid'].toString();

      await Supabase.instance.client
          .from('categories')
          .update({'path': newPath})
          .eq('uuid', categoryId);

      print('Initialized path for category $categoryId: $newPath');
      return true;
    } catch (e) {
      print('Error initializing category path: $e');
      return false;
    }
  }

  /// Add a brand to category relation
  static Future<Map<String, dynamic>?> addBrandToCategory({
    required String brandId,
    required String categoryId,
  }) async {
    try {
      final response = await Supabase.instance.client
          .from('brand_categories')
          .insert({
            'brand_id': brandId,
            'category_id': categoryId,
          })
          .select()
          .single();

      return response;
    } catch (e) {
      print('Error adding brand to category: $e');
      return null;
    }
  }

  /// Add a category to brand relation (same table, just reversed logic)
  static Future<Map<String, dynamic>?> addCategoryToBrand({
    required String categoryId,
    required String brandId,
  }) async {
    try {
      final response = await Supabase.instance.client
          .from('brand_categories')
          .insert({
            'brand_id': brandId,
            'category_id': categoryId,
          })
          .select()
          .single();

      return response;
    } catch (e) {
      print('Error adding category to brand: $e');
      return null;
    }
  }

  /// Add a category to category relation (parent-child, self-referential)
  /// Returns null if validation fails, otherwise returns the updated category
  static Future<Map<String, dynamic>?> addCategoryToCategory({
    required String parentId,
    required String childId,
  }) async {
    try {
      // Check for self-reference
      if (parentId == childId) {
        print('Error: Cannot set category as its own parent');
        return null;
      }

      // Get parent category to build ltree path
      final parent = await Supabase.instance.client
          .from('categories')
          .select('uuid, slug, path')
          .eq('uuid', parentId)
          .single();

      print('Parent category: $parent');

      // Initialize parent path if null
      if (parent['path'] == null || parent['path'].toString().isEmpty) {
        await initializeCategoryPath(parentId);
        // Reload parent to get the initialized path
        final updatedParent = await Supabase.instance.client
            .from('categories')
            .select('uuid, slug, path')
            .eq('uuid', parentId)
            .single();
        parent['path'] = updatedParent['path'];
      }

      // Get child category to get its slug
      final child = await Supabase.instance.client
          .from('categories')
          .select('uuid, slug, path')
          .eq('uuid', childId)
          .single();

      print('Child category: $child');


      // Check for duplicate relation (child already has this parent)
      final exists = await checkCategoryCategoryRelation(
        parentId: parentId,
        childId: childId,
      );
      if (exists) {
        print('Error: Relation already exists');
        return null;
      }

      // Check for circular reference
      final hasLoop = await checkCategoryLoop(
        parentId: parentId,
        childId: childId,
      );
      if (hasLoop != null) {
        print('Error: Circular reference detected: $hasLoop');
        return null;
      }

      // Build ltree path: parent_path.child_slug (or use uuid if slug is null)
      final parentPath = parent['path']?.toString() ?? parent['slug']?.toString() ?? parent['uuid'].toString();
      final childLabel = child['slug']?.toString() ?? child['uuid'].toString();
      final newPath = '$parentPath.$childLabel';

      print('Building path - parentPath: $parentPath, childLabel: $childLabel, newPath: $newPath');

      // Update child's path
      final response = await Supabase.instance.client
          .from('categories')
          .update({'path': newPath})
          .eq('uuid', childId)
          .select()
          .single();

      print('Update response: $response');

      return response;
    } catch (e) {
      print('Error adding category to category: $e');
      return null;
    }
  }

  /// Check if a brand-category relation already exists
  static Future<bool> checkBrandCategoryRelation({
    required String brandId,
    required String categoryId,
  }) async {
    try {
      final response = await Supabase.instance.client
          .from('brand_categories')
          .select()
          .eq('brand_id', brandId)
          .eq('category_id', categoryId)
          .maybeSingle();

      return response != null;
    } catch (e) {
      print('Error checking brand-category relation: $e');
      return false;
    }
  }

  /// Check if a category-category relation already exists
  static Future<bool> checkCategoryCategoryRelation({
    required String parentId,
    required String childId,
  }) async {
    try {
      // Get parent and child categories
      final parent = await Supabase.instance.client
          .from('categories')
          .select('uuid, slug, path')
          .eq('uuid', parentId)
          .single();

      final child = await Supabase.instance.client
          .from('categories')
          .select('uuid, slug, path')
          .eq('uuid', childId)
          .single();

      final parentPath = parent['path']?.toString() ?? parent['slug']?.toString() ?? parent['uuid'].toString();
      final childPath = child['path']?.toString() ?? child['slug']?.toString() ?? child['uuid'].toString();

      // Check if child is a direct descendant of parent using client-side ltree logic
      return LtreeHelper.isDirectChild(parentPath, childPath);
    } catch (e) {
      print('Error checking category-category relation: $e');
      return false;
    }
  }

  /// Check for looping relations in category hierarchy
  /// Returns 'l' if loop detected, 'd' if duplicate, 'ae' if already exists, null if safe
  static Future<String?> checkCategoryLoop({
    required String parentId,
    required String childId,
  }) async {
    try {
      // Check if parent is the same as child (self-reference)
      if (parentId == childId) {
        return 'l'; // loop
      }

      // Get parent and child categories
      final parent = await Supabase.instance.client
          .from('categories')
          .select('uuid, slug, path')
          .eq('uuid', parentId)
          .single();

      final child = await Supabase.instance.client
          .from('categories')
          .select('uuid, slug, path')
          .eq('uuid', childId)
          .single();

      final parentPath = parent['path']?.toString() ?? parent['slug']?.toString() ?? parent['uuid'].toString();
      final childPath = child['path']?.toString() ?? child['slug']?.toString() ?? child['uuid'].toString();

      // Check if parent is already a descendant of child (would create loop)
      // This means parent is somewhere in child's hierarchy
      if (LtreeHelper.isDescendant(childPath, parentPath)) {
        return 'l'; // loop - parent is already descendant of child
      }

      // Check if they're already in the same hierarchy
      if (LtreeHelper.areRelated(parentPath, childPath)) {
        return 'ae'; // already exists in hierarchy
      }

      return null; // safe to add
    } catch (e) {
      print('Error checking category loop: $e');
      return null;
    }
  }

  /// Get all connections for an entity (brands and categories related to it)
  static Future<List<Map<String, dynamic>>> getEntityConnections({
    required String entityUuid,
    required bool isBrand,
  }) async {
    try {
      List<Map<String, dynamic>> connections = [];

      if (isBrand) {
        // Get categories related to this brand
        final brandCategories = await Supabase.instance.client
            .from('brand_categories')
            .select('*, categories(*)')
            .eq('brand_id', entityUuid);

        for (var bc in brandCategories) {
          if (bc['categories'] != null) {
            connections.add({
              ...bc['categories'],
              'relation_type': 'brand_category',
            });
          }
        }
      } else {
        // Get brands related to this category
        final categoryBrands = await Supabase.instance.client
            .from('brand_categories')
            .select('*, brands(*)')
            .eq('category_id', entityUuid);

        for (var cb in categoryBrands) {
          if (cb['brands'] != null) {
            connections.add({
              ...cb['brands'],
              'relation_type': 'category_brand',
            });
          }
        }

        // Get parent category using ltree path
        final category = await Supabase.instance.client
            .from('categories')
            .select('uuid, slug, path')
            .eq('uuid', entityUuid)
            .single();

        final categoryPath = category['path']?.toString() ?? category['slug']?.toString() ?? category['uuid'].toString();

        if (category['path'] != null && category['path'].toString().isNotEmpty) {
          final parentPath = LtreeHelper.getParentPath(category['path'].toString());

          if (parentPath != null) {
            final parentCategory = await Supabase.instance.client
                .from('categories')
                .select('*')
                .eq('path', parentPath)
                .maybeSingle();

            if (parentCategory != null) {
              connections.add({
                ...parentCategory,
                'relation_type': 'parent',
              });
            }
          }
        }

        // Get child categories using ltree path
        // Fetch all categories and filter client-side
        final allCategories = await Supabase.instance.client
            .from('categories')
            .select('*');

        final childCategories = LtreeHelper.getDirectChildren(allCategories, categoryPath);

        for (var child in childCategories) {
          connections.add({
            ...child,
            'relation_type': 'child',
          });
        }
      }

      return connections;
    } catch (e) {
      print('Error fetching entity connections: $e');
      return [];
    }
  }

  /// Get all categories for a brand
  static Future<List<Map<String, dynamic>>> getCategoriesForBrand(String brandId) async {
    try {
      final response = await Supabase.instance.client
          .from('brand_categories')
          .select('category_id, categories(cat_name, slug)')
          .eq('brand_id', brandId);

      return response;
    } catch (e) {
      print('Error fetching categories for brand: $e');
      return [];
    }
  }

  /// Get all brands for a category
  static Future<List<Map<String, dynamic>>> getBrandsForCategory(String categoryId) async {
    try {
      final response = await Supabase.instance.client
          .from('brand_categories')
          .select('brand_id, brands(brand_name, slug, logo_url)')
          .eq('category_id', categoryId);

      return response;
    } catch (e) {
      print('Error fetching brands for category: $e');
      return [];
    }
  }

  /// Get child categories for a parent category
  static Future<List<Map<String, dynamic>>> getChildCategories(String parentId) async {
    try {
      // Get parent category to get its path
      final parent = await Supabase.instance.client
          .from('categories')
          .select('uuid, slug, path')
          .eq('uuid', parentId)
          .single();

      final parentPath = parent['path']?.toString() ?? parent['slug']?.toString() ?? parent['uuid'].toString();

      // Fetch all categories and filter client-side for direct children
      final allCategories = await Supabase.instance.client
          .from('categories')
          .select('*')
          .order('cat_name', ascending: true);

      return LtreeHelper.getDirectChildren(allCategories, parentPath);
    } catch (e) {
      print('Error fetching child categories: $e');
      return [];
    }
  }

  /// Delete a brand-category relation
  static Future<bool> deleteBrandCategoryRelation({
    required String brandId,
    required String categoryId,
  }) async {
    try {
      await Supabase.instance.client
          .from('brand_categories')
          .delete()
          .eq('brand_id', brandId)
          .eq('category_id', categoryId);

      return true;
    } catch (e) {
      print('Error deleting brand-category relation: $e');
      return false;
    }
  }

  /// Remove parent from a category (for category-category relations)
  static Future<bool> removeCategoryParent(String categoryId) async {
    try {
      // Get category to get its slug/uuid
      final category = await Supabase.instance.client
          .from('categories')
          .select('uuid, slug')
          .eq('uuid', categoryId)
          .single();


      // Reset path to just the category's own identifier (slug or uuid)
      final newPath = category['slug']?.toString() ?? category['uuid'].toString();

      await Supabase.instance.client
          .from('categories')
          .update({'path': newPath})
          .eq('uuid', categoryId);

      return true;
    } catch (e) {
      print('Error removing category parent: $e');
      return false;
    }
  }
}
