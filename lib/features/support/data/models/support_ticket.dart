import 'ticket_reply.dart';

class SupportTicket {
  final String id;
  final String? rideId;
  final String serviceType;
  final String? bookingId;
  final String? bookingReference;
  final String category;
  final String subject;
  final String description;
  final String status;
  final String createdAt;
  final String? updatedAt;
  final List<TicketReply> replies;

  const SupportTicket({
    required this.id,
    this.serviceType = 'GENERAL',
    this.bookingId,
    this.bookingReference,
    required this.category,
    required this.subject,
    required this.description,
    required this.status,
    required this.createdAt,
    this.rideId,
    this.updatedAt,
    this.replies = const [],
  });

  factory SupportTicket.fromJson(Map<String, dynamic> json) {
    return SupportTicket(
      id: json['id'] as String,
      rideId: json['rideId'] as String?,
      serviceType: json['serviceType'] as String? ?? 'GENERAL',
      bookingId: json['bookingId'] as String?,
      bookingReference: json['bookingReference'] as String?,
      category: json['category'] as String? ?? 'OTHER',
      subject: json['subject'] as String? ?? '',
      description: json['description'] as String? ?? '',
      status: json['status'] as String? ?? 'OPEN',
      createdAt: json['createdAt'] as String? ?? '',
      updatedAt: json['updatedAt'] as String?,
      replies: (json['replies'] as List<dynamic>?)
              ?.map((r) => TicketReply.fromJson(r as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }

  String get shortId => id.length > 8 ? id.substring(0, 8).toUpperCase() : id.toUpperCase();

  bool get isOpen => status == 'OPEN';
  bool get isInProgress => status == 'IN_PROGRESS';
  bool get isResolved => status == 'RESOLVED' || status == 'CLOSED';
  bool get isClosed => false;
  bool get canReply => isOpen || isInProgress;

  SupportTicket copyWith({
    String? status,
    List<TicketReply>? replies,
  }) {
    return SupportTicket(
      id: id,
      rideId: rideId,
      serviceType: serviceType,
      bookingId: bookingId,
      bookingReference: bookingReference,
      category: category,
      subject: subject,
      description: description,
      status: status ?? this.status,
      createdAt: createdAt,
      updatedAt: updatedAt,
      replies: replies ?? this.replies,
    );
  }

  String get displayServiceType {
    switch (serviceType) {
      case 'CAB_BOOKING':
        return 'Cab Booking';
      case 'CAR_RENTAL':
        return 'Car Rental';
      case 'BIKE_RENTAL':
        return 'Bike Rental';
      case 'QUICK_SERVICE':
        return 'Quick Service';
      case 'AIRPORT_TRANSFER':
        return 'Airport Transfer';
      case 'FOOD_GROCERY':
        return 'Food & Groceries';
      case 'GENERAL':
      default:
        return 'General';
    }
  }

  String get displayCategory {
    switch (category) {
      case 'RIDE_ISSUE':
        return 'Ride Issue';
      case 'BOOKING_ISSUE':
        return 'Booking Issue';
      case 'VEHICLE_ISSUE':
        return 'Vehicle Issue';
      case 'SERVICE_QUALITY':
        return 'Service Quality';
      case 'ORDER_ISSUE':
        return 'Order Issue';
      case 'DELIVERY_ISSUE':
        return 'Delivery Issue';
      case 'PAYMENT_ISSUE':
        return 'Payment Issue';
      case 'CANCELLATION_REFUND':
        return 'Cancellation & Refund';
      case 'DRIVER_BEHAVIOR':
        return 'Driver / Partner Behavior';
      case 'SAFETY_CONCERN':
        return 'Safety Concern';
      case 'LOST_ITEM':
        return 'Lost Item';
      case 'APP_BUG':
        return 'App Bug';
      case 'ACCOUNT_ISSUE':
        return 'Account Issue';
      case 'OTHER':
        return 'Other';
      default:
        return category;
    }
  }
}
