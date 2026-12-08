import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/app_user.dart';
import 'firestore_paths.dart';

String normalizeEgyptPhone(String raw) {
  final digits = raw.replaceAll(RegExp(r'\D'), '');
  if (digits.startsWith('20') && digits.length == 12) {
    return '+$digits';
  }
  if (digits.startsWith('0') && digits.length == 11) {
    return '+2$digits';
  }
  if (digits.length == 10) {
    return '+20$digits';
  }
  return '+$digits';
}

class UserRepository {
  UserRepository({FirebaseFirestore? firestore})
    : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;
  CollectionReference get _users => _db.collection(FirestorePaths.users);
  CollectionReference get _apps =>
      _db.collection(FirestorePaths.technicianApplications);
  CollectionReference get _admins => _db.collection(FirestorePaths.admins);

  Future<AppUser?> getUserById(String uid) async {
    final doc = await _users.doc(uid).get();
    if (!doc.exists || doc.data() == null) return null;
    return AppUser.fromMap(doc.data()! as Map<String, dynamic>, doc.id);
  }

  /// Checks whether [uid] is an active admin via ID token custom claims,
  /// `admins/{uid}`, or `users/{uid}` (`role == admin && accountStatus == active`).
  Future<bool> isVerifiedAdmin(User firebaseUser) async {
    try {
      final tokenResult = await firebaseUser.getIdTokenResult(true);
      final claims = tokenResult.claims ?? const <String, dynamic>{};
      if (claims['admin'] == true || claims['role'] == 'admin') {
        return true;
      }
    } catch (_) {}

    try {
      final adminDoc = await _admins.doc(firebaseUser.uid).get();
      if (adminDoc.exists) {
        final data = adminDoc.data() as Map<String, dynamic>? ?? {};
        if (data['active'] == true) return true;
      }
    } catch (_) {}

    final appUser = await getUserById(firebaseUser.uid);
    return appUser != null && appUser.isAdmin;
  }

  Future<bool> isPhoneTaken(String phone, {String? excludeUid}) async {
    final normalized = normalizeEgyptPhone(phone);
    final snap = await _users
        .where('phone', isEqualTo: normalized)
        .limit(2)
        .get();
    for (final doc in snap.docs) {
      if (excludeUid == null || doc.id != excludeUid) {
        return true;
      }
    }
    return false;
  }

  Future<bool> isEmailTaken(String email) async {
    final snap = await _users
        .where('email', isEqualTo: email.trim().toLowerCase())
        .limit(1)
        .get();
    return snap.docs.isNotEmpty;
  }

  Future<AppUser?> findUserByPhone(String phone) async {
    final normalized = normalizeEgyptPhone(phone);
    final snap = await _users
        .where('phone', isEqualTo: normalized)
        .limit(1)
        .get();
    if (snap.docs.isEmpty) return null;
    final doc = snap.docs.first;
    return AppUser.fromMap(doc.data() as Map<String, dynamic>, doc.id);
  }

  /// Creates the initial Firestore user document.
  ///
  /// Never creates active technicians or admins directly; technicians always
  /// start with `pending_approval` and `activeRole: client` until an Admin
  /// approves their application.
  Future<void> createUserDoc({
    required User firebaseUser,
    required String fullName,
    String? phone,
    required UserRole role,
    required bool isProfileComplete,
    String? area,
    String? specialty,
  }) async {
    final existing = await _users.doc(firebaseUser.uid).get();
    if (existing.exists) {
      await updateLastLogin(firebaseUser.uid);
      return;
    }

    if (phone != null && phone.trim().isNotEmpty) {
      final taken = await isPhoneTaken(phone);
      if (taken) {
        throw FirebaseAuthException(
          code: 'phone-already-in-use',
          message: 'This phone number is already registered.',
        );
      }
    }

    final providers = firebaseUser.providerData
        .map((p) => p.providerId)
        .toSet()
        .toList();

    // Never allow client sign-up/Google sign-in to create an admin account.
    final safeRole = role == UserRole.admin ? UserRole.client : role;
    final isTech = safeRole == UserRole.technician;
    final status = isTech
        ? AccountStatus.pendingApproval
        : AccountStatus.active;

    final normalizedPhone = (phone != null && phone.trim().isNotEmpty)
        ? normalizeEgyptPhone(phone)
        : null;

    final user = AppUser(
      uid: firebaseUser.uid,
      email: (firebaseUser.email ?? '').trim().toLowerCase(),
      fullName: fullName.trim(),
      phone: normalizedPhone,
      photoUrl: firebaseUser.photoURL,
      role: safeRole,
      accountStatus: status,
      isProfileComplete: isProfileComplete,
      authProviders: providers,
      area: area?.trim(),
      isClient: true,
      isTechnician: isTech,
      activeRole: UserRole.client,
      technicianSpecialty: specialty,
      isAvailable: !isTech,
    );

    await _users.doc(firebaseUser.uid).set(user.toMap());
  }

  /// Switches active role between Client and approved Technician.
  ///
  /// - Technicians switching to Client retain their technician profile,
  ///   application history, and service records.
  /// - Clients CANNOT switch to Technician without an admin-approved account.
  /// - No user can switch to Admin via this method.
  Future<void> switchActiveRole(String uid, UserRole newRole) async {
    if (newRole == UserRole.admin) {
      throw Exception('Cannot switch to admin role.');
    }

    if (newRole == UserRole.technician) {
      final user = await getUserById(uid);
      if (user == null ||
          !user.isTechnician ||
          user.accountStatus != AccountStatus.active) {
        throw Exception(
          'Cannot switch to technician mode: account is pending approval or not approved.',
        );
      }

      // Cross-check application status if an application record exists.
      final appDoc = await _apps.doc(uid).get();
      if (appDoc.exists && appDoc.data() != null) {
        final appStatus = (appDoc.data()! as Map<String, dynamic>)['status']
            ?.toString()
            .toLowerCase();
        if (appStatus != 'approved' && appStatus != 'active') {
          throw Exception(
            'Cannot switch to technician mode: technician application is not approved.',
          );
        }
      }
    }

    await _users.doc(uid).set({
      'activeRole': newRole.toJson(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> updateLastLogin(String uid) async {
    await _users.doc(uid).set({
      'lastLoginAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  /// Safe profile field update: never modifies role, isTechnician,
  /// accountStatus, or activeRole.
  Future<void> updateSafeProfile({
    required String uid,
    String? fullName,
    String? phone,
    String? area,
    String? photoUrl,
  }) async {
    final data = <String, dynamic>{
      'updatedAt': FieldValue.serverTimestamp(),
    };
    if (fullName != null && fullName.trim().isNotEmpty) {
      data['fullName'] = fullName.trim();
    }
    if (phone != null && phone.trim().isNotEmpty) {
      final taken = await isPhoneTaken(phone, excludeUid: uid);
      if (taken) {
        throw FirebaseAuthException(
          code: 'phone-already-in-use',
          message: 'This phone number is already registered.',
        );
      }
      data['phone'] = normalizeEgyptPhone(phone);
    }
    if (area != null && area.trim().isNotEmpty) {
      data['area'] = area.trim();
    }
    if (photoUrl != null && photoUrl.trim().isNotEmpty) {
      data['photoUrl'] = photoUrl.trim();
    }
    await _users.doc(uid).set(data, SetOptions(merge: true));
  }

  Future<void> completeProfileOnly({
    required String uid,
    String? phone,
    String? fullName,
    String? area,
  }) async {
    final data = <String, dynamic>{
      'isProfileComplete': true,
      'updatedAt': FieldValue.serverTimestamp(),
    };
    if (phone != null && phone.trim().isNotEmpty) {
      data['phone'] = normalizeEgyptPhone(phone);
    }
    if (fullName != null && fullName.trim().isNotEmpty) {
      data['fullName'] = fullName.trim();
    }
    if (area != null && area.trim().isNotEmpty) {
      data['area'] = area.trim();
    }
    await _users.doc(uid).set(data, SetOptions(merge: true));
  }
}
