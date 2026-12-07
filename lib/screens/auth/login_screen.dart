
import 'package:flutter/material.dart';

import '../../services/api_service.dart';
import '../../services/token_storage.dart';
import '../../theme/app_theme.dart';
import '../../widgets/auth_widgets.dart';
import 'register_screen.dart';
import '../customer/customer_shell.dart';
import '../business/business_shell.dart';
import '../business/business_application_status_screen.dart';
import '../../services/push_notification_service.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();

  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _obscurePassword = true;
  bool _isBusiness = false;
  bool _isLoading = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }


  Future<void> _login() async {
    if (_isLoading) return;
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final response = await ApiService.post(
        'auth.php?action=login',
        body: {
          'email': _emailController.text.trim(),
          'password': _passwordController.text,
        },
      );

      final data = response['data'];

      if (data is! Map<String, dynamic>) {
        throw Exception('Invalid login response from server.');
      }

      final user = data['user'];
      final token = data['token'];

      if (user is! Map<String, dynamic> ||
          token is! String ||
          token.isEmpty) {
        throw Exception('Login response is missing user or token data.');
      }

      final role = user['role']?.toString().toLowerCase() ?? '';

      if (role != 'customer' && role != 'business') {
        throw Exception(
          'This account role is not supported in the mobile app.',
        );
      }

      if (_isBusiness && role != 'business') {
        throw Exception(
          'This is not a business account. Select Customer to continue.',
        );
      }

      if (!_isBusiness && role != 'customer') {
        throw Exception(
          'This is not a customer account. Select Business / Staff to continue.',
        );
      }

      // Save the token and role for persistent login.
      await TokenStorage.saveSession(
        token: token,
        role: role,
      );

      // Request notification permission and register the FCM device token.
      try {
        await PushNotificationService.instance.initialize(token);
      } catch (e) {
        // Push notification setup should not prevent the user from logging in.
        debugPrint('Push notification setup failed: $e');
      }

      if (!mounted) return;

      Widget destination;

      if (role == 'customer') {
        destination = const CustomerShell();
      } else {
        final approvalStatus =
            user['approval_status']?.toString().toLowerCase() ?? 'pending';

        if (approvalStatus == 'approved') {
          destination = const BusinessShell();
        } else {
          destination = BusinessApplicationStatusScreen(
            initialStatus: approvalStatus,
            initialRejectionReason:
            user['rejection_reason']?.toString(),
          );
        }
      }

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => destination,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      final message = e.toString().replaceFirst('Exception: ', '');

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: Colors.red.shade700,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: 24,
            vertical: 28,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const QLessLogo(),

              const SizedBox(height: 42),

              const Text(
                'Welcome back!',
                style: TextStyle(
                  fontSize: 29,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.8,
                  color: AppTheme.textPrimary,
                ),
              ),

              const SizedBox(height: 8),

              const Text(
                'Sign in to continue with Q-Less.',
                style: TextStyle(
                  fontSize: 14,
                  color: AppTheme.textSecondary,
                ),
              ),

              const SizedBox(height: 30),

              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: const Color(0xFFEDF2F1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    _roleButton('Customer', false),
                    _roleButton('Business / Staff', true),
                  ],
                ),
              ),

              const SizedBox(height: 26),

              Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AuthTextField(
                      controller: _emailController,
                      label: 'Email Address',
                      hint: 'Enter your email address',
                      prefixIcon: Icons.email_outlined,
                      keyboardType: TextInputType.emailAddress,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Email is required';
                        }

                        if (!RegExp(
                          r'^[^@]+@[^@]+\.[^@]+$',
                        ).hasMatch(value.trim())) {
                          return 'Enter a valid email address';
                        }

                        return null;
                      },
                    ),

                    const SizedBox(height: 20),

                    AuthTextField(
                      controller: _passwordController,
                      label: 'Password',
                      hint: 'Enter your password',
                      prefixIcon: Icons.lock_outline,
                      obscureText: _obscurePassword,
                      suffixIcon: IconButton(
                        onPressed: () {
                          setState(() {
                            _obscurePassword = !_obscurePassword;
                          });
                        },
                        icon: Icon(
                          _obscurePassword
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Password is required';
                        }

                        if (value.length < 6) {
                          return 'Password must be at least 6 characters';
                        }

                        return null;
                      },
                    ),

                    const SizedBox(height: 14),

                    AuthPrimaryButton(
                      text: _isLoading ? 'Signing In...' : 'Sign In',
                      onPressed: _login,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 28),

              const AuthDivider(),

              const SizedBox(height: 24),

              Center(
                child: Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const Text(
                      "Don't have an account? ",
                      style: TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 14,
                      ),
                    ),
                    GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const RegisterScreen(),
                          ),
                        );
                      },
                      child: const Text(
                        'Create Account',
                        style: TextStyle(
                          color: AppTheme.primary,
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 32),

              Center(
                child: Text(
                  'QUEUE SMARTER. WAIT LESS.',
                  style: TextStyle(
                    fontSize: 11,
                    letterSpacing: 1.5,
                    color: AppTheme.textSecondary.withOpacity(0.7),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _roleButton(String text, bool business) {
    final selected = _isBusiness == business;

    return Expanded(
      child: GestureDetector(
        onTap: _isLoading
            ? null
            : () {
          setState(() {
            _isBusiness = business;
          });
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: selected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
            boxShadow: selected
                ? [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 5,
              ),
            ]
                : [],
          ),
          child: Text(
            text,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              fontWeight: selected
                  ? FontWeight.w700
                  : FontWeight.w500,
              color: selected
                  ? AppTheme.primary
                  : AppTheme.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}
