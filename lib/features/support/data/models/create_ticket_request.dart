class CreateTicketRequest {
  final String? rideId;
  final String? serviceType;
  final String? bookingId;
  final String? bookingReference;
  final String category;
  final String subject;
  final String description;

  const CreateTicketRequest({
    this.rideId,
    this.serviceType,
    this.bookingId,
    this.bookingReference,
    required this.category,
    required this.subject,
    required this.description,
  });

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{
      'category': category,
      'subject': subject,
      'description': description,
    };
    if (rideId != null) map['rideId'] = rideId;
    if (serviceType != null) map['serviceType'] = serviceType;
    if (bookingId != null && bookingId!.isNotEmpty) map['bookingId'] = bookingId;
    if (bookingReference != null && bookingReference!.trim().isNotEmpty) {
      map['bookingReference'] = bookingReference!.trim();
    }
    return map;
  }
}
