import 'dart:typed_data';

import 'package:fixly/core/models/ai_models.dart';

import '../core/models/technician_model.dart';

enum AiChatRole { user, ai, summary, techRecommendation, success }

class PendingAiPhoto {
  final String fileName;
  final Uint8List bytes;
  final String mimeType;

  const PendingAiPhoto({
    required this.fileName,
    required this.bytes,
    required this.mimeType,
  });
}

class AiChatMessage {
  final AiChatRole role;
  final String? text;
  final List<String> options;

  final String? service;
  final String? urgency;
  final String? issue;
  final bool needsExpert;
  final double? confidence;
  final String? safetyAdvice;
  final String? technicianBrief;
  final AiResultSource? source;
  final String? fallbackReason;

  final Uint8List? photoBytes;

  final TechnicianModel? bestMatch;
  final String? bestMatchExplanation;
  final List<TechnicianModel>? recommendedTechnicians;
  final TechnicianModel? selectedTech;

  const AiChatMessage.user(this.text, {this.photoBytes})
    : role = AiChatRole.user,
      options = const [],
      service = null,
      urgency = null,
      issue = null,
      needsExpert = false,
      confidence = null,
      safetyAdvice = null,
      technicianBrief = null,
      source = null,
      fallbackReason = null,
      bestMatch = null,
      bestMatchExplanation = null,
      recommendedTechnicians = null,
      selectedTech = null;

  const AiChatMessage.ai(this.text, {this.options = const []})
    : role = AiChatRole.ai,
      service = null,
      urgency = null,
      issue = null,
      needsExpert = false,
      confidence = null,
      safetyAdvice = null,
      technicianBrief = null,
      source = null,
      fallbackReason = null,
      photoBytes = null,
      bestMatch = null,
      bestMatchExplanation = null,
      recommendedTechnicians = null,
      selectedTech = null;

  const AiChatMessage.summary({
    required this.service,
    required this.urgency,
    required this.issue,
    required this.needsExpert,
    required this.confidence,
    required this.safetyAdvice,
    required this.technicianBrief,
    required this.source,
    this.fallbackReason,
  }) : role = AiChatRole.summary,
       text = null,
       options = const [],
       photoBytes = null,
       bestMatch = null,
       bestMatchExplanation = null,
       recommendedTechnicians = null,
       selectedTech = null;

  const AiChatMessage.recommendation(
    this.recommendedTechnicians, {
    this.bestMatch,
    this.bestMatchExplanation,
    this.service,
    this.issue,
    this.urgency,
    this.needsExpert = false,
    this.technicianBrief,
  }) : role = AiChatRole.techRecommendation,
       text = null,
       options = const [],
       confidence = null,
       safetyAdvice = null,
       source = null,
       fallbackReason = null,
       photoBytes = null,
       selectedTech = null;

  const AiChatMessage.success(this.text, {this.selectedTech})
    : role = AiChatRole.success,
      options = const [],
      service = null,
      urgency = null,
      issue = null,
      needsExpert = false,
      confidence = null,
      safetyAdvice = null,
      technicianBrief = null,
      source = null,
      fallbackReason = null,
      photoBytes = null,
      bestMatch = null,
      bestMatchExplanation = null,
      recommendedTechnicians = null;
}
