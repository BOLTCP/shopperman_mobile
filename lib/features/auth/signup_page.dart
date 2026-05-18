import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SignupPage extends StatefulWidget {
  const SignupPage({super.key});

  @override
  State<SignupPage> createState() => _SignupPageState();
}

class _SignupPageState extends State<SignupPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneNumberController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  String? _errorMessage;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneNumberController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
  }

  Future<bool> showConfirmationDialog(String? email) async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        content: Column(
        mainAxisSize: MainAxisSize.min, 
        children: [
          Text(
            'Таны и-мэйл ${email ?? ''} хаяг руу баталгаажуулах линк илгээсэн...',
          ),
          const SizedBox(height: 16),
          const CircularProgressIndicator(),
        ],
      ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false), 
            child: const Text('Цуцлах'),
          ),
        ],
      ),
    );
    return result ?? false; 
  }

  Future<void> handleSignup(String? authId) async {
    if (_formKey.currentState!.validate()) {
      if (authId == null) {
        if (mounted) {
          setState(() {
            _errorMessage = 'Auth ID is null. Please try again.';
            _isLoading = false;
          });
        }
        return;
      }

      setState(() => _isLoading = true);
      try {
        await Supabase.instance.client
        .from('profiles')
        .insert({
          'uuid': authId,
          'name': _nameController.text,
          'login_name': _emailController.text,
          'password': _passwordController.text,
        });

        if (mounted) {
          setState(() => _isLoading = false);
          await showDialog(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text('Амжилттай'),
              content: const Text('Таны бүртгэл амжилттай үүсгэгдлээ.'),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('OK'),
                ),
              ],
            ),
          );
          if (mounted) {
            context.go('/login');
          }
        }
      } catch (e) {
        print('Error in handleSignup: $e');
        if (e is PostgrestException) {
          print('PostgrestException: ${e.message}');
          if (mounted) {
            setState(() {
              _errorMessage = 'Хэрэглэгчийг үүсгэхэд алдаа гарлаа: ${e.message}';
              _isLoading = false;
            });
          }
        } else {
          if (mounted) {
            setState(() {
              _errorMessage = 'Хэрэглэгчийг үүсгэхэд алдаа гарлаа: $e';
              _isLoading = false;
            });
          }
        }
      }
    }
  }

  Future<void> handleAuth() async {
    if (_passwordController.text != _confirmPasswordController.text) {
      setState(() {
        _errorMessage = 'Нууц үг таарахгүй байна.';
      });
      return;
    }
    try {
      final authResponse = await Supabase.instance.client.auth.signUp(
      email: _emailController.text,
      password: _passwordController.text,
      );
      if (authResponse.user == null) {
        setState(() {
          _errorMessage = 'Хэрэглэгчийг үүсгэхэд алдаа гарлаа.';
        });
        return;
      } else {
        handleSignup(authResponse.user?.id);
      }
    } catch (e) {
      if (e is AuthApiException && e.statusCode == '422') {
        setState(() {
          _errorMessage = 'Хэрэглэгч аль хэдийн бүртгэгдсэн байна. Өөр и-мэйл хаягаар бүртгүүлнэ үү.';
        });
      }
    }
  } 

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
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
                padding: const EdgeInsets.fromLTRB(24, 48, 24, 36),
                child: Column(
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: GestureDetector(
                        onTap: () => context.pop(),
                        child: Container(
                          width: 36, height: 36,
                          decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(10)),
                          child: const Icon(Icons.arrow_back_ios_rounded, size: 16, color: Colors.white),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Container(
                      width: 64, height: 64,
                      decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.15), shape: BoxShape.circle),
                      child: const Icon(Icons.shopping_bag_rounded, size: 36, color: Colors.white),
                    ),
                    const SizedBox(height: 14),
                    const Text('Бүртгүүлэх', style: TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 4),
                    Text('Shopperman-д тавтай морил', style: TextStyle(color: Colors.white.withValues(alpha: 0.75), fontSize: 13)),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 28, 20, 0),
                child: Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      _buildField(_nameController, 'Нэр', Icons.person_rounded, TextInputType.text, validator: (v) {
                        if (v == null || v.isEmpty) return 'Нэрээ оруулна уу.';
                        if (v.length > 30) return '30-аас доош тэмдэгт байх ёстой';
                        return null;
                      }),
                      const SizedBox(height: 14),
                      _buildField(_emailController, 'И-мэйл', Icons.email_rounded, TextInputType.emailAddress, validator: (v) {
                        if (v == null || v.isEmpty) return 'И-мэйл хаягаа оруулна уу.';
                        if (!v.contains('@')) return 'Зөв и-мэйл хаяг оруулна уу';
                        return null;
                      }),
                      const SizedBox(height: 14),
                      _buildPasswordField(_passwordController, 'Нууц үг', _obscurePassword, () => setState(() => _obscurePassword = !_obscurePassword), validator: (v) {
                        if (v == null || v.isEmpty) return 'Нууц үг оруулна уу.';
                        if (v.length < 6) return 'Дор хаяз 6 тэмдэгт байх ёстой.';
                        return null;
                      }),
                      const SizedBox(height: 14),
                      _buildPasswordField(_confirmPasswordController, 'Нууц үг баталгаажуулах', _obscureConfirmPassword, () => setState(() => _obscureConfirmPassword = !_obscureConfirmPassword), validator: (v) {
                        if (v == null || v.isEmpty) return 'Нууц үгээ дахин оруулна уу.';
                        if (v != _passwordController.text) return 'Нууц үг таарахгүй байна.';
                        return null;
                      }),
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
                          onPressed: _isLoading ? null : handleAuth,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF2563EB),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 15),
                            elevation: 0,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          child: _isLoading
                              ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                              : const Text('Бүртгүүлэх', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextButton(
                        onPressed: () => context.pop(),
                        child: RichText(text: const TextSpan(style: TextStyle(fontSize: 13), children: [
                          TextSpan(text: 'Бүртгэлтэй юу? ', style: TextStyle(color: Color(0xFF64748B))),
                          TextSpan(text: 'Нэвтрэх', style: TextStyle(color: Color(0xFF2563EB), fontWeight: FontWeight.w700)),
                        ])),
                      ),
                      const SizedBox(height: 32),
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

  Widget _buildField(TextEditingController ctrl, String label, IconData icon, TextInputType type, {String? Function(String?)? validator}) {
    return TextFormField(
      controller: ctrl,
      keyboardType: type,
      decoration: _inputDec(label, icon),
      validator: validator,
    );
  }

  Widget _buildPasswordField(TextEditingController ctrl, String label, bool obscure, VoidCallback toggle, {String? Function(String?)? validator}) {
    return TextFormField(
      controller: ctrl,
      obscureText: obscure,
      decoration: _inputDec(label, Icons.lock_rounded).copyWith(
        suffixIcon: IconButton(
          icon: Icon(obscure ? Icons.visibility_rounded : Icons.visibility_off_rounded, size: 18, color: const Color(0xFF94A3B8)),
          onPressed: toggle,
        ),
      ),
      validator: validator,
    );
  }
}