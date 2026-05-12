import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shopperman_mobile/features/admin/pages/admin_profile.dart';
import 'package:shopperman_mobile/services/brand_service.dart';
import 'package:shopperman_mobile/services/category_service.dart';
import 'package:shopperman_mobile/services/entity_relations.dart';
import 'package:shopperman_mobile/features/admin/widgets/dialogs.dart';
import 'package:shopperman_mobile/features/admin/widgets/catalogue_tree.dart';
import 'package:shopperman_mobile/shared/utils/category_icon_delegator.dart';
import 'package:shopperman_mobile/shared/widgets/app_bar.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  String _mode = 'нэмэх';
  String _modeBrandnCat = 'Брэндийг ангилалруу';
  String _searchMode = 'brand'; // 'brand', 'category', 'all'
  final TextEditingController _searchController = TextEditingController();
  int _selectedIndex = 0;
  bool _pageIndexApplied = false;
  String? _adminUuid;
  
  // Brand form controllers
  final TextEditingController _brandNameController = TextEditingController();
  final TextEditingController _brandSlugController = TextEditingController();
  final TextEditingController _brandLogoUrlController = TextEditingController();
  final TextEditingController _brandWebsiteController = TextEditingController();
  
  // Category form controllers
  final TextEditingController _categoryNameController = TextEditingController();
  final TextEditingController _categorySlugController = TextEditingController();
  final TextEditingController _categoryIconUrlController = TextEditingController();
  
  // Search results
  List<Map<String, dynamic>> _searchResults = [];
  bool _isSearching = false;

  // Lists for edit/delete operations
  Map<String, dynamic>? _selectedBrand;
  Map<String, dynamic>? _selectedCategory;

  // Relation dialogue state
  Map<String, dynamic>? _relationSelectedBrand;
  Map<String, dynamic>? _relationSelectedCategory;
  Map<String, dynamic>? _relationSelectedParentCategory;
  Map<String, dynamic>? _relationSelectedChildCategory;
  String _relationSearchMode = 'brand';
  final TextEditingController _relationSearchController = TextEditingController();
  List<Map<String, dynamic>> _relationSearchResults = [];
  bool _isRelationSearching = false;

  // Correlation section state
  String _correlationSearchMode = 'brand'; // 'brand', 'category', 'all'
  final TextEditingController _correlationSearchController = TextEditingController();
  List<Map<String, dynamic>> _correlationSearchResults = [];
  Map<String, dynamic>? _selectedCorrelationEntity;
  List<Map<String, dynamic>> _entityConnections = [];
  bool _isFetchingConnections = false;


  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final state = GoRouterState.of(context);
    final extra = state.extra;

    if (extra is Map<String, dynamic>) {
      final newAdminUuid = extra['adminUuid'] as String?;
      final newIndex = extra['selectedPageIndex'] as int?;

      setState(() {
        if (newAdminUuid != null) _adminUuid = newAdminUuid;
        if (!_pageIndexApplied && newIndex != null) {
          _selectedIndex = newIndex;
          _pageIndexApplied = true;
        }
      });
    } else if (extra is String?) {
      if (extra != _adminUuid) {
        setState(() {
          _adminUuid = extra;
          _pageIndexApplied = true;
        });
      }
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _brandNameController.dispose();
    _brandSlugController.dispose();
    _brandLogoUrlController.dispose();
    _brandWebsiteController.dispose();
    _categoryNameController.dispose();
    _categorySlugController.dispose();
    _categoryIconUrlController.dispose();
    super.dispose();
  }

  Future<void> _fetchSearchData(String mode) async {
    final query = _searchController.text.trim();
    
    if (query.isEmpty) {
      setState(() {
        _searchResults = [];
        _isSearching = false;
      });
      return;
    }

    setState(() {
      _isSearching = true;
    });

    try {
      if (mode == 'brand') {
        final results = await BrandService.searchBrands(query);
        if (mounted) {
          setState(() {
            _searchResults = results;
            _isSearching = false;
          });
        }
      } else if (mode == 'category') {
        final results = await CategoryService.searchCategories(query);
        if (mounted) {
          setState(() {
            _searchResults = results;
            _isSearching = false;
          });
        }
      } else if (mode == 'all') {
        final brandResults = await BrandService.searchBrands(query);
        final categoryResults = await CategoryService.searchCategories(query);

        if (mounted) {
          setState(() {
            _searchResults = [...brandResults, ...categoryResults];
            _isSearching = false;
          });
        }
      }
    } catch (e) {
      debugPrint('Error searching: $e');
      if (mounted) {
        setState(() {
          _isSearching = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isSmallScreen = screenWidth <= 375;
    final isVerySmallScreen = screenWidth <= 320;

    return Scaffold(
      backgroundColor: const Color(0xFFF0F4FF),
      appBar: appBarWidget(context, screenWidth, isSmallScreen, isVerySmallScreen),
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          _buildDashboardHome(),
          const CategoryInfoWidget(),
          _adminUuid != null
              ? AdminProfile(adminUuid: _adminUuid!)
              : const Center(child: CircularProgressIndicator(color: Color(0xFF2563EB))),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          boxShadow: [BoxShadow(color: Color(0x14000000), blurRadius: 20, offset: Offset(0, -4))],
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _NavItem(icon: Icons.dashboard_rounded, label: 'Нүүр', index: 0, selected: _selectedIndex, onTap: (i) => setState(() => _selectedIndex = i)),
                _NavItem(icon: Icons.explore_rounded, label: 'Ангилал', index: 1, selected: _selectedIndex, onTap: (i) => setState(() => _selectedIndex = i)),
                _NavItem(icon: Icons.person_rounded, label: 'Бүртгэл', index: 2, selected: _selectedIndex, onTap: (i) => setState(() => _selectedIndex = i)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDashboardHome() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildAddSection(),
          const SizedBox(height: 14),
          _buildSearchSection(),
          _buildSearchResults(),
          // const SizedBox(height: 14),
          // _buildRelationSection(),
          // const SizedBox(height: 14),
          // _buildCorrelationSection(),
        ],
      ),
    );
  }

  Widget _buildAddSection() {
    const modes = ['нэмэх', 'засах', 'устгах'];
    const modeIcons = [Icons.add_rounded, Icons.edit_rounded, Icons.delete_rounded];
    final modeColors = [const Color(0xFF2563EB), const Color(0xFFF59E0B), const Color(0xFFEF4444)];
    final activeIdx = modes.indexOf(_mode);

    return _DashCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36, height: 36,
                decoration: BoxDecoration(
                  color: modeColors[activeIdx].withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(modeIcons[activeIdx], size: 18, color: modeColors[activeIdx]),
              ),
              const SizedBox(width: 10),
              const Text('Удирдлага', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Color(0xFF1E293B))),
              const Spacer(),
              Container(
                decoration: BoxDecoration(color: const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(10)),
                padding: const EdgeInsets.all(3),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: modes.asMap().entries.map((e) {
                    final isActive = _mode == e.value;
                    return GestureDetector(
                      onTap: () => setState(() => _mode = e.value),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: isActive ? modeColors[e.key] : Colors.transparent,
                          borderRadius: BorderRadius.circular(7),
                        ),
                        child: Icon(modeIcons[e.key], size: 14, color: isActive ? Colors.white : Colors.grey[400]),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _ActionButton(
                  label: _getButtonLabel('brand'),
                  icon: Icons.storefront_rounded,
                  color: const Color(0xFF1E293B),
                  onTap: () {
                    if (_mode == 'нэмэх') {
                      showAddBrandDialog(context, mounted, _brandNameController, _brandSlugController, _brandLogoUrlController, _brandWebsiteController);
                    } else if (_mode == 'засах') {
                      showEditBrandDialog(context, mounted, _brandNameController, _brandSlugController, _brandLogoUrlController, _brandWebsiteController, _selectedBrand);
                    } else {
                      showDeleteBrandDialog(context, mounted, _selectedBrand);
                    }
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _ActionButton(
                  label: _getButtonLabel('category'),
                  icon: Icons.folder_rounded,
                  color: const Color(0xFF2563EB),
                  onTap: () {
                    if (_mode == 'нэмэх') {
                      showAddCategoryDialog(context, mounted, _categoryNameController, _categorySlugController, _categoryIconUrlController);
                    } else if (_mode == 'засах') {
                      showEditCategoryDialog(context, mounted, _categoryNameController, _categorySlugController, _categoryIconUrlController, _selectedCategory);
                    } else {
                      showDeleteCategoryDialog(context, mounted, _selectedCategory);
                    }
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSearchSection() {
    final modeLabels = {'brand': 'Брэнд', 'category': 'Ангилал', 'all': 'Бүгд'};
    final modes = ['brand', 'category', 'all'];

    return _DashCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Хайлт', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Color(0xFF1E293B))),
          const SizedBox(height: 12),
          TextField(
            controller: _searchController,
            style: const TextStyle(fontSize: 14, color: Color(0xFF1E293B)),
            decoration: InputDecoration(
              hintText: _getSearchHint(),
              hintStyle: TextStyle(color: Colors.grey[400], fontSize: 14),
              prefixIcon: Icon(Icons.search_rounded, color: Colors.grey[400], size: 20),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      icon: Icon(Icons.clear_rounded, size: 16, color: Colors.grey[400]),
                      onPressed: () { _searchController.clear(); setState(() => _searchResults = []); },
                    )
                  : null,
              filled: true,
              fillColor: const Color(0xFFF8FAFF),
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFF2563EB), width: 1.5)),
            ),
            onChanged: (_) => _fetchSearchData(_searchMode),
          ),
          const SizedBox(height: 10),
          Row(
            children: modes.map((m) {
              final isActive = _searchMode == m;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: GestureDetector(
                  onTap: () => setState(() { _searchMode = m; _searchResults = []; _searchController.clear(); }),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: isActive ? const Color(0xFF2563EB) : const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(modeLabels[m]!, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: isActive ? Colors.white : const Color(0xFF64748B))),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  String _getSearchHint() {
    switch (_searchMode) {
      case 'brand': return 'Брэнд хайх...';
      case 'category': return 'Ангилал хайх...';
      case 'all': return 'Брэнд эсвэл ангилал хайх...';
      default: return 'Хайх...';
    }
  }

  Widget _buildSearchResults() {
    if (_isSearching) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Center(child: CircularProgressIndicator(color: Color(0xFF2563EB), strokeWidth: 2.5)),
      );
    }
    if (_searchResults.isEmpty && _searchController.text.isNotEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: Center(child: Text('Үр дүн олдсонгүй', style: TextStyle(color: Colors.grey[500], fontSize: 14))),
      );
    }
    if (_searchResults.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          childAspectRatio: 1.55,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
        ),
        itemCount: _searchResults.length,
        itemBuilder: (context, index) {
          final obj = _searchResults[index];
          final isBrand = obj.containsKey('brand_name');
          final name = isBrand
              ? (obj['brand_name']?.toString() ?? 'Нэр байхгүй')
              : (obj['cat_name']?.toString() ?? 'Нэр байхгүй');
          return isBrand
              ? _BrandResultCard(brand: obj, name: name)
              : _CategoryResultCard(category: obj, name: name);
        },
      ),
    );
  }


  // ignore: unused_element
  Widget _buildRelationSection() {
    final relModes = ['Брэндийг ангилалруу', 'Ангиллыг брэндрүү', 'Ангиллыг ангилалруу'];
    return _DashCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36, height: 36,
                decoration: BoxDecoration(color: const Color(0xFFEDE9FE), borderRadius: BorderRadius.circular(10)),
                child: const Icon(Icons.link_rounded, size: 18, color: Color(0xFF7C3AED)),
              ),
              const SizedBox(width: 10),
              const Text('Холбоо тогтоох', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Color(0xFF1E293B))),
              const Spacer(),
              GestureDetector(
                onTap: _showRelationAddDialogue,
                child: Container(
                  width: 36, height: 36,
                  decoration: BoxDecoration(color: const Color(0xFF2563EB), borderRadius: BorderRadius.circular(10)),
                  child: const Icon(Icons.add_rounded, size: 20, color: Colors.white),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8, runSpacing: 8,
            children: relModes.map((mode) {
              final isActive = _modeBrandnCat == mode;
              return GestureDetector(
                onTap: () => setState(() => _modeBrandnCat = mode),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(
                    color: isActive ? const Color(0xFF7C3AED) : const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(mode, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: isActive ? Colors.white : const Color(0xFF64748B))),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  void _showRelationAddDialogue() {
    _relationSelectedBrand = null;
    _relationSelectedCategory = null;
    _relationSelectedParentCategory = null;
    _relationSelectedChildCategory = null;
    _relationSearchController.clear();
    _relationSearchResults = [];
    _relationSearchMode = 'brand';

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
          contentPadding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
          actionsPadding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          title: Row(
            children: [
              Container(
                width: 32, height: 32,
                decoration: BoxDecoration(color: const Color(0xFFEDE9FE), borderRadius: BorderRadius.circular(8)),
                child: const Icon(Icons.link_rounded, size: 16, color: Color(0xFF7C3AED)),
              ),
              const SizedBox(width: 10),
              Flexible(child: Text(_modeBrandnCat, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700))),
            ],
          ),
          content: SizedBox(width: double.maxFinite, child: _buildRelationSearchContent(setDialogState)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Цуцлах', style: TextStyle(color: Color(0xFF64748B))),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRelationSearchContent(StateSetter setDialogState) {
    if (_modeBrandnCat == 'Брэндийг ангилалруу') {
      // Brand to Category
      return _buildBrandToCategoryDialogue(setDialogState);
    } 
    return const SizedBox();
  }

  Widget _buildBrandToCategoryDialogue(StateSetter setDialogState) {
    if (_relationSelectedBrand == null) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _StepBadge(step: 1, label: 'Брэнд сонгох'),
          const SizedBox(height: 14),
          _buildRelationSearchSection(setDialogState, 'brand'),
          const SizedBox(height: 12),
          _buildRelationSearchResults(setDialogState, 'brand'),
        ],
      );
    } else if (_relationSelectedCategory == null) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _StepBadge(step: 1, label: 'Брэнд сонгогдсон', done: true),
          const SizedBox(height: 8),
          _buildSelectedEntityCard({'name': _relationSelectedBrand!['brand_name'], 'type': 'brand'}),
          const SizedBox(height: 14),
          const _StepBadge(step: 2, label: 'Ангилал сонгох'),
          const SizedBox(height: 14),
          _buildRelationSearchSection(setDialogState, 'category'),
          const SizedBox(height: 12),
          _buildRelationSearchResults(setDialogState, 'category'),
        ],
      );
    } else {
      return _buildRelationConfirmDialogue(setDialogState, 'brand_to_category');
    }
  }

  Widget _buildRelationSearchSection(StateSetter setDialogState, String mode) {
    return TextField(
      controller: _relationSearchController,
      style: const TextStyle(fontSize: 14, color: Color(0xFF1E293B)),
      decoration: InputDecoration(
        hintText: mode == 'brand' ? 'Брэнд хайх...' : 'Ангилал хайх...',
        hintStyle: TextStyle(color: Colors.grey[400], fontSize: 14),
        prefixIcon: Icon(Icons.search_rounded, color: Colors.grey[400], size: 20),
        filled: true,
        fillColor: const Color(0xFFF8FAFF),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFF2563EB), width: 1.5)),
      ),
      onChanged: (value) {
        setDialogState(() => _relationSearchMode = mode);
        _performRelationSearch(value, mode, setDialogState);
      },
    );
  }

  Widget _buildRelationSearchResults(StateSetter setDialogState, String mode) {
    if (_isRelationSearching) {
      return const Center(child: CircularProgressIndicator(color: Color(0xFF2563EB), strokeWidth: 2));
    }
    if (_relationSearchResults.isEmpty && _relationSearchController.text.isNotEmpty) {
      return Center(child: Text('Үр дүн олдсонгүй', style: TextStyle(color: Colors.grey[500], fontSize: 13)));
    }
    return SizedBox(
      height: 180,
      child: ListView.separated(
        itemCount: _relationSearchResults.length,
        separatorBuilder: (_, _) => const Divider(height: 1, color: Color(0xFFE2E8F0)),
        itemBuilder: (context, index) {
          final obj = _relationSearchResults[index];
          final isBrand = mode == 'brand';
          final name = isBrand
              ? (obj['brand_name']?.toString() ?? 'Нэр байхгүй')
              : (obj['cat_name']?.toString() ?? 'Нэр байхгүй');
          return ListTile(
            dense: true,
            contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            leading: _EntityAvatar(obj: obj, isBrand: isBrand),
            title: Text(name, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF1E293B))),
            subtitle: Text(obj['slug'] ?? '', style: TextStyle(fontSize: 11, color: Colors.grey[400])),
            onTap: () {
              setDialogState(() {
                if (_relationSearchMode == 'brand') {
                  _relationSelectedBrand = obj;
                } else {
                  if (_modeBrandnCat == 'Ангиллыг ангилалруу') {
                    if (_relationSelectedParentCategory == null) {
                      _relationSelectedParentCategory = obj;
                    } else {
                      _relationSelectedChildCategory = obj;
                    }
                  } else {
                    _relationSelectedCategory = obj;
                  }
                }
                _relationSearchController.clear();
                _relationSearchResults = [];
              });
            },
          );
        },
      ),
    );
  }

  Widget _buildSelectedEntityCard(Map<String, dynamic> entityNamenType) {
    final isBrand = entityNamenType['type'] == 'brand';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: isBrand ? const Color(0xFF1E293B) : const Color(0xFF2563EB),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Icon(isBrand ? Icons.storefront_rounded : Icons.folder_rounded, color: Colors.white, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              entityNamenType['name']?.toString() ?? '',
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 14),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const Icon(Icons.check_circle_rounded, color: Colors.white70, size: 16),
        ],
      ),
    );
  }

  Widget _buildRelationConfirmDialogue(StateSetter setDialogState, String relationType) {
    Map<String, dynamic> entity1 = {};
    Map<String, dynamic> entity2 = {};
    if (relationType == 'brand_to_category') {
      entity1 = {'name': _relationSelectedBrand!['brand_name'], 'type': 'brand'};
      entity2 = {'name': _relationSelectedCategory!['cat_name'], 'type': 'category'};
    } else if (relationType == 'category_to_brand') {
      entity1 = {'name': _relationSelectedCategory!['cat_name'], 'type': 'category'};
      entity2 = {'name': _relationSelectedBrand!['brand_name'], 'type': 'brand'};
    } else if (relationType == 'category_to_category') {
      entity1 = {'name': _relationSelectedParentCategory!['cat_name'], 'type': 'category'};
      entity2 = {'name': _relationSelectedChildCategory!['cat_name'], 'type': 'category'};
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Дараах холбоог үүсгэх үү?', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: Color(0xFF1E293B))),
        const SizedBox(height: 14),
        _buildSelectedEntityCard(entity1),
        const SizedBox(height: 8),
        Center(child: Icon(Icons.arrow_downward_rounded, color: Colors.grey[400], size: 20)),
        const SizedBox(height: 8),
        _buildSelectedEntityCard(entity2),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () {
                  setDialogState(() {
                    if (relationType == 'brand_to_category' || relationType == 'category_to_brand') {
                      _relationSelectedBrand = null;
                      _relationSelectedCategory = null;
                    } else {
                      _relationSelectedParentCategory = null;
                      _relationSelectedChildCategory = null;
                    }
                  });
                },
                style: OutlinedButton.styleFrom(foregroundColor: const Color(0xFF64748B), side: const BorderSide(color: Color(0xFFE2E8F0)), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                child: const Text('Буцах'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: ElevatedButton(
                onPressed: () async => _createRelation(relationType, context),
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF2563EB), foregroundColor: Colors.white, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                child: const Text('Баталгаажуулах'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _performRelationSearch(String query, String mode, StateSetter setDialogState) async {
    if (query.isEmpty) {
      setDialogState(() {
        _relationSearchResults = [];
      });
      return;
    }

    setDialogState(() {
      _isRelationSearching = true;
    });

    try {
      List<Map<String, dynamic>> results = [];
      if (mode == 'brand') {
        results = await BrandService.searchBrands(query);
      } else if (mode == 'category') {
        results = await CategoryService.searchCategories(query);
      }

      setDialogState(() {
        _relationSearchResults = results;
        _isRelationSearching = false;
      });
    } catch (e) {
      setDialogState(() {
        _isRelationSearching = false;
        _relationSearchResults = [];
      });
    }
  }

  Future<void> _createRelation(String relationType, BuildContext context) async {
    try {

      if (relationType == 'brand_to_category') {
        // Check for existing relation
        final exists = await EntityRelationsService.checkBrandCategoryRelation(
          brandId: _relationSelectedBrand!['uuid'],
          categoryId: _relationSelectedCategory!['uuid'],
        );

        if (exists) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Энэ холбоо аль хэдийн үүсгэгдсэн байна')),
            );
          }
        } else {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Холболт үүсгэгдлээ.')),
            );
            context.pop();
          }
        }

        await EntityRelationsService.addBrandToCategory(
          brandId: _relationSelectedBrand!['uuid'],
          categoryId: _relationSelectedCategory!['uuid'],
        );

      } else if (relationType == 'category_to_brand') {
        // Check for existing relation
        final exists = await EntityRelationsService.checkBrandCategoryRelation(
          brandId: _relationSelectedBrand!['uuid'],
          categoryId: _relationSelectedCategory!['uuid'],
        );

        if (exists) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Энэ холбоо аль хэдийн үүсгэгдсэн байна')),
            );
          }
        }

        await EntityRelationsService.addCategoryToBrand(
          categoryId: _relationSelectedCategory!['uuid'],
          brandId: _relationSelectedBrand!['uuid'],
        );

      } else if (relationType == 'category_to_category') {
        // Check for looping relations
        final result = await EntityRelationsService.checkCategoryLoop(
          parentId: _relationSelectedParentCategory!['uuid'],
          childId: _relationSelectedChildCategory!['uuid'],
        );

        if (result == 'ae' || result == 'l' || result == 'd') {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Холбоо байгаа эсвэл давхардсан эсвэл өөрсдийгөө оруулж болохгүй!')),
            );
          }
          return;
        }

        final addResult = await EntityRelationsService.addCategoryToCategory(
          parentId: _relationSelectedParentCategory!['uuid'],
          childId: _relationSelectedChildCategory!['uuid'],
        );

        if (addResult != null && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Амжилттай нэмлээ'), backgroundColor: Colors.green),
          );
          Navigator.pop(context);
        } else if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Алдаа гарлаа: Path шинэчлэхэд алдаа гарлаа'), backgroundColor: Colors.red),
          );
        }
      }

    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Алдаа: $e')),
        );
      }
    }
  }

  // ignore: unused_element
  Widget _buildCorrelationSection() {
    return _DashCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36, height: 36,
                decoration: BoxDecoration(color: const Color(0xFFD1FAE5), borderRadius: BorderRadius.circular(10)),
                child: const Icon(Icons.hub_rounded, size: 18, color: Color(0xFF059669)),
              ),
              const SizedBox(width: 10),
              const Text('Холбоо харах', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Color(0xFF1E293B))),
            ],
          ),
          const SizedBox(height: 14),
          _buildCorrelationSearchSection(),
          const SizedBox(height: 12),
          if (_correlationSearchResults.isNotEmpty && _selectedCorrelationEntity == null)
            _buildCorrelationSearchResults(),
          if (_selectedCorrelationEntity != null) ...[
            _buildSelectedCorrelationEntity(),
            const SizedBox(height: 12),
            if (_isFetchingConnections)
              const Center(child: CircularProgressIndicator(color: Color(0xFF2563EB), strokeWidth: 2.5))
            else if (_entityConnections.isNotEmpty)
              _buildEntityConnectionsList()
            else
              Center(child: Text('Холбоо олдсонгүй', style: TextStyle(color: Colors.grey[500], fontSize: 13))),
          ],
        ],
      ),
    );
  }

  Widget _buildCorrelationSearchSection() {
    final modeLabels = {'brand': 'Брэнд', 'category': 'Ангилал', 'all': 'Бүгд'};
    final modes = ['brand', 'category', 'all'];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _correlationSearchController,
          style: const TextStyle(fontSize: 14, color: Color(0xFF1E293B)),
          decoration: InputDecoration(
            hintText: _getCorrelationSearchHint(),
            hintStyle: TextStyle(color: Colors.grey[400], fontSize: 14),
            prefixIcon: Icon(Icons.search_rounded, color: Colors.grey[400], size: 20),
            filled: true,
            fillColor: const Color(0xFFF8FAFF),
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFF059669), width: 1.5)),
          ),
          onChanged: _performCorrelationSearch,
        ),
        const SizedBox(height: 10),
        Row(
          children: modes.map((m) {
            final isActive = _correlationSearchMode == m;
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: GestureDetector(
                onTap: () => setState(() { _correlationSearchMode = m; _correlationSearchResults = []; _correlationSearchController.clear(); }),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: isActive ? const Color(0xFF059669) : const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(modeLabels[m]!, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: isActive ? Colors.white : const Color(0xFF64748B))),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildCorrelationSearchResults() {
    return SizedBox(
      height: 200,
      child: ListView.separated(
        itemCount: _correlationSearchResults.length,
        separatorBuilder: (_, _) => const Divider(height: 1, color: Color(0xFFE2E8F0)),
        itemBuilder: (context, index) {
          final obj = _correlationSearchResults[index];
          final isBrand = obj.containsKey('brand_name');
          final name = isBrand
              ? (obj['brand_name']?.toString() ?? 'Нэр байхгүй')
              : (obj['cat_name']?.toString() ?? 'Нэр байхгүй');
          return ListTile(
            dense: true,
            contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            leading: _EntityAvatar(obj: obj, isBrand: isBrand),
            title: Text(name, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF1E293B))),
            subtitle: Text(obj['slug'] ?? '', style: TextStyle(fontSize: 11, color: Colors.grey[400])),
            onTap: () {
              setState(() {
                _selectedCorrelationEntity = obj;
                _correlationSearchController.clear();
                _correlationSearchResults = [];
                _fetchEntityConnections();
              });
            },
          );
        },
      ),
    );
  }

  Widget _buildSelectedCorrelationEntity() {
    final isBrand = _selectedCorrelationEntity!.containsKey('brand_name');
    final name = isBrand
        ? (_selectedCorrelationEntity!['brand_name']?.toString() ?? 'Нэр байхгүй')
        : (_selectedCorrelationEntity!['cat_name']?.toString() ?? 'Нэр байхгүй');
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: isBrand ? const Color(0xFF1E293B) : const Color(0xFF2563EB),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          _EntityAvatar(obj: _selectedCorrelationEntity!, isBrand: isBrand, size: 34),
          const SizedBox(width: 12),
          Expanded(child: Text(name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 14))),
          GestureDetector(
            onTap: () => setState(() { _selectedCorrelationEntity = null; _entityConnections = []; }),
            child: Container(
              width: 28, height: 28,
              decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(8)),
              child: const Icon(Icons.close_rounded, color: Colors.white, size: 16),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEntityConnectionsList() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Холбоонууд (${_entityConnections.length})', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF1E293B))),
        const SizedBox(height: 8),
        ..._entityConnections.map((connection) {
          final isBrand = connection.containsKey('brand_name');
          final name = isBrand
              ? (connection['brand_name']?.toString() ?? 'Нэр байхгүй')
              : (connection['cat_name']?.toString() ?? 'Нэр байхгүй');
          final relationType = connection['relation_type'] ?? 'unknown';
          return Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Row(
              children: [
                _EntityAvatar(obj: connection, isBrand: isBrand, size: 32),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF1E293B))),
                      Text(_getRelationTypeLabel(relationType), style: TextStyle(fontSize: 11, color: Colors.grey[500])),
                    ],
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  String _getCorrelationSearchHint() {
    switch (_correlationSearchMode) {
      case 'brand':
        return 'Брэнд хайх...';
      case 'category':
        return 'Ангилал хайх...';
      case 'all':
        return 'Брэнд эсвэл ангилал хайх...';
      default:
        return 'Хайх...';
    }
  }

  String _getRelationTypeLabel(String relationType) {
    switch (relationType) {
      case 'parent':
        return 'Эцэг';
      case 'child':
        return 'Дэд';
      case 'brand_category':
        return 'Брэнд-Ангилал';
      case 'category_brand':
        return 'Ангилал-Брэнд';
      default:
        return relationType;
    }
  }

  Future<void> _performCorrelationSearch(String query) async {
    if (query.isEmpty) {
      setState(() {
        _correlationSearchResults = [];
      });
      return;
    }

    try {
      List<Map<String, dynamic>> results = [];
      if (_correlationSearchMode == 'brand' || _correlationSearchMode == 'all') {
        final brandResults = await BrandService.searchBrands(query);
        results.addAll(brandResults);
      }
      if (_correlationSearchMode == 'category' || _correlationSearchMode == 'all') {
        final categoryResults = await CategoryService.searchCategories(query);
        results.addAll(categoryResults);
      }

      setState(() {
        _correlationSearchResults = results;
      });
    } catch (e) {
      setState(() {
        _correlationSearchResults = [];
      });
    }
  }

  Future<void> _fetchEntityConnections() async {
    if (_selectedCorrelationEntity == null) return;

    setState(() {
      _isFetchingConnections = true;
    });

    try {
      final isBrand = _selectedCorrelationEntity!.containsKey('brand_name');
      final uuid = _selectedCorrelationEntity!['uuid'];

      final connections = await EntityRelationsService.getEntityConnections(
        entityUuid: uuid,
        isBrand: isBrand,
      );

      setState(() {
        _entityConnections = connections;
        _isFetchingConnections = false;
      });
    } catch (e) {
      setState(() {
        _isFetchingConnections = false;
        _entityConnections = [];
      });
    }
  }

  String _getButtonLabel(String type) {
    final typeLabel = type == 'brand' ? 'Брэнд' : 'Ангилал';
    return '$typeLabel $_mode';
  }
}

// ── Private helper widgets ─────────────────────────────────────

class _DashCard extends StatelessWidget {
  final Widget child;
  const _DashCard({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: const [BoxShadow(color: Color(0x0D000000), blurRadius: 12, offset: Offset(0, 3))],
      ),
      child: child,
    );
  }
}

class _ActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  const _ActionButton({required this.label, required this.icon, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(12)),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 16, color: Colors.white),
            const SizedBox(width: 8),
            Flexible(
              child: Text(label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13), overflow: TextOverflow.ellipsis),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final int index;
  final int selected;
  final ValueChanged<int> onTap;
  const _NavItem({required this.icon, required this.label, required this.index, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isSelected = index == selected;
    return GestureDetector(
      onTap: () => onTap(index),
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 72,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              decoration: BoxDecoration(
                color: isSelected ? const Color(0xFFDBEAFE) : Colors.transparent,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Icon(icon, size: 22, color: isSelected ? const Color(0xFF2563EB) : const Color(0xFF94A3B8)),
            ),
            const SizedBox(height: 2),
            Text(label, style: TextStyle(fontSize: 11, fontWeight: isSelected ? FontWeight.w700 : FontWeight.w400, color: isSelected ? const Color(0xFF2563EB) : const Color(0xFF94A3B8))),
          ],
        ),
      ),
    );
  }
}

class _EntityAvatar extends StatelessWidget {
  final Map<String, dynamic> obj;
  final bool isBrand;
  final double size;
  const _EntityAvatar({required this.obj, required this.isBrand, this.size = 30});

  @override
  Widget build(BuildContext context) {
    if (isBrand && obj['logo_url'] != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(size / 2),
        child: Image.network(obj['logo_url'], width: size, height: size, fit: BoxFit.cover, errorBuilder: (_, _, _) => _fallback()),
      );
    }
    return _fallback();
  }

  Widget _fallback() {
    return Container(
      width: size, height: size,
      decoration: BoxDecoration(
        color: isBrand ? const Color(0xFF1E293B) : const Color(0xFFDBEAFE),
        borderRadius: BorderRadius.circular(size / 2),
      ),
      child: Icon(isBrand ? Icons.storefront_rounded : Icons.folder_rounded, size: size * 0.5, color: isBrand ? Colors.white : const Color(0xFF2563EB)),
    );
  }
}

class _StepBadge extends StatelessWidget {
  final int step;
  final String label;
  final bool done;
  const _StepBadge({required this.step, required this.label, this.done = false});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 22, height: 22,
          decoration: BoxDecoration(
            color: done ? const Color(0xFF2563EB) : const Color(0xFFF1F5F9),
            borderRadius: BorderRadius.circular(11),
          ),
          child: Center(
            child: done
                ? const Icon(Icons.check_rounded, size: 12, color: Colors.white)
                : Text('$step', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF64748B))),
          ),
        ),
        const SizedBox(width: 8),
        Text(label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: Color(0xFF1E293B))),
      ],
    );
  }
}

class _BrandResultCard extends StatelessWidget {
  final Map<String, dynamic> brand;
  final String name;
  const _BrandResultCard({required this.brand, required this.name});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: const Color(0xFF1E293B), borderRadius: BorderRadius.circular(12)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (brand['logo_url'] != null)
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: Image.network(brand['logo_url'], width: 24, height: 24, fit: BoxFit.cover, errorBuilder: (_, _, _) => const Icon(Icons.storefront_rounded, color: Colors.white70, size: 22)),
                )
              else
                const Icon(Icons.storefront_rounded, color: Colors.white70, size: 22),
              const SizedBox(width: 6),
              Expanded(child: Text(name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12), maxLines: 1, overflow: TextOverflow.ellipsis)),
            ],
          ),
          const Spacer(),
          Text(brand['slug'] ?? '', style: const TextStyle(color: Colors.white38, fontSize: 10), maxLines: 1, overflow: TextOverflow.ellipsis),
        ],
      ),
    );
  }
}

class _CategoryResultCard extends StatelessWidget {
  final Map<String, dynamic> category;
  final String name;
  const _CategoryResultCard({required this.category, required this.name});

  @override
  Widget build(BuildContext context) {
    final iconMeta = getCategoryIcon(name);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFE2E8F0))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 24, height: 24,
                decoration: BoxDecoration(color: iconMeta.backgroundColor, borderRadius: BorderRadius.circular(6)),
                child: Icon(iconMeta.icon, size: 13, color: iconMeta.iconColor),
              ),
              const SizedBox(width: 6),
              Expanded(child: Text(name, style: const TextStyle(color: Color(0xFF1E293B), fontWeight: FontWeight.w700, fontSize: 12), maxLines: 1, overflow: TextOverflow.ellipsis)),
            ],
          ),
          const Spacer(),
          Text(category['slug'] ?? '', style: TextStyle(color: Colors.grey[400], fontSize: 10), maxLines: 1, overflow: TextOverflow.ellipsis),
          if (category['level'] != null)
            Text('Түвшин ${category['level']}', style: TextStyle(color: Colors.grey[400], fontSize: 10)),
        ],
      ),
    );
  }
}
