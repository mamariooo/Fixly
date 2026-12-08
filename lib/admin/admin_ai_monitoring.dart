import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../core/database/firestore_paths.dart';
import 'admin_home.dart';
import 'admin_theme.dart';
import 'admin_widgets.dart';

/// Admin -> AI Monitoring backed by real Firestore `interactions` logs.
class AdminAiMonitoringPage extends StatelessWidget {
  final VoidCallback? onOpenMenu;

  const AdminAiMonitoringPage({super.key, this.onOpenMenu});

  Widget _gaugeCard({
    required double fraction,
    required Color color,
    required String value,
    required String title,
    required String delta,
  }) {
    return AdminCard(
      child: Row(
        children: [
          RingGauge(fraction: fraction.clamp(0.0, 1.0), color: color, label: value),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: aText(13, color: A.grey)),
                const SizedBox(height: 2),
                Text(
                  delta,
                  style: aText(12, weight: FontWeight.w800, color: A.greenText),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final narrow = MediaQuery.of(context).size.width < 600;
    final pad = narrow ? 16.0 : 32.0;

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection(FirestorePaths.interactions)
          .snapshots(),
      builder: (context, snap) {
        final docs = snap.data?.docs ?? const [];
        final total = docs.length;

        int geminiCount = 0;
        int fallbackCount = 0;
        int scopeGuardCount = 0;
        int imageCount = 0;
        int highUrgencyCount = 0;
        double confSum = 0;
        int confCount = 0;
        final Map<String, int> categoryCounts = {};

        for (final doc in docs) {
          final data = doc.data() as Map<String, dynamic>? ?? {};
          final source = (data['source'] ?? '').toString();
          if (source == 'gemini') geminiCount++;
          if (source == 'localFallback') fallbackCount++;
          if (source == 'scopeGuard' || data['isOutOfScope'] == true) {
            scopeGuardCount++;
          }
          if (data['hadImage'] == true) imageCount++;
          if (data['urgency'] == 'High') highUrgencyCount++;

          if (data['isOutOfScope'] != true) {
            final c = (data['confidence'] as num?)?.toDouble();
            if (c != null) {
              confSum += c;
              confCount++;
            }
            final cat = (data['serviceCategory'] ?? 'General').toString();
            categoryCounts[cat] = (categoryCounts[cat] ?? 0) + 1;
          }
        }

        final avgConf = confCount > 0 ? (confSum / confCount) : 0.0;
        final geminiRate = total > 0 ? geminiCount / total : 0.0;
        final imageRate = total > 0 ? imageCount / total : 0.0;

        final catEntries = categoryCounts.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value));

        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(pad, 28, pad, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AdminPageHeader(
                title: tr('AI Monitoring', 'مراقبة الذكاء الاصطناعي'),
                subtitle: tr(
                  'Live telemetry from Fixly AI diagnoses and scope guard',
                  'إحصائيات حية لتشخيصات Fixly AI وحماية النطاق',
                ),
                onOpenMenu: onOpenMenu,
                actions: [
                  AdminBadge(
                    total > 0
                        ? '$total ${tr('logged runs', 'عملية مسجلة')}'
                        : tr('No runs logged yet', 'لا توجد عمليات مسجلة بعد'),
                    tone: total > 0 ? BadgeTone.green : BadgeTone.amber,
                    height: 32,
                    fontSize: 13,
                  ),
                ],
              ),
              const SizedBox(height: 20),
              AutoFitGrid(
                minItemWidth: 220,
                children: [
                  _gaugeCard(
                    fraction: geminiRate,
                    color: A.blue,
                    value: '${(geminiRate * 100).round()}%',
                    title: tr('Gemini API Share', 'نسبة استخدام Gemini'),
                    delta: '$geminiCount Gemini / $fallbackCount Fallback',
                  ),
                  _gaugeCard(
                    fraction: avgConf,
                    color: A.navy,
                    value: '${(avgConf * 100).round()}%',
                    title: tr('Average Confidence', 'متوسط دقة التشخيص'),
                    delta: '$confCount ${tr('diagnoses', 'تشخيص')}',
                  ),
                  _gaugeCard(
                    fraction: imageRate,
                    color: A.cyan,
                    value: '$imageCount',
                    title: tr('Image Analyses', 'تحليل الصور'),
                    delta: '${(imageRate * 100).round()}% ${tr('with photo', 'بصورة')}',
                  ),
                  _gaugeCard(
                    fraction: total > 0 ? highUrgencyCount / total : 0,
                    color: A.red,
                    value: '$highUrgencyCount',
                    title: tr('High Urgency / Safety', 'حالات طوارئ عالية'),
                    delta: '$scopeGuardCount ${tr('off-topic blocked', 'خارج النطاق مرفوض')}',
                  ),
                ],
              ),
              const SizedBox(height: 20),
              AdminCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    CardTitle(
                      tr('Diagnoses by Service Category', 'التشخيصات حسب التخصص'),
                      caption: '$confCount ${tr('total', 'إجمالي')}',
                    ),
                    if (catEntries.isEmpty)
                      Text(
                        tr(
                          'No AI diagnosis interactions logged yet.',
                          'لا توجد تفاعلات ذكاء اصطناعي مسجلة بعد.',
                        ),
                        style: aText(13, color: A.grey),
                      )
                    else
                      for (final e in catEntries)
                        HBarRow(
                          label: e.key,
                          labelWidth: 130,
                          fraction: confCount > 0 ? e.value / confCount : 0,
                          value: '${e.value}',
                        ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
