import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../core/database/firestore_paths.dart';
import '../../core/database/user_repository.dart';
import '../../core/l10n/app_strings.dart';
import '../../main.dart' show appLocale;
import 'Earnings.dart';
import 'History.dart';
import 'Profile.dart';
import 'technician_theme.dart';
import 'widgets/technician_home_body.dart';

class TechnicianHomeScreen extends StatefulWidget {
  const TechnicianHomeScreen({super.key});

  @override
  State<TechnicianHomeScreen> createState() => _TechnicianHomeScreenState();
}

class _TechnicianHomeScreenState extends State<TechnicianHomeScreen> {
  final UserRepository _userRepo = UserRepository();

  bool isOnline = true;
  int tabIndex = 0;

  String _techName = '';
  String _techArea = '';

  @override
  void initState() {
    super.initState();
    _loadTechnicianProfile();
  }

  Future<void> _loadTechnicianProfile() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    if (user.displayName != null && user.displayName!.trim().isNotEmpty) {
      setState(() => _techName = user.displayName!.trim());
    }

    final appUser = await _userRepo.getUserById(user.uid);
    if (!mounted || appUser == null) return;

    setState(() {
      if (appUser.fullName.trim().isNotEmpty) {
        _techName = appUser.fullName.trim();
      }
      if (appUser.area != null && appUser.area!.trim().isNotEmpty) {
        _techArea = appUser.area!.trim();
      }
    });
  }

  Future<void> _toggleOnlineStatus(bool value) async {
    setState(() => isOnline = value);
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    try {
      await FirebaseFirestore.instance
          .collection(FirestorePaths.technicianLocations)
          .doc(uid)
          .set({
            'isOnline': value,
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
      await FirebaseFirestore.instance
          .collection(FirestorePaths.technicianProfiles)
          .doc(uid)
          .set({
            'isAvailable': value,
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appLocale,
      builder: (context, _) {
        final pages = [
          TechnicianHomeBody(
            technicianName: _techName.isEmpty
                ? S.t('Fixly technician', 'فني Fixly')
                : _techName,
            technicianArea: _techArea.isEmpty
                ? S.t('Service area not set', 'لم تحدد منطقة الخدمة')
                : _techArea,
            isOnline: isOnline,
            onToggleOnline: _toggleOnlineStatus,
          ),
          JobsTab(),
          TechnicianEarningsScreen(),
          TechnicianProfileScreen(),
        ];

        return Directionality(
          textDirection: S.isAr ? TextDirection.rtl : TextDirection.ltr,
          child: Scaffold(
            backgroundColor: kBg,
            body: IndexedStack(index: tabIndex, children: pages),
            bottomNavigationBar: BottomNavigationBar(
              currentIndex: tabIndex,
              onTap: (index) => setState(() => tabIndex = index),
              type: BottomNavigationBarType.fixed,
              backgroundColor: Colors.white,
              selectedItemColor: kNavy,
              unselectedItemColor: kGrey,
              selectedLabelStyle: techTextStyle(12, FontWeight.w800, kNavy),
              unselectedLabelStyle: techTextStyle(12, FontWeight.w600, kGrey),
              items: [
                BottomNavigationBarItem(
                  icon: const Icon(Icons.home_outlined),
                  activeIcon: const Icon(Icons.home),
                  label: S.t('Home', 'الرئيسية'),
                ),
                BottomNavigationBarItem(
                  icon: const Icon(Icons.calendar_today_outlined),
                  activeIcon: const Icon(Icons.calendar_today),
                  label: S.t('Jobs', 'الشغل'),
                ),
                BottomNavigationBarItem(
                  icon: const Icon(Icons.payments_outlined),
                  activeIcon: const Icon(Icons.payments),
                  label: S.t('Earnings', 'الأرباح'),
                ),
                BottomNavigationBarItem(
                  icon: const Icon(Icons.person_outline),
                  activeIcon: const Icon(Icons.person),
                  label: S.t('Profile', 'حسابي'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
