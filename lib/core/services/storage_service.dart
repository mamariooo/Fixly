import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';

/// رفع الصور على Firebase Storage (المسارات متقفلة بـ storage.rules).
class StorageService {
  StorageService._();
  static final StorageService instance = StorageService._();

  String _uid() {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) throw StateError('not-signed-in');
    return uid;
  }

  Future<Reference> _upload(String folder, Uint8List bytes) async {
    final name = '${DateTime.now().microsecondsSinceEpoch}.jpg';
    final ref = FirebaseStorage.instance.ref('$folder/${_uid()}/$name');
    await ref.putData(bytes, SettableMetadata(contentType: 'image/jpeg'));
    return ref;
  }

  /// صور العطل: بترجّع download URL عشان الفني يقدر يعرضها.
  Future<String> uploadRequestPhoto(Uint8List bytes) async {
    final ref = await _upload('request-photos', bytes);
    return ref.getDownloadURL();
  }

  /// صورة البطاقة: بترجّع المسار بس (الأدمن بس يقدر يقراها).
  Future<String> uploadIdPhoto(Uint8List bytes) async {
    final ref = await _upload('ids', bytes);
    return ref.fullPath;
  }
}
