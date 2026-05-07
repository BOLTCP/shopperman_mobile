import 'dart:io';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AdminProfile extends StatefulWidget {
  final String? adminUuid;
  const AdminProfile({super.key, this.adminUuid});

  @override
  State<AdminProfile> createState() => _AdminProfileState();
}

class _AdminProfileState extends State<AdminProfile> {
  String? _pfpUrl;
  bool _pfpLoading = true;
  Map<String, dynamic>? profile;
  bool _logoutConfirmed = false;

  Future<void> _handleLogout() async {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Системээс гарах?'),
        actions: [
          TextButton(
            onPressed: () async {
              context.pop();
            },
            child: const Text('Буцах'),
          ),
          TextButton(
            onPressed: () async {
              await Supabase.instance.client.auth.signOut();
              if (mounted) {
                context.go('/login');
              }
            },
            child: const Text('Системээс гарах.'),
          ),
        ],
      ),
    );
  }

  Future<void> fetchData() async {
    if (widget.adminUuid == null) {
      return;
    }
    try {
      final data = await Supabase.instance.client
        .from('system_admins')
        .select()
        .eq('uuid', widget.adminUuid!)
        .maybeSingle();
      setState(() {
        profile = data;
      });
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

      debugPrint(response.toString());

      setState(() {
        _pfpLoading = false;
      });

      if (!mounted) return;
      setState(() {
        _pfpUrl = response;
      });
    } catch (e) {
      debugPrint('Error fetching PFP: $e');
    }
  }
  
  Future<void> _showDeleteConfirmation() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Бүртгэл устгах'),
        content: const Text('Та өөрийн бүртгэлийг бүр мөсөн устгахдаа итгэлтэй байна уу? Энэ үйлдлийг буцаах боломжгүй.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Үгүй'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Устгах'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        
        if (widget.adminUuid != null) {
          try {
            await Supabase.instance.client
                .from('user_delete_requests')
                .insert({'user_uuid': widget.adminUuid});

            await Supabase.instance.client
              .from('system_admins')
              .delete()
              .eq('uuid', widget.adminUuid!);

            await Supabase.instance.client.storage.from('avatars').remove(['${widget.adminUuid}/profile.jpg']);

            await Supabase.instance.client.auth.signOut();
            
            debugPrint("Account deletion requested.");
          } catch (e) {
            debugPrint("Error requesting deletion: $e");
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

  @override
  void initState() {
    super.initState();
    fetchData();
    _fetchPfp();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Бүртгэл'),
      ),
      body: ListView(
        children: [
          _pfpLoading 
              ? Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 100,
                    height: 100,
                    child: Center(child: CircularProgressIndicator()),
                  ),
                ],
              ) 
              : Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 100,
                    height: 100,
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.blue,
                          shape: BoxShape.circle,
                        ),
                        child: ClipOval(
                            child: _pfpUrl != null 
                                ? Image.network(
                                    width: 100,
                                    height: 100,
                                    _pfpUrl!,
                                    fit: BoxFit.contain,
                                    errorBuilder: (context, error, stackTrace) {
                                      return const Icon(Icons.person, size: 80, color: Colors.white);
                                    },
                                  )
                                : const Icon(Icons.person, size: 50),
                        ),
                      ),
                  ),
                ],
              ),
          const SizedBox(height: 16),
          Text(
            'Админ',
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 32),
          ListTile(
            leading: const Icon(Icons.person_outline),
            title: const Text('Хувийн мэдээлэл'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              context.push('/admin_personal_information', extra: {'adminUuid': widget.adminUuid});
            },
          ),
          ListTile(
            leading: const Icon(Icons.settings_outlined),
            title: const Text('Тохиргоо'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              context.push('/profile');
            },
          ),
          ListTile(
            leading: const Icon(Icons.history),
            title: const Text('Захиалгын түүх'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              // TODO: Navigate to order history
            },
          ),
          ListTile(
            leading: const Icon(Icons.delete),
            title: const Text('Бүртгэл устгах'),
            onTap: () {
              _showDeleteConfirmation();
            },
          ),
          ListTile(
            leading: const Icon(Icons.logout),
            title: const Text('Системээс гарах'),
            onTap: () {
              _handleLogout();
            },
          ),
        ],
      ),
    );
  }
}
