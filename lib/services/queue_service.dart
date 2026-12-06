
import '../models/customer_ticket.dart';
import 'api_service.dart';

class QueueService {
  static Future<Map<String, dynamic>> joinQueue(
      String businessCode,
      ) async {
    final response = await ApiService.post(
      'queue.php?action=join',
      body: {
        'business_code': businessCode,
      },
      requiresAuth: true,
    );

    return _dataMap(response['data']);
  }

  static Future<CustomerTicket?> getCurrentTicket() async {
    final response = await ApiService.get(
      'customer.php?action=current_ticket',
      requiresAuth: true,
    );

    final data = response['data'];

    if (data == null) {
      return null;
    }

    if (data is Map<String, dynamic> &&
        data['ticket'] is Map<String, dynamic>) {
      return CustomerTicket.fromJson(
        data['ticket'] as Map<String, dynamic>,
      );
    }

    if (data is Map<String, dynamic>) {
      return CustomerTicket.fromJson(data);
    }

    throw Exception('Invalid current ticket response.');
  }

  static Future<void> leaveQueue(int ticketId) async {
    await ApiService.post(
      'queue.php?action=leave',
      body: {
        'ticket_id': ticketId,
      },
      requiresAuth: true,
    );
  }

  static Future<List<Map<String, dynamic>>> getHistory() async {
    final response = await ApiService.get(
      'customer.php?action=history',
      requiresAuth: true,
    );

    final data = response['data'];

    if (data is List) {
      return data
          .whereType<Map<String, dynamic>>()
          .toList();
    }

    if (data is Map<String, dynamic> &&
        data['tickets'] is List) {
      return (data['tickets'] as List)
          .whereType<Map<String, dynamic>>()
          .toList();
    }

    throw Exception('Invalid queue history response.');
  }

  static Map<String, dynamic> _dataMap(dynamic data) {
    if (data is Map<String, dynamic>) {
      if (data['ticket'] is Map<String, dynamic>) {
        return data['ticket'] as Map<String, dynamic>;
      }

      return data;
    }

    return {};
  }
}
