import '../../main.dart';
import 'ar.dart';
import 'en.dart';

/// Unified Arabic & English localization accessor for Fixly.
class S {
  S._();

  static bool get isAr => appLocale.value.languageCode == 'ar';

  static String t(String en, String ar) => isAr ? ar : en;

  /// Looks up a translation key from [arStrings] / [enStrings].
  static String k(String key) {
    final map = isAr ? arStrings : enStrings;
    return map[key] ?? enStrings[key] ?? key;
  }

  /// Translates a technical category ID into the active UI language
  /// while keeping database values canonical in English.
  static String categoryLabel(String rawCategory) {
    switch (rawCategory.trim().toLowerCase()) {
      case 'air conditioning':
      case 'ac':
        return k('cat_ac');
      case 'plumbing':
        return k('cat_plumbing');
      case 'electrical':
        return k('cat_electrical');
      case 'appliances':
      case 'appliance repair':
        return k('cat_appliances');
      case 'carpentry':
        return k('cat_carpentry');
      case 'painting':
        return k('cat_painting');
      case 'cleaning':
        return k('cat_cleaning');
      case 'other':
      case 'general':
        return k('cat_other');
      default:
        return rawCategory;
    }
  }

  // Common
  static String get appName => k('app_name');
  static String get home => k('home');
  static String get services => k('services');
  static String get bookings => k('bookings');
  static String get messages => k('messages');
  static String get profile => k('profile');
  static String get login => k('login');
  static String get signup => k('signup');
  static String get logout => k('logout');
  static String get save => k('save');
  static String get cancel => k('cancel');
  static String get continueText => k('continue_text');
  static String get errorGeneric => k('error_generic');
  static String get retry => k('retry');
  static String get back => k('back');

  // Auth
  static String get emailOrPhone => k('email_or_phone');
  static String get password => k('password');
  static String get forgotPassword => k('forgot_password');
  static String get fullName => k('full_name');

  // AI
  static String get reportProblem => t('Report a problem', 'الإبلاغ عن مشكلة');
  static String get describeIssue => k('describe_problem_hint');
  static String get uploadPhoto => k('upload_photo');
  static String get sendToTechnician =>
      t('Send to technician', 'إرسال للفني');
  static String get analysisPending => k('analysis_pending');
  static String get aiDiagnosis => k('ai_diagnosis');
  static String get detectedService => k('detected_service');
  static String get possibleIssue => k('possible_issue');
  static String get aiConfidence => k('ai_confidence');
  static String get needsExpert => k('needs_expert');
  static String get generalTech => k('general_tech');
  static String get safetyTips => k('safety_tips');

  // Technician matching
  static String get nearbyTechnicians => k('nearby_technicians');
  static String get aiRecommended =>
      t('AI Recommended', 'ترشيح الذكاء الاصطناعي');
  static String get topRated => k('top_rated');
  static String get closest => k('closest');
  static String get expertOnly => k('expert_only');
  static String get certifiedExpert =>
      t('Certified Master Expert', 'خبير معتمد');
  static String get certifiedTech => t('Certified Technician', 'فني معتمد');
  static String get matchScore => k('ai_match');
  static String get requestTechnician => k('request_technician');
  static String get kmAway => t('km away', 'كم عن موقعك');
  static String get estimatedRate => k('estimated_rate');

  // Pricing
  static String get finalPrice => t('Final Agreed Price', 'السعر النهائي');
  static String get quotePrice => t('Quote Price', 'تحديد السعر');
  static String get acceptWithPrice => k('accept_set_price');
  static String get rejectRequest => t('Reject Request', 'رفض الطلب');
  static String get egp => k('egp');

  // Dual role
  static String get switchToTech => k('switch_to_tech');
  static String get switchToClient => k('switch_to_client');
  static String get becomeTech => k('become_tech');
}
