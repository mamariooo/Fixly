import 'package:flutter/material.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/models/booking.dart';
import '../../../core/services/booking_store.dart';
import '../technician_theme.dart';

Future<void> showAcceptWithPriceSheet({
  required BuildContext context,
  required Booking req,
  required String technicianName,
}) async {
  final confirmation = await showModalBottomSheet<({int price, String? notes})>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _AcceptPriceSheet(request: req),
  );

  if (confirmation == null) return;
  final ok = await BookingStore.instance.accept(
    req,
    proposedPrice: confirmation.price,
    technicianName: technicianName,
    technicianNotes: confirmation.notes,
  );
  if (!context.mounted) return;
  if (!ok) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          S.t(
            'Could not accept request. It may have been canceled or a connection error occurred.',
            'تعذر قبول الطلب: ربما تم إلغاؤه أو حدث خطأ بالاتصال',
          ),
        ),
      ),
    );
    return;
  }
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(
        S.t(
          'Request accepted. Final price: ${confirmation.price} ${S.egp}',
          'تم قبول الطلب وتحديد السعر النهائي: ${confirmation.price} ${S.egp}',
        ),
      ),
    ),
  );
}

class _AcceptPriceSheet extends StatefulWidget {
  final Booking request;

  const _AcceptPriceSheet({required this.request});

  @override
  State<_AcceptPriceSheet> createState() => _AcceptPriceSheetState();
}

class _AcceptPriceSheetState extends State<_AcceptPriceSheet> {
  late final TextEditingController _priceController = TextEditingController(
    text: (widget.request.proposedPrice ?? 250).toString(),
  );
  final TextEditingController _notesController = TextEditingController();

  @override
  void dispose() {
    _priceController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _confirm() {
    final price = int.tryParse(_priceController.text.trim());
    if (price == null || price <= 0) return;

    final notes = _notesController.text.trim();
    FocusScope.of(context).unfocus();
    Navigator.of(
      context,
    ).pop((price: price, notes: notes.isEmpty ? null : notes));
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        24,
        20,
        24,
        MediaQuery.of(context).viewInsets.bottom + 24,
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
            S.t(
              'Accept request and set the final price',
              'قبول الطلب وتحديد السعر النهائي',
            ),
            style: techTextStyle(20, FontWeight.w800, kNavy),
          ),
          const SizedBox(height: 6),
          Text(
            S.t(
              'Enter the proposed price, including inspection and labor, in Egyptian pounds. The customer will see it and choose a payment method (cash or card).',
              'أدخل السعر المقترح للخدمة شاملاً المعاينة والمصنعية بالجنيه المصري ليراه العميل ويختار طريقة الدفع (كاش أو فيزا):',
            ),
            style: techTextStyle(13, FontWeight.w500, kGrey),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _priceController,
            keyboardType: TextInputType.number,
            style: techTextStyle(18, FontWeight.w800, kNavy),
            decoration: InputDecoration(
              labelText: S.t(
                'Final price (${S.egp})',
                'السعر النهائي (${S.egp})',
              ),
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
            controller: _notesController,
            style: techTextStyle(14, FontWeight.w600, kNavy),
            decoration: InputDecoration(
              labelText: S.t(
                'Additional notes for customer (optional)',
                'ملاحظات إضافية للعميل (اختياري)',
              ),
              hintText: S.t(
                'Example: price includes labor and original spare parts',
                'مثال: السعر يشمل المصنعية وقطع الغيار الأصلية',
              ),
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
              onPressed: _confirm,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1F9D63),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                elevation: 0,
              ),
              child: Text(
                S.t(
                  'Confirm and send price to customer',
                  'تأكيد وإرسال السعر للعميل',
                ),
                style: techTextStyle(16, FontWeight.w800, Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
