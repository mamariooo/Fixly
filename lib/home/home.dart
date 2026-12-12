import 'package:firebase_auth/firebase_auth.dart';
import 'package:fixly/core/models/booking.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../core/database/user_repository.dart';
import '../core/l10n/app_strings.dart';
import '../core/models/technician_model.dart';
import '../core/services/booking_store.dart';
import '../core/services/database_seeder.dart';
import '../core/services/notification_store.dart';
import '../core/theme/app_colors.dart';
import '../main.dart';
import 'AI_ImageAnalysis.dart';
import 'BookingsTab.dart';
import 'MessagesTab.dart';
import 'ProfileTab.dart';
import 'Services_screen.dart';
import 'ai_chat_screen.dart';
import 'nearby_technicians_screen.dart';
import 'notification_screen.dart';
import 'profile/service_history_screen.dart';
import 'voice_screen.dart';

const Color kCyanLabel = Color(0xFF14B8D6);
const Color kNavyLight = Color(0xFF1C3358);
const Color kIconBg = Color(0xFFDCE9FF);
const Color kGreenBg = Color(0xFFDDF3E6);
const Color kGreenText = Color(0xFF14733A);

TextStyle _homeFont(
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

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _index = 0;
  final List<Widget> _pages = const [
    HomeTab(),
    ServicesTab(),
    BookingsTab(),
    MessagesTab(),
    ProfileTab(),
  ];

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Locale>(
      valueListenable: appLocale,
      builder: (context, _, _) {
        return Scaffold(
          backgroundColor: kBg,
          body: SafeArea(
            bottom: false,
            child: IndexedStack(index: _index, children: _pages),
          ),
          bottomNavigationBar: _BottomNav(
            currentIndex: _index,
            onTap: (i) => setState(() => _index = i),
          ),
        );
      },
    );
  }
}

class _BottomNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const _BottomNav({required this.currentIndex, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final items = [
      (Icons.home_outlined, S.home),
      (Icons.grid_view_rounded, S.services),
      (Icons.calendar_today_outlined, S.bookings),
      (Icons.chat_bubble_outline, S.messages),
      (Icons.person_outline, S.profile),
    ];
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: kBorder, width: 0.8)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            children: List.generate(items.length, (i) {
              final selected = i == currentIndex;
              final color = selected ? kNavy : kGrey;
              return Expanded(
                child: InkWell(
                  onTap: () => onTap(i),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(items[i].$1, color: color, size: 26),
                        const SizedBox(height: 6),
                        Text(
                          items[i].$2,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: _homeFont(
                            12,
                            weight: selected
                                ? FontWeight.w800
                                : FontWeight.w600,
                            color: color,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

class HomeTab extends StatefulWidget {
  const HomeTab({super.key});

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  final UserRepository _userRepo = UserRepository();
  String _userName = '';
  String _location = '';
  List<TechnicianModel> _recommendedTechs = [];
  bool _loadingTechs = true;

  @override
  void initState() {
    super.initState();
    _loadUser();
    _loadTechnicians();
  }

  Future<void> _loadTechnicians() async {
    try {
      final list = await DatabaseSeeder.instance.getTechnicians(
        onlyAvailable: true,
      );
      list.sort((a, b) => b.rating.compareTo(a.rating));
      if (!mounted) return;
      setState(() {
        _recommendedTechs = list;
        _loadingTechs = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingTechs = false);
    }
  }

  Future<void> _loadUser() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    if (user.displayName != null && user.displayName!.trim().isNotEmpty) {
      setState(() => _userName = user.displayName!.trim());
    }

    final appUser = await _userRepo.getUserById(user.uid);
    if (!mounted || appUser == null) return;

    setState(() {
      if (appUser.fullName.trim().isNotEmpty) {
        _userName = appUser.fullName.trim();
      }
      if (appUser.area != null && appUser.area!.trim().isNotEmpty) {
        _location = appUser.area!.trim();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appLocale,
      builder: (context, _) => _buildHomeContent(context),
    );
  }

  Widget _buildHomeContent(BuildContext context) {
    final displayName = _userName.isNotEmpty
        ? _userName
        : S.t('Client', 'عميلنا العزيز');
    final displayLoc = _location.isNotEmpty
        ? _location
        : S.t('Cairo', 'القاهرة');

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Header(userName: displayName, location: displayLoc),
          const SizedBox(height: 24),
          _AiCard(),
          const SizedBox(height: 28),
          _SectionTitle(
            title: S.k('popular_services'),
            action: S.k('see_all'),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ServicesScreen()),
              );
            },
          ),
          const SizedBox(height: 14),
          _PopularServices(),
          const SizedBox(height: 28),
          _SectionTitle(
            title: S.k('recent_services'),
            action: S.k('history'),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ServiceHistoryScreen()),
              );
            },
          ),
          const SizedBox(height: 14),
          ListenableBuilder(
            listenable: BookingStore.instance,
            builder: (context, _) {
              final past = BookingStore.instance.past;
              if (past.isEmpty) {
                return Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: _cardDecoration(),
                  child: Text(
                    S.k('no_past_services'),
                    style: _homeFont(15, color: kGrey),
                  ),
                );
              }
              final b = past.first;
              final date = '${b.createdAt.day}/${b.createdAt.month}';
              final price = b.price != null ? ' · ${b.price} ${S.egp}' : '';
              return _RecentServiceCard(
                icon: b.icon,
                title: b.issue.isEmpty ? S.categoryLabel(b.service) : b.issue,
                subtitle: '${S.categoryLabel(b.service)} · $date$price',
                status: b.status.localizedLabel,
              );
            },
          ),
          const SizedBox(height: 28),
          _SectionTitle(
            title: S.k('recommended_techs'),
            action: S.k('see_all'),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const NearbyTechniciansScreen(),
                ),
              );
            },
          ),
          const SizedBox(height: 14),
          if (_loadingTechs)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: CircularProgressIndicator(),
              ),
            )
          else if (_recommendedTechs.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: _cardDecoration(),
              child: Text(
                S.t(
                  'No available verified technicians yet.',
                  'لا يوجد فنيون معتمدون متاحون حالياً.',
                ),
                style: _homeFont(14, color: kGrey),
              ),
            )
          else
            ..._recommendedTechs
                .take(3)
                .map(
                  (tech) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _TechnicianCard(
                      initials: tech.name
                          .split(' ')
                          .map((p) => p.isNotEmpty ? p[0] : '')
                          .take(2)
                          .join(),
                      photoUrl: tech.photoUrl,
                      name: tech.name,
                      subtitle:
                          '${S.categoryLabel(tech.specialty)} · ${tech.ratingCount > 0 ? '${tech.rating.toStringAsFixed(1)} ★' : S.t('New', 'جديد')} · ${tech.area}',
                      badgeText: tech.isExpert
                          ? S.t('Expert', 'خبير')
                          : S.t('Verified', 'معتمد'),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => NearbyTechniciansScreen(
                              initialCategory: tech.specialty,
                              initialTechnicianId: tech.id,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final String userName;
  final String location;

  const _Header({required this.userName, required this.location});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${S.k('good_morning')}، $userName',
                style: _homeFont(24, weight: FontWeight.w800),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  const Icon(
                    Icons.location_on_outlined,
                    color: kGrey,
                    size: 18,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      '${S.k('current_location')} · $location',
                      overflow: TextOverflow.ellipsis,
                      style: _homeFont(14, color: kGrey),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        ListenableBuilder(
          listenable: NotificationStore.instance,
          builder: (context, _) {
            final unread = NotificationStore.instance.unreadCount(
              NotificationAudience.customer,
            );
            return InkWell(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const NotificationsScreen(
                      audience: NotificationAudience.customer,
                    ),
                  ),
                );
              },
              borderRadius: BorderRadius.circular(16),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: kBorder.withValues(alpha: 0.6)),
                    ),
                    child: const Icon(
                      Icons.notifications_none,
                      color: kNavy,
                      size: 26,
                    ),
                  ),
                  if (unread > 0)
                    Positioned(
                      top: 13,
                      right: 14,
                      child: Container(
                        width: 9,
                        height: 9,
                        decoration: const BoxDecoration(
                          color: Color(0xFFE5322D),
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}

class _AiCard extends StatefulWidget {
  const _AiCard();

  @override
  State<_AiCard> createState() => _AiCardState();
}

class _AiCardState extends State<_AiCard> {
  final _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _openChat([String? text]) {
    final t = (text ?? '').trim();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AiChatScreen(initialMessage: t.isEmpty ? null : t),
      ),
    );
    _ctrl.clear();
  }

  Future<void> _openVoice() async {
    final text = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => const VoiceScreen()),
    );
    if (text != null && mounted) _openChat(text);
  }

  Widget _actionButton(IconData icon, String label, VoidCallback onTap) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          height: 56,
          decoration: BoxDecoration(
            color: kNavyLight,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: Colors.white, size: 22),
              const SizedBox(width: 10),
              Text(
                label,
                style: _homeFont(
                  16,
                  weight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(26),
      decoration: BoxDecoration(
        color: kNavy,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'FIXLY AI',
            style: GoogleFonts.manrope(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.4,
              color: kCyanLabel,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            S.k('what_help_with'),
            style: _homeFont(24, weight: FontWeight.w800, color: Colors.white),
          ),
          const SizedBox(height: 18),
          Container(
            height: 76,
            padding: const EdgeInsetsDirectional.only(start: 22, end: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _ctrl,
                    textInputAction: TextInputAction.send,
                    onSubmitted: _openChat,
                    style: _homeFont(17),
                    decoration: InputDecoration(
                      border: InputBorder.none,
                      hintText: S.k('describe_problem_hint'),
                      hintStyle: _homeFont(16, color: kGrey),
                    ),
                  ),
                ),
                InkWell(
                  onTap: () => _openChat(_ctrl.text),
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      color: kNavy,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.near_me_outlined,
                      color: Colors.white,
                      size: 24,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _actionButton(Icons.mic_none, S.k('voice'), _openVoice),
              const SizedBox(width: 14),
              _actionButton(Icons.photo_camera_outlined, S.k('image'), () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const AiImageAnalysisScreen(),
                  ),
                );
              }),
            ],
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  final String? action;
  final VoidCallback? onTap;

  const _SectionTitle({required this.title, this.action, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: _homeFont(22, weight: FontWeight.w800),
          ),
        ),
        if (action != null) ...[
          const SizedBox(width: 12),
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 10,
                ),
                child: Text(
                  action!,
                  style: _homeFont(16, weight: FontWeight.w700, color: kBlue),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _IconBox extends StatelessWidget {
  final IconData icon;
  const _IconBox(this.icon);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 72,
      height: 72,
      decoration: BoxDecoration(
        color: kIconBg,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Icon(icon, color: kBlue, size: 28),
    );
  }
}

class _PopularServices extends StatelessWidget {
  const _PopularServices();

  static const _services = [
    (Icons.bolt, 'Electrical'),
    (Icons.water_drop_outlined, 'Plumbing'),
    (Icons.ac_unit, 'Air Conditioning'),
    (Icons.hardware, 'Carpentry'),
    (Icons.format_paint_outlined, 'Painting'),
  ];

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 162,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _services.length,
        separatorBuilder: (_, _) => const SizedBox(width: 14),
        itemBuilder: (context, i) {
          final cat = _services[i].$2;
          return InkWell(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => NearbyTechniciansScreen(initialCategory: cat),
                ),
              );
            },
            borderRadius: BorderRadius.circular(20),
            child: Container(
              width: 146,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: kBorder.withValues(alpha: 0.7)),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _IconBox(_services[i].$1),
                  const SizedBox(height: 12),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Text(
                      S.categoryLabel(cat),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _homeFont(15, weight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final String text;
  const _Chip(this.text);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: kGreenBg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: _homeFont(13, weight: FontWeight.w800, color: kGreenText),
      ),
    );
  }
}

BoxDecoration _cardDecoration() => BoxDecoration(
  color: Colors.white,
  borderRadius: BorderRadius.circular(20),
  border: Border.all(color: kBorder.withValues(alpha: 0.7)),
);

class _RecentServiceCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String status;

  const _RecentServiceCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.status,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _cardDecoration(),
      child: Row(
        children: [
          Container(
            width: 66,
            height: 66,
            decoration: BoxDecoration(
              color: kIconBg,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(icon, color: kBlue, size: 26),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _homeFont(18, weight: FontWeight.w800),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _homeFont(14, color: kGrey),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          _Chip(status),
        ],
      ),
    );
  }
}

class _TechnicianCard extends StatelessWidget {
  final String initials;
  final String? photoUrl;
  final String name;
  final String subtitle;
  final String badgeText;
  final VoidCallback? onTap;

  const _TechnicianCard({
    required this.initials,
    this.photoUrl,
    required this.name,
    required this.subtitle,
    required this.badgeText,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: _cardDecoration(),
        child: Row(
          children: [
            CircleAvatar(
              radius: 32,
              backgroundColor: kIconBg,
              backgroundImage: photoUrl != null && photoUrl!.startsWith('http')
                  ? NetworkImage(photoUrl!)
                  : null,
              child: photoUrl == null || !photoUrl!.startsWith('http')
                  ? Text(
                      initials,
                      style: _homeFont(20, weight: FontWeight.w700),
                    )
                  : null,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          name,
                          overflow: TextOverflow.ellipsis,
                          style: _homeFont(19, weight: FontWeight.w800),
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(
                        Icons.verified_user_outlined,
                        color: kBlue,
                        size: 20,
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _homeFont(14, color: kGrey),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            _Chip(badgeText),
          ],
        ),
      ),
    );
  }
}
