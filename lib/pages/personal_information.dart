import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl_phone_number_input/intl_phone_number_input.dart';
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
  String? errorMessage;
  String? successMessage;

  Future<void> fetchData() async {
    try {
      final data = await Supabase.instance.client
        .from('profiles')
        .select()
        .eq('uuid', widget.userUuid)
        .maybeSingle();
        print(data);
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
    } catch (e) {
      debugPrint(e.toString());
    }
  }

  Future<void> _saveChanges() async {
    print('here');
    try {
      final saveInfo = await Supabase.instance.client
        .from('profiles')
        .update({
          'surname': _surNameController.text,
          'phone_number': _phoneController.text,
          'address': _addressController.text,
        })
        .eq('uuid', profile?['uuid'])
        .select();
      final savePhoneToAuthUser = await Supabase.instance.client.auth.updateUser(
        UserAttributes(
          phone: _phoneController.text,
        ),
      );

    } catch (e) {
      print(e);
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
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Column(
                children: [
                  Stack(
                    alignment: Alignment.bottomRight,
                    children: [ 
                      const CircleAvatar(
                        radius: 60,
                        child: Icon(Icons.person, size: 60),
                      ),
                      Positioned(
                        top: 0,
                        right: 0,
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Color(0xFFE0E0E0),
                          ),
                          child: IconButton(
                            icon: const Icon(Icons.edit),
                            iconSize: 25,
                            onPressed: () {
                              // TODO: Implement edit profile functionality
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center, 
                    crossAxisAlignment: CrossAxisAlignment.baseline, 
                    textBaseline: TextBaseline.alphabetic,
                    spacing: 12,
                    children: [
                      Text(
                        _surNameController.text,
                        style: const TextStyle(
                          fontSize: 16,
                          color: Colors.grey, 
                        ),
                      ),
                      Text(
                        profile?['name'] ?? 'Нэр байхгүй',
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    email ?? '',
                    style: const TextStyle(
                      fontSize: 18,
                      color: Colors.grey,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    spacing: 10,
                    children: [
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blue,
                          foregroundColor: Colors.white,
                          iconSize: 30,
                          textStyle: const TextStyle(fontSize: 18),
                        ),
                        onPressed: () {
                          if (_isEditing == true) {
                            _saveChanges();
                          }
                          setState(() {
                            _isEditing = !_isEditing;
                          });
                        },
                        icon: Icon(_isEditing ? Icons.save : Icons.edit),
                        label: Text(_isEditing ? 'Хадгалах' : 'Засах'),
                      ),
                      if (_isEditing)
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.grey[500],
                            foregroundColor: Colors.white,
                            iconSize: 30,
                            textStyle: const TextStyle(fontSize: 18),
                          ),
                          onPressed: () {
                            if (_isEditing == true) {
                              _saveChanges();
                            }
                            setState(() {
                              _isEditing = !_isEditing;
                            });
                          },
                          icon: Icon(Icons.cancel),
                          label: Text('Цуцлах'),
                        ) 
                      else
                        const SizedBox.shrink(),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Хувийн мэдээлэл',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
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
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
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
            const SizedBox(height: 80),
          ],
        ),
      ),
    );
  }
}
