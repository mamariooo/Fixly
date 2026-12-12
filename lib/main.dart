import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'Splash/Splash.dart';
import 'admin/admin_login.dart';
import 'core/services/database_seeder.dart';
import 'core/theme/app_colors.dart';
import 'firebase_options.dart';
import 'home/Dashboard_Technician/technician_home_screen.dart';
import 'home/home.dart';
import 'home/nearby_technicians_screen.dart';

final ValueNotifier<Locale> appLocale = ValueNotifier(const Locale('en'));

void changeLanguage(String languageCode) {
  if (languageCode != 'ar' && languageCode != 'en') {
    return;
  }

  if (appLocale.value.languageCode != languageCode) {
    appLocale.value = Locale(languageCode);
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );

    // Initialize Google Sign-In
    await GoogleSignIn.instance.initialize(
      serverClientId:
          '998174646288-0sc6rvmk1b3qu36ln995acifec1fq7n4.apps.googleusercontent.com',
    );

    DatabaseSeeder.instance.seedIfNeeded();
  } catch (e) {
    debugPrint('Firebase / Google init notice: $e');
  }

  try {
    await dotenv.load(fileName: '.env', isOptional: true);
  } catch (e) {
    debugPrint('dotenv notice: $e');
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
        final textTheme = isArabic
            ? GoogleFonts.cairoTextTheme()
            : GoogleFonts.manropeTextTheme();
        final fieldBorder = OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: kBorder),
        );

        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'Fixly',
          locale: locale,
          supportedLocales: const [Locale('ar'), Locale('en')],

          // إعدادات الترجمة الداخلية في Flutter
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],

          theme: ThemeData(
            useMaterial3: true,
            scaffoldBackgroundColor: const Color(0xFFF6F8FC),
            colorScheme: ColorScheme.fromSeed(
              seedColor: kNavy,
              primary: kNavy,
              secondary: kBlue,
              surface: Colors.white,
              error: C.error,
            ),
            textTheme: textTheme,
            inputDecorationTheme: InputDecorationTheme(
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 14,
              ),
              hintStyle: textTheme.bodyMedium?.copyWith(color: kGrey),
              labelStyle: textTheme.bodyMedium?.copyWith(color: kGrey),
              floatingLabelStyle: textTheme.bodyMedium?.copyWith(
                color: kBlue,
                fontWeight: FontWeight.w600,
              ),
              errorStyle: textTheme.bodySmall?.copyWith(color: C.error),
              border: fieldBorder,
              enabledBorder: fieldBorder,
              focusedBorder: fieldBorder.copyWith(
                borderSide: const BorderSide(color: kBlue, width: 1.5),
              ),
              disabledBorder: fieldBorder.copyWith(
                borderSide: BorderSide(color: kBorder.withValues(alpha: 0.6)),
              ),
              errorBorder: fieldBorder.copyWith(
                borderSide: const BorderSide(color: C.error),
              ),
              focusedErrorBorder: fieldBorder.copyWith(
                borderSide: const BorderSide(color: C.error, width: 1.5),
              ),
            ),
            dialogTheme: DialogThemeData(
              backgroundColor: Colors.white,
              surfaceTintColor: Colors.transparent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: const BorderSide(color: kBorder),
              ),
              titleTextStyle: textTheme.titleLarge?.copyWith(
                color: kNavy,
                fontWeight: FontWeight.w800,
              ),
              contentTextStyle: textTheme.bodyMedium?.copyWith(color: kNavy),
            ),
            popupMenuTheme: PopupMenuThemeData(
              color: Colors.white,
              surfaceTintColor: Colors.transparent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: const BorderSide(color: kBorder),
              ),
              textStyle: textTheme.bodyMedium?.copyWith(color: kNavy),
            ),
            bottomSheetTheme: const BottomSheetThemeData(
              backgroundColor: Colors.white,
              surfaceTintColor: Colors.transparent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                side: BorderSide(color: kBorder),
              ),
            ),
            textButtonTheme: TextButtonThemeData(
              style: TextButton.styleFrom(
                foregroundColor: kBlue,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            elevatedButtonTheme: ElevatedButtonThemeData(
              style: ElevatedButton.styleFrom(
                backgroundColor: kNavy,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            outlinedButtonTheme: OutlinedButtonThemeData(
              style: OutlinedButton.styleFrom(
                foregroundColor: kNavy,
                side: const BorderSide(color: kBorder),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            iconButtonTheme: IconButtonThemeData(
              style: IconButton.styleFrom(foregroundColor: kNavy),
            ),
            snackBarTheme: SnackBarThemeData(
              behavior: SnackBarBehavior.floating,
              backgroundColor: kNavy,
              contentTextStyle: textTheme.bodyMedium?.copyWith(
                color: Colors.white,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            textSelectionTheme: TextSelectionThemeData(
              cursorColor: kBlue,
              selectionHandleColor: kBlue,
              selectionColor: kBlue.withValues(alpha: 0.2),
            ),
          ),

          builder: (context, child) {
            return Directionality(
              textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
              child: child ?? const SizedBox.shrink(),
            );
          },

          // نقطة البداية
          home: const FixlyApp(),

          // مسارات التطبيق (End Points) المخصصة
          routes: {
            '/admin': (context) =>
                const AdminLoginScreen(), // Endpoint خاص بالأدمن
            '/home': (context) => const HomeScreen(),
            '/technician': (context) => const TechnicianHomeScreen(),
            '/nearby': (context) => const NearbyTechniciansScreen(),
          },
        );
      },
    );
  }
}
