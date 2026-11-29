import 'package:cloud_functions/cloud_functions.dart';

/// بحث عن الحسابات (تليفون / إيميل) عن طريق Cloud Functions.
/// الـ Firestore Rules بتمنع قراية collection الـ users للكلاينت،
/// فالبحث لازم يتم من السيرفر (functions/index.js).
class AccountLookupService {
  AccountLookupService({FirebaseFunctions? functions})
    : _fn = functions ?? FirebaseFunctions.instanceFor(region: 'us-central1');

  final FirebaseFunctions _fn;

  /// يرجّع الإيميل المرتبط برقم التليفون، أو null لو مفيش حساب.
  Future<String?> resolveLoginEmail(String normalizedPhone) async {
    final res = await _fn.httpsCallable('resolveLoginEmail').call({
      'phone': normalizedPhone,
    });
    final email = (res.data as Map)['email'];
    return (email is String && email.isNotEmpty) ? email : null;
  }

  /// [excludeSelf] = true بيستثني حساب المستخدم الحالي (لتعديل التليفون في البروفايل).
  Future<bool> isPhoneTaken(
    String normalizedPhone, {
    bool excludeSelf = false,
  }) async {
    final res = await _fn.httpsCallable('isTaken').call({
      'phone': normalizedPhone,
      'excludeSelf': excludeSelf,
    });
    return (res.data as Map)['taken'] == true;
  }

  Future<bool> isEmailTaken(String email) async {
    final res = await _fn.httpsCallable('isTaken').call({
      'email': email.trim().toLowerCase(),
    });
    return (res.data as Map)['taken'] == true;
  }
}
