abstract final class RouteNames {
  static const String splash = 'splash';
  static const String onboarding = 'onboarding';
  static const String welcome = 'welcome';
  static const String login = 'login';
  static const String phoneEntry = 'phone-entry';
  static const String otp = 'otp';
  static const String linkPhone = 'link-phone';
  static const String verifyLinkPhone = 'verify-link-phone';
  static const String completeProfile = 'complete-profile';

  // Shell tabs
  static const String home = 'home';
  static const String myRides = 'my-rides';
  static const String rewards = 'rewards';
  static const String account = 'account';

  // Ride flow
  static const String searchDestination = 'search-destination';
  static const String mapPinSelection = 'map-pin-selection';
  static const String rideBooking = 'ride-booking';
  static const String findingDriver = 'finding-driver';
  static const String rideActive = 'ride-active';
  static const String rideComplete = 'ride-complete';
  // rideDetail: use tripSummary instead
  static const String rideChat = 'ride-chat';
  // rideSos: handled via dialog, not a route
  // scheduleRide: handled via bottom sheet in fare_estimate_screen

  // Account sub-screens
  static const String editProfile = 'edit-profile';
  static const String savedPlaces = 'saved-places';
  static const String paymentMethods = 'payment-methods';
  static const String accountPaymentMethods = 'account-payment-methods';
  static const String emergencyContacts = 'emergency-contacts';
  static const String notifications = 'notifications';
  static const String notificationPreferences = 'notification-preferences';
  static const String helpCenter = 'help-center';
  static const String privacyPolicy = 'privacy-policy';
  static const String terms = 'terms';
  static const String deleteAccount = 'delete-account';

  // Rewards sub-screens
  static const String rewardsInfo = 'rewards-info';
  // redeem: handled via bottom sheet
  // referral: handled via bottom sheet

  // Support
  static const String support = 'support';
  static const String createTicket = 'create-ticket';
  static const String ticketDetail = 'ticket-detail';

  // Trip Summary & Receipt
  static const String tripSummary = 'trip-summary';
  static const String receipt = 'receipt';

  // Car Rental
  static const String carRentalSearch = 'car-rental-search';
  static const String carRentalList = 'car-rental-list';
  static const String carRentalDetails = 'car-rental-details';
  static const String carRentalPackages = 'car-rental-packages';
  static const String carRentalAddons = 'car-rental-addons';
  static const String carRentalReview = 'car-rental-review';
  static const String carRentalConfirmation = 'car-rental-confirmation';
  static const String carRentalPaymentFailure = 'car-rental-payment-failure';

  // Bike Rental
  static const String bikeRentalSearch = 'bike-rental-search';
  static const String bikeRentalList = 'bike-rental-list';
  static const String bikeRentalDetails = 'bike-rental-details';
  static const String bikeRentalPackages = 'bike-rental-packages';
  static const String bikeRentalAddons = 'bike-rental-addons';
  static const String bikeRentalReview = 'bike-rental-review';
  static const String bikeRentalConfirmation = 'bike-rental-confirmation';
  static const String bikeRentalPaymentFailure = 'bike-rental-payment-failure';

  // Airport Transfer
  static const String airportTransferSearch = 'airport-transfer-search';
  static const String airportTransferChoose = 'airport-transfer-choose';
  static const String airportTransferDetails = 'airport-transfer-details';
  static const String airportTransferPassengerDetails = 'airport-transfer-passenger-details';
  static const String airportTransferReview = 'airport-transfer-review';
  static const String airportTransferConfirmation = 'airport-transfer-confirmation';
  static const String airportTransferPaymentConfirmation = 'airport-transfer-payment-confirmation';
  static const String airportTransferPaymentFailure = 'airport-transfer-payment-failure';
  static const String airportTransferTracking = 'airport-transfer-tracking';
  static const String airportTransferCompleted = 'airport-transfer-completed';
  static const String airportTransferHistoryDetails = 'airport-transfer-history-details';

  // Food & Groceries
  static const String foodGroceryHome = 'food-grocery-home';
  static const String foodGroceryRestaurants = 'food-grocery-restaurants';
  static const String foodGroceryRestaurantDetails =
      'food-grocery-restaurant-details';
  static const String foodGroceryFoodItemDetails =
      'food-grocery-food-item-details';
  static const String foodGroceryStores = 'food-grocery-stores';
  static const String foodGroceryCatalogue = 'food-grocery-catalogue';
  static const String foodGroceryProductDetails =
      'food-grocery-product-details';
  static const String foodGroceryCart = 'food-grocery-cart';
  static const String foodGroceryDeliveryAddress =
      'food-grocery-delivery-address';
  static const String foodGroceryReviewOrder = 'food-grocery-review-order';
  static const String foodGroceryPaymentMethod = 'food-grocery-payment-method';
  static const String foodGroceryOrderProcessing =
      'food-grocery-order-processing';
  static const String foodGroceryAwaitingSupplier =
      'food-grocery-awaiting-supplier';
  static const String foodGroceryLiveTracking = 'food-grocery-live-tracking';
  static const String foodGrocerySubstitution = 'food-grocery-substitution';
  static const String foodGroceryDeliveryArrival =
      'food-grocery-delivery-arrival';
  static const String foodGroceryOrderCompleted =
      'food-grocery-order-completed';
  static const String foodGroceryRatingReview = 'food-grocery-rating-review';
  static const String foodGroceryReportIssue = 'food-grocery-report-issue';
  static const String foodGroceryDeliveryChat = 'food-grocery-delivery-chat';
  static const String foodGroceryHistoryDetails = 'food-grocery-history-details';
  static const String foodGroceryCancellationSuccess =
      'food-grocery-cancellation-success';

  // Quick Services
  static const String quickServicesLocation = 'quick-services-location';
  static const String quickServicesList = 'quick-services-list';
  static const String quickServicesHomeCleaning =
      'quick-services-home-cleaning';
  static const String quickServicesHomeCleaningReview =
      'quick-services-home-cleaning-review';
  static const String quickServicesHomeCleaningConfirmation =
      'quick-services-home-cleaning-confirmation';

  static const String quickServicesPlumbing = 'quick-services-plumbing';
  static const String quickServicesPlumbingReview =
      'quick-services-plumbing-review';
  static const String quickServicesPlumbingConfirmation =
      'quick-services-plumbing-confirmation';

  static const String quickServicesCarpenter = 'quick-services-carpenter';
  static const String quickServicesCarpenterReview =
      'quick-services-carpenter-review';
  static const String quickServicesCarpenterConfirmation =
      'quick-services-carpenter-confirmation';

  static const String quickServicesApplianceRepair =
      'quick-services-appliance-repair';
  static const String quickServicesApplianceRepairReview =
      'quick-services-appliance-repair-review';
  static const String quickServicesApplianceRepairConfirmation =
      'quick-services-appliance-repair-confirmation';

  static const String quickServicesBikeMechanic =
      'quick-services-bike-mechanic';
  static const String quickServicesBikeMechanicReview =
      'quick-services-bike-mechanic-review';
  static const String quickServicesBikeMechanicConfirmation =
      'quick-services-bike-mechanic-confirmation';

  static const String quickServicesCarMechanic = 'quick-services-car-mechanic';
  static const String quickServicesCarMechanicReview =
      'quick-services-car-mechanic-review';
  static const String quickServicesCarMechanicConfirmation =
      'quick-services-car-mechanic-confirmation';

  static const String quickServicesTruckMechanic =
      'quick-services-truck-mechanic';
  static const String quickServicesTruckMechanicReview =
      'quick-services-truck-mechanic-review';
  static const String quickServicesTruckMechanicConfirmation =
      'quick-services-truck-mechanic-confirmation';

  static const String quickServicesTruckWash = 'quick-services-truck-wash';
  static const String quickServicesTruckWashReview =
      'quick-services-truck-wash-review';
  static const String quickServicesTruckWashConfirmation =
      'quick-services-truck-wash-confirmation';

  static const String quickServicesLiftElevator =
      'quick-services-lift-elevator';
  static const String quickServicesLiftElevatorReview =
      'quick-services-lift-elevator-review';
  static const String quickServicesLiftElevatorConfirmation =
      'quick-services-lift-elevator-confirmation';

  static const String quickServicesElectrical = 'quick-services-electrical';
  static const String quickServicesElectricalReview =
      'quick-services-electrical-review';
  static const String quickServicesElectricalConfirmation =
      'quick-services-electrical-confirmation';
  static const String quickServicesEventsElectric =
      'quick-services-events-electric';
  static const String quickServicesEventsElectricReview =
      'quick-services-events-electric-review';
  static const String quickServicesEventsElectricConfirmation =
      'quick-services-events-electric-confirmation';

  static const String quickServicesHirePerson = 'quick-services-hire-person';
  static const String quickServicesHirePersonReview =
      'quick-services-hire-person-review';
  static const String quickServicesHirePersonConfirmation =
      'quick-services-hire-person-confirmation';

  static const String quickServicesSecurityPersonnel =
      'quick-services-security-personnel';
  static const String quickServicesSecurityPersonnelReview =
      'quick-services-security-personnel-review';
  static const String quickServicesSecurityPersonnelConfirmation =
      'quick-services-security-personnel-confirmation';

  static const String quickServicesMobileRepair =
      'quick-services-mobile-repair';
  static const String quickServicesMobileRepairReview =
      'quick-services-mobile-repair-review';
  static const String quickServicesMobileRepairConfirmation =
      'quick-services-mobile-repair-confirmation';

  static const String quickServicesComputerRepair =
      'quick-services-computer-repair';
  static const String quickServicesComputerRepairReview =
      'quick-services-computer-repair-review';
  static const String quickServicesComputerRepairConfirmation =
      'quick-services-computer-repair-confirmation';

  static const String quickServicesCarWash = 'quick-services-car-wash';
  static const String quickServicesCarWashReview =
      'quick-services-car-wash-review';
  static const String quickServicesCarWashConfirmation =
      'quick-services-car-wash-confirmation';

  static const String quickServicesLaundry = 'quick-services-laundry';
  static const String quickServicesHospitalLaundry =
      'quick-services-hospital-laundry';
  static const String quickServicesHotelLaundry =
      'quick-services-hotel-laundry';
  static const String quickServicesCommercialLaundry =
      'quick-services-commercial-laundry';
  static const String quickServicesLaundryReview =
      'quick-services-laundry-review';
  static const String quickServicesLaundryConfirmation =
      'quick-services-laundry-confirmation';

  static const String quickServicesOtherServicesReview =
      'quick-services-other-services-review';
  static const String quickServicesOtherServicesConfirmation =
      'quick-services-other-services-confirmation';

  static const String quickServicesPainter = 'quick-services-painter';
  static const String quickServicesEventOrganisers =
      'quick-services-event-organisers';
  static const String quickServicesSuppliers = 'quick-services-suppliers';

  static const String quickServicesBeautyWellness =
      'quick-services-beauty-wellness';
  static const String quickServicesBeautyWellnessReview =
      'quick-services-beauty-wellness-review';
  static const String quickServicesBeautyWellnessConfirmation =
      'quick-services-beauty-wellness-confirmation';

  static const String quickServicesGardening = 'quick-services-gardening';
  static const String quickServicesGardeningReview =
      'quick-services-gardening-review';
  static const String quickServicesGardeningConfirmation =
      'quick-services-gardening-confirmation';

  static const String quickServicesPestControl = 'quick-services-pest-control';
  static const String quickServicesPestControlReview =
      'quick-services-pest-control-review';
  static const String quickServicesPestControlConfirmation =
      'quick-services-pest-control-confirmation';

  static const String quickServicesPrinterScanner = 'quick-services-printer-scanner';
  static const String quickServicesPrinterScannerReview = 'quick-services-printer-scanner-review';
  static const String quickServicesPrinterScannerConfirmation = 'quick-services-printer-scanner-confirmation';
  static const String quickServiceHistoryDetails = 'quick-service-history-details';
  static const String quickServicesPaymentFailed = 'quick-services-payment-failed';
  static const String quickServicePaymentConfirmation = 'quick-service-payment-confirmation';
  static const String quickServicePaymentFailure = 'quick-service-payment-failure';
}