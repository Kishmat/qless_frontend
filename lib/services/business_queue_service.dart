
import '../models/business_queue_ticket.dart';
import 'api_service.dart';

class BusinessQueueService {
  static Future<Map<String, dynamic>> getQueue() async {
    final response = await ApiService.get(
      'queue.php?action=list',
      requiresAuth: true,
    );

    final data = response['data'];

    if (data is! Map<String, dynamic>) {
      throw Exception('Invalid business queue response.');
    }

    final ticketData = data['tickets'];

    if (ticketData is! List) {
      throw Exception('Invalid ticket list response.');
    }

    final tickets = ticketData
        .whereType<Map<String, dynamic>>()
        .map(BusinessQueueTicket.fromJson)
        .toList();

    final statsData = data['stats'];
    final stats = statsData is Map<String, dynamic>
        ? statsData
        : <String, dynamic>{};

    final completedData = data['completed_tickets'];
    final completedTickets = completedData is List
        ? completedData
        .whereType<Map<String, dynamic>>()
        .toList()
        : <Map<String, dynamic>>[];

    final currentData = data['currently_serving'];

    return {
      'queue_status': data['queue_status']?.toString() ?? 'closed',
      'tickets': tickets,
      'stats': stats,
      'currently_serving': currentData is Map<String, dynamic>
          ? currentData
          : null,
      'completed_tickets': completedTickets,
    };
  }

  static Future<void> callNext() async {
    await _post('call_next');
  }

  static Future<void> startService(int ticketId) async {
    await _post(
      'start_service',
      {'ticket_id': ticketId},
    );
  }

  static Future<void> complete(int ticketId) async {
    await _post(
      'complete',
      {'ticket_id': ticketId},
    );
  }

  static Future<void> skip(int ticketId) async {
    await _post(
      'skip',
      {'ticket_id': ticketId},
    );
  }

  static Future<void> cancel(int ticketId) async {
    await _post(
      'cancel',
      {'ticket_id': ticketId},
    );
  }

  static Future<void> returnToQueue(
      int ticketId, {
        required bool originalPosition,
      }) async {
    await _post(
      'return_to_queue',
      {
        'ticket_id': ticketId,
        'original_position': originalPosition,
      },
    );
  }

  static Future<void> pauseQueue() async {
    await _post('pause');
  }

  static Future<void> resumeQueue() async {
    await _post('resume');
  }

  static Future<void> closeQueue() async {
    await _post('close');
  }

  static Future<void> reopenQueue() async {
    await _post('reopen');
  }

  static Future<void> _post(
      String action, [
        Map<String, dynamic>? body,
      ]) async {
    await ApiService.post(
      'queue.php?action=$action',
      body: body,
      requiresAuth: true,
    );
  }
}
