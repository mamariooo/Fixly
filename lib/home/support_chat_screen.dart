import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../core/l10n/app_strings.dart';
import '../core/services/support_service.dart';
import '../core/theme/app_colors.dart';
import '../main.dart';

class _BotTurn {
  final bool isUser;
  final String text;
  final bool showEscalateButton;

  const _BotTurn({
    required this.isUser,
    required this.text,
    this.showEscalateButton = false,
  });
}

/// Real Fixly Support screen supporting:
/// 1) Scoped Fixly FAQ/AI Support Assistant
/// 2) Escalating to a persistent Firestore Admin support ticket
/// 3) Live conversation view waiting for and displaying real Admin replies.
class SupportChatScreen extends StatefulWidget {
  const SupportChatScreen({super.key, this.existingTicketId});

  final String? existingTicketId;

  @override
  State<SupportChatScreen> createState() => _SupportChatScreenState();
}

class _SupportChatScreenState extends State<SupportChatScreen> {
  final _ctrl = TextEditingController();
  final _scrollCtrl = ScrollController();

  String? _activeTicketId;
  bool _sending = false;
  final List<_BotTurn> _botTurns = [];
  String _lastUserTopic = '';

  @override
  void initState() {
    super.initState();
    _activeTicketId = widget.existingTicketId;
    _botTurns.add(
      _BotTurn(
        isUser: false,
        text: S.t(
          'Hi! I am the Fixly Support Assistant. Ask me about registration, service requests, technician approval, bookings, or profile settings. If you need human help, you can forward your issue to our Admin team anytime.',
          'مرحباً! أنا مساعد دعم Fixly. اسألني عن التسجيل، طلبات الصيانة، موافقة الفنيين، الحجوزات، أو الإعدادات. وإذا احتجت مساعدة بشرية يمكنك تحويل طلبك للإدارة في أي وقت.',
        ),
        showEscalateButton: true,
      ),
    );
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

  void _scrollToBottom() {
    if (!mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _sendMessage() async {
    final text = _ctrl.text.trim();
    if (text.isEmpty || _sending) return;
    _ctrl.clear();

    // If a live Firestore ticket is already open, persist straight to Firestore.
    if (_activeTicketId != null) {
      setState(() => _sending = true);
      try {
        await SupportService.instance.addUserMessage(_activeTicketId!, text);
        if (mounted) _scrollToBottom();
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              S.t('Failed to send message: $e', 'تعذر إرسال الرسالة: $e'),
            ),
          ),
        );
      } finally {
        if (mounted) setState(() => _sending = false);
      }
      return;
    }

    // Otherwise converse with the scoped Support Bot first.
    _lastUserTopic = text;
    setState(() {
      _botTurns.add(_BotTurn(isUser: true, text: text));
      _sending = true;
    });
    _scrollToBottom();

    try {
      final reply = await SupportService.instance.askSupportBot(text);
      if (!mounted) return;
      setState(() {
        _botTurns.add(
          _BotTurn(
            isUser: false,
            text: reply.text,
            showEscalateButton: reply.needsHumanIntervention,
          ),
        );
      });
      _scrollToBottom();

      if (reply.needsHumanIntervention && !reply.isOutOfScope) {
        await _escalateToAdmin(autoMessage: text);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(S.t('Support error: $e', 'خطأ في الدعم: $e'))),
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _escalateToAdmin({String? autoMessage}) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            S.t(
              'Please sign in to send a support ticket.',
              'يرجى تسجيل الدخول لإرسال تذكرة دعم.',
            ),
          ),
        ),
      );
      return;
    }

    final initialMsg =
        autoMessage ??
        (_lastUserTopic.isNotEmpty
            ? _lastUserTopic
            : S.t(
                'Customer requested human Admin support.',
                'طلب العميل التواصل مع الدعم البشري (الإدارة).',
              ));

    setState(() => _sending = true);
    try {
      final ticketId = await SupportService.instance.createTicket(
        subject: initialMsg.length > 60
            ? '${initialMsg.substring(0, 60)}...'
            : initialMsg,
        initialMessage: initialMsg,
      );
      if (!mounted) return;
      setState(() => _activeTicketId = ticketId);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(S.k('ticket_created'))));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            S.t(
              'Could not create support ticket: $e',
              'تعذر إنشاء تذكرة الدعم: $e',
            ),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Widget _bubble({
    required bool isMine,
    required String text,
    String? badge,
    bool showEscalate = false,
  }) {
    return Align(
      alignment: isMine
          ? AlignmentDirectional.centerEnd
          : AlignmentDirectional.centerStart,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.78,
        ),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: isMine ? kNavy : Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: isMine ? null : Border.all(color: kBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (badge != null) ...[
                Text(
                  badge,
                  style: _font(11, weight: FontWeight.w800, color: kBlue),
                ),
                const SizedBox(height: 4),
              ],
              Text(
                text,
                style: _font(15, color: isMine ? Colors.white : kNavy),
              ),
              if (showEscalate && _activeTicketId == null) ...[
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: _sending ? null : () => _escalateToAdmin(),
                  icon: const Icon(Icons.support_agent, size: 18),
                  label: Text(
                    S.k('escalate_to_admin'),
                    style: _font(12, weight: FontWeight.w700, color: kBlue),
                  ),
                ),
              ],
            ],
          ),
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
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 12, 20, 12),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    border: Border(
                      bottom: BorderSide(color: kBorder, width: 0.8),
                    ),
                  ),
                  child: Row(
                    children: [
                      InkWell(
                        onTap: () => Navigator.maybePop(context),
                        borderRadius: BorderRadius.circular(16),
                        child: Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: kBorder.withValues(alpha: 0.6),
                            ),
                          ),
                          child: const Icon(
                            Icons.arrow_back,
                            color: kNavy,
                            size: 24,
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              S.k('support_title'),
                              style: _font(19, weight: FontWeight.w800),
                            ),
                            Text(
                              _activeTicketId != null
                                  ? S.t(
                                      'Live Admin Ticket · #${_activeTicketId!.length >= 6 ? _activeTicketId!.substring(0, 6) : _activeTicketId}',
                                      'تذكرة دعم مباشر · #${_activeTicketId!.length >= 6 ? _activeTicketId!.substring(0, 6) : _activeTicketId}',
                                    )
                                  : S.k('support_sub'),
                              style: _font(12, color: kGrey),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: _activeTicketId == null
                      ? ListView.separated(
                          controller: _scrollCtrl,
                          padding: const EdgeInsets.all(16),
                          itemCount: _botTurns.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 12),
                          itemBuilder: (_, i) {
                            final t = _botTurns[i];
                            return _bubble(
                              isMine: t.isUser,
                              text: t.text,
                              badge: t.isUser
                                  ? null
                                  : S.t('Support Bot', 'مساعد الدعم'),
                              showEscalate: t.showEscalateButton,
                            );
                          },
                        )
                      : StreamBuilder<List<TicketMessage>>(
                          stream: SupportService.instance.watchMessages(
                            _activeTicketId!,
                          ),
                          builder: (context, snap) {
                            if (snap.connectionState ==
                                ConnectionState.waiting) {
                              return const Center(
                                child: CircularProgressIndicator(),
                              );
                            }
                            if (snap.hasError) {
                              return Center(
                                child: Text(
                                  S.t(
                                    'Error loading ticket: ${snap.error}',
                                    'خطأ في تحميل التذكرة: ${snap.error}',
                                  ),
                                  style: _font(14, color: kGrey),
                                ),
                              );
                            }
                            final msgs = snap.data ?? const [];
                            if (msgs.isEmpty) {
                              return Center(
                                child: Text(
                                  S.t(
                                    'Waiting for messages...',
                                    'بانتظار الرسائل...',
                                  ),
                                  style: _font(14, color: kGrey),
                                ),
                              );
                            }
                            return ListView.separated(
                              controller: _scrollCtrl,
                              padding: const EdgeInsets.all(16),
                              itemCount: msgs.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 12),
                              itemBuilder: (_, i) {
                                final m = msgs[i];
                                final isMine = m.senderRole == 'user';
                                final badge = m.senderRole == 'admin'
                                    ? S.t(
                                        'Fixly Admin Support',
                                        'إدارة دعم Fixly',
                                      )
                                    : (m.senderRole == 'bot'
                                          ? S.t('Support Bot', 'مساعد الدعم')
                                          : null);
                                return _bubble(
                                  isMine: isMine,
                                  text: m.text,
                                  badge: badge,
                                );
                              },
                            );
                          },
                        ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(16, 6, 8, 6),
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
                            onSubmitted: (_) => _sendMessage(),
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
                          onTap: _sending ? null : _sendMessage,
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
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
