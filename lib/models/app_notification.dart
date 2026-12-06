
class AppNotification {
  final String id;
  final String title;
  final String message;
  final String type;
  final DateTime createdAt;
  final String? ticketId;
  final String? businessId;

  bool isRead;

  AppNotification({
    required this.id,
    required this.title,
    required this.message,
    required this.type,
    required this.createdAt,
    this.ticketId,
    this.businessId,
    this.isRead = false,
  });


  factory AppNotification.fromJson(Map<String, dynamic> json) {
    final readValue = json['is_read'];

    final rawDate = json['created_at']?.toString().trim() ?? '';

    DateTime? parsedDate;

    if (rawDate.isNotEmpty) {
      String normalizedDate = rawDate;

      // Convert SQL datetime format to ISO-style format.
      if (!normalizedDate.contains('T')) {
        normalizedDate = normalizedDate.replaceFirst(' ', 'T');
      }

      // If the server did not provide a timezone,
      // treat its timestamp as UTC.
      final hasTimezone = RegExp(
        r'(Z|[+-]\d{2}:?\d{2})$',
      ).hasMatch(normalizedDate);

      if (!hasTimezone) {
        normalizedDate += 'Z';
      }

      parsedDate = DateTime.tryParse(normalizedDate);
    }

    return AppNotification(
      id: json['id'].toString(),
      title: json['title']?.toString() ?? '',
      message: json['message']?.toString() ?? '',
      type: json['type']?.toString() ?? '',
      createdAt: parsedDate?.toUtc() ?? DateTime.now().toUtc(),
      ticketId: json['ticket_id']?.toString(),
      businessId: json['business_id']?.toString(),
      isRead: readValue == true ||
          readValue == 1 ||
          readValue == '1',
    );
  }

}
