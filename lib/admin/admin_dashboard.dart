import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shopperman_mobile/admin/admin_profile.dart';
import 'package:shopperman_mobile/services/brand_service.dart';
import 'package:shopperman_mobile/services/category_service.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  String _mode = 'Нэмэх';
  String _modeBrandnCat = 'Брэнд-г ангилалруу';
  String _searchMode = 'brand'; // 'brand', 'category', 'all'
  bool _isRelationSectionExpanded = true;
  bool _isSearchDropdownOpen = false;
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

  void _showAddBrandDialog() {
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

  void _showAddCategoryDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Ангилал нэмэх'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _categoryNameController,
                decoration: const InputDecoration(
                  labelText: 'Ангиллын нэр *',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _categorySlugController,
                decoration: const InputDecoration(
                  labelText: 'Slug',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _categoryIconUrlController,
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
              _categoryNameController.clear();
              _categorySlugController.clear();
              _categoryIconUrlController.clear();
              Navigator.pop(context);
            },
            child: const Text('Болих'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (_categoryNameController.text.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Ангиллын нэр заавал бөглөнө үү')),
                );
                return;
              }

              final result = await CategoryService.addCategory(
                catName: _categoryNameController.text,
                slug: _categorySlugController.text.isEmpty ? null : _categorySlugController.text,
                iconUrl: _categoryIconUrlController.text.isEmpty ? null : _categoryIconUrlController.text,
              );

              if (result != null && mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Ангилал амжилттай нэмэгдлээ')),
                );
                _categoryNameController.clear();
                _categorySlugController.clear();
                _categoryIconUrlController.clear();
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
        print(brandResults);
        print(categoryResults);

        if (mounted) {
          setState(() {
            _searchResults = [...brandResults, ...categoryResults];
            _isSearching = false;
          });
        }
      }
    } catch (e) {
      print('Error searching: $e');
      if (mounted) {
        setState(() {
          _isSearching = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        primary: true,
        elevation: 10,
        backgroundColor: Colors.blue,
        titleTextStyle: TextStyle(color: Colors.white, fontSize: 20),
        title: Row(
          mainAxisSize: MainAxisSize.max,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              spacing: 4.0,
              children:[
                Text('shopperman', 
                  style: TextStyle(
                    color: Colors.white, 
                    fontSize: 24,
                    shadows: [
                      Shadow(
                        color: Colors.black,
                        offset: Offset(1, 1),
                        blurRadius: 1,
                      ),
                    ],
                  ),
                ),
                Column(
                  children: [
                    SizedBox(
                      width: 50,
                      child: Text('бараа нэмнэ.', 
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white, 
                          fontSize: 12,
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
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 18.0),
            child: Row(
              spacing: 10,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.white),
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(40),
                  ),
                  child: IconButton(
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    iconSize: 24, 
                    icon: const Icon(Icons.search),
                    onPressed: () {
                      // Navigate to search
                    },
                  ),
                ),
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.white),
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(40),
                  ),
                  child: IconButton(
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    iconSize: 24, 
                    icon: const Icon(Icons.notifications_outlined),
                    onPressed: () {
                      context.push('/notifications');
                    },
                  ),
                ),
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.white),
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(40),
                  ),
                  child: IconButton(
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    iconSize: 24, 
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
        child: Column(
          children: [
            Row( 
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  spacing: 5,
                  children: [
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        fixedSize: Size.fromWidth(MediaQuery.of(context).size.width * 0.6),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        backgroundColor: Color(0xFF1A202C),
                        foregroundColor: Colors.white,
                        elevation: 4,
                        shadowColor: Colors.black26,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      onPressed: () {
                        if (_mode == 'нэмэх') {
                          _showAddBrandDialog();
                        } else if (_mode == 'засах') {
                          // Handle edit brand
                        } else if (_mode == 'устгах') {
                          // Handle delete brand
                        }
                      },
                      child: Text(
                        _getButtonLabel('brand'),
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                      ),
                    ),
                    const SizedBox(width: 16),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        fixedSize: Size.fromWidth(MediaQuery.of(context).size.width * 0.6),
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
                          _showAddCategoryDialog();
                        } else if (_mode == 'засах') {
                          // Handle edit category
                        } else if (_mode == 'устгах') {
                          // Handle delete category
                        }
                      },
                      child: Text(
                        _getButtonLabel('category'),
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                      ),
                    ),
                  ],
                ),
                Column(
                  mainAxisSize: MainAxisSize.max,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    ElevatedButton(
                      child:
                        Icon(Icons.swap_horiz, size: 40),
                      onPressed: () {
                        setState(() {
                          _mode = _mode == 'нэмэх' ? 'засах' : _mode == 'засах' ? 'устгах' : 'нэмэх';
                        });
                      },
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      child:
                        Icon(_mode == 'нэмэх' ? Icons.add : _mode == 'засах' ? Icons.edit : Icons.delete, size: 40),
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
        ),
      ),
    );
  }

  Widget _buildSearchSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          decoration: BoxDecoration(
            color: Colors.grey[200],
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: TextField(
                  onChanged:(value) async {
                    await _fetchSearchData(_searchMode);
                  },
                  controller: _searchController,
                  decoration: const InputDecoration(
                    fillColor: Color(0xFFE0E0E0),
                    hintText: 'Хайх...',
                    prefixIcon: Icon(Icons.search),
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(right: 8.0),
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.grey[200],
                    fixedSize: const Size(20, 40), 
                  ),
                  child: Icon(_isSearchDropdownOpen ? Icons.expand_less : Icons.expand_more, size: 20),
                  onPressed: () {
                    setState(() {
                      _isSearchDropdownOpen = !_isSearchDropdownOpen;
                    });
                  },
                ),
              ),
            ],
          )
        ),
        if (_isSearchDropdownOpen) ...[
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              boxShadow: [
                BoxShadow(
                  color: Colors.black26,
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              children: [
                _buildSearchToggle('brand', 'Брэнд'),
                const Divider(height: 1),
                _buildSearchToggle('category', 'Ангилал'),
                const Divider(height: 1),
                _buildSearchToggle('all', 'Бүгд'),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildSearchToggle(String mode, String label) {
    return ListTile(
      title: Text(label),
      leading: Radio<String>(
        value: mode,
        groupValue: _searchMode,
        onChanged: (value) {
          setState(() {
            _searchMode = value!;
            _isSearchDropdownOpen = false;
          });
        },
        activeColor: mode == 'brand' || mode == 'all'
            ? const Color(0xFF141414)
            : const Color(0xFF9E9E9E),
      ),
      onTap: () {
        setState(() {
          _searchMode = mode;
          _isSearchDropdownOpen = false;
        });
      },
    );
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
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          childAspectRatio: 1.5,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
        ),
        itemCount: _searchResults.length,
        itemBuilder: (context, index) {
          final object = _searchResults[index];
          return Card(
            elevation: 4,
            shadowColor: Colors.black26,
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFF141414),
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
                        height: 48,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return const Icon(Icons.business, color: Colors.white, size: 48);
                        },
                      ),
                    )
                  else
                    const Icon(Icons.business, color: Colors.white, size: 48),
                  const SizedBox(height: 8),
                  Text(
                    _searchMode == 'brand' 
                    ?
                    object['brand_name']
                    :
                    _searchMode == 'category'
                    ?
                    object['cat_name']
                    :
                    _searchMode == 'all' && object.keys.elementAt(2) == 'cat_name'
                    ? 
                    object['cat_name']
                    :
                    _searchMode == 'all' && object.keys.elementAt(1) == 'brand_name'
                    ? 
                    object['brand_name']
                    :
                    'Нэр байхгүй',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          );
        },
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
                  const SizedBox(height: 16),
                  // Add category to category button
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      fixedSize: Size.fromHeight(62),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      backgroundColor: const Color(0xFF9E9E9E),
                      foregroundColor: Colors.white,
                      elevation: 4,
                      shadowColor: Colors.black26,
                    ),
                    onPressed: () {
                      // Handle add category to category
                    },
                    child: Icon(Icons.add, size: 40),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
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
            // Selected item
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF141414),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Row(
                children: [
                  Icon(Icons.business, color: Colors.white, size: 32),
                  SizedBox(width: 12),
                  Text(
                    'Сонгогдсон брэнд',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            // Correlated items
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _buildCorrelationChip('Брэнд 1', true),
                _buildCorrelationChip('Ангилал 1', false),
                _buildCorrelationChip('Ангилал 2', false),
                _buildCorrelationChip('Брэнд 2', true),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCorrelationChip(String label, bool isBrand) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: isBrand ? const Color(0xFF141414) : const Color(0xFF9E9E9E),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  String _getButtonLabel(String type) {
    final typeLabel = type == 'brand' ? 'Брэнд' : 'Ангилал';
    return '$typeLabel $_mode';
  }
}
