import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shopperman_mobile/services/storefront_service.dart';

/// Browse / search all active storefronts.
/// Featured storefronts appear in a horizontal hero strip at the top.
class StorefrontsBrowserPage extends StatefulWidget {
  const StorefrontsBrowserPage({super.key});

  @override
  State<StorefrontsBrowserPage> createState() => _StorefrontsBrowserPageState();
}

class _StorefrontsBrowserPageState extends State<StorefrontsBrowserPage> {
  List<Map<String, dynamic>> _featured = [];
  List<Map<String, dynamic>> _all = [];
  List<Map<String, dynamic>> _results = [];
  bool _loading = true;
  bool _searching = false;
  final TextEditingController _ctrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final results = await Future.wait([
      StorefrontService.getFeaturedStorefronts(),
      StorefrontService.getActiveStorefronts(),
    ]);
    if (mounted) {
      setState(() {
        _featured = results[0];
        _all = results[1];
        _loading = false;
      });
    }
  }

  Future<void> _search(String q) async {
    if (q.trim().isEmpty) {
      setState(() { _results = []; _searching = false; });
      return;
    }
    setState(() => _searching = true);
    final r = await StorefrontService.searchStorefronts(q.trim());
    if (mounted) setState(() { _results = r; _searching = false; });
  }

  void _openStorefront(Map<String, dynamic> sf) {
    context.push('/storefront_home', extra: sf);
  }

  @override
  Widget build(BuildContext context) {
    final showSearch = _ctrl.text.isNotEmpty;
    final listItems = showSearch ? _results : _all;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF2563EB), strokeWidth: 2.5))
          : RefreshIndicator(
              onRefresh: _load,
              child: CustomScrollView(
                slivers: [
                  // ── Search app-bar ──
                  SliverAppBar(
                    pinned: true,
                    backgroundColor: const Color(0xFF1E293B),
                    automaticallyImplyLeading: false,
                    title: Container(
                      height: 38,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.13),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
                      ),
                      child: TextField(
                        controller: _ctrl,
                        style: const TextStyle(color: Colors.white, fontSize: 14),
                        decoration: InputDecoration(
                          hintText: 'Дэлгүүр хайх…',
                          hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.45), fontSize: 13),
                          prefixIcon: const Icon(Icons.search_rounded, color: Colors.white54, size: 18),
                          suffixIcon: _ctrl.text.isNotEmpty
                              ? GestureDetector(
                                  onTap: () { _ctrl.clear(); setState(() => _results = []); },
                                  child: const Icon(Icons.close_rounded, color: Colors.white54, size: 18),
                                )
                              : null,
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          isDense: true,
                        ),
                        onChanged: (v) { setState(() {}); _search(v); },
                      ),
                    ),
                    bottom: PreferredSize(
                      preferredSize: const Size.fromHeight(0.5),
                      child: Container(height: 0.5, color: Colors.white12),
                    ),
                  ),

                  if (_searching)
                    const SliverFillRemaining(
                      child: Center(child: CircularProgressIndicator(color: Color(0xFF2563EB), strokeWidth: 2)),
                    )
                  else if (!showSearch && _featured.isNotEmpty) ...[
                    // ── Featured strip ──
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 18, 0, 8),
                        child: Text(
                          'Онцлох дэлгүүрүүд',
                          style: TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w800,
                            color: Theme.of(context).textTheme.titleLarge?.color,
                          ),
                        ),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: SizedBox(
                        height: 148,
                        child: ListView.builder(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          itemCount: _featured.length,
                          itemBuilder: (_, i) => _FeaturedCard(
                            storefront: _featured[i],
                            onTap: () => _openStorefront(_featured[i]),
                          ),
                        ),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 18, 16, 8),
                        child: Row(children: [
                          Text('Бүх дэлгүүрүүд',
                            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800,
                              color: Theme.of(context).textTheme.titleLarge?.color)),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xFF2563EB).withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text('${_all.length}',
                              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF2563EB))),
                          ),
                        ]),
                      ),
                    ),
                  ] else if (showSearch)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 18, 16, 8),
                        child: Text('Хайлтын үр дүн (${_results.length})',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700,
                            color: Theme.of(context).textTheme.titleMedium?.color)),
                      ),
                    ),

                  // ── List ──
                  listItems.isEmpty
                      ? SliverFillRemaining(
                          child: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                            Icon(Icons.storefront_outlined, size: 48, color: Colors.grey[300]),
                            const SizedBox(height: 12),
                            Text(showSearch ? 'Илэрц олдсонгүй' : 'Дэлгүүр байхгүй',
                              style: TextStyle(fontSize: 14, color: Colors.grey[400], fontWeight: FontWeight.w600)),
                          ])),
                        )
                      : SliverList(
                          delegate: SliverChildBuilderDelegate(
                            (_, i) => _StorefrontListTile(
                              storefront: listItems[i],
                              onTap: () => _openStorefront(listItems[i]),
                            ),
                            childCount: listItems.length,
                          ),
                        ),

                  const SliverToBoxAdapter(child: SizedBox(height: 24)),
                ],
              ),
            ),
    );
  }
}

// ── Featured horizontal card ──────────────────────────────────────────────────

class _FeaturedCard extends StatelessWidget {
  final Map<String, dynamic> storefront;
  final VoidCallback onTap;
  const _FeaturedCard({required this.storefront, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final name = storefront['store_name'] as String? ?? storefront['business_name'] as String? ?? '—';
    final tagline = storefront['tagline'] as String?;
    final bannerUrl = storefront['banner_url'] as String?;
    final thumbUrl = storefront['thumbnail_url'] as String?;
    final plan = (storefront['membership_type'] as String? ?? 'starter').toLowerCase();

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 180,
        margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 10, offset: const Offset(0, 3))],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Banner / gradient background
              bannerUrl != null
                  ? Image.network(bannerUrl, fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft, end: Alignment.bottomRight,
                            colors: [Color(0xFF4F46E5), Color(0xFF7C3AED)],
                          ),
                        ),
                      ))
                  : Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft, end: Alignment.bottomRight,
                          colors: [Color(0xFF4F46E5), Color(0xFF7C3AED)],
                        ),
                      ),
                    ),
              // Dark overlay
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter, end: Alignment.bottomCenter,
                    colors: [Colors.transparent, Colors.black.withValues(alpha: 0.65)],
                  ),
                ),
              ),
              // Content
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Thumbnail
                    Container(
                      width: 38, height: 38,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.15), blurRadius: 6)],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: thumbUrl != null
                            ? Image.network(thumbUrl, fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => const Icon(Icons.storefront_rounded, size: 20, color: Color(0xFF4F46E5)))
                            : const Icon(Icons.storefront_rounded, size: 20, color: Color(0xFF4F46E5)),
                      ),
                    ),
                    const Spacer(),
                    Text(name,
                      maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13)),
                    if (tagline != null)
                      Text(tagline,
                        maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: Colors.white.withValues(alpha: 0.75), fontSize: 10)),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: plan == 'pro'
                            ? const Color(0xFFEDE9FE).withValues(alpha: 0.9)
                            : Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(plan.toUpperCase(),
                        style: TextStyle(
                          fontSize: 9, fontWeight: FontWeight.w700,
                          color: plan == 'pro' ? const Color(0xFF5B21B6) : Colors.white,
                        )),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── List tile ─────────────────────────────────────────────────────────────────

class _StorefrontListTile extends StatelessWidget {
  final Map<String, dynamic> storefront;
  final VoidCallback onTap;
  const _StorefrontListTile({required this.storefront, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final name = storefront['store_name'] as String? ?? storefront['business_name'] as String? ?? '—';
    final slug = storefront['slug'] as String? ?? '';
    final tagline = storefront['tagline'] as String?;
    final thumbUrl = storefront['thumbnail_url'] as String?;
    final plan = (storefront['membership_type'] as String? ?? 'starter').toLowerCase();
    final contact = storefront['contact'] as String?;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Theme.of(context).dividerColor.withValues(alpha: 0.7)),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 8, offset: const Offset(0, 2))],
        ),
        child: Row(children: [
          // Thumbnail
          Container(
            width: 48, height: 48,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF4F46E5), Color(0xFF7C3AED)],
                begin: Alignment.topLeft, end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: thumbUrl != null
                  ? Image.network(thumbUrl, fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const Icon(Icons.storefront_rounded, size: 22, color: Colors.white))
                  : const Icon(Icons.storefront_rounded, size: 22, color: Colors.white),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Flexible(
                  child: Text(name,
                    maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700,
                      color: Theme.of(context).textTheme.titleMedium?.color)),
                ),
                const SizedBox(width: 6),
                if (plan == 'pro')
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [Color(0xFF7C3AED), Color(0xFF4F46E5)]),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text('PRO', style: TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: Colors.white)),
                  ),
              ]),
              const SizedBox(height: 2),
              if (tagline != null)
                Text(tagline, maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11, color: Theme.of(context).hintColor))
              else if (slug.isNotEmpty)
                Text('/$slug', style: const TextStyle(fontSize: 11, color: Color(0xFF94A3B8), fontFamily: 'monospace')),
              if (contact != null)
                Text(contact, maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11, color: Theme.of(context).hintColor)),
            ]),
          ),
          Icon(Icons.arrow_forward_ios_rounded, size: 14, color: Theme.of(context).hintColor),
        ]),
      ),
    );
  }
}
