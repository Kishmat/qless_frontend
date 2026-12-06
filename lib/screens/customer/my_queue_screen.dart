
import 'package:flutter/material.dart';

import '../../models/customer_ticket.dart';
import '../../services/queue_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/refreshable_tab.dart';

import 'dart:async';

import 'package:flutter/material.dart';

import '../../models/customer_ticket.dart';
import '../../services/queue_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/refreshable_tab.dart';

class MyQueueScreen extends StatefulWidget {
  const MyQueueScreen({
    super.key,
    this.isActive = true,
  });

  final bool isActive;

  @override
  State<MyQueueScreen> createState() => _MyQueueScreenState();
}

class _MyQueueScreenState extends State<MyQueueScreen>
    with WidgetsBindingObserver
    implements RefreshableTab {
  CustomerTicket? _ticket;

  bool _isLoading = true;
  bool _isLeaving = false;
  bool _isFetching = false;
  String? _errorMessage;

  Timer? _pollTimer;
  bool _appIsResumed = true;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);

    _loadTicket();
    _startPolling();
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
            _isLeaving) {
          return;
        }

        _loadTicket(showLoading: false);
      },
    );
  }

  void _stopPolling() {
    _pollTimer?.cancel();
    _pollTimer = null;
  }

  @override
  void didUpdateWidget(covariant MyQueueScreen oldWidget) {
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
  @override
  Future<void> refresh() async {
    if (!mounted || _isLoading) return;
    await _loadTicket();
  }

  Future<void> _loadTicket({
    bool showLoading = true,
  }) async {
    if (_isFetching) return;

    _isFetching = true;

    if (showLoading && mounted) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final ticket = await QueueService.getCurrentTicket();

      if (!mounted) return;

      setState(() {
        _ticket = ticket;
        _isLoading = false;
        _errorMessage = null;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;

        // Don't hide an existing ticket because of a temporary
        // background network error.
        if (showLoading || _ticket == null) {
          _errorMessage =
              e.toString().replaceFirst('Exception: ', '');
        }
      });
    } finally {
      _isFetching = false;
    }
  }

  Future<void> _leaveQueue() async {
    final ticket = _ticket;

    if (ticket == null || !ticket.canLeave || _isLeaving) {
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Leave Queue?'),
        content: const Text(
          'Are you sure you want to leave this queue?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Stay'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text(
              'Leave',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() {
      _isLeaving = true;
    });

    try {
      await QueueService.leaveQueue(ticket.ticketId);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('You have left the queue.'),
        ),
      );

      await _loadTicket();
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
          _isLeaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        child: _isLoading
            ? const Center(
          child: CircularProgressIndicator(
            color: AppTheme.primary,
          ),
        )
            : _errorMessage != null
            ? _errorState()
            : _ticket == null
            ? _emptyState()
            : _ticketView(_ticket!),
      ),
    );
  }

  Widget _emptyState() {
    return RefreshIndicator(
      onRefresh: _loadTicket,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        children: [
          SizedBox(
            height: MediaQuery.of(context).size.height * 0.55,
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 100,
                    height: 100,
                    decoration: const BoxDecoration(
                      color: Color(0xFFEAF5F3),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.confirmation_number_outlined,
                      color: AppTheme.primary,
                      size: 45,
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'No Active Queue',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Join a business queue to see your ticket here.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _ticketView(CustomerTicket ticket) {
    final isCalled =
        ticket.status == 'Called' || ticket.status == 'Serving';

    return RefreshIndicator(
      onRefresh: _loadTicket,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'My Queue',
              style: TextStyle(
                fontSize: 27,
                fontWeight: FontWeight.w800,
                color: AppTheme.textPrimary,
              ),
            ),

            const SizedBox(height: 6),

            const Text(
              'Track your place in line.',
              style: TextStyle(
                color: AppTheme.textSecondary,
              ),
            ),

            const SizedBox(height: 25),

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppTheme.border),
              ),
              child: Column(
                children: [
                  Text(
                    ticket.businessName,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimary,
                    ),
                  ),

                  const SizedBox(height: 24),

                  const Text(
                    'YOUR TICKET',
                    style: TextStyle(
                      fontSize: 11,
                      letterSpacing: 1.5,
                      color: AppTheme.textSecondary,
                    ),
                  ),

                  const SizedBox(height: 6),

                  Text(
                    ticket.ticketNumber,
                    style: const TextStyle(
                      fontSize: 52,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.primary,
                      letterSpacing: -1.5,
                    ),
                  ),

                  const SizedBox(height: 12),

                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEAF5F3),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      ticket.status,
                      style: const TextStyle(
                        color: AppTheme.primary,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),
                  const Divider(),
                  const SizedBox(height: 18),

                  Row(
                    children: [
                      Expanded(
                        child: _metric(
                          isCalled
                              ? 'NOW'
                              : ticket.queuePosition > 0
                              ? '${ticket.queuePosition}'
                              : '—',
                          'Position',
                        ),
                      ),
                      Expanded(
                        child: _metric(
                          '${ticket.peopleAhead}',
                          'Ahead',
                        ),
                      ),
                      Expanded(
                        child: _metric(
                          '${ticket.estimatedWait} min',
                          'Est. Wait',
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 22),

                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(13),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF5F8F7),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      children: [
                        const Text(
                          'Queue Information',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          ticket.status == 'Called'
                              ? 'It is your turn. Please proceed to the counter.'
                              : ticket.status == 'Serving'
                              ? 'Your service is in progress.'
                              : 'Please wait for your turn.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            if (ticket.joinedAt != null)
              Row(
                children: [
                  const Icon(
                    Icons.access_time,
                    color: AppTheme.primary,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Joined ${_formatTime(ticket.joinedAt!)}',
                      style: const TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),

            const SizedBox(height: 30),

            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: ticket.canLeave && !_isLeaving
                    ? _leaveQueue
                    : null,
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.red,
                  side: const BorderSide(
                    color: Color(0xFFE7B8B8),
                  ),
                  minimumSize: const Size(double.infinity, 50),
                ),
                child: Text(
                  _isLeaving
                      ? 'Leaving Queue...'
                      : ticket.canLeave
                      ? 'Leave Queue'
                      : 'Service In Progress',
                ),
              ),
            ),

            const SizedBox(height: 16),

            Center(
              child: TextButton.icon(
                onPressed: _loadTicket,
                icon: const Icon(Icons.refresh),
                label: const Text('Refresh Queue Status'),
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
              'Could not load your queue',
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
              onPressed: _loadTicket,
              icon: const Icon(Icons.refresh),
              label: const Text('Try Again'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _metric(String value, String label) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: AppTheme.textPrimary,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            color: AppTheme.textSecondary,
          ),
        ),
      ],
    );
  }

  String _formatTime(DateTime time) {
    final utcTime = time.toUtc();

    final hour = utcTime.hour % 12 == 0 ? 12 : utcTime.hour % 12;
    final minute = utcTime.minute.toString().padLeft(2, '0');
    final period = utcTime.hour >= 12 ? 'PM' : 'AM';

    return '$hour:$minute $period';
  }
}
