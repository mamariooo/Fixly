import '../../main.dart';

/// نصوص التطبيق ثنائية اللغة (Arabic & English Localization)
class S {
  S._();

  static bool get isAr => appLocale.value.languageCode == 'ar';

  static String t(String en, String ar) => isAr ? ar : en;

  // عام (Common)
  static String get appName => t('Fixly', 'فيكسلي');
  static String get home => t('Home', 'الرئيسية');
  static String get services => t('Services', 'الخدمات');
  static String get bookings => t('Bookings', 'الحجوزات');
  static String get messages => t('Messages', 'الرسائل');
  static String get profile => t('Profile', 'حسابي');
  static String get login => t('Log in', 'تسجيل الدخول');
  static String get signup => t('Sign up', 'إنشاء حساب');
  static String get logout => t('Log out', 'تسجيل الخروج');
  static String get save => t('Save', 'حفظ');
  static String get cancel => t('Cancel', 'إلغاء');
  static String get continueText => t('Continue', 'متابعة');
  static String get errorGeneric => t('Something went wrong', 'حدث خطأ ما');
  static String get retry => t('Retry', 'إعادة المحاولة');
  static String get back => t('Back', 'رجوع');

  // المصادقة (Auth)
  static String get emailOrPhone => t('Email or phone', 'البريد أو الهاتف');
  static String get password => t('Password', 'كلمة المرور');
  static String get forgotPassword =>
      t('Forgot password?', 'نسيت كلمة المرور؟');
  static String get fullName => t('Full Name', 'الاسم بالكامل');

  // الذكاء الاصطناعي (AI & Diagnosis)
  static String get reportProblem => t('Report a problem', 'الإبلاغ عن مشكلة');
  static String get describeIssue => t('Describe the issue', 'اوصف المشكلة');
  static String get uploadPhoto => t('Upload a photo', 'ارفع صورة');
  static String get sendToTechnician => t('Send to technician', 'إرسال للفني');
  static String get analysisPending =>
      t('Fixly AI is analyzing...', 'الذكاء الاصطناعي يقوم بالتحليل...');
  static String get aiDiagnosis => t('AI Diagnosis', 'تشخيص الذكاء الاصطناعي');
  static String get detectedService => t('Detected Service', 'الخدمة المقترحة');
  static String get possibleIssue => t('Possible Issue', 'العطل المحتمل');
  static String get aiConfidence => t('AI Confidence', 'دقة التشخيص');
  static String get needsExpert =>
      t('Requires Certified Expert ★', 'يتطلب خبيراً معتمداً ★');
  static String get generalTech => t('Standard Maintenance', 'صيانة عامة');
  static String get safetyTips => t('Safety Advice', 'نصيحة أمان');

  // ترشيح واختيار الفنيين (Technician Matching)
  static String get nearbyTechnicians =>
      t('Nearby Technicians', 'الفنيون القريبون');
  static String get aiRecommended =>
      t('AI Recommended', 'ترشيح الذكاء الاصطناعي');
  static String get topRated => t('Top Rated', 'الأعلى تقييماً');
  static String get closest => t('Closest Distance', 'الأقرب مسافة');
  static String get expertOnly => t('Experts Only', 'خبراء معتمدون');
  static String get certifiedExpert =>
      t('Certified Master Expert', 'خبير معتمد');
  static String get certifiedTech => t('Certified Technician', 'فني معتمد');
  static String get matchScore => t('AI Match', 'توافق AI');
  static String get requestTechnician => t('Request Technician', 'طلب الفني');
  static String get kmAway => t('km away', 'كم عن موقعك');
  static String get estimatedRate => t('Estimated Base Rate', 'السعر التقديري');

  // الدفع وتحديد السعر (Pricing & Payment)
  static String get finalPrice => t('Final Agreed Price', 'السعر النهائي');
  static String get quotePrice => t('Quote Price', 'تحديد السعر');
  static String get acceptWithPrice =>
      t('Accept & Set Price', 'قبول وتحديد السعر');
  static String get rejectRequest => t('Reject Request', 'رفض الطلب');
  static String get paymentMethod => t('Payment Method', 'طريقة الدفع');
  static String get cash => t('Cash on Completion', 'كاش عند الانتهاء');
  static String get visa => t('Visa / Card', 'فيزا / بطاقة بنكية');
  static String get payNow => t('Pay Now', 'سداد الآن');
  static String get paidSuccess =>
      t('Paid Successfully ✓', 'تم السداد بنجاح ✓');
  static String get egp => t('EGP', 'ج.م');

  // الدور المزدوج (Dual Role)
  static String get switchToTech =>
      t('Switch to Technician Mode', 'التبديل إلى وضع الفني');
  static String get switchToClient =>
      t('Switch to Client Mode', 'التبديل إلى وضع العميل');
  static String get becomeTech =>
      t('Become a Technician', 'انضم كفني في Fixly');

  static String k(String key) {
    const en = <String, String>{
      'take_photo': 'Take photo',
      'choose_gallery': 'Choose from gallery',
      'gemini_source': 'Analyzed by Gemini',
      'fallback_source': 'Analyzed offline',
      'ai_assistant': 'Fixly AI Assistant',
      'ai_assistant_sub': 'Describe the problem or attach a photo',
      'ai_diagnosis': 'AI Diagnosis',
      'detected_service': 'Detected service',
      'possible_issue': 'Possible issue',
      'needs_expert': 'Requires certified expert',
      'general_tech': 'Standard maintenance',
      'ai_confidence': 'AI confidence',
      'best_match': 'Best match',
      'no_suitable_techs': 'No suitable technicians found',
      'adjust_search': 'Adjust search',
      'all_suitable_techs': 'All suitable technicians',
      'sent_check': 'Sent',
      'describe_problem_hint': 'Describe the problem...',
      'type_message': 'Type a message...',
      'ticket_created': 'Support ticket created',
      'ticket_created_body': 'An administrator will reply to your ticket.',
      'escalate_to_admin': 'Forward to human support',
      'support_title': 'Fixly Support',
      'support_sub': 'Help with app usage and support',
      'all_services': 'All services',
      'pick_service_sub': 'Choose a service',
      'become_tech': 'Become a Technician',
      'main_skill': 'Main skill',
      'years_experience': 'Years of experience',
      'area': 'Service area',
      'upload_photo': 'Upload photo',
      'app_received_body': 'Your application was submitted successfully.',
      'submit_application': 'Submit application',
      'edit_profile': 'Edit profile',
      'full_name': 'Full name',
      'phone': 'Phone',
      'cancel': 'Cancel',
      'save': 'Save',
      'error_generic': 'Something went wrong',
      'switch_to_tech': 'Switch to Technician Mode',
      'tech_pending_review': 'Technician application is pending review',
      'tech_rejected_reapply': 'Application rejected - you can reapply',
      'saved_locations': 'Saved locations',
      'settlement_method': 'Payment method',
      'service_history': 'Service history',
      'favorites': 'Favorites',
      'notifications': 'Notifications',
      'language': 'Language',
      'settings': 'Settings',
      'help_support': 'Help & Support',
      'online': 'Online',
      'no_conversations': 'No conversations',
      'no_conversations_sub': 'Your chats will appear here',
      'no_active_booking': 'No active bookings',
      'no_active_booking_sub': 'Book a technician to get started',
      'find_technician': 'Find a technician',
      'service_price': 'Service price',
      'platform_commission': 'Platform commission',
      'tech_net_amount': 'Technician net amount',
      'direct_settlement_note':
          'Settlement is handled directly between customer and technician.',
      'cancel_booking': 'Cancel booking',
      'rate_technician': 'Rate technician',
      'thanks_rating': 'Thank you for your rating',
      'later': 'Later',
      'submit': 'Submit',
      'bookings_subtitle': 'Track active and previous requests',
      'active_bookings': 'Active bookings',
      'past_bookings': 'Past bookings',
      'popular_services': 'Popular services',
      'recent_services': 'Recent services',
      'see_all': 'See all',
      'history': 'History',
      'no_past_services': 'No previous services',
      'recommended_techs': 'Recommended technicians',
      'good_morning': 'Good morning',
      'current_location': 'Current location',
      'what_help_with': 'What do you need help with?',
      'voice': 'Voice',
      'image': 'Image',
      'about_tech': 'About technician',
      'estimated_rate': 'Estimated rate',
      'distance': 'Distance',
      'km': 'km',
      'egp': 'EGP',
      'nearby_technicians': 'Nearby technicians',
      'all': 'All',
      'ai_match': 'AI match',
      'closest': 'Closest',
      'top_rated': 'Top rated',
      'expert_only': 'Experts only',
      'retry': 'Retry',
      'analysis_pending': 'Analyzing...',
    };
    const ar = <String, String>{
      'take_photo': 'التقاط صورة',
      'choose_gallery': 'اختيار من المعرض',
      'gemini_source': 'تم التحليل بواسطة Gemini',
      'fallback_source': 'تم التحليل دون اتصال',
      'ai_assistant': 'مساعد Fixly الذكي',
      'ai_assistant_sub': 'اوصف المشكلة أو أرفق صورة',
      'ai_diagnosis': 'تشخيص الذكاء الاصطناعي',
      'detected_service': 'الخدمة المقترحة',
      'possible_issue': 'العطل المحتمل',
      'needs_expert': 'يتطلب خبيراً معتمداً',
      'general_tech': 'صيانة عامة',
      'ai_confidence': 'دقة التشخيص',
      'best_match': 'أفضل فني مناسب',
      'no_suitable_techs': 'لا يوجد فنيون مناسبون',
      'adjust_search': 'تعديل البحث',
      'all_suitable_techs': 'جميع الفنيين المناسبين',
      'sent_check': 'تم الإرسال',
      'describe_problem_hint': 'اوصف المشكلة...',
      'type_message': 'اكتب رسالة...',
      'ticket_created': 'تم إنشاء تذكرة الدعم',
      'ticket_created_body': 'سيرد مشرف على تذكرتك قريباً.',
      'escalate_to_admin': 'تحويل للدعم البشري',
      'support_title': 'دعم Fixly',
      'support_sub': 'المساعدة في استخدام التطبيق والدعم',
      'all_services': 'جميع الخدمات',
      'pick_service_sub': 'اختر الخدمة',
      'become_tech': 'انضم كفني',
      'main_skill': 'التخصص الرئيسي',
      'years_experience': 'سنوات الخبرة',
      'area': 'منطقة العمل',
      'upload_photo': 'رفع مستند',
      'app_received_body': 'تم إرسال طلب الانضمام بنجاح.',
      'submit_application': 'إرسال الطلب',
      'edit_profile': 'تعديل الحساب',
      'full_name': 'الاسم الكامل',
      'phone': 'رقم الهاتف',
      'cancel': 'إلغاء',
      'save': 'حفظ',
      'error_generic': 'حدث خطأ ما',
      'switch_to_tech': 'التبديل إلى وضع الفني',
      'tech_pending_review': 'طلب الانضمام قيد المراجعة',
      'tech_rejected_reapply': 'تم رفض الطلب - يمكنك إعادة التقديم',
      'saved_locations': 'العناوين المحفوظة',
      'settlement_method': 'طريقة السداد',
      'service_history': 'سجل الخدمات',
      'favorites': 'المفضلة',
      'notifications': 'الإشعارات',
      'language': 'اللغة',
      'settings': 'الإعدادات',
      'help_support': 'المساعدة والدعم',
      'online': 'متصل',
      'no_conversations': 'لا توجد محادثات',
      'no_conversations_sub': 'ستظهر محادثاتك هنا',
      'no_active_booking': 'لا توجد حجوزات نشطة',
      'no_active_booking_sub': 'احجز فني لبدء طلب جديد',
      'find_technician': 'ابحث عن فني',
      'service_price': 'سعر الخدمة',
      'platform_commission': 'عمولة المنصة',
      'tech_net_amount': 'صافي الفني',
      'direct_settlement_note': 'السداد يتم مباشرة بين العميل والفني.',
      'cancel_booking': 'إلغاء الحجز',
      'rate_technician': 'تقييم الفني',
      'thanks_rating': 'شكراً لتقييمك',
      'later': 'لاحقاً',
      'submit': 'إرسال',
      'bookings_subtitle': 'تابع الطلبات النشطة والسابقة',
      'active_bookings': 'الحجوزات النشطة',
      'past_bookings': 'الحجوزات السابقة',
      'popular_services': 'الخدمات الأكثر طلباً',
      'recent_services': 'الخدمات الأخيرة',
      'see_all': 'عرض الكل',
      'history': 'السجل',
      'no_past_services': 'لا توجد خدمات سابقة',
      'recommended_techs': 'فنيون موصى بهم',
      'good_morning': 'صباح الخير',
      'current_location': 'الموقع الحالي',
      'what_help_with': 'بماذا تريد المساعدة؟',
      'voice': 'صوت',
      'image': 'صورة',
      'about_tech': 'عن الفني',
      'estimated_rate': 'السعر التقديري',
      'distance': 'المسافة',
      'km': 'كم',
      'egp': 'ج.م',
      'nearby_technicians': 'الفنيون القريبون',
      'all': 'الكل',
      'ai_match': 'توافق الذكاء الاصطناعي',
      'closest': 'الأقرب',
      'top_rated': 'الأعلى تقييماً',
      'expert_only': 'خبراء معتمدون',
      'retry': 'إعادة المحاولة',
      'analysis_pending': 'جارٍ التحليل...',
    };
    final value = (isAr ? ar : en)[key];
    if (value != null) return value;
    return key.replaceAll('_', ' ');
  }

  static String categoryLabel(String category) {
    switch (category.trim().toLowerCase()) {
      case 'air conditioning':
      case 'ac':
      case 'تكييف':
        return t('Air Conditioning', 'تكييف');
      case 'plumbing':
      case 'سباكة':
        return t('Plumbing', 'سباكة');
      case 'electrical':
      case 'كهرباء':
        return t('Electrical', 'كهرباء');
      case 'appliances':
      case 'appliance repair':
      case 'أجهزة منزلية':
        return t('Appliances', 'أجهزة منزلية');
      case 'carpentry':
      case 'نجارة':
        return t('Carpentry', 'نجارة');
      case 'painting':
      case 'دهان':
        return t('Painting', 'دهانات');
      case 'cleaning':
      case 'تنظيف':
        return t('Cleaning', 'تنظيف');
      default:
        return t(category, category);
    }
  }
}
