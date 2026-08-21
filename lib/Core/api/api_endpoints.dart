class ApiEndpoints {
  // Environnements (IP en attente de domaine comme demandé par le CTO)
  static const String _baseUrlProd = 'https://api.saamayaocity.com/api/v1';
  static const String _baseUrlStaging = 'https://api.saamayaocity.com/api/v1';
  static const String _baseUrlDev = 'https://api.saamayaocity.com/api/v1';

  static const String baseUrl =
      _baseUrlDev; // ← changer selon env (utilisant l'IP serveur de test)

  // ── F1 — AUTH ────────────────────────────────────────────
  static const String register = '/auth/register';
  static const String login = '/auth/login';
  static const String verifyOtp = '/auth/verify-otp';
  static const String resendOtp = '/auth/resend-otp';
  static const String refreshToken = '/auth/refresh';
  static const String forgotPassword = '/auth/forgot-password';
  static const String resetPassword = '/auth/reset-password';
  static const String setPin = '/auth/set-pin';
  static const String changePin = '/auth/change-pin';
  static const String forgotPin = '/auth/forgot-pin';
  static const String logout = '/auth/logout';
  static const String profile = '/auth/profile';
  static const String updateProfile = '/auth/profile/update';
  static const String accountMe = '/account/me';
  static const String activeSessions = '/auth/sessions';
  static const String revokeSession = '/auth/sessions/revoke';

  // ── F2 — WALLET CORE ─────────────────────────────────────
  static const String walletBalance = '/wallet/balance';
  static const String walletRecharge = '/wallet/recharge';
  static const String walletMtnTopup = '/wallet/mtn/topup';
  static const String walletMtnStatus = '/wallet/mtn/status';
  static const String walletTransfer = '/wallet/transfer';
  static const String walletHistory = '/wallet/history';
  static const String walletDailyClose = '/wallet/close-daily';
  static const String walletLimits = '/wallet/limits';
  static const String walletWebhook = '/wallet/webhook/gimac';

  // ── F3 — USSD ────────────────────────────────────────────
  static const String ussdSession = '/ussd/session';
  static const String ussdNavigate = '/ussd/navigate';
  static const String ussdEnd = '/ussd/end';

  // ── F4 — HEALTH ──────────────────────────────────────────
  static const String healthCheck = '/health';
  static const String appConfig = '/config/app';

  // ── B1 — BILLETS ─────────────────────────────────────────
  static const String searchTrips = '/tickets/search';
  static const String tripDetail = '/tickets/trip/{id}';
  static const String bookTicket = '/tickets/book';
  static const String myTickets = '/tickets/mine';
  static const String ticketDetail = '/tickets/{id}';
  static const String cancelTicket = '/tickets/{id}/cancel';
  static const String validateQr = '/tickets/validate-qr';
  static const String sponsoredOffers = '/tickets/sponsored';

  // ── B2 — TAXI ────────────────────────────────────────────
  static const String requestRide = '/taxi/request';
  static const String rideStatus = '/taxi/ride/{id}';
  static const String cancelRide = '/taxi/cancel';
  static const String fareEstimate = '/taxi/estimate';
  static const String fareEstimateClasses = '/taxi/estimate-classes';
  static const String rateRide = '/taxi/ride/{id}/rate';
  static const String ratePassenger = '/taxi/ride/{id}/rate-passenger';
  static const String rideHistory = '/taxi/history';
  static const String taxiStats = '/taxi/stats';
  static const String nearbyDrivers = '/taxi/nearby-drivers';
  static const String autocomplete = '/taxi/autocomplete';
  static const String recentDestinations = '/taxi/recent-destinations';
  static const String savedAddresses = '/taxi/saved-addresses';
  static const String savedAddressById = '/taxi/saved-addresses/{id}';
  static const String rideRoute = '/taxi/ride/{id}/route';
  static const String rideAddStop = '/taxi/ride/{id}/add-stop';
  static const String driverLocation = '/taxi/ride/{id}/driver-location';
  static const String rideStart = '/taxi/ride/{id}/start';
  static const String rideComplete = '/taxi/ride/{id}/complete';
  static const String rideSos = '/taxi/ride/{id}/sos';
  static const String rideReport = '/taxi/ride/{id}/report';
  static const String rideShareLink = '/taxi/ride/{id}/share-link';
  static const String sharePublic = '/taxi/share/{token}';
  static const String chatHistory = '/taxi/chat/{rideId}';
  static const String chatRead = '/taxi/chat/{rideId}/read';
  static const String driverStatsToday = '/taxi/driver/stats-today';
  static const String driverEarnings = '/taxi/driver/earnings-history';
  static const String driverHeatmap = '/taxi/driver/heatmap';
  static const String driverToggleOnline = '/taxi/driver/toggle-online';
  static const String driverAvailability = '/taxi/driver/toggle-online';
  static const String geoReverse = '/geo/reverse';
  static const String taxiWs = 'wss://api.saamayaocity.com/ws/taxi';

  // ── B3 — WALLET UI ───────────────────────────────────────
  static const String walletStatement = '/wallet/statement'; // PDF
  static const String rechargeOptions = '/wallet/recharge/options';
  static const String transferContacts = '/wallet/contacts';

  // ── B4 — CARGO ───────────────────────────────────────────
  static const String orderMotoTaxi = '/cargo/moto-taxi';
  static const String sendParcel = '/cargo/parcel/send';
  static const String trackParcel = '/cargo/parcel/{code}/track';
  static const String confirmDelivery = '/cargo/parcel/{code}/confirm';
  static const String cargoHistory = '/cargo/history';
  static const String cargoOperatorKyc = '/cargo/operator/kyc';
  static const String cargoOperatorDash = '/cargo/operator/dashboard';

  // ── B5 — COMPTE ──────────────────────────────────────────
  static const String loyaltyBalance = '/account/loyalty';
  static const String loyaltyHistory = '/account/loyalty/history';
  static const String notifPrefs = '/account/notifications';
  static const String deleteAccount = '/account/delete';

  // ── B6 — GARES ───────────────────────────────────────────
  static const String stations = '/stations';
  static const String stationDetail = '/stations/{code}';
  static const String cities = '/stations/cities';
  static const String nearbyStations = '/stations/nearby';

  // ── B7 — SUPPORT ─────────────────────────────────────────
  static const String createTicket = '/support/tickets';
  static const String ticketStatus = '/support/tickets/{id}';
  static const String faqList = '/support/faq';
  static const String chatMessages = '/support/chat/{ticketId}';
  static const String rateSupport = '/support/tickets/{id}/rate';

  // ── E1 — BACKOFFICE ──────────────────────────────────────
  static const String adminLogin = '/admin/auth/login';
  static const String adminDashboard = '/admin/dashboard';
  static const String adminOperators = '/admin/operators';
  static const String adminOperatorDetail = '/admin/operators/{id}';
  static const String adminDrivers = '/admin/drivers';
  static const String adminModeration = '/admin/moderation';
  static const String adminFinancial = '/admin/reports/financial';
  static const String adminBeacReport = '/admin/reports/beac';
  static const String adminTenantConfig = '/admin/tenants/{id}/config';
  static const String adminAuditLog = '/admin/audit-log';

  // ── E2 — LOCATION VÉHICULES ──────────────────────────────
  static const String vehiclesSearch = '/cars/search';
  static const String vehicleDetail = '/cars/{id}';
  static const String bookVehicle = '/cars/book';
  static const String myRentals = '/cars/rentals/mine';
  static const String cancelRental = '/cars/rentals/{id}/cancel';
  static const String rentalQr = '/cars/rentals/{id}/qr';

  // ── E3 — WHITE-LABEL ─────────────────────────────────────
  static const String tenantBranding = '/tenants/{id}/branding';
  static const String tenantModules = '/tenants/{id}/modules';
  static const String tenantBilling = '/tenants/{id}/billing';
}
