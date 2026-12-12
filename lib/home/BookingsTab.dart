import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../core/l10n/app_strings.dart';
import '../core/models/booking.dart';
import '../core/services/booking_store.dart';
import '../core/theme/app_colors.dart';
import '../main.dart';
import 'ai_chat_screen.dart';
import 'booking_chat_screen.dart';

const Color _iconBg = Color(0xFFDCE9FF);
const Color _emptyIconBg = Color(0xFFF0F3F8);
const Color _greenBg = Color(0xFFDDF3E6);
const Color _greenText = Color(0xFF14733A);
const Color _amberBg = Color(0xFFFDEBC8);
const Color _amberText = Color(0xFF8A5300);
const Color _blueBg = Color(0xFFDCE9FF);
const Color _blueText = Color(0xFF1B4FA8);
const Color _redBg = Color(0xFFFDE2E1);
const Color _redText = Color(0xFFB42318);

class BookingsTab extends StatelessWidget {
  const BookingsTab({super.key});

  TextStyle _font(
    double size, {
    FontWeight weight = FontWeight.w500,
    Color color = kNavy,
    double? letterSpacing,
  }) {
    return GoogleFonts.getFont(
      S.isAr ? 'Cairo' : 'Manrope',
      fontSize: size,
      fontWeight: weight,
      color: color,
      letterSpacing: letterSpacing,
    );
  }

  String _date(DateTime d) => '${d.day}/${d.month}/${d.year}';

  (Color, Color) _statusColors(BookingStatus s) {
    switch (s) {
      case BookingStatus.pending:
        return (_amberBg, _amberText);
      case BookingStatus.accepted:
      case BookingStatus.onTheWay:
      case BookingStatus.inProgress:
        return (_blueBg, _blueText);
      case BookingStatus.completed:
        return (_greenBg, _greenText);
      case BookingStatus.cancelled:
      case BookingStatus.rejected:
        return (_redBg, _redText);
    }
  }

  Widget _sectionLabel(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Text(
      text,
      style: _font(
        14,
        weight: FontWeight.w800,
        letterSpacing: 0.8,
        color: kGrey,
      ),
    ),
  );

  BoxDecoration _cardDecoration() => BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(20),
    border: Border.all(color: kBorder.withValues(alpha: 0.7)),
  );

  Widget _emptyActiveCard(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
      decoration: _cardDecoration(),
      child: Column(
        children: [
          Container(
            width: 70,
            height: 70,
            decoration: BoxDecoration(
              color: _emptyIconBg,
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Icon(
              Icons.receipt_long_outlined,
              color: kGrey,
              size: 28,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            S.k('no_active_booking'),
            style: _font(18, weight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Text(
            S.k('no_active_booking_sub'),
            textAlign: TextAlign.center,
            style: _font(14, color: kGrey),
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AiChatScreen()),
                );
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
                S.k('find_technician'),
                style: _font(16, weight: FontWeight.w700, color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _bookingCard(BuildContext context, Booking b) {
    final (bg, fg) = _statusColors(b.status);
    final priceText = b.price == null ? '' : ' · ${b.price} ${S.egp}';

    return InkWell(
      onTap: () => _openDetails(context, b),
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: _cardDecoration(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    color: _iconBg,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(b.icon, color: kBlue, size: 26),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        b.issue,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: _font(16, weight: FontWeight.w800),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${S.categoryLabel(b.service)} · ${_date(b.createdAt)}$priceText',
                        style: _font(13, color: kGrey),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    b.status.localizedLabel,
                    style: _font(12, weight: FontWeight.w800, color: fg),
                  ),
                ),
              ],
            ),
            if (b.status == BookingStatus.accepted && b.price != null) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0FDF4),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFBBF7D0)),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.check_circle_outline,
                      color: Color(0xFF16A34A),
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        S.t(
                          'Technician quoted ${b.price} EGP · Tap for details & breakdown',
                          'حدد الفني السعر: ${b.price} ج.م · اضغط للتفاصيل',
                        ),
                        style: _font(
                          12,
                          weight: FontWeight.w700,
                          color: const Color(0xFF15803D),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _openDetails(BuildContext context, Booking b) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (sheetContext) => ListenableBuilder(
        listenable: BookingStore.instance,
        builder: (_, _) => _detailsSheet(sheetContext, b),
      ),
    );
  }

  Widget _stepRow(String label, {required bool done, required bool current}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(
            done ? Icons.check_circle : Icons.radio_button_unchecked,
            color: done ? kBlue : kBorder,
            size: 22,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: _font(
                15,
                weight: current ? FontWeight.w800 : FontWeight.w600,
                color: done ? kNavy : kGrey,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _photoPreview(String p) {
    if (p.startsWith('http://') || p.startsWith('https://')) {
      return Image.network(
        p,
        width: 70,
        height: 70,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => Container(
          width: 70,
          height: 70,
          color: const Color(0xFFE5EAF1),
          child: const Icon(Icons.broken_image_outlined, color: kGrey),
        ),
      );
    }
    if (!kIsWeb && File(p).existsSync()) {
      return Image.file(File(p), width: 70, height: 70, fit: BoxFit.cover);
    }
    return Container(
      width: 70,
      height: 70,
      color: const Color(0xFFE5EAF1),
      child: const Icon(Icons.image, color: kGrey),
    );
  }

  Widget _detailsSheet(BuildContext context, Booking b) {
    final cancelled =
        b.status == BookingStatus.cancelled ||
        b.status == BookingStatus.rejected;
    final canCancel =
        b.status == BookingStatus.pending || b.status == BookingStatus.accepted;
    final breakdown = b.commissionBreakdown;

    final steps = [
      (BookingStatus.pending, S.t('Request sent', 'تم إرسال الطلب للفني')),
      (
        BookingStatus.accepted,
        S.t('Technician accepted & quoted price', 'قبل الفني وحدد السعر'),
      ),
      (BookingStatus.onTheWay, S.t('On the way', 'الفني في الطريق إليك')),
      (BookingStatus.inProgress, S.t('Work in progress', 'جاري أعمال الصيانة')),
      (BookingStatus.completed, S.t('Completed', 'تم الانتهاء بنجاح')),
    ];

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(b.issue, style: _font(22, weight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text(
              '${S.categoryLabel(b.service)} · ${b.urgency}',
              style: _font(14, color: kGrey),
            ),
            const SizedBox(height: 12),
            if (b.technicianName != null) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF6F8FC),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: kBorder),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.handyman_outlined, color: kBlue),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '${S.t('Technician', 'الفني المختار')}: ${b.technicianName}',
                        style: _font(15, weight: FontWeight.w700),
                      ),
                    ),
                    if (b.technicianId != null && b.technicianId!.isNotEmpty)
                      TextButton.icon(
                        onPressed: () {
                          Navigator.pop(context);
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => BookingChatScreen(
                                bookingId: b.id,
                                peerName: b.technicianName!,
                                peerUserId: b.technicianId,
                                isSenderTechnician: false,
                                subtitle: b.issue,
                                clientId: b.clientId,
                                technicianId: b.technicianId,
                              ),
                            ),
                          );
                        },
                        icon: const Icon(Icons.chat_bubble_outline, size: 18),
                        label: Text(S.t('Chat', 'محادثة')),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
            ],
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFF0FDF4),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFBBF7D0)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        S.k('service_price'),
                        style: _font(
                          13,
                          weight: FontWeight.w700,
                          color: const Color(0xFF166534),
                        ),
                      ),
                      Text(
                        '${breakdown.grossPrice} ${S.egp}',
                        style: _font(
                          18,
                          weight: FontWeight.w800,
                          color: const Color(0xFF15803D),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${S.k('platform_commission')} (${breakdown.commissionPercent}%)',
                        style: _font(12, color: kGrey),
                      ),
                      Text(
                        '${breakdown.commissionAmount} ${S.egp}',
                        style: _font(12, weight: FontWeight.w700),
                      ),
                    ],
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        S.k('tech_net_amount'),
                        style: _font(12, color: kGrey),
                      ),
                      Text(
                        '${breakdown.technicianNetAmount} ${S.egp}',
                        style: _font(12, weight: FontWeight.w700),
                      ),
                    ],
                  ),
                  const Divider(height: 14),
                  Text(
                    S.k('direct_settlement_note'),
                    style: _font(12, color: kGrey),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            if (b.aiSummary != null && b.aiSummary!.isNotEmpty) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFE8F6FA),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  '${S.t('AI Summary', 'ملخص الذكاء الاصطناعي')}: ${b.aiSummary}',
                  style: _font(
                    13,
                    weight: FontWeight.w600,
                    color: const Color(0xFF0E7490),
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],
            if (b.photoUrls.isNotEmpty) ...[
              Text(
                S.t('Attached Photos:', 'الصور المرفقة:'),
                style: _font(13, weight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              SizedBox(
                height: 70,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: b.photoUrls.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (_, idx) => ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: _photoPreview(b.photoUrls[idx]),
                  ),
                ),
              ),
              const SizedBox(height: 14),
            ],
            if (cancelled)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _redBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  b.status.localizedLabel,
                  style: _font(14, weight: FontWeight.w800, color: _redText),
                ),
              )
            else
              ...steps.map(
                (s) => _stepRow(
                  s.$2,
                  done: b.status.index >= s.$1.index,
                  current: b.status == s.$1,
                ),
              ),
            const SizedBox(height: 16),
            if (canCancel)
              SizedBox(
                width: double.infinity,
                height: 50,
                child: OutlinedButton(
                  onPressed: () {
                    BookingStore.instance.cancel(b);
                    Navigator.pop(context);
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _redText,
                    side: const BorderSide(color: _redText),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    S.k('cancel_booking'),
                    style: _font(15, weight: FontWeight.w800, color: _redText),
                  ),
                ),
              ),
            if (b.status == BookingStatus.completed && b.rating == null)
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: () => _rate(context, b),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kNavy,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    S.k('rate_technician'),
                    style: _font(
                      15,
                      weight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            if (b.status == BookingStatus.completed && b.rating != null)
              Row(
                children: [
                  ...List.generate(
                    5,
                    (i) => Icon(
                      i < b.rating! ? Icons.star : Icons.star_border,
                      color: const Color(0xFFF5B301),
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(S.k('thanks_rating'), style: _font(14, color: kGrey)),
                ],
              ),
          ],
        ),
      ),
    );
  }

  void _rate(BuildContext context, Booking b) {
    int stars = 5;

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side: const BorderSide(color: kBorder),
          ),
          title: Text(
            S.k('rate_technician'),
            style: _font(20, weight: FontWeight.w700, color: kNavy),
            textAlign: TextAlign.center,
          ),
          content: Wrap(
            alignment: WrapAlignment.center,
            children: List.generate(
              5,
              (i) => InkWell(
                onTap: () => setLocal(() => stars = i + 1),
                borderRadius: BorderRadius.circular(20),
                child: SizedBox(
                  width: 40,
                  height: 48,
                  child: Center(
                    child: Icon(
                      i < stars ? Icons.star : Icons.star_border,
                      color: const Color(0xFFF5B301),
                      size: 24,
                    ),
                  ),
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              style: TextButton.styleFrom(foregroundColor: kBlue),
              child: Text(S.k('later')),
            ),
            TextButton(
              onPressed: () {
                BookingStore.instance.rate(b, stars);
                Navigator.pop(ctx);
              },
              style: TextButton.styleFrom(foregroundColor: kBlue),
              child: Text(S.k('submit')),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Locale>(
      valueListenable: appLocale,
      builder: (context, _, _) {
        return Scaffold(
          backgroundColor: kBg,
          body: SafeArea(
            child: ListenableBuilder(
              listenable: BookingStore.instance,
              builder: (context, _) {
                final active = BookingStore.instance.active;
                final past = BookingStore.instance.past;

                return SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        S.bookings,
                        style: _font(28, weight: FontWeight.w800),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        S.k('bookings_subtitle'),
                        style: _font(14, color: kGrey),
                      ),
                      const SizedBox(height: 20),
                      _sectionLabel(S.k('active_bookings')),
                      if (active.isEmpty)
                        _emptyActiveCard(context)
                      else
                        ...active.map(
                          (b) => Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: _bookingCard(context, b),
                          ),
                        ),
                      if (past.isNotEmpty) ...[
                        const SizedBox(height: 20),
                        _sectionLabel(S.k('past_bookings')),
                        ...past.map(
                          (b) => Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: _bookingCard(context, b),
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }
}
