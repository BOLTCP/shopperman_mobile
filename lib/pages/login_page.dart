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

  Future<void> _handleLogin() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);
      
      try {

        final authUser = await Supabase.instance.client.auth.signInWithPassword(
          email: _loginNameController.text,
          password: _passwordController.text,
        );

        final profile = await Supabase.instance.client
        .from('profiles')
        .select()
        .eq(_isEmailMode ? 'login_name' : 'phone_number', _loginNameController.text)
        .eq('password', _passwordController.text)
        .maybeSingle();
      
        if (profile != null) {
          await _saveCredentials();
          if (mounted) {
            setState(() => _isLoading = false);
            context.go('/home', extra: profile['uuid']);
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
                      labelText: _isEmailMode ? 'И-мэйл хаяг оруулна уу.' : 'Утасны дугаараа оруулна уу.',
                      border: const OutlineInputBorder(),
                      prefixIcon: Icon(_isEmailMode ? Icons.email : Icons.phone),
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
                      labelText: 'Нууц үг',
                      border: OutlineInputBorder(), 
                      prefixIcon: Icon(Icons.lock),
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
                    children: [
                      Checkbox(
                        value: _rememberMe,
                        onChanged: (value) {
                          setState(() {
                            _rememberMe = value ?? false;
                          });
                        },
                      ),
                      const Text('Санах'),
                    ],
                  ),
                  if (_errorMessage != null)
                    Text(
                      _errorMessage!,
                      style: const TextStyle(color: Colors.red),
                    ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: _isLoading ? null : _handleLogin,
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    child: _isLoading
                        ? const CircularProgressIndicator()
                        : const Text('Нэвтрэх'),
                  ),
                  const SizedBox(height: 16),
                  TextButton(
                    onPressed: () {
                      context.push('/signup');
                    },
                    child: const Text('Бүртгэл байхгүй юу? Бүртгүүлэх'),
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
