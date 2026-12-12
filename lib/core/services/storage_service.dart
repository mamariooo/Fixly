import 'dart:typed_data';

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

  Future<StorageUploadResult> uploadPrivateDocument({
    required Uint8List bytes,
    required String fileName,
  }) async {
    validateFile(bytes: bytes, fileName: fileName, isDocument: true);
    return StorageUploadResult(path: 'private/$fileName');
  }

  Future<StorageUploadResult> uploadPublicImage({
    required Uint8List bytes,
    required String fileName,
    required StorageFolder folder,
  }) async {
    validateFile(bytes: bytes, fileName: fileName, isDocument: false);
    return StorageUploadResult(path: '${folder.name}/$fileName');
  }

  Future<String> getPrivateDocumentSignedUrl(String path) async {
    if (path.trim().isEmpty) {
      throw const StorageException('Document path is empty.');
    }
    throw const StorageException(
      'Private document signing is not configured in this build.',
    );
  }
}
