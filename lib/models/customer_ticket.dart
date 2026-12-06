
class CustomerTicket {
  final int ticketId;
  final String businessId;
  final String ticketNumber;
  final String businessName;
  final String businessCode;
  final String status;
  final int queueOrder;
  final int queuePosition;
  final int averageServiceTime;
  final DateTime? joinedAt;
  final DateTime? calledAt;
  final DateTime? serviceStartedAt;

  const CustomerTicket({
    required this.ticketId,
    required this.businessId,
    required this.ticketNumber,
    required this.businessName,
    required this.businessCode,
    required this.status,
    required this.queueOrder,
    required this.queuePosition,
    required this.averageServiceTime,
    this.joinedAt,
    this.calledAt,
    this.serviceStartedAt,
  });

  bool get canLeave {
    return status == 'Waiting' ||
        status == 'Called' ||
        status == 'Skipped';
  }

  int get peopleAhead {
    if (status == 'Called' || status == 'Serving') {
      return 0;
    }

    return queuePosition > 0 ? queuePosition - 1 : 0;
  }

  int get estimatedWait {
    if (status == 'Called' || status == 'Serving') {
      return 0;
    }

    return queuePosition * averageServiceTime;
  }

  factory CustomerTicket.fromJson(Map<String, dynamic> json) {
    return CustomerTicket(
      ticketId: _toInt(json['ticket_id'] ?? json['id']),
      businessId: json['business_id']?.toString() ?? '',
      ticketNumber: json['ticket_number']?.toString() ?? '',
      businessName: json['business_name']?.toString() ?? '',
      businessCode: json['business_code']?.toString() ?? '',
      status: json['status']?.toString() ?? 'Waiting',
      queueOrder: _toInt(json['queue_order']),
      queuePosition: _toInt(json['queue_position']),
      averageServiceTime: _toInt(json['average_service_time']),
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
