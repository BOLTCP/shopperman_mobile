import 'dart:io';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:intl_phone_number_input/intl_phone_number_input.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'widgets/address_dialog.dart';

class PersonalInformation extends StatefulWidget {
  final String userUuid;
  const PersonalInformation({super.key, required this.userUuid});

  @override
  State<PersonalInformation> createState() => _PersonalInformationState();
}

class _PersonalInformationState extends State<PersonalInformation> {
  Map<String, dynamic>? profile;
  String? email;
  bool _isEditing = false;
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _surNameController = TextEditingController();
  bool _pfpLoading = false;
  String? errorMessage;
  String? successMessage;
  final ImagePicker _imagePicker = ImagePicker();
  String? _pfpUrl;

  Future<void> fetchData() async {
    try {
      final data = await Supabase.instance.client
        .from('profiles')
        .select()
        .eq('uuid', widget.userUuid)
        .maybeSingle();
      print(data);
      
      if (!mounted) return;
      
      setState(() {
        profile = data;
        _phoneController.text = data?['phone_number'] ?? '';
        _addressController.text = data?['address'] ?? '';
        _surNameController.text = data?['surname'] ?? '';
      });

      final emailData = Supabase.instance.client.auth.currentUser?.email;
      setState(() {
        email = emailData;
      });

      await _fetchPfp();
    } catch (e) {
      debugPrint(e.toString());
    }
  }

  Future<void> _fetchPfp() async {
    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) return;

      final response = await Supabase.instance.client.storage
        .from('avatars')
        .createSignedUrl('${user.id}/profile.jpg', 60);

      debugPrint(response.toString());

      setState(() {
        _pfpLoading = !_pfpLoading;
      });

      if (!mounted) return;
      setState(() {
        _pfpUrl = response;
      });
    } catch (e) {
      debugPrint('Error fetching PFP: $e');
    }
  }

  Future<void> _saveChanges() async {
    try {
      await Supabase.instance.client
        .from('profiles')
        .update({
          'surname': _surNameController.text,
          'phone_number': _phoneController.text,
        })
        .eq('uuid', profile?['uuid'])
        .select();
      await Supabase.instance.client.auth.updateUser(
        UserAttributes(
          phone: _phoneController.text,
        ),
      );
      setState(() {
        profile = {
          ...profile!,
          'surname': _surNameController.text,
          'phone_number': _phoneController.text,
        };
      });

    } catch (e) {
      debugPrint(e.toString());
    }
  }

  Future<void> _showImagePickerDialog() async {
    try {
      final cameraStatus = await Permission.camera.status;
      final storageStatus = await Permission.photos.status;

      if (cameraStatus.isDenied || storageStatus.isDenied) {
        final cameraResult = await Permission.camera.request();
        final storageResult = await Permission.photos.request();

        if (cameraResult.isPermanentlyDenied || storageResult.isPermanentlyDenied) {
          if (!mounted) return;
          showDialog(
            context: context,
            builder: (BuildContext context) => AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
              contentPadding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              actionsPadding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              title: Row(children: [
                Container(width: 32, height: 32, decoration: BoxDecoration(color: const Color(0xFFFEF2F2), borderRadius: BorderRadius.circular(8)), child: const Icon(Icons.lock_rounded, size: 16, color: Color(0xFFEF4444))),
                const SizedBox(width: 10),
                const Flexible(child: Text('Зөвшөөрөл шаардлагатай', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700))),
              ]),
              content: const Text('Камер болон галерейг ашиглахын тулд зөвшөөрөл өгнө үү.', style: TextStyle(fontSize: 13, color: Color(0xFF64748B))),
              actions: [
                OutlinedButton(
                  style: OutlinedButton.styleFrom(foregroundColor: const Color(0xFF64748B), side: const BorderSide(color: Color(0xFFE2E8F0)), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Болих'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF2563EB), foregroundColor: Colors.white, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                  onPressed: () { Navigator.pop(context); openAppSettings(); },
                  child: const Text('Тохиргоо'),
                ),
              ],
            ),
          );
          return;
        }

        if (cameraResult.isDenied || storageResult.isDenied) {
          if (!mounted) return;
          showDialog(
            context: context,
            builder: (BuildContext context) => AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
              contentPadding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              actionsPadding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              title: Row(children: [
                Container(width: 32, height: 32, decoration: BoxDecoration(color: const Color(0xFFFEF2F2), borderRadius: BorderRadius.circular(8)), child: const Icon(Icons.lock_rounded, size: 16, color: Color(0xFFEF4444))),
                const SizedBox(width: 10),
                const Flexible(child: Text('Зөвшөөрөл шаардлагатай', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700))),
              ]),
              content: const Text('Камер болон галерейг ашиглахын тулд зөвшөөрөл өгнө үү.', style: TextStyle(fontSize: 13, color: Color(0xFF64748B))),
              actions: [
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF2563EB), foregroundColor: Colors.white, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Болих'),
                ),
              ],
            ),
          );
          return;
        }
      }

      if (!mounted) return;
      showDialog(
        context: context,
        builder: (BuildContext context) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
          contentPadding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
          actionsPadding: EdgeInsets.zero,
          title: Row(children: [
            Container(width: 32, height: 32, decoration: BoxDecoration(color: const Color(0xFFDBEAFE), borderRadius: BorderRadius.circular(8)), child: const Icon(Icons.image_rounded, size: 16, color: Color(0xFF2563EB))),
            const SizedBox(width: 10),
            const Text('Зураг сонгох', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
          ]),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Container(width: 38, height: 38, decoration: BoxDecoration(color: const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(10)), child: const Icon(Icons.camera_alt_rounded, size: 18, color: Color(0xFF2563EB))),
                title: const Text('Камер', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                onTap: () async {
                  Navigator.pop(context);
                  final XFile? image = await _imagePicker.pickImage(source: ImageSource.camera, imageQuality: 85);
                  if (image != null) await _compressAndUploadImage(File(image.path));
                },
              ),
              const Divider(height: 1, color: Color(0xFFF1F5F9)),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Container(width: 38, height: 38, decoration: BoxDecoration(color: const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(10)), child: const Icon(Icons.photo_library_rounded, size: 18, color: Color(0xFF7C3AED))),
                title: const Text('Галерей', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                onTap: () async {
                  Navigator.pop(context);
                  final XFile? image = await _imagePicker.pickImage(source: ImageSource.gallery, imageQuality: 85);
                  if (image != null) await _compressAndUploadImage(File(image.path));
                },
              ),
            ],
          ),
        ),
      );
    } catch (e) {
      debugPrint('Permission error: $e');
    }
  }

  Future<void> _compressAndUploadImage(File imageFile) async {
    try {
      final bytes = await imageFile.readAsBytes();
      final image = img.decodeImage(bytes);
      
      if (image == null) return;
      
      final resized = img.copyResize(
        image,
        width: image.width > 500 ? 500 : image.width,
        height: image.height > 500 ? 500 : image.height,
      );
      
      final compressedBytes = img.encodeJpg(resized, quality: 85);
      final compressedFile = File(imageFile.path)..writeAsBytesSync(compressedBytes);
      
      await _savePfp(compressedFile);
      
      await _fetchPfp();
      
      if (!mounted) return;
    } catch (e) {
      debugPrint('Error compressing image: $e');
    }
  }

  Future<void> _savePfp(File imageFile) async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;

    await Supabase.instance.client.storage
    .from('avatars') 
    .upload(
      '${user.id}/profile.jpg', 
      imageFile,
      fileOptions: const FileOptions(cacheControl: '3600', upsert: true),
    );
  }

  @override
  void didUpdateWidget(covariant PersonalInformation oldWidget) {
    super.didUpdateWidget(oldWidget);
    
    if (oldWidget.userUuid != widget.userUuid) {
      fetchData(); 
    }
  }

  @override
  void initState() {
    super.initState();
    fetchData();
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final name = profile?['name'] as String? ?? '';
    final surname = profile?['surname'] as String? ?? '';
    final displayName = [if (surname.isNotEmpty) surname, if (name.isNotEmpty) name].join(' ');

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E293B),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded, color: Colors.white, size: 20),
          onPressed: () => context.pop(),
        ),
        title: const Text('Бүртгэл', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 18)),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_rounded, color: Colors.white, size: 20),
            onPressed: () => context.push('/profile/settings'),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // ── Gradient header ──────────────────────────────────
            Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF1E293B), Color(0xFF2563EB)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 36),
              child: Column(
                children: [
                  Stack(
                    alignment: Alignment.bottomRight,
                    children: [
                      Container(
                        width: 96, height: 96,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withValues(alpha: 0.15),
                          border: Border.all(color: Colors.white.withValues(alpha: 0.6), width: 2.5),
                        ),
                        child: ClipOval(
                          child: _pfpUrl != null
                              ? Image.network(_pfpUrl!, fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => const Icon(Icons.person_rounded, size: 56, color: Colors.white))
                              : _pfpLoading
                                  ? const Padding(
                                      padding: EdgeInsets.all(24),
                                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                                  : const Icon(Icons.person_rounded, size: 56, color: Colors.white),
                        ),
                      ),
                      GestureDetector(
                        onTap: _showImagePickerDialog,
                        child: Container(
                          width: 28, height: 28,
                          decoration: BoxDecoration(
                            color: const Color(0xFF2563EB),
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                          ),
                          child: const Icon(Icons.camera_alt_rounded, size: 14, color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    displayName.isEmpty ? 'Нэргүй' : displayName,
                    style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  Text(email ?? '', style: TextStyle(color: Colors.white.withValues(alpha: 0.72), fontSize: 13)),
                  if (profile?['created_at'] != null) ...[                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        'Гишүүн: ${(profile!['created_at'] as String).substring(0, 10)}',
                        style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w500),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            // ── Content ─────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(children: [
                        Container(
                          width: 30, height: 30,
                          decoration: BoxDecoration(
                            color: const Color(0xFF2563EB).withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(Icons.person_rounded, size: 15, color: Color(0xFF2563EB)),
                        ),
                        const SizedBox(width: 8),
                        Text('Хувийн мэдээлэл',
                            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Theme.of(context).textTheme.bodyLarge?.color)),
                      ]),
                      Row(children: [
                        if (_isEditing) ...[                          OutlinedButton.icon(
                            onPressed: () => setState(() => _isEditing = false),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: const Color(0xFF64748B),
                              side: const BorderSide(color: Color(0xFFE2E8F0)),
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                            icon: const Icon(Icons.close_rounded, size: 15),
                            label: const Text('Болих', style: TextStyle(fontSize: 12)),
                          ),
                          const SizedBox(width: 8),
                        ],
                        ElevatedButton.icon(
                          onPressed: () async {
                            if (_isEditing) {
                              await _saveChanges();
                              setState(() => _isEditing = false);
                            } else {
                              final hasAddress =
                                  (profile?['address'] as String? ?? '').isNotEmpty ||
                                  (profile?['address_manual_input'] as String? ?? '').isNotEmpty ||
                                  (profile?['gps_location'] as String? ?? '').isNotEmpty;
                              if (!hasAddress) {
                                await showAddressDialog(
                                  context,
                                  userUuid: widget.userUuid,
                                  profile: profile,
                                  onSaved: fetchData,
                                );
                              } else {
                                setState(() => _isEditing = true);
                              }
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _isEditing ? const Color(0xFF22C55E) : const Color(0xFF2563EB),
                            foregroundColor: Colors.white,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                          icon: Icon(_isEditing ? Icons.save_rounded : Icons.edit_rounded, size: 15),
                          label: Text(_isEditing ? 'Хадгалах' : 'Засах', style: const TextStyle(fontSize: 12)),
                        ),
                      ]),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Container(
                    decoration: BoxDecoration(
                      color: Theme.of(context).cardColor,
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: const [BoxShadow(color: Color(0x0A000000), blurRadius: 8, offset: Offset(0, 2))],
                    ),
                    child: Column(
                      children: [
                        if (_isEditing)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                            child: TextField(
                              controller: _surNameController,
                              decoration: _profileInputDec('Овог', Icons.person_rounded),
                            ),
                          ),
                        _isEditing
                            ? Padding(
                                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                                child: InternationalPhoneNumberInput(
                                  inputDecoration: _profileInputDec('Утасны дугаар', Icons.phone_rounded),
                                  onInputChanged: (PhoneNumber number) =>
                                      setState(() => _phoneController.text = number.phoneNumber ?? ''),
                                  selectorConfig: const SelectorConfig(
                                    selectorType: PhoneInputSelectorType.BOTTOM_SHEET,
                                    showFlags: true,
                                    useEmoji: true,
                                  ),
                                  ignoreBlank: false,
                                  autoValidateMode: AutovalidateMode.onUserInteraction,
                                  selectorTextStyle: const TextStyle(fontSize: 16),
                                  initialValue: PhoneNumber(isoCode: 'MN'),
                                  formatInput: true,
                                ),
                              )
                            : _infoTile(Icons.phone_rounded, 'Утас', profile?['phone_number'] ?? 'Оруулаагүй', isLast: false),
                        _isEditing
                            ? GestureDetector(
                                onTap: () => showAddressDialog(
                                  context,
                                  userUuid: widget.userUuid,
                                  profile: profile,
                                  onSaved: fetchData,
                                ),
                                child: _buildAddressTile(isLast: false),
                              )
                            : _buildAddressTile(isLast: false),
                        _infoTile(Icons.calendar_today_rounded, 'Бүртгүүлсэн огноо',
                            profile?['created_at'] ?? '', isLast: true),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(children: [
                    Container(
                      width: 30, height: 30,
                      decoration: BoxDecoration(
                        color: const Color(0xFF7C3AED).withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(Icons.bolt_rounded, size: 15, color: Color(0xFF7C3AED)),
                    ),
                    const SizedBox(width: 8),
                    Text('Түргэн товч',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Theme.of(context).textTheme.bodyLarge?.color)),
                  ]),
                  const SizedBox(height: 12),
                  Container(
                    decoration: BoxDecoration(
                      color: Theme.of(context).cardColor,
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: const [BoxShadow(color: Color(0x0A000000), blurRadius: 8, offset: Offset(0, 2))],
                    ),
                    child: Column(
                      children: [
                        _actionTile(Icons.favorite_border_rounded, 'Хүслийн жагсаалт', 'Хадгалсан бараа',
                            const Color(0xFFEC4899), isLast: false, onTap: () {}),
                        _actionTile(Icons.receipt_long_rounded, 'Захиалгын түүх', 'Өмнөх захиалгууд',
                            const Color(0xFF2563EB), isLast: false, onTap: () {}),
                        _actionTile(Icons.payment_rounded, 'Төлбөрийн аргууд', 'Карт болон данс',
                            const Color(0xFF22C55E), isLast: true, onTap: () {}),
                      ],
                    ),
                  ),
                  const SizedBox(height: 80),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _profileInputDec(String label, IconData icon) => InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Color(0xFF64748B), fontSize: 14),
        floatingLabelStyle: const TextStyle(color: Color(0xFF2563EB), fontWeight: FontWeight.w600),
        prefixIcon: Icon(icon, size: 18, color: const Color(0xFF94A3B8)),
        filled: true,
        fillColor: const Color(0xFFF8FAFF),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFF2563EB), width: 1.5)),
      );

  Widget _buildAddressTile({required bool isLast}) {
    final dropdownAddr = profile?['address'] as String? ?? '';
    final manualAddr = profile?['address_manual_input'] as String? ?? '';
    final gpsAddr = profile?['gps_location'] as String? ?? '';

    // Pick the best non-empty address to show as primary
    final primaryLabel = dropdownAddr.isNotEmpty
        ? dropdownAddr
        : manualAddr.isNotEmpty
            ? manualAddr
            : gpsAddr.isNotEmpty
                ? 'GPS: $gpsAddr'
                : 'Оруулаагүй';

    // Build secondary lines for extra info the user also provided
    final extras = <String>[];
    if (dropdownAddr.isNotEmpty && manualAddr.isNotEmpty) {
      extras.add(manualAddr);
    }
    if (gpsAddr.isNotEmpty && primaryLabel != 'GPS: $gpsAddr') {
      extras.add('GPS: $gpsAddr');
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 34, height: 34,
                decoration: BoxDecoration(color: const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(9)),
                child: const Icon(Icons.location_on_rounded, size: 17, color: Color(0xFF2563EB)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Хүргэлтийн хаяг', style: TextStyle(fontSize: 11, color: Theme.of(context).textTheme.titleSmall?.color, fontWeight: FontWeight.w500)),
                    const SizedBox(height: 2),
                    Text(primaryLabel, style: TextStyle(fontSize: 14, color: Theme.of(context).textTheme.labelLarge?.color, fontWeight: FontWeight.w600)),
                    for (final extra in extras) ...[
                      const SizedBox(height: 2),
                      Text(extra, style: TextStyle(fontSize: 12, color: Theme.of(context).textTheme.labelSmall?.color)),
                    ],
                  ],
                ),
              ),
              if (_isEditing)
                const Icon(Icons.edit_rounded, size: 14, color: Color(0xFF94A3B8)),
            ],
          ),
        ),
        if (!isLast) const Divider(height: 1, indent: 62, color: Color(0xFFF1F5F9)),
      ],
    );
  }

  Widget _infoTile(IconData icon, String title, String value, {required bool isLast}) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 34, height: 34,
                decoration: BoxDecoration(color: const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(9)),
                child: Icon(icon, size: 17, color: const Color(0xFF2563EB)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: TextStyle(fontSize: 11, color: Theme.of(context).textTheme.labelSmall?.color, fontWeight: FontWeight.w500)),
                    const SizedBox(height: 2),
                    Text(value, style: TextStyle(fontSize: 14, color:  Theme.of(context).textTheme.labelLarge?.color, fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (!isLast) const Divider(height: 1, indent: 62, color: Color(0xFFF1F5F9)),
      ],
    );
  }

  Widget _actionTile(IconData icon, String title, String subtitle, Color color,
      {required bool isLast, required VoidCallback onTap}) {
    return Column(
      children: [
        ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          leading: Container(
            width: 38, height: 38,
            decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, size: 18, color: color),
          ),
          title: Text(title, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Theme.of(context).textTheme.titleLarge?.color)),
          subtitle: Text(subtitle, style: TextStyle(fontSize: 12, color: Theme.of(context).textTheme.titleSmall?.color)),
          trailing: Container(
            width: 28, height: 28,
            decoration: BoxDecoration(color: const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(8)),
            child: const Icon(Icons.chevron_right_rounded, size: 16, color: Color(0xFF64748B)),
          ),
          onTap: onTap,
        ),
        if (!isLast) const Divider(height: 1, indent: 70, color: Color(0xFFF1F5F9)),
      ],
    );
  }
}
