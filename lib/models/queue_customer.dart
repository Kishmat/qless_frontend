
class QueueCustomer {
  final String id;
  final String ticketNumber;
  final String name;
  final DateTime joinedAt;

  final String businessId;
  final bool isAppCustomer;

  String status;

  DateTime? calledAt;
  DateTime? serviceStartedAt;
  DateTime? completedAt;

  // Preserves the customer's position when skipped.
  int queueOrder;

  QueueCustomer({
    required this.id,
    required this.ticketNumber,
    required this.name,
    required this.joinedAt,
    this.businessId = 'classic-cuts',
    this.isAppCustomer = false,
    this.status = 'Waiting',
    this.calledAt,
    this.serviceStartedAt,
    this.completedAt,
    this.queueOrder = 0,
  });

  int get waitingMinutes {
    final endTime = calledAt ?? DateTime.now();
    return endTime.difference(joinedAt).inMinutes;
  }

  int get serviceMinutes {
    if (serviceStartedAt == null) return 0;

    final end = completedAt ?? DateTime.now();
    return end.difference(serviceStartedAt!).inMinutes;
  }

  bool get isActive {
    return status == 'Waiting' ||
        status == 'Called' ||
        status == 'Serving' ||
        status == 'Skipped';
  }

  bool get canLeave {
    return status == 'Waiting' ||
        status == 'Called' ||
        status == 'Skipped';
  }
}
