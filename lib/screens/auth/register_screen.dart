
import 'package:flutter/material.dart';

import '../../services/api_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/auth_widgets.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();

  // Owner details
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  // Business details
  final _businessNameController = TextEditingController();
  final _categoryController = TextEditingController();
  final _addressController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _businessPhoneController = TextEditingController();
  final _openingHoursController = TextEditingController();
  final _averageServiceTimeController =
  TextEditingController(text: '5');

  bool _isBusiness = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _isLoading = false;

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();

    _businessNameController.dispose();
    _categoryController.dispose();
    _addressController.dispose();
    _descriptionController.dispose();
    _businessPhoneController.dispose();
    _openingHoursController.dispose();
    _averageServiceTimeController.dispose();

    super.dispose();
  }

  Future<void> _register() async {
    if (_isLoading) return;
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final body = <String, dynamic>{
        'name': _nameController.text.trim(),
        'email': _emailController.text.trim(),
        'phone': _phoneController.text.trim(),
        'password': _passwordController.text,
      };

      final endpoint = _isBusiness
          ? 'auth.php?action=business_register'
          : 'auth.php?action=register';

      if (_isBusiness) {
        body.addAll({
          'business_name': _businessNameController.text.trim(),
          'category': _categoryController.text.trim(),
          'address': _addressController.text.trim(),
          'description': _descriptionController.text.trim(),
          'business_phone': _businessPhoneController.text.trim(),
          'opening_hours': _openingHoursController.text.trim(),
          'average_service_time':
          int.parse(_averageServiceTimeController.text.trim()),
        });
      }

      await ApiService.post(
        endpoint,
        body: body,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isBusiness
                ? 'Business application submitted! You can sign in to check its approval status.'
                : 'Account created successfully. You can now sign in.',
          ),
          backgroundColor: AppTheme.primary,
          duration: const Duration(seconds: 4),
        ),
      );

      Navigator.pop(context);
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

  List<Widget> _businessFields() {
    return [
      const SizedBox(height: 24),

      Align(
        alignment: Alignment.centerLeft,
        child: Text(
          'Business Information',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: AppTheme.textPrimary,
          ),
        ),
      ),

      const SizedBox(height: 6),

      const Align(
        alignment: Alignment.centerLeft,
        child: Text(
          'These details will be reviewed by the Q-Less admin.',
          style: TextStyle(
            fontSize: 13,
            color: AppTheme.textSecondary,
          ),
        ),
      ),

      const SizedBox(height: 18),

      AuthTextField(
        controller: _businessNameController,
        label: 'Business Name',
        hint: 'Enter your business name',
        prefixIcon: Icons.storefront_outlined,
        validator: (value) {
          if (!_isBusiness) return null;

          if (value == null || value.trim().isEmpty) {
            return 'Business name is required';
          }

          if (value.trim().length < 2) {
            return 'Enter a valid business name';
          }

          return null;
        },
      ),

      const SizedBox(height: 18),

      AuthTextField(
        controller: _categoryController,
        label: 'Business Category',
        hint: 'e.g. Salon, Restaurant, Clinic',
        prefixIcon: Icons.category_outlined,
      ),

      const SizedBox(height: 18),

      AuthTextField(
        controller: _addressController,
        label: 'Business Address',
        hint: 'Enter your business address',
        prefixIcon: Icons.location_on_outlined,
      ),

      const SizedBox(height: 18),

      AuthTextField(
        controller: _businessPhoneController,
        label: 'Business Phone (Optional)',
        hint: 'Enter business contact number',
        prefixIcon: Icons.phone_outlined,
        keyboardType: TextInputType.phone,
        validator: (value) {
          if (!_isBusiness || value == null || value.trim().isEmpty) {
            return null;
          }

          if (!RegExp(r'^[0-9]{7,15}$').hasMatch(value.trim())) {
            return 'Enter a valid business phone number';
          }

          return null;
        },
      ),

      const SizedBox(height: 18),

      AuthTextField(
        controller: _openingHoursController,
        label: 'Opening Hours',
        hint: 'e.g. 9 AM - 6 PM',
        prefixIcon: Icons.access_time_outlined,
      ),

      const SizedBox(height: 18),

      AuthTextField(
        controller: _averageServiceTimeController,
        label: 'Average Service Time (Minutes)',
        hint: '5',
        prefixIcon: Icons.timer_outlined,
        keyboardType: TextInputType.number,
        validator: (value) {
          if (!_isBusiness) return null;

          final minutes = int.tryParse(value?.trim() ?? '');

          if (minutes == null || minutes <= 0) {
            return 'Enter a valid time greater than zero';
          }

          return null;
        },
      ),

      const SizedBox(height: 18),

      Align(
        alignment: Alignment.centerLeft,
        child: Text(
          'Business Description (Optional)',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppTheme.textPrimary,
          ),
        ),
      ),

      const SizedBox(height: 8),

      TextFormField(
        controller: _descriptionController,
        maxLines: 3,
        decoration: const InputDecoration(
          hintText: 'Tell customers about your business...',
          alignLabelWithHint: true,
        ),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: 24,
            vertical: 24,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.arrow_back_rounded),
                  ),
                  const SizedBox(width: 4),
                  const QLessLogo(compact: true),
                ],
              ),

              const SizedBox(height: 28),

              const Text(
                'Create Account',
                style: TextStyle(
                  fontSize: 29,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.8,
                  color: AppTheme.textPrimary,
                ),
              ),

              const SizedBox(height: 8),

              const Text(
                'Join Q-Less and make waiting easier.',
                style: TextStyle(
                  fontSize: 14,
                  color: AppTheme.textSecondary,
                ),
              ),

              const SizedBox(height: 26),

              const Text(
                'Account Type',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textPrimary,
                ),
              ),

              const SizedBox(height: 10),

              Row(
                children: [
                  Expanded(
                    child: _accountTypeCard(
                      title: 'Customer',
                      subtitle: 'Join queues',
                      icon: Icons.person_outline_rounded,
                      selected: !_isBusiness,
                      onTap: () {
                        if (_isLoading) return;
                        setState(() => _isBusiness = false);
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _accountTypeCard(
                      title: 'Business',
                      subtitle: 'Register your business',
                      icon: Icons.storefront_outlined,
                      selected: _isBusiness,
                      onTap: () {
                        if (_isLoading) return;
                        setState(() => _isBusiness = true);
                      },
                    ),
                  ),
                ],
              ),

              if (_isBusiness) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEAF5F3),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.info_outline_rounded,
                        color: AppTheme.primary,
                        size: 20,
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Your business account will remain pending until an admin reviews and approves your application.',
                          style: TextStyle(
                            fontSize: 12,
                            height: 1.5,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 24),

              Form(
                key: _formKey,
                child: Column(
                  children: [
                    AuthTextField(
                      controller: _nameController,
                      label: 'Full Name',
                      hint: 'Enter your full name',
                      prefixIcon: Icons.person_outline,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Full name is required';
                        }

                        if (value.trim().length < 2) {
                          return 'Enter a valid name';
                        }

                        return null;
                      },
                    ),

                    const SizedBox(height: 18),

                    AuthTextField(
                      controller: _phoneController,
                      label: 'Phone Number',
                      hint: '98XXXXXXXX',
                      prefixIcon: Icons.phone_outlined,
                      keyboardType: TextInputType.phone,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Phone number is required';
                        }

                        if (!RegExp(r'^[0-9]{7,15}$')
                            .hasMatch(value.trim())) {
                          return 'Enter a valid phone number';
                        }

                        return null;
                      },
                    ),

                    const SizedBox(height: 18),

                    AuthTextField(
                      controller: _emailController,
                      label: 'Email Address',
                      hint: 'example@email.com',
                      prefixIcon: Icons.email_outlined,
                      keyboardType: TextInputType.emailAddress,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Email is required';
                        }

                        if (!RegExp(
                          r'^[^@]+@[^@]+\.[^@]+$',
                        ).hasMatch(value.trim())) {
                          return 'Enter a valid email';
                        }

                        return null;
                      },
                    ),

                    const SizedBox(height: 18),

                    AuthTextField(
                      controller: _passwordController,
                      label: 'Password',
                      hint: 'Create a password',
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

                        if (value.length < 8) {
                          return 'Use at least 8 characters';
                        }

                        return null;
                      },
                    ),

                    const SizedBox(height: 18),

                    AuthTextField(
                      controller: _confirmPasswordController,
                      label: 'Confirm Password',
                      hint: 'Re-enter your password',
                      prefixIcon: Icons.lock_outline,
                      obscureText: _obscureConfirmPassword,
                      suffixIcon: IconButton(
                        onPressed: () {
                          setState(() {
                            _obscureConfirmPassword =
                            !_obscureConfirmPassword;
                          });
                        },
                        icon: Icon(
                          _obscureConfirmPassword
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please confirm your password';
                        }

                        if (value != _passwordController.text) {
                          return 'Passwords do not match';
                        }

                        return null;
                      },
                    ),

                    if (_isBusiness) ..._businessFields(),

                    const SizedBox(height: 26),

                    AuthPrimaryButton(
                      text: _isLoading
                          ? 'Creating Account...'
                          : _isBusiness
                          ? 'Submit Business Application'
                          : 'Create Account',
                      onPressed: _register,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              Center(
                child: Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const Text(
                      'Already have an account? ',
                      style: TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 14,
                      ),
                    ),
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: const Text(
                        'Sign In',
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

              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _accountTypeCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected
              ? const Color(0xFFEAF5F3)
              : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? AppTheme.primary : AppTheme.border,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              icon,
              color: selected
                  ? AppTheme.primary
                  : AppTheme.textSecondary,
              size: 25,
            ),
            const SizedBox(height: 10),
            Text(
              title,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: selected
                    ? AppTheme.primary
                    : AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: const TextStyle(
                fontSize: 11,
                color: AppTheme.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
