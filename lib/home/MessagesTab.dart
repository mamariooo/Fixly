import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../core/l10n/app_strings.dart';
import '../core/models/booking.dart';
import '../core/services/booking_store.dart';
import '../core/services/support_service.dart';
import '../core/theme/app_colors.dart';
import '../main.dart';
import 'ai_chat_screen.dart';
import 'booking_chat_screen.dart';
import 'support_chat_screen.dart';

const Color _cyan = Color(0xFF14B8D6);
const Color _iconBg = Color(0xFFDCE9FF);
const Color _onlineText = Color(0xFF1B4FA8);

/// Messages Tab: Fixly AI + Real Support Tickets + Real Booking Chats.
class MessagesTab extends StatelessWidget {
  const MessagesTab({super.key});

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

  Widget _chatTile({
    required Widget leading,
    required String title,
    required String subtitle,
    Widget? trailing,
    VoidCallback? onTap,
    bool showDivider = true,
  }) {
    return Column(
      children: [
        InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 18),
            child: Row(
              children: [
                leading,
                const SizedBox(width: 18),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: _font(18, weight: FontWeight.w800)),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: _font(14, color: kGrey),
                      ),
                    ],
                  ),
                ),
                if (trailing != null) ...[const SizedBox(width: 8), trailing],
              ],
            ),
          ),
        ),
        if (showDivider)
          Divider(
            height: 1,
            thickness: 1,
            color: kBorder.withValues(alpha: 0.5),
          ),
      ],
    );
  }

  Widget _squareAvatar({required Color bg, required Widget child}) {
    return Container(
      width: 64,
      height: 64,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(18),
      ),
      child: child,
    );
  }

  Widget _circleAvatar({required Widget child}) {
    return Container(
      width: 64,
      height: 64,
      alignment: Alignment.center,
      decoration: const BoxDecoration(color: _iconBg, shape: BoxShape.circle),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    return ValueListenableBuilder<Locale>(
      valueListenable: appLocale,
      builder: (context, _, _) {
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                S.messages,
                style: _font(32, weight: FontWeight.w800),
              ),
              const SizedBox(height: 18),
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: kBorder.withValues(alpha: 0.7)),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    // 1. Fixly AI Assistant
                    _chatTile(
                      leading: _squareAvatar(
                        bg: kNavy,
                        child: const Icon(
                          Icons.auto_awesome,
                          color: _cyan,
                          size: 24,
                        ),
                      ),
                      title: 'Fixly AI',
                      subtitle: S.k('ai_assistant_sub'),
                      trailing: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: _iconBg,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          S.k('online'),
                          style: _font(
                            13,
                            weight: FontWeight.w700,
                            color: _onlineText,
                          ),
                        ),
                      ),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const AiChatScreen(),
                          ),
                        );
                      },
                    ),

                    // 2. Fixly Support (real bot + Admin ticket escalation)
                    if (uid == null)
                      _chatTile(
                        leading: _circleAvatar(
                          child: const Icon(
                            Icons.support_agent,
                            color: kBlue,
                            size: 28,
                          ),
                        ),
                        title: S.k('support_title'),
                        subtitle: S.k('support_sub'),
                        showDivider: false,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const SupportChatScreen(),
                            ),
                          );
                        },
                      )
                    else
                      StreamBuilder<List<SupportTicket>>(
                        stream: SupportService.instance.watchUserTickets(uid),
                        builder: (context, snap) {
                          final tickets = snap.data ?? const [];
                          final latest =
                              tickets.isNotEmpty ? tickets.first : null;
                          return _chatTile(
                            leading: _circleAvatar(
                              child: const Icon(
                                Icons.support_agent,
                                color: kBlue,
                                size: 28,
                              ),
                            ),
                            title: S.k('support_title'),
                            subtitle: latest != null
                                ? latest.lastMessage
                                : S.k('support_sub'),
                            trailing: latest != null &&
                                    latest.status == 'admin_replied'
                                ? Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFDDF3E6),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      S.t('Replied', 'تم الرد'),
                                      style: _font(
                                        11,
                                        weight: FontWeight.w800,
                                        color: const Color(0xFF14733A),
                                      ),
                                    ),
                                  )
                                : null,
                            showDivider: false,
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => SupportChatScreen(
                                    existingTicketId: latest?.id,
                                  ),
                                ),
                              );
                            },
                          );
                        },
                      ),
                  ],
                ),
              ),

              const SizedBox(height: 24),
              Text(
                S.t('Technician Conversations', 'محادثات الفنيين'),
                style: _font(18, weight: FontWeight.w800),
              ),
              const SizedBox(height: 12),

              // 3. Real Booking Chats from Firestore
              ListenableBuilder(
                listenable: BookingStore.instance,
                builder: (context, _) {
                  // One chat row per technician (latest booking wins).
                  final byTech = <String, Booking>{};
                  for (final b in BookingStore.instance.allForCurrentUser) {
                    final tid = b.technicianId;
                    if (tid == null || tid.isEmpty) continue;
                    final existing = byTech[tid];
                    if (existing == null ||
                        b.createdAt.isAfter(existing.createdAt)) {
                      byTech[tid] = b;
                    }
                  }
                  final chats = byTech.values.toList();

                  if (chats.isEmpty) {
                    return Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: kBorder.withValues(alpha: 0.7),
                        ),
                      ),
                      child: Column(
                        children: [
                          Text(
                            S.k('no_conversations'),
                            style: _font(16, weight: FontWeight.w700),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            S.k('no_conversations_sub'),
                            textAlign: TextAlign.center,
                            style: _font(13, color: kGrey),
                          ),
                        ],
                      ),
                    );
                  }

                  return Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(
                        color: kBorder.withValues(alpha: 0.7),
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      children: [
                        for (int i = 0; i < chats.length; i++)
                          Builder(
                            builder: (_) {
                              final b = chats[i];
                              final name =
                                  b.technicianName ??
                                  S.t('Technician', 'فني Fixly');
                              final initials = name
                                  .split(' ')
                                  .map((p) => p.isNotEmpty ? p[0] : '')
                                  .take(2)
                                  .join()
                                  .toUpperCase();
                              return _chatTile(
                                leading: _circleAvatar(
                                  child: Text(
                                    initials.isEmpty ? 'T' : initials,
                                    style: _font(
                                      18,
                                      weight: FontWeight.w800,
                                      color: _onlineText,
                                    ),
                                  ),
                                ),
                                title: name,
                                subtitle:
                                    '${S.categoryLabel(b.service)} · ${b.issue}',
                                showDivider: i < chats.length - 1,
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => BookingChatScreen(
                                        bookingId: b.id,
                                        peerName: name,
                                        peerUserId: b.technicianId,
                                        isSenderTechnician: false,
                                        subtitle: b.issue,
                                        clientId: b.clientId,
                                        technicianId: b.technicianId,
                                      ),
                                    ),
                                  );
                                },
                              );
                            },
                          ),
                      ],
                    ),
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }
}
