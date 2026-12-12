import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:google_fonts/google_fonts.dart';

import '../core/database/firestore_paths.dart';
import '../core/l10n/app_strings.dart';
import '../core/services/notification_store.dart';
import '../core/theme/app_colors.dart';
import '../main.dart';

/// Real Firestore-backed messaging between Client and Technician for a booking.
///
/// Path: `messages/{bookingId}` parent doc holds session metadata:
///   status: open | closed | not_started
///   startedBy, startedAt, expiresAt, clientId, technicianId
/// Messages live in `messages/{bookingId}/items`.
///
/// Rules enforced in app (also document required Firestore rules):
/// - Only the assigned technician may start the chat.
/// - Client cannot send until status == open and now < expiresAt.
/// - After expiry, messages remain readable but new sends are blocked.
class BookingChatScreen extends StatefulWidget {
  const BookingChatScreen({
    super.key,
    required this.bookingId,
    required this.peerName,
    required this.peerUserId,
    required this.isSenderTechnician,
    this.subtitle,
    this.clientId,
    this.technicianId,
  });

  final String bookingId;
  final String peerName;
  final String? peerUserId;
  final bool isSenderTechnician;
  final String? subtitle;
  final String? clientId;
  final String? technicianId;

  @override
  State<BookingChatScreen> createState() => _BookingChatScreenState();
}

class _BookingChatScreenState extends State<BookingChatScreen> {
  final _ctrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  bool _sending = false;
  bool _starting = false;

  DocumentReference get _sessionDoc => FirebaseFirestore.instance
      .collection(FirestorePaths.messages)
      .doc(widget.bookingId);

  CollectionReference get _msgCol => _sessionDoc.collection('items');

  static int get _defaultDurationHours {
    final raw = dotenv.maybeGet('CHAT_DEFAULT_DURATION_HOURS')?.trim();
    final parsed = int.tryParse(raw ?? '');
    if (parsed != null && parsed > 0) return parsed;
    return 24;
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  TextStyle _font(
    double size, {
    FontWeight weight = FontWeight.w500,
    Color color = kNavy,
  }) {
    return GoogleFonts.getFont(
      S.isAr ? 'Cairo' : 'Manrope',
      fontSize: size,
      fontWeight: weight,
      color: color,
    );
  }

  bool _isSessionOpen(Map<String, dynamic>? data) {
    if (data == null) return false;
    final status = (data['status'] ?? 'not_started').toString().toLowerCase();
    if (status != 'open') return false;
    final exp = data['expiresAt'];
    DateTime? expiresAt;
    if (exp is Timestamp) expiresAt = exp.toDate();
    if (exp is DateTime) expiresAt = exp;
    if (expiresAt != null && DateTime.now().isAfter(expiresAt)) return false;
    return true;
  }

  bool _isSessionExpired(Map<String, dynamic>? data) {
    if (data == null) return false;
    final status = (data['status'] ?? '').toString().toLowerCase();
    if (status == 'closed') return true;
    final exp = data['expiresAt'];
    DateTime? expiresAt;
    if (exp is Timestamp) expiresAt = exp.toDate();
    if (exp is DateTime) expiresAt = exp;
    if (expiresAt != null && DateTime.now().isAfter(expiresAt)) return true;
    return false;
  }

  Future<void> _startChat() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || !widget.isSenderTechnician || _starting) return;

    // Technician must be the assigned one when known.
    if (widget.technicianId != null &&
        widget.technicianId!.isNotEmpty &&
        widget.technicianId != uid) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            S.t(
              'Only the assigned technician can start this chat.',
              'فقط الفني المعيّن على هذا الحجز يمكنه بدء المحادثة.',
            ),
          ),
        ),
      );
      return;
    }

    setState(() => _starting = true);
    try {
      final now = DateTime.now();
      final expires = now.add(Duration(hours: _defaultDurationHours));
      final clientId = widget.clientId ?? widget.peerUserId;
      await _sessionDoc.set({
        'bookingId': widget.bookingId,
        'status': 'open',
        'startedBy': uid,
        'startedAt': FieldValue.serverTimestamp(),
        'expiresAt': Timestamp.fromDate(expires),
        'clientId': clientId,
        'technicianId': uid,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      if (clientId != null && clientId.isNotEmpty) {
        NotificationStore.instance.add(
          userId: clientId,
          audience: NotificationAudience.customer,
          title: S.t('Chat started', 'تم بدء المحادثة'),
          body: S.t(
            'The technician started a chat about your booking. You can reply now.',
            'بدأ الفني محادثة بخصوص حجزك. يمكنك الرد الآن.',
          ),
        );
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            S.t(
              'Chat started. Open for $_defaultDurationHours hours.',
              'تم بدء المحادثة. متاحة لمدة $_defaultDurationHours ساعة.',
            ),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            S.t('Failed to start chat: $e', 'تعذر بدء المحادثة: $e'),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _starting = false);
    }
  }

  Future<void> _send(Map<String, dynamic>? sessionData) async {
    final text = _ctrl.text.trim();
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (text.isEmpty || uid == null || _sending) return;

    // Enforce: only open, non-expired sessions accept messages.
    if (!_isSessionOpen(sessionData)) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            S.t(
              'Chat is not open. The technician must start the conversation, and it may have expired.',
              'المحادثة غير مفتوحة. يجب أن يبدأها الفني، وقد تكون انتهت صلاحيتها.',
            ),
          ),
        ),
      );
      return;
    }

    // Client cannot start; if somehow open without technician start, block non-tech.
    // (Start is only available to technician UI.)

    setState(() => _sending = true);
    _ctrl.clear();

    try {
      await _msgCol.add({
        'senderId': uid,
        'text': text,
        'createdAt': FieldValue.serverTimestamp(),
      });

      await _sessionDoc.set({
        'lastMessage': text,
        'lastMessageAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      if (widget.peerUserId != null && widget.peerUserId!.isNotEmpty) {
        NotificationStore.instance.add(
          userId: widget.peerUserId,
          audience: widget.isSenderTechnician
              ? NotificationAudience.customer
              : NotificationAudience.technician,
          title: S.t(
            'New message from ${FirebaseAuth.instance.currentUser?.displayName ?? 'Fixly'}',
            'رسالة جديدة من ${FirebaseAuth.instance.currentUser?.displayName ?? 'Fixly'}',
          ),
          body: text,
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            S.t('Failed to send message: $e', 'فشل إرسال الرسالة: $e'),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Locale>(
      valueListenable: appLocale,
      builder: (context, locale, _) {
        return Directionality(
          textDirection: S.isAr ? TextDirection.rtl : TextDirection.ltr,
          child: Scaffold(
            backgroundColor: kBg,
            appBar: AppBar(
              backgroundColor: Colors.white,
              elevation: 0.4,
              title: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.peerName,
                    style: _font(17, weight: FontWeight.w800),
                  ),
                  if (widget.subtitle != null)
                    Text(widget.subtitle!, style: _font(12, color: kGrey)),
                ],
              ),
            ),
            body: StreamBuilder<DocumentSnapshot>(
              stream: _sessionDoc.snapshots(),
              builder: (context, sessionSnap) {
                final sessionData =
                    sessionSnap.data?.data() as Map<String, dynamic>?;
                final open = _isSessionOpen(sessionData);
                final expired = _isSessionExpired(sessionData);
                final notStarted =
                    sessionData == null ||
                    (sessionData['status'] ?? 'not_started')
                            .toString()
                            .toLowerCase() ==
                        'not_started';

                return Column(
                  children: [
                    if (notStarted && widget.isSenderTechnician)
                      Material(
                        color: const Color(0xFFE8F5E9),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  S.t(
                                    'Start the chat to message the customer. Chat stays open for $_defaultDurationHours hours.',
                                    'ابدأ المحادثة لمراسلة العميل. تبقى مفتوحة لمدة $_defaultDurationHours ساعة.',
                                  ),
                                  style: _font(13, weight: FontWeight.w600),
                                ),
                              ),
                              const SizedBox(width: 8),
                              ElevatedButton(
                                onPressed: _starting ? null : _startChat,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: kNavy,
                                  elevation: 0,
                                ),
                                child: _starting
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : Text(
                                        S.t('Start Chat', 'بدء المحادثة'),
                                        style: _font(
                                          13,
                                          weight: FontWeight.w800,
                                          color: Colors.white,
                                        ),
                                      ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    if (notStarted && !widget.isSenderTechnician)
                      Material(
                        color: const Color(0xFFFFF8E1),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Text(
                            S.t(
                              'Waiting for the technician to start the chat.',
                              'بانتظار بدء الفني للمحادثة.',
                            ),
                            style: _font(13, weight: FontWeight.w600),
                          ),
                        ),
                      ),
                    if (expired)
                      Material(
                        color: const Color(0xFFFFEBEE),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Text(
                            S.t(
                              'This chat has expired. You can still read previous messages but cannot send new ones.',
                              'انتهت صلاحية هذه المحادثة. يمكنك قراءة الرسائل السابقة دون إرسال رسائل جديدة.',
                            ),
                            style: _font(13, weight: FontWeight.w600),
                          ),
                        ),
                      ),
                    Expanded(
                      child: StreamBuilder<QuerySnapshot>(
                        stream: _msgCol
                            .orderBy('createdAt', descending: false)
                            .snapshots(),
                        builder: (context, snap) {
                          if (snap.hasError) {
                            return Center(
                              child: Text(
                                S.t(
                                  'Error loading chat: ${snap.error}',
                                  'خطأ في تحميل المحادثة: ${snap.error}',
                                ),
                                style: _font(14, color: Colors.red),
                              ),
                            );
                          }
                          if (!snap.hasData) {
                            return const Center(
                              child: CircularProgressIndicator(),
                            );
                          }
                          final docs = snap.data!.docs;
                          if (docs.isEmpty) {
                            return Center(
                              child: Text(
                                S.t('No messages yet', 'لا رسائل بعد'),
                                style: _font(14, color: kGrey),
                              ),
                            );
                          }
                          final uid = FirebaseAuth.instance.currentUser?.uid;
                          return ListView.builder(
                            controller: _scrollCtrl,
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                            itemCount: docs.length,
                            itemBuilder: (context, i) {
                              final data =
                                  docs[i].data() as Map<String, dynamic>? ?? {};
                              final text = (data['text'] ?? '').toString();
                              final senderId = (data['senderId'] ?? '')
                                  .toString();
                              final mine = senderId == uid;
                              return Align(
                                alignment: mine
                                    ? Alignment.centerRight
                                    : Alignment.centerLeft,
                                child: Container(
                                  margin: const EdgeInsets.only(bottom: 8),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 10,
                                  ),
                                  constraints: BoxConstraints(
                                    maxWidth:
                                        MediaQuery.of(context).size.width *
                                        0.75,
                                  ),
                                  decoration: BoxDecoration(
                                    color: mine ? kNavy : Colors.white,
                                    borderRadius: BorderRadius.circular(16),
                                    border: mine
                                        ? null
                                        : Border.all(color: kBorder),
                                  ),
                                  child: Text(
                                    text,
                                    style: _font(
                                      15,
                                      color: mine ? Colors.white : kNavy,
                                    ),
                                  ),
                                ),
                              );
                            },
                          );
                        },
                      ),
                    ),
                    if (open)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                        child: Container(
                          padding: const EdgeInsets.fromLTRB(20, 6, 8, 6),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(40),
                            border: Border.all(color: kBorder, width: 1.4),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _ctrl,
                                  onSubmitted: (_) => _send(sessionData),
                                  textInputAction: TextInputAction.send,
                                  style: _font(16),
                                  decoration: InputDecoration(
                                    border: InputBorder.none,
                                    hintText: S.k('type_message'),
                                    hintStyle: _font(15, color: kGrey),
                                  ),
                                ),
                              ),
                              InkWell(
                                onTap: _sending
                                    ? null
                                    : () => _send(sessionData),
                                customBorder: const CircleBorder(),
                                child: Container(
                                  width: 48,
                                  height: 48,
                                  decoration: const BoxDecoration(
                                    color: kNavy,
                                    shape: BoxShape.circle,
                                  ),
                                  child: _sending
                                      ? const Padding(
                                          padding: EdgeInsets.all(12),
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: Colors.white,
                                          ),
                                        )
                                      : const Icon(
                                          Icons.send_rounded,
                                          color: Colors.white,
                                          size: 20,
                                        ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    else
                      const SizedBox(height: 12),
                  ],
                );
              },
            ),
          ),
        );
      },
    );
  }
}
