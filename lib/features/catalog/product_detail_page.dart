import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:shopperman_mobile/services/cart_service.dart';
import 'package:shopperman_mobile/services/guest_service.dart';
import 'package:shopperman_mobile/services/product_service.dart';
import 'package:shopperman_mobile/services/wishlist_service.dart';
import 'package:shopperman_mobile/services/review_service.dart';
import 'package:shopperman_mobile/features/catalog/widgets/product_tile.dart';
import 'package:shopperman_mobile/features/catalog/widgets/product_offers_comparator.dart';
import 'package:shopperman_mobile/services/storefront_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ProductDetailPage extends StatefulWidget {
  final Map<String, dynamic> productData;
  final String categoryName;

  /// If the user navigated here from a storefront homepage, pass the storefront's
  /// UUID and display name so the comparator can highlight it and a banner can
  /// offer a quick "back to store" shortcut.
  final String? originStorefrontUuid;
  final String? originStorefrontName;

  const ProductDetailPage({
    super.key,
    required this.productData,
    required this.categoryName,
    this.originStorefrontUuid,
    this.originStorefrontName,
  });

  @override
  State<ProductDetailPage> createState() => _ProductDetailPageState();
}

class _ProductDetailPageState extends State<ProductDetailPage> {
  // ── Controllers ─────────────────────────────────────────
  final PageController _imgController = PageController();
  final ScrollController _scrollCtrl = ScrollController();

  // ── State ───────────────────────────────────────────────
  int _imgIndex = 0;
  int _qty = 1;
  bool _isFav = false;
  bool _wishlistLoading = false;
  List<Map<String, dynamic>> _reviews = [];
  Map<String, dynamic> _ratingSummary = {'average': 0.0, 'count': 0, 'distribution': <int, int>{}};
  bool _reviewsLoading = true;
  bool _showFloater = false;
  bool _descExpanded = false;
  List<String> _images = [];
  List<Map<String, dynamic>> _related = [];
  bool _relatedLoading = true;
  List<String> _itemsFav = [];
  bool? productIsFavoutire = false;
  bool itemAdded = false;

  // Resolved display data
  String? _resolvedCategoryName;
  Map<String, dynamic>? _publisherStorefront;
  String? _resolvedStorefrontUuid;

  // ── Parsed fields ───────────────────────────────────────
  late final Map<String, dynamic> _p;
  late final String _name;
  late final double _base;
  late final double? _disc;
  late final int _discPct;
  late final String? _brandName;
  late final String? _brandLogo;
  late final String? _sku;
  late final String? _categoryPath;
  late final Map<String, dynamic> _specs;
  int _stockQuantity = 0;

  @override
  void initState() {
    super.initState();
    _p = widget.productData;
    _name = (_p['name'] as String?) ?? 'Нэр байхгүй';
    _base = ((_p['base_price'] as num?) ?? 0).toDouble();
    _disc = (_p['discount_price'] as num?)?.toDouble();
    _discPct = (_disc != null && _base > 0)
        ? ((_base - _disc) / _base * 100).round()
        : 0;
    final brands = _p['brands'] as Map<String, dynamic>?;
    _brandName = brands?['brand_name'] as String?;
    _brandLogo = brands?['slug'] as String?;
    _sku = _p['sku'] as String?;
    _categoryPath = _p['category_path_string'] as String?;
    _specs = (_p['specs'] as Map<String, dynamic>?) ?? {};
    _stockQuantity = (_p['stock_quantity'] as num?)?.toInt() ?? 0;
    productIsFavoutire = _itemsFav.contains(_p['uuid'] as String?);

    // Images
    final raw = _p['images_url'];
    if (raw is List && raw.isNotEmpty) {
      _images = raw.map((e) => e.toString()).toList();
    } else if (_p['thumbnail_url'] != null) {
      _images = [_p['thumbnail_url'] as String];
    }

    _scrollCtrl.addListener(_onScroll);
    _loadRelated();
    _checkWishlist();
    _loadReviews();
    _fetchFavourites();
    _fetchStock();
    _loadCategoryName();
    _loadPublisher();
  }

  Future<void> _loadCategoryName() async {
    if (_p['categoryName'] != null) {
      setState(() => _resolvedCategoryName = _p['categoryName'] as String);
      return;
    } else {
      final path = _categoryPath;
      if (path == null || path.isEmpty) return;
      final db = Supabase.instance.client;
      final res = await db
          .from('categories')
          .select('cat_name')
          .eq('path_string', path)
          .maybeSingle();
      if (res != null && res['cat_name'] != null && mounted) {
        setState(() => _resolvedCategoryName = res['cat_name'] as String);
      }
    }
  }

  Future<void> _loadPublisher() async {
    String? sfUuid = widget.originStorefrontUuid
        ?? (_p['created_by_storefront_uuid'] as String?)
        ?? (_p['originStorefrontUuid'] as String?);

    // Fallback: product data may not carry created_by_storefront_uuid
    // (e.g. manually constructed productData from cart/wishlist). Fetch from DB.
    if (sfUuid == null) {
      final productUuid = _p['uuid'] as String?;
      if (productUuid != null && productUuid.isNotEmpty) {
        try {
          final row = await Supabase.instance.client
              .from('products')
              .select('created_by_storefront_uuid')
              .eq('uuid', productUuid)
              .maybeSingle();
          sfUuid = row?['created_by_storefront_uuid'] as String?;
        } catch (_) {}
      }
    }

    if (sfUuid == null) return;

    // Expose UUID immediately so the hero container renders before full data loads
    if (mounted) setState(() => _resolvedStorefrontUuid = sfUuid);

    final sf = await StorefrontService.getStorefrontByUuid(sfUuid);
    if (sf != null && mounted) setState(() => _publisherStorefront = sf);
  }

  Future<void> _refreshData() async {
    final productUuid = _p['uuid'] as String?;
    if (productUuid == null || productUuid.isEmpty) return;
    try {
      final stock = await ProductService.getProductStock(productUuid: productUuid);
      if (mounted) setState(() => _stockQuantity = stock);
    } catch (_) {}
  }

  Future<void> _fetchStock() async {
    try {

      final stock = await ProductService.getProductStock(
        productUuid: _p['uuid'] as String,
      );

      if (mounted) setState(() => _stockQuantity = stock);

    } catch (e) {
      debugPrint(e.toString());
    }
  }

  Future<void> _fetchFavourites() async {
    if (!GuestService.isLoggedIn) return;
    try {
      final data = await WishlistService.getWishlist();
      
      if (mounted) setState(() { _itemsFav = data.map((item) => item['product_uuid'] as String).toList(); });
    } catch (_) {
      // favourites fetch failed silently
    }
  }

  void _onScroll() {
    final show = _scrollCtrl.offset > 500;
    if (show != _showFloater) setState(() => _showFloater = show);
  }

  Future<void> _checkWishlist() async {
    if (!GuestService.isLoggedIn) return;
    try {
      final inList = await WishlistService.isInWishlist(_p['uuid'] as String);
      if (mounted) setState(() => _isFav = inList);
    } catch (_) {}
  }

  Future<void> _toggleWishlist() async {
    if (!GuestService.requireAuth(context, message: 'Хүслийн жагсаалт ашиглахын тулд нэвтэрнэ үү.')) return;
    if (_wishlistLoading) return;
    setState(() => _wishlistLoading = true);
    try {
      await WishlistService.toggleWishlist(_p['uuid'] as String);
      if (mounted) setState(() => _isFav = !_isFav);
    } catch (_) {}
    if (mounted) setState(() => _wishlistLoading = false);
  }

  Future<void> _loadReviews() async {
    try {
      final reviews = await ReviewService.getProductReviews(_p['uuid'] as String);
      final summary = await ReviewService.getProductRatingSummary(_p['uuid'] as String);
      if (mounted) setState(() { _reviews = reviews; _ratingSummary = summary; _reviewsLoading = false; });
    } catch (_) {
      if (mounted) setState(() => _reviewsLoading = false);
    }
  }

  Future<void> _loadRelated() async {
    if (_categoryPath == null || _categoryPath.isEmpty) {
      setState(() => _relatedLoading = false);
      return;
    }
    final products =
        await ProductService.getProductsByCategoryPath(_categoryPath, '');
    if (mounted) {
      setState(() {
        _related = products
            .where((p) => p['uuid'] != _p['uuid'])
            .toList();
        _relatedLoading = false;
      });
    }
  }

  @override
  void dispose() {
    _imgController.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  // ── Helpers ─────────────────────────────────────────────
  String _fmt(double v) {
    if (v >= 1000000) return '${(v / 1000000).toStringAsFixed(1)}M₮';
    if (v >= 1000) {
      final s = v.toStringAsFixed(0);
      final buf = StringBuffer();
      for (int i = 0; i < s.length; i++) {
        if (i > 0 && (s.length - i) % 3 == 0) buf.write(',');
        buf.write(s[i]);
      }
      return '${buf}₮';
    }
    return '${v.toStringAsFixed(0)}₮';
  }

  void _copy(String text) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
      content: Text('Хуулсан'),
      duration: Duration(seconds: 1),
      behavior: SnackBarBehavior.floating,
    ));
  }

  void _share() {
    final text = '$_name\n${_disc != null ? _fmt(_disc) : _fmt(_base)}';
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
      content: Text('Clipboard-д хуулагдлаа'),
      duration: Duration(seconds: 1),
      behavior: SnackBarBehavior.floating,
    ));
  }

  // ── Description dialog ──────────────────────────────────
  void _openDescDialog() {
    final desc = (_p['description'] as String?) ??
        (_specs.entries.map((e) => '${e.key}: ${e.value}').join('\n'));
    showDialog(
      context: context,
      barrierColor: Colors.black54,
      builder: (_) => Dialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 40),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          // Header
          Container(
            padding: const EdgeInsets.fromLTRB(20, 18, 16, 14),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: Color(0xFFE2E8F0))),
            ),
            child: Row(children: [
              const Expanded(
                child: Text('Дэлгэрэнгүй мэдээлэл',
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1E293B))),
              ),
              _iconBtn(Icons.copy_rounded, () => _copy(desc), const Color(0xFF64748B)),
              const SizedBox(width: 4),
              _iconBtn(Icons.share_rounded, _share, const Color(0xFF64748B)),
              const SizedBox(width: 4),
              _iconBtn(Icons.arrow_back_rounded, () => Navigator.pop(context), const Color(0xFF64748B)),
            ]),
          ),
          // Body
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: desc.isNotEmpty
                  ? Text(desc,
                      style: const TextStyle(
                          fontSize: 14,
                          color: Color(0xFF475569),
                          height: 1.7))
                  : const Text('Тайлбар байхгүй',
                      style:
                          TextStyle(color: Color(0xFF94A3B8), fontSize: 14)),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _iconBtn(IconData icon, VoidCallback onTap, Color color) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, size: 17, color: color),
      ),
    );
  }

  // ── Quantity selector ────────────────────────────────────
  Widget _qtySelector({bool compact = false}) {
    return Container(
      height: compact ? 44 : 48,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        const SizedBox(width: 10),
        const Text('Тоо ширхэг',
            style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Color(0xFF64748B))),
        const SizedBox(width: 8),
        GestureDetector(
          onTap: () => _showQtyPicker(_stockQuantity),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Text('$_qty',
                  style: const TextStyle(
                      fontSize: 14, fontWeight: FontWeight.w700)),
              const SizedBox(width: 4),
              const Icon(Icons.keyboard_arrow_down_rounded,
                  size: 16, color: Color(0xFF64748B)),
            ]),
          ),
        ),
        const SizedBox(width: 10),
      ]),
    );
  }

  void _showQtyPicker(int max) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => SizedBox(
        height: 300,
        child: Column(children: [
          Container(
            margin: const EdgeInsets.only(top: 10),
            width: 36,
            height: 4,
            decoration: BoxDecoration(
                color: const Color(0xFFCBD5E1),
                borderRadius: BorderRadius.circular(2)),
          ),
          const SizedBox(height: 16),
          const Text('Тоо ширхэг сонгох',
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1E293B))),
          const SizedBox(height: 12),
          Expanded(
            child: ListView.builder(
              itemCount: max.clamp(1, 99),
              itemBuilder: (_, i) {
                final v = i + 1;
                return ListTile(
                  title: Text('$v',
                      style: TextStyle(
                          fontWeight: _qty == v
                              ? FontWeight.w700
                              : FontWeight.w500)),
                  trailing: _qty == v
                      ? const Icon(Icons.check_rounded,
                          color: Color(0xFFFF5A7D))
                      : null,
                  onTap: () {
                    setState(() => _qty = v);
                    Navigator.pop(context);
                  },
                );
              },
            ),
          ),
        ]),
      ),
    );
  }

  // ── Cart/Buy buttons ─────────────────────────────────────
  Future<void> _addToCart() async {
    if (!GuestService.requireAuth(context, message: 'Сагсанд нэмэхийн тулд нэвтэрнэ үү.')) return;
    // Show feedback immediately — don't wait for the network call
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text('$_qty ширхэг $_sku сагсанд нэмэгдлээ'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: const Color(0xFF1E293B),
          duration: const Duration(seconds: 2),
        ),
      );

    try {
      await CartService.addToCart(
        productUuid: _p['uuid'] as String,
        productName: _name,
        storeFrontUuid: _p['created_by_storefront_uuid'] as String?,
        basePrice: _base,
        discountPrice: _disc,
        thumbnailUrl: _p['thumbnail_url'] as String?,
        sku: _sku,
        quantity: _qty,
      );

      setState(() {
        itemAdded = true;
      });

    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            content: Text('Алдаа: $e'),
            behavior: SnackBarBehavior.floating,
            backgroundColor: const Color(0xFFEF4444),
          ),
        );
    }
  }

  Widget _cartBtn({required bool compact}) {
    return Expanded(
      flex: 3,
      child: SizedBox(
        height: compact ? 44 : 50,
        child: OutlinedButton(
          onPressed: _stockQuantity > 0 ? _addToCart : null,
          style: OutlinedButton.styleFrom(
            side: const BorderSide(color: Color(0xFFFF5A7D), width: 1.5),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          child: compact
              ? const Icon(Icons.shopping_cart_rounded, size: 20)
              : const Text('Сагсанд нэмэх',
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFFFF5A7D))),
        ),
      ),
    );
  }

  Future<void> _buyNow() async {
    if (!GuestService.requireAuth(context, message: 'Худалдан авахын тулд нэвтэрнэ үү.')) return;
    if (_stockQuantity <= 0) return;
    try {
      await CartService.addToCart(
        productUuid: _p['uuid'] as String,
        productName: _name,
        storeFrontUuid: _p['created_by_storefront_uuid'] as String?,
        basePrice: _base,
        discountPrice: _disc,
        thumbnailUrl: _p['thumbnail_url'] as String?,
        sku: _sku,
        quantity: _qty,
      );
      if (mounted) {
        await context.push('/cart');
        if (mounted) _refreshData();
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(
            content: Text('Алдаа: $e'),
            behavior: SnackBarBehavior.floating,
            backgroundColor: const Color(0xFFEF4444)));
    }
  }

  Widget _buyBtn({required bool compact}) {
    return Expanded(
      flex: 3,
      child: SizedBox(
        height: compact ? 44 : 50,
        child: ElevatedButton(
          onPressed: _stockQuantity > 0 ? _buyNow : null,
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFFF5A7D),
            foregroundColor: Colors.white,
            elevation: 0,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          child: compact
              ? const Icon(Icons.payment, size: 20)
              : const Text('Худалдан авах',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
        ),
      ),
    );
  }

  Widget _appBarIconBtn(IconData icon, bool newEntry, VoidCallback onTap) => Stack(
    children: [
      newEntry ? Positioned(
          top: 2,
          right: 2,
          child: Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: Colors.red,
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        ): SizedBox(),
      GestureDetector(
        onTap: onTap,
        child: Container(
          width: 34,
          height: 34,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(icon, color: Colors.white, size: 18),
          ),
        ),
      ],
    );

  // ── BUILD ────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Stack(children: [
        CustomScrollView(
          controller: _scrollCtrl,
          slivers: [
            // ── AppBar ──────────────────────────────────
            SliverAppBar(
              backgroundColor: const Color(0xFF1E293B),
              elevation: 0,
              pinned: true,
              floating: false,
              automaticallyImplyLeading: false,
              titleSpacing: 0,
              title: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(children: [
                  GestureDetector(
                    onTap: () => context.pop(),
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: const Icon(Icons.arrow_back_ios_rounded,
                          size: 16, color: Colors.white),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: Colors.white)),
                        if ((_resolvedCategoryName ?? widget.categoryName).isNotEmpty)
                          Text(
                            _resolvedCategoryName ?? widget.categoryName,
                            style: TextStyle(
                                fontSize: 10,
                                color: Colors.white.withValues(alpha: 0.65)),
                          ),
                      ],
                    ),
                  ),
                  _appBarIconBtn(Icons.search_rounded, false, () {}),
                  const SizedBox(width: 6),
                  _appBarIconBtn(Icons.notifications_outlined, false, () {
                    if (!GuestService.requireAuth(context, message: 'Мэдэгдэл харахын тулд нэвтэрнэ үү.')) return;
                    context.push('/notifications');
                  }),
                  const SizedBox(width: 6),
                  _appBarIconBtn(Icons.shopping_cart_outlined, itemAdded, () async {
                    if (!GuestService.requireAuth(context, message: 'Сагс ашиглахын тулд нэвтэрнэ үү.')) return;
                    setState(() { itemAdded = false; });
                    await context.push('/cart');
                    if (mounted) _refreshData();
                  }),
                ]),
              ),
            ),

            SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── SECTION 1: Image Hero ────────────────
                  _buildImageHero(),

                  // ── Brand + action buttons ───────────────
                  _buildBrandRow(),

                  // ── Divider ──────────────────────────────
                  const Divider(height: 1, color: Color(0xFFE2E8F0)),

                  // ── Product title + codes ────────────────
                  _buildTitleSection(),

                  // ── Storefront hero (when opened from a store) ───────
                  if (widget.originStorefrontUuid != null ||
                      (_p['created_by_storefront_uuid'] as String?)?.isNotEmpty == true ||
                      (_p['originStorefrontUuid'] as String?)?.isNotEmpty == true ||
                      _resolvedStorefrontUuid != null)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      child: _buildStorefrontHero(),
                    ),

                  // ── Info chips ───────────────────────────
                  _buildInfoChips(),

                  // ── SECTION 2: Price + qty + cart ────────
                  _buildPriceSection(),

                  // ── Multi-seller comparator ──────────────
                  ProductOffersComparator(
                    categoryPath: _p['category_path_string'] as String,
                    productPrice: (widget.productData['base_price'] as num? ?? widget.productData['discount_price'] as num?).toString(),
                    productUuid: _p['uuid'] as String,
                    highlightStorefrontUuid: widget.originStorefrontUuid,
                  ),

                  // ── Payment placeholder ──────────────────
                  _buildPaymentPlaceholder(),

                  // ── SECTION 3: Description ───────────────
                  _buildDescriptionSection(),

                  // ── Rating placeholder ───────────────────
                  _buildRatingPlaceholder(),

                  const SizedBox(height: 12),
                ],
              ),
            ),

            // ── SECTION 4: Related products ──────────────
            SliverToBoxAdapter(child: _buildRelatedHeader()),
            _relatedLoading
                ? const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.all(32),
                      child: Center(
                          child: CircularProgressIndicator(
                              color: Color(0xFFFF5A7D), strokeWidth: 2.5)),
                    ),
                  )
                : _related.isEmpty
                    ? const SliverToBoxAdapter(child: SizedBox.shrink())
                    : SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                        sliver: SliverGrid.count(
                          crossAxisCount: 2,
                          childAspectRatio: 0.60,
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 12,
                          children: _related
                              .map((p) => UserProductBriefDescriptionTile(
                                  productData: p,
                                  categoryName: widget.categoryName,
                                  ))
                              .toList(),
                        ),
                      ),
          ],
        ),
        // ── Floater bar ─────────────────────────────────
        if (_showFloater)
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: _buildFloaterBar(),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────────────────
  // Storefront hero card
  // ─────────────────────────────────────────────────────────

  Widget _sfBadge(String label, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.1),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: color.withValues(alpha: 0.3)),
    ),
    child: Text(label, style: TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: color)),
  );

  Widget _buildStorefrontHero() {
    final sf      = _publisherStorefront;
    final sfUuid  = widget.originStorefrontUuid
        ?? (_p['created_by_storefront_uuid'] as String?)
        ?? (_p['originStorefrontUuid'] as String?)
        ?? _resolvedStorefrontUuid;
    if (sfUuid == null) return const SizedBox.shrink();

    final thumbUrl  = sf?['thumbnail_url'] as String?;
    final bannerUrl = sf?['banner_url']    as String?;
    final sfName    = widget.originStorefrontName
        ?? sf?['store_name']    as String?
        ?? sf?['business_name'] as String?
        ?? 'Дэлгүүр';
    final bizName   = sf?['business_name'] as String?;
    final desc      = sf?['description']   as String?;
    final plan      = ((sf?['membership_type'] as String?) ?? 'starter').toUpperCase();
    final status    = (sf?['status']        as String?)   ?? 'active';
    final contact   = sf?['contact']        as String?;
    final createdAt = (sf?['created_at']    as String?   ?? '').split('T').first;

    return GestureDetector(
      onTap: () async {
        final sfData = sf ?? await StorefrontService.getStorefrontByUuid(sfUuid);
        if (sfData != null && context.mounted) context.push('/storefront_home', extra: sfData);
      },
      child: Container(
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFF7C3AED).withValues(alpha: 0.25)),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, 3))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Banner ──────────────────────────────────────────
            ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
              child: bannerUrl != null
                  ? Image.network(bannerUrl, height: 90, width: double.infinity, fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => _storeBannerFallback())
                  : _storeBannerFallback(),
            ),
            // ── Info row ─────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    // Thumbnail
                    Container(
                      width: 46, height: 46,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFF7C3AED).withValues(alpha: 0.35), width: 2),
                        color: Theme.of(context).scaffoldBackgroundColor,
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: thumbUrl != null
                            ? Image.network(thumbUrl, fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => const Icon(Icons.storefront_rounded, color: Color(0xFF4F46E5), size: 24))
                            : const Icon(Icons.storefront_rounded, color: Color(0xFF4F46E5), size: 24),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(sfName,
                            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800,
                              color: Theme.of(context).textTheme.titleMedium?.color)),
                          if (bizName != null && bizName != sfName)
                            Text(bizName,
                              style: TextStyle(fontSize: 11, color: Theme.of(context).hintColor)),
                          const SizedBox(height: 4),
                          Row(children: [
                            _sfBadge(plan, const Color(0xFF7C3AED)),
                            const SizedBox(width: 5),
                            _sfBadge(
                              status == 'active' ? 'ИДЭВХТЭЙ' : status.toUpperCase(),
                              status == 'active' ? Colors.green : Colors.orange,
                            ),
                          ]),
                        ],
                      ),
                    ),
                    const Icon(Icons.arrow_forward_ios_rounded, size: 13, color: Color(0xFF7C3AED)),
                  ]),
                  // ── Description ───────────────────────────────
                  if (desc != null && desc.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text(desc,
                      maxLines: 2, overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: Theme.of(context).hintColor, height: 1.45)),
                  ],
                  // ── Metadata row ──────────────────────────────
                  const SizedBox(height: 10),
                  Wrap(spacing: 14, runSpacing: 4, children: [
                    if (contact != null)
                      Row(mainAxisSize: MainAxisSize.min, children: [
                        const Icon(Icons.phone_rounded, size: 12, color: Color(0xFF4F46E5)),
                        const SizedBox(width: 4),
                        Text(contact, style: const TextStyle(fontSize: 11, color: Color(0xFF4F46E5))),
                      ]),
                    if (createdAt.isNotEmpty)
                      Row(mainAxisSize: MainAxisSize.min, children: [
                        const Icon(Icons.calendar_today_rounded, size: 12, color: Color(0xFF64748B)),
                        const SizedBox(width: 4),
                        Text(createdAt, style: const TextStyle(fontSize: 11, color: Color(0xFF64748B))),
                      ]),
                    Row(mainAxisSize: MainAxisSize.min, children: [
                      const Icon(Icons.storefront_rounded, size: 12, color: Color(0xFF64748B)),
                      const SizedBox(width: 4),
                      Text('Дэлгүүрийн бүтээгдэхүүн', style: TextStyle(fontSize: 11, color: Theme.of(context).hintColor)),
                    ]),
                  ]),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _storeBannerFallback() => Container(
    height: 90,
    decoration: const BoxDecoration(
      borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      gradient: LinearGradient(
        colors: [Color(0xFF312E81), Color(0xFF4F46E5), Color(0xFF7C3AED)],
        begin: Alignment.centerLeft, end: Alignment.centerRight,
      ),
    ),
    child: const Center(
      child: Icon(Icons.storefront_rounded, color: Colors.white38, size: 36),
    ),
  );

  // ─────────────────────────────────────────────────────────
  // Section builders
  // ─────────────────────────────────────────────────────────

  Widget _buildImageHero() {
    return Container(
      color: Theme.of(context).cardColor,
      child: Column(children: [
        SizedBox(
          height: 300,
          child: Stack(children: [
            PageView.builder(
              controller: _imgController,
              itemCount: _images.isEmpty ? 1 : _images.length,
              onPageChanged: (i) => setState(() => _imgIndex = i),
              itemBuilder: (_, i) {
                final url = _images.isEmpty ? '' : _images[i];
                return InteractiveViewer(
                  minScale: 1.0,
                  maxScale: 4.0,
                  child: url.isNotEmpty
                      ? Image.network(url,
                          fit: BoxFit.contain,
                          errorBuilder: (_, _, _) => _imgPlaceholder())
                      : _imgPlaceholder(),
                );
              },
            ),
            // Zoom hint bottom-left
            Positioned(
              bottom: 12,
              left: 16,
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.zoom_in_rounded,
                    size: 18, color: Color(0xFF64748B)),
              ),
            ),
            // Image counter top-right
            if (_images.length > 1)
              Positioned(
                top: 12,
                right: 16,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text('${_imgIndex + 1}/${_images.length}',
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w700)),
                ),
              ),
            // Discount badge
            if (_discPct > 0)
              Positioned(
                top: 12,
                left: 16,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEF4444),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text('-$_discPct%',
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w800)),
                ),
              ),
          ]),
        ),
        // Image dots
        if (_images.length > 1)
          Padding(
            padding: const EdgeInsets.only(top: 10, bottom: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(_images.length, (i) {
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: _imgIndex == i ? 20 : 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: _imgIndex == i
                        ? const Color(0xFFFF5A7D)
                        : const Color(0xFFCBD5E1),
                    borderRadius: BorderRadius.circular(3),
                  ),
                );
              }),
            ),
          ),
        const SizedBox(height: 8),
      ]),
    );
  }

  Widget _buildBrandRow() {
    return Container(
      color: Theme.of(context).cardColor,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            // Brand avatar + name
            if (_brandLogo != null && _brandLogo.isNotEmpty)
              ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: Image.network('https://logos-api.apistemic.com/domain:$_brandLogo.com?fallback=404',
                    width: 36,
                    height: 36,
                    fit: BoxFit.contain,
                    errorBuilder: (_, _, _) => _brandPlaceholder()),
              )
            else
              _brandPlaceholder(),
            const SizedBox(width: 10),
            Expanded(
              child: Text(_brandName ?? 'Брэндгүй',
                  style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                      color: Theme.of(context).textTheme.titleLarge?.color)),
            ),
            // Action buttons
            _iconBtn(Icons.bar_chart_rounded, () {}, const Color(0xFF64748B)),
            const SizedBox(width: 8),
            _iconBtn(
              _isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
              _toggleWishlist,
              _isFav ? const Color(0xFFEF4444) : const Color(0xFF64748B),
            ),
            const SizedBox(width: 8),
            _iconBtn(Icons.share_rounded, _share, const Color(0xFF64748B)),
            const SizedBox(width: 8),
            _iconBtn(Icons.content_copy_rounded,
                () => _copy('${_categoryPath ?? ''}/${_p['uuid'] ?? ''}'), const Color(0xFF64748B)),
          ]),
          if (_brandLogo != null && _brandLogo.isNotEmpty) ...
            [
              const SizedBox(height: 6),
              GestureDetector(
                onTap: () => launchUrl(
                  Uri.parse('https://apistemic.com'),
                  mode: LaunchMode.externalApplication,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Logo via ',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey[500],
                      ),
                    ),
                    Text(
                      'apistemic.com',
                      style: TextStyle(
                        fontSize: 11,
                        color: Theme.of(context).colorScheme.primary,
                        decoration: TextDecoration.underline,
                        decorationColor: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
        ],
      ),
    );
  }

  Widget _buildTitleSection() {
    return Container(
      color: Theme.of(context).cardColor,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(_name,
            style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: Theme.of(context).textTheme.titleLarge?.color,
                height: 1.3)),
        const SizedBox(height: 6),
        Row(children: [
          if ((_resolvedCategoryName ?? widget.categoryName).isNotEmpty) ...[
            Text(_resolvedCategoryName ?? widget.categoryName,
                style: TextStyle(
                    fontSize: 13, color: Theme.of(context).textTheme.labelSmall?.color)),
            const SizedBox(width: 8),
          ],
          if (_sku != null && _sku.isNotEmpty)
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text('#$_sku',
                  style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF64748B),
                      fontWeight: FontWeight.w600)),
            ),
        ]),
      ]),
    );
  }

  Widget _buildInfoChips() {
    final barCode = _sku ?? '-';
    final ageGroup =
        (_specs['age_group'] ?? _specs['age_category'] ?? '-').toString();
    final color =
        (_specs['color'] ?? _specs['main_color'] ?? '-').toString();

    return Container(
      color: Theme.of(context).cardColor,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Row(children: [
        _chip('Барааны код', barCode),
        const SizedBox(width: 8),
        _chip('Насны ангилал', ageGroup),
        const SizedBox(width: 8),
        _chip('Өнгө', color),
      ]),
    );
  }

  Widget _chip(String label, String value) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          border: Border.all(color: const Color(0xFFE2E8F0)),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label,
              style: TextStyle(
                  fontSize: 9, color: Theme.of(context).textTheme.titleSmall?.color)),
          const SizedBox(height: 3),
          Text(value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: Theme.of(context).textTheme.labelMedium?.color)),
        ]),
      ),
    );
  }

  Widget _buildPriceSection() {
    return Container(
      margin: const EdgeInsets.only(top: 8),
      color: Theme.of(context).cardColor,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Price row
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          // Left: sale price
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${_disc == null ? 'Үнэ' : 'Хямдарсан үнэ'}',
                style:
                    TextStyle(fontSize: 11, color: Theme.of(context).hintColor)),
            const SizedBox(height: 2),
            Text(_disc != null ? _fmt(_disc) : _fmt(_base),
                style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFFFF5A7D))),
            if (_discPct > 0)
              Container(
                margin: const EdgeInsets.only(top: 4),
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFFF5A7D).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text('-$_discPct%',
                    style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFFFF5A7D))),
              ),
          ]),
          const Spacer(),
          // Right: original price
          if (_disc != null)
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text('Анхны үнэ',
                  style:
                      TextStyle(fontSize: 11, color: Theme.of(context).hintColor)),
              const SizedBox(height: 2),
              Text(_fmt(_base),
                  style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: Theme.of(context).textTheme.labelLarge?.color,
                      decoration: TextDecoration.lineThrough,
                      decorationColor: Color(0xFF94A3B8))),
              Container(
                  margin: const EdgeInsets.only(top: 4),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF2F2),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text('Хэмнэлт: ${_fmt(_base - _disc)}',
                      style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFFEF4444))),
                ),
            ]),
        ]),
        const SizedBox(height: 6),
        if (_stockQuantity > 0)
          Row(
            children: [
              Icon(
                Icons.inventory_2_outlined,
                size: 12,
                color: Colors.green,
              ),
              const SizedBox(width: 3),
              Text(
                'Агуулахад ($_stockQuantity)',
                style: const TextStyle(
                    overflow: TextOverflow.ellipsis,
                    fontSize: 12,
                    color: Colors.green,
                    fontWeight: FontWeight.w500),
              ),
            ],
          )
        else
          const Text('Дууссан',
              style: TextStyle(
                  fontSize: 12,
                  color: Color(0xFFEF4444),
                  fontWeight: FontWeight.w600)),
        const SizedBox(height: 16),
        const Divider(height: 1, color: Color(0xFFE2E8F0)),
        const SizedBox(height: 16),
        // Qty + buttons
        Row(children: [
          _qtySelector(),
          const SizedBox(width: 12),
          _cartBtn(compact: true),
          const SizedBox(width: 8),
          _buyBtn(compact: true),
        ]),
        const SizedBox(height: 16),
        // Payment placeholder
      ]),
    );
  }

  Widget _buildPaymentPlaceholder() {
    return Container(
      margin: const EdgeInsets.only(top: 8),
      color: Theme.of(context).cardColor,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Зээл авах төрлүүд',
            style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: Theme.of(context).textTheme.titleLarge?.color)),
        const SizedBox(height: 12),
        Container(
          height: 100,
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
                color: const Color(0xFFE2E8F0), style: BorderStyle.solid),
          ),
          child: const Center(
            child: Text('Төлбөрийн аргуудыг удахгүй нэмнэ',
                style: TextStyle(
                    fontSize: 13, color: Color(0xFFCBD5E1))),
          ),
        ),
      ]),
    );
  }

  Widget _buildDescriptionSection() {
    final specs = _specs;
    final descText =
        (_p['description'] as String?) ?? '';
    final hasContent = specs.isNotEmpty || descText.isNotEmpty;

    return Container(
      margin: const EdgeInsets.only(top: 8),
      color: Theme.of(context).cardColor,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text('Дэлгэрэнгүй мэдээлэл',
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: Theme.of(context).textTheme.titleLarge?.color)),
          const Spacer(),
          GestureDetector(
            onTap: _openDescDialog,
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Row(mainAxisSize: MainAxisSize.min, children: [
                Text('Дэлгэрэнгүй',
                    style: TextStyle(
                        fontSize: 12,
                        color: Color(0xFF64748B),
                        fontWeight: FontWeight.w600)),
                SizedBox(width: 4),
                Icon(Icons.open_in_new_rounded,
                    size: 13, color: Color(0xFF64748B)),
              ]),
            ),
          ),
        ]),
        const SizedBox(height: 14),
        if (specs.isNotEmpty) ...[
          Table(
            border: TableBorder.all(color: const Color(0xFFE2E8F0)),
            columnWidths: const {
              0: FlexColumnWidth(1.2),
              1: FlexColumnWidth(2),
            },
            children: specs.entries
                .take(_descExpanded ? specs.length : 4)
                .map((e) => TableRow(children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 8),
                        child: Text(e.key,
                            style: TextStyle(
                                fontSize: 12,
                                color: Theme.of(context).textTheme.labelSmall?.color)),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 8),
                        child: Text(e.value.toString(),
                            style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: Theme.of(context).textTheme.labelSmall?.color)),
                      ),
                    ]))
                .toList(),
          ),
          if (specs.length > 4)
            TextButton(
              onPressed: () =>
                  setState(() => _descExpanded = !_descExpanded),
              child: Text(_descExpanded ? 'Хураах' : 'Дэлгэрэнгүй харах',
                  style: const TextStyle(
                      color: Color(0xFFFF5A7D),
                      fontWeight: FontWeight.w600)),
            ),
        ] else if (!hasContent)
          const Text('Тайлбар байхгүй',
              style:
                  TextStyle(color: Color(0xFF94A3B8), fontSize: 13)),
        if (descText.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(descText,
              maxLines: _descExpanded ? null : 3,
              overflow:
                  _descExpanded ? TextOverflow.visible : TextOverflow.ellipsis,
              style: const TextStyle(
                  fontSize: 13,
                  color: Color(0xFF475569),
                  height: 1.6)),
        ],
      ]),
    );
  }

  Widget _buildRatingPlaceholder() {
    final avg = (_ratingSummary['average'] as num?)?.toDouble() ?? 0.0;
    final count = (_ratingSummary['count'] as num?)?.toInt() ?? 0;

    return Container(
      margin: const EdgeInsets.only(top: 8),
      color: Theme.of(context).cardColor,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text('Үнэлгээ, сэтгэгдэл',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Theme.of(context).textTheme.titleLarge?.color)),
          const Spacer(),
          if (count > 0) ...[
            Row(mainAxisSize: MainAxisSize.min, children: [
              ...List.generate(5, (i) => Icon(
                i < avg.round() ? Icons.star_rounded : Icons.star_border_rounded,
                size: 16, color: const Color(0xFFF59E0B),
              )),
              const SizedBox(width: 4),
              Text('${avg.toStringAsFixed(1)} ($count)', style: const TextStyle(fontSize: 12, color: Color(0xFF64748B), fontWeight: FontWeight.w600)),
            ]),
          ],
        ]),
        const SizedBox(height: 12),
        if (_reviewsLoading)
          const Center(child: Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFFFF5A7D))))
        else if (_reviews.isEmpty)
          Row(children: [
            const Expanded(child: Text('Сэтгэгдэл байхгүй', style: TextStyle(fontSize: 13, color: Color(0xFF94A3B8)))),
            ElevatedButton(
              onPressed: _showReviewDialog,
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFFF5A7D), foregroundColor: Colors.white, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
              child: const Text('Сэтгэгдэл үлдээх', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
            ),
          ])
        else ...[
          ..._reviews.take(3).map((r) => _buildReviewCard(r)),
          const SizedBox(height: 10),
          Center(
            child: ElevatedButton(
              onPressed: _showReviewDialog,
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFFF5A7D), foregroundColor: Colors.white, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
              child: const Text('Сэтгэгдэл үлдээх', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
            ),
          ),
        ],
      ]),
    );
  }

  Widget _buildReviewCard(Map<String, dynamic> review) {
    final rating = (review['rating'] as num?)?.toInt() ?? 0;
    final body = review['body'] as String? ?? '';
    final title = review['title'] as String? ?? '';
    final profile = review['profiles'] as Map<String, dynamic>?;
    final reviewerName = profile?['name'] as String? ?? 'Хэрэглэгч';
    final isVerified = review['is_verified_purchase'] == true;
    final createdAt = review['created_at'] as String? ?? '';
    final dt = DateTime.tryParse(createdAt)?.toLocal();
    final dateStr = dt != null ? '${dt.year}.${dt.month.toString().padLeft(2, '0')}.${dt.day.toString().padLeft(2, '0')}' : '';

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          ...List.generate(5, (i) => Icon(
            i < rating ? Icons.star_rounded : Icons.star_border_rounded,
            size: 14, color: const Color(0xFFF59E0B),
          )),
          const SizedBox(width: 6),
          Text(reviewerName, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Theme.of(context).textTheme.labelSmall?.color)),
          if (isVerified) ...[
            const SizedBox(width: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
              decoration: BoxDecoration(color: const Color(0xFFECFDF5), borderRadius: BorderRadius.circular(4)),
              child: Text('Баталгаажсан', style: TextStyle(fontSize: 9, color: Color(0xFF059669), fontWeight: FontWeight.w700)),
            ),
          ],
          const Spacer(),
          Text(dateStr, style: TextStyle(fontSize: 10, color: Theme.of(context).textTheme.labelSmall?.color)),
        ]),
        if (title.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(title, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Theme.of(context).textTheme.labelLarge?.color)),
        ],
        if (body.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(body, maxLines: 3, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: Theme.of(context).textTheme.labelSmall?.color, height: 1.5)),
        ],
      ]),
    );
  }

  void _showReviewDialog() {
    int selectedRating = 0;
    final titleCtrl = TextEditingController();
    final bodyCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSt) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
          contentPadding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
          actionsPadding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          title: Row(children: [
            Container(width: 32, height: 32, decoration: BoxDecoration(color: const Color(0xFFFFF7ED), borderRadius: BorderRadius.circular(8)), child: const Icon(Icons.star_rounded, size: 16, color: Color(0xFFF59E0B))),
            const SizedBox(width: 10),
            const Text('Сэтгэгдэл үлдээх', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
          ]),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              const SizedBox(height: 8),
              const Text('Үнэлгээ:', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF64748B))),
              const SizedBox(height: 8),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: List.generate(5, (i) => GestureDetector(
                onTap: () => setSt(() => selectedRating = i + 1),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Icon(
                    i < selectedRating ? Icons.star_rounded : Icons.star_border_rounded,
                    size: 32, color: const Color(0xFFF59E0B),
                  ),
                ),
              ))),
              const SizedBox(height: 16),
              TextField(
                controller: titleCtrl,
                decoration: InputDecoration(
                  hintText: 'Гарчиг (заавал биш)',
                  hintStyle: const TextStyle(fontSize: 13, color: Color(0xFF94A3B8)),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
                  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFF2563EB))),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: bodyCtrl,
                maxLines: 3,
                decoration: InputDecoration(
                  hintText: 'Сэтгэгдэл бичих...',
                  hintStyle: const TextStyle(fontSize: 13, color: Color(0xFF94A3B8)),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
                  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFF2563EB))),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                ),
              ),
            ]),
          ),
          actions: [
            OutlinedButton(
              style: OutlinedButton.styleFrom(foregroundColor: const Color(0xFF64748B), side: const BorderSide(color: Color(0xFFE2E8F0)), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
              onPressed: () => Navigator.pop(ctx),
              child: Text('Болих', style: TextStyle(color: Theme.of(context).textTheme.labelSmall?.color)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFFF5A7D), foregroundColor: Colors.white, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
              onPressed: selectedRating > 0 ? () async {
                Navigator.pop(ctx);
                try {
                  await ReviewService.submitReview(
                    productUuid: _p['uuid'] as String,
                    rating: selectedRating,
                    title: titleCtrl.text.trim(),
                    body: bodyCtrl.text.trim(),
                  );
                  _loadReviews();
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Сэтгэгдэл амжилттай нэмэгдлээ'), behavior: SnackBarBehavior.floating, backgroundColor: Color(0xFF1E293B)),
                    );
                  }
                } catch (e) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Алдаа: $e'), behavior: SnackBarBehavior.floating, backgroundColor: const Color(0xFFEF4444)),
                    );
                  }
                }
              } : null,
              child: const Text('Илгээх'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRelatedHeader() {
    return Container(
      color: Theme.of(context).cardColor,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      margin: const EdgeInsets.only(top: 8),
      child: Text(
          '"${widget.categoryName.isNotEmpty ? widget.categoryName : 'Ижил ангилал'}" ангиллын бусад бараанууд',
          style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: Theme.of(context).textTheme.titleLarge?.color)),
    );
  }

  Widget _buildFloaterBar() {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      padding: EdgeInsets.fromLTRB(
          16, 10, 16, MediaQuery.of(context).padding.bottom + 10),
      child: Row(children: [
        _qtySelector(compact: true),
        const SizedBox(width: 12),
        Expanded(
          flex: 4,
          child: SizedBox(
            height: 44,
            child: ElevatedButton(
              onPressed: _addToCart,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFF5A7D),
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text('Сагсанд нэмэх',
                  style: TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w700)),
            ),
          ),
        ),
      ]),
    );
  }

  Widget _imgPlaceholder() {
    return Container(
      color: const Color(0xFFF1F5F9),
      child: Center(
          child: Icon(Icons.image_outlined,
              size: 48, color: Colors.grey[300])),
    );
  }

  Widget _brandPlaceholder() {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(18),
      ),
      child:
          Icon(Icons.storefront_outlined, size: 18, color: Colors.grey[400]),
    );
  }
}
