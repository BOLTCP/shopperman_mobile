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
        /*
        final authConfirmed = await showConfirmationDialog(authResponse.user?.email);
        if (authConfirmed == true) {
          handleSignup(authResponse.user?.id);
        }
        */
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
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
      ),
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
                    color: Colors.blue,
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'Бүртгүүлэх',
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 32),
                  TextFormField(
                    controller: _nameController,
                    decoration: const InputDecoration(
                      labelText: 'Нэр',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.person),
                    ),
                    keyboardType: TextInputType.text,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Нэрээ оруулна уу.';
                      }
                      if (value.length > 30) {
                        return '30 ба түүнээс доош урттай байх ёстой';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _emailController,
                    decoration: const InputDecoration(
                      labelText: 'И-мэйл',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.email),
                    ),
                    keyboardType: TextInputType.emailAddress,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'И-мэйл хаягаа оруулна уу.';
                      }
                      if (!value.contains('@')) {
                        return 'Зөв и-мэйл хаяг оруулна уу';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _passwordController,
                    decoration: InputDecoration(
                      labelText: 'Нууц үг',
                      border: const OutlineInputBorder(),
                      prefixIcon: const Icon(Icons.lock),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscurePassword ? Icons.visibility : Icons.visibility_off,
                        ),
                        onPressed: () {
                          setState(() => _obscurePassword = !_obscurePassword);
                        },
                      ),
                    ),
                    obscureText: _obscurePassword,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Нууц үг оруулна уу.';
                      }
                      if (value.length < 6) {
                        return 'Нууц үг дор хаяж 6 тэмдэгттэй байх ёстой.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _confirmPasswordController,
                    decoration: InputDecoration(
                      labelText: 'Нууц үг баталгаажуулах',
                      border: const OutlineInputBorder(),
                      prefixIcon: const Icon(Icons.lock_outline),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscureConfirmPassword ? Icons.visibility : Icons.visibility_off,
                        ),
                        onPressed: () {
                          setState(() => _obscureConfirmPassword = !_obscureConfirmPassword);
                        },
                      ),
                    ),
                    obscureText: _obscureConfirmPassword,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Нууц үгээ дахин оруулна уу.';
                      }
                      if (value != _passwordController.text) {
                        return 'Нууц үг таарахгүй байна.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  if (_errorMessage != null)
                    Text(
                      _errorMessage!,
                      style: const TextStyle(color: Colors.red),
                    ),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: _isLoading ? null : () => handleAuth(),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    child: _isLoading
                        ? const CircularProgressIndicator()
                        : const Text('Бүртгүүлэх'),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    icon: const Icon(Icons.arrow_back),
                    label: const Text('Бүртгэлээр нэвтрэх эсвэл цуцлах'),
                    onPressed: () { context.pop(); },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      foregroundColor: Colors.black87,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 16),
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