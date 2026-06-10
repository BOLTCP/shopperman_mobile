import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shopperman_mobile/services/cart_service.dart';
import 'package:shopperman_mobile/services/order_service.dart';
import 'package:shopperman_mobile/services/payment_service.dart';
import 'package:shopperman_mobile/shared/widgets/dynamic_nav_app_bar.dart';

class CheckoutPage extends StatefulWidget {
  const CheckoutPage({super.key});

  @override
  State<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> {
  bool _loading = true;
  bool _placing = false;

  List<Map<String, dynamic>> _items = [];
  Map<String, dynamic>? _profile;
  Map<String, dynamic>? _paymentMethod;

  // 0 = profile, 1 = custom, 2 = gps
  int _addressMode = 0;
  final _customAddrCtrl = TextEditingController();
  final _customPhoneCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  String? _gpsCoords;
  bool _gettingGps = false;

  // [DEFERRED] Shipping zones & rates — commented out for now (advanced feature)
  // List<Map<String, dynamic>> _zones = [];
  // Map<String, Map<String, dynamic>?> _ratesByZone = {};
  // Map<String, dynamic>? _selectedZone;
  // Map<String, dynamic>? _selectedRate;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _customAddrCtrl.dispose();
    _customPhoneCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final cart = await CartService.getCart();
      final userId = Supabase.instance.client.auth.currentUser?.id;

      final items = cart == null
          ? <Map<String, dynamic>>[]
          : List<Map<String, dynamic>>.from(
              (cart['items'] as List? ?? [])
                  .map((e) => Map<String, dynamic>.from(e as Map)));

      Map<String, dynamic>? profile;
      if (userId != null) {
        profile = await Supabase.instance.client
            .from('profiles')
            .select()
            .eq('uuid', userId)
            .maybeSingle();
      }

      final payment = await PaymentService.getPaymentMethod();

      // [DEFERRED] Shipping zones & rates fetching — commented out for now
      // final zonesRaw = await Supabase.instance.client
      //     .from('shipping_zones')
      //     .select()
      //     .eq('is_active', true)
      //     .order('zone_name');
      // final zones = List<Map<String, dynamic>>.from(zonesRaw);
      //
      // final ratesRaw = await Supabase.instance.client
      //     .from('shipping_rates')
      //     .select()
      //     .eq('is_active', true);
      // final ratesByZone = <String, Map<String, dynamic>?>{};
      // for (final z in zones) {
      //   final zId = z['uuid'] as String;
      //   final match = (ratesRaw as List).cast<Map<String, dynamic>>().where(
      //       (r) => r['zone_uuid'] == zId).toList();
      //   ratesByZone[zId] = match.isNotEmpty ? match.first : null;
      // }

      if (mounted) {
        setState(() {
          _items = items;
          _profile = profile;
          _paymentMethod = payment;
          // [DEFERRED] _zones = zones;
          // [DEFERRED] _ratesByZone = ratesByZone;
          _loading = false;
          final hasProfileAddr =
              (profile?['address'] as String? ?? '').isNotEmpty ||
              (profile?['address_manual_input'] as String? ?? '').isNotEmpty ||
              (profile?['gps_location'] as String? ?? '').isNotEmpty;
          if (!hasProfileAddr) _addressMode = 1;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _loading = false);
    }
  }

  // ── Totals ──────────────────────────────────────────────────────────────
  double get _itemsTotal => _items.fold(0.0, (sum, item) {
        final price = (item['discount_price'] as num?)?.toDouble() ??
            (item['base_price'] as num?)?.toDouble() ??
            0.0;
        final qty = (item['quantity'] as int?) ?? 1;
        return sum + price * qty;
      });

  // [DEFERRED] Shipping rate-based delivery fee — hardcoded to 0 for now
  // double get _deliveryFee {
  //   if (_selectedRate == null) return 0;
  //   final threshold =
  //       (_selectedRate!['free_shipping_threshold'] as num?)?.toDouble();
  //   if (threshold != null && _itemsTotal >= threshold) return 0;
  //   return (_selectedRate!['flat_rate'] as num?)?.toDouble() ?? 0;
  // }
  double get _deliveryFee => 0;

  // [DEFERRED] Free shipping check
  // bool get _isFreeShipping {
  //   if (_selectedRate == null) return false;
  //   final threshold =
  //       (_selectedRate!['free_shipping_threshold'] as num?)?.toDouble();
  //   return threshold != null && _itemsTotal >= threshold;
  // }

  double get _grandTotal => _itemsTotal + _deliveryFee;

  String _fmt(double v) {
    final s = v.toStringAsFixed(0);
    final buf = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write(',');
      buf.write(s[i]);
    }
    return '$buf₮';
  }

  // ── GPS ──────────────────────────────────────────────────────────────────
  Future<void> _getGps() async {
    setState(() => _gettingGps = true);
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) throw 'GPS унтарсан байна';

      LocationPermission perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
        if (perm == LocationPermission.denied) {
          throw 'Байршлын зөвшөөрөл татгалзсан';
        }
      }
      if (perm == LocationPermission.deniedForever) {
        throw 'Байршлын зөвшөөрөл хаасан байна';
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings:
            const LocationSettings(accuracy: LocationAccuracy.high),
      );
      setState(() => _gpsCoords =
          '${pos.latitude.toStringAsFixed(6)}, ${pos.longitude.toStringAsFixed(6)}');
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('$e'),
          backgroundColor: const Color(0xFFEF4444),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ));
      }
    } finally {
      if (mounted) setState(() => _gettingGps = false);
    }
  }

  // ── Address builders ───────────────────────────────────────────────────────
  Map<String, dynamic> _buildShippingAddress() {
    final name =
        '${_profile?['name'] ?? ''} ${_profile?['surname'] ?? ''}'.trim();
    if (_addressMode == 0 && _profile != null) {
      return {
        'name': name,
        'phone': _profile!['delivery_phone'] ?? _profile!['phone_number'] ?? '',
        'address': _profile!['address'] ?? '',
        'gps_location': _profile!['gps_location'],
        'source': 'profile',
      };
    }
    if (_addressMode == 2) {
      return {
        'name': name,
        'phone': _profile?['delivery_phone'] ?? _profile?['phone_number'] ?? '',
        'address': 'GPS: $_gpsCoords',
        'gps_location': _gpsCoords,
        'source': 'gps',
      };
    }
    return {
      'name': name,
      'phone': _customPhoneCtrl.text.trim(),
      'address': _customAddrCtrl.text.trim(),
      'gps_location': null,
      'source': 'custom',
    };
  }

  Map<String, dynamic> _buildPaymentSnapshot() {
    if (_paymentMethod == null) return {};
    if (_paymentMethod!['type'] == 'bank_card') {
      return {
        'type': 'bank_card',
        'card_masked': _paymentMethod!['card_masked'],
        'cardholder_name': _paymentMethod!['cardholder_name'],
      };
    }
    return {
      'type': 'wallet',
      'wallet_id': _paymentMethod!['wallet_id'],
    };
  }

  // ── Validation ─────────────────────────────────────────────────────────────
  String? _validate() {
    if (_items.isEmpty) return 'Сагс хоосон байна';
    if (_paymentMethod == null) return 'Төлбөрийн хэрэгсэл сонгоогүй байна';
    // [DEFERRED] if (_selectedZone == null) return 'Хүргэлтийн бүс сонгоно уу';
    if (_addressMode == 0) {
      final hasProfileAddr =
          ((_profile?['address'] as String? ?? '').isNotEmpty ||
           (_profile?['address_manual_input'] as String? ?? '').isNotEmpty ||
           (_profile?['gps_location'] as String? ?? '').isNotEmpty);
      if (!hasProfileAddr) {
        return 'Профайлд хаяг тохируулаагүй байна. Тусгай хаяг ашиглана уу';
      }
    } else if (_addressMode == 1) {
      if (_customAddrCtrl.text.trim().isEmpty) {
        return 'Хүргэлтийн хаяг оруулна уу';
      }
    } else {
      if (_gpsCoords == null || _gpsCoords!.isEmpty) {
        return 'GPS байршил тогтоогоогүй байна';
      }
    }
    return null;
  }

  // ── Place order ────────────────────────────────────────────────────────────
  Future<void> _placeOrder() async {
    final err = _validate();
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(err),
        backgroundColor: const Color(0xFFEF4444),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ));
      return;
    }

    final confirmed = await _showConfirmationDialog();
    if (!confirmed || !mounted) return;

    setState(() => _placing = true);
    try {
      print(_items);
      final addr = _buildShippingAddress();
      await OrderService.createOrder(
        items: _items,
        totalAmount: _itemsTotal,
        deliveryFee: _deliveryFee,
        grandTotal: _grandTotal,
        shippingAddress: addr,
        billingAddress: addr,
        useProfileAddress: _addressMode == 0,
        paymentMethodType: _paymentMethod?['type'] as String? ?? '',
        paymentMethodSnapshot: _buildPaymentSnapshot(),
        // [DEFERRED] shippingZoneUuid: _selectedZone?['uuid'] as String?,
        shippingZoneUuid: null,
        deliveryNotes: _notesCtrl.text.trim(),
        gpsLocation: addr['gps_location'] as String?,
      );
      await CartService.clearCart();
      if (mounted) {
        setState(() => _placing = false);
        await _showSuccessDialog(addr);
        if (mounted) context.go('/home');
      }
    } catch (e) {
      if (mounted) {
        setState(() => _placing = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Алдаа гарлаа: $e'),
          backgroundColor: const Color(0xFFEF4444),
          behavior: SnackBarBehavior.floating,
        ));
      }
    }
  }

  // ── Confirmation dialog ────────────────────────────────────────────────────
  Future<bool> _showConfirmationDialog() async {
    return await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => AlertDialog(
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
            contentPadding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
            actionsPadding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
            title: Row(children: [
              Container(
                width: 34, height: 34,
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.receipt_long_rounded,
                    size: 18, color: Color(0xFF2563EB)),
              ),
              const SizedBox(width: 10),
              const Flexible(
                child: Text('Захиалга баталгаажуулах',
                    style:
                        TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
              ),
            ]),
            content: Column(mainAxisSize: MainAxisSize.min, children: [
              const SizedBox(height: 6),
              _dlgRow('Бүтээгдэхүүн', '${_items.length} төрөл'),
              _dlgRow('Нийт дүн', _fmt(_itemsTotal)),
              _dlgRow('Хүргэлт',
                  _deliveryFee == 0 ? 'Үнэгүй' : _fmt(_deliveryFee)),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Divider(height: 1, color: Color(0xFFE2E8F0)),
              ),
              _dlgRow('Нийт төлөх', _fmt(_grandTotal), bold: true),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF7ED),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFFED7AA)),
                ),
                child: const Row(children: [
                  Icon(Icons.info_outline_rounded,
                      size: 14, color: Color(0xFFF59E0B)),
                  SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Захиалга батлагдсаны дараа 7 хоногийн дотор буцаах хүсэлт илгээж болно.',
                      style: TextStyle(
                          fontSize: 11,
                          color: Color(0xFF92400E),
                          height: 1.4),
                    ),
                  ),
                ]),
              ),
            ]),
            actions: [
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF64748B),
                  side: const BorderSide(color: Color(0xFFE2E8F0)),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Болих'),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2563EB),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Баталгаажуулах'),
              ),
            ],
          ),
        ) ??
        false;
  }

  Widget _dlgRow(String label, String value, {bool bold = false}) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(children: [
          Text(label,
              style: const TextStyle(fontSize: 13, color: Color(0xFF64748B))),
          const Spacer(),
          Text(value,
              style: TextStyle(
                  fontSize: 13,
                  fontWeight:
                      bold ? FontWeight.w800 : FontWeight.w600,
                  color: const Color(0xFF1E293B))),
        ]),
      );

  // ── Success dialog ─────────────────────────────────────────────────────────
  Future<void> _showSuccessDialog(Map<String, dynamic> addr) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Dialog(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        insetPadding: const EdgeInsets.symmetric(horizontal: 28),
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 72, height: 72,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF059669), Color(0xFF10B981)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                      color: const Color(0xFF059669).withValues(alpha: 0.3),
                      blurRadius: 16,
                      offset: const Offset(0, 6))
                ],
              ),
              child: const Icon(Icons.check_rounded,
                  size: 36, color: Colors.white),
            ),
            const SizedBox(height: 18),
            const Text('Захиалга амжилттай!',
                style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF1E293B))),
            const SizedBox(height: 8),
            Text(
              addr['source'] == 'profile'
                  ? 'Профайлын хаягаар захиалга баталгаажлаа.'
                  : 'Тусгай хаягаар захиалга баталгаажлаа.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontSize: 13,
                  color: Color(0xFF64748B),
                  height: 1.4),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFEFF6FF),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Row(children: [
                Icon(Icons.notifications_outlined,
                    size: 16, color: Color(0xFF2563EB)),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Захиалга ачигдсан эсвэл хүргэлтэд гарсан үед мэдэгдэл ирэх болно.',
                    style: TextStyle(
                        fontSize: 11,
                        color: Color(0xFF1E40AF),
                        height: 1.4),
                  ),
                ),
              ]),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(ctx),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2563EB),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(vertical: 13),
                ),
                child: const Text('Нүүр хуудас руу',
                    style: TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w700)),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  // ── Build ──────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        appBar: DynamicNavAppBar(
          title: 'Захиалга оруулах',
          currentLocation: NavLocation.other,
          showBackButton: true,
        ),
        body: const Center(
          child: CircularProgressIndicator(
              color: Color(0xFF2563EB), strokeWidth: 2.5),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: DynamicNavAppBar(
        title: 'Захиалга оруулах',
        subtitle: '${_items.length} бүтээгдэхүүн',
        currentLocation: NavLocation.other,
        showBackButton: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _label('Бүтээгдэхүүнүүд'),
          _buildItemsCard(),
          const SizedBox(height: 20),
          _label('Хүргэлтийн хаяг'),
          _buildAddressSection(),
          const SizedBox(height: 20),
          // [DEFERRED] Shipping zone picker — commented out for now
          // _label('Хүргэлтийн бүс'),
          // _buildZoneSection(),
          // const SizedBox(height: 20),
          _label('Төлбөрийн хэрэгсэл'),
          _buildPaymentReadOnly(),
          const SizedBox(height: 20),
          _label('Үнийн дүн'),
          _buildPriceCard(),
          const SizedBox(height: 20),
          _label('Хүргэлтийн тэмдэглэл (заавал биш)'),
          _buildNotesField(),
          const SizedBox(height: 100),
        ]),
      ),
      bottomNavigationBar: _buildBottomBar(),
    );
  }

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(text,
            style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: Color(0xFF64748B),
                letterSpacing: 0.3)),
      );

  // ── Items card ─────────────────────────────────────────────────────────────
  Widget _buildItemsCard() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: const [
          BoxShadow(
              color: Color(0x0A000000), blurRadius: 8, offset: Offset(0, 2))
        ],
      ),
      child: Column(
        children: _items.asMap().entries.map((e) {
          final idx = e.key;
          final item = e.value;
          final isLast = idx == _items.length - 1;
          final price = (item['discount_price'] as num?)?.toDouble() ??
              (item['base_price'] as num?)?.toDouble() ??
              0.0;
          final qty = (item['quantity'] as int?) ?? 1;
          final lineTotal = price * qty;
          final thumbUrl = item['thumbnail_url'] as String?;

          return Column(children: [
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(children: [
                Container(
                  width: 48, height: 48,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: thumbUrl != null && thumbUrl.isNotEmpty
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.network(thumbUrl,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => const Icon(
                                  Icons.image_outlined,
                                  size: 22,
                                  color: Color(0xFFCBD5E1))),
                        )
                      : const Icon(Icons.image_outlined,
                          size: 22, color: Color(0xFFCBD5E1)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text(item['name'] as String? ?? '',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF1E293B))),
                    const SizedBox(height: 3),
                    Text('${qty}ш × ${_fmt(price)}',
                        style: const TextStyle(
                            fontSize: 11, color: Color(0xFF94A3B8))),
                  ]),
                ),
                Text(_fmt(lineTotal),
                    style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1E293B))),
              ]),
            ),
            if (!isLast)
              const Divider(height: 1, indent: 74, color: Color(0xFFF1F5F9)),
          ]);
        }).toList(),
      ),
    );
  }

  // ── Address section ────────────────────────────────────────────────────────
  Widget _buildAddressSection() {
    return Column(children: [
      Container(
        decoration: BoxDecoration(
          color: const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(12),
        ),
        padding: const EdgeInsets.all(4),
        child: Row(children: [
          _addrTab(
            label: 'Профайлын хаяг',
            icon: Icons.person_outline_rounded,
            selected: _addressMode == 0,
            activeColor: const Color(0xFF2563EB),
            onTap: () => setState(() => _addressMode = 0),
          ),
          _addrTab(
            label: 'Тусгай хаяг',
            icon: Icons.edit_location_alt_outlined,
            selected: _addressMode == 1,
            activeColor: const Color(0xFF7C3AED),
            onTap: () => setState(() => _addressMode = 1),
          ),
          _addrTab(
            label: 'GPS хаяг',
            icon: Icons.my_location_rounded,
            selected: _addressMode == 2,
            activeColor: const Color(0xFF059669),
            onTap: () => setState(() => _addressMode = 2),
          ),
        ]),
      ),
      const SizedBox(height: 10),
      AnimatedSwitcher(
        duration: const Duration(milliseconds: 200),
        child: _addressMode == 0
            ? _buildProfileAddressCard()
            : _addressMode == 1
                ? _buildCustomAddressCard()
                : _buildGpsAddressCard(),
      ),
    ]);
  }

  Widget _addrTab({
    required String label,
    required IconData icon,
    required bool selected,
    required Color activeColor,
    required VoidCallback onTap,
  }) =>
      Expanded(
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 9),
            decoration: BoxDecoration(
              color: selected ? Colors.white : Colors.transparent,
              borderRadius: BorderRadius.circular(9),
              boxShadow: selected
                  ? const [
                      BoxShadow(color: Color(0x0F000000), blurRadius: 4)
                    ]
                  : null,
            ),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(icon,
                  size: 13,
                  color:
                      selected ? activeColor : const Color(0xFF94A3B8)),
              const SizedBox(width: 5),
              Flexible(
                child: Text(label,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: selected
                            ? activeColor
                            : const Color(0xFF94A3B8))),
              ),
            ]),
          ),
        ),
      );

  Widget _buildProfileAddressCard() {
    final name =
        '${_profile?['name'] ?? ''} ${_profile?['surname'] ?? ''}'.trim();
    final phone = _profile?['delivery_phone'] as String? ??
        _profile?['phone_number'] as String? ??
        '';
    final dropdownAddr = _profile?['address'] as String? ?? '';
    final manualAddr = _profile?['address_manual_input'] as String? ?? '';
    final gpsAddr = _profile?['gps_location'] as String? ?? '';

    final primaryAddr = dropdownAddr.isNotEmpty
        ? dropdownAddr
        : manualAddr.isNotEmpty
            ? manualAddr
            : gpsAddr.isNotEmpty
                ? 'GPS: $gpsAddr'
                : '';
    final hasAddr = primaryAddr.isNotEmpty;

    final extras = <String>[];
    if (dropdownAddr.isNotEmpty && manualAddr.isNotEmpty) extras.add(manualAddr);
    if (gpsAddr.isNotEmpty && primaryAddr != 'GPS: $gpsAddr') extras.add('GPS: $gpsAddr');

    return Container(
      key: const ValueKey('profile'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: hasAddr
              ? const Color(0xFF2563EB).withValues(alpha: 0.3)
              : const Color(0xFFFFCDD2),
        ),
        boxShadow: const [
          BoxShadow(
              color: Color(0x0A000000), blurRadius: 8, offset: Offset(0, 2))
        ],
      ),
      child: hasAddr
          ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Container(
                  width: 30, height: 30,
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.location_on_outlined,
                      size: 15, color: Color(0xFF2563EB)),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(primaryAddr,
                          style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF1E293B))),
                      for (final extra in extras) ...[
                        const SizedBox(height: 3),
                        Text(extra,
                            style: const TextStyle(
                                fontSize: 11, color: Color(0xFF64748B))),
                      ],
                    ],
                  ),
                ),
              ]),
              if (name.isNotEmpty || phone.isNotEmpty) ...[
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.only(left: 40),
                  child: Text(
                    [if (name.isNotEmpty) name, if (phone.isNotEmpty) phone]
                        .join(' · '),
                    style: const TextStyle(
                        fontSize: 11, color: Color(0xFF94A3B8)),
                  ),
                ),
              ],
            ])
          : Row(children: [
              const Icon(Icons.warning_amber_rounded,
                  size: 16, color: Color(0xFFEF4444)),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Профайлд хаяг тохируулаагүй байна. Тусгай хаяг ашиглана уу.',
                  style:
                      TextStyle(fontSize: 12, color: Color(0xFFEF4444)),
                ),
              ),
            ]),
    );
  }

  Widget _buildCustomAddressCard() {
    return Container(
      key: const ValueKey('custom'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border:
            Border.all(color: const Color(0xFF7C3AED).withValues(alpha: 0.3)),
        boxShadow: const [
          BoxShadow(
              color: Color(0x0A000000), blurRadius: 8, offset: Offset(0, 2))
        ],
      ),
      child: Column(children: [
        _addrField(
          ctrl: _customAddrCtrl,
          label: 'Хаяг',
          hint: 'Дүүрэг, хороо, байр, тоот...',
          icon: Icons.location_on_outlined,
          color: const Color(0xFF7C3AED),
        ),
        const SizedBox(height: 10),
        _addrField(
          ctrl: _customPhoneCtrl,
          label: 'Хүргэлтийн утас',
          hint: '9X-XX-XXXX',
          icon: Icons.phone_outlined,
          color: const Color(0xFF7C3AED),
          keyboardType: TextInputType.phone,
        ),
      ]),
    );
  }

  Widget _addrField({
    required TextEditingController ctrl,
    required String label,
    required String hint,
    required IconData icon,
    required Color color,
    TextInputType? keyboardType,
  }) =>
      TextField(
        controller: ctrl,
        keyboardType: keyboardType,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          prefixIcon: Icon(icon, size: 18),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(color: color, width: 1.5),
          ),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        ),
      );

  Widget _buildGpsAddressCard() {
    return Container(
      key: const ValueKey('gps'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
            color: _gpsCoords != null
                ? const Color(0xFF059669).withValues(alpha: 0.4)
                : const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(
              color: Color(0x0A000000), blurRadius: 8, offset: Offset(0, 2))
        ],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        GestureDetector(
          onTap: _gettingGps ? null : _getGps,
          child: Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: _gpsCoords != null
                  ? const Color(0xFFECFDF5)
                  : const Color(0xFFF8FAFF),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                  color: _gpsCoords != null
                      ? const Color(0xFF059669)
                      : const Color(0xFFE2E8F0)),
            ),
            child: Row(children: [
              Container(
                width: 36, height: 36,
                decoration: BoxDecoration(
                  color: _gpsCoords != null
                      ? const Color(0xFF059669)
                      : const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: _gettingGps
                    ? const Padding(
                        padding: EdgeInsets.all(8),
                        child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Color(0xFF059669)))
                    : Icon(Icons.my_location_rounded,
                        size: 18,
                        color: _gpsCoords != null
                            ? Colors.white
                            : const Color(0xFF94A3B8)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _gpsCoords != null
                            ? 'Байршил тогтоосон'
                            : 'Одоогийн байршлыг тогтоох',
                        style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: _gpsCoords != null
                                ? const Color(0xFF059669)
                                : const Color(0xFF1E293B)),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _gpsCoords ?? 'GPS-ээр хүргэлтийн байршлаа зааж өгнө',
                        style: const TextStyle(
                            fontSize: 11, color: Color(0xFF94A3B8)),
                      ),
                    ]),
              ),
              if (_gpsCoords != null)
                GestureDetector(
                  onTap: () => setState(() => _gpsCoords = null),
                  child: const Icon(Icons.close_rounded,
                      size: 18, color: Color(0xFF94A3B8)),
                ),
            ]),
          ),
        ),
        if (_gpsCoords != null) ...[
          const SizedBox(height: 10),
          Row(children: [
            Container(
              width: 26, height: 26,
              decoration: BoxDecoration(
                color: const Color(0xFFECFDF5),
                borderRadius: BorderRadius.circular(7),
              ),
              child: const Icon(Icons.check_circle_rounded,
                  size: 14, color: Color(0xFF059669)),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'GPS: $_gpsCoords',
                style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1E293B)),
              ),
            ),
          ]),
        ],
      ]),
    );
  }

  // [DEFERRED] Zone picker — commented out for now (advanced feature)
  // Uncomment this and the state variables + _load() fetching to re-enable.
  // Widget _buildZoneSection() {
  //   if (_zones.isEmpty) {
  //     return Container(
  //       padding: const EdgeInsets.all(14),
  //       decoration: BoxDecoration(
  //         color: Colors.white,
  //         borderRadius: BorderRadius.circular(14),
  //         boxShadow: const [
  //           BoxShadow(color: Color(0x0A000000), blurRadius: 8, offset: Offset(0, 2))
  //         ],
  //       ),
  //       child: const Center(
  //         child: CircularProgressIndicator(color: Color(0xFF2563EB), strokeWidth: 2),
  //       ),
  //     );
  //   }
  //
  //   return SizedBox(
  //     height: 108,
  //     child: ListView.builder(
  //       scrollDirection: Axis.horizontal,
  //       padding: EdgeInsets.zero,
  //       itemCount: _zones.length,
  //       itemBuilder: (ctx, i) {
  //         final zone = _zones[i];
  //         final zId = zone['uuid'] as String;
  //         final rate = _ratesByZone[zId];
  //         final isSelected = _selectedZone?['uuid'] == zId;
  //
  //         final flatRate = (rate?['flat_rate'] as num?)?.toDouble() ?? 0;
  //         final threshold =
  //             (rate?['free_shipping_threshold'] as num?)?.toDouble();
  //         final isFree =
  //             threshold != null && _itemsTotal >= threshold;
  //         final minDays = rate?['estimated_days_min'] as int?;
  //         final maxDays = rate?['estimated_days_max'] as int?;
  //         final feeLabel = isFree
  //             ? 'Үнэгүй'
  //             : (rate == null ? 'Хүргэлт байхгүй' : _fmt(flatRate));
  //         final daysLabel = (minDays != null && maxDays != null)
  //             ? '$minDays–$maxDays өдөр'
  //             : null;
  //
  //         return GestureDetector(
  //           onTap: () => setState(() {
  //             _selectedZone = zone;
  //             _selectedRate = rate;
  //           }),
  //           child: AnimatedContainer(
  //             duration: const Duration(milliseconds: 180),
  //             width: 138,
  //             margin: EdgeInsets.only(right: i < _zones.length - 1 ? 10 : 0),
  //             padding: const EdgeInsets.all(12),
  //             decoration: BoxDecoration(
  //               color: isSelected
  //                   ? const Color(0xFFEFF6FF)
  //                   : Colors.white,
  //               borderRadius: BorderRadius.circular(14),
  //               border: Border.all(
  //                 color: isSelected
  //                     ? const Color(0xFF2563EB)
  //                     : const Color(0xFFE2E8F0),
  //                 width: isSelected ? 1.5 : 1,
  //               ),
  //               boxShadow: const [
  //                 BoxShadow(
  //                     color: Color(0x0A000000),
  //                     blurRadius: 8,
  //                     offset: Offset(0, 2))
  //               ],
  //             ),
  //             child: Column(
  //                 crossAxisAlignment: CrossAxisAlignment.start,
  //                 children: [
  //                   Row(children: [
  //                     Expanded(
  //                       child: Text(
  //                         zone['zone_name'] as String? ?? '',
  //                         style: TextStyle(
  //                             fontSize: 12,
  //                             fontWeight: FontWeight.w700,
  //                             color: isSelected
  //                                 ? const Color(0xFF1E293B)
  //                                 : const Color(0xFF64748B)),
  //                       ),
  //                     ),
  //                     if (isSelected)
  //                       const Icon(Icons.check_circle_rounded,
  //                           size: 14, color: Color(0xFF2563EB)),
  //                   ]),
  //                   const Spacer(),
  //                   Text(
  //                     feeLabel,
  //                     style: TextStyle(
  //                         fontSize: 16,
  //                         fontWeight: FontWeight.w800,
  //                         color: isFree
  //                             ? const Color(0xFF059669)
  //                             : const Color(0xFF1E293B)),
  //                   ),
  //                   if (daysLabel != null)
  //                     Text(daysLabel,
  //                         style: const TextStyle(
  //                             fontSize: 10, color: Color(0xFF94A3B8))),
  //                   if (threshold != null && !isFree)
  //                     Text(
  //                       '${_fmt(threshold)}+ үнэгүй',
  //                       style: const TextStyle(
  //                           fontSize: 9,
  //                           color: Color(0xFF059669),
  //                           fontWeight: FontWeight.w600),
  //                     ),
  //                 ]),
  //           ),
  //         );
  //       },
  //     ),
  //   );
  // }

  // ── Payment readonly ───────────────────────────────────────────────────────
  Widget _buildPaymentReadOnly() {
    if (_paymentMethod == null) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFFFCDD2)),
          boxShadow: const [
            BoxShadow(
                color: Color(0x0A000000), blurRadius: 8, offset: Offset(0, 2))
          ],
        ),
        child: const Row(children: [
          Icon(Icons.error_outline_rounded, size: 16, color: Color(0xFFEF4444)),
          SizedBox(width: 8),
          Text('Төлбөрийн хэрэгсэл тохируулаагүй',
              style: TextStyle(fontSize: 13, color: Color(0xFFEF4444))),
        ]),
      );
    }

    final isBankCard = _paymentMethod!['type'] == 'bank_card';
    final balRaw = _paymentMethod!['wallet_balance'];
    final balance = balRaw == null
        ? 0.0
        : (balRaw is num
            ? balRaw.toDouble()
            : double.tryParse(balRaw.toString()) ?? 0.0);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: const [
          BoxShadow(
              color: Color(0x0A000000), blurRadius: 8, offset: Offset(0, 2))
        ],
      ),
      child: Row(children: [
        Container(
          width: 38, height: 38,
          decoration: BoxDecoration(
            color: isBankCard
                ? const Color(0xFFEFF6FF)
                : const Color(0xFFECFDF5),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            isBankCard
                ? Icons.credit_card_rounded
                : Icons.account_balance_wallet_rounded,
            size: 18,
            color: isBankCard
                ? const Color(0xFF2563EB)
                : const Color(0xFF059669),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(isBankCard ? 'Банкны карт' : 'Хэтэвч',
                style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1E293B))),
            Text(
              isBankCard
                  ? (_paymentMethod!['card_masked'] as String? ?? '****')
                  : 'Үлдэгдэл: ${balance.toStringAsFixed(0)}₮',
              style:
                  const TextStyle(fontSize: 11, color: Color(0xFF94A3B8)),
            ),
          ]),
        ),
        Container(
          padding:
              const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: const Color(0xFFECFDF5),
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Text('Идэвхтэй',
              style: TextStyle(
                  fontSize: 10,
                  color: Color(0xFF059669),
                  fontWeight: FontWeight.w600)),
        ),
      ]),
    );
  }

  // ── Price breakdown ────────────────────────────────────────────────────────
  Widget _buildPriceCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: const [
          BoxShadow(
              color: Color(0x0A000000), blurRadius: 8, offset: Offset(0, 2))
        ],
      ),
      child: Column(children: [
        _priceRow('Барааны нийт', _fmt(_itemsTotal)),
        const SizedBox(height: 8),
        _priceRow('Хүргэлт', _deliveryFee == 0 ? 'Үнэгүй' : _fmt(_deliveryFee)),
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 10),
          child: Divider(height: 1, color: Color(0xFFE2E8F0)),
        ),
        _priceRow('Нийт төлөх', _fmt(_grandTotal), bold: true, large: true),
      ]),
    );
  }

  Widget _priceRow(String label, String value,
          {bool bold = false, bool large = false}) =>
      Row(children: [
        Text(label,
            style: TextStyle(
                fontSize: large ? 14 : 13,
                fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
                color: const Color(0xFF64748B))),
        const Spacer(),
        Text(value,
            style: TextStyle(
                fontSize: large ? 17 : 13,
                fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
                color: const Color(0xFF1E293B))),
      ]);

  // ── Notes field ────────────────────────────────────────────────────────────
  Widget _buildNotesField() => Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: const [
            BoxShadow(
                color: Color(0x0A000000), blurRadius: 8, offset: Offset(0, 2))
          ],
        ),
        child: TextField(
          controller: _notesCtrl,
          maxLines: 3,
          decoration: InputDecoration(
            hintText: 'Нэмэлт тайлбар — давхар, орцны код гэх мэт...',
            hintStyle: const TextStyle(fontSize: 12, color: Color(0xFFCBD5E1)),
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none),
            filled: true,
            fillColor: Colors.white,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          ),
        ),
      );

  // ── Bottom bar ─────────────────────────────────────────────────────────────
  Widget _buildBottomBar() {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
              color: Color(0x12000000),
              blurRadius: 16,
              offset: Offset(0, -4))
        ],
      ),
      padding: EdgeInsets.fromLTRB(
          16, 14, 16, MediaQuery.of(context).padding.bottom + 14),
      child: SizedBox(
        width: double.infinity,
        height: 52,
        child: ElevatedButton(
          onPressed: _placing ? null : _placeOrder,
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF2563EB),
            foregroundColor: Colors.white,
            elevation: 0,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
          child: _placing
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                      strokeWidth: 2.5, color: Colors.white))
              : Text('Захиалах · ${_fmt(_grandTotal)}',
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w700)),
        ),
      ),
    );
  }
}
