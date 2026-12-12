import 'package:flutter/material.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/services/notification_store.dart';
import '../../../main.dart' show changeLanguage;
import '../../home.dart';
import '../../notification_screen.dart';
import '../technician_theme.dart';
import 'current_job_card.dart';
import 'incoming_request_card.dart';
import 'technician_stats_row.dart';

class TechnicianHomeBody extends StatelessWidget {
  final String technicianName;
  final String technicianArea;
  final bool isOnline;
  final ValueChanged<bool> onToggleOnline;

  const TechnicianHomeBody({
    super.key,
    required this.technicianName,
    required this.technicianArea,
    required this.isOnline,
    required this.onToggleOnline,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // الهيدر مع زر التبديل إلى وضع العميل والإشعارات
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        S.t(
                          'Good evening, $technicianName',
                          'مساء الخير يا $technicianName',
                        ),
                        style: techTextStyle(22, FontWeight.w800, kNavy),
                      ),
                      Text(
                        S.t(
                          'Service area: $technicianArea',
                          'منطقة الخدمة: $technicianArea',
                        ),
                        style: techTextStyle(13, FontWeight.w500, kGrey),
                      ),
                    ],
                  ),
                ),
                Semantics(
                  button: true,
                  label: S.t('Switch to Arabic', 'التبديل إلى الإنجليزية'),
                  child: InkWell(
                    onTap: () => changeLanguage(S.isAr ? 'en' : 'ar'),
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: kBorder),
                      ),
                      child: Text(
                        S.isAr ? 'EN' : 'AR',
                        style: techTextStyle(12, FontWeight.w800, kNavy),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                InkWell(
                  onTap: () {
                    Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(builder: (_) => const HomeScreen()),
                      (r) => false,
                    );
                  },
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFDCE9FF),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFF1B4FA8)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.swap_horiz,
                          color: Color(0xFF1B4FA8),
                          size: 18,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          S.t('Client mode', 'وضع العميل'),
                          style: techTextStyle(
                            12,
                            FontWeight.w800,
                            const Color(0xFF1B4FA8),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: kBorder),
                  ),
                  child: ListenableBuilder(
                    listenable: NotificationStore.instance,
                    builder: (context, _) {
                      final unread = NotificationStore.instance.unreadCount(
                        NotificationAudience.technician,
                      );
                      return IconButton(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => NotificationsScreen(
                              audience: NotificationAudience.technician,
                              arabic: S.isAr,
                            ),
                          ),
                        ),
                        icon: Badge(
                          isLabelVisible: unread > 0,
                          label: Text('$unread'),
                          child: const Icon(
                            Icons.notifications_none,
                            color: kNavy,
                            size: 20,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),

            const SizedBox(height: 20),

            // كارت الحالة
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: kNavy,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          S.t('Availability', 'حالة الاستقبال'),
                          style: techTextStyle(
                            13,
                            FontWeight.w600,
                            const Color(0xFF9DB0D3),
                          ),
                        ),
                        Row(
                          children: [
                            Text(
                              isOnline
                                  ? S.t('Online now', 'متصل الآن')
                                  : S.t('Offline', 'غير متصل'),
                              style: techTextStyle(
                                24,
                                FontWeight.w800,
                                Colors.white,
                              ),
                            ),
                            const SizedBox(width: 8),
                            CircleAvatar(
                              radius: 6,
                              backgroundColor: isOnline
                                  ? const Color(0xFF22C55E)
                                  : const Color(0xFF9DB0D3),
                            ),
                          ],
                        ),
                        Text(
                          isOnline
                              ? S.t(
                                  'Ready to receive customer requests',
                                  'جاهز لاستقبال طلبات العملاء',
                                )
                              : S.t(
                                  'You will not receive new requests',
                                  'لن تصلك طلبات جديدة',
                                ),
                          style: techTextStyle(
                            12,
                            FontWeight.w500,
                            const Color(0xFF9DB0D3),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Switch(
                    value: isOnline,
                    onChanged: onToggleOnline,
                    activeThumbColor: Colors.white,
                    activeTrackColor: const Color(0xFF14B8D6),
                    inactiveThumbColor: Colors.white,
                    inactiveTrackColor: const Color(0xFF9DB0D3),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),
            TechnicianStatsRow(),
            const SizedBox(height: 20),

            // الطلبات الواردة
            if (isOnline)
              IncomingRequestCard(technicianName: technicianName)
            else
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 36),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: kBorder),
                ),
                child: Column(
                  children: [
                    const Icon(Icons.access_time, color: kGrey, size: 30),
                    const SizedBox(height: 12),
                    Text(
                      S.t('You are currently offline', 'أنت غير متصل حالياً'),
                      style: techTextStyle(18, FontWeight.w800, kNavy),
                    ),
                    Text(
                      S.t(
                        'Turn on availability to receive service requests.',
                        'قم بتفعيل زر الاتصال لاستقبال طلبات الصيانة.',
                      ),
                      style: techTextStyle(13, FontWeight.w500, kGrey),
                    ),
                  ],
                ),
              ),

            const SizedBox(height: 20),
            CurrentJobCard(),
          ],
        ),
      ),
    );
  }
}
