import 'package:flutter/material.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/models/booking.dart';
import '../../../core/services/booking_store.dart';
import '../../booking_chat_screen.dart';
import '../technician_theme.dart';

class CurrentJobCard extends StatelessWidget {
  const CurrentJobCard({super.key});

  Future<void> _finishJob(BuildContext context, Booking job) async {
    final price = await showDialog<int>(
      context: context,
      builder: (_) => _CompleteJobDialog(initialPrice: job.price ?? 250),
    );

    if (price == null) return;
    try {
      await BookingStore.instance.advance(job, price: price);
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            S.t(
              'Could not confirm job completion: $e',
              'تعذر تأكيد إتمام العمل: $e',
            ),
          ),
        ),
      );
      return;
    }

    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          S.t(
            'Job completed and invoice sent to the customer.',
            'تم إنهاء الشغل بنجاح وإرسال الفاتورة للعميل',
          ),
        ),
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
                        S.t('No active job', 'مفيش شغل جاري'),
                        style: techTextStyle(16, FontWeight.w800, kNavy),
                      ),
                      Text(
                        S.t(
                          'Jobs you accept will appear here with status updates.',
                          'الشغل اللي بتقبله هيظهر هنا وتحدث حالته خطوة بخطوة.',
                        ),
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
            statusText = S.t(
              'Accepted · Price: ${job.price ?? 250} ${S.egp} · Ready to go',
              'تم القبول · السعر المحدد: ${job.price ?? 250} ${S.egp} · جاهز للتحرك',
            );
            buttonText = S.t('I’m on my way', 'أنا في الطريق للعميل');
            break;
          case BookingStatus.onTheWay:
            statusText = S.t(
              'You are on your way to the customer',
              'أنت في الطريق للعميل حالياً',
            );
            buttonText = S.t(
              'Arrived and started the job',
              'وصلت وبدأت الصيانة',
            );
            break;
          default:
            statusText = S.t('Work in progress', 'جاري العمل الآن');
            buttonText = S.t(
              'Finish job and collect payment',
              'إنهاء الشغل واستلام الحساب',
            );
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

class _CompleteJobDialog extends StatefulWidget {
  const _CompleteJobDialog({required this.initialPrice});

  final int initialPrice;

  @override
  State<_CompleteJobDialog> createState() => _CompleteJobDialogState();
}

class _CompleteJobDialogState extends State<_CompleteJobDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialPrice.toString(),
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _confirm() {
    final price = int.tryParse(_controller.text.trim());
    if (price == null || price <= 0) return;
    Navigator.of(context).pop(price);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        S.t('Finish job and confirm payment', 'إنهاء الشغل وتأكيد الحساب'),
        style: techTextStyle(18, FontWeight.w800, kNavy),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            S.t(
              'Confirm the final amount to charge the customer:',
              'تأكيد المبلغ النهائي المطلوب من العميل:',
            ),
            style: techTextStyle(13, FontWeight.w500, kGrey),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _controller,
            keyboardType: TextInputType.number,
            style: techTextStyle(18, FontWeight.w800, kNavy),
            decoration: InputDecoration(
              labelText: S.t(
                'Total amount (${S.egp})',
                'المبلغ الإجمالي (${S.egp})',
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(S.t('Cancel', 'إلغاء')),
        ),
        TextButton(
          onPressed: _confirm,
          child: Text(S.t('Confirm completion', 'تأكيد الإنجاز')),
        ),
      ],
    );
  }
}
