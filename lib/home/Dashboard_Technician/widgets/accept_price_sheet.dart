import 'package:flutter/material.dart';
import '../../../core/models/booking.dart';
import '../../../core/services/booking_store.dart';
import '../technician_theme.dart';

Future<void> showAcceptWithPriceSheet({
  required BuildContext context,
  required Booking req,
  required String technicianName,
}) async {
  final priceCtrl = TextEditingController(
    text: (req.proposedPrice ?? 250).toString(),
  );
  final notesCtrl = TextEditingController();

  final confirmed = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => Directionality(
      textDirection: TextDirection.rtl,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          24,
          20,
          24,
          MediaQuery.of(ctx).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'قبول الطلب وتحديد السعر النهائي',
              style: techTextStyle(20, FontWeight.w800, kNavy),
            ),
            const SizedBox(height: 6),
            Text(
              'أدخل السعر المقترح للخدمة شاملاً المعاينة والمصنعية بالجنيه المصري ليراه العميل ويختار طريقة الدفع (كاش أو فيزا):',
              style: techTextStyle(13, FontWeight.w500, kGrey),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: priceCtrl,
              keyboardType: TextInputType.number,
              style: techTextStyle(18, FontWeight.w800, kNavy),
              decoration: InputDecoration(
                labelText: 'السعر النهائي (ج.م)',
                prefixIcon: const Icon(
                  Icons.attach_money,
                  color: Color(0xFF1F9D63),
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: notesCtrl,
              style: techTextStyle(14, FontWeight.w600, kNavy),
              decoration: InputDecoration(
                labelText: 'ملاحظات إضافية للعميل (اختياري)',
                hintText: 'مثال: السعر يشمل المصنعية وقطع الغيار الأصلية',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton(
                onPressed: () {
                  final p = int.tryParse(priceCtrl.text.trim());
                  if (p == null || p <= 0) return;
                  Navigator.pop(ctx, true);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1F9D63),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  elevation: 0,
                ),
                child: Text(
                  'تأكيد وإرسال السعر للعميل',
                  style: techTextStyle(16, FontWeight.w800, Colors.white),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );

  final price = int.tryParse(priceCtrl.text.trim()) ?? 250;
  final notes = notesCtrl.text.trim();
  priceCtrl.dispose();
  notesCtrl.dispose();

  if (confirmed == true) {
    final ok = await BookingStore.instance.accept(
      req,
      proposedPrice: price,
      technicianName: technicianName,
      technicianNotes: notes.isEmpty ? null : notes,
    );
    if (!context.mounted) return;
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تعذر قبول الطلب: ربما تم إلغاؤه أو حدث خطأ بالاتصال'),
        ),
      );
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('تم قبول الطلب وتحديد السعر النهائي: $price ج.م')),
    );
  }
}
