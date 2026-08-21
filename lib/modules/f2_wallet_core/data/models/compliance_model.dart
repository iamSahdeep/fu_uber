class ComplianceLimit {
  final double maxDailyLimit;
  final double currentDailyUsage;
  final double maxBalance;
  final bool isKycVerified;
  final String beacReference;

  ComplianceLimit({
    required this.maxDailyLimit,
    required this.currentDailyUsage,
    required this.maxBalance,
    required this.isKycVerified,
    required this.beacReference,
  });

  double get remainingDailyLimit => maxDailyLimit - currentDailyUsage;
  double get usagePercentage => currentDailyUsage / maxDailyLimit;
}
