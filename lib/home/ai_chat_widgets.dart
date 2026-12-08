import 'dart:typed_data';

import 'package:fixly/core/services/ai_models.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/models/technician_model.dart';

import '../../core/theme/app_colors.dart';
import 'ai_chat_models.dart';

const Color kAiCyan = Color(0xFF14B8D6);
const Color kAiRoundBtnBg = Color(0xFFEEF2F8);
const Color kAiTrackBg = Color(0xFFE6EAF2);

TextStyle aiChatFont(
  double size, {
  FontWeight weight = FontWeight.w500,
  Color color = kNavy,
  double? height,
  double? letterSpacing,
}) {
  return GoogleFonts.getFont(
    S.isAr ? 'Cairo' : 'Manrope',
    fontSize: size,
    fontWeight: weight,
    color: color,
    height: height,
    letterSpacing: letterSpacing,
  );
}

class AiChatHeader extends StatelessWidget {
  const AiChatHeader({super.key, required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 20, 12),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: kBorder, width: 0.8)),
      ),
      child: Row(
        children: [
          InkWell(
            onTap: onBack,
            borderRadius: BorderRadius.circular(16),
            child: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: kBorder.withValues(alpha: 0.6)),
              ),
              child: const Icon(Icons.arrow_back, color: kNavy, size: 24),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: kNavy,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.auto_awesome,
                    color: kAiCyan,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        S.k('ai_assistant'),
                        style: aiChatFont(17, weight: FontWeight.w800),
                      ),
                      Text(
                        S.k('ai_assistant_sub'),
                        style: aiChatFont(12, color: kGrey),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class AiUserBubble extends StatelessWidget {
  const AiUserBubble({super.key, required this.text, this.bytes});

  final String text;
  final Uint8List? bytes;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: AlignmentDirectional.centerEnd,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.8,
        ),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          decoration: const BoxDecoration(
            color: kNavy,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(20),
              topRight: Radius.circular(20),
              bottomLeft: Radius.circular(20),
              bottomRight: Radius.circular(4),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (bytes != null && bytes!.isNotEmpty) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.memory(
                    bytes!,
                    height: 160,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Container(
                      height: 80,
                      alignment: Alignment.center,
                      color: Colors.white12,
                      child: Text(
                        S.t(
                          'Image preview unavailable',
                          'تعذر عرض معاينة الصورة',
                        ),
                        style: aiChatFont(12, color: Colors.white70),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
              ],
              Text(
                text,
                style: aiChatFont(15, height: 1.4, color: Colors.white),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class AiBotBubble extends StatelessWidget {
  const AiBotBubble({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: kBorder.withValues(alpha: 0.7)),
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
          bottomRight: Radius.circular(20),
          bottomLeft: Radius.circular(4),
        ),
      ),
      child: Text(text, style: aiChatFont(15, height: 1.4)),
    );
  }
}

class AiSummaryCard extends StatelessWidget {
  const AiSummaryCard({super.key, required this.message});

  final AiChatMessage message;

  @override
  Widget build(BuildContext context) {
    final percent = ((message.confidence ?? 0.9) * 100).round();
    final isGemini = message.source == AiResultSource.gemini;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: kAiCyan, width: 1.2),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            color: kNavy,
            child: Row(
              children: [
                const Icon(Icons.psychology, color: kAiCyan, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    S.k('ai_diagnosis'),
                    style: aiChatFont(
                      13,
                      weight: FontWeight.w800,
                      letterSpacing: 0.8,
                      color: kAiCyan,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: isGemini
                        ? const Color(0xFF1F9D63)
                        : const Color(0xFFF59E0B),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    isGemini
                        ? 'Gemini AI'
                        : S.t('Offline Fallback', 'احتياطي محلي'),
                    style: aiChatFont(
                      10,
                      weight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (!isGemini && message.fallbackReason != null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              color: const Color(0xFFFEF0C7),
              child: Text(
                message.fallbackReason!,
                style: aiChatFont(
                  11,
                  weight: FontWeight.w600,
                  color: const Color(0xFF7A2E0E),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            S.k('detected_service'),
                            style: aiChatFont(
                              11,
                              weight: FontWeight.w800,
                              color: kGrey,
                            ),
                          ),
                          Text(
                            S.categoryLabel(message.service ?? 'General'),
                            style: aiChatFont(17, weight: FontWeight.w800),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: message.needsExpert
                            ? const Color(0xFFFFF3D6)
                            : const Color(0xFFDDF3E6),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        message.needsExpert
                            ? S.k('needs_expert')
                            : S.k('general_tech'),
                        style: aiChatFont(
                          12,
                          weight: FontWeight.w800,
                          color: message.needsExpert
                              ? const Color(0xFF8A5300)
                              : const Color(0xFF14733A),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  S.k('possible_issue'),
                  style: aiChatFont(11, weight: FontWeight.w800, color: kGrey),
                ),
                const SizedBox(height: 2),
                Text(
                  message.issue ?? '',
                  style: aiChatFont(15, weight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      S.k('ai_confidence'),
                      style: aiChatFont(
                        11,
                        weight: FontWeight.w800,
                        color: kGrey,
                      ),
                    ),
                    Text(
                      '$percent%',
                      style: aiChatFont(13, weight: FontWeight.w800),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: message.confidence ?? 0.9,
                    minHeight: 6,
                    color: kAiCyan,
                    backgroundColor: kAiTrackBg,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class AiRecommendationCard extends StatelessWidget {
  const AiRecommendationCard({
    super.key,
    required this.message,
    required this.requestedTechIds,
    required this.isCreatingBooking,
    required this.onSendRequest,
    required this.onOpenNearby,
  });

  final AiChatMessage message;
  final Set<String> requestedTechIds;
  final bool isCreatingBooking;
  final void Function(TechnicianModel tech, AiChatMessage m) onSendRequest;
  final VoidCallback onOpenNearby;

  Widget _techTile(
    BuildContext context,
    TechnicianModel tech,
    AiChatMessage m, {
    bool isBestMatch = false,
  }) {
    final isRequested = requestedTechIds.contains(tech.id);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isBestMatch
              ? const Color(0xFF1D5FD8)
              : (tech.isExpert
                    ? const Color(0xFFE5A93C).withValues(alpha: 0.5)
                    : kBorder),
          width: isBestMatch ? 1.6 : 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isBestMatch) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFDCE9FF),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '★ ${S.k('best_match')}',
                style: aiChatFont(
                  11,
                  weight: FontWeight.w800,
                  color: const Color(0xFF1B4FA8),
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],
          Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: const Color(0xFFDCE9FF),
                backgroundImage:
                    tech.photoUrl != null && tech.photoUrl!.startsWith('http')
                    ? NetworkImage(tech.photoUrl!)
                    : null,
                child:
                    tech.photoUrl == null || !tech.photoUrl!.startsWith('http')
                    ? Text(
                        tech.name
                            .split(' ')
                            .map((p) => p.isNotEmpty ? p[0] : '')
                            .take(2)
                            .join(),
                        style: aiChatFont(16, weight: FontWeight.w800),
                      )
                    : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            tech.name,
                            style: aiChatFont(16, weight: FontWeight.w800),
                          ),
                        ),
                        if (tech.isExpert) ...[
                          const SizedBox(width: 4),
                          const Icon(
                            Icons.workspace_premium,
                            color: Color(0xFFE5A93C),
                            size: 18,
                          ),
                        ],
                      ],
                    ),
                    Text(
                      '${S.categoryLabel(tech.specialty)} · ${tech.area}',
                      style: aiChatFont(13, color: kGrey),
                    ),
                    Row(
                      children: [
                        const Icon(
                          Icons.star,
                          color: Color(0xFFF5B301),
                          size: 15,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          tech.ratingCount > 0
                              ? '${tech.rating.toStringAsFixed(1)} (${tech.ratingCount})'
                              : S.t('New', 'جديد'),
                          style: aiChatFont(13, weight: FontWeight.w800),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          '${tech.distanceKm} ${S.k('km')}',
                          style: aiChatFont(12, color: kGrey),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFEEF6FF),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '${tech.matchPercentage}%',
                  style: aiChatFont(
                    13,
                    weight: FontWeight.w800,
                    color: const Color(0xFF1B4FA8),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: isBestMatch
                  ? const Color(0xFFF0F6FF)
                  : const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              isBestMatch &&
                      m.bestMatchExplanation != null &&
                      m.bestMatchExplanation!.isNotEmpty
                  ? m.bestMatchExplanation!
                  : tech.matchReason,
              style: aiChatFont(
                12,
                weight: FontWeight.w600,
                color: const Color(0xFF1C3358),
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            height: 44,
            child: ElevatedButton(
              onPressed: isRequested || isCreatingBooking
                  ? null
                  : () => onSendRequest(tech, m),
              style: ElevatedButton.styleFrom(
                backgroundColor: isRequested ? const Color(0xFF1F9D63) : kNavy,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: isCreatingBooking
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(
                      isRequested
                          ? S.k('sent_check')
                          : S.t(
                              'Send Request to ${tech.name.split(' ').first}',
                              'إرسال الطلب لـ ${tech.name.split(' ').first}',
                            ),
                      style: aiChatFont(
                        14,
                        weight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final techs = message.recommendedTechnicians ?? const [];

    if (techs.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF8EB),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFFDEBC8)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.search_off, color: Color(0xFF8A5300)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    S.t(
                      'No Matching Technician Found',
                      'لم يتم العثور على فني متاح',
                    ),
                    style: aiChatFont(
                      15,
                      weight: FontWeight.w800,
                      color: const Color(0xFF8A5300),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              S.k('no_suitable_techs'),
              style: aiChatFont(13, color: kNavy, height: 1.4),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: onOpenNearby,
                child: Text(S.k('adjust_search')),
              ),
            ),
          ],
        ),
      );
    }

    final best = message.bestMatch ?? techs.first;
    final others = techs.where((t) => t.id != best.id).toList();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF9FBFE),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFCCE2FF)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.recommend, color: Color(0xFF1D5FD8), size: 22),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  S.k('all_suitable_techs'),
                  style: aiChatFont(15, weight: FontWeight.w800),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _techTile(context, best, message, isBestMatch: true),
          ...others.map((tech) => _techTile(context, tech, message)),
        ],
      ),
    );
  }
}

class AiBookingSuccessCard extends StatelessWidget {
  const AiBookingSuccessCard({
    super.key,
    required this.text,
    required this.onTrackBookings,
  });

  final String text;
  final VoidCallback onTrackBookings;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFE9F9F0),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFB5E8C9)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.check_circle,
                color: Color(0xFF1F9D63),
                size: 24,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  S.t('Request Sent Successfully', 'تم إرسال طلبك بنجاح'),
                  style: aiChatFont(
                    16,
                    weight: FontWeight.w800,
                    color: const Color(0xFF14733A),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            text,
            style: aiChatFont(14, height: 1.4, color: const Color(0xFF1C3358)),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 44,
            child: OutlinedButton(
              onPressed: onTrackBookings,
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: Color(0xFF1F9D63)),
                foregroundColor: const Color(0xFF14733A),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                S.t('Track in Bookings Tab', 'متابعة الطلب في الحجوزات'),
                style: aiChatFont(
                  14,
                  weight: FontWeight.w800,
                  color: const Color(0xFF14733A),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class AiChatInputBar extends StatelessWidget {
  const AiChatInputBar({
    super.key,
    required this.controller,
    required this.pendingPhoto,
    required this.isSending,
    required this.onPickPhoto,
    required this.onClearPhoto,
    required this.onSend,
  });

  final TextEditingController controller;
  final PendingAiPhoto? pendingPhoto;
  final bool isSending;
  final VoidCallback onPickPhoto;
  final VoidCallback onClearPhoto;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: kBorder, width: 0.8)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (pendingPhoto != null) ...[
              Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFFF6F8FC),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: kBorder),
                ),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.memory(
                        pendingPhoto!.bytes,
                        width: 48,
                        height: 48,
                        fit: BoxFit.cover,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        pendingPhoto!.fileName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: aiChatFont(13, weight: FontWeight.w700),
                      ),
                    ),
                    IconButton(
                      onPressed: isSending ? null : onClearPhoto,
                      icon: const Icon(Icons.close, size: 20, color: kGrey),
                    ),
                  ],
                ),
              ),
            ],
            Row(
              children: [
                InkWell(
                  onTap: isSending ? null : onPickPhoto,
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: kAiRoundBtnBg,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.camera_alt_outlined,
                      color: kNavy,
                      size: 22,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF6F8FC),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: kBorder),
                    ),
                    child: TextField(
                      controller: controller,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => onSend(),
                      style: aiChatFont(15),
                      decoration: InputDecoration(
                        border: InputBorder.none,
                        hintText: S.k('describe_problem_hint'),
                        hintStyle: aiChatFont(14, color: kGrey),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                InkWell(
                  onTap: isSending ? null : onSend,
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: kNavy,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.send_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
