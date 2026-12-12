import 'dart:async';
import 'dart:convert';

import 'package:firebase_ai/firebase_ai.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../config/ai_config.dart';
import '../l10n/app_strings.dart';
import '../models/ai_models.dart';
import '../models/technician_model.dart';
import 'ai_guard_and_heuristics.dart';

export '../models/ai_models.dart';

class FixlyAiService {
  FixlyAiService._();
  static final FixlyAiService instance = FixlyAiService._();

  static String get primaryModel => AiConfig.geminiModel;

  static String normalizeCategory(String raw) {
    return AiGuardAndHeuristics.normalizeCategory(raw);
  }

  static String mimeTypeForFileName(String fileName) {
    final extension = fileName.split('.').last.toLowerCase();
    switch (extension) {
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      case 'heic':
        return 'image/heic';
      case 'heif':
        return 'image/heif';
      default:
        return 'image/jpeg';
    }
  }

  /// بيبني الموديل بنفس الإعدادات للحالتين (رسالة واحدة أو محادثة).
  GenerativeModel _buildModel() {
    return FirebaseAI.googleAI().generativeModel(
      model: AiConfig.geminiModel,
      generationConfig: GenerationConfig(
        temperature: 0.2,
        responseMimeType: 'application/json',
      ),
      systemInstruction: Content.system(_systemPrompt()),
    );
  }

  /// بيفتح جلسة محادثة جديدة. الجلسة بتحتفظ بتاريخ الرسائل (نص وصور) عشان
  /// Gemini يفتكر اللي اتقال قبل كده. شاشة الشات بتعمل واحدة وتمررها لكل رسالة.
  ChatSession startDiagnosisChat() => _buildModel().startChat();

  /// لو [chat] اتبعت، الرسالة بتتبعت جوه المحادثة وبتفضل في تاريخها.
  /// من غيره، كل استدعاء مستقل (زي شاشة تحليل الصور).
  Future<AiDiagnosisResult> diagnoseProblem({
    required String description,
    Uint8List? imageBytes,
    String? mimeType,
    ChatSession? chat,
  }) async {
    final cleanText = description.trim();
    final hasImage = imageBytes != null && imageBytes.isNotEmpty;

    if (AiGuardAndHeuristics.isPromptInjectionOrOffTopic(cleanText)) {
      return AiGuardAndHeuristics.outOfScopeResult();
    }

    if (imageBytes != null && imageBytes.isEmpty) {
      return AiGuardAndHeuristics.analyzeWithHeuristics(
        cleanText,
        fallbackReason: S.t(
          'The selected image was empty. Please choose another photo.',
          'الصورة المختارة فارغة. يرجى اختيار صورة أخرى.',
        ),
      );
    }

    try {
      final parts = <Part>[
        TextPart(
          cleanText.isEmpty
              ? S.t(
                  'Inspect the attached photo and identify the visible home maintenance issue.',
                  'افحص الصورة المرفقة وحدد مشكلة الصيانة المنزلية الظاهرة.',
                )
              : cleanText,
        ),
      ];
      if (hasImage) {
        parts.add(InlineDataPart(_resolveMimeType(mimeType), imageBytes));
      }

      final message = Content.multi(parts);
      final response = chat != null
          ? await chat.sendMessage(message).timeout(const Duration(seconds: 45))
          : await _buildModel()
                .generateContent([message])
                .timeout(const Duration(seconds: 45));
      final responseText = response.text;
      if (responseText == null || responseText.trim().isEmpty) {
        throw const FormatException('AI returned an empty diagnosis.');
      }
      return _parseDiagnosis(responseText);
    } catch (error, stackTrace) {
      debugPrint('[FixlyAI] Firebase AI diagnosis failed: $error');
      debugPrintStack(stackTrace: stackTrace);

      final fallbackReason = _diagnosisFailureReason(error, hasImage: hasImage);
      return AiGuardAndHeuristics.analyzeWithHeuristics(
        cleanText,
        hasImage: hasImage,
        fallbackReason: fallbackReason,
      );
    }
  }

  String _diagnosisFailureReason(Object error, {required bool hasImage}) {
    final String reason;
    if (error is ServiceApiNotEnabled) {
      reason = S.t(
        'Firebase AI Logic is not enabled for this project. In Firebase Console, open AI Services > AI Logic, click Get started, and wait a few minutes before retrying.',
        'خدمة Firebase AI Logic غير مفعّلة لهذا المشروع. افتح Firebase Console ثم AI Services > AI Logic واضغط Get started وانتظر بضع دقائق قبل إعادة المحاولة.',
      );
    } else if (error is InvalidApiKey) {
      reason = S.t(
        'Firebase rejected this app’s API key. Check that the app is registered in the correct Firebase project and that its API key is valid.',
        'رفض Firebase مفتاح التطبيق. تحقق من تسجيل التطبيق في مشروع Firebase الصحيح وصلاحية مفتاح API.',
      );
    } else if (error is QuotaExceeded) {
      reason = S.t(
        'The Gemini quota for this Firebase project has been exceeded. Check the project’s AI Logic usage and try again later.',
        'تم تجاوز حصة Gemini لهذا المشروع. تحقق من استخدام AI Logic ثم أعد المحاولة لاحقاً.',
      );
    } else if (error is FirebaseAIException) {
      reason = error.message;
    } else if (error is FirebaseException) {
      reason = S.t(
        'Firebase request failed (${error.code}). Check Firebase AI Logic setup, App Check configuration, and your internet connection.',
        'فشل طلب Firebase (${error.code}). تحقق من إعداد Firebase AI Logic وApp Check واتصال الإنترنت.',
      );
    } else if (error is TimeoutException) {
      reason = S.t(
        'The Gemini request timed out. Check your internet connection and try again.',
        'انتهت مهلة طلب Gemini. تحقق من اتصال الإنترنت ثم أعد المحاولة.',
      );
    } else {
      reason = S.t(
        'The Gemini request failed (${error.runtimeType}). Check your internet connection and Firebase AI Logic setup.',
        'فشل طلب Gemini (${error.runtimeType}). تحقق من اتصال الإنترنت وإعداد Firebase AI Logic.',
      );
    }

    if (!hasImage) return reason;
    return '$reason ${S.t('This fallback cannot analyze image pixels.', 'التحليل الاحتياطي لا يستطيع فحص محتوى الصور.')}';
  }

  String _systemPrompt() {
    final language = S.isAr ? 'Arabic' : 'English';
    return '''
You are Fixly's home-maintenance triage assistant. Respond in $language.
Use the attached image as evidence when one is provided. If the user also
describes the issue, prioritize that description and use the image to clarify
it. You may receive earlier messages from the same conversation: use them as
context, and when the user answers your follow-up question, return an updated
diagnosis instead of repeating the question. Never claim to see details that are not visible, infer hidden damage, or
state a cause as certain when the image does not prove it. If the image is
unclear, unrelated to home maintenance, or insufficient to identify an issue,
say so and ask one concise follow-up question in issueSummary.

Return only one valid JSON object with exactly these fields:
{
  "serviceCategory": "Air Conditioning|Plumbing|Electrical|Appliances|Carpentry|Cleaning|Painting|General",
  "issueSummary": "A concise, evidence-based description or one follow-up question",
  "urgency": "High|Medium|Low",
  "needsExpert": false,
  "confidence": 0.0,
  "safetyAdvice": "One practical safety step, or empty string if none is needed",
  "technicianBrief": "Short factual note for a technician"
}
Set confidence between 0 and 1 based on evidence. Do not inflate confidence.
Use High urgency only for a visible or explicitly reported immediate hazard.
''';
  }

  AiDiagnosisResult _parseDiagnosis(String response) {
    final start = response.indexOf('{');
    final end = response.lastIndexOf('}');
    if (start < 0 || end <= start) {
      throw const FormatException('AI response was not a JSON object.');
    }
    final decoded = jsonDecode(response.substring(start, end + 1));
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('AI response JSON had an invalid shape.');
    }

    String readText(String key) {
      final value = decoded[key];
      if (value is! String || value.trim().isEmpty) {
        throw FormatException('AI response is missing "$key".');
      }
      return value.trim();
    }

    final category = normalizeCategory(readText('serviceCategory'));
    final rawUrgency = readText('urgency');
    final urgency = const {'High', 'Medium', 'Low'}.contains(rawUrgency)
        ? rawUrgency
        : 'Medium';
    final rawConfidence = decoded['confidence'];
    final confidence = rawConfidence is num
        ? rawConfidence.toDouble().clamp(0, 1).toDouble()
        : 0.5;

    return AiDiagnosisResult(
      serviceCategory: category,
      requiredSpecialty: category,
      issueSummary: readText('issueSummary'),
      urgency: urgency,
      needsExpert: decoded['needsExpert'] == true,
      confidence: confidence,
      safetyAdvice: (decoded['safetyAdvice'] as String? ?? '').trim(),
      technicianBrief: (decoded['technicianBrief'] as String? ?? '').trim(),
      source: AiResultSource.gemini,
    );
  }

  String _resolveMimeType(String? mimeType) {
    final normalized = mimeType?.trim().toLowerCase();
    const supported = {
      'image/jpeg',
      'image/png',
      'image/webp',
      'image/heic',
      'image/heif',
    };
    if (normalized != null && supported.contains(normalized)) {
      return normalized;
    }
    if (normalized == null || normalized.isEmpty) return 'image/jpeg';
    throw FormatException('Unsupported image type: $normalized');
  }

  static AiDiagnosisResult analyzeWithHeuristics(
    String text, {
    bool hasImage = false,
    String? fallbackReason,
  }) {
    return AiGuardAndHeuristics.analyzeWithHeuristics(
      text,
      hasImage: hasImage,
      fallbackReason: fallbackReason,
    );
  }

  List<TechnicianModel> rankTechnicians({
    required List<TechnicianModel> technicians,
    required AiDiagnosisResult diagnosis,
    double? userLat,
    double? userLng,
  }) {
    final targetCategory = normalizeCategory(diagnosis.serviceCategory);
    final filtered = targetCategory == 'General'
        ? technicians
        : technicians
              .where(
                (tech) => normalizeCategory(tech.specialty) == targetCategory,
              )
              .toList();
    final pool = filtered.isNotEmpty ? filtered : technicians;

    final ranked = pool.map((tech) {
      var score = 40.0;
      final matchesSpecialty =
          normalizeCategory(tech.specialty) == targetCategory ||
          targetCategory == 'General';
      if (matchesSpecialty) score += 30;

      String expertReason;
      if (diagnosis.needsExpert) {
        if (tech.isExpert) {
          score += 15;
          expertReason = 'خبير معتمد (مناسب لهذه المشكلة)';
        } else {
          score -= 10;
          expertReason = 'فني عام (يفضل خبير متخصص)';
        }
      } else {
        score += 10;
        expertReason = 'مناسب لطبيعة هذا العطل';
      }

      score += ((tech.rating - 3.5) / 1.5).clamp(0.0, 1.0) * 10;
      var distance = tech.distanceKm;
      if (userLat != null &&
          userLng != null &&
          tech.latitude != null &&
          tech.longitude != null) {
        distance = TechnicianModel.calculateDistanceKm(
          lat1: userLat,
          lon1: userLng,
          lat2: tech.latitude!,
          lon2: tech.longitude!,
        );
      }
      if (distance <= 2) {
        score += 10;
      } else if (distance <= 5) {
        score += 6;
      } else if (distance <= 10) {
        score += 2;
      }

      return tech.copyWith(
        distanceKm: distance,
        matchPercentage: score.clamp(25.0, 99.0).round(),
        matchReason:
            '$expertReason · تقييم ${tech.rating.toStringAsFixed(1)} ★ · يبعد $distance كم',
      );
    }).toList()..sort((a, b) => b.matchPercentage.compareTo(a.matchPercentage));
    return ranked;
  }

  TechnicianMatchOutcome matchTechnicians({
    required List<TechnicianModel> technicians,
    required AiDiagnosisResult diagnosis,
    String? preferredArea,
  }) {
    final ranked = rankTechnicians(
      technicians: technicians,
      diagnosis: diagnosis,
    );
    final best = ranked.isEmpty ? null : ranked.first;
    return TechnicianMatchOutcome(
      bestMatch: best,
      bestMatchExplanation: best == null
          ? 'لا يوجد فني مناسب حالياً'
          : best.matchReason,
      allSuitable: ranked,
    );
  }
}
