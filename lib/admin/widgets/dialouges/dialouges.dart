import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:shopperman_mobile/services/brand_service.dart';
import 'package:shopperman_mobile/services/category_service.dart';

Future<Map<String, dynamic>?> _showSpecSchemaDialog(BuildContext context, Map<String, dynamic>? existingSchema) async {
  final TextEditingController schemaController = TextEditingController(
    text: existingSchema != null ? const JsonEncoder.withIndent('  ').convert(existingSchema) : '{}',
  );

  return showDialog<Map<String, dynamic>>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Spec Schema (JSONB)'),
      content: SizedBox(
        width: double.maxFinite,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Enter JSON schema (max 2 levels, keys can go 5 deep):',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: schemaController,
              maxLines: 10,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                hintText: '{"key": "value"}',
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Болих'),
        ),
        ElevatedButton(
          onPressed: () {
            try {
              final schema = jsonDecode(schemaController.text);
              if (schema is Map<String, dynamic>) {
                Navigator.pop(context, schema);
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('JSON must be an object')),
                );
              }
            } catch (e) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Invalid JSON: $e')),
              );
            }
          },
          child: const Text('Хадгалах'),
        ),
      ],
    ),
  );
}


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

    // Initialize search variables
    TextEditingController categorySearchController = TextEditingController();
    List<Map<String, dynamic>> categorySearchResults = [];
    bool isBrandSearching = false;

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
                const SizedBox(height: 16),
                TextField(
                  controller: categorySearchController,
                  decoration: const InputDecoration(
                    labelText: 'Холболт хийх ангилал хайх',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.search),
                  ),
                  onChanged: (value) async {
                    if (value.trim().isEmpty) {
                      setState(() {
                        categorySearchResults = [];
                        isBrandSearching = false;
                      });
                      return;
                    }
                    setState(() {
                      isBrandSearching = true; // Show loading/searching state immediately
                    });
                    final results = await CategoryService.searchCategories(value);
                    setState(() {
                      categorySearchResults = results;
                      // Keep isBrandSearching true if there's search text, even if results are empty
                      isBrandSearching = value.trim().isNotEmpty;
                    });
                  },
                ),
                if (isBrandSearching)
                  Container(
                    height: 200,
                    width: 200,
                    margin: const EdgeInsets.only(top: 8),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: categorySearchResults.isEmpty 
                    ? const Center(
                        child: Text(
                          'Хайлтын үр дүн олдсонгүй',
                          style: TextStyle(color: Colors.grey),
                        ),
                      )
                    : ListView.builder(
                      itemCount: categorySearchResults.length,
                      itemBuilder: (context, index) {
                        final category = categorySearchResults[index];
                        return Card(
                          elevation: 2,
                          margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                          child: InkWell(
                            onTap: () {
                              setState(() {
                                print(category);
                                categorySearchController.text = category['cat_name'] ?? '';
                                isBrandSearching = false;
                                categorySearchResults.clear();
                              });
                            },
                            child: Padding(
                              padding: const EdgeInsets.all(8),
                              child: Row(
                                children: [
                                  category['icon_url'] != null
                                      ? ClipOval(
                                          child: Image.network(
                                            category['icon_url'],
                                            width: 24,
                                            height: 24,
                                            fit: BoxFit.cover,
                                            errorBuilder: (context, error, stackTrace) {
                                              return const Icon(Icons.business, size: 24);
                                            },
                                          ),
                                        )
                                      : const Icon(Icons.business, size: 24),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Text(
                                          category['cat_name'] ?? '',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.bold,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        Text(
                                          category['path'] ?? '',
                                          style: const TextStyle(fontSize: 10),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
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
    final List<bool> selectedCategoryOptions = <bool>[false, true];
    final TextEditingController levelController = TextEditingController();
    final TextEditingController childSlugController = TextEditingController();
    final TextEditingController specSchemaController = TextEditingController();
      showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) {
          List<Widget> categoryOptions = <Widget>[Text('Үндсэн'), Text('Нэмэлт')];
          return AlertDialog(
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
              Row(
                children: [
                  ToggleButtons(
                    direction: Axis.horizontal,
                    onPressed: (int index) {
                      setState(() {
                        for (int i = 0; i < selectedCategoryOptions.length; i++) {
                          selectedCategoryOptions[i] = i == index;
                        }
                      });
                    },
                    isSelected: selectedCategoryOptions,
                    children: categoryOptions,
                  ),
                  selectedCategoryOptions[0] != true ?
                  ElevatedButton(
                    onPressed: () async {
                      if(selectedCategoryOptions[0] == true) {
                        // TODO: Implement slug generation for main category
                      } else if (selectedCategoryOptions[1] == true) {
                        final slug = await _showSlugGenerationDialog(context);
                        categorySlugController.text = slug['slug'] ?? '';
                        levelController.text = slug['level'] ?? '1';
                        childSlugController.text = slug['childSlug'] ?? '';
                      }
                    },
                    child: const Text('Slug үүсгэх'),
                  ) : const SizedBox(),
                  
                ],
              ),
              const SizedBox(height: 16),
              TextField(
                controller: categorySlugController,
                decoration: const InputDecoration(
                  labelText: 'Slug',
                  border: OutlineInputBorder(),
                ),
                readOnly: selectedCategoryOptions[0] ? false : true,
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                child: const Text('Spec Schema засах'),
                onPressed: () async {
                  Map<String, dynamic>? currentSchema;
                  if (specSchemaController.text.isNotEmpty) {
                    try {
                      currentSchema = jsonDecode(specSchemaController.text);
                    } catch (e) {
                      currentSchema = null;
                    }
                  }
                  final result = await _showSpecSchemaDialog(context, currentSchema);
                  if (result != null) {
                    setState(() {
                      specSchemaController.text = const JsonEncoder.withIndent('  ').convert(result);
                    });
                  }
                }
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
              specSchemaController.clear();
              Navigator.pop(context);
            },
            child: const Text('Болих'),
          ),
          ElevatedButton(
            onPressed: () async {
              Map<String, dynamic>? specSchema;
              if (specSchemaController.text.isNotEmpty) {
                try {
                  specSchema = jsonDecode(specSchemaController.text);
                } catch (e) {
                  specSchema = null;
                }
              }
              
              final result = await CategoryService.addCategory(
                  catName: categoryNameController.text,
                  slug: childSlugController.text.isEmpty ? categorySlugController.text : childSlugController.text,
                  path: categorySlugController.text.isEmpty ? null : categorySlugController.text,
                  pathString: selectedCategoryOptions[0] == true ? categorySlugController.text : categorySlugController.text,
                  level: int.tryParse(levelController.text),
                  specSchema: specSchema,
                  iconUrl: categoryIconUrlController.text.isEmpty ? null : categoryIconUrlController.text,
                );

                if (result != null && mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Ангилал амжилттай нэмэгдлээ')),
                  );
                  categoryNameController.clear();
                  categorySlugController.clear();
                  categoryIconUrlController.clear();
                  specSchemaController.clear();
                  Navigator.pop(context);
                } else if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Алдаа гарлаа')),
                  );
                }

              if (categoryNameController.text.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Ангиллын нэр заавал бөглөнө үү')),
                );
                return;
              }
            },
            child: const Text('Нэмэх'),
          ),
        ],
          );
        },
      ),
    );
  }

  void showEditCategoryDialog(BuildContext context, bool mounted, TextEditingController categoryNameController, TextEditingController categorySlugController, TextEditingController categoryIconUrlController, selectedCategory) async {
    final List<bool> selectedCategoryOptions = <bool>[false, true];
    TextEditingController levelController = TextEditingController();
    TextEditingController childSlugController = TextEditingController();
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
        builder: (context, setState) {
          List<Widget> categoryOptions = <Widget>[Text('Үндсэн болгох'), Text('Нэмэлт болгох')];
          return AlertDialog(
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
                Row(
                  children: [
                    ToggleButtons(
                      direction: Axis.horizontal,
                      onPressed: (int index) {
                        setState(() {
                          for (int i = 0; i < selectedCategoryOptions.length; i++) {
                            selectedCategoryOptions[i] = i == index;
                          }
                        });
                      },
                      isSelected: selectedCategoryOptions,
                      children: categoryOptions,
                    ),
                    selectedCategoryOptions[0] != true ?
                    ElevatedButton(
                      onPressed: () async {
                        if(selectedCategoryOptions[0] == true) {
                          // TODO: Implement slug generation for main category
                        } else if (selectedCategoryOptions[1] == true) {
                          final slug = await _showSlugGenerationDialog(context);
                          categorySlugController.text = slug['slug'] ?? '';
                          levelController.text = slug['level'] ?? '1';
                          childSlugController.text = slug['childSlug'] ?? '';
                        }
                      },
                      child: const Text('Slug үүсгэх'),
                    ) : const SizedBox(),
                      
                  ],
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: categorySlugController,
                  decoration: const InputDecoration(
                    labelText: 'Slug',
                    border: OutlineInputBorder(),
                  ),
                  readOnly: selectedCategoryOptions[0] ? false : true,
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
                  slug: childSlugController.text.isEmpty ? null : childSlugController.text,
                  path: categorySlugController.text.isEmpty ? null : categorySlugController.text,
                  pathString: categorySlugController.text,
                  level: int.tryParse(levelController.text),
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
        );
      },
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

                final result = await CategoryService.deleteCategory(
                  selectedCategory!['uuid'],
                  selectedCategory!['path_string'],
                  selectedCategory!['level'],
                );

                if (result && mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Ангилал амжилттай устгагдлаа')),
                  );
                  selectedCategory = null;
                  Navigator.pop(context);
                } else if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Алдаа гарлаа, ангилалд дэд ангилал байна.')),
                  );
                  selectedCategory = null;
                  Navigator.pop(context);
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

  Future<Map<String, String>> _showSlugGenerationDialog(BuildContext context) async {

    TextEditingController slugValueController = TextEditingController();
    TextEditingController childSlugController = TextEditingController();
    TextEditingController searchCategoryController = TextEditingController();
    List<Map<String, dynamic>> searchResults = [];
    bool isSearching = false;
    num level = 1;
    final categories = await CategoryService.generateSlug();
    
    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
        title: const Text('Үндсэн ангилал дээр нэмэх'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: childSlugController,
                decoration: InputDecoration(
                  labelText: 'slug оруулна уу? *',
                  border: const OutlineInputBorder(),
                  prefixText: slugValueController.text,
                ),
                onChanged: (value) {
                  setState(() {
                    // Controller already has the correct text
                  });
                },
              ),
              const SizedBox(height: 16),
              TextField(
                controller: searchCategoryController,
                decoration: InputDecoration(
                  labelText: 'Ангилал хайх...',
                  border: OutlineInputBorder(),
                  prefixIcon: const Icon(Icons.search),
                ),
                onChanged: (value) async {
                  if (value.trim().isEmpty) {
                    setState(() {
                      searchResults = [];
                      isSearching = false;
                    });
                    return;
                  }
                  final results = await CategoryService.searchCategories(value);
                  setState(() {
                    searchResults = results;
                    isSearching = results.isNotEmpty;
                  });
                },
              ),
              const SizedBox(height: 16),
              const Text('Эцэг ангилал сонгох:'),
              const SizedBox(height: 8),
              isSearching 
              ? 
              SizedBox(
                height: 200,
                width: 200,
                child: GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                  ),
                  itemCount: searchResults.length,
                  itemBuilder: (context, index) {
                    final object = searchResults[index];
                
                    return Card(
                      elevation: 4,
                      shadowColor: Colors.black26,
                      child: InkWell(
                        onTap: () {
                          setState(() {
                            slugValueController.text = '${object['path']}.' ?? '';
                            level = object['level'] ?? 1;
                            isSearching = false;
                            searchResults.clear();
                          });
                        },
                        child: Container(
                          decoration: BoxDecoration(
                            color: const Color(0xFF9E9E9E),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              if (object['logo_url'] != null)
                                ClipOval(
                                  child: Image.network(
                                    object['logo_url'],
                                    width: 48,
                                    height: 56,
                                    fit: BoxFit.cover,
                                    errorBuilder: (context, error, stackTrace) {
                                      return const Icon(Icons.business, color: Colors.white, size: 40);
                                    },
                                  ),
                                )
                              else
                                const Icon(Icons.business, color: Colors.white, size: 40),
                              Text(object['cat_name'] ?? ''),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ) 
              : 
              Container(
                height: 200,
                width: 200,
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: ListView.builder(
                  itemCount: categories!.length,
                  itemBuilder: (context, index) {
                    final category = categories[index];
                    final path = category['path'] as String?;
                    final name = category['name'] as String? ?? path ?? '';
                    
                    return ListTile(
                      title: Text(name),
                      subtitle: Text(path ?? ''),
                      leading: RadioGroup<String>(
                        groupValue: slugValueController.text,
                        onChanged: (value) {
                          setState(() {
                            slugValueController.text += value ?? '';
                          });
                        },
                        child: Icon(Icons.radio_button_unchecked),
                      ),
                      onTap: () {
                        setState(() {
                          level = category['level'] as num;
                          slugValueController.text = '$path.';
                        });
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Болих'),
          ),
          ElevatedButton(
            onPressed: () {
              if (slugValueController.text.isNotEmpty) {
                Navigator.pop(context, {'slug': slugValueController.text, 'level': level.toString()});
              }
            },
            child: const Text('Нэмэх'),
          ),
        ],
          );
        },
      ),
    );
    
    if (result != null) {
      return {
        'slug': '${result['slug']}${childSlugController.text}', 
        'level': result['level'] ?? '1', 
        'childSlug': childSlugController.text
      };
    }
    
    return {'slug': '', 'level': '1', 'childSlug': ''};
  }
  