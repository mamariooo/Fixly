import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../core/database/firestore_paths.dart';
import '../core/l10n/app_strings.dart';
import '../core/services/ai_guard_and_heuristics.dart';
import '../core/theme/app_colors.dart';
import '../main.dart';
import 'ai_chat_screen.dart';

const Color _iconBg = Color(0xFFDCE9FF);

class ServicesScreen extends StatelessWidget {
  const ServicesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(
        backgroundColor: kBg,
        elevation: 0,
        iconTheme: const IconThemeData(color: kNavy),
      ),
      body: const SafeArea(child: ServicesTab()),
    );
  }
}

class ServicesTab extends StatefulWidget {
  const ServicesTab({super.key});

  @override
  State<ServicesTab> createState() => _ServicesTabState();
}

class _ServicesTabState extends State<ServicesTab> {
  static const List<(IconData, String)> _services = [
    (Icons.bolt, 'Electrical'),
    (Icons.water_drop_outlined, 'Plumbing'),
    (Icons.ac_unit, 'Air Conditioning'),
    (Icons.hardware, 'Carpentry'),
    (Icons.auto_awesome_outlined, 'Cleaning'),
    (Icons.brush_outlined, 'Painting'),
    (Icons.settings_outlined, 'Appliances'),
    (Icons.more_horiz, 'Other'),
  ];

  final Set<String> _checkingServices = {};

  Future<void> _openChat(BuildContext context, {String? serviceName}) async {
    if (serviceName != null && !_checkingServices.add(serviceName)) return;
    if (serviceName != null && mounted) setState(() {});

    try {
      if (serviceName != null) {
        final snapshot = await FirebaseFirestore.instance
            .collection(FirestorePaths.technicianProfiles)
            .get();
        final requestedCategory = AiGuardAndHeuristics.normalizeCategory(
          serviceName,
        );
        final hasAvailableTechnician = snapshot.docs.any((doc) {
          final data = doc.data();
          final status = data['status'] as String?;
          final isApproved =
              status == null || status == 'active' || status == 'approved';
          final isAvailable = data['isAvailable'] as bool? ?? true;
          final specialty = data['specialty'] as String? ?? '';
          return isApproved &&
              isAvailable &&
              specialty.trim().isNotEmpty &&
              AiGuardAndHeuristics.normalizeCategory(specialty) ==
                  requestedCategory;
        });

        if (!context.mounted) return;
        if (!hasAvailableTechnician) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(
                  S.t(
                    'No technicians are currently available for ${S.categoryLabel(serviceName)}.',
                    'لا يوجد فنيون متاحون حالياً لخدمة ${S.categoryLabel(serviceName)}.',
                  ),
                ),
              ),
            );
          return;
        }
      }

      if (!context.mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => AiChatScreen(
            initialMessage: serviceName == null
                ? null
                : S.t(
                    'I need help with $serviceName.',
                    'أحتاج مساعدة في خدمة ${S.categoryLabel(serviceName)}.',
                  ),
            forcedSpecialties: serviceName == null
                ? null
                : <String>[serviceName],
          ),
        ),
      );
    } catch (error) {
      debugPrint('Failed to check technician availability: $error');
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              S.t(
                'Could not check technician availability. Please try again.',
                'تعذر التحقق من توفر الفنيين. يرجى المحاولة مرة أخرى.',
              ),
            ),
          ),
        );
    } finally {
      if (serviceName != null) {
        _checkingServices.remove(serviceName);
        if (mounted) setState(() {});
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Locale>(
      valueListenable: appLocale,
      builder: (context, _, _) {
        final font = S.isAr ? 'Cairo' : 'Manrope';
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                S.k('all_services'),
                style: GoogleFonts.getFont(
                  font,
                  fontSize: 32,
                  fontWeight: FontWeight.w800,
                  color: kNavy,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                S.k('pick_service_sub'),
                style: GoogleFonts.getFont(font, fontSize: 17, color: kGrey),
              ),
              const SizedBox(height: 20),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _services.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 1.0,
                ),
                itemBuilder: (context, i) {
                  final item = _services[i];
                  final isChecking = _checkingServices.contains(item.$2);
                  return InkWell(
                    onTap: isChecking
                        ? null
                        : () => _openChat(context, serviceName: item.$2),
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: kBorder.withValues(alpha: 0.7),
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox(
                            width: 56,
                            height: 56,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                Container(
                                  width: 56,
                                  height: 56,
                                  decoration: BoxDecoration(
                                    color: _iconBg,
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: Icon(item.$1, color: kBlue, size: 24),
                                ),
                                if (isChecking)
                                  Container(
                                    width: 56,
                                    height: 56,
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(
                                        alpha: 0.8,
                                      ),
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    child: const Padding(
                                      padding: EdgeInsets.all(17),
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: Text(
                              S.categoryLabel(item.$2),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.getFont(
                                font,
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: kNavy,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 28),
              SizedBox(
                width: double.infinity,
                height: 60,
                child: ElevatedButton(
                  onPressed: () => _openChat(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kNavy,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  child: Text(
                    S.k('describe_problem_hint'),
                    style: GoogleFonts.getFont(
                      font,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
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
