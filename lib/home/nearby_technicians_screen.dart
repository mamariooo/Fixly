import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../core/l10n/app_strings.dart';
import '../core/models/technician_model.dart';
import '../core/services/booking_store.dart';
import '../core/services/database_seeder.dart';
import '../core/services/fixly_ai_service.dart';
import '../core/services/profile_store.dart';
import '../core/theme/app_colors.dart';
import '../core/utils/address_dialog.dart';
import '../main.dart';

class NearbyTechniciansScreen extends StatefulWidget {
  const NearbyTechniciansScreen({
    super.key,
    this.initialCategory,
    this.problemDiagnosis,
    this.initialTechnicianId,
  });

  final String? initialCategory;
  final String? problemDiagnosis;
  final String? initialTechnicianId;

  @override
  State<NearbyTechniciansScreen> createState() =>
      _NearbyTechniciansScreenState();
}

class _NearbyTechniciansScreenState extends State<NearbyTechniciansScreen> {
  List<TechnicianModel> _allTechnicians = [];
  bool _isLoading = true;
  String? _loadError;
  String _selectedCategory = 'All';
  String _sortBy = 'ai';
  bool _isSending = false;

  static const List<String> _categories = [
    'All',
    'Air Conditioning',
    'Plumbing',
    'Electrical',
    'Appliances',
    'Carpentry',
  ];

  TextStyle _font(
    double size, {
    FontWeight weight = FontWeight.w500,
    Color color = kNavy,
    double? height,
  }) {
    return GoogleFonts.getFont(
      S.isAr ? 'Cairo' : 'Manrope',
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
    );
  }

  @override
  void initState() {
    super.initState();
    if (widget.initialCategory != null) {
      _selectedCategory = widget.initialCategory!;
    }
    _loadTechnicians();
  }

  Future<void> _loadTechnicians() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
    });
    try {
      final list = await DatabaseSeeder.instance.getTechnicians(
        onlyAvailable: true,
      );
      if (!mounted) return;
      setState(() {
        _allTechnicians = list;
        _isLoading = false;
      });

      final id = widget.initialTechnicianId;
      if (id != null) {
        for (final t in list) {
          if (t.id == id) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) _showTechnicianDetails(t);
            });
            break;
          }
        }
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _loadError = e.toString();
      });
    }
  }

  List<TechnicianModel> get _filteredTechnicians {
    var list = List<TechnicianModel>.from(_allTechnicians);

    if (_selectedCategory != 'All') {
      final norm = FixlyAiService.normalizeCategory(_selectedCategory);
      list = list
          .where((t) => FixlyAiService.normalizeCategory(t.specialty) == norm)
          .toList();
    }

    switch (_sortBy) {
      case 'distance':
        list.sort((a, b) => a.distanceKm.compareTo(b.distanceKm));
        break;
      case 'rating':
        list.sort((a, b) => b.rating.compareTo(a.rating));
        break;
      case 'expert':
        list = list.where((t) => t.isExpert).toList();
        list.sort((a, b) => b.rating.compareTo(a.rating));
        break;
      case 'ai':
      default:
        list.sort((a, b) => b.rating.compareTo(a.rating));
        break;
    }

    return list;
  }

  void _showTechnicianDetails(TechnicianModel tech) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  CircleAvatar(
                    radius: 36,
                    backgroundColor: const Color(0xFFDCE9FF),
                    backgroundImage:
                        tech.photoUrl != null &&
                            tech.photoUrl!.startsWith('http')
                        ? NetworkImage(tech.photoUrl!)
                        : null,
                    child:
                        tech.photoUrl == null ||
                            !tech.photoUrl!.startsWith('http')
                        ? Text(
                            tech.name
                                .split(' ')
                                .map((p) => p.isNotEmpty ? p[0] : '')
                                .take(2)
                                .join(),
                            style: _font(24, weight: FontWeight.w800),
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
                                tech.name,
                                style: _font(22, weight: FontWeight.w800),
                              ),
                            ),
                            const SizedBox(width: 6),
                            const Icon(
                              Icons.verified_rounded,
                              color: Color(0xFF1D5FD8),
                              size: 20,
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          S.categoryLabel(tech.specialty),
                          style: _font(
                            15,
                            weight: FontWeight.w600,
                            color: kGrey,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(
                              Icons.star,
                              color: Color(0xFFF5B301),
                              size: 18,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              tech.ratingCount > 0
                                  ? '${tech.rating.toStringAsFixed(1)} (${tech.ratingCount} ${S.t('reviews', 'تقييم')})'
                                  : S.t('Newly verified', 'فني معتمد جديد'),
                              style: _font(14, weight: FontWeight.w700),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Text(
                S.k('about_tech'),
                style: _font(16, weight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              Text(
                tech.bio.isNotEmpty
                    ? tech.bio
                    : S.t(
                        'Verified Fixly technician serving ${tech.area}.',
                        'فني معتمد في Fixly يخدم منطقة ${tech.area}.',
                      ),
                style: _font(14, height: 1.4, color: kGrey),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        S.k('estimated_rate'),
                        style: _font(12, color: kGrey),
                      ),
                      Text(
                        '~${tech.hourlyRate} ${S.k('egp')}',
                        style: _font(
                          20,
                          weight: FontWeight.w800,
                          color: const Color(0xFF1F9D63),
                        ),
                      ),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(S.k('distance'), style: _font(12, color: kGrey)),
                      Text(
                        '${tech.distanceKm} ${S.k('km')}',
                        style: _font(20, weight: FontWeight.w800),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pop(ctx);
                    _requestThisTechnician(tech);
                  },
                  icon: const Icon(Icons.send_rounded, color: Colors.white),
                  label: Text(
                    S.t('Request This Technician', 'إرسال الطلب لهذا الفني'),
                    style: _font(
                      16,
                      weight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kNavy,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 0,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _requestThisTechnician(TechnicianModel tech) async {
    if (_isSending) return;
    final profile = ProfileStore.instance;

    String? address = profile.defaultAddress?.address;
    if (address == null) {
      address = await askAddress(context);
      if (address == null || !mounted) return;
      profile.addAddress(S.t('Home', 'المنزل'), address);
    }

    setState(() => _isSending = true);
    try {
      await BookingStore.instance.create(
        service: tech.specialty,
        issue:
            widget.problemDiagnosis ??
            S.t(
              'Service request: ${tech.specialty}',
              'طلب خدمة ${S.categoryLabel(tech.specialty)}',
            ),
        urgency: 'Medium',
        address: address,
        paymentMethod: 'Cash',
        technicianId: tech.id,
        technicianName: tech.name,
        technicianPhone: tech.phone,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            S.t(
              'Request sent to ${tech.name}',
              'تم إرسال الطلب إلى ${tech.name}',
            ),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            S.t('Failed to send request: $e', 'فشل إرسال الطلب: $e'),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  Widget _buildFilterChip(String key, String label) {
    final selected = _selectedCategory == key;
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 8),
      child: FilterChip(
        selected: selected,
        label: Text(label),
        labelStyle: _font(
          13,
          weight: selected ? FontWeight.w700 : FontWeight.w500,
          color: selected ? Colors.white : kNavy,
        ),
        selectedColor: kNavy,
        backgroundColor: Colors.white,
        side: BorderSide(color: selected ? kNavy : kBorder, width: 1),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        onSelected: (_) => setState(() => _selectedCategory = key),
      ),
    );
  }

  Widget _buildSortButton(String key, String label, IconData icon) {
    final selected = _sortBy == key;
    return InkWell(
      onTap: () => setState(() => _sortBy = key),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFDCE9FF) : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 16,
              color: selected ? const Color(0xFF1B4FA8) : kGrey,
            ),
            const SizedBox(width: 4),
            Text(
              label,
              style: _font(
                12,
                weight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? const Color(0xFF1B4FA8) : kGrey,
              ),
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
        final technicians = _filteredTechnicians;

        return Scaffold(
          backgroundColor: kBg,
          appBar: AppBar(
            backgroundColor: Colors.white,
            elevation: 0,
            iconTheme: const IconThemeData(color: kNavy),
            title: Text(
              S.k('nearby_technicians'),
              style: _font(20, weight: FontWeight.w800),
            ),
          ),
          body: Column(
            children: [
              Container(
                color: Colors.white,
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: _categories
                        .map(
                          (c) => _buildFilterChip(
                            c,
                            c == 'All' ? S.k('all') : S.categoryLabel(c),
                          ),
                        )
                        .toList(),
                  ),
                ),
              ),
              Container(
                color: Colors.white,
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildSortButton(
                        'ai',
                        S.k('ai_match'),
                        Icons.auto_awesome,
                      ),
                      const SizedBox(width: 6),
                      _buildSortButton(
                        'distance',
                        S.k('closest'),
                        Icons.near_me_outlined,
                      ),
                      const SizedBox(width: 6),
                      _buildSortButton(
                        'rating',
                        S.k('top_rated'),
                        Icons.star_border,
                      ),
                      const SizedBox(width: 6),
                      _buildSortButton(
                        'expert',
                        S.k('expert_only'),
                        Icons.workspace_premium_outlined,
                      ),
                    ],
                  ),
                ),
              ),
              Divider(height: 1, color: kBorder.withValues(alpha: 0.6)),
              Expanded(
                child: _isLoading
                    ? const Center(
                        child: CircularProgressIndicator(color: kNavy),
                      )
                    : _loadError != null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                S.t(
                                  'Unable to load technicians: $_loadError',
                                  'تعذر تحميل الفنيين: $_loadError',
                                ),
                                textAlign: TextAlign.center,
                                style: _font(14, color: kGrey),
                              ),
                              const SizedBox(height: 12),
                              ElevatedButton(
                                onPressed: _loadTechnicians,
                                child: Text(S.k('retry')),
                              ),
                            ],
                          ),
                        ),
                      )
                    : technicians.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            S.t(
                              'No available technicians found for this filter',
                              'لا يوجد فنيون متاحون في هذا التخصص حالياً',
                            ),
                            textAlign: TextAlign.center,
                            style: _font(16, color: kGrey),
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: technicians.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 14),
                        itemBuilder: (context, i) {
                          final tech = technicians[i];
                          return _TechnicianItemCard(
                            tech: tech,
                            onTap: () => _showTechnicianDetails(tech),
                            onRequest: () => _requestThisTechnician(tech),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _TechnicianItemCard extends StatelessWidget {
  const _TechnicianItemCard({
    required this.tech,
    required this.onTap,
    required this.onRequest,
  });

  final TechnicianModel tech;
  final VoidCallback onTap;
  final VoidCallback onRequest;

  @override
  Widget build(BuildContext context) {
    final font = S.isAr ? 'Cairo' : 'Manrope';
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: kBorder.withValues(alpha: 0.7)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.02),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: const Color(0xFFDCE9FF),
                  backgroundImage:
                      tech.photoUrl != null && tech.photoUrl!.startsWith('http')
                      ? NetworkImage(tech.photoUrl!)
                      : null,
                  child:
                      tech.photoUrl == null ||
                          !tech.photoUrl!.startsWith('http')
                      ? Text(
                          tech.name
                              .split(' ')
                              .map((p) => p.isNotEmpty ? p[0] : '')
                              .take(2)
                              .join(),
                          style: GoogleFonts.getFont(
                            font,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: kNavy,
                          ),
                        )
                      : null,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              tech.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.getFont(
                                font,
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                color: kNavy,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Icon(
                            Icons.verified,
                            color: Color(0xFF1D5FD8),
                            size: 18,
                          ),
                          if (tech.isExpert) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFF3D6),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                S.t('Expert', 'خبير معتمد'),
                                style: GoogleFonts.getFont(
                                  font,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: const Color(0xFF8A5300),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${S.categoryLabel(tech.specialty)} · ${tech.area}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.getFont(
                          font,
                          fontSize: 13,
                          color: kGrey,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 12,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.star,
                                color: Color(0xFFF5B301),
                                size: 16,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                tech.ratingCount > 0
                                    ? '${tech.rating.toStringAsFixed(1)} (${tech.ratingCount})'
                                    : S.t('New', 'جديد'),
                                style: GoogleFonts.getFont(
                                  font,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  color: kNavy,
                                ),
                              ),
                            ],
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.near_me_outlined,
                                color: kGrey,
                                size: 15,
                              ),
                              const SizedBox(width: 3),
                              Text(
                                '${tech.distanceKm} ${S.k('km')}',
                                style: GoogleFonts.getFont(
                                  font,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: kGrey,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: onRequest,
                  child: Text(
                    S.t('Request', 'طلب'),
                    style: GoogleFonts.getFont(
                      font,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: kBlue,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
