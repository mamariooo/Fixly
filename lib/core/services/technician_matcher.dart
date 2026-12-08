import '../l10n/app_strings.dart';
import '../models/technician_model.dart';
import 'ai_guard_and_heuristics.dart';
import 'ai_models.dart';

class TechnicianMatcher {
  TechnicianMatcher._();

  static TechnicianMatchOutcome match({
    required List<TechnicianModel> technicians,
    required AiDiagnosisResult diagnosis,
    String? preferredArea,
    double? userLat,
    double? userLng,
  }) {
    final targetSpec = AiGuardAndHeuristics.normalizeCategory(
      diagnosis.requiredSpecialty,
    );
    final available = technicians.where((t) => t.isAvailable).toList();

    final matchingSpecialty = targetSpec == 'General'
        ? available
        : available
              .where(
                (t) =>
                    AiGuardAndHeuristics.normalizeCategory(t.specialty) ==
                    targetSpec,
              )
              .toList();

    if (matchingSpecialty.isEmpty) {
      return const TechnicianMatchOutcome(
        bestMatch: null,
        bestMatchExplanation: '',
        allSuitable: [],
      );
    }

    final cleanArea = (preferredArea ?? '').trim().toLowerCase();

    final ranked = matchingSpecialty.map((tech) {
      double score = 45.0;

      bool areaMatched = false;
      if (cleanArea.isNotEmpty) {
        final techArea = tech.area.toLowerCase();
        final tokens = cleanArea
            .split(RegExp(r'[\s,،]+'))
            .where((w) => w.length >= 3);
        areaMatched =
            techArea.contains(cleanArea) || tokens.any(techArea.contains);
        if (areaMatched) score += 12.0;
      }

      if (diagnosis.needsExpert) {
        score += tech.isExpert ? 18.0 : -8.0;
      } else {
        score += tech.isExpert ? 8.0 : 5.0;
      }

      if (tech.ratingCount > 0 && tech.rating > 0) {
        final ratingFactor = ((tech.rating - 3.0) / 2.0).clamp(0.0, 1.0);
        score += ratingFactor * 15.0;
        if (tech.ratingCount >= 50) score += 3.0;
      } else {
        score += 4.0;
      }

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

      final pct = score.clamp(35.0, 99.0).round();

      final reasonsAr = <String>[
        'تخصص مطابق (${S.categoryLabel(tech.specialty)})',
        if (diagnosis.needsExpert && tech.isExpert)
          'خبير معتمد مناسب للحالة'
        else if (tech.isExpert)
          'خبير معتمد',
        if (areaMatched) 'يخدم منطقتك (${tech.area})' else tech.area,
        if (tech.ratingCount > 0)
          'تقييم ${tech.rating.toStringAsFixed(1)} ★ (${tech.ratingCount})'
        else
          'فني معتمد حديث الانضمام',
      ];
      final reasonsEn = <String>[
        'Matches ${tech.specialty}',
        if (diagnosis.needsExpert && tech.isExpert)
          'Certified Expert for this issue'
        else if (tech.isExpert)
          'Certified Expert',
        if (areaMatched) 'Serves your area (${tech.area})' else tech.area,
        if (tech.ratingCount > 0)
          '${tech.rating.toStringAsFixed(1)} ★ (${tech.ratingCount} reviews)'
        else
          'Newly verified technician',
      ];

      return tech.copyWith(
        distanceKm: dist,
        matchPercentage: pct,
        matchReason: S.isAr ? reasonsAr.join(' · ') : reasonsEn.join(' · '),
      );
    }).toList();

    ranked.sort((a, b) {
      final byScore = b.matchPercentage.compareTo(a.matchPercentage);
      return byScore != 0 ? byScore : b.rating.compareTo(a.rating);
    });

    final best = ranked.first;
    final explanation = S.isAr
        ? 'تم ترشيح ${best.name} كأفضل خيار بنسبة توافق ${best.matchPercentage}% لأن: ${best.matchReason}.'
        : '${best.name} is the top match (${best.matchPercentage}% score) because: ${best.matchReason}.';

    return TechnicianMatchOutcome(
      bestMatch: best,
      bestMatchExplanation: explanation,
      allSuitable: ranked,
    );
  }
}
