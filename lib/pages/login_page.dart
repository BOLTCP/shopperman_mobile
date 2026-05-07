import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _loginNameController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  String? _errorMessage;
  bool _obscurePassword = true;
  bool _rememberMe = false;
  bool _isEmailMode = true;

  @override
  void initState() {
    super.initState();
    _loadSavedCredentials();
  }

  Future<void> _loadSavedCredentials() async {
    final prefs = await SharedPreferences.getInstance();
    final rememberMe = prefs.getBool('rememberMe') ?? false;
    final savedName = prefs.getString('loginName');
    final savedPassword = prefs.getString('userPassword');

    if (rememberMe && mounted) {
      setState(() {
        _rememberMe = true;
        _loginNameController.text = savedName ?? '';
        _passwordController.text = savedPassword ?? '';
      });
    }
  }

  Future<void> _saveCredentials() async {
    final prefs = await SharedPreferences.getInstance();
    if (_rememberMe) {
      await prefs.setBool('rememberMe', true);
      await prefs.setString('loginName', _loginNameController.text);
      await prefs.setString('userPassword', _passwordController.text);
    } else {
      await prefs.remove('rememberMe');
      await prefs.remove('loginName');
      await prefs.remove('userPassword');
    }
  }

  @override
  void dispose() {
    _loginNameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> changeLoading() async {
    setState(() {
      _isLoading = !_isLoading;
    });
  }

  Future _handleLogin() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);
      
      try {
        await Supabase.instance.client.auth.signInWithPassword(
          email: _isEmailMode ? _loginNameController.text : null,
          phone: !_isEmailMode ? _loginNameController.text : null,
          password: _passwordController.text,
        ).timeout(const Duration(seconds: 10)).catchError((error) {
          setState(() => _isLoading = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Алдаа: ${error.statusCode == '400' ? 'Нэвтрэх нэр эсвэл нууц үг буруу байна' : 'Алдаа: ${error.statusCode}'}')),
          );
        });

        if (_isEmailMode) {
          try {
            final data = await Supabase.instance.client
                .from('system_admins')
                .select() 
                .eq('email', _loginNameController.text)
                .eq('password', _passwordController.text)
                .maybeSingle(); 

            if (data != null) {
              await _saveCredentials();
              if (mounted) {
                setState(() => _isLoading = false);
                context.go('/admin_dashboard', extra: data['uuid']);
                return null;
              }
            }
          } catch (e) {
            debugPrint('Login error: $e');
          }
        }

        final profile = await Supabase.instance.client
        .from('profiles')
        .select()
        .eq(_isEmailMode ? 'login_name' : 'phone_number', _loginNameController.text)
        .eq('password', _passwordController.text)
        .maybeSingle()
        .timeout(const Duration(seconds: 10)).catchError((error) {
          setState(() => _isLoading = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Алдаа: $error')),
          );
        });
      
        if (profile != null) {
          await _saveCredentials();
          if (mounted) {
            setState(() => _isLoading = false);
            context.go('/home', extra: profile['uuid']);
            return null;
          }
        } else {
          if (mounted) {
            setState(() => _isLoading = false);
            setState(() => _errorMessage = _isEmailMode ? 
              'И-мэйл эсвэл нууц үг буруу байна.'
              :
              'Утасны дугаар эсвэл нууц үг буруу байна.'
              );
          }
        }
      } catch (e) {
        debugPrint('Login error: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Icon(
                    Icons.shopping_bag,
                    size: 80,
                    color: Color(0xFF0188D1),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'Shopperman',
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 48),
                  TextFormField(
                    controller: _loginNameController,
                    decoration: InputDecoration(
                      focusedBorder: OutlineInputBorder(
                        borderSide: BorderSide(color: Color(0xFF0188D1)),
                      ),
                      labelText: _isEmailMode ? 'И-мэйл хаяг оруулна уу.' : 'Утасны дугаараа оруулна уу.',
                      border: const OutlineInputBorder(),
                      prefixIcon: Icon(_isEmailMode ? Icons.email : Icons.phone, color:Color(0xFF0188D1)),
                      suffixIcon: IconButton(
                        icon: Icon(Icons.swap_horiz),
                        onPressed: () {
                          setState(() {
                            _isEmailMode = !_isEmailMode;
                          });
                        },
                      ),
                    ),
                    keyboardType: _isEmailMode ? TextInputType.emailAddress : TextInputType.phone,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return _isEmailMode ? 'И-мэйл хаягаа оруулна уу.' : 'Утасны дугаараа оруулна уу.';
                      }
                      if (value.length > 30) {
                        return '30 ба түүнээс доош урттай байх ёстой';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _passwordController,
                    obscureText: _obscurePassword,
                    decoration: InputDecoration(
                      focusedBorder: OutlineInputBorder(
                        borderSide: BorderSide(color: Color(0xFF0188D1)),
                      ),
                      labelText: 'Нууц үг',
                      border: OutlineInputBorder(), 
                      prefixIcon: Icon(Icons.lock, color:Color(0xFF0188D1)),
                      suffixIcon: IconButton(
                        icon: Icon(_obscurePassword ? Icons.visibility_off : Icons.visibility),
                        onPressed: () {
                          setState(() {
                            _obscurePassword = !_obscurePassword;
                          });
                        },
                      ),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Нууц үг оруулна уу.';
                      }
                      if (value.length > 25) {
                        return 'Нууц үг 25 аас доош тэмдэгттэй байх ёстой.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween, 
                    mainAxisSize: MainAxisSize.max, 
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.black),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: GestureDetector(
                          onTap: () {
                            setState(() {
                              _rememberMe = !_rememberMe;
                            });
                          },
                          child: Row(
                            children: [
                              Checkbox(
                                checkColor: const Color(0xFF0188D1),
                                fillColor: WidgetStateProperty.all(const Color(0xFFFFFFFF)),
                                side: const BorderSide(color: Colors.black),
                                value: _rememberMe,
                                onChanged: (value) {
                                  setState(() {
                                    _rememberMe = value ?? false;
                                  });
                                },
                              ),
                              const Padding(
                                padding: EdgeInsets.only(right: 12.0),
                                child: Text('Намайг санах'),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisSize: MainAxisSize.max,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox(
                            width: 150,
                            child: ElevatedButton(
                              onPressed: _isLoading ? null : _handleLogin,
                              style: ElevatedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                backgroundColor: const Color(0xFFFF9800),
                                foregroundColor: Colors.white,
                              ),
                              child: _isLoading
                                  ? const CircularProgressIndicator()
                                  : const Text('Нэвтрэх', style: TextStyle(fontSize: 20)),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  if (_errorMessage != null)
                    Text(
                      _errorMessage!,
                      style: const TextStyle(color: Colors.red),
                    ),
                  const SizedBox(height: 16),
                  TextButton(
                    onPressed: () {
                      context.push('/signup');
                    },
                    child: const Text(
                      'Бүртгэл байхгүй юу? Бүртгүүлэх',
                      style: TextStyle(
                        color: Color(0xFF0000EE),
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
