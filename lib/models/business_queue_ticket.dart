
class BusinessQueueTicket {
  final int ticketId;
  final int customerId;
  final String ticketNumber;
  final String customerName;
  final String customerPhone;
  final String status;
  final int queueOrder;
  final DateTime? joinedAt;
  final DateTime? calledAt;
  final DateTime? serviceStartedAt;

  const BusinessQueueTicket({
    required this.ticketId,
    required this.customerId,
    required this.ticketNumber,
    required this.customerName,
    required this.customerPhone,
    required this.status,
    required this.queueOrder,
    this.joinedAt,
    this.calledAt,
    this.serviceStartedAt,
  });

  int get waitingMinutes {
    if (joinedAt == null) return 0;

    final minutes = DateTime.now()
        .difference(joinedAt!)
        .inMinutes;

    return minutes < 0 ? 0 : minutes;
  }

  factory BusinessQueueTicket.fromJson(
      Map<String, dynamic> json,
      ) {
    return BusinessQueueTicket(
      ticketId: _toInt(json['ticket_id']),
      customerId: _toInt(json['customer_id']),
      ticketNumber: json['ticket_number']?.toString() ?? '',
      customerName: json['customer_name']?.toString() ?? 'Customer',
      customerPhone: json['customer_phone']?.toString() ?? '',
      status: json['status']?.toString() ?? 'Waiting',
      queueOrder: _toInt(json['queue_order']),
      joinedAt: _toDate(json['joined_at']),
      calledAt: _toDate(json['called_at']),
      serviceStartedAt: _toDate(json['service_started_at']),
    );
  }

  static int _toInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();

    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  static DateTime? _toDate(dynamic value) {
    if (value == null || value.toString().isEmpty) {
      return null;
    }

    return DateTime.tryParse(value.toString());
  }
}
