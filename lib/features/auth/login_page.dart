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
      backgroundColor: const Color(0xFFF0F4FF),
      body: SafeArea(
        child: SingleChildScrollView(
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
                padding: const EdgeInsets.fromLTRB(24, 56, 24, 40),
                child: Column(
                  children: [
                    Container(
                      width: 72, height: 72,
                      decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.15), shape: BoxShape.circle),
                      child: const Icon(Icons.shopping_bag_rounded, size: 40, color: Colors.white),
                    ),
                    const SizedBox(height: 16),
                    const Text('Shopperman', style: TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 4),
                    Text('Нэвтрэн ороно уу', style: TextStyle(color: Colors.white.withValues(alpha: 0.75), fontSize: 14)),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 32, 20, 0),
                child: Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      TextFormField(
                        controller: _loginNameController,
                        keyboardType: _isEmailMode ? TextInputType.emailAddress : TextInputType.phone,
                        decoration: _inputDec(
                          _isEmailMode ? 'И-мэйл хаяг' : 'Утасны дугаар',
                          _isEmailMode ? Icons.email_rounded : Icons.phone_rounded,
                        ).copyWith(
                          suffixIcon: IconButton(
                            icon: const Icon(Icons.swap_horiz_rounded, size: 20, color: Color(0xFF94A3B8)),
                            onPressed: () => setState(() => _isEmailMode = !_isEmailMode),
                          ),
                        ),
                        validator: (v) {
                          if (v == null || v.isEmpty) return _isEmailMode ? 'И-мэйл хаягаа оруулна уу.' : 'Утасны дугаараа оруулна уу.';
                          if (v.length > 30) return '30-аас доош тэмдэгт байх ёстой';
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _passwordController,
                        obscureText: _obscurePassword,
                        decoration: _inputDec('Нууц үг', Icons.lock_rounded).copyWith(
                          suffixIcon: IconButton(
                            icon: Icon(_obscurePassword ? Icons.visibility_rounded : Icons.visibility_off_rounded, size: 18, color: const Color(0xFF94A3B8)),
                            onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                          ),
                        ),
                        validator: (v) {
                          if (v == null || v.isEmpty) return 'Нууц үг оруулна уу.';
                          if (v.length > 25) return '25-аас доош тэмдэгт байх ёстой.';
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      GestureDetector(
                        onTap: () => setState(() => _rememberMe = !_rememberMe),
                        child: Row(
                          children: [
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 150),
                              width: 20, height: 20,
                              decoration: BoxDecoration(
                                color: _rememberMe ? const Color(0xFF2563EB) : Colors.white,
                                border: Border.all(color: _rememberMe ? const Color(0xFF2563EB) : const Color(0xFFCBD5E1), width: 1.5),
                                borderRadius: BorderRadius.circular(5),
                              ),
                              child: _rememberMe ? const Icon(Icons.check_rounded, size: 14, color: Colors.white) : null,
                            ),
                            const SizedBox(width: 8),
                            const Text('Намайг санах', style: TextStyle(fontSize: 13, color: Color(0xFF475569))),
                          ],
                        ),
                      ),
                      if (_errorMessage != null) ...[                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(color: const Color(0xFFFEF2F2), borderRadius: BorderRadius.circular(10), border: Border.all(color: const Color(0xFFFECACA))),
                          child: Row(children: [
                            const Icon(Icons.error_outline_rounded, color: Color(0xFFEF4444), size: 16),
                            const SizedBox(width: 8),
                            Expanded(child: Text(_errorMessage!, style: const TextStyle(color: Color(0xFF7F1D1D), fontSize: 13))),
                          ]),
                        ),
                      ],
                      const SizedBox(height: 24),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _isLoading ? null : _handleLogin,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF2563EB),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 15),
                            elevation: 0,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          child: _isLoading
                              ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                              : const Text('Нэвтрэх', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextButton(
                        onPressed: () => context.push('/signup'),
                        child: RichText(text: const TextSpan(style: TextStyle(fontSize: 13), children: [
                          TextSpan(text: 'Бүртгэл байхгүй юу? ', style: TextStyle(color: Color(0xFF64748B))),
                          TextSpan(text: 'Бүртгүүлэх', style: TextStyle(color: Color(0xFF2563EB), fontWeight: FontWeight.w700)),
                        ])),
                      ),
                      const SizedBox(height: 40),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDec(String label, IconData icon) => InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Color(0xFF64748B), fontSize: 14),
        floatingLabelStyle: const TextStyle(color: Color(0xFF2563EB), fontWeight: FontWeight.w600),
        prefixIcon: Icon(icon, size: 18, color: const Color(0xFF94A3B8)),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF2563EB), width: 1.5)),
        errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFEF4444))),
        focusedErrorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFEF4444), width: 1.5)),
      );
}
