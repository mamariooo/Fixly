import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Client-safe Supabase configuration loaded from `.env` or `--dart-define`.
///
/// Security note:
/// - Only `SUPABASE_URL` and `SUPABASE_PUBLISHABLE_KEY` (anon/publishable key)
///   are allowed on the Flutter client.
/// - NEVER put a Supabase `service_role` key in `.env` or Flutter code.
class SupabaseConfig {
  SupabaseConfig._();

  static const String _defineUrl = String.fromEnvironment('SUPABASE_URL');
  static const String _defineKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
  );
  static const String _definePublicBucket = String.fromEnvironment(
    'SUPABASE_PUBLIC_BUCKET',
  );
  static const String _definePrivateBucket = String.fromEnvironment(
    'SUPABASE_PRIVATE_BUCKET',
  );
  static const String _defineStorageFn = String.fromEnvironment(
    'SUPABASE_STORAGE_EDGE_FUNCTION',
  );

  static String _read(String key, String defineFallback) {
    final v = dotenv.maybeGet(key)?.trim();
    if (v != null && v.isNotEmpty) return v;
    return defineFallback.trim();
  }

  static String get url =>
      _read('SUPABASE_URL', _defineUrl).replaceAll(RegExp(r'/+$'), '');

  static String get publishableKey =>
      _read('SUPABASE_PUBLISHABLE_KEY', _defineKey);

  static String get publicBucket {
    final v = _read('SUPABASE_PUBLIC_BUCKET', _definePublicBucket);
    return v.isEmpty ? 'fixly-public' : v;
  }

  static String get privateBucket {
    final v = _read('SUPABASE_PRIVATE_BUCKET', _definePrivateBucket);
    return v.isEmpty ? 'fixly-private' : v;
  }

  static String get storageEdgeFunction {
    final v = _read('SUPABASE_STORAGE_EDGE_FUNCTION', _defineStorageFn);
    return v.isEmpty ? 'storage-auth' : v;
  }

  static bool get isConfigured => url.isNotEmpty && publishableKey.isNotEmpty;

  static String get edgeFunctionUrl =>
      '$url/functions/v1/$storageEdgeFunction';

  static String missingConfigMessage() {
    final missing = <String>[];
    if (url.isEmpty) missing.add('SUPABASE_URL');
    if (publishableKey.isEmpty) missing.add('SUPABASE_PUBLISHABLE_KEY');
    return 'Supabase Storage is not configured. Missing: ${missing.join(', ')}. '
        'Please set them in your .env file (see .env.example).';
  }
}
