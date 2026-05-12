import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:shopperman_mobile/services/brand_service.dart';
import 'package:shopperman_mobile/services/category_service.dart';

// ── Shared dialog helpers ──────────────────────────────────────────────────

InputDecoration _inputDec(String label, {IconData? prefix, String? hint}) => InputDecoration(
  labelText: label,
  hintText: hint,
  labelStyle: const TextStyle(color: Color(0xFF64748B), fontSize: 14),
  floatingLabelStyle: const TextStyle(color: Color(0xFF2563EB), fontWeight: FontWeight.w600),
  prefixIcon: prefix != null ? Icon(prefix, size: 18, color: const Color(0xFF94A3B8)) : null,
  filled: true,
  fillColor: const Color(0xFFF8FAFF),
  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFF2563EB), width: 1.5)),
);

Widget _dialogHeader(String title, IconData icon, Color color) => Row(
  children: [
    Container(
      width: 34, height: 34,
      decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(9)),
      child: Icon(icon, size: 17, color: color),
    ),
    const SizedBox(width: 10),
    Flexible(child: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Color(0xFF1E293B)))),
  ],
);

ButtonStyle _cancelBtn() => OutlinedButton.styleFrom(
  foregroundColor: const Color(0xFF64748B),
  side: const BorderSide(color: Color(0xFFE2E8F0)),
  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
);

ButtonStyle _confirmBtn(Color color) => ElevatedButton.styleFrom(
  backgroundColor: color,
  foregroundColor: Colors.white,
  elevation: 0,
  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
);

Future<Map<String, dynamic>?> _showSpecSchemaDialog(BuildContext context, Map<String, dynamic>? existingSchema) async {
  final TextEditingController schemaController = TextEditingController(
    text: existingSchema != null ? const JsonEncoder.withIndent('  ').convert(existingSchema) : '{}',
  );

  return showDialog<Map<String, dynamic>>(
    context: context,
    builder: (context) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
      contentPadding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      actionsPadding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
      title: _dialogHeader('Spec Schema (JSONB)', Icons.data_object_rounded, const Color(0xFF7C3AED)),
      content: SizedBox(
        width: double.maxFinite,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(color: const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(8)),
              child: const Text('Enter JSON schema (max 2 levels, keys can go 5 deep):', style: TextStyle(fontSize: 12, color: Color(0xFF64748B))),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: schemaController,
              maxLines: 10,
              style: const TextStyle(fontSize: 13, fontFamily: 'monospace'),
              decoration: _inputDec('JSON', hint: '{"key": "value"}'),
            ),
          ],
        ),
      ),
      actions: [
        OutlinedButton(style: _cancelBtn(), onPressed: () => Navigator.pop(context), child: const Text('Болих')),
        ElevatedButton(
          style: _confirmBtn(const Color(0xFF7C3AED)),
          onPressed: () {
            try {
              final schema = jsonDecode(schemaController.text);
              if (schema is Map<String, dynamic>) {
                Navigator.pop(context, schema);
              } else {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('JSON must be an object')));
              }
            } catch (e) {
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Invalid JSON: $e')));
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
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
      contentPadding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      actionsPadding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
      title: _dialogHeader('Брэнд нэмэх', Icons.storefront_rounded, const Color(0xFF2563EB)),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: _brandNameController, decoration: _inputDec('Брэндийн нэр *', prefix: Icons.storefront_rounded)),
            const SizedBox(height: 12),
            TextField(controller: _brandSlugController, decoration: _inputDec('Slug', prefix: Icons.link_rounded)),
            const SizedBox(height: 12),
            TextField(controller: _brandLogoUrlController, decoration: _inputDec('Лого URL', prefix: Icons.image_rounded)),
            const SizedBox(height: 12),
            TextField(controller: _brandWebsiteController, decoration: _inputDec('Вэбсайт', prefix: Icons.language_rounded)),
          ],
        ),
      ),
      actions: [
        OutlinedButton(
          style: _cancelBtn(),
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
          style: _confirmBtn(const Color(0xFF2563EB)),
          onPressed: () async {
            if (_brandNameController.text.isEmpty) {
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Брэндийн нэр заавал бөглөнө үү')));
              return;
            }
            final result = await BrandService.addBrand(
              brandName: _brandNameController.text,
              slug: _brandSlugController.text.isEmpty ? null : _brandSlugController.text,
              logoUrl: _brandLogoUrlController.text.isEmpty ? null : _brandLogoUrlController.text,
              brandWebsite: _brandWebsiteController.text.isEmpty ? null : _brandWebsiteController.text,
            );
            if (result != null && mounted) {
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Брэнд амжилттай нэмэгдлээ')));
              _brandNameController.clear();
              _brandSlugController.clear();
              _brandLogoUrlController.clear();
              _brandWebsiteController.clear();
              Navigator.pop(context);
            } else if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Алдаа гарлаа')));
            }
          },
          child: const Text('Нэмэх'),
        ),
      ],
    ),
  );
}

void showEditBrandDialog(BuildContext context, bool mounted, TextEditingController _brandNameController, TextEditingController _brandSlugController, TextEditingController _brandLogoUrlController, TextEditingController _brandWebsiteController, _selectedBrand) async {
  final brandsList = await BrandService.getBrands();
  if (!mounted) return;

  if (brandsList.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Брэнд байхгүй байна')));
    return;
  }

  TextEditingController categorySearchController = TextEditingController();
  List<Map<String, dynamic>> categorySearchResults = [];
  bool isBrandSearching = false;

  showDialog(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
        contentPadding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
        actionsPadding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
        title: _dialogHeader('Брэнд засах', Icons.edit_rounded, const Color(0xFFF59E0B)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<Map<String, dynamic>>(
                decoration: _inputDec('Брэнд сонгох *', prefix: Icons.storefront_rounded),
                items: brandsList.map((brand) => DropdownMenuItem<Map<String, dynamic>>(
                  value: brand,
                  child: Text(brand['brand_name'] ?? 'Нэр байхгүй', style: const TextStyle(fontSize: 14)),
                )).toList(),
                onChanged: (value) {
                  setState(() {
                    _selectedBrand = value;
                    if (_selectedBrand != null) {
                      _brandNameController.text = _selectedBrand!['brand_name'] ?? '';
                      _brandSlugController.text = _selectedBrand!['slug'] ?? '';
                      _brandLogoUrlController.text = _selectedBrand!['logo_url'] ?? '';
                      _brandWebsiteController.text = _selectedBrand!['brand_website'] ?? '';
                    }
                  });
                },
              ),
              const SizedBox(height: 12),
              TextField(controller: _brandNameController, decoration: _inputDec('Брэндийн нэр *', prefix: Icons.storefront_rounded)),
              const SizedBox(height: 12),
              TextField(controller: _brandSlugController, decoration: _inputDec('Slug', prefix: Icons.link_rounded)),
              const SizedBox(height: 12),
              TextField(controller: _brandLogoUrlController, decoration: _inputDec('Лого URL', prefix: Icons.image_rounded)),
              const SizedBox(height: 12),
              TextField(controller: _brandWebsiteController, decoration: _inputDec('Вэбсайт', prefix: Icons.language_rounded)),
              const SizedBox(height: 12),
              TextField(
                controller: categorySearchController,
                decoration: _inputDec('Холболт хийх ангилал хайх', prefix: Icons.search_rounded),
                onChanged: (value) async {
                  if (value.trim().isEmpty) {
                    setState(() { categorySearchResults = []; isBrandSearching = false; });
                    return;
                  }
                  setState(() { isBrandSearching = true; });
                  final results = await CategoryService.searchCategories(value);
                  setState(() { categorySearchResults = results; isBrandSearching = value.trim().isNotEmpty; });
                },
              ),
              if (isBrandSearching)
                Container(
                  height: 200,
                  margin: const EdgeInsets.only(top: 8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                    boxShadow: const [BoxShadow(color: Color(0x0D000000), blurRadius: 8, offset: Offset(0, 2))],
                  ),
                  child: categorySearchResults.isEmpty
                      ? Center(child: Text('Хайлтын үр дүн олдсонгүй', style: TextStyle(color: Colors.grey[400], fontSize: 13)))
                      : ListView.separated(
                          itemCount: categorySearchResults.length,
                          separatorBuilder: (_, __) => const Divider(height: 1, color: Color(0xFFE2E8F0)),
                          itemBuilder: (context, index) {
                            final category = categorySearchResults[index];
                            return ListTile(
                              dense: true,
                              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                              leading: Container(
                                width: 28, height: 28,
                                decoration: BoxDecoration(color: const Color(0xFFDBEAFE), borderRadius: BorderRadius.circular(14)),
                                child: const Icon(Icons.folder_rounded, size: 14, color: Color(0xFF2563EB)),
                              ),
                              title: Text(category['cat_name'] ?? '', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                              subtitle: Text(category['path'] ?? '', style: TextStyle(fontSize: 11, color: Colors.grey[400])),
                              onTap: () {
                                setState(() {
                                  categorySearchController.text = category['cat_name'] ?? '';
                                  isBrandSearching = false;
                                  categorySearchResults.clear();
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
          OutlinedButton(
            style: _cancelBtn(),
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
            style: _confirmBtn(const Color(0xFFF59E0B)),
            onPressed: () async {
              if (_selectedBrand == null || _brandNameController.text.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Брэнд сонгох болон нэр заавал бөглөнө үү')));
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
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Брэнд амжилттай засагдлаа')));
                _brandNameController.clear();
                _brandSlugController.clear();
                _brandLogoUrlController.clear();
                _brandWebsiteController.clear();
                _selectedBrand = null;
                Navigator.pop(context);
              } else if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Алдаа гарлаа')));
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
  final brandsList = await BrandService.getBrands();
  if (!mounted) return;

  if (brandsList.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Брэнд байхгүй байна')));
    return;
  }

  showDialog(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
        contentPadding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
        actionsPadding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
        title: _dialogHeader('Брэнд устгах', Icons.delete_rounded, const Color(0xFFEF4444)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<Map<String, dynamic>>(
                decoration: _inputDec('Брэнд сонгох *', prefix: Icons.storefront_rounded),
                items: brandsList.map((brand) => DropdownMenuItem<Map<String, dynamic>>(
                  value: brand,
                  child: Text(brand['brand_name'] ?? 'Нэр байхгүй', style: const TextStyle(fontSize: 14)),
                )).toList(),
                onChanged: (value) => setState(() => selectedBrand = value),
              ),
              if (selectedBrand != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF2F2),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFFECACA)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.warning_amber_rounded, color: Color(0xFFEF4444), size: 20),
                      const SizedBox(width: 8),
                      Expanded(child: Text('"${selectedBrand!['brand_name']}" брэндийг устгахдаа итгэлтэй байна уу?', style: const TextStyle(color: Color(0xFF7F1D1D), fontSize: 13))),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: [
          OutlinedButton(
            style: _cancelBtn(),
            onPressed: () { selectedBrand = null; Navigator.pop(context); },
            child: const Text('Болих'),
          ),
          ElevatedButton(
            style: _confirmBtn(const Color(0xFFEF4444)),
            onPressed: () async {
              if (selectedBrand == null) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Брэнд сонгоно уу')));
                return;
              }
              final result = await BrandService.deleteBrand(selectedBrand!['uuid']);
              if (result && mounted) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Брэнд амжилттай устгагдлаа')));
                selectedBrand = null;
                Navigator.pop(context);
              } else if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Алдаа гарлаа')));
              }
            },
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
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
          contentPadding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
          actionsPadding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          title: _dialogHeader('Ангилал нэмэх', Icons.folder_rounded, const Color(0xFF2563EB)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(controller: categoryNameController, decoration: _inputDec('Ангиллын нэр *', prefix: Icons.label_rounded)),
                const SizedBox(height: 14),
                Row(
                  children: [
                    _PillToggle(label: 'Үндсэн', active: selectedCategoryOptions[0], onTap: () => setState(() { selectedCategoryOptions[0] = true; selectedCategoryOptions[1] = false; })),
                    const SizedBox(width: 8),
                    _PillToggle(label: 'Нэмэлт', active: selectedCategoryOptions[1], onTap: () => setState(() { selectedCategoryOptions[0] = false; selectedCategoryOptions[1] = true; })),
                    const Spacer(),
                    if (selectedCategoryOptions[0] != true)
                      OutlinedButton.icon(
                        onPressed: () async {
                          if (selectedCategoryOptions[1] == true) {
                            final slug = await _showSlugGenerationDialog(context);
                            categorySlugController.text = slug['slug'] ?? '';
                            levelController.text = slug['level'] ?? '1';
                            childSlugController.text = slug['childSlug'] ?? '';
                          }
                        },
                        style: OutlinedButton.styleFrom(foregroundColor: const Color(0xFF2563EB), side: const BorderSide(color: Color(0xFF2563EB)), padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
                        icon: const Icon(Icons.auto_awesome_rounded, size: 14),
                        label: const Text('Slug', style: TextStyle(fontSize: 12)),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(controller: categorySlugController, decoration: _inputDec('Slug', prefix: Icons.link_rounded), readOnly: !selectedCategoryOptions[0]),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () async {
                    Map<String, dynamic>? currentSchema;
                    if (specSchemaController.text.isNotEmpty) {
                      try { currentSchema = jsonDecode(specSchemaController.text); } catch (e) { currentSchema = null; }
                    }
                    final result = await _showSpecSchemaDialog(context, currentSchema);
                    if (result != null) setState(() { specSchemaController.text = const JsonEncoder.withIndent('  ').convert(result); });
                  },
                  style: OutlinedButton.styleFrom(foregroundColor: const Color(0xFF7C3AED), side: const BorderSide(color: Color(0xFF7C3AED)), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
                  icon: const Icon(Icons.data_object_rounded, size: 16),
                  label: const Text('Spec Schema засах'),
                ),
                const SizedBox(height: 12),
                TextField(controller: categoryIconUrlController, decoration: _inputDec('Икон URL', prefix: Icons.image_rounded)),
              ],
            ),
          ),
          actions: [
            OutlinedButton(
              style: _cancelBtn(),
              onPressed: () { categoryNameController.clear(); categorySlugController.clear(); categoryIconUrlController.clear(); specSchemaController.clear(); Navigator.pop(context); },
              child: const Text('Болих'),
            ),
            ElevatedButton(
              style: _confirmBtn(const Color(0xFF2563EB)),
              onPressed: () async {
                Map<String, dynamic>? specSchema;
                if (specSchemaController.text.isNotEmpty) {
                  try { specSchema = jsonDecode(specSchemaController.text); } catch (e) { specSchema = null; }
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
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Ангилал амжилттай нэмэгдлээ')));
                  categoryNameController.clear(); categorySlugController.clear(); categoryIconUrlController.clear(); specSchemaController.clear();
                  Navigator.pop(context);
                } else if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Алдаа гарлаа')));
                }
                if (categoryNameController.text.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Ангиллын нэр заавал бөглөнө үү')));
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
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Ангилал байхгүй байна')));
    return;
  }

  showDialog(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
          contentPadding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
          actionsPadding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          title: _dialogHeader('Ангилал засах', Icons.edit_rounded, const Color(0xFFF59E0B)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DropdownButtonFormField<Map<String, dynamic>>(
                  decoration: _inputDec('Ангилал сонгох *', prefix: Icons.folder_rounded),
                  items: categoriesList.map((category) => DropdownMenuItem<Map<String, dynamic>>(
                    value: category,
                    child: Text(category['cat_name'] ?? 'Нэр байхгүй', style: const TextStyle(fontSize: 14)),
                  )).toList(),
                  onChanged: (value) {
                    setState(() {
                      selectedCategory = value;
                      if (selectedCategory != null) {
                        categoryNameController.text = selectedCategory!['cat_name'] ?? '';
                        categorySlugController.text = selectedCategory!['slug'] ?? '';
                        categoryIconUrlController.text = selectedCategory!['icon_url'] ?? '';
                      }
                    });
                  },
                ),
                const SizedBox(height: 12),
                TextField(controller: categoryNameController, decoration: _inputDec('Ангиллын нэр *', prefix: Icons.label_rounded)),
                const SizedBox(height: 14),
                Row(
                  children: [
                    _PillToggle(label: 'Үндсэн болгох', active: selectedCategoryOptions[0], onTap: () => setState(() { selectedCategoryOptions[0] = true; selectedCategoryOptions[1] = false; })),
                    const SizedBox(width: 8),
                    _PillToggle(label: 'Нэмэлт болгох', active: selectedCategoryOptions[1], onTap: () => setState(() { selectedCategoryOptions[0] = false; selectedCategoryOptions[1] = true; })),
                    const Spacer(),
                    if (selectedCategoryOptions[0] != true)
                      OutlinedButton.icon(
                        onPressed: () async {
                          if (selectedCategoryOptions[1] == true) {
                            final slug = await _showSlugGenerationDialog(context);
                            categorySlugController.text = slug['slug'] ?? '';
                            levelController.text = slug['level'] ?? '1';
                            childSlugController.text = slug['childSlug'] ?? '';
                          }
                        },
                        style: OutlinedButton.styleFrom(foregroundColor: const Color(0xFF2563EB), side: const BorderSide(color: Color(0xFF2563EB)), padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
                        icon: const Icon(Icons.auto_awesome_rounded, size: 14),
                        label: const Text('Slug', style: TextStyle(fontSize: 12)),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(controller: categorySlugController, decoration: _inputDec('Slug', prefix: Icons.link_rounded), readOnly: !selectedCategoryOptions[0]),
                const SizedBox(height: 12),
                TextField(controller: categoryIconUrlController, decoration: _inputDec('Икон URL', prefix: Icons.image_rounded)),
              ],
            ),
          ),
          actions: [
            OutlinedButton(
              style: _cancelBtn(),
              onPressed: () { categoryNameController.clear(); categorySlugController.clear(); categoryIconUrlController.clear(); selectedCategory = null; Navigator.pop(context); },
              child: const Text('Болих'),
            ),
            ElevatedButton(
              style: _confirmBtn(const Color(0xFFF59E0B)),
              onPressed: () async {
                if (selectedCategory == null || categoryNameController.text.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Ангилал сонгох болон нэр заавал бөглөнө үү')));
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
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Ангилал амжилттай засагдлаа')));
                  categoryNameController.clear(); categorySlugController.clear(); categoryIconUrlController.clear();
                  selectedCategory = null;
                  Navigator.pop(context);
                } else if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Алдаа гарлаа')));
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
  final categoriesList = await CategoryService.getCategories();
  if (!mounted) return;

  if (categoriesList.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Ангилал байхгүй байна')));
    return;
  }

  showDialog(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
        contentPadding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
        actionsPadding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
        title: _dialogHeader('Ангилал устгах', Icons.delete_rounded, const Color(0xFFEF4444)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<Map<String, dynamic>>(
                decoration: _inputDec('Ангилал сонгох *', prefix: Icons.folder_rounded),
                items: categoriesList.map((category) => DropdownMenuItem<Map<String, dynamic>>(
                  value: category,
                  child: Text(category['cat_name'] ?? 'Нэр байхгүй', style: const TextStyle(fontSize: 14)),
                )).toList(),
                onChanged: (value) => setState(() => selectedCategory = value),
              ),
              if (selectedCategory != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF2F2),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFFECACA)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.warning_amber_rounded, color: Color(0xFFEF4444), size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('"${selectedCategory!['cat_name']}" ангиллыг устгахдаа итгэлтэй байна уу?', style: const TextStyle(color: Color(0xFF7F1D1D), fontSize: 13, fontWeight: FontWeight.w600)),
                            const SizedBox(height: 4),
                            const Text('Дэд ангилалтай бол устгах боломжгүй.', style: TextStyle(color: Color(0xFFB91C1C), fontSize: 11)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: [
          OutlinedButton(
            style: _cancelBtn(),
            onPressed: () { selectedCategory = null; Navigator.pop(context); },
            child: const Text('Болих'),
          ),
          ElevatedButton(
            style: _confirmBtn(const Color(0xFFEF4444)),
            onPressed: () async {
              if (selectedCategory == null) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Ангилал сонгоно уу')));
                return;
              }
              final result = await CategoryService.deleteCategory(
                selectedCategory!['uuid'],
                selectedCategory!['path_string'],
                selectedCategory!['level'],
              );
              if (result && mounted) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Ангилал амжилттай устгагдлаа')));
                selectedCategory = null;
                Navigator.pop(context);
              } else if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Алдаа гарлаа, ангилалд дэд ангилал байна.')));
                selectedCategory = null;
                Navigator.pop(context);
              }
            },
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
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
          contentPadding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
          actionsPadding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          title: _dialogHeader('Үндсэн ангилал дээр нэмэх', Icons.account_tree_rounded, const Color(0xFF2563EB)),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (slugValueController.text.isNotEmpty)
                    Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(color: const Color(0xFFDBEAFE), borderRadius: BorderRadius.circular(8)),
                      child: Row(
                        children: [
                          const Icon(Icons.link_rounded, size: 14, color: Color(0xFF2563EB)),
                          const SizedBox(width: 6),
                          Flexible(child: Text('Эцэг: ${slugValueController.text}', style: const TextStyle(fontSize: 12, color: Color(0xFF1E40AF), fontWeight: FontWeight.w600))),
                        ],
                      ),
                    ),
                  TextField(
                    controller: childSlugController,
                    decoration: _inputDec('slug оруулна уу? *', prefix: Icons.link_rounded, hint: slugValueController.text.isNotEmpty ? '${slugValueController.text}...' : null),
                    onChanged: (value) => setState(() {}),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: searchCategoryController,
                    decoration: _inputDec('Ангилал хайх...', prefix: Icons.search_rounded),
                    onChanged: (value) async {
                      if (value.trim().isEmpty) {
                        setState(() { searchResults = []; isSearching = false; });
                        return;
                      }
                      final results = await CategoryService.searchCategories(value);
                      setState(() { searchResults = results; isSearching = results.isNotEmpty; });
                    },
                  ),
                  const SizedBox(height: 12),
                  Text('Эцэг ангилал сонгох:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.grey[600])),
                  const SizedBox(height: 8),
                  Container(
                    height: 220,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: isSearching
                        ? GridView.builder(
                            padding: const EdgeInsets.all(8),
                            shrinkWrap: true,
                            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, crossAxisSpacing: 8, mainAxisSpacing: 8, childAspectRatio: 1.8),
                            itemCount: searchResults.length,
                            itemBuilder: (context, index) {
                              final object = searchResults[index];
                              return GestureDetector(
                                onTap: () {
                                  setState(() {
                                    slugValueController.text = '${object['path']}.' ?? '';
                                    level = object['level'] ?? 1;
                                    isSearching = false;
                                    searchResults.clear();
                                  });
                                },
                                child: Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF1E293B),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const Icon(Icons.folder_rounded, color: Colors.white70, size: 22),
                                      const SizedBox(height: 4),
                                      Text(object['cat_name'] ?? '', style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600), maxLines: 1, overflow: TextOverflow.ellipsis),
                                    ],
                                  ),
                                ),
                              );
                            },
                          )
                        : ListView.separated(
                            itemCount: categories?.length ?? 0,
                            separatorBuilder: (_, __) => const Divider(height: 1, color: Color(0xFFE2E8F0)),
                            itemBuilder: (context, index) {
                              final category = categories![index];
                              final path = category['path'] as String?;
                              final name = category['name'] as String? ?? path ?? '';
                              final isSelected = slugValueController.text == '$path.';
                              return ListTile(
                                dense: true,
                                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                                leading: Container(
                                  width: 28, height: 28,
                                  decoration: BoxDecoration(
                                    color: isSelected ? const Color(0xFF2563EB) : const Color(0xFFDBEAFE),
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Icon(isSelected ? Icons.check_rounded : Icons.folder_rounded, size: 14, color: isSelected ? Colors.white : const Color(0xFF2563EB)),
                                ),
                                title: Text(name, style: TextStyle(fontSize: 13, fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500, color: const Color(0xFF1E293B))),
                                subtitle: Text(path ?? '', style: TextStyle(fontSize: 11, color: Colors.grey[400])),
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
          ),
          actions: [
            OutlinedButton(style: _cancelBtn(), onPressed: () => Navigator.pop(context), child: const Text('Болих')),
            ElevatedButton(
              style: _confirmBtn(const Color(0xFF2563EB)),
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

// ── Private helper widget ──────────────────────────────────────────────────

class _PillToggle extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;
  const _PillToggle({required this.label, required this.active, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: active ? const Color(0xFF2563EB) : const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: active ? Colors.white : const Color(0xFF64748B))),
      ),
    );
  }
}
  