abstract final class ApiConstants {
  // ── Base URL ───────────────────────────────────────────
  static const bool useLocal = false;

  static const String baseUrl = useLocal 
      ? 'http://127.0.0.1:4000/v1' 
      : 'https://gozolt-new-ride-backend-gozoltridedemo.up.railway.app/v1';

  static const String wsUrl = useLocal
      ? 'ws://127.0.0.1:4000'
      : 'wss://gozolt-new-ride-backend-gozoltridedemo.up.railway.app';

  // ── Config ──────────────────────────────────────────────
  static const String appVersion = '/config/app-version';

  // ── Auth ───────────────────────────────────────────────
  static const String checkPhone = '/auth/user/check-phone';
  static const String sendOtp = '/auth/user/send-otp';
  static const String verifyOtp = '/auth/user/verify-otp';
  static const String socialLogin = '/auth/user/social';
  static const String completeProfile = '/auth/user/complete-profile';
  static const String linkPhone = '/auth/user/link-phone';
  static const String verifyLinkPhone = '/auth/user/verify-link-phone';
  static const String refreshToken = '/auth/refresh';
  static const String logout = '/auth/logout';

  // ── User Profile ───────────────────────────────────────
  static const String userProfile = '/users/me';
  static const String userAvatar = '/users/me/avatar';
  static const String userExport = '/users/me/export';
  static const String userAddresses = '/users/me/addresses';
  static const String userPreferences = '/users/me/preferences';

  // ── Payment Methods ────────────────────────────────────
  static const String paymentMethods = '/users/me/payment-methods';
  static const String paymentSetupIntent = '/users/me/payment-methods/setup-intent';
  static const String paymentPaymentSheet = '/users/me/payment-methods/payment-sheet';
  static const String paymentConfirmSetup = '/users/me/payment-methods/confirm-setup';
  static String paymentCheckout(String rideId) => '/users/me/payment-methods/checkout/$rideId';

  // ── Rides ──────────────────────────────────────────────
  static const String rideEstimate = '/rides/estimate';
  static const String rides = '/rides';
  static const String activeRide = '/rides/active';
  static const String rideHistory = '/rides/history';
  static String paymentConfirmRide(String rideId) => '/rides/$rideId/confirm-payment';

  // Car Rentals
  static const String carRentalVehicles = '/car-rentals/vehicles';
  static const String carRentalBook = '/car-rentals/book';
  static const String carRentalMyBookings = '/car-rentals/my-bookings';
  static String carRentalBookingDetails(String id) => '/car-rentals/my-bookings/$id';
  static String carRentalBookingCancel(String id) => '/car-rentals/my-bookings/$id/cancel';
  static String carRentalVerifyPayment(String id) => '/car-rentals/my-bookings/$id/verify-payment';
  static String carRentalProcessPayment(String id) => '/car-rentals/my-bookings/$id/process-payment';
  static String carRentalBookingExtendCalculate(String id) => '/car-rentals/bookings/$id/extend/calculate';
  static String carRentalBookingExtendPaymentIntent(String id) => '/car-rentals/bookings/$id/extend/payment-intent';
  static String carRentalBookingExtend(String id) => '/car-rentals/bookings/$id/extend';

  // Bike Rental
  static const String bikeRentalBikes = '/bike-rentals/vehicles';
  static const String bikeRentalBook = '/bike-rentals/book';
  static const String bikeRentalMyBookings = '/bike-rentals/my-bookings';
  static String bikeRentalBookingDetails(String id) => '/bike-rentals/my-bookings/$id';
  static String bikeRentalBookingCancel(String id) => '/bike-rentals/my-bookings/$id/cancel';
  static String bikeRentalVerifyPayment(String id) => '/bike-rentals/my-bookings/$id/verify-payment';
  static String bikeRentalProcessPayment(String id) => '/bike-rentals/my-bookings/$id/process-payment';
  static String bikeRentalBookingExtendCalculate(String id) => '/bike-rentals/bookings/$id/extend/calculate';
  static String bikeRentalBookingExtendPaymentIntent(String id) => '/bike-rentals/bookings/$id/extend/payment-intent';
  static String bikeRentalBookingExtend(String id) => '/bike-rentals/bookings/$id/extend';

  // ride actions use: /rides/:id/cancel, /rides/:id/stops, etc.
  static String rideById(String id) => '/rides/$id';
  static String rideCancel(String id) => '/rides/$id/cancel';
  static String rideStops(String id) => '/rides/$id/stops';
  static String rideSos(String id) => '/rides/$id/sos';
  static String rideShare(String id) => '/rides/$id/share';
  static String rideRate(String id) => '/rides/$id/rate';
  static String rideMessages(String rideId) => '/rides/$rideId/messages';
  static String rideTrack(String token) => '/rides/track/$token';

  // ── Payments ───────────────────────────────────────────
  static String paymentByRide(String rideId) => '/payments/ride/$rideId';

  // ── Promo ──────────────────────────────────────────────
  static const String promoValidate = '/promo/validate';

  // ── Rewards ────────────────────────────────────────────
  static const String rewardRules = '/users/me/rewards/rules';
  static const String rewardSummary = '/users/me/rewards';
  static const String rewardHistory = '/users/me/rewards/history';
  static const String rewardRedeem = '/users/me/rewards/redeem';
  static const String rewardReferral = '/users/me/rewards/referral';

  // ── Notifications ──────────────────────────────────────
  static const String notifications = '/users/me/notifications';
  static const String notificationsUnreadCount = '/users/me/notifications/unread-count';
  static const String notificationsMarkRead = '/users/me/notifications/mark-read';
  static const String notificationPreferences = '/users/me/notifications/preferences';

  // ── Support ────────────────────────────────────────────
  static const String supportTickets = '/support/tickets';
  static String supportTicketById(String id) => '/support/tickets/$id';
  static String supportTicketReplies(String id) => '/support/tickets/$id/replies';

  // ── Invoices ───────────────────────────────────────────
  static const String myInvoices = '/invoices/my';
  static String rideInvoice(String rideId) => '/invoices/ride/$rideId';
  static String rideInvoicePdf(String rideId) => '/invoices/ride/$rideId/pdf';

  // ── Ride Tip ─────────────────────────────────────────────
  static String rideTip(String id) => '/rides/$id/tip';

  // ── Ride Reschedule ──────────────────────────────────────
  static String rideReschedule(String id) => '/rides/$id/reschedule';

  // ── Ride Extra Fare ──────────────────────────────────────
  static String rideExtraFare(String id) => '/rides/$id/extra-fare';

  // ── Ride Change Destination ─────────────────────────────
  static String rideChangeDestination(String id) => '/rides/$id/change-destination';

  // ── Documents ──────────────────────────────────────────────
  static const String documentsUpload = '/documents/upload';

  // ── Airport Transfer ──────────────────────────────────────
  static const String airportTransferVehicles = '/airport-transfers/vehicles';
  static const String airportTransferBook = '/airport-transfers/bookings';
  static const String airportTransferMyBookings = '/airport-transfers/my-bookings';
  static String airportTransferBookingDetails(String id) => '/airport-transfers/my-bookings/$id';
  static String airportTransferCancel(String id) => '/airport-transfers/my-bookings/$id/cancel';
  static String airportTransferVerifyPayment(String id) => '/airport-transfers/my-bookings/$id/verify-payment';
  static String airportTransferPay(String id) => '/airport-transfers/my-bookings/$id/pay';

  // ── Food & Grocery ────────────────────────────────────────
  static const String foodGroceryHome = '/food-grocery/home';
  static const String foodGroceryPricingConfig = '/food-grocery/pricing-config';
  static const String foodGroceryRestaurants = '/food-grocery/restaurants';
  static String foodGroceryRestaurantMenu(String id) => '/food-grocery/restaurants/$id/menu';
  static const String foodGroceryStores = '/food-grocery/stores';
  static String foodGroceryStoreCatalogue(String id) => '/food-grocery/stores/$id/catalogue';
  static String foodGroceryFavourite(String businessId) => '/food-grocery/favourites/$businessId';
  static const String foodGroceryAddresses = '/food-grocery/addresses';
  static String foodGroceryAddressById(String id) => '/food-grocery/addresses/$id';
  static const String foodGroceryPaymentSheet = '/food-grocery/payment-sheet';
  static const String foodGroceryOrders = '/food-grocery/orders';
  static const String foodGroceryActiveOrder = '/food-grocery/orders/active';
  static const String foodGroceryOrderHistory = '/food-grocery/orders/history';
  static String foodGroceryOrderDetails(String id) => '/food-grocery/orders/$id';
  static String foodGroceryOrderSubstitutions(String id) => '/food-grocery/orders/$id/substitutions';
  static String foodGroceryConfirmReceived(String id) => '/food-grocery/orders/$id/confirm-received';
  static String foodGroceryCancelOrder(String id) => '/food-grocery/orders/$id/cancel';
  static String foodGroceryRateOrder(String id) => '/food-grocery/orders/$id/rate';
  static String foodGroceryOrderIssues(String id) => '/food-grocery/orders/$id/issues';
  static String foodGroceryOrderIssuePhotoUpload(String id) =>
      '/food-grocery/orders/$id/issues/upload-photo';
  static String foodGroceryOrderMessages(String id) => '/food-grocery/orders/$id/messages';
  static String foodGrocerySupplierAccept(String id) => '/food-grocery/supplier/orders/$id/accept';

  // ── Helpers ───────────────────────────────────────────────
  static String fullUrl(String path) {
    if (path.startsWith('http')) return path;
    final base = baseUrl.replaceAll('/v1', '');
    return '$base$path';
  }
}
