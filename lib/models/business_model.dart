
class BusinessModel {
  final String id;
  final String businessCode;
  final String name;
  final String category;
  final String address;
  final String description;
  final String currentlyServing;
  final int waitingCustomers;
  final int averageServiceMinutes;
  final bool isOpen;
  final String openingHours;
  final String phone;
  final String queueStatus;

  const BusinessModel({
    required this.id,
    this.businessCode = '',
    required this.name,
    required this.category,
    required this.address,
    required this.description,
    required this.currentlyServing,
    required this.waitingCustomers,
    required this.averageServiceMinutes,
    required this.isOpen,
    required this.openingHours,
    this.phone = '',
    this.queueStatus = '',
  });

  int get estimatedWait =>
      waitingCustomers * averageServiceMinutes;

  factory BusinessModel.fromJson(Map<String, dynamic> json) {
    return BusinessModel(
      id: json['id']?.toString() ?? '',
      businessCode: json['business_code']?.toString() ?? '',
      name: json['name']?.toString() ?? 'Unnamed Business',
      category: json['category']?.toString() ?? 'Other',
      address: json['address']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      currentlyServing:
      json['currently_serving']?.toString() ?? 'Nobody',
      waitingCustomers: _toInt(json['waiting_customers']),
      averageServiceMinutes: _toInt(
        json['average_service_time'],
      ),
      isOpen: _toBool(json['is_open']),
      openingHours: json['opening_hours']?.toString() ?? '',
      phone: json['phone']?.toString() ?? '',
      queueStatus: json['queue_status']?.toString() ?? '',
    );
  }

  static int _toInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  static bool _toBool(dynamic value) {
    if (value is bool) return value;
    if (value is num) return value != 0;

    final text = value?.toString().toLowerCase();

    return text == '1' ||
        text == 'true' ||
        text == 'yes' ||
        text == 'open';
  }
}
