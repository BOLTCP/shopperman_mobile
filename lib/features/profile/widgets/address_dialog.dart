import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// ── Mongolian address data ────────────────────────────────────────────────────
const _kProvinces = [
  'Улаанбаатар', 'Архангай', 'Баян-Өлгий', 'Баянхонгор', 'Булган',
  'Говь-Алтай', 'Говьсүмбэр', 'Дархан-Уул', 'Дорноговь', 'Дорнод',
  'Дундговь', 'Завхан', 'Орхон', 'Өвөрхангай', 'Өмнөговь',
  'Сүхбаатар', 'Сэлэнгэ', 'Төв', 'Увс', 'Ховд', 'Хөвсгөл', 'Хэнтий',
];

const _kUBDistricts = [
  'Баянзүрх дүүрэг', 'Баянгол дүүрэг', 'Сүхбаатар дүүрэг',
  'Чингэлтэй дүүрэг', 'Хан-Уул дүүрэг', 'Сонгинохайрхан дүүрэг',
  'Налайх дүүрэг', 'Багануур дүүрэг', 'Багахангай дүүрэг',
];

const _kUBHoroo = {
  'Баянзүрх дүүрэг': 26,
  'Баянгол дүүрэг': 21,
  'Сүхбаатар дүүрэг': 20,
  'Чингэлтэй дүүрэг': 20,
  'Хан-Уул дүүрэг': 16,
  'Сонгинохайрхан дүүрэг': 32,
  'Налайх дүүрэг': 6,
  'Багануур дүүрэг': 4,
  'Багахангай дүүрэг': 2,
};

// ── Public show-dialog helper ─────────────────────────────────────────────────
Future<void> showAddressDialog(
  BuildContext context, {
  required String userUuid,
  required Map<String, dynamic>? profile,
  required VoidCallback onSaved,
}) {
  return showDialog(
    context: context,
    barrierDismissible: false,
    builder: (_) => _AddressDialog(
      userUuid: userUuid,
      profile: profile,
      onSaved: onSaved,
    ),
  );
}

// ── Dialog widget ─────────────────────────────────────────────────────────────
class _AddressDialog extends StatefulWidget {
  final String userUuid;
  final Map<String, dynamic>? profile;
  final VoidCallback onSaved;

  const _AddressDialog({
    required this.userUuid,
    required this.profile,
    required this.onSaved,
  });

  @override
  State<_AddressDialog> createState() => _AddressDialogState();
}

class _AddressDialogState extends State<_AddressDialog> {
  // 0 = house/гэр, 1 = apartment/байр
  int _type = 0;

  String? _province;
  String? _district;
  String? _section;

  // house controllers
  final _streetCtrl = TextEditingController();
  final _doorCtrl = TextEditingController();

  // apartment controllers
  final _buildingCtrl = TextEditingController();
  final _entranceCtrl = TextEditingController();
  final _floorCtrl = TextEditingController();
  final _roomCtrl = TextEditingController();

  final _manualCtrl = TextEditingController();

  bool _samePhone = true;
  late final TextEditingController _primaryPhoneCtrl;
  final _deliveryPhoneCtrl = TextEditingController();

  String? _gps;
  bool _gettingGps = false;
  bool _saving = false;

  // ── Derived cascades ──────────────────────────────────────────────────────
  List<String> get _districts =>
      _province == 'Улаанбаатар' ? _kUBDistricts : [];

  List<String> get _sections {
    if (_province == 'Улаанбаатар' && _district != null) {
      final count = _kUBHoroo[_district] ?? 20;
      return List.generate(count, (i) => '${i + 1}-р хороо');
    }
    return [];
  }

  @override
  void initState() {
    super.initState();
    _primaryPhoneCtrl = TextEditingController(
      text: widget.profile?['phone_number'] as String? ?? '',
    );
  }

  @override
  void dispose() {
    _streetCtrl.dispose();
    _doorCtrl.dispose();
    _buildingCtrl.dispose();
    _entranceCtrl.dispose();
    _floorCtrl.dispose();
    _roomCtrl.dispose();
    _manualCtrl.dispose();
    _primaryPhoneCtrl.dispose();
    _deliveryPhoneCtrl.dispose();
    super.dispose();
  }

  // ── Build formatted address string ────────────────────────────────────────
  String _buildAddress() {
    final parts = <String>[
      if (_province != null) _province!,
      if (_district != null) _district!,
      if (_section != null) _section!,
      if (_type == 0) ...[
        if (_streetCtrl.text.isNotEmpty) _streetCtrl.text,
        if (_doorCtrl.text.isNotEmpty) '${_doorCtrl.text} тоот',
      ] else ...[
        if (_buildingCtrl.text.isNotEmpty) _buildingCtrl.text,
        if (_entranceCtrl.text.isNotEmpty) '${_entranceCtrl.text}-р орц',
        if (_floorCtrl.text.isNotEmpty) '${_floorCtrl.text}-р давхар',
        if (_roomCtrl.text.isNotEmpty) '${_roomCtrl.text} тоот',
      ],
    ];
    return parts.join(', ');
  }

  // ── GPS ───────────────────────────────────────────────────────────────────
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
      setState(() => _gps =
          '${pos.latitude.toStringAsFixed(6)}, ${pos.longitude.toStringAsFixed(6)}');
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('$e'),
          backgroundColor: const Color(0xFFEF4444),
          behavior: SnackBarBehavior.floating,
        ));
      }
    } finally {
      if (mounted) setState(() => _gettingGps = false);
    }
  }

  // ── Save ──────────────────────────────────────────────────────────────────
  Future<void> _save() async {
    final deliveryPhone = _samePhone
        ? _primaryPhoneCtrl.text
        : (_deliveryPhoneCtrl.text.isEmpty
            ? _primaryPhoneCtrl.text
            : _deliveryPhoneCtrl.text);

    setState(() => _saving = true);
    try {
      await Supabase.instance.client.from('profiles').update({
        'address': _buildAddress(),
        'address_manual_input': _manualCtrl.text,
        'gps_location': _gps,
        'phone_number': _primaryPhoneCtrl.text,
        'delivery_phone': deliveryPhone,
      }).eq('uuid', widget.userUuid);

      if (!mounted) return;
      Navigator.of(context).pop();
      widget.onSaved();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Алдаа: $e'),
          backgroundColor: const Color(0xFFEF4444),
          behavior: SnackBarBehavior.floating,
        ));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  // ── Input decoration ──────────────────────────────────────────────────────
  InputDecoration _dec(String label, {IconData? icon, String? hint}) =>
      InputDecoration(
        labelText: label,
        hintText: hint,
        labelStyle: const TextStyle(color: Color(0xFF64748B), fontSize: 13),
        floatingLabelStyle: const TextStyle(
            color: Color(0xFF2563EB),
            fontWeight: FontWeight.w600,
            fontSize: 12),
        prefixIcon: icon != null
            ? Icon(icon, size: 17, color: const Color(0xFF94A3B8))
            : null,
        filled: true,
        fillColor: const Color(0xFFF8FAFF),
        isDense: true,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide:
                const BorderSide(color: Color(0xFF2563EB), width: 1.5)),
      );

  // ── Section label helper ──────────────────────────────────────────────────
  Widget _sectionLabel(String text) => Text(text,
      style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: Color(0xFF1E293B)));

  // ── Dropdown helper ───────────────────────────────────────────────────────
  Widget _dropdown({
    required String label,
    required String? value,
    required List<String> items,
    required ValueChanged<String?> onChanged,
    IconData? icon,
  }) =>
      DropdownButtonFormField<String>(
        value: value,
        isExpanded: true,
        decoration: _dec(label, icon: icon),
        style: const TextStyle(fontSize: 13, color: Color(0xFF1E293B)),
        icon: const Icon(Icons.expand_more_rounded,
            size: 18, color: Color(0xFF94A3B8)),
        items: items
            .map((e) => DropdownMenuItem(value: e, child: Text(e)))
            .toList(),
        onChanged: onChanged,
      );

  // ── BUILD ─────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      insetPadding:
          const EdgeInsets.symmetric(horizontal: 14, vertical: 24),
      child: ConstrainedBox(
        constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.88),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildHeader(),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 16),
                    _buildTypeSelector(),
                    const SizedBox(height: 18),
                    _buildCascadingSection(),
                    const SizedBox(height: 18),
                    _buildManualAddressSection(),
                    const SizedBox(height: 18),
                    _buildPhoneSection(),
                    const SizedBox(height: 18),
                    _buildGpsSection(),
                    const SizedBox(height: 6),
                  ],
                ),
              ),
            ),
            _buildActions(),
          ],
        ),
      ),
    );
  }

  // ── Header ────────────────────────────────────────────────────────────────
  Widget _buildHeader() => Container(
        padding: const EdgeInsets.fromLTRB(16, 16, 12, 14),
        decoration: const BoxDecoration(
          color: Color(0xFF1E293B),
          borderRadius:
              BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Row(children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(9),
            ),
            child: const Icon(Icons.location_on_rounded,
                size: 18, color: Colors.white),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'Хэрэглэгчийн хүргэлтийн хаяг',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w700),
            ),
          ),
        ]),
      );

  // ── Address type selector ─────────────────────────────────────────────────
  Widget _buildTypeSelector() => Row(children: [
        Expanded(
            child: _typeCard(0, Icons.home_rounded,
                '31 хороолол Алтай', '22-96т оот', const Color(0xFF2563EB))),
        const SizedBox(width: 10),
        Expanded(
            child: _typeCard(1, Icons.apartment_rounded,
                '12-р байр 7-н давхар', '230 тоот', const Color(0xFF7C3AED))),
      ]);

  Widget _typeCard(
      int idx, IconData icon, String line1, String line2, Color color) {
    final sel = _type == idx;
    return GestureDetector(
      onTap: () => setState(() => _type = idx),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: sel
              ? color.withValues(alpha: 0.08)
              : const Color(0xFFF8FAFF),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
              color: sel ? color : const Color(0xFFE2E8F0),
              width: sel ? 2 : 1),
        ),
        child: Row(children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: sel
                  ? color.withValues(alpha: 0.12)
                  : const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon,
                size: 16,
                color: sel ? color : const Color(0xFF94A3B8)),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(line1,
                      style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: sel ? color : const Color(0xFF1E293B))),
                  Text(line2,
                      style: TextStyle(
                          fontSize: 10,
                          color: sel
                              ? color.withValues(alpha: 0.8)
                              : const Color(0xFF94A3B8))),
                ]),
          ),
        ]),
      ),
    );
  }

  // ── Cascading address fields ──────────────────────────────────────────────
  Widget _buildCascadingSection() {
    final isUB = _province == 'Улаанбаатар';
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _sectionLabel('Хаягийн мэдээлэл'),
      const SizedBox(height: 10),

      // Province
      _dropdown(
        label: 'Аймаг / Хот',
        value: _province,
        items: _kProvinces,
        icon: Icons.location_city_rounded,
        onChanged: (v) => setState(() {
          _province = v;
          _district = null;
          _section = null;
        }),
      ),
      const SizedBox(height: 10),

      // District — dropdown for UB, free text for aimags
      if (isUB)
        _dropdown(
          label: 'Дүүрэг',
          value: _district,
          items: _districts,
          icon: Icons.map_rounded,
          onChanged: (v) => setState(() {
            _district = v;
            _section = null;
          }),
        )
      else
        TextField(
          decoration:
              _dec('Сум / Дүүрэг', icon: Icons.map_rounded),
          style: const TextStyle(fontSize: 13),
          onChanged: (v) =>
              setState(() => _district = v.isEmpty ? null : v),
        ),
      const SizedBox(height: 10),

      // Section — dropdown if UB + district chosen, free text otherwise
      if (isUB && _district != null)
        _dropdown(
          label: 'Хороо / Тасаг',
          value: _section,
          items: _sections,
          icon: Icons.grid_view_rounded,
          onChanged: (v) => setState(() => _section = v),
        )
      else
        TextField(
          decoration: _dec('Хороо / Тасаг',
              icon: Icons.grid_view_rounded),
          style: const TextStyle(fontSize: 13),
          onChanged: (v) =>
              setState(() => _section = v.isEmpty ? null : v),
        ),
      const SizedBox(height: 10),

      // Type-specific fields
      if (_type == 0) ...[
        TextField(
          controller: _streetCtrl,
          decoration:
              _dec('Гудамж / Байршил', icon: Icons.signpost_rounded),
          style: const TextStyle(fontSize: 13),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _doorCtrl,
          decoration: _dec('Тоот', icon: Icons.door_front_door_rounded),
          style: const TextStyle(fontSize: 13),
          keyboardType: TextInputType.number,
        ),
      ] else ...[
        TextField(
          controller: _buildingCtrl,
          decoration: _dec('Байрны нэр / Хотхон / Хороолол',
              icon: Icons.apartment_rounded),
          style: const TextStyle(fontSize: 13),
        ),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(
            child: TextField(
              controller: _entranceCtrl,
              decoration: _dec('Орц',
                  icon: Icons.meeting_room_rounded),
              style: const TextStyle(fontSize: 13),
              keyboardType: TextInputType.number,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: _floorCtrl,
              decoration: _dec('Давхар',
                  icon: Icons.layers_rounded),
              style: const TextStyle(fontSize: 13),
              keyboardType: TextInputType.number,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: _roomCtrl,
              decoration: _dec('Тоот',
                  icon: Icons.door_front_door_rounded),
              style: const TextStyle(fontSize: 13),
              keyboardType: TextInputType.number,
            ),
          ),
        ]),
      ],
    ]);
  }

  // ── Manual address (visually important) ──────────────────────────────────
  Widget _buildManualAddressSection() =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          _sectionLabel('Нэмэлт тайлбар хаяг'),
          const SizedBox(width: 6),
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: const Color(0xFFFEF2F2),
              borderRadius: BorderRadius.circular(6),
            ),
            child: const Text('Чухал',
                style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFFEF4444))),
          ),
        ]),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
                color: const Color(0xFFEF4444).withValues(alpha: 0.35),
                width: 1.5),
            color: const Color(0xFFFFF8F8),
          ),
          child: TextField(
            controller: _manualCtrl,
            maxLines: 3,
            style: const TextStyle(fontSize: 13),
            decoration: const InputDecoration(
              hintText:
                  'Жишээ: Ногоон хаалгатай байр, зүүн буланд...',
              hintStyle: TextStyle(
                  fontSize: 12, color: Color(0xFFCB9999)),
              contentPadding: EdgeInsets.fromLTRB(12, 12, 12, 12),
              border: InputBorder.none,
              prefixIcon: Padding(
                padding:
                    EdgeInsets.only(left: 10, right: 8, top: 10),
                child: Icon(Icons.edit_note_rounded,
                    size: 20, color: Color(0xFFEF4444)),
              ),
              prefixIconConstraints:
                  BoxConstraints(minWidth: 0, minHeight: 0),
            ),
          ),
        ),
      ]);

  // ── Phone section ─────────────────────────────────────────────────────────
  Widget _buildPhoneSection() =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _sectionLabel('Утасны дугаар'),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(
              child: _pillOption(
                  0, 'Өөрийнх', Icons.person_rounded)),
          const SizedBox(width: 8),
          Expanded(
              child: _pillOption(
                  1, 'Өөр дугаар', Icons.phone_forwarded_rounded)),
        ]),
        const SizedBox(height: 10),
        TextField(
          controller: _primaryPhoneCtrl,
          decoration: _dec('Хэрэглэгчийн утас',
              icon: Icons.phone_rounded, hint: '+976 9900 0000'),
          style: const TextStyle(fontSize: 13),
          keyboardType: TextInputType.phone,
        ),
        if (!_samePhone) ...[
          const SizedBox(height: 10),
          TextField(
            controller: _deliveryPhoneCtrl,
            decoration: _dec('Хүргэлтийн утас',
                icon: Icons.local_shipping_rounded,
                hint: '+976 9900 0000'),
            style: const TextStyle(fontSize: 13),
            keyboardType: TextInputType.phone,
          ),
        ],
      ]);

  Widget _pillOption(int idx, String label, IconData icon) {
    final sel = _samePhone == (idx == 0);
    return GestureDetector(
      onTap: () => setState(() => _samePhone = (idx == 0)),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(vertical: 9),
        decoration: BoxDecoration(
          color: sel ? const Color(0xFF2563EB) : const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
              color: sel
                  ? const Color(0xFF2563EB)
                  : const Color(0xFFE2E8F0)),
        ),
        child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon,
                  size: 14,
                  color: sel ? Colors.white : const Color(0xFF64748B)),
              const SizedBox(width: 6),
              Text(label,
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: sel
                          ? Colors.white
                          : const Color(0xFF64748B))),
            ]),
      ),
    );
  }

  // ── GPS section ───────────────────────────────────────────────────────────
  Widget _buildGpsSection() =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _sectionLabel('GPS байршил'),
        const SizedBox(height: 10),
        GestureDetector(
          onTap: _gettingGps ? null : _getGps,
          child: Container(
            padding: const EdgeInsets.symmetric(
                horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: _gps != null
                  ? const Color(0xFFEFF6FF)
                  : const Color(0xFFF8FAFF),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                  color: _gps != null
                      ? const Color(0xFF2563EB)
                      : const Color(0xFFE2E8F0)),
            ),
            child: Row(children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: _gps != null
                      ? const Color(0xFF2563EB)
                      : const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: _gettingGps
                    ? const Padding(
                        padding: EdgeInsets.all(8),
                        child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Color(0xFF2563EB)))
                    : Icon(Icons.my_location_rounded,
                        size: 18,
                        color: _gps != null
                            ? Colors.white
                            : const Color(0xFF94A3B8)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _gps != null
                            ? 'Байршил тогтоосон'
                            : 'Одоогийн байршлыг тогтоох',
                        style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: _gps != null
                                ? const Color(0xFF2563EB)
                                : const Color(0xFF1E293B)),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _gps ?? 'Google Maps дээр байршлаа зааж өгнө үү',
                        style: const TextStyle(
                            fontSize: 11, color: Color(0xFF94A3B8)),
                      ),
                    ]),
              ),
              if (_gps != null)
                GestureDetector(
                  onTap: () => setState(() => _gps = null),
                  child: const Icon(Icons.close_rounded,
                      size: 18, color: Color(0xFF94A3B8)),
                ),
            ]),
          ),
        ),
      ]);

  // ── Actions ───────────────────────────────────────────────────────────────
  Widget _buildActions() => Container(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
        decoration: const BoxDecoration(
            border:
                Border(top: BorderSide(color: Color(0xFFF1F5F9)))),
        child: Row(children: [
          Expanded(
            child: OutlinedButton(
              onPressed:
                  _saving ? null : () => Navigator.of(context).pop(),
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF64748B),
                side: const BorderSide(color: Color(0xFFE2E8F0)),
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text('Болих',
                  style: TextStyle(fontWeight: FontWeight.w600)),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 2,
            child: ElevatedButton(
              onPressed: _saving ? null : _save,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2563EB),
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              child: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white))
                  : const Text('Хадгалах',
                      style: TextStyle(fontWeight: FontWeight.w700)),
            ),
          ),
        ]),
      );
}
