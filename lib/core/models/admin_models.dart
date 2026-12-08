import 'package:cloud_firestore/cloud_firestore.dart';

import '../config/platform_config.dart';

enum AdminAppFilterStatus { pending, approved, rejected }

class AdminTechApplication {
  final String docId;
  final String name;
  final String phone;
  final String email;
  final String skill;
  final String years;
  final String area;
  final String idPhoto;
  final String? idDocumentPath;
  final String bio;
  final int hourlyRate;
  final AdminAppFilterStatus status;

  const AdminTechApplication({
    required this.docId,
    required this.name,
    required this.phone,
    required this.email,
    required this.skill,
    required this.years,
    required this.area,
    required this.idPhoto,
    this.idDocumentPath,
    this.bio = '',
    this.hourlyRate = 180,
    required this.status,
  });

  factory AdminTechApplication.fromDoc(QueryDocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    final rawStatus = (data['status'] ?? 'pending_approval')
        .toString()
        .toLowerCase();

    final AdminAppFilterStatus parsedStatus;
    if (rawStatus == 'approved' || rawStatus == 'active') {
      parsedStatus = AdminAppFilterStatus.approved;
    } else if (rawStatus == 'rejected') {
      parsedStatus = AdminAppFilterStatus.rejected;
    } else {
      parsedStatus = AdminAppFilterStatus.pending;
    }

    return AdminTechApplication(
      docId: doc.id,
      name: (data['fullName'] ?? data['name'] ?? 'Technician').toString(),
      phone: (data['phone'] ?? '').toString(),
      email: (data['email'] ?? '').toString(),
      skill: (data['skill'] ?? data['specialty'] ?? 'General').toString(),
      years: (data['years'] ?? 0).toString(),
      area: (data['area'] ?? '').toString(),
      idPhoto: (data['idPhotoName'] ?? data['idPhoto'] ?? 'N/A').toString(),
      idDocumentPath: data['idDocumentPath'] as String?,
      bio: (data['bio'] ?? '').toString(),
      hourlyRate: (data['hourlyRate'] as num?)?.toInt() ?? 180,
      status: parsedStatus,
    );
  }
}

class AdminDashboardMetrics {
  final int totalCustomers;
  final int totalTechnicians;
  final int activeJobs;
  final int completedJobs;
  final double totalRevenue;
  final double totalPlatformCommission;
  final String avgRating;
  final int satisfactionPct;
  final int ratedTechniciansCount;
  final Map<String, int> serviceCounts;
  final Map<String, int> areaCounts;

  const AdminDashboardMetrics({
    required this.totalCustomers,
    required this.totalTechnicians,
    required this.activeJobs,
    required this.completedJobs,
    required this.totalRevenue,
    required this.totalPlatformCommission,
    required this.avgRating,
    required this.satisfactionPct,
    required this.ratedTechniciansCount,
    required this.serviceCounts,
    required this.areaCounts,
  });

  factory AdminDashboardMetrics.fromSnapshots({
    required List<QueryDocumentSnapshot> usersDocs,
    required List<QueryDocumentSnapshot> techDocs,
    required List<QueryDocumentSnapshot> reqDocs,
  }) {
    final totalCustomers = usersDocs.where((d) {
      final data = d.data() as Map<String, dynamic>? ?? {};
      return (data['isClient'] as bool?) ??
          (data['role']?.toString() == 'client');
    }).length;

    final totalTechnicians = techDocs.isNotEmpty
        ? techDocs.where((d) {
            final data = d.data() as Map<String, dynamic>? ?? {};
            final s = data['status']?.toString().toLowerCase();
            return s == 'active' ||
                s == 'approved' ||
                (s == null && data['isDemoSeed'] == true);
          }).length
        : usersDocs.where((d) {
            final data = d.data() as Map<String, dynamic>? ?? {};
            return ((data['isTechnician'] as bool?) ?? false) &&
                data['accountStatus']?.toString() == 'active';
          }).length;

    int activeJobs = 0;
    int completedJobs = 0;
    double totalRevenue = 0;
    double totalCommission = 0;
    final Map<String, int> serviceCounts = {};
    final Map<String, int> areaCounts = {};

    for (final doc in reqDocs) {
      final data = doc.data() as Map<String, dynamic>? ?? {};
      final status = (data['status'] ?? '').toString().toLowerCase();
      final isDone = status == 'completed' || status == 'done';
      if (isDone) {
        completedJobs++;
      } else if (status != 'cancelled' && status != 'rejected') {
        activeJobs++;
      }

      if (isDone) {
        final price =
            (data['price'] as num?)?.toDouble() ??
            (data['proposedPrice'] as num?)?.toDouble() ??
            (data['totalAmount'] as num?)?.toDouble() ??
            0;
        totalRevenue += price;

        final storedComm = (data['commissionAmount'] as num?)?.toDouble();
        if (storedComm != null) {
          totalCommission += storedComm;
        } else if (price > 0) {
          totalCommission += PlatformConfig.calculateCommission(
            price.round(),
          ).commissionAmount;
        }
      }

      final service =
          (data['category'] ?? data['service'] ?? data['specialty'] ?? 'Other')
              .toString();
      serviceCounts[service] = (serviceCounts[service] ?? 0) + 1;

      final area = (data['area'] ?? data['address'] ?? data['location'] ?? '')
          .toString();
      if (area.isNotEmpty) {
        areaCounts[area] = (areaCounts[area] ?? 0) + 1;
      }
    }

    double ratingSum = 0;
    int ratingCount = 0;
    for (final doc in techDocs) {
      final data = dData(doc);
      final r = (data['rating'] as num?)?.toDouble();
      final cnt = (data['ratingCount'] as num?)?.toInt() ?? 0;
      if (r != null && r > 0 && cnt > 0) {
        ratingSum += r;
        ratingCount++;
      }
    }

    final avgRating = ratingCount > 0
        ? (ratingSum / ratingCount).toStringAsFixed(1)
        : '0.0';
    final satisfactionPct = ratingCount > 0
        ? ((ratingSum / (ratingCount * 5)) * 100).round()
        : 0;

    return AdminDashboardMetrics(
      totalCustomers: totalCustomers,
      totalTechnicians: totalTechnicians,
      activeJobs: activeJobs,
      completedJobs: completedJobs,
      totalRevenue: totalRevenue,
      totalPlatformCommission: totalCommission,
      avgRating: avgRating,
      satisfactionPct: satisfactionPct,
      ratedTechniciansCount: ratingCount,
      serviceCounts: serviceCounts,
      areaCounts: areaCounts,
    );
  }

  static Map<String, dynamic> dData(QueryDocumentSnapshot doc) =>
      doc.data() as Map<String, dynamic>? ?? {};
}
