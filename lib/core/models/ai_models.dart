import '../models/technician_model.dart';

enum AiResultSource { gemini, localFallback, scopeGuard }

class AiDiagnosisResult {
  final String serviceCategory;
  final String requiredSpecialty;
  final String issueSummary;
  final String urgency;
  final bool needsExpert;
  final double confidence;
  final String safetyAdvice;
  final String technicianBrief;
  final AiResultSource source;
  final String? fallbackReason;
  final bool imageAnalysisUnavailable;
  final bool isOutOfScope;
  final String? outOfScopeMessage;

  const AiDiagnosisResult({
    required this.serviceCategory,
    this.requiredSpecialty = '',
    required this.issueSummary,
    required this.urgency,
    required this.needsExpert,
    required this.confidence,
    required this.safetyAdvice,
    required this.technicianBrief,
    this.source = AiResultSource.localFallback,
    this.fallbackReason,
    this.imageAnalysisUnavailable = false,
    this.isOutOfScope = false,
    this.outOfScopeMessage,
  });

  bool get isFromGemini => source == AiResultSource.gemini;
}

class TechnicianMatchOutcome {
  final TechnicianModel? bestMatch;
  final String bestMatchExplanation;
  final List<TechnicianModel> allSuitable;

  const TechnicianMatchOutcome({
    required this.bestMatch,
    required this.bestMatchExplanation,
    required this.allSuitable,
  });
}
