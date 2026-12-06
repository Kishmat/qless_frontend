
import 'package:flutter/material.dart';

import '../../services/api_service.dart';
import '../../services/token_storage.dart';
import '../../theme/app_theme.dart';
import '../auth/login_screen.dart';
import 'business_shell.dart';

class BusinessApplicationStatusScreen extends StatefulWidget {
  const BusinessApplicationStatusScreen({
    super.key,
    required this.initialStatus,
    this.initialRejectionReason,
  });

  final String initialStatus;
  final String? initialRejectionReason;

  @override
  State<BusinessApplicationStatusScreen> createState() =>
      _BusinessApplicationStatusScreenState();
}

class _BusinessApplicationStatusScreenState
    extends State<BusinessApplicationStatusScreen> {
  late String _status;
  String? _rejectionReason;

  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();

    _status = widget.initialStatus.toLowerCase();
    _rejectionReason = widget.initialRejectionReason;

    _refreshStatus();
  }

  Future<void> _refreshStatus() async {
    if (_isLoading) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final response = await ApiService.get(
        'auth.php?action=business_status',
        requiresAuth: true,
      );

      final data = response['data'];

      if (data is! Map<String, dynamic>) {
        throw Exception('Invalid application status response.');
      }

      final status =
      data['approval_status']?.toString().toLowerCase();

      if (status != 'pending' &&
          status != 'approved' &&
          status != 'rejected') {
        throw Exception('Invalid business approval status.');
      }

      if (!mounted) return;

      if (status == 'approved') {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => const BusinessShell(),
          ),
        );
        return;
      }

      setState(() {
        _status = status!;
        _rejectionReason =
            data['rejection_reason']?.toString();
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _errorMessage =
            e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _logout() async {
    await TokenStorage.deleteToken();

    if (!mounted) return;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (_) => const LoginScreen(),
      ),
          (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isPending = _status == 'pending';
    final isRejected = _status == 'rejected';

    final title = isPending
        ? 'Application Under Review'
        : isRejected
        ? 'Application Not Approved'
        : 'Business Application';

    final description = isPending
        ? 'Your business registration has been submitted successfully. Our admin team will review your information. You will be able to access your business dashboard once your application is approved.'
        : isRejected
        ? 'Unfortunately, your business application was not approved. Please review the reason below and contact the Q-Less administration team if you need assistance.'
        : 'Your business application status is currently unavailable. Please try again.';

    final icon = isPending
        ? Icons.hourglass_top_rounded
        : isRejected
        ? Icons.cancel_outlined
        : Icons.storefront_outlined;

    final iconColor = isRejected
        ? AppTheme.error
        : AppTheme.primary;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(26),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const QLessStatusLogo(),

                const SizedBox(height: 34),

                Container(
                  width: 94,
                  height: 94,
                  decoration: BoxDecoration(
                    color: iconColor.withOpacity(0.10),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    icon,
                    size: 48,
                    color: iconColor,
                  ),
                ),

                const SizedBox(height: 25),

                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.textPrimary,
                  ),
                ),

                const SizedBox(height: 12),

                Text(
                  description,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 14,
                    height: 1.6,
                    color: AppTheme.textSecondary,
                  ),
                ),

                if (isRejected &&
                    _rejectionReason != null &&
                    _rejectionReason!.trim().isNotEmpty) ...[
                  const SizedBox(height: 22),

                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF1F0),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: const Color(0xFFF5D0CC),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Reason for rejection',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.error,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _rejectionReason!,
                          style: const TextStyle(
                            fontSize: 13,
                            height: 1.5,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                if (_errorMessage != null) ...[
                  const SizedBox(height: 20),
                  Text(
                    _errorMessage!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AppTheme.error,
                      fontSize: 12,
                    ),
                  ),
                ],

                const SizedBox(height: 30),

                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _isLoading ? null : _refreshStatus,
                    icon: _isLoading
                        ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                        : const Icon(Icons.refresh_rounded),
                    label: Text(
                      _isLoading
                          ? 'Checking Status...'
                          : 'Refresh Application Status',
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                TextButton(
                  onPressed: _logout,
                  child: const Text(
                    'Sign Out',
                    style: TextStyle(
                      color: AppTheme.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class QLessStatusLogo extends StatelessWidget {
  const QLessStatusLogo({super.key});

  @override
  Widget build(BuildContext context) {
    return const Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          Icons.hourglass_bottom_rounded,
          color: AppTheme.primary,
          size: 30,
        ),
        SizedBox(width: 8),
        Text(
          'Q-Less',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: AppTheme.textPrimary,
          ),
        ),
      ],
    );
  }
}
