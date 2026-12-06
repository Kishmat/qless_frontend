
import 'package:flutter/material.dart';

import '../../models/business_queue_ticket.dart';
import '../../services/business_queue_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/refreshable_tab.dart';

import 'dart:async';

class BusinessQueueScreen extends StatefulWidget {
  const BusinessQueueScreen({
    super.key,
    this.isActive = true,
  });

  final bool isActive;

  @override
  State<BusinessQueueScreen> createState() =>
      _BusinessQueueScreenState();
}

class _BusinessQueueScreenState extends State<BusinessQueueScreen>
    with WidgetsBindingObserver
    implements RefreshableTab {
  List<BusinessQueueTicket> _tickets = [];

  String _queueStatus = 'open';
  bool _isLoading = true;
  bool _isProcessing = false;
  bool _isFetching = false;
  String? _error;

  Timer? _pollTimer;
  bool _appIsResumed = true;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);

    _loadQueue();
    _startPolling();
  }

  @override
  Future<void> refresh() async {
    if (!mounted || _isLoading || _isProcessing) return;
    await _loadQueue();
  }

  List<BusinessQueueTicket> get _waitingCustomers =>
      _tickets.where((ticket) => ticket.status == 'Waiting').toList();

  List<BusinessQueueTicket> get _skippedCustomers =>
      _tickets.where((ticket) => ticket.status == 'Skipped').toList();

  BusinessQueueTicket? get _activeCustomer {
    for (final ticket in _tickets) {
      if (ticket.status == 'Called' ||
          ticket.status == 'Serving') {
        return ticket;
      }
    }

    return null;
  }

  void _startPolling() {
    _pollTimer?.cancel();

    if (!widget.isActive || !_appIsResumed) return;

    _pollTimer = Timer.periodic(
      const Duration(seconds: 5),
          (_) {
        if (!mounted ||
            !widget.isActive ||
            !_appIsResumed ||
            _isFetching ||
            _isProcessing) {
          return;
        }

        _loadQueue(showLoading: false);
      },
    );
  }

  void _stopPolling() {
    _pollTimer?.cancel();
    _pollTimer = null;
  }

  @override
  void didUpdateWidget(covariant BusinessQueueScreen oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.isActive != widget.isActive) {
      if (widget.isActive) {
        _startPolling();
      } else {
        _stopPolling();
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _appIsResumed = state == AppLifecycleState.resumed;

    if (_appIsResumed) {
      _startPolling();
    } else {
      _stopPolling();
    }
  }

  @override
  void dispose() {
    _stopPolling();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _loadQueue({
    bool showLoading = true,
  }) async {
    if (_isFetching) return;

    _isFetching = true;

    if (showLoading && mounted) {
      setState(() {
        _isLoading = true;
        _error = null;
      });
    }

    try {
      final result = await BusinessQueueService.getQueue();

      if (!mounted) return;

      setState(() {
        _tickets = result['tickets'] as List<BusinessQueueTicket>;
        _queueStatus = result['queue_status'] as String;
        _isLoading = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;

        // Keep the existing queue visible if a background
        // refresh temporarily fails.
        if (showLoading || _tickets.isEmpty) {
          _error = e.toString().replaceFirst('Exception: ', '');
        }
      });
    } finally {
      _isFetching = false;
    }
  }

  Future<void> _performAction(
      Future<void> Function() action, {
        String? successMessage,
      }) async {
    if (_isProcessing) return;

    setState(() => _isProcessing = true);

    try {
      await action();

      if (!mounted) return;

      if (successMessage != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(successMessage)),
        );
      }

      await _loadQueue();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.toString().replaceFirst('Exception: ', ''),
          ),
          backgroundColor: AppTheme.error,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    }
  }

  Future<void> _changeQueueStatus(String action) async {
    switch (action) {
      case 'pause':
        await _performAction(
          BusinessQueueService.pauseQueue,
          successMessage: 'Queue paused successfully.',
        );
        break;

      case 'resume':
        await _performAction(
          BusinessQueueService.resumeQueue,
          successMessage: 'Queue resumed successfully.',
        );
        break;

      case 'close':
        await _performAction(
          BusinessQueueService.closeQueue,
          successMessage: 'Queue closed successfully.',
        );
        break;

      case 'reopen':
        await _performAction(
          BusinessQueueService.reopenQueue,
          successMessage: 'Queue reopened successfully.',
        );
        break;
    }
  }

  Future<void> _confirmCloseQueue() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Close Queue?'),
        content: const Text(
          'New customers will not be accepted. '
              'Existing customers will remain in the queue.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Close Queue'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await _changeQueueStatus('close');
    }
  }

  Future<void> _confirmCancel(
      BusinessQueueTicket customer,
      ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Cancel Ticket?'),
        content: Text(
          'Are you sure you want to cancel ticket '
              '${customer.ticketNumber}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Keep Ticket'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Cancel Ticket'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await _performAction(
            () => BusinessQueueService.cancel(customer.ticketId),
        successMessage: 'Ticket cancelled successfully.',
      );
    }
  }

  Future<void> _showReturnDialog(
      BusinessQueueTicket customer,
      ) async {
    final originalPosition = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Return Customer'),
        content: const Text(
          'Where should this customer be placed?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, null),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Original Position'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('End of Queue'),
          ),
        ],
      ),
    );

    if (originalPosition == null) return;

    await _performAction(
          () => BusinessQueueService.returnToQueue(
        customer.ticketId,
        originalPosition: originalPosition,
      ),
      successMessage: 'Customer returned to the queue.',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
              child: _header(),
            ),
            if (_isLoading && _tickets.isNotEmpty)
              const LinearProgressIndicator(),
            Expanded(
              child: _buildContent(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent() {
    if (_isLoading && _tickets.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (_error != null && _tickets.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.error_outline,
                size: 48,
                color: AppTheme.error,
              ),
              const SizedBox(height: 12),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppTheme.textSecondary,
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _loadQueue,
                child: const Text('Try Again'),
              ),
            ],
          ),
        ),
      );
    }

    final serving = _activeCustomer;
    final waiting = _waitingCustomers;
    final skipped = _skippedCustomers;

    return RefreshIndicator(
      onRefresh: _loadQueue,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        children: [
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                _error!,
                style: const TextStyle(color: AppTheme.error),
              ),
            ),

          _queueStatusLabel(),

          const SizedBox(height: 12),

          Row(
            children: [
              Expanded(
                child: _summary(
                  'Waiting',
                  '${waiting.length}',
                  Icons.people_outline,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _summary(
                  'Active',
                  serving == null ? '0' : '1',
                  Icons.person_outline,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _summary(
                  'Skipped',
                  '${skipped.length}',
                  Icons.skip_next,
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _isProcessing ||
                  _queueStatus != 'open' ||
                  serving != null ||
                  waiting.isEmpty
                  ? null
                  : () => _performAction(
                BusinessQueueService.callNext,
                successMessage: 'Next customer called.',
              ),
              icon: const Icon(Icons.notifications_active_outlined),
              label: Text(_callNextLabel(serving)),
            ),
          ),

          const SizedBox(height: 12),

          _queueControls(),

          const SizedBox(height: 16),

          if (serving != null) ...[
            _servingCard(serving),
            const SizedBox(height: 16),
          ],

          _sectionTitle('Waiting List', waiting.length),

          const SizedBox(height: 10),

          if (waiting.isEmpty)
            _emptyList(
              'No customers waiting',
              'New queue entries will appear here.',
            ),

          ...waiting.map(
                (customer) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _customerCard(customer),
            ),
          ),

          const SizedBox(height: 20),

          _sectionTitle('Skipped Customers', skipped.length),

          const SizedBox(height: 10),

          if (skipped.isEmpty)
            _emptyList(
              'No skipped customers',
              'Skipped customers will appear here.',
            ),

          ...skipped.map(
                (customer) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _skippedCard(customer),
            ),
          ),

          const SizedBox(height: 24),
        ],
      ),
    );
  }

  String _callNextLabel(BusinessQueueTicket? serving) {
    if (_queueStatus == 'paused') return 'Queue Paused';
    if (_queueStatus == 'closed') return 'Queue Closed';

    if (serving?.status == 'Called') {
      return 'Customer Has Been Called';
    }

    if (serving?.status == 'Serving') {
      return 'Complete Current to Call Next';
    }

    if (_waitingCustomers.isEmpty) {
      return 'No Waiting Customers';
    }

    return 'Call Next Customer';
  }

  Widget _header() {
    return Row(
      children: [
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Queue Management',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textPrimary,
                ),
              ),
              SizedBox(height: 5),
              Text(
                'Manage customers waiting for service.',
                style: TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
        IconButton(
          onPressed: _isLoading ? null : _loadQueue,
          icon: const Icon(Icons.refresh),
        ),
      ],
    );
  }

  Widget _queueStatusLabel() {
    final color = _queueStatus == 'open'
        ? Colors.green
        : _queueStatus == 'paused'
        ? Colors.orange
        : Colors.red;

    final label = _queueStatus.toUpperCase();

    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 7,
          ),
          decoration: BoxDecoration(
            color: color.withOpacity(0.10),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            children: [
              Icon(Icons.circle, size: 8, color: color),
              const SizedBox(width: 7),
              Text(
                'QUEUE $label',
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w700,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _summary(
      String title,
      String value,
      IconData icon,
      ) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 14,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: AppTheme.border),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Icon(icon, color: AppTheme.primary, size: 21),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            title,
            style: const TextStyle(
              fontSize: 11,
              color: AppTheme.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _queueControls() {
    if (_queueStatus == 'open') {
      return Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: _isProcessing
                  ? null
                  : () => _changeQueueStatus('pause'),
              icon: const Icon(Icons.pause),
              label: const Text('Pause Queue'),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: OutlinedButton.icon(
              onPressed: _isProcessing ? null : _confirmCloseQueue,
              icon: const Icon(Icons.lock_outline),
              label: const Text('Close Queue'),
            ),
          ),
        ],
      );
    }

    if (_queueStatus == 'paused') {
      return SizedBox(
        width: double.infinity,
        child: OutlinedButton.icon(
          onPressed: _isProcessing
              ? null
              : () => _changeQueueStatus('resume'),
          icon: const Icon(Icons.play_arrow),
          label: const Text('Resume Queue'),
        ),
      );
    }

    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: _isProcessing
            ? null
            : () => _changeQueueStatus('reopen'),
        icon: const Icon(Icons.lock_open_outlined),
        label: const Text('Reopen Queue'),
      ),
    );
  }

  Widget _servingCard(BusinessQueueTicket customer) {
    final isCalled = customer.status == 'Called';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFEAF5F3),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppTheme.primary.withOpacity(0.3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.campaign_outlined,
                color: AppTheme.primary,
              ),
              const SizedBox(width: 8),
              Text(
                isCalled ? 'CUSTOMER CALLED' : 'CURRENTLY SERVING',
                style: const TextStyle(
                  color: AppTheme.primary,
                  fontSize: 11,
                  letterSpacing: 1,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            customer.ticketNumber,
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            customer.customerName,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          if (customer.customerPhone.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              customer.customerPhone,
              style: const TextStyle(
                fontSize: 12,
                color: AppTheme.textSecondary,
              ),
            ),
          ],
          if (isCalled) ...[
            const SizedBox(height: 6),
            const Text(
              'Waiting for customer to arrive',
              style: TextStyle(
                fontSize: 11,
                color: AppTheme.textSecondary,
              ),
            ),
          ],
          const SizedBox(height: 14),
          if (isCalled)
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: _isProcessing
                        ? null
                        : () => _performAction(
                          () => BusinessQueueService.startService(
                        customer.ticketId,
                      ),
                      successMessage: 'Service started.',
                    ),
                    child: const Text('Start Service'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    onPressed: _isProcessing
                        ? null
                        : () => _confirmCancel(customer),
                    child: const Text('Cancel'),
                  ),
                ),
                IconButton(
                  tooltip: 'Skip customer',
                  onPressed: _isProcessing
                      ? null
                      : () => _performAction(
                        () => BusinessQueueService.skip(
                      customer.ticketId,
                    ),
                    successMessage: 'Customer skipped.',
                  ),
                  icon: const Icon(Icons.skip_next),
                ),
              ],
            )
          else
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: _isProcessing
                        ? null
                        : () => _performAction(
                          () => BusinessQueueService.complete(
                        customer.ticketId,
                      ),
                      successMessage: 'Service completed.',
                    ),
                    child: const Text('Complete Service'),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  onPressed: _isProcessing
                      ? null
                      : () => _performAction(
                        () => BusinessQueueService.skip(
                      customer.ticketId,
                    ),
                    successMessage: 'Customer skipped.',
                  ),
                  icon: const Icon(Icons.skip_next),
                  label: const Text('Skip'),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _customerCard(BusinessQueueTicket customer) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: AppTheme.border),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          _customerIcon(),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  customer.ticketNumber,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  customer.customerName,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppTheme.textSecondary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${customer.waitingMinutes} min waiting',
                  style: const TextStyle(
                    fontSize: 10,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const Text(
            'Waiting',
            style: TextStyle(
              color: AppTheme.primary,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _skippedCard(BusinessQueueTicket customer) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: AppTheme.border),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          _customerIcon(),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  customer.ticketNumber,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  customer.customerName,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: _isProcessing
                ? null
                : () => _showReturnDialog(customer),
            child: const Text('Return'),
          ),
        ],
      ),
    );
  }

  Widget _customerIcon() {
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: const Color(0xFFEAF5F3),
        borderRadius: BorderRadius.circular(11),
      ),
      child: const Icon(
        Icons.person_outline,
        color: AppTheme.primary,
      ),
    );
  }

  Widget _sectionTitle(String title, int count) {
    return Row(
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppTheme.textPrimary,
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 8,
            vertical: 3,
          ),
          decoration: BoxDecoration(
            color: const Color(0xFFEAF5F3),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            '$count',
            style: const TextStyle(
              fontSize: 11,
              color: AppTheme.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }

  Widget _emptyList(String title, String subtitle) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: AppTheme.border),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.people_outline,
            color: AppTheme.textSecondary,
            size: 30,
          ),
          const SizedBox(height: 8),
          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 11,
              color: AppTheme.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
