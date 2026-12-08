import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../config/platform_config.dart';
import '../database/firestore_paths.dart';
import '../models/technician_model.dart';

/// Technician directory loader & optional debug-only demo seeder.
///
/// Production rule:
/// - Never creates fake approved technicians in production automatically.
/// - Queries actual approved & available technicians from Firestore
///   (`technicianProfiles`). Does not fabricate results when none match.
class DatabaseSeeder {
  DatabaseSeeder._();
  static final DatabaseSeeder instance = DatabaseSeeder._();

  static final List<TechnicianModel> demoTechnicians = [
    const TechnicianModel(
      id: 'tech_ahmed_ac',
      name: 'أحمد حسن',
      specialty: 'Air Conditioning',
      phone: '01012345671',
      rating: 4.9,
      ratingCount: 142,
      distanceKm: 1.2,
      isExpert: true,
      hourlyRate: 250,
      area: 'مدينة نصر، القاهرة',
      bio: 'خبير تكييفات وتبريد خبرة 15 عاماً في صيانة وتركيب كافة أنواع التكييفات.',
      isAvailable: true,
      latitude: 30.0626,
      longitude: 31.3368,
      matchPercentage: 0,
      matchReason: '',
    ),
    const TechnicianModel(
      id: 'tech_mahmoud_plumb',
      name: 'محمود إبراهيم',
      specialty: 'Plumbing',
      phone: '01112345672',
      rating: 4.8,
      ratingCount: 98,
      distanceKm: 2.5,
      isExpert: true,
      hourlyRate: 200,
      area: 'المعادي، القاهرة',
      bio: 'سباك محترف متخصص في كشف التسريبات المخفية وصيانة شبكات التغذية والصرف.',
      isAvailable: true,
      latitude: 29.9602,
      longitude: 31.2569,
      matchPercentage: 0,
      matchReason: '',
    ),
    const TechnicianModel(
      id: 'tech_mohamed_elec',
      name: 'محمد علي',
      specialty: 'Electrical',
      phone: '01212345673',
      rating: 4.7,
      ratingCount: 76,
      distanceKm: 3.1,
      isExpert: false,
      hourlyRate: 150,
      area: 'الدقي، الجيزة',
      bio: 'فني كهرباء منازل لصيانة الأعطال السريعة وتركيب المفاتيح والإضاءة.',
      isAvailable: true,
      latitude: 30.0385,
      longitude: 31.2119,
      matchPercentage: 0,
      matchReason: '',
    ),
    const TechnicianModel(
      id: 'tech_tamer_appliance',
      name: 'تامر السيد',
      specialty: 'Appliances',
      phone: '01098765431',
      rating: 4.9,
      ratingCount: 110,
      distanceKm: 4.2,
      isExpert: true,
      hourlyRate: 220,
      area: 'مصر الجديدة، القاهرة',
      bio: 'صيانة وتصليح جميع موديلات الغسالات الأوتوماتيك والثلاجات والميكروويف.',
      isAvailable: true,
      latitude: 30.0914,
      longitude: 31.3239,
      matchPercentage: 0,
      matchReason: '',
    ),
    const TechnicianModel(
      id: 'tech_karim_carpenter',
      name: 'كريم سامي',
      specialty: 'Carpentry',
      phone: '01512345675',
      rating: 4.6,
      ratingCount: 54,
      distanceKm: 5.0,
      isExpert: false,
      hourlyRate: 140,
      area: 'السادس من أكتوبر',
      bio: 'نجار أبواب وشبابيك ومطابخ وصيانة الكوالين والمفصلات.',
      isAvailable: true,
      latitude: 29.9723,
      longitude: 30.9548,
      matchPercentage: 0,
      matchReason: '',
    ),
    const TechnicianModel(
      id: 'tech_hossam_elec_expert',
      name: 'حسام عادل',
      specialty: 'Electrical',
      phone: '01011223344',
      rating: 4.9,
      ratingCount: 135,
      distanceKm: 2.1,
      isExpert: true,
      hourlyRate: 280,
      area: 'التجمع، القاهرة الجديدة',
      bio: 'مهندس فني خبير شبكات ولوحات كهرباء رئيسية ومعالجة الأحمال الزائدة.',
      isAvailable: true,
      latitude: 30.0263,
      longitude: 31.4913,
      matchPercentage: 0,
      matchReason: '',
    ),
  ];

  /// Fetches approved, available technicians from Firestore `technicianProfiles`.
  ///
  /// Compatible with both new records (status field) and legacy records that
  /// may only have isAvailable / isExpert / isDemoSeed. Does not invent data
  /// when the collection is empty.
  Future<List<TechnicianModel>> getTechnicians({
    bool onlyAvailable = true,
  }) async {
    // Prefer server-side filtering when possible. Fall back to broader fetch
    // for legacy documents that may not have a consistent `status` field.
    Query<Map<String, dynamic>> query = FirebaseFirestore.instance
        .collection(FirestorePaths.technicianProfiles)
        .limit(200);

    final snap = await query.get();

    final visible = snap.docs.where((d) {
      final data = d.data();
      final status = data['status']?.toString().toLowerCase();
      final isDemo = data['isDemoSeed'] == true;
      final isApprovedFlag = data['isApproved'] == true;

      // Accept:
      // - status == active / approved
      // - legacy demo seeds
      // - records explicitly marked isApproved == true
      // - records with no status but clearly present as technician profiles
      //   (legacy data that pre-dates the status field)
      final approved = status == 'active' ||
          status == 'approved' ||
          isDemo ||
          isApprovedFlag ||
          (status == null && data['name'] != null);

      // Explicitly exclude known non-active states.
      if (status == 'pending' ||
          status == 'rejected' ||
          status == 'suspended' ||
          status == 'inactive') {
        return false;
      }
      if (!approved) return false;

      if (onlyAvailable && !(data['isAvailable'] as bool? ?? true)) {
        return false;
      }
      return true;
    });

    return visible.map((d) => TechnicianModel.fromMap(d.data(), d.id)).toList();
  }

  /// Seeds demo technicians ONLY in debug mode when `ENABLE_DEMO_SEED=true`.
  Future<void> seedIfNeeded() async {
    if (!kDebugMode || !PlatformConfig.enableDemoSeed) return;
    try {
      final collection = FirebaseFirestore.instance
          .collection(FirestorePaths.technicianProfiles);
      final snap = await collection.limit(1).get();
      if (snap.docs.isEmpty) {
        for (final tech in demoTechnicians) {
          final map = tech.toMap();
          map['status'] = 'active';
          map['isDemoSeed'] = true;
          map['updatedAt'] = FieldValue.serverTimestamp();
          await collection.doc(tech.id).set(map, SetOptions(merge: true));
        }
      }
    } catch (e) {
      debugPrint('Demo seeding skipped: $e');
    }
  }
}
