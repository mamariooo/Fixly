import 'dart:convert';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../models/technician_model.dart';

class AiDiagnosisResult {
  final String
  serviceCategory;
  final String issueSummary;
  final String urgency; // High, Medium, Low
  final bool needsExpert;
  final double confidence;
  final String safetyAdvice;
  final String technicianBrief;

  const AiDiagnosisResult({
    required this.serviceCategory,
    required this.issueSummary,
    required this.urgency,
    required this.needsExpert,
    required this.confidence,
    required this.safetyAdvice,
    required this.technicianBrief,
  });

  factory AiDiagnosisResult.fallback(String text) {
    return FixlyAiService.analyzeWithHeuristics(text);
  }
}

class FixlyAiService {
  FixlyAiService._();
  static final FixlyAiService instance = FixlyAiService._();

  Future<AiDiagnosisResult> diagnoseProblem({
    required String description,
    Uint8List? imageBytes,
  }) async {
    final cleanText = description.trim();

    if (FirebaseAuth.instance.currentUser != null) {
      try {
        final sendImage = imageBytes != null && imageBytes.length <= 3 * 1024 * 1024;
        final res = await FirebaseFunctions.instanceFor(region: 'us-central1')
            .httpsCallable(
              'diagnoseProblem',
              options: HttpsCallableOptions(timeout: const Duration(seconds: 30)),
            )
            .call({
              'description': cleanText,
              if (sendImage) 'imageBase64': base64Encode(imageBytes!),
            });

        final data = Map<String, dynamic>.from(res.data as Map);
        return AiDiagnosisResult(
          serviceCategory: data['serviceCategory'] ?? 'Air Conditioning',
          issueSummary: data['issueSummary'] ?? cleanText,
          urgency: data['urgency'] ?? 'Medium',
          needsExpert: data['needsExpert'] == true,
          confidence: (data['confidence'] as num?)?.toDouble() ?? 0.90,
          safetyAdvice:
              data['safetyAdvice'] ?? 'يرجى توخي الحذر حتى وصول الفني.',
          technicianBrief: data['technicianBrief'] ?? cleanText,
        );
      } catch (e) {
        debugPrint('AI function failed, falling back to local NLP: $e');
      }
    }

    return analyzeWithHeuristics(cleanText, hasImage: imageBytes != null);
  }

  static AiDiagnosisResult analyzeWithHeuristics(
    String text, {
    bool hasImage = false,
  }) {
    final t = text.toLowerCase();

    bool has(List<String> words) => words.any(t.contains);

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
        issueSummary: 'طوارئ: عطل كهربائي / أمان حرج (Urgent Safety Alert)',
        urgency: 'High',
        needsExpert: true,
        confidence: 0.96,
        safetyAdvice:
            'افصل القاطع الكهربائي العمومي أو محبس الغاز فوراً وابتعد عن المصدر لحين وصول الفني.',
        technicianBrief:
            'حالة طوارئ قصوى: خطر ماس أو شرار. الفني يحتاج لمعدات عزل وكشف فوري للجهد.',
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
        issueSummary: isComplexAc
            ? 'عطل في دورة التبريد / الكومبريسور (Compressor / Freon Issue)'
            : 'ضعف تبريد وتنظيف فلاتر (AC Maintenance & Airflow)',
        urgency: isComplexAc ? 'High' : 'Medium',
        needsExpert: isComplexAc,
        confidence: hasImage ? 0.94 : 0.89,
        safetyAdvice:
            'يُفضل إيقاف تشغيل التكييف لحماية المحرك من الاحتراق في حالة انخفاض التبريد المفاجئ.',
        technicianBrief: isComplexAc
            ? 'فحص ضغط الفريون واختبار سحب الكومبريسور والتسريبات بالأنابيب النحاسية.'
            : 'صيانة دورية: تنظيف الفلاتر وفحص ضغط الهواء ومجرى تصريف المياه.',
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
        issueSummary: isComplexPlumb
            ? 'كسر أو تسريب داخلي بشبكة المياه (Severe Pipe Leak)'
            : 'صيانة تسريب سطحي أو خلاط مياه (Minor Leak / Faucet Fix)',
        urgency: isComplexPlumb ? 'High' : 'Medium',
        needsExpert: isComplexPlumb,
        confidence: hasImage ? 0.92 : 0.86,
        safetyAdvice:
            'أغلق محبس المياه العمومي الخاص بالشقة فوراً لتجنب غمر الأرضيات.',
        technicianBrief: isComplexPlumb
            ? 'تسريب مخفي أو كسر ماسورة يتطلب جهاز كشف تسريبات ومعدات لحام حراري.'
            : 'إصلاح تسريب مياه سطحي أو استبدال قطع غيار ووصلات تغذية.',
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
        issueSummary: isComplexElec
            ? 'عطل في لوحة التوزيع أو قفلة كهربائية (Circuit Breaker Failure)'
            : 'تصليح أو استبدال مقابس ومفاتيح إنارة (Switch / Socket Replacement)',
        urgency: isComplexElec ? 'High' : 'Medium',
        needsExpert: isComplexElec,
        confidence: 0.88,
        safetyAdvice:
            'لا تلمس أي أسلاك عارية وافصل الدائرة المعطلة من اللوحة الفرعية.',
        technicianBrief: isComplexElec
            ? 'فحص قواطع التيار والأحمال واكتشاف مكان القفلة عبر جهاز قياس الأمبير/الفولت.'
            : 'تغيير مفاتيح أو تركيب إضاءة منزلية قياسية.',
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
        issueSummary: 'عطل في الأجهزة المنزلية (Appliance Malfunction)',
        urgency: 'Medium',
        needsExpert: isComplexApp,
        confidence: 0.87,
        safetyAdvice:
            'افصل الجهاز المعطل عن مصدر الكهرباء تماماً حتى لا يتلف المحرك أو اللوحة الإلكترونية.',
        technicianBrief:
            'فحص الحساسات، لوحة التحكم، ودائرة تصريف المياه أو دورة التبريد.',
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
        issueSummary: 'أعمال نجارة وأبواب وأقفال (Door / Furniture Repair)',
        urgency: 'Low',
        needsExpert: false,
        confidence: 0.85,
        safetyAdvice:
            'تأكد من عدم ترك الباب مفتوحاً واستخدم القفل الاحتياطي إن وجد.',
        technicianBrief:
            'صيانة مفصلات أو استبدال كالون أو تسوية درف الأبواب والمطابخ.',
      );
    }

    return AiDiagnosisResult(
      serviceCategory: 'General',
      issueSummary: text.isNotEmpty
          ? text
          : 'طلب صيانة منزلية عامة (General Home Maintenance)',
      urgency: 'Medium',
      needsExpert: false,
      confidence: 0.80,
      safetyAdvice:
          'تم تسجيل الطلب، وسيقوم الفني بالفحص وتحديد الخطوات اللازمة.',
      technicianBrief: 'معاينة عامة للمشكلة وتحديد قطع الغيار المطلوبة.',
    );
  }


  List<TechnicianModel> rankTechnicians({
    required List<TechnicianModel> technicians,
    required AiDiagnosisResult diagnosis,
    double? userLat,
    double? userLng,
  }) {
    final targetCategory = diagnosis.serviceCategory.toLowerCase();

    final filtered = targetCategory == 'general'
        ? technicians
        : technicians
              .where((t) => t.specialty.toLowerCase() == targetCategory)
              .toList();

    final pool = filtered.isNotEmpty ? filtered : technicians;

    final list = pool.map((tech) {
      double score = 40.0;

      final matchSpecialty =
          tech.specialty.toLowerCase() == targetCategory ||
          targetCategory == 'general';
      if (matchSpecialty) {
        score += 30.0;
      }

      String expertReason;
      if (diagnosis.needsExpert) {
        if (tech.isExpert) {
          score += 15.0;
          expertReason = 'خبير معتمد (مناسب لهذه المشكلة)';
        } else {
          score -= 10.0;
          expertReason = 'فني عام (يفضل خبير متخصص)';
        }
      } else {
        score += 10.0;
        expertReason = 'مناسب لطبيعة هذا العطل';
      }

      final ratingScore = ((tech.rating - 3.5) / 1.5).clamp(0.0, 1.0) * 10.0;
      score += ratingScore;

      double dist = tech.distanceKm;
      if (userLat != null &&
          userLng != null &&
          tech.latitude != null &&
          tech.longitude != null) {
        dist = TechnicianModel.calculateDistanceKm(
          lat1: userLat,
          lon1: userLng,
          lat2: tech.latitude!,
          lon2: tech.longitude!,
        );
      }

      if (dist <= 2.0) {
        score += 10.0;
      } else if (dist <= 5.0) {
        score += 6.0;
      } else if (dist <= 10.0) {
        score += 2.0;
      }

      final finalPercentage = score.clamp(25.0, 99.0).round();
      final reason =
          '$expertReason · تقييم ${tech.rating.toStringAsFixed(1)} ★ · يبعد $dist كم';

      return tech.copyWith(
        distanceKm: dist,
        matchPercentage: finalPercentage,
        matchReason: reason,
      );
    }).toList();

    list.sort((a, b) => b.matchPercentage.compareTo(a.matchPercentage));
    return list;
  }
}
