import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shopperman_mobile/services/payment_service.dart';
import 'package:shopperman_mobile/shared/widgets/payment_choice_dialog.dart';

class ProfilePage extends StatefulWidget {
  final String? userUuid;
  const ProfilePage({super.key, this.userUuid});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  String? _pfpUrl;
  bool _pfpLoading = true;
  Map<String, dynamic>? profile;
  Map<String, dynamic>? _paymentMethod;
  bool _paymentLoading = true;
  bool _walletVisible = false;

  String? get _bestAddress {
    final addr = profile?['address'] as String? ?? '';
    final manual = profile?['address_manual_input'] as String? ?? '';
    final gps = profile?['gps_location'] as String? ?? '';
    if (addr.isNotEmpty) return addr;
    if (manual.isNotEmpty) return manual;
    if (gps.isNotEmpty) return 'GPS: $gps';
    return null;
  }

  Future<void> _handleLogout() async {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
        contentPadding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
        actionsPadding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
        title: Row(children: [
          Container(width: 32, height: 32, decoration: BoxDecoration(color: const Color(0xFFFEF2F2), borderRadius: BorderRadius.circular(8)), child: const Icon(Icons.logout_rounded, size: 16, color: Color(0xFFEF4444))),
          const SizedBox(width: 10),
          const Text('Системээс гарах?', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
        ]),
        content: Text('Та системээс гарахдаа итгэлтэй байна уу?', style: TextStyle(fontSize: 13, color: Theme.of(context).textTheme.titleSmall?.color)),
        actions: [
          OutlinedButton(
            style: OutlinedButton.styleFrom(foregroundColor: const Color(0xFF64748B), side: const BorderSide(color: Color(0xFFE2E8F0)), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
            onPressed: () => Navigator.of(context).pop(),
            child: Text('Буцах', style: TextStyle(color: Theme.of(context).textTheme.titleSmall?.color)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFEF4444), foregroundColor: Colors.white, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
            onPressed: () async {
              Navigator.of(ctx).pop();
              await Supabase.instance.client.auth.signOut();
              if (mounted) context.go('/login');
            },
            child: const Text('Гарах'),
          ),
        ],
      ),
    );
  }

  Future<void> fetchData() async {
    if (widget.userUuid == null) {
      return;
    }
    try {
      final data = await Supabase.instance.client
        .from('profiles')
        .select()
        .eq('uuid', widget.userUuid!)
        .maybeSingle();

      setState(() {
        profile = data;
      });
    } catch (e) {
      // profile fetch failed
    }
  }

  Future<void> _fetchPfp() async {
    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) return;

      final response = await Supabase.instance.client.storage
        .from('avatars')
        .createSignedUrl('${user.id}/profile.jpg', 60).timeout(const Duration(seconds: 5)).catchError((error) {
          if (error.statusCode == 404) {
            setState(() {
              _pfpUrl = null;
              _pfpLoading = false;
            });
            return '';
          }
          return '';
        });

      setState(() {
        _pfpLoading = false;
      });

      if (!mounted) return;
      setState(() {
        _pfpUrl = response;
      });
    } catch (e) {
      // PFP fetch failed
    }
  }
  
  Future<void> _showDeleteConfirmation() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
        contentPadding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
        actionsPadding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
        title: Row(children: [
          Container(width: 32, height: 32, decoration: BoxDecoration(color: const Color(0xFFFEF2F2), borderRadius: BorderRadius.circular(8)), child: const Icon(Icons.delete_rounded, size: 16, color: Color(0xFFEF4444))),
          const SizedBox(width: 10),
          const Flexible(child: Text('Бүртгэл устгах', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700))),
        ]),
        content: const Text('Та өөрийн бүртгэлийг бүр мөсөн устгахдаа итгэлтэй байна уу? Энэ үйлдлийг буцаах боломжгүй.', style: TextStyle(fontSize: 13, color: Color(0xFF64748B))),
        actions: [
          OutlinedButton(
            style: OutlinedButton.styleFrom(foregroundColor: const Color(0xFF64748B), side: const BorderSide(color: Color(0xFFE2E8F0)), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Үгүй'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFEF4444), foregroundColor: Colors.white, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Устгах'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        
        if (widget.userUuid != null) {
          try {
            await Supabase.instance.client
                .from('user_delete_requests')
                .insert({'user_uuid': widget.userUuid});

            await Supabase.instance.client
              .from('profiles')
              .delete()
              .eq('uuid', widget.userUuid!);

            await Supabase.instance.client.storage.from('avatars').remove(['${widget.userUuid}/profile.jpg']);

            await Supabase.instance.client.auth.signOut();
            
          } catch (e) {
          }
        }

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Бүртгэл амжилттай устгагдлаа')),
          );
          context.go('/login');
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Алдаа гарлаа: $e')),
          );
        }
      }
    }
  }

  Future<void> _fetchPaymentMethod() async {
    setState(() => _paymentLoading = true);
    try {
      final data = await PaymentService.getPaymentMethod();
      if (mounted) setState(() { _paymentMethod = data; _paymentLoading = false; });
    } catch (_) {
      if (mounted) setState(() => _paymentLoading = false);
    }
  }

  Future<void> _removePaymentMethod() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
        contentPadding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
        actionsPadding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
        title: Row(children: [
          Container(width: 32, height: 32, decoration: BoxDecoration(color: const Color(0xFFFEF2F2), borderRadius: BorderRadius.circular(8)), child: const Icon(Icons.delete_outline_rounded, size: 16, color: Color(0xFFEF4444))),
          const SizedBox(width: 10),
          const Flexible(child: Text('Төлбөр арилгах', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700))),
        ]),
        content: const Text('Та энэ төлбөрийн хэрэгслийг устгахдаа итгэлтэй байна уу?', style: TextStyle(fontSize: 13, color: Color(0xFF64748B))),
        actions: [
          OutlinedButton(
            style: OutlinedButton.styleFrom(foregroundColor: const Color(0xFF64748B), side: const BorderSide(color: Color(0xFFE2E8F0)), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Болих'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFEF4444), foregroundColor: Colors.white, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Устгах'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await PaymentService.deletePaymentMethod();
      await _fetchPaymentMethod();
    }
  }

  @override
  void initState() {
    super.initState();
    fetchData();
    _fetchPfp();
    _fetchPaymentMethod();
  }

  @override
  Widget build(BuildContext context) {
    final name = profile?['name'] as String? ?? '';
    final displayName = name.isNotEmpty ? name : 'Хэрэглэгч';
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SingleChildScrollView(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF1E293B), Color(0xFF2563EB)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
              child: Column(children: [
                Container(
                  width: 88, height: 88,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.15),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.6), width: 2.5),
                  ),
                  child: ClipOval(
                    child: _pfpLoading
                        ? const Padding(padding: EdgeInsets.all(22), child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                        : _pfpUrl != null
                            ? Image.network(_pfpUrl!, fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => const Icon(Icons.person_rounded, size: 52, color: Colors.white))
                            : const Icon(Icons.person_rounded, size: 52, color: Colors.white),
                  ),
                ),
                const SizedBox(height: 12),
                Text(displayName, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(12)),
                  child: const Text('Хэрэглэгч', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
                ),
                if (_bestAddress != null) ...[
                  const SizedBox(height: 10),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.location_on_rounded, size: 13, color: Colors.white.withValues(alpha: 0.7)),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          _bestAddress!,
                          style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 12),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
              child: Column(children: [
                _buildPaymentSection(),
                const SizedBox(height: 16),
                _profileCard([
                  _profileTile(Icons.person_outline_rounded, 'Хувийн мэдээлэл', const Color(0xFF2563EB), isLast: false, onTap: () {
                    context.push('/profile', extra: widget.userUuid).then((_) => _fetchPfp());
                  }),
                  _profileTile(Icons.settings_outlined, 'Тохиргоо', const Color(0xFF7C3AED), isLast: false, onTap: () {
                    context.push('/settings');
                  }),
                  _profileTile(Icons.history_rounded, 'Захиалгын түүх', const Color(0xFF22C55E), isLast: false, onTap: () {
                    context.push('/order_history');
                  }),
                  _profileTile(Icons.favorite_border_rounded, 'Хүслийн жагсаалт', const Color(0xFFFF5A7D), isLast: true, onTap: () {
                    context.push('/wishlist');
                  }),
                ]),
                const SizedBox(height: 16),
                _profileCard([
                  _profileTile(Icons.delete_outline_rounded, 'Бүртгэл устгах', const Color(0xFFEF4444), isLast: false, onTap: _showDeleteConfirmation),
                  _profileTile(Icons.logout_rounded, 'Системээс гарах', const Color(0xFFF59E0B), isLast: true, onTap: _handleLogout),
                ]),
                const SizedBox(height: 60),
              ]),
            ),
          ],
        ),
      ),
    );
  }

  // ── Payment section ──────────────────────────────────────────────────────
  Widget _buildPaymentSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(left: 2, bottom: 10),
          child: Text('Төлбөрийн хэрэгсэл', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF64748B), letterSpacing: 0.3)),
        ),
        _paymentLoading
            ? Container(
                height: 90,
                decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 2))]),
                child: const Center(child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF2563EB))),
              )
            : _paymentMethod == null
                ? _buildPaymentNullState()
                : _buildPaymentFilledState(_paymentMethod!),
      ],
    );
  }

  Widget _buildPaymentNullState() {
    return GestureDetector(
      onTap: () => showPaymentSetupDialog(context, onComplete: _fetchPaymentMethod),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Theme.of(context).dividerColor, width: 1.5),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 2))],
        ),
        child: Column(children: [
          Container(
            width: 52, height: 52,
            decoration: BoxDecoration(color: const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(14)),
            child: const Icon(Icons.payments_outlined, size: 26, color: Color(0xFF94A3B8)),
          ),
          const SizedBox(height: 12),
          const Text('Төлбөрийн хэрэгсэл холбогдоогүй', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF1E293B))),
          const SizedBox(height: 6),
          const Text('Банкны карт эсвэл хэтэвч сонгоно уу', style: TextStyle(fontSize: 12, color: Color(0xFF94A3B8))),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(
              child: _paymentOptionPill(
                icon: Icons.credit_card_rounded,
                label: 'Банк / Карт',
                color: const Color(0xFF2563EB),
                bgColor: const Color(0xFFEFF6FF),
                onTap: () => showPaymentSetupDialog(context, onComplete: _fetchPaymentMethod),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _paymentOptionPill(
                icon: Icons.account_balance_wallet_rounded,
                label: 'Хэтэвч',
                color: const Color(0xFF059669),
                bgColor: const Color(0xFFECFDF5),
                onTap: () => showPaymentSetupDialog(context, onComplete: _fetchPaymentMethod),
              ),
            ),
          ]),
        ]),
      ),
    );
  }

  Widget _paymentOptionPill({required IconData icon, required String label, required Color color, required Color bgColor, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.25)),
        ),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 6),
          Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: color)),
        ]),
      ),
    );
  }

  Widget _buildPaymentFilledState(Map<String, dynamic> method) {
    final isBankCard = method['type'] == 'bank_card';
    return isBankCard ? _buildBankCardWidget(method) : _buildWalletWidget(method);
  }

  Widget _buildBankCardWidget(Map<String, dynamic> m) {
    final name = m['cardholder_name'] as String? ?? '—';
    final masked = m['card_masked'] as String? ?? '**** **** **** ????';
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color.fromARGB(255, 47, 54, 66), Color(0xFF2563EB)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [BoxShadow(color: const Color(0xFF2563EB).withValues(alpha: 0.35), blurRadius: 16, offset: const Offset(0, 6))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.credit_card_rounded, color: Colors.white, size: 20),
          const SizedBox(width: 8),
          const Text('Банкны карт', style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
          const Spacer(),
          GestureDetector(
            onTap: () => setState(() => _walletVisible = !_walletVisible),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Icon(_walletVisible ? Icons.visibility_rounded : Icons.visibility_off_rounded, color: Colors.white70, size: 18),
            ),
          ),
          const SizedBox(width: 4),
          _pillBtn('Засах', const Color(0xFF3B82F6), () => showPaymentSetupDialog(context, onComplete: _fetchPaymentMethod)),
          const SizedBox(width: 6),
          _pillBtn('Устгах', const Color(0xFFEF4444), _removePaymentMethod),
        ]),
        const SizedBox(height: 18),
        Text(
          _walletVisible ? masked : '**** **** **** ****',
          style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700, letterSpacing: 3),
        ),
        const SizedBox(height: 12),
        Text(_walletVisible ? name : '••••••••', style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 13, fontWeight: FontWeight.w500, letterSpacing: 1)),
      ]),
    );
  }

  Widget _buildWalletWidget(Map<String, dynamic> m) {
    final rawId = (m['wallet_id'] as String? ?? '').replaceAll('-', '');
    final walletId = rawId.length >= 8 ? rawId.substring(0, 8).toUpperCase() : rawId.toUpperCase();
    final balRaw = m['wallet_balance'];
    final balance = balRaw == null ? 0.0 : (balRaw is num ? balRaw.toDouble() : double.tryParse(balRaw.toString()) ?? 0.0);
    final fmtBalance = '${balance.toStringAsFixed(0)}₮';
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF064E3B), Color(0xFF059669)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [BoxShadow(color: const Color(0xFF059669).withValues(alpha: 0.35), blurRadius: 16, offset: const Offset(0, 6))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.account_balance_wallet_rounded, color: Colors.white, size: 20),
          const SizedBox(width: 8),
          const Text('Хэтэвч', style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
          const Spacer(),
          GestureDetector(
            onTap: () => setState(() => _walletVisible = !_walletVisible),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Icon(_walletVisible ? Icons.visibility_rounded : Icons.visibility_off_rounded, color: Colors.white70, size: 18),
            ),
          ),
          const SizedBox(width: 4),
          _pillBtn('Нэмэх', const Color(0xFF34D399), () => showTopUpDialog(context, onComplete: _fetchPaymentMethod)),
          const SizedBox(width: 6),
          _pillBtn('Устгах', const Color(0xFFEF4444), _removePaymentMethod),
        ]),
        const SizedBox(height: 18),
        Text(
          _walletVisible ? fmtBalance : '•••••₮',
          style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 4),
        Text('ID: ${_walletVisible ? walletId : '••••••••'}', style: TextStyle(color: Colors.white.withValues(alpha: 0.65), fontSize: 11, letterSpacing: 1.5)),
      ]),
    );
  }

  Widget _pillBtn(String label, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.22),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withValues(alpha: 0.45)),
        ),
        child: Text(label, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w700)),
      ),
    );
  }

  Widget _profileCard(List<Widget> children) => Container(
    decoration: BoxDecoration(
      color: Theme.of(context).cardColor,
      borderRadius: BorderRadius.circular(14),
      boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 2))],
    ),
    child: Column(children: children),
  );

  Widget _profileTile(IconData icon, String title, Color color, {required bool isLast, required VoidCallback onTap}) {
    return Column(children: [
      ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        leading: Container(
          width: 38, height: 38,
          decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
          child: Icon(icon, size: 18, color: color),
        ),
        title: Text(title, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Theme.of(context).colorScheme.onSurface)),
        trailing: const Icon(Icons.chevron_right_rounded, size: 16, color: Color(0xFF94A3B8)),
        onTap: onTap,
      ),
      if (!isLast) Divider(height: 1, indent: 70, color: Theme.of(context).dividerColor),
    ]);
  }
}
