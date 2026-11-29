import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

/// رسالة خطأ مناسبة للمستخدم بدل ما نعرض تفاصيل الـ Exception الخام.
/// التفاصيل الكاملة بتتطبع في الـ debug console بس.
String friendlyError(Object e, {bool arabic = true}) {
  debugPrint('Error: $e');

  String pick(String ar, String en) => arabic ? ar : en;

  if (e is FirebaseAuthException) {
    switch (e.code) {
      case 'invalid-credential':
      case 'wrong-password':
      case 'user-not-found':
        return pick('البيانات غير صحيحة.', 'Incorrect credentials.');
      case 'email-already-in-use':
        return pick('البريد مستخدم بالفعل.', 'Email already in use.');
      case 'weak-password':
        return pick('كلمة المرور ضعيفة.', 'Password is too weak.');
      case 'too-many-requests':
        return pick(
          'محاولات كتير. حاول بعد شوية.',
          'Too many attempts. Try again later.',
        );
      case 'network-request-failed':
        return pick('تأكد من اتصالك بالإنترنت.', 'Check your connection.');
    }
  }
  if (e is FirebaseFunctionsException && e.code == 'resource-exhausted') {
    return pick(
      'محاولات كتير. حاول بعد شوية.',
      'Too many attempts. Try again later.',
    );
  }
  if (e is FirebaseException && e.code == 'permission-denied') {
    return pick('ليس لديك صلاحية لهذا الإجراء.', 'Permission denied.');
  }
  return pick(
    'حدث خطأ غير متوقع. حاول مرة أخرى.',
    'Something went wrong. Please try again.',
  );
}
