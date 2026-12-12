import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
enum StorageFolder { serviceRequests, technicianProfiles, technicianDocuments }

class StorageException implements Exception {
  const StorageException(this.message);
  final String message;
  @override
  String toString() => message;
}

class StorageUploadResult {
  const StorageUploadResult({required this.path, this.publicUrl});

  final String path;

  final String? publicUrl;
}

class StorageService {
  StorageService._();
  static final StorageService instance = StorageService._();

  static const int maxImageBytes = 5 * 1024 * 1024;
  static const int maxDocumentBytes = 10 * 1024 * 1024;

  FirebaseStorage get _storage => FirebaseStorage.instance;

  void validateFile({
    required Uint8List bytes,
    required String fileName,
    required bool isDocument,
  }) {
    if (bytes.isEmpty) {
      throw const StorageException('Selected file is empty.');
    }
    final dot = fileName.lastIndexOf('.');
    final ext = dot >= 0 ? fileName.substring(dot + 1).toLowerCase() : '';
    final allowed = isDocument
        ? const {'jpg', 'jpeg', 'png', 'webp', 'pdf'}
        : const {'jpg', 'jpeg', 'png', 'webp', 'heic', 'heif'};
    if (!allowed.contains(ext)) {
      throw StorageException('Unsupported file type .$ext');
    }
    final limit = isDocument ? maxDocumentBytes : maxImageBytes;
    if (bytes.lengthInBytes > limit) {
      throw const StorageException('Selected file is too large.');
    }
  }

  String _contentType(String fileName) {
    switch (fileName.split('.').last.toLowerCase()) {
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      case 'heic':
        return 'image/heic';
      case 'heif':
        return 'image/heif';
      case 'pdf':
        return 'application/pdf';
      default:
        return 'image/jpeg';
    }
  }

  /// اسم آمن: حروف وأرقام ونقطة وشرطة بس، وبيتضاف عليه وقت عشان ميتكررش.
  String _safeName(String fileName) {
    final cleaned = fileName.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    return '${DateTime.now().millisecondsSinceEpoch}_$cleaned';
  }

  String _requireUid() {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      throw const StorageException('You must be signed in to upload files.');
    }
    return uid;
  }

  Future<StorageUploadResult> _upload({
    required String path,
    required Uint8List bytes,
    required String fileName,
  }) async {
    try {
      final ref = _storage.ref(path);
      await ref.putData(
        bytes,
        SettableMetadata(contentType: _contentType(fileName)),
      );
      final url = await ref.getDownloadURL();
      return StorageUploadResult(path: path, publicUrl: url);
    } on FirebaseException catch (e) {
      throw StorageException('Upload failed (${e.code}).');
    }
  }

  /// مستندات خاصة (الهوية). المسار: private/{uid}/...
  Future<StorageUploadResult> uploadPrivateDocument({
    required Uint8List bytes,
    required String fileName,
  }) {
    validateFile(bytes: bytes, fileName: fileName, isDocument: true);
    final uid = _requireUid();
    return _upload(
      path: 'private/$uid/${_safeName(fileName)}',
      bytes: bytes,
      fileName: fileName,
    );
  }

  /// صور الطلبات وبروفايل الفني. المسار: {folder}/{uid}/...
  Future<StorageUploadResult> uploadPublicImage({
    required Uint8List bytes,
    required String fileName,
    required StorageFolder folder,
  }) {
    validateFile(bytes: bytes, fileName: fileName, isDocument: false);
    final uid = _requireUid();
    return _upload(
      path: '${folder.name}/$uid/${_safeName(fileName)}',
      bytes: bytes,
      fileName: fileName,
    );
  }

  /// بيرجّع رابط تحميل للمستند الخاص. الحماية الفعلية بتيجي من Storage Rules
  /// (الأدمن وصاحب الملف بس يقدروا يقروا).
  Future<String> getPrivateDocumentSignedUrl(String path) async {
    if (path.trim().isEmpty) {
      throw const StorageException('Document path is empty.');
    }
    try {
      return await _storage.ref(path).getDownloadURL();
    } on FirebaseException catch (e) {
      throw StorageException('Could not open document (${e.code}).');
    }
  }
}
