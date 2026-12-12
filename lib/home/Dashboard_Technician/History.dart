import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/services/booking_store.dart';
import '../../core/theme/app_colors.dart';

TextStyle _text(double size, FontWeight weight, Color color) {
  final font = S.isAr ? GoogleFonts.cairo : GoogleFonts.manrope;
  return font(fontSize: size, fontWeight: weight, color: color);
}

class JobsTab extends StatelessWidget {
  const JobsTab({super.key});

  Widget jobCard(String title, String subtitle, String price) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: kBorder),
      ),
      child: Row(
        children: [
          // الأيقونة (على اليمين)
          Container(
            width: 66,
            height: 66,
            decoration: BoxDecoration(
              color: const Color(0xFFDCE9FF),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(Icons.hardware, color: kBlue, size: 26),
          ),
          const SizedBox(width: 14),

          // العنوان والتفاصيل
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: _text(17, FontWeight.w800, kNavy)),
                Text(subtitle, style: _text(14, FontWeight.w500, kGrey)),
              ],
            ),
          ),
          const SizedBox(width: 10),

          // السعر والحالة (على الشمال)
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('$price ${S.egp}', style: _text(15, FontWeight.w800, kNavy)),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFDDF3E6),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  S.t('Completed', 'مكتملة'),
                  style: _text(13, FontWeight.w800, const Color(0xFF14733A)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static const List<String> _monthsAr = [
    'يناير',
    'فبراير',
    'مارس',
    'أبريل',
    'مايو',
    'يونيو',
    'يوليو',
    'أغسطس',
    'سبتمبر',
    'أكتوبر',
    'نوفمبر',
    'ديسمبر',
  ];

  static const List<String> _monthsEn = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  String _date(DateTime d) =>
      '${d.day} ${(S.isAr ? _monthsAr : _monthsEn)[d.month - 1]}';

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: S.isAr ? TextDirection.rtl : TextDirection.ltr,
      child: SafeArea(
        child: ListenableBuilder(
          listenable: BookingStore.instance,
          builder: (context, _) {
            final jobs = BookingStore.instance.completedJobs.reversed.toList();

            return ListView(
              padding: const EdgeInsets.all(24),
              children: [
                Text(
                  S.t('Job history', 'سجل الشغل'),
                  style: _text(24, FontWeight.w800, kNavy),
                ),
                const SizedBox(height: 16),
                if (jobs.isEmpty)
                  Text(
                    S.t('No completed jobs yet.', 'مفيش شغل مكتمل لسه.'),
                    style: _text(15, FontWeight.w500, kGrey),
                  )
                else
                  for (final b in jobs)
                    jobCard(
                      b.issue,
                      '${S.categoryLabel(b.service)} · ${_date(b.createdAt)}',
                      '${b.price ?? 0}',
                    ),
              ],
            );
          },
        ),
      ),
    );
  }
}
