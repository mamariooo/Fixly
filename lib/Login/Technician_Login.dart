import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../core/database/user_repository.dart';
import '../core/l10n/app_strings.dart';
import '../core/models/app_user.dart';
import '../core/services/auth_service.dart';
import '../core/theme/app_colors.dart';
import '../core/utils/forgot_password.dart';
import '../core/utils/validators.dart';
import '../home/Dashboard_Technician/technician_home_screen.dart';
import '../main.dart';
import 'Signup_Technician.dart';

const Color kCyan = Color(0xFF14B8D6);
const Color kHeaderSubtitle = Color(0xFF9DB0D3);

class TechnicianLoginScreen extends StatefulWidget {
  const TechnicianLoginScreen({super.key});

  @override
  State<TechnicianLoginScreen> createState() => _TechnicianLoginScreenState();
}

class _TechnicianLoginScreenState extends State<TechnicianLoginScreen> {
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final AuthService _authService = AuthService();

  String? _emailError;
  String? _passError;
  bool _isLoading = false;

  TextStyle _font(
    double size, {
    FontWeight weight = FontWeight.w500,
    Color color = kNavy,
  }) {
    return GoogleFonts.getFont(
      S.isAr ? 'Cairo' : 'Manrope',
      fontSize: size,
      fontWeight: weight,
      color: color,
    );
  }

  Future<void> _onLogin() async {
    final emailError = Validators.emailOrPhone(_emailCtrl.text);
    final passError = Validators.password(_passCtrl.text);

    setState(() {
      _emailError = emailError;
      _passError = passError;
    });

    if (emailError != null || passError != null) return;
    if (_isLoading) return;

    setState(() => _isLoading = true);

    try {
      final result = await _authService.signInWithEmailOrPhone(
        identifier: _emailCtrl.text,
        password: _passCtrl.text,
      );

      if (!mounted) return;

      final appUser = result.appUser;
      String? blockMsg;
      if (appUser == null || !appUser.isTechnician) {
        blockMsg = S.t(
          'This account is not registered as a technician. Apply first.',
          'هذا الحساب غير مسجل كفني. قدّم طلب انضمام أولاً.',
        );
      } else if (appUser.accountStatus == AccountStatus.pendingApproval) {
        blockMsg = S.t(
          'Your application is still under admin review.',
          'طلبك ما زال قيد المراجعة. سيصلك إشعار بعد موافقة الأدمن.',
        );
      } else if (appUser.accountStatus == AccountStatus.rejected) {
        blockMsg = S.t(
          'Your technician application was rejected.',
          'تم رفض طلب الانضمام كفني.',
        );
      } else if (appUser.accountStatus == AccountStatus.suspended) {
        blockMsg = S.t(
          'This account is suspended. Contact support.',
          'تم إيقاف هذا الحساب. تواصل مع الدعم.',
        );
      }

      if (blockMsg != null) {
        await _authService.signOut();
        if (!mounted) return;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(blockMsg)));
        return;
      }

      await UserRepository().switchActiveRole(
        appUser!.uid,
        UserRole.technician,
      );

      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const TechnicianHomeScreen()),
      );
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.message ??
                S.t(
                  'Unable to sign in (${e.code})',
                  'تعذر تسجيل الدخول (${e.code})',
                ),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(S.t('Unable to sign in: $e', 'تعذر تسجيل الدخول: $e')),
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  OutlineInputBorder _border(Color c, [double w = 1]) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(16),
    borderSide: BorderSide(color: c, width: w),
  );

  InputDecoration _decoration(String hint, {String? errorText}) {
    return InputDecoration(
      hintText: hint,
      hintStyle: _font(16, color: kGrey),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
      enabledBorder: _border(kBorder),
      focusedBorder: _border(kBlue, 1.5),
      errorText: errorText,
      errorStyle: _font(13, weight: FontWeight.w600, color: C.error),
      errorBorder: _border(C.error),
      focusedErrorBorder: _border(C.error, 1.5),
    );
  }

  TextStyle get _inputStyle => _font(17);

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(text, style: _font(15, weight: FontWeight.w700)),
  );

  Widget _header() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
      decoration: const BoxDecoration(
        color: kNavy,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(32),
          bottomRight: Radius.circular(32),
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 32),
            Row(
              children: [
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Icon(Icons.hardware, color: kNavy, size: 28),
                ),
                const SizedBox(width: 16),
                Text(
                  'Fixly',
                  style: GoogleFonts.manrope(
                    fontSize: 30,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: kCyan,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'PRO',
                    style: GoogleFonts.manrope(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: kNavy,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Text(
              S.k('tech_portal'),
              style: _font(32, weight: FontWeight.w800, color: Colors.white),
            ),
            const SizedBox(height: 12),
            Text(
              S.k('tech_login_sub'),
              style: _font(17, color: kHeaderSubtitle),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Locale>(
      valueListenable: appLocale,
      builder: (context, _, _) {
        return Scaffold(
          backgroundColor: kBg,
          body: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _header(),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 32),
                      _label(S.k('email_or_phone')),
                      TextField(
                        controller: _emailCtrl,
                        keyboardType: TextInputType.emailAddress,
                        style: _inputStyle,
                        onChanged: (_) {
                          if (_emailError != null) {
                            setState(() => _emailError = null);
                          }
                        },
                        decoration: _decoration(
                          S.k('email_or_phone'),
                          errorText: _emailError,
                        ),
                      ),
                      const SizedBox(height: 20),
                      _label(S.k('password')),
                      TextField(
                        controller: _passCtrl,
                        obscureText: true,
                        style: _inputStyle,
                        onChanged: (_) {
                          if (_passError != null) {
                            setState(() => _passError = null);
                          }
                        },
                        decoration: _decoration(
                          S.k('password'),
                          errorText: _passError,
                        ),
                      ),
                      Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: TextButton(
                          onPressed: _isLoading
                              ? null
                              : () => showForgotPasswordDialog(context),
                          child: Text(
                            S.k('forgot_password'),
                            style: _font(
                              16,
                              weight: FontWeight.w700,
                              color: kBlue,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        height: 60,
                        child: ElevatedButton(
                          onPressed: _isLoading ? null : _onLogin,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: kNavy,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18),
                            ),
                          ),
                          child: _isLoading
                              ? const SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.2,
                                    color: Colors.white,
                                  ),
                                )
                              : Text(
                                  S.k('login'),
                                  style: _font(
                                    18,
                                    weight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                        ),
                      ),
                      const SizedBox(height: 36),
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 24),
                          child: GestureDetector(
                            onTap: _isLoading
                                ? null
                                : () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) =>
                                            const TechnicianApplyScreen(),
                                      ),
                                    );
                                  },
                            child: Text(
                              S.k('new_tech_apply'),
                              style: _font(
                                16,
                                weight: FontWeight.w800,
                                color: kBlue,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
