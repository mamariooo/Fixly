import 'package:flutter_dotenv/flutter_dotenv.dart';

class CommissionBreakdown {
  final int grossPrice;
  final double commissionRate;
  final int commissionAmount;
  final int technicianNetAmount;

  const CommissionBreakdown({
    required this.grossPrice,
    required this.commissionRate,
    required this.commissionAmount,
    required this.technicianNetAmount,
  });

  int get commissionPercent => (commissionRate * 100).round();
}

/// Centralized platform configuration & commission calculation.
///
/// Default platform commission is 5% (0.05), configurable via
/// `PLATFORM_COMMISSION_RATE` in `.env` or `--dart-define`.
class PlatformConfig {
  PlatformConfig._();

  static const double defaultCommissionRate = 0.05;
  static const String _defineRate = String.fromEnvironment(
    'PLATFORM_COMMISSION_RATE',
  );
  static const String _defineSeed = String.fromEnvironment('ENABLE_DEMO_SEED');

  static double get commissionRate {
    final raw =
        dotenv.maybeGet('PLATFORM_COMMISSION_RATE')?.trim() ??
        _defineRate.trim();
    if (raw.isEmpty) return defaultCommissionRate;
    final parsed = double.tryParse(raw);
    if (parsed == null || parsed < 0 || parsed >= 1) {
      return defaultCommissionRate;
    }
    return parsed;
  }

  static bool get enableDemoSeed {
    final raw = (dotenv.maybeGet('ENABLE_DEMO_SEED') ?? _defineSeed)
        .trim()
        .toLowerCase();
    return raw == 'true' || raw == '1';
  }

  /// Calculates platform commission and technician net payout from [price].
  ///
  /// Example (price = 500 EGP, rate = 5%):
  /// - commissionAmount = 25 EGP
  /// - technicianNetAmount = 475 EGP
  static CommissionBreakdown calculateCommission(
    int price, {
    double? overrideRate,
  }) {
    final safePrice = price < 0 ? 0 : price;
    final rate = (overrideRate != null && overrideRate >= 0 && overrideRate < 1)
        ? overrideRate
        : commissionRate;
    final commission = (safePrice * rate).round();
    final net = safePrice - commission;
    return CommissionBreakdown(
      grossPrice: safePrice,
      commissionRate: rate,
      commissionAmount: commission,
      technicianNetAmount: net,
    );
  }
}
