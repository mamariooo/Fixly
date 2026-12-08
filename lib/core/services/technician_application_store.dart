import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../database/firestore_paths.dart';
import '../models/app_user.dart';

enum ApplicationStatus { pending, approved, rejected }

class TechnicianApplication {
  TechnicianApplication({
    required this.id,
    required this.uid,
    required this.name,
    required this.phone,
    required this.email,
    required this.skill,
    required this.years,
    required this.area,
    required this.idPhotoName,
    this.idDocumentPath,
    this.bio = '',
    this.hourlyRate = 180,
    this.isExpert = false,
    this.rejectionReason,
    required this.createdAt,
    this.status = ApplicationStatus.pending,
  });

  final String id;
  final String uid;
  final String name;
  final String phone;
  final String email;
  final String skill;
  final String years;
  final String area;
  final String idPhotoName;
  final String? idDocumentPath;
  final String bio;
  final int hourlyRate;
  final bool isExpert;
  final String? rejectionReason;
  final DateTime createdAt;
  ApplicationStatus status;

  factory TechnicianApplication.fromMap(
    Map<String, dynamic> data,
    String docId,
  ) {
    final rawStatus = (data['status'] ?? 'pending_approval')
        .toString()
        .toLowerCase();
    final ApplicationStatus parsedStatus;
    if (rawStatus == 'approved' || rawStatus == 'active') {
      parsedStatus = ApplicationStatus.approved;
    } else if (rawStatus == 'rejected') {
      parsedStatus = ApplicationStatus.rejected;
    } else {
      parsedStatus = ApplicationStatus.pending;
    }

    final rawCreated = data['createdAt'];
    final created = rawCreated is Timestamp
        ? rawCreated.toDate()
        : (rawCreated is DateTime ? rawCreated : DateTime.now());

    return TechnicianApplication(
      id: docId,
      uid: (data['uid'] ?? docId).toString(),
      name: (data['fullName'] ?? data['name'] ?? 'Technician').toString(),
      phone: (data['phone'] ?? '').toString(),
      email: (data['email'] ?? '').toString(),
      skill: (data['skill'] ?? data['specialty'] ?? 'General').toString(),
      years: (data['years'] ?? '0').toString(),
      area: (data['area'] ?? '').toString(),
      idPhotoName: (data['idPhotoName'] ?? data['idPhoto'] ?? '').toString(),
      idDocumentPath: data['idDocumentPath'] as String?,
      bio: (data['bio'] ?? '').toString(),
      hourlyRate: (data['hourlyRate'] as num?)?.toInt() ?? 180,
      isExpert: (data['isExpert'] as bool?) ?? false,
      rejectionReason: data['rejectionReason'] as String?,
      createdAt: created,
      status: parsedStatus,
    );
  }
}

/// Firestore-backed store for technician applications (`technicianApplications`).
///
/// Single source of truth used by:
/// - Technician sign-up (`Signup_Technician.dart`)
/// - Existing client applying to become a technician (`ProfileTab.dart`)
/// - Admin review (`admin_technician.dart`)
class TechnicianApplicationStore extends ChangeNotifier {
  TechnicianApplicationStore._();
  static final TechnicianApplicationStore instance =
      TechnicianApplicationStore._();

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference get _apps =>
      _db.collection(FirestorePaths.technicianApplications);
  CollectionReference get _users => _db.collection(FirestorePaths.users);
  CollectionReference get _profiles =>
      _db.collection(FirestorePaths.technicianProfiles);

  Future<TechnicianApplication?> getForUser(String uid) async {
    final doc = await _apps.doc(uid).get();
    if (!doc.exists || doc.data() == null) return null;
    return TechnicianApplication.fromMap(
      doc.data()! as Map<String, dynamic>,
      doc.id,
    );
  }

  /// Submits a technician application atomically across `technicianApplications`,
  /// `users`, and `technicianProfiles`.
  ///
  /// Prevents duplicate applications if one is already `pending_approval` or
  /// `approved`. Keeps `activeRole` as `client` until an Admin approves.
  Future<TechnicianApplication> submitApplication({
    required String uid,
    required String fullName,
    required String phone,
    required String email,
    required String skill,
    required String years,
    required String area,
    required String idPhotoName,
    required String idDocumentPath,
    String bio = '',
    int hourlyRate = 180,
    bool isExpert = false,
  }) async {
    if (idDocumentPath.trim().isEmpty) {
      throw StateError('Supporting ID document must be uploaded first.');
    }

    final existingSnap = await _apps.doc(uid).get();
    if (existingSnap.exists && existingSnap.data() != null) {
      final existing = TechnicianApplication.fromMap(
        existingSnap.data()! as Map<String, dynamic>,
        existingSnap.id,
      );
      if (existing.status == ApplicationStatus.pending) {
        throw StateError('You already have a pending technician application.');
      }
      if (existing.status == ApplicationStatus.approved) {
        throw StateError('Your technician account is already approved.');
      }
    }

    final batch = _db.batch();
    final now = FieldValue.serverTimestamp();

    batch.set(_apps.doc(uid), {
      'uid': uid,
      'fullName': fullName.trim(),
      'phone': phone.trim(),
      'email': email.trim().toLowerCase(),
      'skill': skill.trim(),
      'specialty': skill.trim(),
      'years': years.trim(),
      'area': area.trim(),
      'idPhotoName': idPhotoName.trim(),
      'idDocumentPath': idDocumentPath.trim(),
      'bio': bio.trim(),
      'hourlyRate': hourlyRate,
      'isExpert': isExpert,
      'role': 'technician',
      'status': 'pending_approval',
      'rejectionReason': FieldValue.delete(),
      'createdAt': now,
      'updatedAt': now,
    }, SetOptions(merge: true));

    // Note: never set role=active technician or activeRole=technician here;
    // admin approval is strictly required.
    batch.set(_users.doc(uid), {
      'fullName': fullName.trim(),
      'area': area.trim(),
      'isTechnician': true,
      'technicianSpecialty': skill.trim(),
      'hourlyRate': hourlyRate,
      'isExpert': isExpert,
      if (bio.trim().isNotEmpty) 'bio': bio.trim(),
      'accountStatus': AccountStatus.pendingApproval.toFirestore(),
      'activeRole': UserRole.client.toJson(),
      'updatedAt': now,
    }, SetOptions(merge: true));

    batch.set(_profiles.doc(uid), {
      'uid': uid,
      'name': fullName.trim(),
      'fullName': fullName.trim(),
      'phone': phone.trim(),
      'specialty': skill.trim(),
      'years': years.trim(),
      'area': area.trim(),
      'bio': bio.trim(),
      'hourlyRate': hourlyRate,
      'isExpert': isExpert,
      'isAvailable': false,
      'status': 'pending_approval',
      'updatedAt': now,
    }, SetOptions(merge: true));

    await batch.commit();
    notifyListeners();

    return TechnicianApplication(
      id: uid,
      uid: uid,
      name: fullName.trim(),
      phone: phone.trim(),
      email: email.trim().toLowerCase(),
      skill: skill.trim(),
      years: years.trim(),
      area: area.trim(),
      idPhotoName: idPhotoName.trim(),
      idDocumentPath: idDocumentPath.trim(),
      bio: bio.trim(),
      hourlyRate: hourlyRate,
      isExpert: isExpert,
      createdAt: DateTime.now(),
      status: ApplicationStatus.pending,
    );
  }
}
