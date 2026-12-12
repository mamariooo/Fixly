import 'package:flutter/material.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/services/booking_store.dart';
import '../technician_theme.dart';

class TechnicianStatsRow extends StatelessWidget {
  const TechnicianStatsRow({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: BookingStore.instance,
      builder: (context, _) {
        final done = BookingStore.instance.completedJobs;
        final earnings = done.fold<int>(0, (acc, b) => acc + (b.price ?? 0));
        final rated = done.where((b) => b.rating != null).toList();
        final avg = rated.isEmpty
            ? '4.9'
            : (rated.fold<int>(0, (acc, b) => acc + b.rating!) / rated.length)
                  .toStringAsFixed(1);

        return Row(
          children: [
            buildTechStatCard(
              S.t('Completed jobs', 'شغل مكتمل'),
              '${done.length}',
            ),
            const SizedBox(width: 8),
            buildTechStatCard(S.t('Earnings', 'الأرباح'), '$earnings ${S.egp}'),
            const SizedBox(width: 8),
            buildTechStatCard(S.t('Rating', 'التقييم'), avg),
          ],
        );
      },
    );
  }
}
