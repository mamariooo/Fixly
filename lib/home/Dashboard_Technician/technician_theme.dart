import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/l10n/app_strings.dart';

const Color kNavy = Color(0xFF1C3358);
const Color kGrey = Color(0xFF8492A6);
const Color kBg = Color(0xFFF5F7FB);
const Color kBorder = Color(0xFFE5EAF1);
const Color kBlue = Color(0xFF1B4FA8);

TextStyle techTextStyle(double size, FontWeight weight, Color color) {
  final font = S.isAr ? GoogleFonts.cairo : GoogleFonts.manrope;
  return font(fontSize: size, fontWeight: weight, color: color);
}

Widget buildTechStatCard(String label, String value) {
  return Expanded(
    child: Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: kBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: techTextStyle(12, FontWeight.w500, kGrey)),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: Text(
              value,
              style: techTextStyle(20, FontWeight.w800, kNavy),
            ),
          ),
        ],
      ),
    ),
  );
}

Widget buildTechChip(String text, Color bg, Color fg) {
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
    decoration: BoxDecoration(
      color: bg,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(text, style: techTextStyle(13, FontWeight.w700, fg)),
  );
}

Widget buildTechInfoItem(String label, String value) {
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: techTextStyle(12, FontWeight.w600, kGrey)),
      Text(value, style: techTextStyle(15, FontWeight.w700, kNavy)),
    ],
  );
}

(Color, Color, String) getUrgencyStyle(String urgency) {
  switch (urgency) {
    case 'High':
      return (
        const Color(0xFFFDE2E1),
        const Color(0xFFB42318),
        S.t('High', 'عالية'),
      );
    case 'Low':
      return (
        const Color(0xFFDDF3E6),
        const Color(0xFF14733A),
        S.t('Low', 'منخفضة'),
      );
    default:
      return (
        const Color(0xFFFDEBC8),
        const Color(0xFF8A5300),
        S.t('Medium', 'متوسطة'),
      );
  }
}
