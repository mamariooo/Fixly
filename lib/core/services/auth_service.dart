import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;

import '../config/admin_config.dart';
import '../database/user_repository.dart';
import '../models/app_user.dart';

class AuthResult {
  final User firebaseUser;
  final AppUser? appUser;
  final bool needsRoleSelection;

  const AuthResult({
    required this.firebaseUser,
    required this.appUser,
    this.needsRoleSelection = false,
  });
}

class AdminSignInOutcome {
  final AuthResult? result;
  final MultiFactorResolver? mfaResolver;
  final bool requiresServerOtp;

  const AdminSignInOutcome({
    this.result,
    this.mfaResolver,
    this.requiresServerOtp = false,
  });
}

class AuthService {
  AuthService({FirebaseAuth? auth, UserRepository? userRepository})
    : _auth = auth ?? FirebaseAuth.instance,
      _userRepo = userRepository ?? UserRepository();

  final FirebaseAuth _auth;
  final UserRepository _userRepo;

  static bool _isInitialized = false;

  static Future<void> _ensureInitialized() async {
    if (_isInitialized) return;
    await GoogleSignIn.instance.initialize(
      serverClientId:
          '998174646288-0sc6rvmk1b3qu36ln995acifec1fq7n4.apps.googleusercontent.com',
    );
    _isInitialized = true;
  }

  Future<AuthResult> signInWithEmailOrPhone({
    required String identifier,
    required String password,
  }) async {
    final trimmed = identifier.trim();
    String emailToUse = trimmed;

    if (!trimmed.contains('@')) {
      AppUser? matchedUser;
      try {
        matchedUser = await _userRepo.findUserByPhone(trimmed);
      } on FirebaseException catch (e) {
        throw FirebaseAuthException(
          code: 'phone-lookup-failed',
          message:
              'Phone sign-in requires Firestore read access or use your email (${e.code}).',
        );
      }
      if (matchedUser == null || matchedUser.email.isEmpty) {
        throw FirebaseAuthException(
          code: 'user-not-found',
          message: 'No account found for this phone number.',
        );
      }
      emailToUse = matchedUser.email;
    }

    final credential = await _auth.signInWithEmailAndPassword(
      email: emailToUse,
      password: password,
    );

    final user = credential.user!;
    await _userRepo.updateLastLogin(user.uid);
    final appUser = await _userRepo.getUserById(user.uid);

    return AuthResult(
      firebaseUser: user,
      appUser: appUser,
      needsRoleSelection: appUser == null || !appUser.isProfileComplete,
    );
  }

  /// Signs up a new client safely. Rolls back the Firebase Auth user if the
  /// Firestore profile write fails so no orphan Auth account remains.
  Future<AuthResult> signUpClient({
    required String fullName,
    required String phone,
    required String email,
    required String password,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    final user = credential.user!;
    try {
      await user.updateDisplayName(fullName.trim());
      await _userRepo.createUserDoc(
        firebaseUser: user,
        fullName: fullName,
        phone: phone,
        role: UserRole.client,
        isProfileComplete: true,
      );
      final appUser = await _userRepo.getUserById(user.uid);
      return AuthResult(firebaseUser: user, appUser: appUser);
    } catch (e) {
      await _rollbackNewAuthUser(user);
      rethrow;
    }
  }

  /// Creates the Firebase Auth user and initial pending technician user doc.
  /// Callers must pass [rollbackUser] if subsequent document upload or
  /// application creation fails.
  Future<AuthResult> signUpTechnician({
    required String fullName,
    required String phone,
    required String email,
    required String password,
    required String area,
    String specialty = 'General',
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    final user = credential.user!;
    try {
      await user.updateDisplayName(fullName.trim());
      await _userRepo.createUserDoc(
        firebaseUser: user,
        fullName: fullName,
        phone: phone,
        role: UserRole.technician,
        isProfileComplete: true,
        area: area,
        specialty: specialty,
      );
      final appUser = await _userRepo.getUserById(user.uid);
      return AuthResult(firebaseUser: user, appUser: appUser);
    } catch (e) {
      await _rollbackNewAuthUser(user);
      rethrow;
    }
  }

  Future<void> rollbackNewUser(User user) => _rollbackNewAuthUser(user);

  Future<void> _rollbackNewAuthUser(User user) async {
    try {
      await user.delete();
    } catch (e) {
      debugPrint('Rollback delete auth user failed: $e');
      try {
        await _auth.signOut();
      } catch (_) {}
    }
  }

  /// Google Sign-In always assigns [UserRole.client] for newly created users;
  /// it never grants technician or admin privileges automatically.
  Future<AuthResult?> signInWithGoogle() async {
    try {
      await _ensureInitialized();
      final account = await GoogleSignIn.instance.authenticate();
      final googleAuth = account.authentication;

      if (googleAuth.idToken == null) {
        throw Exception('Google ID Token is null');
      }

      final credential = GoogleAuthProvider.credential(
        idToken: googleAuth.idToken,
      );
      final userCred = await _auth.signInWithCredential(credential);
      final user = userCred.user!;

      AppUser? appUser = await _userRepo.getUserById(user.uid);
      if (appUser == null) {
        await _userRepo.createUserDoc(
          firebaseUser: user,
          fullName: user.displayName ?? 'Fixly User',
          phone: user.phoneNumber,
          role: UserRole.client,
          isProfileComplete: true,
        );
        appUser = await _userRepo.getUserById(user.uid);
      } else {
        await _userRepo.updateLastLogin(user.uid);
      }

      return AuthResult(
        firebaseUser: user,
        appUser: appUser,
        needsRoleSelection: appUser == null || !appUser.isProfileComplete,
      );
    } catch (e) {
      debugPrint('Google sign-in error: $e');
      rethrow;
    }
  }

  /// Admin authentication step 1: email + password via Firebase Auth.
  ///
  /// Handles real Firebase Auth Multi-Factor Authentication when enrolled, or
  /// signals if a server-side OTP verification endpoint is configured.
  Future<AdminSignInOutcome> beginAdminSignIn({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = credential.user!;
      final isAdmin = await _userRepo.isVerifiedAdmin(user);
      if (!isAdmin) {
        await signOut();
        throw FirebaseAuthException(
          code: 'unauthorized-admin',
          message: 'This account does not have verified administrator access.',
        );
      }
      if (AdminConfig.hasServerOtpEndpoint) {
        return const AdminSignInOutcome(requiresServerOtp: true);
      }
      await _userRepo.updateLastLogin(user.uid);
      final appUser = await _userRepo.getUserById(user.uid);
      return AdminSignInOutcome(
        result: AuthResult(firebaseUser: user, appUser: appUser),
      );
    } on FirebaseAuthMultiFactorException catch (e) {
      return AdminSignInOutcome(mfaResolver: e.resolver);
    }
  }

  /// Resolves a real Firebase Auth MFA challenge (TOTP or SMS) using the
  /// 6-digit code, then verifies admin claims/role.
  Future<AuthResult> resolveAdminMfa({
    required MultiFactorResolver resolver,
    required String code,
    String? verificationId,
  }) async {
    final hint = resolver.hints.first;
    final MultiFactorAssertion assertion;
    if (hint is TotpMultiFactorInfo) {
      assertion = await TotpMultiFactorGenerator.getAssertionForSignIn(
        hint.uid,
        code.trim(),
      );
    } else if (hint is PhoneMultiFactorInfo && verificationId != null) {
      final phoneCred = PhoneAuthProvider.credential(
        verificationId: verificationId,
        smsCode: code.trim(),
      );
      assertion = PhoneMultiFactorGenerator.getAssertion(phoneCred);
    } else {
      throw FirebaseAuthException(
        code: 'unsupported-mfa-factor',
        message: 'Unsupported MFA factor or missing SMS verification session.',
      );
    }

    final cred = await resolver.resolveSignIn(assertion);
    final user = cred.user!;
    final isAdmin = await _userRepo.isVerifiedAdmin(user);
    if (!isAdmin) {
      await signOut();
      throw FirebaseAuthException(
        code: 'unauthorized-admin',
        message: 'This account does not have verified administrator access.',
      );
    }
    await _userRepo.updateLastLogin(user.uid);
    final appUser = await _userRepo.getUserById(user.uid);
    return AuthResult(firebaseUser: user, appUser: appUser);
  }

  /// Verifies a 6-digit OTP against a configured server endpoint
  /// (`ADMIN_OTP_VERIFY_URL`) using the signed-in admin's Firebase ID token.
  Future<AuthResult> verifyAdminServerOtp(String code) async {
    final user = _auth.currentUser;
    if (user == null || !AdminConfig.hasServerOtpEndpoint) {
      throw FirebaseAuthException(
        code: 'otp-unavailable',
        message: 'Server OTP verification is not configured.',
      );
    }
    final idToken = await user.getIdToken(true);
    final res = await http.post(
      Uri.parse(AdminConfig.otpVerifyUrl),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $idToken',
      },
      body: json.encode({'code': code.trim()}),
    );
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw FirebaseAuthException(
        code: 'invalid-verification-code',
        message: 'Invalid or expired verification code.',
      );
    }
    await _userRepo.updateLastLogin(user.uid);
    final appUser = await _userRepo.getUserById(user.uid);
    return AuthResult(firebaseUser: user, appUser: appUser);
  }

  Future<void> sendPasswordReset(String email) {
    return _auth.sendPasswordResetEmail(email: email.trim());
  }

  Future<void> signOut() async {
    try {
      await _ensureInitialized();
      await GoogleSignIn.instance.signOut();
    } catch (_) {}
    await _auth.signOut();
  }
}
