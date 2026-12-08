import 'dart:convert';
import 'dart:math';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../config/supabase_config.dart';

enum StorageFolder { serviceRequests, technicianProfiles, technicianDocuments }

class StorageUploadResult {
  final String bucket;
  final String path;
  final String? publicUrl;
  final bool isPrivate;

  const StorageUploadResult({
    required this.bucket,
    required this.path,
    required this.isPrivate,
    this.publicUrl,
  });
}

class StorageException implements Exception {
  final String message;
  const StorageException(this.message);

  @override
  String toString() => message;
}

/// Unified Supabase Storage service for Fixly.
///
/// - Public images (`service-requests`, `technician-profiles`) are stored in
///   [SupabaseConfig.publicBucket] and return a public URL.
/// - Private supporting documents (`technician-documents`) are stored in
///   [SupabaseConfig.privateBucket] using short-lived signed upload/read URLs
///   issued by the `storage-auth` Supabase Edge Function after verifying the
///   caller's Firebase ID token. Private URLs are never exposed publicly.
class StorageService {
  StorageService._();
  static final StorageService instance = StorageService._();

  static const int maxImageBytes = 5 * 1024 * 1024; // 5 MB
  static const int maxDocumentBytes = 10 * 1024 * 1024; // 10 MB

  static const Set<String> _imageExtensions = {
    'jpg',
    'jpeg',
    'png',
    'webp',
    'heic',
    'heif',
  };
  static const Duration _httpTimeout = Duration(seconds: 30);
  static const Set<String> _documentExtensions = {
    'jpg',
    'jpeg',
    'png',
    'webp',
    'pdf',
  };

  static final Random _rng = Random.secure();

  String _extractExt(String fileName) {
    final clean = fileName.trim().toLowerCase();
    final dot = clean.lastIndexOf('.');
    if (dot == -1 || dot == clean.length - 1) return '';
    return clean.substring(dot + 1);
  }

  String _mimeTypeForExt(String ext) {
    switch (ext) {
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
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
        return 'application/octet-stream';
    }
  }

  String _generateUniqueFileName(String ext) {
    final ts = DateTime.now().millisecondsSinceEpoch;
    final rand = List.generate(
      8,
      (_) => _rng.nextInt(16).toRadixString(16),
    ).join();
    return '${ts}_$rand.$ext';
  }

  String _folderName(StorageFolder folder) {
    switch (folder) {
      case StorageFolder.serviceRequests:
        return 'service-requests';
      case StorageFolder.technicianProfiles:
        return 'technician-profiles';
      case StorageFolder.technicianDocuments:
        return 'technician-documents';
    }
  }

  void validateFile({
    required Uint8List bytes,
    required String fileName,
    required bool isDocument,
  }) {
    if (bytes.isEmpty) {
      throw const StorageException('Selected file is empty.');
    }
    final ext = _extractExt(fileName);
    final allowed = isDocument ? _documentExtensions : _imageExtensions;
    if (!allowed.contains(ext)) {
      throw StorageException(
        'Unsupported file type ".$ext". Allowed: ${allowed.join(', ')}',
      );
    }
    final maxSize = isDocument ? maxDocumentBytes : maxImageBytes;
    if (bytes.lengthInBytes > maxSize) {
      final mb = (maxSize / (1024 * 1024)).round();
      throw StorageException('File exceeds maximum allowed size ($mb MB).');
    }
  }

  Future<String> _requireFirebaseIdToken() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw const StorageException(
        'Authentication required before uploading files.',
      );
    }
    final token = await user.getIdToken();
    if (token == null || token.isEmpty) {
      throw const StorageException('Unable to obtain Firebase auth token.');
    }
    return token;
  }

  /// Uploads a public image (service request photo or technician avatar).
  Future<StorageUploadResult> uploadPublicImage({
    required Uint8List bytes,
    required String fileName,
    required StorageFolder folder,
    String? ownerUid,
    String? replacePath,
  }) async {
    if (folder == StorageFolder.technicianDocuments) {
      throw const StorageException(
        'Identity documents must use uploadPrivateDocument().',
      );
    }
    if (!SupabaseConfig.isConfigured) {
      throw StorageException(SupabaseConfig.missingConfigMessage());
    }

    validateFile(bytes: bytes, fileName: fileName, isDocument: false);

    final uid =
        ownerUid ?? FirebaseAuth.instance.currentUser?.uid ?? 'anonymous';
    final ext = _extractExt(fileName);
    final uniqueName = _generateUniqueFileName(ext);
    final objectPath = '${_folderName(folder)}/$uid/$uniqueName';
    final bucket = SupabaseConfig.publicBucket;
    final contentType = _mimeTypeForExt(ext);

    final uploadUri = Uri.parse(
      '${SupabaseConfig.url}/storage/v1/object/$bucket/$objectPath',
    );

    final response = await http
        .post(
          uploadUri,
          headers: {
            'apikey': SupabaseConfig.publishableKey,
            'Authorization': 'Bearer ${SupabaseConfig.publishableKey}',
            'Content-Type': contentType,
            'x-upsert': 'false',
          },
          body: bytes,
        )
        .timeout(_httpTimeout);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      String detail = response.body;
      try {
        final decoded = json.decode(response.body) as Map<String, dynamic>;
        detail = (decoded['message'] ?? decoded['error'] ?? response.body)
            .toString();
      } catch (_) {}
      throw StorageException(
        'Image upload failed (${response.statusCode}): $detail',
      );
    }

    if (replacePath != null &&
        replacePath.isNotEmpty &&
        replacePath != objectPath) {
      await deletePublicFile(replacePath);
    }

    final publicUrl =
        '${SupabaseConfig.url}/storage/v1/object/public/$bucket/$objectPath';

    return StorageUploadResult(
      bucket: bucket,
      path: objectPath,
      publicUrl: publicUrl,
      isPrivate: false,
    );
  }

  /// Uploads a sensitive technician document (e.g., National ID) into the
  /// private Supabase bucket via a Firebase-token-verified Edge Function.
  ///
  /// Never exposes a public URL and never embeds a `service_role` key.
  Future<StorageUploadResult> uploadPrivateDocument({
    required Uint8List bytes,
    required String fileName,
    String? replacePath,
  }) async {
    if (!SupabaseConfig.isConfigured) {
      throw StorageException(SupabaseConfig.missingConfigMessage());
    }

    validateFile(bytes: bytes, fileName: fileName, isDocument: true);

    final idToken = await _requireFirebaseIdToken();
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final ext = _extractExt(fileName);
    final uniqueName = _generateUniqueFileName(ext);
    final objectPath =
        '${_folderName(StorageFolder.technicianDocuments)}/$uid/$uniqueName';
    final bucket = SupabaseConfig.privateBucket;
    final contentType = _mimeTypeForExt(ext);

    // Request a short-lived signed upload URL from the Edge Function.
    final signRes = await http
        .post(
          Uri.parse(SupabaseConfig.edgeFunctionUrl),
          headers: {
            'Content-Type': 'application/json',
            'apikey': SupabaseConfig.publishableKey,
            'Authorization': 'Bearer ${SupabaseConfig.publishableKey}',
            'x-firebase-token': idToken,
          },
          body: json.encode({
            'action': 'sign-upload',
            'bucket': bucket,
            'path': objectPath,
            'contentType': contentType,
          }),
        )
        .timeout(_httpTimeout);

    if (signRes.statusCode < 200 || signRes.statusCode >= 300) {
      throw StorageException(
        'Private document upload authorization failed (${signRes.statusCode}). '
        'Ensure the "${SupabaseConfig.storageEdgeFunction}" Supabase Edge Function '
        'is deployed and configured to verify Firebase ID tokens. Response: ${signRes.body}',
      );
    }

    final signBody = json.decode(signRes.body) as Map<String, dynamic>;
    final signedUrl = (signBody['signedUrl'] ?? '').toString();
    if (signedUrl.isEmpty) {
      throw const StorageException(
        'Storage Edge Function did not return a signed upload URL.',
      );
    }

    final uploadRes = await http
        .put(
          Uri.parse(signedUrl),
          headers: {'Content-Type': contentType, 'x-upsert': 'false'},
          body: bytes,
        )
        .timeout(_httpTimeout);

    if (uploadRes.statusCode < 200 || uploadRes.statusCode >= 300) {
      throw StorageException(
        'Private document upload failed (${uploadRes.statusCode}): ${uploadRes.body}',
      );
    }

    if (replacePath != null &&
        replacePath.isNotEmpty &&
        replacePath != objectPath) {
      await deletePrivateDocument(replacePath);
    }

    return StorageUploadResult(
      bucket: bucket,
      path: objectPath,
      publicUrl: null,
      isPrivate: true,
    );
  }

  /// Requests a short-lived signed download URL for an authorized user
  /// (document owner or verified Admin) from the `storage-auth` Edge Function.
  Future<String> getPrivateDocumentSignedUrl(String path) async {
    if (!SupabaseConfig.isConfigured) {
      throw StorageException(SupabaseConfig.missingConfigMessage());
    }
    if (path.trim().isEmpty) {
      throw const StorageException('Document path is empty.');
    }

    final idToken = await _requireFirebaseIdToken();
    final res = await http
        .post(
          Uri.parse(SupabaseConfig.edgeFunctionUrl),
          headers: {
            'Content-Type': 'application/json',
            'apikey': SupabaseConfig.publishableKey,
            'Authorization': 'Bearer ${SupabaseConfig.publishableKey}',
            'x-firebase-token': idToken,
          },
          body: json.encode({
            'action': 'sign-read',
            'bucket': SupabaseConfig.privateBucket,
            'path': path,
          }),
        )
        .timeout(_httpTimeout);

    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw StorageException(
        'Unable to authorize private document access (${res.statusCode}): ${res.body}',
      );
    }

    final body = json.decode(res.body) as Map<String, dynamic>;
    final signedUrl = (body['signedUrl'] ?? '').toString();
    if (signedUrl.isEmpty) {
      throw const StorageException(
        'Edge function did not return a signed read URL.',
      );
    }
    return signedUrl;
  }

  Future<void> deletePublicFile(String path) async {
    if (!SupabaseConfig.isConfigured || path.trim().isEmpty) return;
    try {
      final bucket = SupabaseConfig.publicBucket;
      final uri = Uri.parse(
        '${SupabaseConfig.url}/storage/v1/object/$bucket/$path',
      );
      await http.delete(
        uri,
        headers: {
          'apikey': SupabaseConfig.publishableKey,
          'Authorization': 'Bearer ${SupabaseConfig.publishableKey}',
        },
      );
    } catch (e) {
      debugPrint('StorageService deletePublicFile notice: $e');
    }
  }

  Future<void> deletePrivateDocument(String path) async {
    if (!SupabaseConfig.isConfigured || path.trim().isEmpty) return;
    final idToken = await _requireFirebaseIdToken();
    final res = await http
        .post(
          Uri.parse(SupabaseConfig.edgeFunctionUrl),
          headers: {
            'Content-Type': 'application/json',
            'apikey': SupabaseConfig.publishableKey,
            'Authorization': 'Bearer ${SupabaseConfig.publishableKey}',
            'x-firebase-token': idToken,
          },
          body: json.encode({
            'action': 'delete',
            'bucket': SupabaseConfig.privateBucket,
            'path': path,
          }),
        )
        .timeout(_httpTimeout);
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw StorageException(
        'Failed to delete private document (${res.statusCode}): ${res.body}',
      );
    }
  }
}
