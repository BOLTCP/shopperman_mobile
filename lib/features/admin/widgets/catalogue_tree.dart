import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shopperman_mobile/services/category_service.dart';
import 'package:shopperman_mobile/services/category_tree_state.dart';
import 'package:shopperman_mobile/shared/utils/category_icon_delegator.dart';
import 'package:shopperman_mobile/services/storefront_service.dart';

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
  final Map<String, List<Map<String, dynamic>>> _inheritingSfData = {};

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
      if (mounted) {
        setState(() {
          _filteredCategories = results;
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


    // First pass: create all nodes
    for (final category in _filteredCategories) {
      final uuid = category['uuid'];
      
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
        continue;
      }
      
      final node = nodeMap[uuid];
      if (node == null) {
        continue;
      }
      
      final path = category['path'] as String?;
      
      if (path == null || path.isEmpty) {
        // Root node
        rootNodes.add(node);
      } else {
        // Find parent using path
        final pathParts = path.split('.');
        if (pathParts.length > 1) {
          final parentPath = pathParts.sublist(0, pathParts.length - 1).join('.');
          
          final parent = _filteredCategories.firstWhere(
            (cat) => cat['path'] == parentPath,
            orElse: () => {},
          );
          
          if (parent.isNotEmpty) {
            final parentUuid = parent['uuid'];
            
            if (parentUuid != null) {
              final parentNode = nodeMap[parentUuid];
              if (parentNode != null) {
                parentNode.add(node);
              } else {
                debugPrint('Parent node not found in nodeMap for UUID: $parentUuid');
              }
            } else {
              debugPrint('Parent UUID is null for ${category['cat_name']}');
            }
          } else {
            rootNodes.add(node);
          }
        } else {
          // Single segment path (e.g., "electronics") - treat as root node
          rootNodes.add(node);
        }
      }
    }

    _treeNodes = rootNodes;
  }

  Widget _buildTreeNode(CategoryNode node) {
    final category = node.data;
    final isExpanded = _treeState.isExpanded(node.id);
    final path = (category['path'] as String?) ?? '';
    final isNavigable = path.isNotEmpty;
    final iconMeta = getCategoryIcon(category['slug']);

    final nodeRow = GestureDetector(
      onTap: () async {
        if (isExpanded) {
          _treeState.collapseNode(node.id);
          node.children.clear();
          _inheritingSfData.remove(node.id);
        } else {
          _treeState.expandNode(node.id);
          await _loadChildrenForNode(node);
        }
        if (mounted) setState(() {});
      },
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 15, 14, 14),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: iconMeta.backgroundColor,
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(iconMeta.icon, size: 22, color: iconMeta.iconColor),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                category['cat_name'] ?? 'Нэр байхгүй',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14.5,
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
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: iconMeta.iconColor.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 13,
                    color: iconMeta.iconColor,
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
                size: 26,
                color: isExpanded ? iconMeta.iconColor : Colors.grey[400],
              ),
            ),
          ],
        ),
      ),
    );

    final childrenSection = AnimatedSize(
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeInOut,
      child: isExpanded && node.children.isNotEmpty
          ? _buildChipGrid(node, iconMeta)
          : const SizedBox.shrink(),
    );

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: iconMeta.iconColor.withOpacity(0.15),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 3,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          children: [
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: Container(
                height: 3,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      iconMeta.iconColor,
                      iconMeta.iconColor.withOpacity(0.55),
                    ],
                  ),
                ),
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 3),
                nodeRow,
                childrenSection,
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChipGrid(CategoryNode parentNode, CategoryIconMeta parentIconMeta) {
    final expandedChildren = parentNode.children
        .where((c) => _treeState.isExpanded(c.id) && c.children.isNotEmpty)
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: 1,
          color: parentIconMeta.iconColor.withOpacity(0.12),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: parentNode.children.map(_buildDepth1Chip).toList(),
          ),
        ),
        for (final expandedChild in expandedChildren) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
            child: _buildDepth2Section(expandedChild),
          ),
          _buildSfInheritedSection(expandedChild.id),
        ],
        _buildSfInheritedSection(parentNode.id),
        const SizedBox(height: 10),
      ],
    );
  }

  Widget _buildDepth1Chip(CategoryNode node) {
    final iconMeta = getCategoryIcon(node.data['slug']);
    final path = (node.data['path'] as String?) ?? '';
    final isNavigable = path.isNotEmpty;
    final isExpanded = _treeState.isExpanded(node.id);

    return GestureDetector(
      onTap: () async {
        if (isExpanded) {
          _treeState.collapseNode(node.id);
          node.children.clear();
          _inheritingSfData.remove(node.id);
        } else {
          _treeState.expandNode(node.id);
          await _loadChildrenForNode(node);
        }
        if (mounted) setState(() {});
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
        padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
        decoration: BoxDecoration(
          color: isExpanded
              ? iconMeta.iconColor.withOpacity(0.16)
              : iconMeta.backgroundColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: iconMeta.iconColor.withOpacity(isExpanded ? 0.45 : 0.2),
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(iconMeta.icon, size: 14, color: iconMeta.iconColor),
            const SizedBox(width: 6),
            Text(
              node.label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: iconMeta.iconColor,
              ),
            ),
            if (isNavigable) ...[
              const SizedBox(width: 5),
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
                child: Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 9,
                  color: iconMeta.iconColor.withOpacity(0.6),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildDepth2Section(CategoryNode depth1Node) {
    final iconMeta = getCategoryIcon(depth1Node.data['slug']);
    return Container(
      decoration: BoxDecoration(
        color: iconMeta.iconColor.withOpacity(0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: iconMeta.iconColor.withOpacity(0.12)),
      ),
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(iconMeta.icon, size: 11, color: iconMeta.iconColor.withOpacity(0.7)),
              const SizedBox(width: 5),
              Text(
                depth1Node.label,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: iconMeta.iconColor.withOpacity(0.75),
                  letterSpacing: 0.2,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: depth1Node.children.map(_buildDepth2Chip).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildDepth2Chip(CategoryNode node) {
    final iconMeta = getCategoryIcon(node.data['slug']);
    final path = (node.data['path'] as String?) ?? '';

    return GestureDetector(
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
        padding: const EdgeInsets.fromLTRB(9, 6, 9, 6),
        decoration: BoxDecoration(
          color: iconMeta.backgroundColor,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: iconMeta.iconColor.withOpacity(0.18)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(iconMeta.icon, size: 12, color: iconMeta.iconColor),
            const SizedBox(width: 4),
            Text(
              node.label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: iconMeta.iconColor,
              ),
            ),
          ],
        ),
      ),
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

    try {
      final sfData = await StorefrontService.getStorefrontsInheritingCategory(parentNode.id);
      if (mounted && sfData.isNotEmpty) {
        setState(() {
          _inheritingSfData[parentNode.id] = sfData;
        });
      }
    } catch (e) {
      debugPrint('Error loading SF-inherited categories: $e');
    }
  }

  Widget _buildSfInheritedSection(String nodeId) {
    final sfGroups = _inheritingSfData[nodeId];
    if (sfGroups == null || sfGroups.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: 1,
          margin: const EdgeInsets.fromLTRB(12, 4, 12, 0),
          color: const Color(0xFF7C3AED).withOpacity(0.12),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: const Color(0xFF7C3AED).withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFF7C3AED).withOpacity(0.2)),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.storefront_rounded, size: 11, color: Color(0xFF7C3AED)),
                SizedBox(width: 4),
                Text(
                  'Дэлгүүрийн ангилал',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF7C3AED),
                  ),
                ),
              ],
            ),
          ),
        ),
        for (final sfGroup in sfGroups) _buildSfGroup(sfGroup),
      ],
    );
  }

  Widget _buildSfGroup(Map<String, dynamic> sfGroup) {
    final sfUuid = sfGroup['storefrontUuid'] as String? ?? '';
    final sfName = sfGroup['storefrontName'] as String? ?? sfUuid;
    final thumbnail = sfGroup['storefrontThumbnail'] as String?;
    final categories = (sfGroup['categories'] as List).cast<Map<String, dynamic>>();

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: () => context.push('/storefront_home', extra: {
              'uuid': sfUuid,
              'store_name': sfName,
              'thumbnail_url': thumbnail,
            }),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    color: const Color(0xFF7C3AED).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: thumbnail != null && thumbnail.isNotEmpty
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: Image.network(
                            thumbnail,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => const Icon(
                              Icons.storefront_rounded,
                              size: 11,
                              color: Color(0xFF7C3AED),
                            ),
                          ),
                        )
                      : const Icon(Icons.storefront_rounded, size: 11, color: Color(0xFF7C3AED)),
                ),
                const SizedBox(width: 6),
                Text(
                  sfName,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF7C3AED),
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(Icons.arrow_forward_ios_rounded, size: 9, color: Color(0xFF7C3AED)),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: categories
                .map((cat) => _buildSfCategoryChip(cat, sfUuid, sfName))
                .toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildSfCategoryChip(
    Map<String, dynamic> cat,
    String sfUuid,
    String sfName,
  ) {
    return GestureDetector(
      onTap: () => context.push('/user_filtered_page_navigation', extra: {
        'categoryId': cat['uuid'] as String? ?? '',
        'categoryName': cat['cat_name'] as String? ?? '',
        'categoryPath': cat['path_string'] as String?,
        'storefrontUuid': sfUuid,
        'storefrontName': sfName,
      }),
      child: Container(
        padding: const EdgeInsets.fromLTRB(9, 6, 9, 6),
        decoration: BoxDecoration(
          color: const Color(0xFF7C3AED).withOpacity(0.08),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFF7C3AED).withOpacity(0.2)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.storefront_rounded, size: 11, color: Color(0xFF7C3AED)),
            const SizedBox(width: 4),
            Text(
              cat['cat_name'] as String? ?? '—',
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: Color(0xFF7C3AED),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ColoredBox(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: Column(
        children: [
          // ── Search bar ──────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF6366F1).withOpacity(isDark ? 0.18 : 0.08),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: TextField(
                controller: _searchController,
                style: TextStyle(fontSize: 14, color: Theme.of(context).textTheme.labelMedium?.color),
                decoration: InputDecoration(
                  hintText: 'Ангилал хайх...',
                  hintStyle: TextStyle(color: Theme.of(context).textTheme.labelMedium?.color?.withOpacity(0.5), fontSize: 14),
                  prefixIcon: Container(
                    margin: const EdgeInsets.all(10),
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: const Color(0xFF6366F1).withOpacity(0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.search_rounded, color: Color(0xFF6366F1), size: 18),
                  ),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: Container(
                            width: 22,
                            height: 22,
                            decoration: BoxDecoration(
                              color: Colors.grey.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Icon(Icons.close_rounded, size: 14, color: Colors.grey[500]),
                          ),
                          onPressed: () {
                            _searchController.clear();
                            _fetchSearchData();
                          },
                        )
                      : null,
                  filled: true,
                  fillColor: Theme.of(context).cardColor,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: Theme.of(context).dividerColor),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: Theme.of(context).dividerColor),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: Color(0xFF6366F1), width: 1.8),
                  ),
                ),
              ),
            ),
          ),
          // ── Category tree ───────────────────────────────
          Expanded(
            child: _isLoading
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: const Padding(
                            padding: EdgeInsets.all(14),
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2.5,
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        const Text(
                          'Ачааллаж байна...',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFF6366F1),
                          ),
                        ),
                      ],
                    ),
                  )
                : _treeNodes.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 80,
                              height: 80,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    const Color(0xFF6366F1).withOpacity(0.15),
                                    const Color(0xFF8B5CF6).withOpacity(0.08),
                                  ],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                borderRadius: BorderRadius.circular(24),
                                border: Border.all(
                                  color: const Color(0xFF6366F1).withOpacity(0.2),
                                ),
                              ),
                              child: const Icon(
                                Icons.folder_open_rounded,
                                size: 34,
                                color: Color(0xFF6366F1),
                              ),
                            ),
                            const SizedBox(height: 16),
                            const Text(
                              'Ангилал олдсонгүй',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF6366F1),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Өөр түлхүүр үгээр хайна уу',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey[400],
                              ),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.only(top: 8, bottom: 24),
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