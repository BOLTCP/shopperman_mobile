import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shopperman_mobile/admin/admin_profile.dart';
import 'package:shopperman_mobile/services/brand_service.dart';
import 'package:shopperman_mobile/services/category_service.dart';
import 'package:shopperman_mobile/services/entity_relations.dart';
import 'package:shopperman_mobile/admin/widgets/dialouges/dialouges.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  String _mode = 'нэмэх';
  String _modeBrandnCat = 'Брэндийг ангилалруу';
  String _searchMode = 'brand'; // 'brand', 'category', 'all'
  final bool _isRelationSectionExpanded = true;
  final TextEditingController _searchController = TextEditingController();
  int _selectedIndex = 0;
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

  List<Widget> _pages() {
    return [
      _buildDashboardHome(), 
      _buildSearchPage(),
      AdminProfile(adminUuid: _adminUuid!),
    ];
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final state = GoRouterState.of(context);
    if (state.extra is Map<String, dynamic>) {
      _adminUuid = (state.extra as Map<String, dynamic>)['adminUuid'] as String?;
    } else if (state.extra is String?) {
      _adminUuid = state.extra as String?;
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
      appBar: AppBar(
        primary: true,
        elevation: 10,
        backgroundColor: Colors.blue,
        titleTextStyle: TextStyle(color: Colors.white, fontSize: isSmallScreen ? 18 : 20),
        title: Row(
          mainAxisSize: MainAxisSize.max,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Row(
                spacing: isVerySmallScreen ? 2.0 : 4.0,
                children:[
                  Text('shopperman',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: isVerySmallScreen ? 18 : isSmallScreen ? 20 : 24,
                      shadows: [
                        Shadow(
                          color: Colors.black,
                          offset: Offset(1, 1),
                          blurRadius: 1,
                        ),
                      ],
                    ),
                  ),
                  if (!isVerySmallScreen) ...[
                    Column(
                      children: [
                        SizedBox(
                          width: isSmallScreen ? 45 : 50,
                          child: Text('бараа нэмнэ.',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: isSmallScreen ? 10 : 12,
                              shadows: [
                              Shadow(
                                color: Colors.black,
                                offset: Offset(1, 1),
                                blurRadius: 1,
                              ),
                            ],
                            ),
                            softWrap: true,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: EdgeInsets.only(right: isSmallScreen ? 12.0 : 18.0),
            child: Row(
              spacing: isSmallScreen ? 6 : 10,
              children: [
                Container(
                  width: isSmallScreen ? 32 : 40,
                  height: isSmallScreen ? 32 : 40,
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.white),
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(isSmallScreen ? 32 : 40),
                  ),
                  child: IconButton(
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    iconSize: isSmallScreen ? 18 : 24,
                    icon: const Icon(Icons.search),
                    onPressed: () {
                      // Navigate to search
                    },
                  ),
                ),
                Container(
                  width: isSmallScreen ? 32 : 40,
                  height: isSmallScreen ? 32 : 40,
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.white),
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(isSmallScreen ? 32 : 40),
                  ),
                  child: IconButton(
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    iconSize: isSmallScreen ? 18 : 24,
                    icon: const Icon(Icons.notifications_outlined),
                    onPressed: () {
                      context.push('/notifications');
                    },
                  ),
                ),
                Container(
                  width: isSmallScreen ? 32 : 40,
                  height: isSmallScreen ? 32 : 40,
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.white),
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(isSmallScreen ? 32 : 40),
                  ),
                  child: IconButton(
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    iconSize: isSmallScreen ? 18 : 24,
                    icon: const Icon(Icons.shopping_cart_outlined),
                    onPressed: () {
                      context.push('/cart');
                    },
                  ),
                ),
              ],
            ),
          )
        ],
      ),
      body: _pages()[_selectedIndex],
      bottomNavigationBar: BottomNavigationBar(
        selectedItemColor: Colors.blue,
        unselectedIconTheme: IconThemeData(opacity: 0.5),
        selectedIconTheme: IconThemeData(opacity: 1),
        iconSize: 40,
        currentIndex: _selectedIndex,
        onTap: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
        type: BottomNavigationBarType.fixed,
        items:  [
          BottomNavigationBarItem(
            icon: Icon(Icons.home),
            label: 'Нүүр',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.explore),
            label: 'Хайлт',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person),
            label: 'Бүртгэл',
          ),
        ],
      ),
    );
  }

  Widget _buildDashboardHome() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildAddSection(),
          const SizedBox(height: 24),
          _buildSearchSection(),
          _buildSearchResults(),
          const SizedBox(height: 12),
          _buildRelationSection(),
          const SizedBox(height: 24),
          _buildCorrelationSection(),
        ],
      ),
    );
  }

  Widget _buildSearchPage() {
    return const Center(
      child: Text('Хайлт хуудас'),
    );
  }

  Widget _buildAddSection() {
    return Card(
      color: const Color(0xFFEBF5FF),
      borderOnForeground: true,
      elevation: 16,
      shadowColor: Colors.black26,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isSmallScreen = constraints.maxWidth < 400;
            
            return Column(
              children: [
                if (isSmallScreen) ...[
                  // Vertical layout for small screens
                  Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                backgroundColor: const Color(0xFF1A202C),
                                foregroundColor: Colors.white,
                                elevation: 4,
                                shadowColor: Colors.black26,
                                padding: const EdgeInsets.symmetric(vertical: 16),
                              ),
                              onPressed: () {
                                if (_mode == 'нэмэх') {
                                  showAddBrandDialog(context, mounted, _brandNameController, _brandSlugController, _brandLogoUrlController, _brandWebsiteController);
                                } else if (_mode == 'засах') {
                                  showEditBrandDialog(context, mounted, _brandNameController, _brandSlugController, _brandLogoUrlController, _brandWebsiteController, _selectedBrand);
                                } else if (_mode == 'устгах') {
                                  showDeleteBrandDialog(context, mounted, _selectedBrand);
                                }
                              },
                              child: Text(
                                _getButtonLabel('brand'),
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                              ),
                            ),
                          ),
                          SizedBox(width: 10),
                          Expanded(
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                backgroundColor: const Color(0xFF9E9E9E),
                                foregroundColor: Colors.white,
                                elevation: 4,
                                shadowColor: Colors.black26,
                                padding: const EdgeInsets.symmetric(vertical: 16),
                              ),
                              onPressed: () {
                                if (_mode == 'нэмэх') {
                                  showAddCategoryDialog(context, mounted, _categoryNameController, _categorySlugController, _categoryIconUrlController);
                                } else if (_mode == 'засах') {
                                  showEditCategoryDialog(context, mounted, _categoryNameController, _categorySlugController, _categoryIconUrlController, _selectedCategory);
                                } else if (_mode == 'устгах') {
                                  showDeleteCategoryDialog(context, mounted, _selectedCategory);
                                }
                              },
                              child: Text(
                                _getButtonLabel('category'),
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.all(12),
                            ),
                            child: const Icon(Icons.swap_horiz, size: 28),
                            onPressed: () {
                              setState(() {
                                _mode = _mode == 'нэмэх' ? 'засах' : _mode == 'засах' ? 'устгах' : 'нэмэх';
                              });
                            },
                          ),
                          const SizedBox(width: 16),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.all(12),
                            ),
                            child: Icon(_mode == 'нэмэх' ? Icons.add : _mode == 'засах' ? Icons.edit : Icons.delete, size: 28),
                            onPressed: () {
                              setState(() {
                                _mode = _mode == 'нэмэх' ? 'засах' : _mode == 'засах' ? 'устгах' : 'нэмэх';
                              });
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ] else ...[
                  // Horizontal layout for larger screens
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          children: [
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                fixedSize: Size.fromWidth(constraints.maxWidth * 0.4),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                backgroundColor: const Color(0xFF1A202C),
                                foregroundColor: Colors.white,
                                elevation: 4,
                                shadowColor: Colors.black26,
                                padding: const EdgeInsets.symmetric(vertical: 16),
                              ),
                              onPressed: () {
                                if (_mode == 'нэмэх') {
                                  showAddBrandDialog(context, mounted, _brandNameController, _brandSlugController, _brandLogoUrlController, _brandWebsiteController);
                                } else if (_mode == 'засах') {
                                  showEditBrandDialog(context, mounted, _brandNameController, _brandSlugController, _brandLogoUrlController, _brandWebsiteController, _selectedBrand);
                                } else if (_mode == 'устгах') {
                                  showDeleteBrandDialog(context, mounted, _selectedBrand);
                                }
                              },
                              child: Text(
                                _getButtonLabel('brand'),
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                              ),
                            ),
                            const SizedBox(height: 8),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                fixedSize: Size.fromWidth(constraints.maxWidth * 0.4),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                backgroundColor: const Color(0xFF9E9E9E),
                                foregroundColor: Colors.white,
                                elevation: 4,
                                shadowColor: Colors.black26,
                                padding: const EdgeInsets.symmetric(vertical: 16),
                              ),
                              onPressed: () {
                                if (_mode == 'нэмэх') {
                                  showAddCategoryDialog(context, mounted, _categoryNameController, _categorySlugController, _categoryIconUrlController);
                                } else if (_mode == 'засах') {
                                  showEditCategoryDialog(context, mounted, _categoryNameController, _categorySlugController, _categoryIconUrlController, _selectedCategory);
                                } else if (_mode == 'устгах') {
                                  showDeleteCategoryDialog(context, mounted, _selectedCategory);
                                }
                              },
                              child: Text(
                                _getButtonLabel('category'),
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 16),
                      Column(
                        mainAxisSize: MainAxisSize.max,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.grey[300],
                              padding: const EdgeInsets.all(12),
                            ),
                            child: const Icon(Icons.swap_horiz, size: 32),
                            onPressed: () {
                              setState(() {
                                _mode = _mode == 'нэмэх' ? 'засах' : _mode == 'засах' ? 'устгах' : 'нэмэх';
                              });
                            },
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.grey[300],
                              padding: const EdgeInsets.all(12),
                            ),
                            child: Icon(_mode == 'нэмэх' ? Icons.add : _mode == 'засах' ? Icons.edit : Icons.delete, size: 32),
                            onPressed: () {
                              setState(() {
                                _mode = _mode == 'нэмэх' ? 'засах' : _mode == 'засах' ? 'устгах' : 'нэмэх';
                              });
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildSearchSection() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isSmallScreen = constraints.maxWidth < 350;
        return Row(
          children: [
            Expanded(
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: _getSearchHint(),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: isSmallScreen ? 12 : 16,
                    vertical: isSmallScreen ? 8 : 12,
                  ),
                ),
                onChanged: (value) {
                  _fetchSearchData(_searchMode);
                },
              ),
            ),
            SizedBox(width: isSmallScreen ? 8 : 12),
            SizedBox(
              width: isSmallScreen ? 70 : 90,
              height: isSmallScreen ? 40 : 50,
              child: Card(
                child: Center(
                  child: Text(
                    _getSearchModeLabel(),
                    style: TextStyle(
                      fontSize: isSmallScreen ? 10 : 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ),
            SizedBox(width: isSmallScreen ? 8 : 12),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.grey[200],
                minimumSize: Size(isSmallScreen ? 36 : 44, isSmallScreen ? 36 : 44),
                padding: EdgeInsets.all(isSmallScreen ? 8 : 12),
              ),
              onPressed: () {
                setState(() {
                  _searchResults = [];
                  if (_searchMode == 'brand') {
                    _searchMode = 'category';
                  } else if (_searchMode == 'category') {
                    _searchMode = 'all';
                  } else {
                    _searchMode = 'brand';
                  }
                  _searchController.clear();
                });
              },
              child: Icon(Icons.swap_horiz, size: isSmallScreen ? 18 : 20),
            ),
          ],
        );
      },
    );
  }

  String _getSearchHint() {
    switch (_searchMode) {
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

  String _getSearchModeLabel() {
    switch (_searchMode) {
      case 'brand':
        return 'Брэнд';
      case 'category':
        return 'Ангилал';
      case 'all':
        return 'Бүгд';
      default:
        return '';
    }
  }

  Widget _buildSearchResults() {
    if (_isSearching) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (_searchResults.isEmpty && _searchController.text.isNotEmpty) {
      return const Center(
        child: Text('Үр дүн олдсонгүй'),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(top: 8.0),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final screenWidth = constraints.maxWidth;
          final crossAxisCount = screenWidth < 350 ? 1 : screenWidth < 500 ? 2 : 3;
          
          return GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: crossAxisCount,
              childAspectRatio: screenWidth < 350 ? 1.2 : 1.4,
              crossAxisSpacing: screenWidth < 350 ? 8 : 12,
              mainAxisSpacing: screenWidth < 350 ? 8 : 12,
            ),
            itemCount: _searchResults.length,
            itemBuilder: (context, index) {
              final object = _searchResults[index];
              final isBrand = _searchMode == 'brand' ||
                  (_searchMode == 'all' && object.keys.elementAt(1) == 'brand_name');
              final cardColor = isBrand ? const Color(0xFF1A202C) : const Color(0xFF9E9E9E);
              final objectName = _searchMode == 'brand'
                  ? object['brand_name']?.toString() ?? 'Нэр байхгүй'
                  : _searchMode == 'category'
                  ? object['cat_name']?.toString() ?? 'Нэр байхгүй'
                  : _searchMode == 'all' && object.keys.elementAt(2) == 'cat_name'
                  ? object['cat_name']?.toString() ?? 'Нэр байхгүй'
                  : _searchMode == 'all' && object.keys.elementAt(1) == 'brand_name'
                  ? object['brand_name']?.toString() ?? 'Нэр байхгүй'
                  : 'Нэр байхгүй';
          
              return Card(
                elevation: 12,
                shadowColor: Colors.black26,
                child: Container(
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  padding: const EdgeInsets.only(top: 8, bottom: 8, left: 4, right: 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        spacing: 4,
                        children: [
                          if (object['logo_url'] != null)
                            ClipOval(
                            child: Image.network(
                              object['logo_url'],
                              width: 26,
                              height: 32,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) {
                                return const Icon(Icons.business, color: Colors.white, size: 26);
                              },
                            ),
                          )                 
                          else
                          const Icon(Icons.business, color: Colors.white, size: 26),
                          Expanded(
                            child: GestureDetector(
                              onTap: () {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text(objectName), dismissDirection: DismissDirection.down),
                                );
                              },
                              child: Text(
                                objectName,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                                textAlign: TextAlign.center,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text('Slug: ${object['slug'] ?? ''}', style: TextStyle(color: Colors.white)),
                      Text(object['level'].toString() == '1' ? 'parent' : '${object['level'].toString()} child', style: TextStyle(color: Colors.white)),
                      GestureDetector(
                        onTap: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Ангиллын дэлгэрэнгүй зам: ${object['path'] ?? ''}'), dismissDirection: DismissDirection.down),
                          );
                        },
                        child: Text('${object['path'] ?? ''}', style: const TextStyle(fontSize: 12, overflow: TextOverflow.ellipsis, color: Colors.white)),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        }
      ),
    );
  }


  Widget _buildRelationSection() {
    return Card(
      elevation: 8,
      color: const Color(0xFFEBF5FF),
      shadowColor: Colors.black26,
      child: Column(
        children: [
          if (_isRelationSectionExpanded) ...[
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Add category to brand / add brand to cat button
                  Container(
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF141414), Color(0xFF9E9E9E)],
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                      ),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        ElevatedButton.icon(
                          icon: const Icon(Icons.swap_horiz, size: 30, color: Colors.white),
                          label: Text(_modeBrandnCat, style: const TextStyle(color: Colors.white, fontSize: 18)),
                          style: ElevatedButton.styleFrom(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            backgroundColor: Colors.transparent,
                            foregroundColor: Colors.white,
                            shadowColor: Colors.black26,
                            elevation: 4,
                            fixedSize: Size.fromWidth(MediaQuery.of(context).size.width * 0.6),
                            padding: const EdgeInsets.symmetric(vertical: 16),
                          ),
                          onPressed: () {
                            setState(() {
                              _modeBrandnCat = _modeBrandnCat == 'Брэндийг ангилалруу' 
                                  ? 'Ангиллыг брэндрүү' 
                                  : _modeBrandnCat == 'Ангиллыг брэндрүү' 
                                      ? 'Ангиллыг ангилалруу' 
                                      : 'Брэндийг ангилалруу'; 
                            });
                          },
                        ),
                      ],
                    ),
                  ),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      minimumSize: Size(56, 56),
                      padding: EdgeInsets.zero,
                    ),
                    onPressed: () {
                      _showRelationAddDialogue();
                    },
                    child: Icon(Icons.add),
                  )
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _showRelationAddDialogue() {
    // Reset relation state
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
        builder: (context, setDialogState) {
          return AlertDialog(
            title: Text(_modeBrandnCat),
            content: SizedBox(
              width: double.maxFinite,
              child: _buildRelationSearchContent(setDialogState),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text('Цуцлах'),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildRelationSearchContent(StateSetter setDialogState) {
    if (_modeBrandnCat == 'Брэндийг ангилалруу') {
      // Brand to Category
      return _buildBrandToCategoryDialogue(setDialogState);
    } else if (_modeBrandnCat == 'Ангиллыг брэндрүү') {
      // Category to Brand
      return _buildCategoryToBrandDialogue(setDialogState);
    } else if (_modeBrandnCat == 'Ангиллыг ангилалруу') {
      // Category to Category
      return _buildCategoryToCategoryDialogue(setDialogState);
    }
    return const SizedBox();
  }

  Widget _buildBrandToCategoryDialogue(StateSetter setDialogState) {
    // Step 1: Select Brand
    if (_relationSelectedBrand == null) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Алхам 1: Брэнд сонгох', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          _buildRelationSearchSection(setDialogState, 'brand'),
          const SizedBox(height: 16),
          _buildRelationSearchResults(setDialogState, 'brand'),
        ],
      );
    }
    // Step 2: Select Category
    else if (_relationSelectedCategory == null) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Алхам 1: Брэнд сонгогдсон', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          _buildSelectedEntityCard({'name': _relationSelectedBrand!['brand_name'], 'type': 'brand'}),
          const SizedBox(height: 16),
          const Text('Алхам 2: Ангилал сонгох', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          _buildRelationSearchSection(setDialogState, 'category'),
          const SizedBox(height: 16),
          _buildRelationSearchResults(setDialogState, 'category'),
        ],
      );
    }
    // Step 3: Confirm
    else {
      return _buildRelationConfirmDialogue(setDialogState, 'brand_to_category');
    }
  }

  Widget _buildCategoryToBrandDialogue(StateSetter setDialogState) {
    // Step 1: Select Category
    if (_relationSelectedCategory == null) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Алхам 1: Ангилал сонгох', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          _buildRelationSearchSection(setDialogState, 'category'),
          const SizedBox(height: 16),
          _buildRelationSearchResults(setDialogState, 'category'),
        ],
      );
    }
    // Step 2: Select Brand
    else if (_relationSelectedBrand == null) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Алхам 1: Ангилал сонгогдсон', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          _buildSelectedEntityCard({'name': _relationSelectedCategory!['cat_name'], 'type': 'category'}),
          const SizedBox(height: 16),
          const Text('Алхам 2: Брэнд сонгох', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          _buildRelationSearchSection(setDialogState, 'brand'),
          const SizedBox(height: 16),
          _buildRelationSearchResults(setDialogState, 'brand'),
        ],
      );
    }
    // Step 3: Confirm
    else {
      return _buildRelationConfirmDialogue(setDialogState, 'category_to_brand');
    }
  }

  Widget _buildCategoryToCategoryDialogue(StateSetter setDialogState) {
    // Step 1: Select Parent Category
    if (_relationSelectedParentCategory == null) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Алхам 1: Эцэг ангилал сонгох', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          _buildRelationSearchSection(setDialogState, 'category'),
          const SizedBox(height: 16),
          _buildRelationSearchResults(setDialogState, 'category'),
        ],
      );
    }
    // Step 2: Select Child Category
    else if (_relationSelectedChildCategory == null) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Алхам 1: Эцэг ангилал сонгогдсон', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          _buildSelectedEntityCard({'name': _relationSelectedParentCategory!['cat_name'], 'type': 'category'}),
          const SizedBox(height: 16),
          const Text('Алхам 2: Дэд ангилал сонгох', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          _buildRelationSearchSection(setDialogState, 'category'),
          const SizedBox(height: 16),
          _buildRelationSearchResults(setDialogState, 'category'),
        ],
      );
    }
    // Step 3: Confirm
    else {
      return _buildRelationConfirmDialogue(setDialogState, 'category_to_category');
    }
  }

  Widget _buildRelationSearchSection(StateSetter setDialogState, String mode) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isSmallScreen = constraints.maxWidth < 350;
        return Row(
          children: [
            Expanded(
              child: TextField(
                controller: _relationSearchController,
                decoration: InputDecoration(
                  hintText: mode == 'brand' ? 'Брэнд хайх...' : 'Ангилал хайх...',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: isSmallScreen ? 12 : 16,
                    vertical: isSmallScreen ? 8 : 12,
                  ),
                ),
                onChanged: (value) {
                  setDialogState(() {
                    _relationSearchMode = mode;
                  });
                  _performRelationSearch(value, mode, setDialogState);
                },
              ),
            ),
            SizedBox(width: isSmallScreen ? 8 : 12),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.grey[200],
                minimumSize: Size(isSmallScreen ? 36 : 44, isSmallScreen ? 36 : 44),
                padding: EdgeInsets.all(isSmallScreen ? 8 : 12),
              ),
              onPressed: () {
                setDialogState(() {
                  _relationSearchMode = mode;
                });
              },
              child: Icon(Icons.search, size: isSmallScreen ? 18 : 20),
            ),
          ],
        );
      },
    );
  }

  Widget _buildRelationSearchResults(StateSetter setDialogState, String mode) {
    if (_isRelationSearching) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_relationSearchResults.isEmpty && _relationSearchController.text.isNotEmpty) {
      return const Center(child: Text('Үр дүн олдсонгүй'));
    }

    return SizedBox(
      height: 150,
      child: ListView.builder(
        itemCount: _relationSearchResults.length,
        itemBuilder: (context, index) {
          final object = _relationSearchResults[index];
          final isBrand = mode == 'brand';
          final name = isBrand
              ? (object['brand_name']?.toString() ?? 'Нэр байхгүй')
              : (object['cat_name']?.toString() ?? 'Нэр байхгүй');

          return ListTile(
            title: Text(name),
            leading: isBrand
                ? (object['logo_url'] != null
                    ? CircleAvatar(
                        backgroundImage: NetworkImage(object['logo_url']),
                        onBackgroundImageError: (error, stackTrace) {},
                        child: const Icon(Icons.business),
                      )
                    : const CircleAvatar(child: Icon(Icons.business)))
                : const CircleAvatar(child: Icon(Icons.category)),
            onTap: () {
              setDialogState(() {
                if (_relationSearchMode == 'brand') {
                  _relationSelectedBrand = object;
                } else {
                  if (_modeBrandnCat == 'Ангиллыг ангилалруу') {
                    if (_relationSelectedParentCategory == null) {
                      _relationSelectedParentCategory = object;
                    } else {
                      _relationSelectedChildCategory = object;
                    }
                  } else {
                    _relationSelectedCategory = object;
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

  Widget _buildSelectedEntityCard(Map<String, String> entityNamenType) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: entityNamenType['type'] == 'brand' ? const Color(0xFF1A202C) : const Color(0xFF9E9E9E),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          const Icon(Icons.check_circle, color: Colors.white),
          const SizedBox(width: 8),
          Text(
            '${entityNamenType['name']}',
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  Widget _buildRelationConfirmDialogue(StateSetter setDialogState, String relationType) {
    Map<String, String> entity1Name = {};
    Map<String, String> entity2Name = {};

    if (relationType == 'brand_to_category') {
      entity1Name['name'] = _relationSelectedBrand!['brand_name'] ?? 'Нэр байхгүй';
      entity1Name['type'] = 'brand';
      entity2Name['name'] = _relationSelectedCategory!['cat_name'] ?? 'Нэр байхгүй';
      entity2Name['type'] = 'category';
    } else if (relationType == 'category_to_brand') {
      entity1Name['name'] = _relationSelectedCategory!['cat_name'] ?? 'Нэр байхгүй';
      entity1Name['type'] = 'category';
      entity2Name['name'] = _relationSelectedBrand!['brand_name'] ?? 'Нэр байхгүй';
      entity2Name['type'] = 'brand';
    } else if (relationType == 'category_to_category') {
      entity1Name['name'] = _relationSelectedParentCategory!['cat_name'] ?? 'Нэр байхгүй';
      entity1Name['type'] = 'category';
      entity2Name['name'] = _relationSelectedChildCategory!['cat_name'] ?? 'Нэр байхгүй';
      entity2Name['type'] = 'category';
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Дараах холбоог үүсгэхдээ итгэлтэй байна уу?', style: TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 16),
        _buildSelectedEntityCard(entity1Name),
        const SizedBox(height: 8),
        const Center(child: Icon(Icons.arrow_upward)),
        const SizedBox(height: 8),
        _buildSelectedEntityCard(entity2Name),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            ElevatedButton(
              onPressed: () {
                setDialogState(() {
                  // Reset to step 1
                  if (relationType == 'brand_to_category' || relationType == 'category_to_brand') {
                    _relationSelectedBrand = null;
                    _relationSelectedCategory = null;
                  } else {
                    _relationSelectedParentCategory = null;
                    _relationSelectedChildCategory = null;
                  }
                });
              },
              child: const Text('Буцах'),
            ),
            ElevatedButton(
              onPressed: () async {
                await _createRelation(relationType, context);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
              ),
              child: const Text('Баталгаажуулах'),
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

  Widget _buildCorrelationSection() {
    return Card(
      elevation: 8,
      shadowColor: Colors.black26,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Холбоо харилцаа',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            // Search section
            _buildCorrelationSearchSection(),
            const SizedBox(height: 16),
            // Search results
            if (_correlationSearchResults.isNotEmpty && _selectedCorrelationEntity == null)
              _buildCorrelationSearchResults(),
            // Selected entity and its connections
            if (_selectedCorrelationEntity != null) ...[
              _buildSelectedCorrelationEntity(),
              const SizedBox(height: 16),
              if (_isFetchingConnections)
                const Center(child: CircularProgressIndicator())
              else if (_entityConnections.isNotEmpty)
                _buildEntityConnectionsList()
              else
                const Center(child: Text('Холбоо олдсонгүй')),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildCorrelationSearchSection() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isSmallScreen = constraints.maxWidth < 350;
        return Row(
          children: [
            Expanded(
              child: TextField(
                controller: _correlationSearchController,
                decoration: InputDecoration(
                  hintText: _getCorrelationSearchHint(),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: isSmallScreen ? 12 : 16,
                    vertical: isSmallScreen ? 8 : 12,
                  ),
                ),
                onChanged: (value) {
                  _performCorrelationSearch(value);
                },
              ),
            ),
            SizedBox(width: isSmallScreen ? 8 : 12),
            SizedBox(
              width: isSmallScreen ? 70 : 90,
              height: isSmallScreen ? 40 : 50,
              child: Card(
                child: Center(
                  child: Text(
                    _getCorrelationModeLabel(),
                    style: TextStyle(
                      fontSize: isSmallScreen ? 10 : 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ),
            SizedBox(width: isSmallScreen ? 8 : 12),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.grey[200],
                minimumSize: Size(isSmallScreen ? 36 : 44, isSmallScreen ? 36 : 44),
                padding: EdgeInsets.all(isSmallScreen ? 8 : 12),
              ),
              onPressed: () {
                setState(() {
                  if (_correlationSearchMode == 'brand') {
                    _correlationSearchMode = 'category';
                  } else if (_correlationSearchMode == 'category') {
                    _correlationSearchMode = 'all';
                  } else {
                    _correlationSearchMode = 'brand';
                  }
                  _correlationSearchController.clear();
                  _correlationSearchResults = [];
                });
              },
              child: Icon(Icons.swap_horiz, size: isSmallScreen ? 18 : 20),
            ),
          ],
        );
      },
    );
  }

  Widget _buildCorrelationSearchResults() {
    return SizedBox(
      height: 200,
      child: ListView.builder(
        itemCount: _correlationSearchResults.length,
        itemBuilder: (context, index) {
          final object = _correlationSearchResults[index];
          final isBrand = object.containsKey('brand_name');
          final name = isBrand
              ? (object['brand_name']?.toString() ?? 'Нэр байхгүй')
              : (object['cat_name']?.toString() ?? 'Нэр байхгүй');

          return ListTile(
            title: Text(name),
            leading: isBrand
                ? (object['logo_url'] != null
                    ? CircleAvatar(
                        backgroundImage: NetworkImage(object['logo_url']),
                        onBackgroundImageError: (error, stackTrace) {},
                        child: const Icon(Icons.business),
                      )
                    : const CircleAvatar(child: Icon(Icons.business)))
                : const CircleAvatar(child: Icon(Icons.category)),
            onTap: () {
              setState(() {
                _selectedCorrelationEntity = object;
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
    final cardColor = isBrand ? const Color(0xFF1A202C) : const Color(0xFF9E9E9E);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(isBrand ? Icons.business : Icons.category, color: Colors.white, size: 32),
          const SizedBox(width: 12),
          Text(
            name,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
          const Spacer(),
          IconButton(
            icon: const Icon(Icons.close, color: Colors.white),
            onPressed: () {
              setState(() {
                _selectedCorrelationEntity = null;
                _entityConnections = [];
              });
            },
          ),
        ],
      ),
    );
  }

  Widget _buildEntityConnectionsList() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Холбоонууд',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _entityConnections.length,
          itemBuilder: (context, index) {
            final connection = _entityConnections[index];
            final isBrand = connection.containsKey('brand_name');
            final name = isBrand
                ? (connection['brand_name']?.toString() ?? 'Нэр байхгүй')
                : (connection['cat_name']?.toString() ?? 'Нэр байхгүй');
            final relationType = connection['relation_type'] ?? 'unknown';
            final cardColor = isBrand ? const Color(0xFF1A202C) : const Color(0xFF9E9E9E);

            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              color: cardColor,
              child: ListTile(
                title: Text(name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                subtitle: Text(_getRelationTypeLabel(relationType), style: const TextStyle(color: Colors.white70)),
                leading: isBrand
                    ? (connection['logo_url'] != null
                        ? CircleAvatar(
                            backgroundImage: NetworkImage(connection['logo_url']),
                            onBackgroundImageError: (error, stackTrace) {},
                            child: const Icon(Icons.business, color: Colors.white),
                          )
                        : const CircleAvatar(child: Icon(Icons.business, color: Colors.white)))
                    : const CircleAvatar(child: Icon(Icons.category, color: Colors.white)),
              ),
            );
          },
        ),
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

  String _getCorrelationModeLabel() {
    switch (_correlationSearchMode) {
      case 'brand':
        return 'Брэнд';
      case 'category':
        return 'Ангилал';
      case 'all':
        return 'Бүгд';
      default:
        return '';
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
