import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shopperman_mobile/admin/admin_profile.dart';
import 'package:shopperman_mobile/services/brand_service.dart';
import 'package:shopperman_mobile/services/category_service.dart';
import 'package:shopperman_mobile/services/entity_relations.dart';


void showAddBrandDialog(BuildContext context, mounted, _brandNameController, _brandSlugController, _brandLogoUrlController, _brandWebsiteController) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Брэнд нэмэх'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _brandNameController,
                decoration: const InputDecoration(
                  labelText: 'Брэндийн нэр *',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _brandSlugController,
                decoration: const InputDecoration(
                  labelText: 'Slug',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _brandLogoUrlController,
                decoration: const InputDecoration(
                  labelText: 'Лого URL',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _brandWebsiteController,
                decoration: const InputDecoration(
                  labelText: 'Вэбсайт',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              _brandNameController.clear();
              _brandSlugController.clear();
              _brandLogoUrlController.clear();
              _brandWebsiteController.clear();
              Navigator.pop(context);
            },
            child: const Text('Болих'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (_brandNameController.text.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Брэндийн нэр заавал бөглөнө үү')),
                );
                return;
              }

              final result = await BrandService.addBrand(
                brandName: _brandNameController.text,
                slug: _brandSlugController.text.isEmpty ? null : _brandSlugController.text,
                logoUrl: _brandLogoUrlController.text.isEmpty ? null : _brandLogoUrlController.text,
                brandWebsite: _brandWebsiteController.text.isEmpty ? null : _brandWebsiteController.text,
              );

              if (result != null && mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Брэнд амжилттай нэмэгдлээ')),
                );
                _brandNameController.clear();
                _brandSlugController.clear();
                _brandLogoUrlController.clear();
                _brandWebsiteController.clear();
                Navigator.pop(context);
              } else if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Алдаа гарлаа')),
                );
              }
            },
            child: const Text('Нэмэх'),
          ),
        ],
      ),
    );
  }

  void showEditBrandDialog(BuildContext context, bool mounted, TextEditingController _brandNameController, TextEditingController _brandSlugController, TextEditingController _brandLogoUrlController, TextEditingController _brandWebsiteController, _selectedBrand) async {
    // Fetch brands list
    final brandsList = await BrandService.getBrands();
    if (!mounted) return;

    if (brandsList.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Брэнд байхгүй байна')),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Брэнд засах'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<Map<String, dynamic>>(
                  decoration: const InputDecoration(
                    labelText: 'Брэнд сонгох *',
                    border: OutlineInputBorder(),
                  ),
                  items: brandsList.map((brand) {
                    return DropdownMenuItem<Map<String, dynamic>>(
                      value: brand,
                      child: Text(brand['brand_name'] ?? 'Нэр байхгүй'),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setState(() {
                      _selectedBrand = value;
                      // Pre-fill form with selected brand data
                      if (_selectedBrand != null) {
                        _brandNameController.text = _selectedBrand!['brand_name'] ?? '';
                        _brandSlugController.text = _selectedBrand!['slug'] ?? '';
                        _brandLogoUrlController.text = _selectedBrand!['logo_url'] ?? '';
                        _brandWebsiteController.text = _selectedBrand!['brand_website'] ?? '';
                      }
                    });
                  },
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _brandNameController,
                  decoration: const InputDecoration(
                    labelText: 'Брэндийн нэр *',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _brandSlugController,
                  decoration: const InputDecoration(
                    labelText: 'Slug',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _brandLogoUrlController,
                  decoration: const InputDecoration(
                    labelText: 'Лого URL',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _brandWebsiteController,
                  decoration: const InputDecoration(
                    labelText: 'Вэбсайт',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                _brandNameController.clear();
                _brandSlugController.clear();
                _brandLogoUrlController.clear();
                _brandWebsiteController.clear();
                _selectedBrand = null;
                Navigator.pop(context);
              },
              child: const Text('Болих'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (_selectedBrand == null || _brandNameController.text.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Брэнд сонгох болон нэр заавал бөглөнө үү')),
                  );
                  return;
                }

                final result = await BrandService.updateBrand(
                  uuid: _selectedBrand!['uuid'],
                  brandName: _brandNameController.text,
                  slug: _brandSlugController.text.isEmpty ? null : _brandSlugController.text,
                  logoUrl: _brandLogoUrlController.text.isEmpty ? null : _brandLogoUrlController.text,
                  brandWebsite: _brandWebsiteController.text.isEmpty ? null : _brandWebsiteController.text,
                );

                if (result && mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Брэнд амжилттай засагдлаа')),
                  );
                  _brandNameController.clear();
                  _brandSlugController.clear();
                  _brandLogoUrlController.clear();
                  _brandWebsiteController.clear();
                  _selectedBrand = null;
                  Navigator.pop(context);
                } else if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Алдаа гарлаа')),
                  );
                }
              },
              child: const Text('Засах'),
            ),
          ],
        ),
      ),
    );
  }

  void showDeleteBrandDialog(BuildContext context, bool mounted, selectedBrand) async {
    // Fetch brands list
    final brandsList = await BrandService.getBrands();
    if (!mounted) return;

    if (brandsList.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Брэнд байхгүй байна')),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Брэнд устгах'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<Map<String, dynamic>>(
                  decoration: const InputDecoration(
                    labelText: 'Брэнд сонгох *',
                    border: OutlineInputBorder(),
                  ),
                  items: brandsList.map((brand) {
                    return DropdownMenuItem<Map<String, dynamic>>(
                      value: brand,
                      child: Text(brand['brand_name'] ?? 'Нэр байхгүй'),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setState(() {
                      selectedBrand = value;
                    });
                  },
                ),
                if (selectedBrand != null) ...[
                  const SizedBox(height: 16),
                  Text('Та "${selectedBrand!['brand_name']}" брэндийг устгахдаа итгэлтэй байна уу?'),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                selectedBrand = null;
                Navigator.pop(context);
              },
              child: const Text('Болих'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (selectedBrand == null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Брэнд сонгоно уу')),
                  );
                  return;
                }

                final result = await BrandService.deleteBrand(selectedBrand!['uuid']);

                if (result && mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Брэнд амжилттай устгагдлаа')),
                  );
                  selectedBrand = null;
                  Navigator.pop(context);
                } else if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Алдаа гарлаа')),
                  );
                }
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              child: const Text('Устгах'),
            ),
          ],
        ),
      ),
    );
  }

  void showAddCategoryDialog(BuildContext context, bool mounted, TextEditingController categoryNameController, TextEditingController categorySlugController, TextEditingController categoryIconUrlController) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Ангилал нэмэх'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: categoryNameController,
                decoration: const InputDecoration(
                  labelText: 'Ангиллын нэр *',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: categorySlugController,
                decoration: const InputDecoration(
                  labelText: 'Slug',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: categoryIconUrlController,
                decoration: const InputDecoration(
                  labelText: 'Икон URL',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              categoryNameController.clear();
              categorySlugController.clear();
              categoryIconUrlController.clear();
              Navigator.pop(context);
            },
            child: const Text('Болих'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (categoryNameController.text.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Ангиллын нэр заавал бөглөнө үү')),
                );
                return;
              }

              final result = await CategoryService.addCategory(
                catName: categoryNameController.text,
                slug: categorySlugController.text.isEmpty ? null : categorySlugController.text,
                iconUrl: categoryIconUrlController.text.isEmpty ? null : categoryIconUrlController.text,
              );

              if (result != null && mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Ангилал амжилттай нэмэгдлээ')),
                );
                categoryNameController.clear();
                categorySlugController.clear();
                categoryIconUrlController.clear();
                Navigator.pop(context);
              } else if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Алдаа гарлаа')),
                );
              }
            },
            child: const Text('Нэмэх'),
          ),
        ],
      ),
    );
  }

  void showEditCategoryDialog(BuildContext context, bool mounted, TextEditingController categoryNameController, TextEditingController categorySlugController, TextEditingController categoryIconUrlController, selectedCategory) async {
    // Fetch categories list
    final categoriesList = await CategoryService.getCategories();
    if (!mounted) return;

    if (categoriesList.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ангилал байхгүй байна')),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Ангилал засах'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<Map<String, dynamic>>(
                  decoration: const InputDecoration(
                    labelText: 'Ангилал сонгох *',
                    border: OutlineInputBorder(),
                  ),
                  items: categoriesList.map((category) {
                    return DropdownMenuItem<Map<String, dynamic>>(
                      value: category,
                      child: Text(category['cat_name'] ?? 'Нэр байхгүй'),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setState(() {
                      selectedCategory = value;
                      // Pre-fill form with selected category data
                      if (selectedCategory != null) {
                        categoryNameController.text = selectedCategory!['cat_name'] ?? '';
                        categorySlugController.text = selectedCategory!['slug'] ?? '';
                        categoryIconUrlController.text = selectedCategory!['icon_url'] ?? '';
                      }
                    });
                  },
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: categoryNameController,
                  decoration: const InputDecoration(
                    labelText: 'Ангиллын нэр *',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: categorySlugController,
                  decoration: const InputDecoration(
                    labelText: 'Slug',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: categoryIconUrlController,
                  decoration: const InputDecoration(
                    labelText: 'Икон URL',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                categoryNameController.clear();
                categorySlugController.clear();
                categoryIconUrlController.clear();
                selectedCategory = null;
                Navigator.pop(context);
              },
              child: const Text('Болих'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (selectedCategory == null || categoryNameController.text.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Ангилал сонгох болон нэр заавал бөглөнө үү')),
                  );
                  return;
                }

                final result = await CategoryService.updateCategory(
                  uuid: selectedCategory!['uuid'],
                  catName: categoryNameController.text,
                  slug: categorySlugController.text.isEmpty ? null : categorySlugController.text,
                  iconUrl: categoryIconUrlController.text.isEmpty ? null : categoryIconUrlController.text,
                );

                if (result && mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Ангилал амжилттай засагдлаа')),
                  );
                  categoryNameController.clear();
                  categorySlugController.clear();
                  categoryIconUrlController.clear();
                  selectedCategory = null;
                  Navigator.pop(context);
                } else if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Алдаа гарлаа')),
                  );
                }
              },
              child: const Text('Засах'),
            ),
          ],
        ),
      ),
    );
  }

  void showDeleteCategoryDialog(BuildContext context, bool mounted, selectedCategory) async {
    // Fetch categories list
    final categoriesList = await CategoryService.getCategories();
    if (!mounted) return;

    if (categoriesList.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ангилал байхгүй байна')),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Ангилал устгах'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<Map<String, dynamic>>(
                  decoration: const InputDecoration(
                    labelText: 'Ангилал сонгох *',
                    border: OutlineInputBorder(),
                  ),
                  items: categoriesList.map((category) {
                    return DropdownMenuItem<Map<String, dynamic>>(
                      value: category,
                      child: Text(category['cat_name'] ?? 'Нэр байхгүй'),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setState(() {
                      selectedCategory = value;
                    });
                  },
                ),
                if (selectedCategory != null) ...[
                  const SizedBox(height: 16),
                  Text('Та "${selectedCategory!['cat_name']}" ангиллыг устгахдаа итгэлтэй байна уу?'),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                selectedCategory = null;
                Navigator.pop(context);
              },
              child: const Text('Болих'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (selectedCategory == null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Ангилал сонгоно уу')),
                  );
                  return;
                }

                final result = await CategoryService.deleteCategory(selectedCategory!['uuid']);

                if (result && mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Ангилал амжилттай устгагдлаа')),
                  );
                  selectedCategory = null;
                  Navigator.pop(context);
                } else if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Алдаа гарлаа')),
                  );
                }
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              child: const Text('Устгах'),
            ),
          ],
        ),
      ),
    );
  }