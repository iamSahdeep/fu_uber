import 'package:flutter/material.dart';
import '../../data/models/compliance_model.dart';

class ComplianceProvider extends ChangeNotifier {
  ComplianceLimit _compliance = ComplianceLimit(
    maxDailyLimit: 500000.0, // 500,000 XAF Daily BEAC Limit for Tier 1
    currentDailyUsage: 125000.0,
    maxBalance: 2000000.0,
    isKycVerified: true,
    beacReference: "BEAC-SAAMAYA-98274-2026",
  );

  ComplianceLimit get compliance => _compliance;

  bool _isPerformingAudit = false;
  bool get isPerformingAudit => _isPerformingAudit;

  Future<void> runDailyAudit() async {
    _isPerformingAudit = true;
    notifyListeners();
    
    // Simulate regulatory BEAC compliance audit call
    await Future.delayed(const Duration(seconds: 2));
    
    _isPerformingAudit = false;
    notifyListeners();
  }

  void updateDailyUsage(double amount) {
    _compliance = ComplianceLimit(
      maxDailyLimit: _compliance.maxDailyLimit,
      currentDailyUsage: _compliance.currentDailyUsage + amount,
      maxBalance: _compliance.maxBalance,
      isKycVerified: _compliance.isKycVerified,
      beacReference: _compliance.beacReference,
    );
    notifyListeners();
  }
}
