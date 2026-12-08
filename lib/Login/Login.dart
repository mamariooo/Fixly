import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../admin/admin_home.dart';
import '../core/database/user_repository.dart';
import '../core/l10n/app_strings.dart';
import '../core/models/app_user.dart';
import '../core/services/auth_service.dart';
import '../core/theme/app_colors.dart';
import '../core/utils/validators.dart';
import '../home/Dashboard_Technician/technician_home_screen.dart';
import '../home/home.dart';
import '../main.dart';
import 'SignUpScreen.dart';

const Color kNavy = Color(0xFF0B1F3A);
const Color kBlue = Color(0xFF1D5FD8);
const Color kBg = Color(0xFFF7F8FC);
const Color kGrey = Color(0xFF6B7587);
const Color kBorder = Color(0xFFDCE0EA);

class FixlyLogo extends StatelessWidget {
  const FixlyLogo({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Image.asset('assets/images/fixly.jpeg', width: 72, height: 72),
        const SizedBox(width: 16),
        Text(
          'Fixly',
          style: GoogleFonts.manrope(
            fontSize: 30,
            fontWeight: FontWeight.w700,
            color: kNavy,
          ),
        ),
      ],
    );
  }
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, this.expectedRole});

  final UserRole? expectedRole;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final AuthService _authService = AuthService();
  final UserRepository _userRepo = UserRepository();

  String? _emailError;
  String? _passError;
  String? _bannerMessage;
  bool _isLoginLoading = false;
  bool _isGoogleLoading = false;

  TextStyle _font(
    double size, {
    FontWeight weight = FontWeight.w600,
    Color color = kNavy,
    double? height,
  }) {
    return GoogleFonts.getFont(
      S.isAr ? 'Cairo' : 'Manrope',
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
    );
  }

  Future<void> _showForgotPasswordDialog() async {
    final ctrl = TextEditingController(text: _emailCtrl.text.trim());
    String? dialogError;
    bool sending = false;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          titlePadding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
          contentPadding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
          actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          title: Text(
            S.k('reset_password'),
            style: _font(20, weight: FontWeight.w800),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                S.k('reset_password_desc'),
                style: _font(
                  14,
                  weight: FontWeight.w500,
                  color: kGrey,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: ctrl,
                keyboardType: TextInputType.emailAddress,
                style: _font(15, weight: FontWeight.w500),
                onChanged: (_) {
                  if (dialogError != null) {
                    setLocal(() => dialogError = null);
                  }
                },
                decoration: InputDecoration(
                  hintText: 'name@example.com',
                  hintStyle: _font(15, weight: FontWeight.w500, color: kGrey),
                  prefixIcon: const Icon(
                    Icons.mail_outline,
                    color: kNavy,
                    size: 20,
                  ),
                  filled: true,
                  fillColor: kBg,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 16,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: kBorder),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: kBlue, width: 1.5),
                  ),
                  errorText: dialogError,
                  errorBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: C.error),
                  ),
                  focusedErrorBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: C.error, width: 1.5),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: sending ? null : () => Navigator.pop(ctx),
              child: Text(
                S.k('cancel'),
                style: _font(14, weight: FontWeight.w700, color: kGrey),
              ),
            ),
            ElevatedButton(
              onPressed: sending
                  ? null
                  : () async {
                      final email = ctrl.text.trim();
                      final err = Validators.email(email);
                      if (err != null) {
                        setLocal(() => dialogError = err);
                        return;
                      }
                      setLocal(() {
                        dialogError = null;
                        sending = true;
                      });
                      try {
                        await _authService.sendPasswordReset(email);
                        if (!ctx.mounted || !mounted) return;
                        Navigator.pop(ctx);
                        setState(() {
                          _bannerMessage = S.k('reset_link_sent');
                        });
                      } on FirebaseAuthException catch (e) {
                        if (!ctx.mounted) return;
                        setLocal(() {
                          sending = false;
                          dialogError =
                              e.message ??
                              S.t(
                                'Unable to send reset link.',
                                'تعذر إرسال رابط إعادة التعيين.',
                              );
                        });
                      } catch (_) {
                        if (!ctx.mounted) return;
                        setLocal(() {
                          sending = false;
                          dialogError = S.t(
                            'Unable to send reset link.',
                            'تعذر إرسال رابط إعادة التعيين.',
                          );
                        });
                      }
                    },
              style: ElevatedButton.styleFrom(
                backgroundColor: kNavy,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: sending
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(
                      S.k('send_link'),
                      style: _font(14, weight: FontWeight.w700, color: Colors.white),
                    ),
            ),
          ],
        ),
      ),
    );
    ctrl.dispose();
  }

  Future<void> _routeAfterAuth(AuthResult result) async {
    AppUser? appUser = result.appUser;

    // Never auto-promote to technician or admin from missing profile creation.
    if (appUser == null) {
      await _userRepo.createUserDoc(
        firebaseUser: result.firebaseUser,
        fullName: result.firebaseUser.displayName ?? 'Fixly User',
        phone: result.firebaseUser.phoneNumber,
        role: UserRole.client,
        isProfileComplete: true,
      );
      appUser = await _userRepo.getUserById(result.firebaseUser.uid);
      if (!mounted) return;
    }

    if (appUser == null) {
      await _authService.signOut();
      if (!mounted) return;
      setState(() {
        _bannerMessage = S.t(
          'Unable to load account details.',
          'تعذر تحميل بيانات الحساب.',
        );
      });
      return;
    }

    // Admins use the same login screen and are routed to AdminHome.
    // Server-side role checks (UserRepository.isVerifiedAdmin) still protect admin pages.
    if (appUser.isAdmin) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const AdminHome()),
      );
      return;
    }

    if (appUser.isPendingTechnician) {
      if (appUser.isClient) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              S.t(
                'Your technician application is pending review. Signed in as Client.',
                'طلبك كفني قيد مراجعة الأدمن، تم الدخول كعميل مؤقتاً.',
              ),
            ),
          ),
        );
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const HomeScreen()),
        );
        return;
      }
      await _authService.signOut();
      if (!mounted) return;
      setState(() {
        _bannerMessage = S.t(
          'Your technician application is still pending admin approval.',
          'طلب انضمامك كفني ما زال قيد مراجعة وموافقة الأدمن.',
        );
      });
      return;
    }

    if (appUser.canOperateAsTechnician &&
        appUser.activeRole == UserRole.technician) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const TechnicianHomeScreen()),
      );
      return;
    }

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const HomeScreen()),
    );
  }

  Future<void> _onLogin() async {
    final emailError = Validators.emailOrPhone(_emailCtrl.text);
    final passError = Validators.password(_passCtrl.text);

    setState(() {
      _emailError = emailError;
      _passError = passError;
      _bannerMessage = null;
    });

    if (emailError != null || passError != null) return;
    if (_isLoginLoading || _isGoogleLoading) return;

    setState(() => _isLoginLoading = true);

    try {
      final result = await _authService.signInWithEmailOrPhone(
        identifier: _emailCtrl.text,
        password: _passCtrl.text,
      );
      if (!mounted) return;
      await _routeAfterAuth(result);
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _bannerMessage =
            e.message ??
            S.t(
              'Unable to sign in (${e.code})',
              'تعذر تسجيل الدخول (${e.code})',
            );
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _bannerMessage = S.t('Unable to sign in: $e', 'تعذر تسجيل الدخول: $e');
      });
    } finally {
      if (mounted) setState(() => _isLoginLoading = false);
    }
  }

  Future<void> _onGoogleLogin() async {
    if (_isGoogleLoading || _isLoginLoading) return;
    setState(() {
      _isGoogleLoading = true;
      _bannerMessage = null;
    });

    try {
      final result = await _authService.signInWithGoogle();
      if (!mounted) return;
      if (result != null) {
        await _routeAfterAuth(result);
      }
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _bannerMessage =
            e.message ??
            S.t(
              'Google sign-in failed (${e.code})',
              'تعذر تسجيل الدخول بجوجل (${e.code})',
            );
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _bannerMessage = S.t(
          'Google sign-in failed: $e',
          'تعذر تسجيل الدخول بجوجل: $e',
        );
      });
    } finally {
      if (mounted) setState(() => _isGoogleLoading = false);
    }
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  InputDecoration _decoration(String hint, IconData icon, {String? errorText}) {
    OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: c, width: w),
    );

    return InputDecoration(
      hintText: hint,
      hintStyle: _font(16, weight: FontWeight.w500, color: kGrey),
      prefixIcon: Icon(icon, color: kNavy, size: 22),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(vertical: 22),
      enabledBorder: border(kBorder),
      focusedBorder: border(kBlue, 1.5),
      errorText: errorText,
      errorStyle: _font(13, weight: FontWeight.w600, color: C.error),
      errorBorder: border(C.error),
      focusedErrorBorder: border(C.error, 1.5),
    );
  }

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(text, style: _font(15, weight: FontWeight.w700)),
  );

  @override
  Widget build(BuildContext context) {
    final isBusy = _isLoginLoading || _isGoogleLoading;

    return ValueListenableBuilder<Locale>(
      valueListenable: appLocale,
      builder: (context, _, _) {
        return Scaffold(
          backgroundColor: kBg,
          body: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: IntrinsicHeight(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 24),
                        const FixlyLogo(),
                        const SizedBox(height: 32),
                        Text(
                          S.k('welcome_back'),
                          style: _font(32, weight: FontWeight.w800),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          S.k('login_subtitle'),
                          style: _font(17, weight: FontWeight.w500, color: kGrey),
                        ),
                        if (_bannerMessage != null) ...[
                          const SizedBox(height: 16),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: kBorder),
                            ),
                            child: Text(
                              _bannerMessage!,
                              style: _font(14, weight: FontWeight.w700),
                            ),
                          ),
                        ],
                        const SizedBox(height: 28),
                        _label(S.k('email_or_phone')),
                        TextField(
                          controller: _emailCtrl,
                          keyboardType: TextInputType.emailAddress,
                          style: _font(17, weight: FontWeight.w500),
                          onChanged: (_) {
                            if (_emailError != null || _bannerMessage != null) {
                              setState(() {
                                _emailError = null;
                                _bannerMessage = null;
                              });
                            }
                          },
                          decoration: _decoration(
                            S.k('email_or_phone'),
                            Icons.mail_outline,
                            errorText: _emailError,
                          ),
                        ),
                        const SizedBox(height: 20),
                        _label(S.k('password')),
                        TextField(
                          controller: _passCtrl,
                          obscureText: true,
                          style: _font(17, weight: FontWeight.w500),
                          onChanged: (_) {
                            if (_passError != null || _bannerMessage != null) {
                              setState(() {
                                _passError = null;
                                _bannerMessage = null;
                              });
                            }
                          },
                          decoration: _decoration(
                            S.k('password'),
                            Icons.lock_outline,
                            errorText: _passError,
                          ),
                        ),
                        Align(
                          alignment: AlignmentDirectional.centerEnd,
                          child: TextButton(
                            onPressed: isBusy
                                ? null
                                : _showForgotPasswordDialog,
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
                            onPressed: isBusy ? null : _onLogin,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: kNavy,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(18),
                              ),
                            ),
                            child: _isLoginLoading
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
                        const SizedBox(height: 22),
                        Row(
                          children: [
                            const Expanded(child: Divider(color: kBorder)),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                              child: Text(
                                S.t('or', 'أو'),
                                style: _font(
                                  15,
                                  weight: FontWeight.w500,
                                  color: kGrey,
                                ),
                              ),
                            ),
                            const Expanded(child: Divider(color: kBorder)),
                          ],
                        ),
                        const SizedBox(height: 22),
                        SizedBox(
                          width: double.infinity,
                          height: 60,
                          child: OutlinedButton.icon(
                            onPressed: isBusy ? null : _onGoogleLogin,
                            icon: _isGoogleLoading
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(
                                    Icons.g_mobiledata,
                                    color: kNavy,
                                    size: 32,
                                  ),
                            label: Text(
                              S.k('continue_google'),
                              style: _font(18, weight: FontWeight.w700),
                            ),
                            style: OutlinedButton.styleFrom(
                              backgroundColor: Colors.white,
                              side: const BorderSide(color: kBorder),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(18),
                              ),
                            ),
                          ),
                        ),
                        const Spacer(),
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 24),
                          child: Center(
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  S.k('new_to_fixly'),
                                  style: _font(
                                    16,
                                    weight: FontWeight.w500,
                                    color: kGrey,
                                  ),
                                ),
                                GestureDetector(
                                  onTap: isBusy
                                      ? null
                                      : () {
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (context) =>
                                                  const SignUpScreen(),
                                            ),
                                          );
                                        },
                                  child: Text(
                                    S.k('create_account'),
                                    style: _font(
                                      16,
                                      weight: FontWeight.w800,
                                      color: kBlue,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
