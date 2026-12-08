import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Gemini configuration.
///
/// SECURITY NOTE (production):
/// Shipping a real GEMINI_API_KEY inside the Flutter client (via .env asset
/// or --dart-define) allows extraction from the APK/IPA. Prefer proxying
/// Gemini calls through a backend / Edge Function with auth + rate limits
/// for production builds. The client-side key is acceptable only for local
/// development and internal testing.
class AiConfig {
  AiConfig._();

  static const String _envDefineKey = String.fromEnvironment('GEMINI_API_KEY');
  static const String _envDefineModel = String.fromEnvironment('GEMINI_MODEL');

  static String get geminiApiKey {
    final dotEnvKey = dotenv.maybeGet('GEMINI_API_KEY')?.trim() ?? '';
    if (dotEnvKey.isNotEmpty && dotEnvKey != 'your_gemini_api_key_here') {
      return dotEnvKey;
    }
    final def = _envDefineKey.trim();
    if (def == 'your_gemini_api_key_here') return '';
    return def;
  }

  static String get geminiModel {
    final envModel = dotenv.maybeGet('GEMINI_MODEL')?.trim();
    if (envModel != null && envModel.isNotEmpty) return envModel;
    final defModel = _envDefineModel.trim();
    if (defModel.isNotEmpty) return defModel;
    return 'gemini-2.5-flash';
  }

  static bool get hasApiKey => geminiApiKey.isNotEmpty;

  static String missingKeyMessage() =>
      'GEMINI_API_KEY is not configured in .env. Using offline rule-based fallback.';
}
