import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shopperman_mobile/services/category_service.dart';
import 'package:shopperman_mobile/services/category_tree_state.dart';
import 'package:shopperman_mobile/shared/utils/category_icon_delegator.dart';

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
  final void Function(String categoryId, String categoryName, String categoryPath)? onLeafTap;
  const CategoryInfoWidget({super.key, this.onLeafTap});

  @override
  State<CategoryInfoWidget> createState() => _CategoryInfoWidgetState();
}

class _CategoryInfoWidgetState extends State<CategoryInfoWidget> {
  final TextEditingController _searchController = TextEditingController();
  List<Map<String, dynamic>> _allCategories = [];
  List<Map<String, dynamic>> _filteredCategories = [];
  List<CategoryNode> _treeNodes = [];
  bool _isLoading = true;
  final CategoryTreeState _treeState = CategoryTreeState(); // Persistent state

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

    _treeNodes = rootNodes;
  }

  Widget _buildTreeNode(CategoryNode node, {int depth = 0}) {
    final category = node.data;
    final isExpanded = _treeState.isExpanded(node.id);
    final path = (category['path'] as String?) ?? '';
    final isNavigable = path.isNotEmpty;
    final iconMeta = getCategoryIcon(category['slug']);

    final double iconBoxSize = depth == 0 ? 40 : (depth == 1 ? 32 : 26);
    final double iconSize   = depth == 0 ? 21 : (depth == 1 ? 16 : 13);
    final double fontSize   = depth == 0 ? 14 : (depth == 1 ? 13 : 12);
    final FontWeight fontWeight = depth == 0 ? FontWeight.w700 : FontWeight.w500;
    final double leftPad = depth == 0 ? 14 : 14.0 + depth * 18.0;

    final nodeRow = GestureDetector(
      onTap: () async {
        if (isExpanded) {
          _treeState.collapseNode(node.id);
          node.children.clear();
        } else {
          _treeState.expandNode(node.id);
          await _loadChildrenForNode(node);
        }
        if (mounted) setState(() {});
      },
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          leftPad,
          depth == 0 ? 14 : 10,
          14,
          depth == 0 ? 14 : 10,
        ),
        child: Row(
          children: [
            Container(
              width: iconBoxSize,
              height: iconBoxSize,
              decoration: BoxDecoration(
                color: iconMeta.backgroundColor,
                borderRadius: BorderRadius.circular(depth == 0 ? 11 : 8),
              ),
              child: Icon(iconMeta.icon, size: iconSize, color: iconMeta.iconColor),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                category['cat_name'] ?? 'Нэр байхгүй',
                style: TextStyle(
                  fontWeight: fontWeight,
                  fontSize: fontSize,
                  color: Theme.of(context).textTheme.bodyMedium?.color,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (isNavigable) ...[
              GestureDetector(
                onTap: () {
                  if (widget.onLeafTap != null) {
                    widget.onLeafTap!(node.id, node.label, path);
                  } else {
                    context.go('/filtered_page_navigation', extra: {
                      'categoryId': node.id,
                      'categoryName': node.label,
                      'categoryPath': path,
                    });
                  }
                },
                child: Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: Theme.of(context).cardColor,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 12,
                    color: Color(0xFF2563EB),
                  ),
                ),
              ),
              const SizedBox(width: 8),
            ],
            AnimatedRotation(
              turns: isExpanded ? 0.5 : 0,
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeInOut,
              child: Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 22,
                color: Colors.grey[400],
              ),
            ),
          ],
        ),
      ),
    );

    final childrenSection = AnimatedSize(
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeInOut,
      child: isExpanded && node.children.isNotEmpty
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (depth == 0)
                  Divider(height: 1, thickness: 1, color: Theme.of(context).cardColor),
                ...node.children.map((child) => _buildTreeNode(child, depth: depth + 1)),
                if (depth == 0) const SizedBox(height: 6),
              ],
            )
          : const SizedBox.shrink(),
    );

    if (depth == 0) {
      return Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: Theme.of(context).dividerColor,
            width: 1,
          ),
          shape: BoxShape.rectangle,
          boxShadow: [
            BoxShadow(
              color: Theme.of(context).shadowColor,
              blurRadius: 12,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [nodeRow, childrenSection],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [nodeRow, childrenSection],
    );
  }

  Future<void> _loadChildrenForNode(CategoryNode parentNode) async {
    final parentPath = parentNode.data['path'] as String? ?? '';
    final parentLevel = parentNode.data['level'] as num? ?? 0;
    debugPrint('Loading children for parent path: $parentPath');

    try {
      final children = await CategoryService.getChildrenByPath(parentPath, parentLevel);

      if (mounted) {
        setState(() {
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
    return ColoredBox(
      color: Theme.of(context).cardColor,
      child: Column(
        children: [
          // ── Search bar ──────────────────────────────────
          Container(
            color: Theme.of(context).cardColor,
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
            child: TextField(
              controller: _searchController,
              style: TextStyle(fontSize: 14, color: Theme.of(context).textTheme.labelMedium?.color),
              decoration: InputDecoration(
                hintText: 'Ангилал хайх...',
                hintStyle: TextStyle(color: Theme.of(context).textTheme.labelMedium?.color, fontSize: 14),
                prefixIcon: Icon(Icons.search_rounded, color: Colors.grey[400], size: 20),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: Icon(Icons.clear_rounded, size: 18, color: Colors.grey[400]),
                        onPressed: () {
                          _searchController.clear();
                          _fetchSearchData();
                        },
                      )
                    : null,
                filled: true,
                fillColor: Theme.of(context).cardColor,
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFF2563EB), width: 1.5),
                ),
              ),
            ),
          ),
          // ── Category tree ───────────────────────────────
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(
                      color: Color(0xFF2563EB),
                      strokeWidth: 2.5,
                    ),
                  )
                : _treeNodes.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 72,
                              height: 72,
                              decoration: BoxDecoration(
                                color: const Color(0xFFEFF6FF),
                                borderRadius: BorderRadius.circular(36),
                              ),
                              child: const Icon(
                                Icons.folder_open_rounded,
                                size: 32,
                                color: Color(0xFF93C5FD),
                              ),
                            ),
                            const SizedBox(height: 14),
                            const Text(
                              'Ангилал олдсонгүй',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.only(top: 14, bottom: 24),
                        itemCount: _treeNodes.length,
                        itemBuilder: (context, index) =>
                            _buildTreeNode(_treeNodes[index]),
                      ),
          ),
        ],
      ),
    );
  }
}