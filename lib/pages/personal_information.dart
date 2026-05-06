import 'dart:io';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:intl_phone_number_input/intl_phone_number_input.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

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
  bool _uploadPfp = false;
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
        _uploadPfp = false;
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
          'address': _addressController.text,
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
          'address': _addressController.text,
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
            builder: (BuildContext context) {
              return AlertDialog(
                title: const Text('Зөвшөөрөл шаардлагатай'),
                content: const Text('Камер болон галерейг ашиглахын тулд зөвшөөрөл өгнө үү.'),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Болих'),
                  ),
                  TextButton(
                    onPressed: () {
                      Navigator.pop(context);
                      openAppSettings();
                    },
                    child: const Text('Тохиргоо'),
                  ),
                ],
              );
            },
          );
          return;
        }

        if (cameraResult.isDenied || storageResult.isDenied) {
          if (!mounted) return;
          showDialog(
            context: context,
            builder: (BuildContext context) {
              return AlertDialog(
                title: const Text('Зөвшөөрөл шаардлагатай'),
                content: const Text('Камер болон галерейг ашиглахын тулд зөвшөөрөл өгнө үү.'),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Болих'),
                  ),
                ],
              );
            },
          );
          return;
        }
      }

      if (!mounted) return;
      showDialog(
        context: context,
        builder: (BuildContext context) {
          return AlertDialog(
            title: const Text('Зураг сонгох'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: const Icon(Icons.camera_alt),
                  title: const Text('Камер'),
                  onTap: () async {
                    Navigator.pop(context);
                    final XFile? image = await _imagePicker.pickImage(
                      source: ImageSource.camera,
                      imageQuality: 85,
                    );
                    if (image != null) {
                      await _compressAndUploadImage(File(image.path));
                    }
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.photo_library),
                  title: const Text('Галерей'),
                  onTap: () async {
                    Navigator.pop(context);
                    final XFile? image = await _imagePicker.pickImage(
                      source: ImageSource.gallery,
                      imageQuality: 85,
                    );
                    if (image != null) {
                      await _compressAndUploadImage(File(image.path));
                    }
                  },
                ),
              ],
            ),
          );
        },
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
      setState(() {
        _uploadPfp = false;
      });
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

  void _printUploadPfp() {
    print(_uploadPfp);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
        title: const Text('Бүртгэл'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () {
              // Navigate to settings using GoRouter
              context.push('/profile/settings');
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(left: 16.0, right: 16.0, top: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              decoration: BoxDecoration(
                border: Border.all( 
                  color: Colors.grey[300]!,
                  width: 2,
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              
              child: Padding(
                padding: const EdgeInsets.all(8.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center, 
                      crossAxisAlignment: CrossAxisAlignment.baseline, 
                      textBaseline: TextBaseline.alphabetic,
                      mainAxisSize: MainAxisSize.min,
                      spacing: 8,
                      children: [
                        Text(
                          profile?['surname'] ?? 'Овог байхгүй',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          profile?['name'] ?? 'Нэр байхгүй',
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          email ?? '',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: 100,
                      child: Stack(
                        alignment: Alignment.bottomRight,
                        children: [ 
                          GestureDetector(
                            onTap: () {
                              if (_uploadPfp) {
                                _showImagePickerDialog();
                              }
                            },
                            child: Container(
                              width: 100,
                              height: 100,
                              decoration: BoxDecoration(
                                color: Colors.blue,
                                shape: BoxShape.circle,
                              ),
                              child: _pfpUrl != null
                                   ? ClipOval(
                                      child: Image.network(
                                        _pfpUrl!,
                                        width: 100,
                                        height: 100,
                                        fit: BoxFit.cover,
                                        errorBuilder: (context, error, stackTrace) {
                                          return const Icon(Icons.person, size: 80, color: Colors.white);
                                        },
                                      ),
                                    )
                                   : _pfpLoading
                                   ? const CircularProgressIndicator()
                                   : const Icon(Icons.person, size: 80, color: Colors.white),
                            ),
                          ),
                          Positioned(
                            bottom: 0,
                            left: 0,
                            child: Container(
                              width: 30,
                              height: 30,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Color(0xFFE0E0E0),
                              ),
                              child: IconButton(
                                icon: const Icon(Icons.edit),
                                iconSize: 15,
                                onPressed: () {
                                  _showImagePickerDialog();
                                },
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              mainAxisSize: MainAxisSize.max,
              spacing: 24,
              children: [
                const Text(
                  'Хувийн мэдээлэл',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Row(
                  spacing: 8,
                  children: [
                    if (_isEditing)
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.grey[500],
                        foregroundColor: Colors.white,
                        iconSize: 24,
                        textStyle: const TextStyle(fontSize: 14),
                      ),
                      onPressed: () {
                        if (_isEditing == true) {
                          _saveChanges();
                        }
                        setState(() {
                          _isEditing = !_isEditing;
                        });
                      },
                      child: Icon(Icons.cancel),
                    ) 
                    else
                      const SizedBox(width: 72),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue,
                        foregroundColor: Colors.white,
                        iconSize: 24,
                        textStyle: const TextStyle(fontSize: 14),
                      ),
                      onPressed: () {
                        if (_isEditing == true) {
                          _saveChanges();
                        }
                        setState(() {
                          _isEditing = !_isEditing;
                        });
                      },
                      child: Icon(_isEditing ? Icons.save : Icons.edit),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                if (_isEditing) 
                  Expanded(
                    child: Card(
                      child: Padding(
                        padding:  const EdgeInsets.all(16.0),
                          child: TextField(
                            controller: _surNameController,
                            decoration: const InputDecoration(
                              focusedBorder: OutlineInputBorder(
                                borderSide: BorderSide(color: Color(0xFF0188D1)),
                              ),
                              labelText: 'Овог',
                              prefixIcon: Icon(Icons.person),
                              border: OutlineInputBorder(),
                            ),
                          ),
                      ),
                    ),
                  )
                else 
                  const SizedBox.shrink(), 
              ],
            ),
            Card(
              child: _isEditing == true
                  ? Padding(
                    padding: const EdgeInsets.only(left: 24, right: 24, top: 8, bottom: 8),
                      child: InternationalPhoneNumberInput(
                          inputDecoration: const InputDecoration(
                            focusedBorder: OutlineInputBorder(
                              borderSide: BorderSide(color: Color(0xFF0188D1)),
                            ),
                            labelText: 'Утасны дугаар',
                            prefixIcon: Icon(Icons.phone),
                            border: OutlineInputBorder(),
                          ),
                          onInputChanged: (PhoneNumber number) {
                            setState(() {
                              _phoneController.text = number.phoneNumber ?? '';
                            });
                          },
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
                    : ListTile(
                        leading: const Icon(Icons.phone),
                        title: const Text('Утас'),
                        subtitle: Text('${profile?['phone_number'] ?? 'Утас оруулаагүй.'}'),
                      ),
              ),
              Card(
                child: _isEditing
                    ? Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: TextField(
                          controller: _addressController,
                          decoration: const InputDecoration(
                            focusedBorder: OutlineInputBorder(
                              borderSide: BorderSide(color: Color(0xFF0188D1)),
                            ),
                            labelText: 'Хүргэлтийн хаяг',
                            prefixIcon: Icon(Icons.location_on),
                            border: OutlineInputBorder(),
                          ),
                        ),
                      )
                    : ListTile(
                        leading: const Icon(Icons.location_on),
                        title: const Text('Хүргэлтийн хаяг'),
                        subtitle: Text('${profile?['address'] ?? 'Байршил оруулаагүй.'}'),
                      ),
              ),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.calendar_today),
                  title: const Text('Бүртгүүлсэн огноо'),
                  subtitle: Text('${profile?['created_at'] ?? ''}'),
                ),
              ),
              const SizedBox(height: 32),
              const Text(
                'Түргэн товч',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.favorite_border),
                  title: const Text('Хүслийн жагсаалт | Хадгалсан бараа'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    // TODO: Navigate to wishlist
                  },
                ),
              ),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.receipt_long),
                  title: const Text('Захиалгын түүх'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    // TODO: Navigate to order history
                  },
                ),
              ),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.payment),
                  title: const Text('Төлбөрийн аргууд'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    // TODO: Navigate to payment methods
                  },
                ),
              ),
            SizedBox(height: 80),
          ],
        ),
      ),
    );
  }
}
