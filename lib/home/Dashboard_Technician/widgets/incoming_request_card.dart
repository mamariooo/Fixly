import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/services/booking_store.dart';
import '../technician_theme.dart';
import 'accept_price_sheet.dart';

class IncomingRequestCard extends StatelessWidget {
  final String technicianName;

  const IncomingRequestCard({super.key, required this.technicianName});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: BookingStore.instance,
      builder: (context, _) {
        final requests = BookingStore.instance.pendingRequests;

        if (requests.isEmpty) {
          return Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 40),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: kBorder),
            ),
            child: Column(
              children: [
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0F3F8),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Icon(Icons.access_time, color: kGrey, size: 30),
                ),
                const SizedBox(height: 16),
                Text(
                  S.t('No new requests', 'مفيش طلبات جديدة'),
                  style: techTextStyle(22, FontWeight.w800, kNavy),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 6),
                Text(
                  S.t(
                    'Customer requests and AI recommendations will appear here.',
                    'أول ما عميل يطلب فني أو يرشحك AI هيظهر هنا فوراً.',
                  ),
                  style: techTextStyle(12, FontWeight.w500, kGrey),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          );
        }

        final req = requests.first;
        final (bg, fg, urgencyLabel) = getUrgencyStyle(req.urgency);

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: const Color(0xFF14B8D6), width: 1.5),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  buildTechChip(
                    S.t('New request', 'طلب جديد'),
                    const Color(0xFFDCE9FF),
                    const Color(0xFF1B4FA8),
                  ),
                  buildTechChip(urgencyLabel, bg, fg),
                  if (req.needsExpert)
                    buildTechChip(
                      S.t('Certified expert required ★', 'مطلوب خبير معتمد ★'),
                      const Color(0xFFFFF3D6),
                      const Color(0xFF8A5300),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Text(req.issue, style: techTextStyle(20, FontWeight.w800, kNavy)),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  buildTechInfoItem(
                    S.t('Service', 'الخدمة'),
                    S.categoryLabel(req.service),
                  ),
                  buildTechInfoItem(S.t('Urgency', 'الأهمية'), urgencyLabel),
                ],
              ),
              const SizedBox(height: 10),
              buildTechInfoItem(
                S.t('Customer', 'العميل'),
                req.clientName ?? S.t('Fixly customer', 'عميل Fixly'),
              ),
              const SizedBox(height: 8),
              buildTechInfoItem(
                S.t('Address', 'العنوان'),
                req.address ?? S.t('Not specified', 'غير محدد'),
              ),

              // ملخص تشخيص الذكاء الاصطناعي
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFE3F5FA),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.auto_awesome,
                          color: Color(0xFF0E7490),
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            S.t('AI Technical Brief', 'ملخص الذكاء الاصطناعي'),
                            style: techTextStyle(
                              13,
                              FontWeight.w800,
                              const Color(0xFF0E7490),
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      req.aiSummary != null && req.aiSummary!.isNotEmpty
                          ? req.aiSummary!
                          : S.t(
                              'Customer reported: ${req.issue}. Inspect the issue on site.',
                              'قام العميل بوصف العطل: ${req.issue}، وينصح بالفحص والمعاينة.',
                            ),
                      style: techTextStyle(13, FontWeight.w600, kNavy),
                    ),
                  ],
                ),
              ),

              // صور العطل المرفقة
              if (req.photoUrls.isNotEmpty) ...[
                const SizedBox(height: 14),
                Text(
                  S.t(
                    'Photos attached by customer:',
                    'الصور المرفقة من العميل:',
                  ),
                  style: techTextStyle(13, FontWeight.w700, kNavy),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 90,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: req.photoUrls.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 10),
                    itemBuilder: (_, idx) {
                      final p = req.photoUrls[idx];
                      return ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: p.startsWith('http')
                            ? Image.network(
                                p,
                                width: 90,
                                height: 90,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => Container(
                                  width: 90,
                                  height: 90,
                                  color: const Color(0xFFE5EAF1),
                                  child: const Icon(
                                    Icons.broken_image_outlined,
                                    color: kGrey,
                                  ),
                                ),
                              )
                            : !kIsWeb && File(p).existsSync()
                            ? Image.file(
                                File(p),
                                width: 90,
                                height: 90,
                                fit: BoxFit.cover,
                              )
                            : Container(
                                width: 90,
                                height: 90,
                                color: const Color(0xFFE5EAF1),
                                child: const Icon(Icons.image, color: kGrey),
                              ),
                      );
                    },
                  ),
                ),
              ],

              const SizedBox(height: 18),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        BookingStore.instance.decline(req);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              S.t('Request declined', 'تم رفض الطلب'),
                            ),
                          ),
                        );
                      },
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(64),
                        side: const BorderSide(color: kBorder),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: Text(
                        S.t('Decline', 'رفض'),
                        style: techTextStyle(16, FontWeight.w800, kNavy),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => showAcceptWithPriceSheet(
                        context: context,
                        req: req,
                        technicianName: technicianName,
                      ),
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size.fromHeight(64),
                        backgroundColor: const Color(0xFF1F9D63),
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 10,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: Text(
                        S.t('Accept & Set Price', 'قبول وتحديد السعر'),
                        style: techTextStyle(14, FontWeight.w800, Colors.white),
                        textAlign: TextAlign.center,
                        softWrap: true,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
