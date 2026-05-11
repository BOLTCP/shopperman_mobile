import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shopperman_mobile/services/category_service.dart';

class CategoryNode {
  final String id;
  final String label;
  final Map<String, dynamic> data;
  final List<CategoryNode> children;

  CategoryNode({
    required this.id,
    required this.label,
    required this.data,
    List<CategoryNode>? children,
  }) : children = children ?? [];

  void add(CategoryNode child) {
    children.add(child);
  }
}

class CategoryInfoWidget extends StatefulWidget {
  const CategoryInfoWidget({super.key});

  @override
  State<CategoryInfoWidget> createState() => _CategoryInfoWidgetState();
}

class _CategoryInfoWidgetState extends State<CategoryInfoWidget> {
  final TextEditingController _searchController = TextEditingController();
  List<Map<String, dynamic>> _allCategories = [];
  List<Map<String, dynamic>> _filteredCategories = [];
  List<CategoryNode> _treeNodes = [];
  bool _isLoading = true;
  Set<String> _expandedNodes = {};
  Set<String> _loadedPaths = {}; // Track which paths have been loaded
  bool _isSearchingCategories = true; // Toggle between category and brand search

  @override
  void initState() {
    super.initState();
    _loadCategories();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadCategories() async {
    setState(() => _isLoading = true);
    try {
      final categories = await CategoryService.getCategories();
      
      setState(() {
        _allCategories = categories;
        _filteredCategories = categories;
        _buildTreeNodes();
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ангиллуудыг ачааллахад алдаа гарлаа: $e')),
        );
      }
    }
  }

  void _onSearchChanged() {
    _fetchSearchData();
  }

  Future<void> _fetchSearchData() async {
    final query = _searchController.text.trim().toLowerCase();
    
    if (query.isEmpty) {
      setState(() {
        _filteredCategories = _allCategories;
        debugPrint('Using all ${_allCategories.length} categories for tree');
        _buildTreeNodes();
        _isLoading = false;
      });
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final results = await CategoryService.searchCategories(query);
      debugPrint('Search returned ${results.length} results for query: $query');
      if (mounted) {
        setState(() {
          _filteredCategories = results;
          debugPrint('Setting filtered categories to ${results.length} items');
          _buildTreeNodes();  
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error searching categories: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _buildTreeNodes() {
    final Map<String, CategoryNode> nodeMap = {};
    List<CategoryNode> rootNodes = [];

    debugPrint('=== Building tree from ${_filteredCategories.length} categories ===');

    // First pass: create all nodes
    for (final category in _filteredCategories) {
      final uuid = category['uuid'];
      debugPrint('Processing category: ${category['cat_name']}, UUID: $uuid');
      
      if (uuid == null) {
        debugPrint('Skipping category with null UUID: ${category['cat_name']}');
        continue;
      }
      
      final node = CategoryNode(
        id: uuid,
        label: category['cat_name'] ?? 'Нэр байхгүй',
        data: category,
      );
      nodeMap[uuid] = node;
    }

    // Second pass: build hierarchy using path
    for (final category in _filteredCategories) {
      final uuid = category['uuid'];
      if (uuid == null) {
        debugPrint('Skipping category with null UUID in second pass: ${category['cat_name']}');
        continue;
      }
      
      final node = nodeMap[uuid];
      if (node == null) {
        debugPrint('Node not found for UUID: $uuid');
        continue;
      }
      
      final path = category['path'] as String?;
      debugPrint('Category ${category['cat_name']} has path: $path');
      
      if (path == null || path.isEmpty) {
        // Root node
        rootNodes.add(node);
        debugPrint('Added root node: ${category['cat_name']}');
      } else {
        // Find parent using path
        final pathParts = path.split('.');
        if (pathParts.length > 1) {
          final parentPath = pathParts.sublist(0, pathParts.length - 1).join('.');
          debugPrint('Looking for parent with path: $parentPath');
          
          final parent = _filteredCategories.firstWhere(
            (cat) => cat['path'] == parentPath,
            orElse: () => {},
          );
          
          if (parent.isNotEmpty) {
            final parentUuid = parent['uuid'];
            debugPrint('Found parent UUID: $parentUuid for ${category['cat_name']}');
            
            if (parentUuid != null) {
              final parentNode = nodeMap[parentUuid];
              if (parentNode != null) {
                parentNode.add(node);
                debugPrint('Added child ${category['cat_name']} to parent ${parent['cat_name']}');
              } else {
                debugPrint('Parent node not found in nodeMap for UUID: $parentUuid');
              }
            } else {
              debugPrint('Parent UUID is null for ${category['cat_name']}');
            }
          } else {
            debugPrint('Parent not found for path: $parentPath, adding as root node');
            rootNodes.add(node);
          }
        } else {
          // Single segment path (e.g., "electronics") - treat as root node
          debugPrint('Single segment path: $path, adding as root node');
          rootNodes.add(node);
        }
      }
    }

    setState(() {
      _treeNodes = rootNodes;
      debugPrint('=== Tree built with ${rootNodes.length} root nodes ===');
    });
  }


  
  Widget _buildTreeNode(CategoryNode node) {
    final category = node.data;
    final isExpanded = _expandedNodes.contains(node.id);
    final path = category['path'] as String? ?? '';
    final hasChildren = node.children.isNotEmpty;
    final isRootCategory = path.isEmpty || !path.contains('.');

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: ExpansionTile(
        title: Row(
          children: [
            if (category['icon_url'] != null && category['icon_url']!.isNotEmpty)
              ClipOval(
                child: Image.network(
                  category['icon_url'] ?? '',
                  width: 24,
                  height: 24,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return const Icon(Icons.business, size: 24);
                  },
                ),
              )
            else
              const Icon(Icons.folder, size: 24),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                category['cat_name'] ?? 'Нэр байхгүй',
                style: const TextStyle(fontWeight: FontWeight.w500),
              ),
            ),
            Text(
              'Level ${category['level'] ?? 1}',
              style: const TextStyle(
                fontSize: 12,
                color: Colors.grey,
              ),
            ),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!isRootCategory)
              IconButton(
                icon: const Icon(Icons.arrow_forward_ios, size: 16),
                onPressed: () {
                  context.go('/filtered_page_navigation', extra: {
                    'categoryId': node.id,
                    'categoryName': node.label,
                    'categoryPath': path,
                  });
                },
              ),
            if (hasChildren || path.isNotEmpty)
              Icon(isExpanded ? Icons.expand_less : Icons.expand_more),
          ],
        ),
        onExpansionChanged: (expanded) async {
          if (expanded) {
            setState(() {
              _expandedNodes.add(node.id);
            });
            // Load children when expanded
            await _loadChildrenForNode(node);
          } else {
            setState(() {
              // Recursively clear all expanded states and children
              _clearNodeRecursively(node);
            });
          }
        },
        children: hasChildren
            ? node.children.map((child) => _buildTreeNode(child)).toList()
            : [],
      ),
    );
  }

  void _clearNodeRecursively(CategoryNode node) {
    // Remove this node from expanded set
    _expandedNodes.remove(node.id);
    
    // Recursively clear all children
    for (final child in node.children) {
      _clearNodeRecursively(child);
    }
    
    // Clear children list
    node.children.clear();
  }

  Future<void> _loadChildrenForNode(CategoryNode parentNode) async {
    final parentPath = parentNode.data['path'] as String? ?? '';
    final parentLevel = parentNode.data['level'] as num? ?? 0;
    debugPrint('Loading children for parent path: $parentPath');
    
    try {
      final children = await CategoryService.getChildrenByPath(parentPath, parentLevel);
      
      if (mounted) {
        setState(() {
          // Add loaded children to parent node, avoiding duplicates
          final existingChildIds = parentNode.children.map((child) => child.id).toSet();
          for (final childData in children) {
            final childUuid = childData['uuid'] as String?;
            if (childUuid != null && !existingChildIds.contains(childUuid)) {
              final childNode = CategoryNode(
                id: childUuid,
                label: childData['cat_name'] ?? 'Нэр байхгүй',
                data: childData,
              );
              parentNode.children.add(childNode);
              debugPrint('Added child ${childData['cat_name']} to parent ${parentNode.label}');
            } else {
              debugPrint('Skipping duplicate child ${childData['cat_name']}');
            }
          }
        });
      }
    } catch (e) {
      debugPrint('Error loading children: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ангиллын мэдээлэл'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: ToggleButtons(
                    isSelected: [_isSearchingCategories, !_isSearchingCategories],
                    onPressed: (int index) {
                      setState(() {
                        _isSearchingCategories = index == 0;
                        _searchController.clear();
                        _fetchSearchData();
                      });
                    },
                    children: const [
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: 16),
                        child: Text('Ангилал'),
                      ),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: 16),
                        child: Text('Брэнд'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: _isSearchingCategories ? 'Ангилал хайх...' : 'Брэнд хайх...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _treeNodes.isEmpty
                    ? const Center(
                        child: Text(
                          'Ангилал олдсонгүй',
                          style: TextStyle(fontSize: 16, color: Colors.grey),
                        ),
                      )
                    : ListView.builder(
                        itemCount: _treeNodes.length,
                        itemBuilder: (context, index) {
                          return _buildTreeNode(_treeNodes[index]);
                        },
                      ),
          ),
        ],
      ),
    );
  }
}