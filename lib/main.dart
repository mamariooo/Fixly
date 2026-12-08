import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'Splash/Splash.dart';
import 'admin/admin_login.dart';
import 'core/services/database_seeder.dart';
import 'firebase_options.dart';
import 'home/Dashboard_Technician/technician_home_screen.dart';
import 'home/home.dart';
import 'home/nearby_technicians_screen.dart';

const String _kPrefLocaleKey = 'app_language_code';

final ValueNotifier<Locale> appLocale = ValueNotifier(const Locale('ar'));
final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();

Future<void> changeLanguage(String languageCode) async {
  if (languageCode != 'ar' && languageCode != 'en') {
    return;
  }

  if (appLocale.value.languageCode != languageCode) {
    appLocale.value = Locale(languageCode);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kPrefLocaleKey, languageCode);
    } catch (_) {}
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Load optional .env before any service that reads Supabase / platform config.
  try {
    await dotenv.load(fileName: '.env', isOptional: true);
  } catch (e) {
    debugPrint('dotenv load notice: $e');
  }

  try {
    final prefs = await SharedPreferences.getInstance();
    final savedLang = prefs.getString(_kPrefLocaleKey);
    if (savedLang == 'en' || savedLang == 'ar') {
      appLocale.value = Locale(savedLang!);
    }
  } catch (e) {
    debugPrint('Locale prefs notice: $e');
  }

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );

    // GoogleSignIn.initialize is called once from AuthService only.
    // Calling it twice (main + AuthService) is undefined behavior on
    // google_sign_in 7.x and can surface as Account reauth failed.

    // Only seeds demo technicians in debug mode when ENABLE_DEMO_SEED=true.
    await DatabaseSeeder.instance.seedIfNeeded();
  } catch (e) {
    debugPrint('Firebase init notice: $e');
  }

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Locale>(
      valueListenable: appLocale,
      builder: (context, locale, child) {
        final isArabic = locale.languageCode == 'ar';

        return MaterialApp(
          navigatorKey: rootNavigatorKey,
          debugShowCheckedModeBanner: false,
          title: 'Fixly',
          locale: locale,
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: ThemeData(
            useMaterial3: true,
            scaffoldBackgroundColor: const Color(0xFFF6F8FC),
            textTheme: isArabic
                ? GoogleFonts.cairoTextTheme()
                : GoogleFonts.manropeTextTheme(),
          ),
          builder: (context, child) {
            return Directionality(
              textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
              child: child ?? const SizedBox.shrink(),
            );
          },
          home: const FixlyApp(),
          routes: {
            '/admin': (context) => const AdminLoginScreen(),
            '/home': (context) => const HomeScreen(),
            '/technician': (context) => const TechnicianHomeScreen(),
            '/nearby': (context) => const NearbyTechniciansScreen(),
          },
        );
      },
    );
  }
}
