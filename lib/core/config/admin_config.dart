import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Admin portal configuration.
///
/// Security note:
/// - Client-side email lists are NEVER sufficient for authorization.
/// - Admin privileges must be verified via Firebase Auth Custom Claims
///   (`admin: true` or `role: 'admin'`), protected Firestore `admins/{uid}` /
///   `users/{uid}` (`role: 'admin'`) documents enforced by Firestore Security
///   Rules, and real Firebase MFA / server-side OTP verification.
class AdminConfig {
  AdminConfig._();

  static const String _defineOtpUrl = String.fromEnvironment(
    'ADMIN_OTP_VERIFY_URL',
  );

  static String get otpVerifyUrl {
    final envUrl = dotenv.maybeGet('ADMIN_OTP_VERIFY_URL')?.trim();
    if (envUrl != null && envUrl.isNotEmpty) return envUrl;
    return _defineOtpUrl.trim();
  }

  static bool get hasServerOtpEndpoint => otpVerifyUrl.isNotEmpty;
}
