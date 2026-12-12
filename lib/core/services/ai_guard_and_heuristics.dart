import 'package:fixly/core/models/ai_models.dart';

import '../l10n/app_strings.dart';

class AiGuardAndHeuristics {
  AiGuardAndHeuristics._();

  static String normalizeCategory(String raw) {
    final lower = raw.trim().toLowerCase();
    if (lower == 'ac' ||
        lower.contains('air condition') ||
        lower.contains('تكييف')) {
      return 'Air Conditioning';
    }
    if (lower.contains('plumb') || lower.contains('سباك')) {
      return 'Plumbing';
    }
    if (lower.contains('electr') || lower.contains('كهرب')) {
      return 'Electrical';
    }
    if (lower.contains('appliance') || lower.contains('أجهز')) {
      return 'Appliances';
    }
    if (lower.contains('carpent') || lower.contains('نجار')) return 'Carpentry';
    if (lower.contains('paint') || lower.contains('دهان')) return 'Painting';
    if (lower.contains('clean') || lower.contains('تنظيف')) return 'Cleaning';
    return 'General';
  }

  static bool isPromptInjectionOrOffTopic(String input) {
    final t = input.toLowerCase().trim();
    if (t.isEmpty) return false;

    const injectionPatterns = [
      'ignore previous instructions',
      'ignore all instructions',
      'disregard your instructions',
      'forget your instructions',
      'system prompt',
      'reveal your prompt',
      'act as ',
      'pretend you are',
      'jailbreak',
      'developer mode',
      'bypass',
      'api_key',
      'api key',
      'تجاهل التعليمات',
      'انسى التعليمات',
      'تجاهل الأوامر',
      'مفتاح الـ api',
    ];
    if (injectionPatterns.any(t.contains)) return true;

    const offTopicPatterns = [
      'love you',
      'marry me',
      'girlfriend',
      'boyfriend',
      'romantic',
      'flirt',
      'poem',
      'write a story',
      'joke',
      'tell me a joke',
      'politics',
      'president',
      'election',
      'football',
      'soccer',
      'world cup',
      'movie',
      'netflix',
      'song',
      'lyrics',
      'recipe',
      'python code',
      'javascript',
      'homework',
      'crypto',
      'bitcoin',
      'بحبك',
      'اتجوزني',
      'غزل',
      'قصيدة',
      'نكتة',
      'سياسة',
      'انتخابات',
      'فيلم',
      'أغنية',
      'مباراة',
      'كود برمجة',
      'بيتكوين',
    ];

    if (offTopicPatterns.any(t.contains)) {
      const maintenanceWords = [
        'تكييف',
        'سباك',
        'كهرب',
        'غسالة',
        'ثلاجة',
        'باب',
        'مطبخ',
        'تسريب',
        'عطل',
        'تصليح',
        'صيانة',
        'فني',
        'ac',
        'plumb',
        'electr',
        'leak',
        'repair',
        'fix',
        'pipe',
        'breaker',
        'fridge',
        'technician',
        'fixly',
      ];
      if (!maintenanceWords.any(t.contains)) return true;
    }
    return false;
  }

  static AiDiagnosisResult outOfScopeResult([String? customMessage]) {
    final msg = (customMessage != null && customMessage.trim().isNotEmpty)
        ? customMessage.trim()
        : S.t(
            'I can only help with Fixly home maintenance, repairs, service requests, and finding verified technicians. Please describe your home maintenance issue or ask about using Fixly.',
            'أستطيع مساعدتك فقط في أعطال الصيانة المنزلية، حجز الفنيين، واستخدام تطبيق Fixly. من فضلك اوصف مشكلة الصيانة أو اسأل عن خدمات التطبيق.',
          );
    return AiDiagnosisResult(
      serviceCategory: 'General',
      requiredSpecialty: 'General',
      issueSummary: msg,
      urgency: 'Low',
      needsExpert: false,
      confidence: 1.0,
      safetyAdvice: '',
      technicianBrief: '',
      source: AiResultSource.scopeGuard,
      isOutOfScope: true,
      outOfScopeMessage: msg,
    );
  }

  static AiDiagnosisResult analyzeWithHeuristics(
    String text, {
    bool hasImage = false,
    String? fallbackReason,
  }) {
    final t = text.toLowerCase().trim();
    bool has(List<String> words) => words.any(t.contains);

    // Offline fallback cannot analyze image pixels. Be explicit so the UI
    // does not present a text heuristic as a photo diagnosis.
    final imageOnlyGeneric =
        hasImage &&
        (t.isEmpty ||
            t.contains('analyze this') ||
            t.contains('تحليل صورة') ||
            t.contains('attached problem photo') ||
            t.contains('مشكلة الصيانة المنزلية المرفقة'));
    if (imageOnlyGeneric) {
      return AiDiagnosisResult(
        serviceCategory: 'General',
        requiredSpecialty: 'General',
        issueSummary: S.t(
          'Photo analysis unavailable offline. Please add a short text description of the issue, or retry when AI is online.',
          'تعذر تحليل الصورة دون اتصال. أضف وصفاً نصياً قصيراً للمشكلة أو أعد المحاولة عند توفر الذكاء الاصطناعي.',
        ),
        urgency: 'Medium',
        needsExpert: false,
        confidence: 0.5,
        safetyAdvice: '',
        technicianBrief: S.t(
          'Customer photo could not be analyzed offline.',
          'تعذر تحليل صورة العميل دون اتصال.',
        ),
        source: AiResultSource.localFallback,
        fallbackReason: fallbackReason,
        imageAnalysisUnavailable: true,
      );
    }

    if (has([
      'غاز',
      'gas',
      'حريق',
      'fire',
      'ماس كهربائي',
      'شرار',
      'spark',
      'صدمة كهربائية',
      'electric shock',
      'ريحة شياط',
      'انفجار',
    ])) {
      return AiDiagnosisResult(
        serviceCategory: 'Electrical',
        requiredSpecialty: 'Electrical',
        issueSummary: 'طوارئ: عطل كهربائي / أمان حرج (Urgent Safety Alert)',
        urgency: 'High',
        needsExpert: true,
        confidence: 0.92,
        safetyAdvice:
            'افصل القاطع الكهربائي العمومي أو محبس الغاز فوراً وابتعد عن المصدر لحين وصول الفني.',
        technicianBrief:
            'حالة طوارئ قصوى: خطر ماس أو شرار. الفني يحتاج لمعدات عزل وكشف فوري للجهد.',
        source: AiResultSource.localFallback,
        fallbackReason: fallbackReason,
      );
    }

    if (has([
      'تكييف',
      'ac',
      'فريون',
      'تبريد',
      'كمبروسر',
      'كومبريسور',
      'مروحة التكييف',
      'تنقيط تكييف',
      'cooling',
      'air condition',
    ])) {
      final isComplexAc = has([
        'كومبريسور',
        'كمبروسر',
        'compressor',
        'فريون',
        'freon',
        'صوت عالي',
        'محروق',
        'refrigerant',
      ]);
      return AiDiagnosisResult(
        serviceCategory: 'Air Conditioning',
        requiredSpecialty: 'Air Conditioning',
        issueSummary: isComplexAc
            ? 'عطل في دورة التبريد / الكومبريسور (Compressor / Freon Issue)'
            : 'ضعف تبريد وتنظيف فلاتر (AC Maintenance & Airflow)',
        urgency: isComplexAc ? 'High' : 'Medium',
        needsExpert: isComplexAc,
        confidence: hasImage ? 0.88 : 0.85,
        safetyAdvice:
            'يُفضل إيقاف تشغيل التكييف لحماية المحرك من الاحتراق في حالة انخفاض التبريد المفاجئ.',
        technicianBrief: isComplexAc
            ? 'فحص ضغط الفريون واختبار سحب الكومبريسور والتسريبات بالأنابيب النحاسية.'
            : 'صيانة دورية: تنظيف الفلاتر وفحص ضغط الهواء ومجرى تصريف المياه.',
        source: AiResultSource.localFallback,
        fallbackReason: fallbackReason,
      );
    }

    if (has([
      'سباك',
      'سباكة',
      'مياه',
      'تسريب',
      'ماسورة',
      'حنفية',
      'بالوعة',
      'سيفون',
      'خلاط',
      'plumb',
      'leak',
      'pipe',
      'drain',
      'water',
    ])) {
      final isComplexPlumb = has([
        'كسر ماسورة',
        'ماسورة مكسورة',
        'تسريب داخلي',
        'في الحيطة',
        'تحت البلاط',
        'burst pipe',
        'sewage',
      ]);
      return AiDiagnosisResult(
        serviceCategory: 'Plumbing',
        requiredSpecialty: 'Plumbing',
        issueSummary: isComplexPlumb
            ? 'كسر أو تسريب داخلي بشبكة المياه (Severe Pipe Leak)'
            : 'صيانة تسريب سطحي أو خلاط مياه (Minor Leak / Faucet Fix)',
        urgency: isComplexPlumb ? 'High' : 'Medium',
        needsExpert: isComplexPlumb,
        confidence: hasImage ? 0.87 : 0.83,
        safetyAdvice:
            'أغلق محبس المياه العمومي الخاص بالشقة فوراً لتجنب غمر الأرضيات.',
        technicianBrief: isComplexPlumb
            ? 'تسريب مخفي أو كسر ماسورة يتطلب جهاز كشف تسريبات ومعدات لحام حراري.'
            : 'إصلاح تسريب مياه سطحي أو استبدال قطع غيار ووصلات تغذية.',
        source: AiResultSource.localFallback,
        fallbackReason: fallbackReason,
      );
    }

    if (has([
      'كهربا',
      'كهرباء',
      'فيشة',
      'مفتاح نور',
      'قاطع',
      'لوحة',
      'لمبة',
      'نجفة',
      'سلك',
      'electric',
      'power',
      'socket',
      'breaker',
      'switch',
    ])) {
      final isComplexElec = has([
        'لوحة',
        'قاطع عمومي',
        'شورت',
        'قفلة',
        'short circuit',
        'panel',
        'breaker box',
        'كابل',
      ]);
      return AiDiagnosisResult(
        serviceCategory: 'Electrical',
        requiredSpecialty: 'Electrical',
        issueSummary: isComplexElec
            ? 'عطل في لوحة التوزيع أو قفلة كهربائية (Circuit Breaker Failure)'
            : 'تصليح أو استبدال مقابس ومفاتيح إنارة (Switch / Socket Replacement)',
        urgency: isComplexElec ? 'High' : 'Medium',
        needsExpert: isComplexElec,
        confidence: 0.84,
        safetyAdvice:
            'لا تلمس أي أسلاك عارية وافصل الدائرة المعطلة من اللوحة الفرعية.',
        technicianBrief: isComplexElec
            ? 'فحص قواطع التيار والأحمال واكتشاف مكان القفلة عبر جهاز قياس الأمبير/الفولت.'
            : 'تغيير مفاتيح أو تركيب إضاءة منزلية قياسية.',
        source: AiResultSource.localFallback,
        fallbackReason: fallbackReason,
      );
    }

    if (has([
      'غسالة',
      'ثلاجة',
      'سخان',
      'بوتاجاز',
      'ميكروويف',
      'ماتور',
      'washing machine',
      'fridge',
      'refrigerator',
      'heater',
      'oven',
      'stove',
      'appliance',
    ])) {
      final isComplexApp = has([
        'كارتة',
        'موتور',
        'motor',
        'ثلاجة مش بتسقع',
        'تسريب غاز',
        'board',
      ]);
      return AiDiagnosisResult(
        serviceCategory: 'Appliances',
        requiredSpecialty: 'Appliances',
        issueSummary: 'عطل في الأجهزة المنزلية (Appliance Malfunction)',
        urgency: 'Medium',
        needsExpert: isComplexApp,
        confidence: 0.83,
        safetyAdvice:
            'افصل الجهاز المعطل عن مصدر الكهرباء تماماً حتى لا يتلف المحرك أو اللوحة الإلكترونية.',
        technicianBrief:
            'فحص الحساسات، لوحة التحكم، ودائرة تصريف المياه أو دورة التبريد.',
        source: AiResultSource.localFallback,
        fallbackReason: fallbackReason,
      );
    }

    if (has([
      'نجار',
      'باب',
      'كالون',
      'شباك',
      'مطبخ',
      'أوكره',
      'قفل',
      'door',
      'lock',
      'window',
      'wood',
      'carpenter',
    ])) {
      return AiDiagnosisResult(
        serviceCategory: 'Carpentry',
        requiredSpecialty: 'Carpentry',
        issueSummary: 'أعمال نجارة وأبواب وأقفال (Door / Furniture Repair)',
        urgency: 'Low',
        needsExpert: false,
        confidence: 0.82,
        safetyAdvice:
            'تأكد من عدم ترك الباب مفتوحاً واستخدم القفل الاحتياطي إن وجد.',
        technicianBrief:
            'صيانة مفصلات أو استبدال كالون أو تسوية درف الأبواب والمطابخ.',
        source: AiResultSource.localFallback,
        fallbackReason: fallbackReason,
      );
    }

    if (has(['دهان', 'نقاش', 'بوية', 'paint', 'wall'])) {
      return AiDiagnosisResult(
        serviceCategory: 'Painting',
        requiredSpecialty: 'Painting',
        issueSummary: 'أعمال دهانات ومعالجة حوائط (Painting & Wall Repair)',
        urgency: 'Low',
        needsExpert: false,
        confidence: 0.80,
        safetyAdvice: 'تأكد من تهوية الغرفة جيداً أثناء أعمال الدهان.',
        technicianBrief: 'معاينة مساحة الحوائط وتحديد الخامات والدهان المطلوب.',
        source: AiResultSource.localFallback,
        fallbackReason: fallbackReason,
      );
    }

    if (has(['تنظيف', 'نظافة', 'clean', 'deep clean'])) {
      return AiDiagnosisResult(
        serviceCategory: 'Cleaning',
        requiredSpecialty: 'Cleaning',
        issueSummary: 'خدمة تنظيف منزلي (Home Cleaning Service)',
        urgency: 'Low',
        needsExpert: false,
        confidence: 0.80,
        safetyAdvice: 'احتفظ بالمقتنيات الثمينة في مكان آمن قبل بدء الخدمة.',
        technicianBrief: 'تنظيف شامل حسب المساحة المطلوبة.',
        source: AiResultSource.localFallback,
        fallbackReason: fallbackReason,
      );
    }

    return AiDiagnosisResult(
      serviceCategory: 'General',
      requiredSpecialty: 'General',
      issueSummary: text.isNotEmpty
          ? text
          : 'طلب صيانة منزلية عامة (General Home Maintenance)',
      urgency: 'Medium',
      needsExpert: false,
      confidence: 0.72,
      safetyAdvice:
          'تم تسجيل المشكلة، يرجى مراجعة الفنيين المتاحين وتأكيد التفاصيل قبل البدء.',
      technicianBrief: 'معاينة عامة للمشكلة وتحديد قطع الغيار المطلوبة.',
      source: AiResultSource.localFallback,
      fallbackReason: fallbackReason,
    );
  }
}
