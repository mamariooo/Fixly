import 'package:flutter/material.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/models/booking.dart';
import '../../../core/services/booking_store.dart';
import '../../booking_chat_screen.dart';
import '../technician_theme.dart';

class CurrentJobCard extends StatelessWidget {
  const CurrentJobCard({super.key});

  Future<void> _finishJob(BuildContext context, Booking job) async {
    final ctrl = TextEditingController(text: (job.price ?? 250).toString());

    final price = await showDialog<int>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: Text(
            'إنهاء الشغل وتأكيد الحساب',
            style: techTextStyle(18, FontWeight.w800, kNavy),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'تأكيد المبلغ النهائي المطلوب من العميل:',
                style: techTextStyle(13, FontWeight.w500, kGrey),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: ctrl,
                keyboardType: TextInputType.number,
                style: techTextStyle(18, FontWeight.w800, kNavy),
                decoration: InputDecoration(
                  labelText: 'المبلغ الإجمالي (ج.م)',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('إلغاء'),
            ),
            TextButton(
              onPressed: () {
                final p = int.tryParse(ctrl.text.trim());
                if (p == null || p <= 0) return;
                Navigator.pop(ctx, p);
              },
              child: const Text('تأكيد الإنجاز'),
            ),
          ],
        ),
      ),
    );

    ctrl.dispose();
    if (price == null) return;
    await BookingStore.instance.advance(job, price: price);

    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('تم إنهاء الشغل بنجاح وإرسال الفاتورة للعميل'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: BookingStore.instance,
      builder: (context, _) {
        final jobs = BookingStore.instance.technicianJobs;

        if (jobs.isEmpty) {
          return Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: kBorder),
            ),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: const Color(0xFFDCE9FF),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(
                    Icons.calendar_today_outlined,
                    color: kBlue,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'مفيش شغل جاري',
                        style: techTextStyle(16, FontWeight.w800, kNavy),
                      ),
                      Text(
                        'الشغل اللي بتقبله هيظهر هنا وتحدث حالته خطوة بخطوة.',
                        style: techTextStyle(12, FontWeight.w500, kGrey),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }

        final job = jobs.first;
        String statusText;
        String buttonText;
        switch (job.status) {
          case BookingStatus.accepted:
            statusText =
                'تم القبول · السعر المحدد: ${job.price ?? 250} ج.م · جاهز للتحرك';
            buttonText = 'أنا في الطريق للعميل';
            break;
          case BookingStatus.onTheWay:
            statusText = 'أنت في الطريق للعميل حالياً';
            buttonText = 'وصلت وبدأت الصيانة';
            break;
          default:
            statusText = 'جاري العمل الآن';
            buttonText = 'إنهاء الشغل واستلام الحساب';
        }

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: kBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: const Color(0xFFDCE9FF),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Icon(job.icon, color: kBlue),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          job.issue,
                          style: techTextStyle(16, FontWeight.w800, kNavy),
                        ),
                        Text(
                          statusText,
                          style: techTextStyle(
                            12,
                            FontWeight.w600,
                            const Color(0xFF1F9D63),
                          ),
                        ),
                        if (job.address != null)
                          Text(
                            job.address!,
                            style: techTextStyle(12, FontWeight.w500, kGrey),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: job.status == BookingStatus.inProgress
                      ? () => _finishJob(context, job)
                      : () async {
                          await BookingStore.instance.advance(job);
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kNavy,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: Text(
                    buttonText,
                    style: techTextStyle(15, FontWeight.w800, Colors.white),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => BookingChatScreen(
                          bookingId: job.id,
                          peerName: job.clientName ?? S.t('Customer', 'عميل'),
                          peerUserId: job.clientId,
                          isSenderTechnician: true,
                          subtitle: job.issue,
                          clientId: job.clientId,
                          technicianId: job.technicianId,
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.chat_bubble_outline, size: 18),
                  label: Text(
                    S.t('Chat with customer', 'محادثة مع العميل'),
                    style: techTextStyle(14, FontWeight.w800, kNavy),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: kBorder),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
