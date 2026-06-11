import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shopperman_mobile/services/guest_service.dart';
import 'package:shopperman_mobile/services/wishlist_service.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:shopperman_mobile/features/catalog/widgets/product_tile.dart';
import 'package:shopperman_mobile/services/storefront_service.dart';

/// Storefront homepage with 4-tab bottom navigation:
///   0 Нүүр        – hero banner + featured + best-sellers
///   1 Бүтээгдэхүүн – searchable product grid (all store products)
///   2 Ангилал      – store-own category list → filtered browse
///   3 Мэдээлэл     – store details (contact, description, plan)
///
/// Passed via GoRouter extra as Map<String, dynamic> (raw store_front row).
class StorefrontHomePage extends StatefulWidget {
  final Map<String, dynamic> storefrontData;
  const StorefrontHomePage({super.key, required this.storefrontData});

  @override
  State<StorefrontHomePage> createState() => _StorefrontHomePageState();
}

class _StorefrontHomePageState extends State<StorefrontHomePage> {
  late final String _uuid;
  late final String _name;

  // ── Bottom nav ────────────────────────────────────────────────────────────
  int _selectedIndex = 0;
  static const _tabTitles = ['Нүүр', 'Бүтээгдэхүүн', 'Ангилал', 'Мэдээлэл'];

  // ── Splash tab (0) ────────────────────────────────────────────────────────
  List<Map<String, dynamic>> _splashProducts = [];
  bool _splashLoading = true;
  Map<String, dynamic>? _selectedCategoryChip;
  List<String> _favouriteProductUuids = [];

  // ── Categories tab (2) ────────────────────────────────────────────────────
  List<Map<String, dynamic>> _storefrontCategories = [];

  // ── Products tab (1) ─────────────────────────────────────────────────────
  List<Map<String, dynamic>> _allProducts = [];
  List<Map<String, dynamic>> _filteredProducts = [];
  bool _productsLoading = false;
  bool _productsLoaded = false;
  final TextEditingController _searchCtrl = TextEditingController();

  // ── Info tab (3) ─────────────────────────────────────────────────────────
  List<Map<String, dynamic>> _members = [];
  bool _membersLoading = false;
  bool _membersLoaded = false;

  @override
  void initState() {
    super.initState();
    _uuid = widget.storefrontData['uuid'] as String;
    _name = widget.storefrontData['store_name'] as String? ??
        widget.storefrontData['business_name'] as String? ?? 'Дэлгүүр';
    _loadSplash();
    _fetchFavourites();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadSplash() async {
    setState(() => _splashLoading = true);
    final results = await Future.wait([
      StorefrontService.getStorefrontProducts(_uuid, limit: 40),
      StorefrontService.getStorefrontCategories(_uuid),
    ]);

    if (mounted) {
      setState(() {
        _splashProducts = results[0];
        _storefrontCategories = results[1];
        _selectedCategoryChip = results[1][0];
        _splashLoading = false;
      });
    }
  }

  Future<void> _fetchFavourites() async {
    if (!GuestService.isLoggedIn) return;
    
    // Load from SharedPreferences first (synchronous-ish)
    final prefs = await SharedPreferences.getInstance();
    final cachedFavs = prefs.getStringList('productUuid');
    if (cachedFavs != null) {
      setState(() => _favouriteProductUuids = cachedFavs);
    }
    
    // Then refresh from API
    try {
      final data = await WishlistService.getWishlist();
      
      final favUuids = data.map((item) => item['product_uuid'] as String).toList();
      setState(() => _favouriteProductUuids = favUuids);
      
      if (_favouriteProductUuids.isNotEmpty) {
        await prefs.setStringList('productUuid', _favouriteProductUuids);
      } else {
        await prefs.remove('productUuid');
      }

    } catch (_) {
      // favourites fetch failed silently
    }
  }

  Future<void> _loadAllProducts() async {
    if (_productsLoaded) return;
    setState(() => _productsLoading = true);
    final products = await StorefrontService.getStorefrontProducts(_uuid, limit: 100);
    if (mounted) {
      setState(() {
        _allProducts = products;
        _filteredProducts = products;
        _productsLoading = false;
        _productsLoaded = true;
      });
    }
  }

  Future<void> _loadMembers() async {
    if (_membersLoaded) return;
    setState(() => _membersLoading = true);
    final members = await StorefrontService.getStorefrontMembers(_uuid);
    if (mounted) {
      setState(() {
        _members = members;
        _membersLoading = false;
        _membersLoaded = true;
      });
    }
  }

  void _onTabTapped(int index) {
    setState(() => _selectedIndex = index);
    if (index == 1 && !_productsLoaded) _loadAllProducts();
    if (index == 3 && !_membersLoaded) _loadMembers();
  }

  void _filterProducts(String q) {
    final query = q.toLowerCase().trim();
    setState(() {
      _filteredProducts = query.isEmpty
          ? _allProducts
          : _allProducts.where((p) =>
              (p['name'] as String? ?? '').toLowerCase().contains(query)).toList();
    });
  }

  void _goToShop({String? categoryId, String? categoryName, String? categoryPath}) {
    context.push(
      '/user_filtered_page_navigation',
      extra: {
        'storefrontUuid': _uuid,
        'storefrontName': _name,
        if (categoryId != null) 'categoryId': categoryId,
        if (categoryName != null) 'categoryName': categoryName,
        if (categoryPath != null) 'categoryPath': categoryPath,
      },
    );
  }

  void _openFullImage(String url, String title, {String? tagline}) {
    Navigator.of(context).push(MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => _FullImageViewer(url: url, title: title, tagline: tagline),
    ));
  }

  // ── Shared AppBar (tabs 1-3) ───────────────────────────────────────────────

  PreferredSizeWidget _storeAppBar(String subtitle) => AppBar(
    backgroundColor: const Color(0xFF1E293B),
    elevation: 0,
    leading: GestureDetector(
      onTap: () => context.pop(),
      child: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 18),
    ),
    title: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(_name, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w800)),
        Text(subtitle, style: const TextStyle(color: Colors.white60, fontSize: 11)),
      ],
    ),
    bottom: PreferredSize(
      preferredSize: const Size.fromHeight(0.5),
      child: Container(height: 0.5, color: Colors.white12),
    ),
  );

  // ── Tab 1: Products ───────────────────────────────────────────────────────

  Widget _buildProductsContent() {
    return Column(
      children: [
        Container(
          color: const Color(0xFF1E293B),
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          child: Container(
            height: 38,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.13),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
            ),
            child: TextField(
              controller: _searchCtrl,
              style: const TextStyle(color: Colors.white, fontSize: 14),
              decoration: InputDecoration(
                hintText: 'Бүтээгдэхүүн хайх…',
                hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.45), fontSize: 13),
                prefixIcon: const Icon(Icons.search_rounded, color: Colors.white54, size: 18),
                suffixIcon: _searchCtrl.text.isNotEmpty
                    ? GestureDetector(
                        onTap: () { _searchCtrl.clear(); _filterProducts(''); },
                        child: const Icon(Icons.close_rounded, color: Colors.white54, size: 18),
                      )
                    : null,
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                isDense: true,
              ),
              onChanged: (v) { setState(() {}); _filterProducts(v); },
            ),
          ),
        ),
        Expanded(
          child: _productsLoading
              ? const Center(child: CircularProgressIndicator(color: Color(0xFF4F46E5), strokeWidth: 2))
              : _filteredProducts.isEmpty
                  ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Icon(Icons.search_off_rounded, size: 48, color: Colors.grey[300]),
                      const SizedBox(height: 12),
                      Text(
                        _searchCtrl.text.isNotEmpty ? 'Илэрц олдсонгүй' : 'Бүтээгдэхүүн байхгүй',
                        style: TextStyle(fontSize: 14, color: Colors.grey[400], fontWeight: FontWeight.w600),
                      ),
                    ]))
                  : _buildGroupedProductsList(),
        ),
      ],
    );
  }

  Widget _buildGroupedProductsList() {
    final grouped = <String, List<Map<String, dynamic>>>{};
    for (final p in _filteredProducts) {
      final key = p['category_path_string'] as String? ?? '';
      grouped.putIfAbsent(key, () => []).add(p);
    }
    final keys = grouped.keys.toList();

    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 32),
      itemCount: keys.length,
      itemBuilder: (_, i) {
        final catPath  = keys[i];
        final products = grouped[catPath]!;
        final catName  = _catNameForPath(catPath);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Row(children: [
                Container(
                  width: 4, height: 16,
                  decoration: BoxDecoration(
                    color: const Color(0xFF4F46E5),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 8),
                Text(catName,
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700,
                    color: Theme.of(context).textTheme.titleMedium?.color)),
                const SizedBox(width: 6),
                Text('(${products.length})',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500,
                    color: Color(0xFF94A3B8))),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: GridView.count(
                physics: const NeverScrollableScrollPhysics(),
                shrinkWrap: true,
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 0.85,
                children: products.map((p) => UserProductBriefDescriptionTile(
                  productData: p,
                  categoryName: catName,
                  onSaleOnly: false,
                  originStorefrontUuid: _uuid,
                  originStorefrontName: _name,
                )).toList(),
              ),
            ),
          ],
        );
      },
    );
  }

  // ── Tab 2: Categories ─────────────────────────────────────────────────────

  Widget _buildCategoriesContent() {
    if (_storefrontCategories.isEmpty) {
      return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.category_outlined, size: 48, color: Colors.grey[300]),
        const SizedBox(height: 12),
        Text('Ангилал байхгүй', style: TextStyle(fontSize: 14, color: Colors.grey[400], fontWeight: FontWeight.w600)),
      ]));
    }
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: _storefrontCategories.length,
      itemBuilder: (_, i) {
        final cat = _storefrontCategories[i];
        final catName = cat['cat_name'] as String? ?? '—';
        final catPath = cat['path_string'] as String?;
        final catUuid = cat['uuid'] as String?;
        return GestureDetector(
          onTap: () => _goToShop(categoryId: catUuid, categoryName: catName, categoryPath: catPath),
          child: Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Theme.of(context).dividerColor.withValues(alpha: 0.6)),
              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 6, offset: const Offset(0, 2))],
            ),
            child: Row(children: [
              Container(
                width: 40, height: 40,
                decoration: BoxDecoration(
                  color: const Color(0xFF4F46E5).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.category_rounded, size: 20, color: Color(0xFF4F46E5)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(catName,
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700,
                      color: Theme.of(context).textTheme.titleMedium?.color)),
                  if (catPath != null)
                    Text(catPath,
                      maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11, color: Theme.of(context).hintColor)),
                ]),
              ),
              Icon(Icons.arrow_forward_ios_rounded, size: 14, color: Theme.of(context).hintColor),
            ]),
          ),
        );
      },
    );
  }

  // ── Tab 3: Info ───────────────────────────────────────────────────────────

  Widget _buildInfoContent() {
    final sf          = widget.storefrontData;
    final thumbUrl    = sf['thumbnail_url'] as String?;
    final bannerUrl   = sf['banner_url'] as String?;
    final contact     = sf['contact'] as String?;
    final email       = sf['email'] as String?;
    final websiteUrl  = sf['website_url'] as String?;
    final description = sf['description'] as String?;
    final tagline     = sf['tagline'] as String?;
    final introVideo  = sf['intro_video_url'] as String?;
    final slug        = sf['slug'] as String?;
    final plan        = (sf['membership_type'] as String? ?? 'starter').toUpperCase();
    final status      = sf['status'] as String? ?? 'active';
    final businessName = sf['business_name'] as String?;
    final createdAt   = (sf['created_at'] as String? ?? '').split('T').first;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

        // ── Store header card ──────────────────────────────────────────────
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Theme.of(context).dividerColor.withValues(alpha: 0.6)),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (bannerUrl != null) ...[              GestureDetector(
                onTap: () => _openFullImage(bannerUrl, _name, tagline: tagline),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: SizedBox(
                    height: 100, width: double.infinity,
                    child: Image.network(bannerUrl, fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF312E81), Color(0xFF4F46E5)],
                            ),
                            borderRadius: BorderRadius.circular(10),
                          ),
                        )),
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              GestureDetector(
                onTap: thumbUrl != null
                    ? () => _openFullImage(thumbUrl, _name, tagline: tagline)
                    : null,
                child: Container(
                  width: 60, height: 60,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF4F46E5), Color(0xFF7C3AED)],
                      begin: Alignment.topLeft, end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: thumbUrl != null
                        ? Image.network(thumbUrl, fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => const Icon(Icons.storefront_rounded, size: 28, color: Colors.white))
                        : const Icon(Icons.storefront_rounded, size: 28, color: Colors.white),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(_name, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800,
                    color: Theme.of(context).textTheme.titleLarge?.color)),
                  if (businessName != null && businessName != _name)
                    Text(businessName, style: TextStyle(fontSize: 12, color: Theme.of(context).hintColor)),
                  const SizedBox(height: 8),
                  Wrap(spacing: 6, children: [
                    _infoBadge(plan, const Color(0xFF7C3AED)),
                    _infoBadge(status.toUpperCase(),
                        status == 'active' ? Colors.green : Colors.orange),
                  ]),
                ]),
              ),
            ]),
          ]),
        ),

        // ── Details card ──────────────────────────────────────────────────
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Theme.of(context).dividerColor.withValues(alpha: 0.6)),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Дэлгүүрийн мэдээлэл',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700,
                color: Theme.of(context).textTheme.titleMedium?.color)),
            const SizedBox(height: 12),
            if (tagline != null && tagline.isNotEmpty)
              _infoRow(Icons.format_quote_rounded, 'Уриа', tagline),
            if (description != null && description.isNotEmpty) ...[              const SizedBox(height: 8),
              _infoSection('Тайлбар', description),
              const SizedBox(height: 4),
            ],
            if (contact != null) _infoRow(Icons.phone_rounded, 'Утас', contact),
            if (email != null) _infoRow(Icons.email_rounded, 'Имэйл', email),
            if (websiteUrl != null) _infoRow(Icons.language_rounded, 'Вэбсайт', websiteUrl),
            if (introVideo != null) ...[              const SizedBox(height: 8),
              _videoPreview(introVideo),
              const SizedBox(height: 4),
            ],
            if (slug != null) _infoRow(Icons.link_rounded, 'Slug', '/$slug'),
            if (createdAt.isNotEmpty) _infoRow(Icons.calendar_today_rounded, 'Нэгдсэн', createdAt),
          ]),
        ),

        // ── Members ───────────────────────────────────────────────────────
        const SizedBox(height: 20),
        Text('Гишүүд', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800,
          color: Theme.of(context).textTheme.titleLarge?.color)),
        const SizedBox(height: 10),
        if (_membersLoading)
          const Center(child: Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: CircularProgressIndicator(color: Color(0xFF4F46E5), strokeWidth: 2),
          ))
        else if (_members.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Text('Гишүүн байхгүй',
              style: TextStyle(fontSize: 13, color: Theme.of(context).hintColor)),
          )
        else
          ..._members.map((m) => _memberCard(m)),

        const SizedBox(height: 28),
      ]),
    );
  }

  Widget _infoBadge(String label, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: color.withValues(alpha: 0.3)),
    ),
    child: Text(label, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: color)),
  );

  Widget _infoRow(IconData icon, String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(children: [
      Icon(icon, size: 16, color: const Color(0xFF4F46E5)),
      const SizedBox(width: 10),
      Text('$label: ', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600,
        color: Theme.of(context).textTheme.titleMedium?.color)),
      Flexible(child: Text(value, style: TextStyle(fontSize: 13, color: Theme.of(context).hintColor))),
    ]),
  );

  String? _extractYouTubeId(String url) {
    final watchMatch = RegExp(r'[?&]v=([^&#/]+)').firstMatch(url);
    if (watchMatch != null) return watchMatch.group(1);
    final shortMatch = RegExp(r'youtu\.be/([^?&#/]+)').firstMatch(url);
    if (shortMatch != null) return shortMatch.group(1);
    final embedMatch = RegExp(r'youtube\.com/embed/([^?&#/]+)').firstMatch(url);
    if (embedMatch != null) return embedMatch.group(1);
    return null;
  }

  Widget _videoPreview(String url) {
    final ytId    = _extractYouTubeId(url);
    final thumbUrl = ytId != null
        ? 'https://img.youtube.com/vi/$ytId/hqdefault.jpg'
        : null;

    return GestureDetector(
      onTap: () async {
        final uri = Uri.tryParse(url);
        if (uri != null) launchUrl(uri, mode: LaunchMode.externalApplication);
      },
      child: Container(
        height: 210,
        width: double.infinity,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: Colors.black,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Stack(fit: StackFit.expand, children: [
          if (thumbUrl != null)
            Image.network(thumbUrl, fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => _videoFallbackBg())
          else
            _videoFallbackBg(),
          Container(
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.32),
            ),
          ),
          Center(
            child: Container(
              width: 64, height: 64,
              decoration: const BoxDecoration(
                color: Color(0xFFFF0000),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 38),
            ),
          ),
          Positioned(
            bottom: 10, right: 10,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.65),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                ytId != null ? 'YouTube' : 'Видео нээх',
                style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600),
              ),
            ),
          ),
          Positioned(
            bottom: 10, left: 10,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.55),
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Text('Тохлоо үзэх',
                style: TextStyle(color: Colors.white, fontSize: 11)),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _videoFallbackBg() => Container(
    color: const Color(0xFF1E293B),
    child: Center(
      child: Column(mainAxisSize: MainAxisSize.min, children: const [
        Icon(Icons.play_circle_outline_rounded, size: 52, color: Colors.white38),
        SizedBox(height: 8),
        Text('Тохлоо үзэх', style: TextStyle(color: Colors.white38, fontSize: 13)),
      ]),
    ),
  );

  Widget _infoSection(String title, String body) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(title, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700,
        color: Theme.of(context).textTheme.titleMedium?.color)),
      const SizedBox(height: 6),
      Text(body, style: TextStyle(fontSize: 13, color: Theme.of(context).hintColor, height: 1.5)),
    ],
  );

  Widget _memberCard(Map<String, dynamic> m) {
    final profile     = m['profile'] as Map<String, dynamic>?;
    final pfpUrl      = profile?['pfp_url'] as String?;
    final nameParts   = [profile?['name'], profile?['surname']]
        .whereType<String>().join(' ').trim();
    final loginName   = profile?['login_name'] as String? ?? '—';
    final displayName = nameParts.isNotEmpty ? nameParts : loginName;
    final role        = (m['role_key'] as String? ?? '—')
        .replaceAll('_', ' ').toUpperCase();
    final isActive    = m['is_active'] as bool? ?? false;
    final joinedAt    = (m['created_at'] as String? ?? '').split('T').first;
    final initial     = displayName.isNotEmpty ? displayName[0].toUpperCase() : '?';
    final phoneNumber = profile?['phone_number'] as String? ?? '—';
    final email       = profile?['email'] as String? ?? '—';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Theme.of(context).dividerColor.withValues(alpha: 0.6)),
      ),
      child: Row(children: [
        Container(
          width: 44, height: 44,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF4F46E5), Color(0xFF7C3AED)],
              begin: Alignment.topLeft, end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: pfpUrl != null
                ? Image.network(pfpUrl, fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Center(
                      child: Text(initial,
                        style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800))))
                : Center(
                    child: Text(initial,
                      style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800))),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(displayName, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700,
              color: Theme.of(context).textTheme.titleMedium?.color)),
            Text('$email / $phoneNumber',
              style: TextStyle(fontSize: 11, color: Theme.of(context).hintColor)),
            const SizedBox(height: 6),
            Wrap(spacing: 6, children: [
              _infoBadge(role, const Color(0xFF4F46E5)),
              _infoBadge(isActive ? 'ИДЭВХТЭЙ' : 'ИДЭВХГҮЙ',
                  isActive ? Colors.green : Colors.orange),
            ]),
          ]),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.person_rounded, size: 14, color: Color(0xFF94A3B8)),
            const SizedBox(height: 4),
            Text(joinedAt,
              style: const TextStyle(fontSize: 10, color: Color(0xFF94A3B8))),
          ],
        ),
      ]),
    );
  }

  // ── Build helpers ─────────────────────────────────────────────────────────

  Widget _heroSection() {
    final bannerUrl = widget.storefrontData['banner_url'] as String?;
    final thumbUrl  = widget.storefrontData['thumbnail_url'] as String?;
    final tagline   = widget.storefrontData['tagline'] as String?;
    final plan      = (widget.storefrontData['membership_type'] as String? ?? 'starter').toLowerCase();

    return SliverAppBar(
      // Scrolls fully off when going down; snaps back when scrolling up.
      expandedHeight: 220,
      collapsedHeight: 0,
      toolbarHeight: 0,
      floating: true,
      snap: true,
      pinned: false,
      backgroundColor: Colors.transparent,
      elevation: 0,
      automaticallyImplyLeading: false,
      flexibleSpace: FlexibleSpaceBar(
        collapseMode: CollapseMode.none,
        background: Stack(
          fit: StackFit.expand,
          children: [
            // Banner / gradient background
            GestureDetector(
              onTap: bannerUrl != null
                  ? () => _openFullImage(bannerUrl, _name, tagline: tagline)
                  : null,
              child: bannerUrl != null
                  ? Image.network(bannerUrl, fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => _gradientBg())
                  : _gradientBg(),
            ),
            // Dark gradient overlay
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Colors.black.withValues(alpha: 0.72)],
                ),
              ),
            ),
            // Back button
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Align(
                  alignment: Alignment.topLeft,
                  child: GestureDetector(
                    onTap: () => context.pop(),
                    child: Container(
                      width: 36, height: 36,
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.35),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 16),
                    ),
                  ),
                ),
              ),
            ),
            // Bottom meta: thumbnail + name + tagline
            Positioned(
              bottom: 16, left: 16, right: 16,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  GestureDetector(
                    onTap: thumbUrl != null
                        ? () => _openFullImage(thumbUrl, _name, tagline: tagline)
                        : null,
                    child: Container(
                      width: 56, height: 56,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Colors.white, width: 2),
                        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.2), blurRadius: 8)],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: thumbUrl != null
                            ? Image.network(thumbUrl, fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => const Icon(Icons.storefront_rounded, size: 28, color: Color(0xFF4F46E5)))
                            : const Icon(Icons.storefront_rounded, size: 28, color: Color(0xFF4F46E5)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(children: [
                          Flexible(
                            child: Text(_name,
                              maxLines: 1, overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900)),
                          ),
                          if (plan == 'pro') ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(colors: [Color(0xFF7C3AED), Color(0xFF4F46E5)]),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Text('PRO', style: TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: Colors.white)),
                            ),
                          ],
                        ]),
                        if (tagline != null)
                          Text(tagline, maxLines: 1, overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: Colors.white.withValues(alpha: 0.75), fontSize: 12)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _gradientBg() => Container(
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft, end: Alignment.bottomRight,
        colors: [Color(0xFF312E81), Color(0xFF4F46E5), Color(0xFF7C3AED)],
      ),
    ),
  );

  Widget _shopNowButton() {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: GestureDetector(
          onTap: () => _goToShop(),
          child: Container(
            height: 50,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF4F46E5), Color(0xFF7C3AED)],
                begin: Alignment.centerLeft, end: Alignment.centerRight,
              ),
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(color: const Color(0xFF4F46E5).withValues(alpha: 0.35), blurRadius: 12, offset: const Offset(0, 4)),
              ],
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.shopping_bag_rounded, color: Colors.white, size: 20),
                SizedBox(width: 8),
                Text('Дэлгүүр хэсэх', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w800)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _categoryChips() {
    if (_storefrontCategories.isEmpty) return const SliverToBoxAdapter(child: SizedBox.shrink());
    return SliverToBoxAdapter(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeader('Ангилалууд'),
          SizedBox(
            height: 36,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemCount: _storefrontCategories.length,
              itemBuilder: (_, i) {
                final cat = _storefrontCategories[i];
                final catName = cat['cat_name'] as String? ?? '—';
                return GestureDetector(
                  onTap: () {
                    setState(() {
                      _selectedCategoryChip = cat;
                    });
                  },
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Container(
                        margin: const EdgeInsets.symmetric(horizontal: 8),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                        decoration: BoxDecoration(
                          color: _selectedCategoryChip?['uuid'] == cat['uuid'] 
                              ? const Color(0xFF4F46E5).withValues(alpha: 0.25)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: _selectedCategoryChip?['uuid'] == cat['uuid'] 
                              ? const Color(0xFF4F46E5).withValues(alpha: 0.25)
                              : Colors.black.withValues(alpha: 0.25)),
                        ),
                        child: Text(catName,
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: _selectedCategoryChip?['uuid'] == cat['uuid'] ? const Color(0xFF4F46E5) : Colors.black87)),
                      ),
                      Positioned(
                        top: -8,   
                        right: 0,  
                        child: Container(
                          padding: const EdgeInsets.all(4), 
                          decoration: BoxDecoration(
                            color: Colors.red, 
                            shape: BoxShape.rectangle,
                            borderRadius: BorderRadius.all(Radius.circular(12)),
                          ),
                          constraints: const BoxConstraints(
                            minHeight: 12,
                            minWidth: 24,
                          ),
                          child: Center(
                            child: Text(
                              _splashProducts.where((product) => product['category_path_string'] == cat['path_string']).length.toString(),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 8,
                                fontWeight: FontWeight.bold,
                              ),
                              textAlign: TextAlign.center,
                              maxLines: 1,
                            ),
                          ),
                        ),
                      ),
                    ],
                  )
                );
              },
            ),
          ),
          const SizedBox(height: 4),
        ],
      ),
    );
  }

  Widget _sectionHeader(String title) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 18, 16, 10),
    child: Text(title,
      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800,
        color: Theme.of(context).textTheme.titleLarge?.color)),
  );

  // ── Helpers for splash category grid ─────────────────────────────────────

  String _catNameForPath(String path) {
    print('$_storefrontCategories');
    final match = _storefrontCategories.where((c) => c['path_string'] == path).toList();
    if (match.isNotEmpty) return match.first['cat_name'] as String? ?? path.split('/').last;
    return path.isEmpty ? 'Бусад' : path.split('/').last;
  }

  String? _catUuidForPath(String path) {
    final match = _storefrontCategories.where((c) => c['path_string'] == path).toList();
    return match.isNotEmpty ? match.first['uuid'] as String? : null;
  }

  Widget _buildCategoryGridSliver() {
    if (_splashProducts.isEmpty) {
      return SliverFillRemaining(
        child: Center(child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.inventory_2_outlined, size: 52, color: Colors.grey[300]),
            const SizedBox(height: 12),
            Text('Бүтээгдэхүүн байхгүй байна',
              style: TextStyle(fontSize: 14, color: Colors.grey[400], fontWeight: FontWeight.w600)),
          ],
        )),
      );
    }

    // Group products by category path
    final grouped = <String, List<Map<String, dynamic>>>{};
    for (final p in _splashProducts) {
      if (p['category_path_string'] == _selectedCategoryChip?['path_string']) {
        final key = p['category_path_string'] as String? ?? '';
        grouped.putIfAbsent(key, () => []).add(p);
      }
    }
    final keys = grouped.keys.toList();

    return SliverList(
      delegate: SliverChildBuilderDelegate(
        (_, i) {
          final catPath  = keys[i];
          final products = grouped[catPath]!;
          final catName  = _catNameForPath(catPath);
          final catUuid  = _catUuidForPath(catPath);
          final preview  = products.take(4).toList();

          return Padding(
            padding: const EdgeInsets.only(bottom: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Category header
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: Row(children: [
                    Container(
                      width: 4, height: 16,
                      decoration: BoxDecoration(
                        color: const Color(0xFF4F46E5),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(catName,
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700,
                        color: Theme.of(context).textTheme.titleMedium?.color)),
                    const SizedBox(width: 6),
                    Text('(${products.length})',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: Color(0xFF94A3B8))),
                    const Spacer(),
                    if (products.length > 4)
                      GestureDetector(
                        onTap: () => _goToShop(categoryId: catUuid, categoryName: catName, categoryPath: catPath),
                        child: Text('Бүгдийг үзэх >',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700,
                            color: Theme.of(context).colorScheme.primary)),
                      ),
                  ]),
                ),
                // Product 2-column grid (up to 4 items)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: GridView.count(
                    physics: const NeverScrollableScrollPhysics(),
                    shrinkWrap: true,
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 0.85,
                    children: preview.map((p) => UserProductBriefDescriptionTile(
                      productData: p,
                      categoryName: catName,
                      onSaleOnly: false,
                      originStorefrontUuid: _uuid,
                      originStorefrontName: _name,
                      isInitiallyFavourited: _favouriteProductUuids.contains(p['uuid']),
                    )).toList(),
                  ),
                ),
              ],
            ),
          );
        },
        childCount: keys.length,
      ),
    );
  }

  // ── Splash tab body ───────────────────────────────────────────────────────

  Widget _buildSplashContent() {
    if (_splashLoading) {
      return const Center(child: CircularProgressIndicator(color: Color(0xFF4F46E5), strokeWidth: 2.5));
    }
    return RefreshIndicator(
      onRefresh: _loadSplash,
      child: CustomScrollView(
        slivers: [
          _heroSection(),
          _categoryChips(),
          _buildCategoryGridSliver(),
          const SliverToBoxAdapter(child: SizedBox(height: 32)),
        ],
      ),
    );
  }

  // ── Main build ────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final bodies = [
      _buildSplashContent(),
      _buildProductsContent(),
      _buildCategoriesContent(),
      _buildInfoContent(),
    ];

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: _selectedIndex == 0
          ? null
          : _storeAppBar(_tabTitles[_selectedIndex]),
      body: IndexedStack(
        index: _selectedIndex,
        children: bodies,
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          boxShadow: [BoxShadow(color: Color(0x15000000), blurRadius: 16, offset: Offset(0, -2))],
        ),
        child: BottomNavigationBar(
          backgroundColor: Theme.of(context).cardColor,
          selectedItemColor: const Color(0xFF4F46E5),
          unselectedItemColor: const Color(0xFF94A3B8),
          selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 11),
          unselectedLabelStyle: const TextStyle(fontSize: 11),
          selectedIconTheme: const IconThemeData(size: 26),
          unselectedIconTheme: const IconThemeData(size: 22),
          elevation: 0,
          currentIndex: _selectedIndex,
          onTap: _onTabTapped,
          type: BottomNavigationBarType.fixed,
          items: [
            BottomNavigationBarItem(icon: Icon(Icons.home_rounded),       label: widget.storefrontData['store_name']),
            BottomNavigationBarItem(icon: Icon(Icons.inventory_2_rounded), label: 'Бүтээгдэхүүн'),
            BottomNavigationBarItem(icon: Icon(Icons.category_rounded),    label: 'Ангилал'),
            BottomNavigationBarItem(icon: Icon(Icons.info_outline_rounded),label: 'Мэдээлэл'),
          ],
        ),
      ),
    );
  }
}

// ── Full-image viewer ───────────────────────────────────────────────────────────

class _FullImageViewer extends StatelessWidget {
  final String url;
  final String title;
  final String? tagline;
  const _FullImageViewer({required this.url, required this.title, this.tagline});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        elevation: 0,
        title: Text(title,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
      ),
      body: Column(children: [
        Expanded(
          child: InteractiveViewer(
            minScale: 0.5,
            maxScale: 4.0,
            child: Center(
              child: Image.network(
                url,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => const Icon(
                  Icons.broken_image_outlined, size: 64, color: Colors.white38),
              ),
            ),
          ),
        ),
        if (tagline case final t? when t.isNotEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 40),
            color: const Color(0xFF0F0F1A),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Icon(Icons.format_quote_rounded, color: Color(0xFF7C3AED), size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  t,
                  style: const TextStyle(
                    color: Colors.white70, fontSize: 14,
                    fontStyle: FontStyle.italic, height: 1.5,
                  ),
                ),
              ),
            ]),
          ),
      ]),
    );
  }
}

