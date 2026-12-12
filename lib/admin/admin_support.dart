import 'package:flutter/material.dart';

import '../core/services/support_service.dart';
import 'admin_home.dart';
import 'admin_theme.dart';
import 'admin_widgets.dart';

/// Admin -> Support & Complaints: view support tickets, read full history,
/// reply in real time, and mark tickets resolved/closed.
class AdminSupportPage extends StatefulWidget {
  final VoidCallback? onOpenMenu;

  const AdminSupportPage({super.key, this.onOpenMenu});

  @override
  State<AdminSupportPage> createState() => _AdminSupportPageState();
}

class _AdminSupportPageState extends State<AdminSupportPage> {
  String _statusFilter = 'all';

  BadgeTone _tone(String status) {
    switch (status) {
      case 'admin_replied':
      case 'closed':
        return BadgeTone.green;
      case 'awaiting_admin':
        return BadgeTone.red;
      default:
        return BadgeTone.amber;
    }
  }

  String _statusLabel(String status) {
    switch (status) {
      case 'awaiting_admin':
        return tr('Needs Reply', 'بانتظار الرد');
      case 'admin_replied':
        return tr('Replied', 'تم الرد');
      case 'closed':
        return tr('Closed', 'مغلقة');
      default:
        return tr('Open', 'مفتوحة');
    }
  }

  void _openTicketModal(SupportTicket ticket) {
    showDialog<void>(
      context: context,
      builder: (_) => _SupportTicketDialog(
        ticket: ticket,
        statusLabel: _statusLabel,
        tone: _tone,
      ),
    );
  }

  Widget _chip(String key, String label) {
    final selected = _statusFilter == key;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      showCheckmark: false,
      onSelected: (_) => setState(() => _statusFilter = key),
      labelStyle: aText(13, color: selected ? Colors.white : A.navy),
      selectedColor: A.navy,
      backgroundColor: Colors.white,
      side: const BorderSide(color: A.border),
    );
  }

  @override
  Widget build(BuildContext context) {
    final narrow = MediaQuery.of(context).size.width < 600;
    final pad = narrow ? 16.0 : 32.0;

    return StreamBuilder<List<SupportTicket>>(
      stream: SupportService.instance.watchAllTickets(),
      builder: (context, snap) {
        final all = snap.data ?? const [];
        final awaiting = all
            .where((t) => t.status == 'awaiting_admin' || t.status == 'open')
            .length;
        final replied = all.where((t) => t.status == 'admin_replied').length;
        final closed = all.where((t) => t.status == 'closed').length;

        final filtered = _statusFilter == 'all'
            ? all
            : all.where((t) => t.status == _statusFilter).toList();

        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(pad, 28, pad, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AdminPageHeader(
                title: tr('Customer Support', 'الدعم والشكاوى'),
                subtitle: tr(
                  'Respond to customer tickets escalated from the support bot',
                  'الرد على تذاكر الدعم المحولة من المساعد',
                ),
                onOpenMenu: widget.onOpenMenu,
              ),
              const SizedBox(height: 20),
              AutoFitGrid(
                minItemWidth: 170,
                children: [
                  KpiCard(
                    label: tr('Needs Reply', 'بانتظار الرد'),
                    value: '$awaiting',
                  ),
                  KpiCard(label: tr('Replied', 'تم الرد'), value: '$replied'),
                  KpiCard(label: tr('Closed', 'مغلقة'), value: '$closed'),
                ],
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _chip('all', '${tr('All', 'الكل')} (${all.length})'),
                  _chip('awaiting_admin', tr('Needs Reply', 'بانتظار الرد')),
                  _chip('admin_replied', tr('Replied', 'تم الرد')),
                  _chip('closed', tr('Closed', 'مغلقة')),
                ],
              ),
              const SizedBox(height: 16),
              if (snap.connectionState == ConnectionState.waiting)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (snap.hasError)
                AdminCard(
                  child: Text(
                    '${snap.error}',
                    style: aText(14, color: A.redText),
                  ),
                )
              else if (filtered.isEmpty)
                AdminCard(
                  child: Text(
                    tr('No support tickets yet.', 'لا توجد تذاكر دعم بعد.'),
                    style: aText(14, color: A.grey),
                  ),
                )
              else
                AutoFitGrid(
                  minItemWidth: 340,
                  children: [
                    for (final t in filtered)
                      AdminCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    t.userName,
                                    style: aText(16, weight: FontWeight.w800),
                                  ),
                                ),
                                AdminBadge(
                                  _statusLabel(t.status),
                                  tone: _tone(t.status),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              t.subject,
                              style: aText(14, weight: FontWeight.w700),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              t.lastMessage,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: aText(
                                13,
                                weight: FontWeight.w500,
                                color: A.grey,
                              ),
                            ),
                            const SizedBox(height: 12),
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton(
                                onPressed: () => _openTicketModal(t),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: A.navy,
                                  foregroundColor: Colors.white,
                                ),
                                child: Text(
                                  tr('Open & Reply', 'فتح المحادثة والرد'),
                                ),
                              ),
                            ),
                          ],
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

class _SupportTicketDialog extends StatefulWidget {
  const _SupportTicketDialog({
    required this.ticket,
    required this.statusLabel,
    required this.tone,
  });

  final SupportTicket ticket;
  final String Function(String) statusLabel;
  final BadgeTone Function(String) tone;

  @override
  State<_SupportTicketDialog> createState() => _SupportTicketDialogState();
}

class _SupportTicketDialogState extends State<_SupportTicketDialog> {
  final TextEditingController _replyCtrl = TextEditingController();
  bool _sending = false;
  bool _closing = false;

  @override
  void dispose() {
    _replyCtrl.dispose();
    super.dispose();
  }

  Future<void> _sendReply() async {
    final text = _replyCtrl.text.trim();
    if (text.isEmpty || _sending || _closing) return;

    setState(() => _sending = true);
    try {
      await SupportService.instance.replyAsAdmin(
        ticketId: widget.ticket.id,
        targetUserId: widget.ticket.userId,
        text: text,
      );
      if (mounted) _replyCtrl.clear();
    } catch (e) {
      if (mounted) showAdminToast(context, 'Error: $e');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _markClosed() async {
    if (_closing || _sending) return;
    final navigator = Navigator.of(context, rootNavigator: true);
    setState(() => _closing = true);

    try {
      await SupportService.instance.updateStatus(widget.ticket.id, 'closed');
      if (mounted) navigator.pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _closing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr('Failed to close ticket: $e', 'تعذر إغلاق التذكرة: $e'),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final ticket = widget.ticket;

    return AlertDialog(
      title: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  ticket.userName,
                  style: aText(17, weight: FontWeight.w800),
                ),
                Text(
                  '${ticket.subject} (${ticket.userId})',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: aText(12, weight: FontWeight.w500, color: A.grey),
                ),
              ],
            ),
          ),
          AdminBadge(
            widget.statusLabel(ticket.status),
            tone: widget.tone(ticket.status),
          ),
        ],
      ),
      content: SizedBox(
        width: 520,
        height: 420,
        child: Column(
          children: [
            Expanded(
              child: StreamBuilder<List<TicketMessage>>(
                stream: SupportService.instance.watchMessages(ticket.id),
                builder: (context, snap) {
                  final messages = snap.data ?? const [];
                  if (snap.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snap.hasError) {
                    return Center(
                      child: Text(
                        tr(
                          'Failed to load messages: ${snap.error}',
                          'تعذر تحميل الرسائل: ${snap.error}',
                        ),
                      ),
                    );
                  }
                  return ListView.separated(
                    itemCount: messages.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (_, i) {
                      final message = messages[i];
                      final isAdmin = message.senderRole == 'admin';
                      return Align(
                        alignment: isAdmin
                            ? AlignmentDirectional.centerEnd
                            : AlignmentDirectional.centerStart,
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: isAdmin ? A.navy : A.bg,
                            borderRadius: BorderRadius.circular(12),
                            border: isAdmin
                                ? null
                                : Border.all(color: A.border),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isAdmin
                                    ? tr('Admin', 'المشرف')
                                    : (message.senderRole == 'bot'
                                          ? tr('Bot', 'المساعد')
                                          : ticket.userName),
                                style: aText(
                                  11,
                                  weight: FontWeight.w800,
                                  color: isAdmin ? A.cyan : A.blue,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                message.text,
                                style: aText(
                                  13,
                                  weight: FontWeight.w500,
                                  color: isAdmin ? Colors.white : A.navy,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _replyCtrl,
                    maxLines: 2,
                    enabled: !_sending && !_closing,
                    decoration: InputDecoration(
                      hintText: tr('Write admin reply...', 'اكتب رد المشرف...'),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: _sending || _closing ? null : _sendReply,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: A.navy,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(84, 48),
                  ),
                  child: Text(tr('Reply', 'إرسال')),
                ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        if (ticket.status != 'closed')
          TextButton(
            onPressed: _closing || _sending ? null : _markClosed,
            child: Text(tr('Mark Closed', 'إغلاق التذكرة')),
          ),
        TextButton(
          onPressed: _closing
              ? null
              : () => Navigator.of(context, rootNavigator: true).pop(),
          child: Text(tr('Close', 'إغلاق')),
        ),
      ],
    );
  }
}
