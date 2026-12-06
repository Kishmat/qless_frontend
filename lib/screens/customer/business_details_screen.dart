
import 'package:flutter/material.dart';

import '../../models/business_model.dart';
import '../../services/api_service.dart';
import '../../theme/app_theme.dart';

import '../../services/queue_service.dart';
import 'customer_shell.dart';

class BusinessDetailsScreen extends StatefulWidget {
  const BusinessDetailsScreen({
    super.key,
    required this.business,
  });

  final BusinessModel business;

  @override
  State<BusinessDetailsScreen> createState() =>
      _BusinessDetailsScreenState();
}

class _BusinessDetailsScreenState
    extends State<BusinessDetailsScreen> {
  late BusinessModel _business;

  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _business = widget.business;
    _loadBusinessDetails();
  }

  bool _isJoining = false;

  Future<void> _joinQueue() async {
    if (_isJoining) return;

    if (!widget.business.isOpen) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('This business is currently closed.'),
        ),
      );
      return;
    }

    if (widget.business.businessCode.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('This business does not have a valid QR code.'),
        ),
      );
      return;
    }

    setState(() {
      _isJoining = true;
    });

    try {
      await QueueService.joinQueue(
        widget.business.businessCode,
      );

      if (!mounted) return;

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (_) => const CustomerShell(initialIndex: 1),
        ),
            (route) => route.isFirst,
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.toString().replaceFirst('Exception: ', ''),
          ),
          backgroundColor: Colors.red.shade700,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isJoining = false;
        });
      }
    }
  }

  Future<void> _loadBusinessDetails() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final response = await ApiService.get(
        'business.php?action=details&id='
            '${Uri.encodeQueryComponent(widget.business.id)}',
      );

      final data = response['data'];

      Map<String, dynamic>? businessData;

      if (data is Map<String, dynamic>) {
        if (data['business'] is Map<String, dynamic>) {
          businessData = data['business'] as Map<String, dynamic>;
        } else {
          businessData = data;
        }
      }

      if (businessData == null) {
        throw Exception(
          'The server returned unexpected business details.',
        );
      }

      if (!mounted) return;

      setState(() {
        _business = BusinessModel.fromJson(businessData!);
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _errorMessage =
            e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final business = _business;

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Business Details'),
      ),
      body: _isLoading
          ? const Center(
        child: CircularProgressIndicator(
          color: AppTheme.primary,
        ),
      )
          : _errorMessage != null
          ? _errorState()
          : _detailsContent(business),
    );
  }

  Widget _detailsContent(BusinessModel business) {
    final status = business.queueStatus.toLowerCase();

    final statusText = status.isNotEmpty
        ? _formatStatus(business.queueStatus)
        : business.isOpen
        ? 'Open'
        : 'Closed';

    final statusColor = business.isOpen
        ? Colors.green
        : Colors.red;

    return RefreshIndicator(
      onRefresh: _loadBusinessDetails,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 180,
              width: double.infinity,
              decoration: BoxDecoration(
                color: const Color(0xFFE3F1EE),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Icon(
                _icon(business.category),
                size: 75,
                color: AppTheme.primary,
              ),
            ),

            const SizedBox(height: 20),

            Text(
              business.name,
              style: const TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.w800,
                color: AppTheme.textPrimary,
              ),
            ),

            const SizedBox(height: 8),

            Text(
              business.category,
              style: const TextStyle(
                color: AppTheme.primary,
                fontWeight: FontWeight.w600,
              ),
            ),

            const SizedBox(height: 12),

            if (business.address.isNotEmpty)
              _detailRow(
                Icons.location_on_outlined,
                business.address,
              ),

            if (business.phone.isNotEmpty) ...[
              const SizedBox(height: 10),
              _detailRow(
                Icons.phone_outlined,
                business.phone,
              ),
            ],

            const SizedBox(height: 12),

            Row(
              children: [
                Icon(
                  Icons.circle,
                  size: 9,
                  color: statusColor,
                ),
                const SizedBox(width: 7),
                Text(
                  statusText,
                  style: TextStyle(
                    color: statusColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    business.openingHours,
                    style: const TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 12,
                    ),
                    textAlign: TextAlign.end,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 24),

            const Text(
              'Queue Status',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),

            const SizedBox(height: 12),

            Row(
              children: [
                Expanded(
                  child: _statCard(
                    'Currently Serving',
                    business.currentlyServing.isEmpty
                        ? 'Nobody'
                        : business.currentlyServing,
                    Icons.notifications_active_outlined,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _statCard(
                    'Waiting',
                    '${business.waitingCustomers} people',
                    Icons.people_outline,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            _statCard(
              'Estimated Waiting Time',
              '~${business.estimatedWait} minutes',
              Icons.access_time,
            ),

            const SizedBox(height: 24),

            const Text(
              'About',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),

            const SizedBox(height: 8),

            Text(
              business.description.isEmpty
                  ? 'No description available.'
                  : business.description,
              style: const TextStyle(
                color: AppTheme.textSecondary,
                height: 1.6,
              ),
            ),

            const SizedBox(height: 30),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isJoining ? null : _joinQueue,
                child: Text(
                  _isJoining ? 'Joining Queue...' : 'Join Queue',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _errorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline,
              size: 48,
              color: AppTheme.textSecondary,
            ),
            const SizedBox(height: 14),
            const Text(
              'Could not load business details',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _errorMessage ?? 'Please try again.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppTheme.textSecondary,
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _loadBusinessDetails,
              icon: const Icon(Icons.refresh),
              label: const Text('Try Again'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _detailRow(IconData icon, String value) {
    return Row(
      children: [
        Icon(
          icon,
          size: 17,
          color: AppTheme.textSecondary,
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              color: AppTheme.textSecondary,
            ),
          ),
        ),
      ],
    );
  }

  Widget _statCard(String title, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: AppTheme.border),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(
            icon,
            color: AppTheme.primary,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppTheme.textSecondary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatStatus(String value) {
    if (value.isEmpty) return 'Unknown';

    return value[0].toUpperCase() + value.substring(1).toLowerCase();
  }

  IconData _icon(String category) {
    switch (category.toLowerCase()) {
      case 'barber':
        return Icons.content_cut;
      case 'clinic':
      case 'healthcare':
        return Icons.medical_services_outlined;
      case 'bank':
        return Icons.account_balance;
      case 'government':
        return Icons.account_balance_outlined;
      case 'repair':
        return Icons.build;
      default:
        return Icons.store;
    }
  }
}
