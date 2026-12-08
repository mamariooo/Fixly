import 'package:firebase_auth/firebase_auth.dart';
import 'package:fixly/core/services/auth_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/utils/validators.dart';
import '../main.dart';
import 'admin_home.dart';
import 'admin_theme.dart';

/// Admin sign in: work email + password + verified MFA / server OTP when active.
class AdminLoginScreen extends StatefulWidget {
  const AdminLoginScreen({super.key});

  @override
  State<AdminLoginScreen> createState() => _AdminLoginScreenState();
}

class _AdminLoginScreenState extends State<AdminLoginScreen> {
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _codeCtrl = TextEditingController();
  final _codeFocus = FocusNode();

  bool _hidePass = true;
  bool _isLoading = false;
  String? _emailError;
  String? _passError;
  String? _codeError;

  // Real 2FA challenge state (only active when Firebase MFA or server OTP is configured).
  MultiFactorResolver? _mfaResolver;
  String? _smsVerificationId;
  bool _awaitingServerOtp = false;

  bool get _needsVerificationCode =>
      _mfaResolver != null || _awaitingServerOtp;

  @override
  void initState() {
    super.initState();
    _codeCtrl.addListener(() => setState(() {}));
    _codeFocus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _codeCtrl.dispose();
    _codeFocus.dispose();
    super.dispose();
  }

  Future<void> _onSignIn() async {
    if (_isLoading) return;

    if (_needsVerificationCode) {
      await _verifySecondFactor();
      return;
    }

    final emailError = Validators.email(_emailCtrl.text);
    final passError = Validators.password(_passCtrl.text);

    setState(() {
      _emailError = emailError;
      _passError = passError;
      _codeError = null;
    });

    if (emailError != null || passError != null) return;

    setState(() => _isLoading = true);

    try {
      final outcome = await AuthService().beginAdminSignIn(
        email: _emailCtrl.text.trim(),
        password: _passCtrl.text,
      );

      if (!mounted) return;

      if (outcome.mfaResolver != null) {
        final resolver = outcome.mfaResolver!;
        // If SMS MFA factor is enrolled, initiate SMS verification.
        if (resolver.hints.isNotEmpty &&
            resolver.hints.first is PhoneMultiFactorInfo) {
          final hint = resolver.hints.first as PhoneMultiFactorInfo;
          await FirebaseAuth.instance.verifyPhoneNumber(
            multiFactorSession: resolver.session,
            multiFactorInfo: hint,
            verificationCompleted: (_) {},
            verificationFailed: (e) {
              if (!mounted) return;
              setState(() {
                _codeError =
                    e.message ??
                    tr('Failed to send SMS code.', 'تعذر إرسال رمز التحقق.');
              });
            },
            codeSent: (verificationId, _) {
              if (!mounted) return;
              setState(() => _smsVerificationId = verificationId);
            },
            codeAutoRetrievalTimeout: (_) {},
          );
        }
        setState(() {
          _mfaResolver = resolver;
          _isLoading = false;
        });
        return;
      }

      if (outcome.requiresServerOtp) {
        setState(() {
          _awaitingServerOtp = true;
          _isLoading = false;
        });
        return;
      }

      final res = outcome.result;
      if (res == null) {
        setState(() {
          _isLoading = false;
          _passError = tr(
            'Sign-in failed. Check your credentials.',
            'فشل تسجيل الدخول. تأكد من البيانات.',
          );
        });
        return;
      }

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const AdminHome()),
      );
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        if (e.code == 'unauthorized-admin') {
          _emailError = tr(
            'This account is not an authorized administrator.',
            'هذا الحساب غير مصرّح له كمشرف.',
          );
        } else {
          _passError = tr(
            'Sign-in failed. Check your credentials.',
            'فشل تسجيل الدخول. تأكد من البيانات.',
          );
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _passError = tr(
          'Sign-in failed. Check your credentials.',
          'فشل تسجيل الدخول. تأكد من البيانات.',
        );
      });
    }
  }

  Future<void> _verifySecondFactor() async {
    final code = _codeCtrl.text.trim();
    if (code.length != 6) {
      setState(() {
        _codeError = tr(
          'Enter the 6-digit verification code',
          'أدخل رمز التحقق المكوّن من 6 أرقام',
        );
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _codeError = null;
    });

    try {
      if (_mfaResolver != null) {
        await AuthService().resolveAdminMfa(
          resolver: _mfaResolver!,
          code: code,
          verificationId: _smsVerificationId,
        );
      } else if (_awaitingServerOtp) {
        await AuthService().verifyAdminServerOtp(code);
      }
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const AdminHome()),
      );
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _codeError =
            e.message ??
            tr('Invalid verification code.', 'رمز التحقق غير صحيح.');
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _codeError = tr(
          'Verification failed. Try again.',
          'فشل التحقق. حاول مرة أخرى.',
        );
      });
    }
  }
  // ───────── pieces ─────────

  Widget _logoRow() {
    return Row(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Icon(Icons.build_rounded, color: A.navy, size: 24),
        ),
        const SizedBox(width: 12),
        Text(
          'Fixly',
          style: aText(
            26,
            weight: FontWeight.w800,
            color: Colors.white,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(width: 10),
        Container(
          height: 24,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: A.cyan,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text('ADMIN', style: aText(12, weight: FontWeight.w800)),
        ),
      ],
    );
  }

  Widget _brandPanel({required bool compact}) {
    return Container(
      color: A.navy,
      padding: compact
          ? EdgeInsets.fromLTRB(
              24,
              20 + MediaQuery.of(context).padding.top,
              24,
              32,
            )
          : const EdgeInsets.all(64),
      child: Column(
        mainAxisAlignment: compact
            ? MainAxisAlignment.start
            : MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: compact ? MainAxisSize.min : MainAxisSize.max,
        children: [
          _logoRow(),
          if (compact) const SizedBox(height: 28),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tr('Operations console', 'لوحة العمليات'),
                style: aText(
                  compact ? 30 : 44,
                  weight: FontWeight.w800,
                  color: Colors.white,
                  height: compact ? 1.2 : 1.18,
                  letterSpacing: -1,
                ),
              ),
              const SizedBox(height: 12),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Text(
                  tr(
                    'Monitor requests, technicians, support and AI accuracy in one place.',
                    'تابع الطلبات والفنيين والدعم ودقة الذكاء الاصطناعي في مكان واحد.',
                  ),
                  style: aText(
                    compact ? 15 : 17,
                    weight: FontWeight.w500,
                    color: A.sub,
                    height: 1.65,
                  ),
                ),
              ),
            ],
          ),
          if (!compact)
            Text(
              tr(
                'Authorized Fixly staff only. Verified via Firebase Auth.',
                'للعاملين المصرّح لهم في Fixly فقط. يتم التحقق عبر Firebase Auth.',
              ),
              style: aText(13, weight: FontWeight.w600, color: A.sub),
            ),
        ],
      ),
    );
  }

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(text, style: aText(13)),
  );

  OutlineInputBorder _border(Color c, [double w = 1]) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(14),
    borderSide: BorderSide(color: c, width: w),
  );

  InputDecoration _decoration(
    String hint, {
    String? errorText,
    Widget? suffix,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: aText(15, weight: FontWeight.w500, color: A.grey),
      filled: true,
      fillColor: Colors.white,
      suffixIcon: suffix,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      enabledBorder: _border(A.inputBorder),
      focusedBorder: _border(A.blue, 1.5),
      errorText: errorText,
      errorStyle: aText(12, weight: FontWeight.w600, color: A.red),
      errorBorder: _border(A.red),
      focusedErrorBorder: _border(A.red, 1.5),
    );
  }

  Widget _otpBoxes() {
    final text = _codeCtrl.text;
    final focused = _codeFocus.hasFocus;
    final active = text.length.clamp(0, 5);

    return Stack(
      children: [
        Directionality(
          textDirection: TextDirection.ltr,
          child: Row(
            children: [
              for (var i = 0; i < 6; i++) ...[
                if (i > 0) const SizedBox(width: 10),
                Expanded(
                  child: AspectRatio(
                    aspectRatio: 0.9,
                    child: Container(
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: _codeError != null
                              ? A.red
                              : (focused && i == active)
                              ? A.blue
                              : A.inputBorder,
                          width: (focused && i == active) ? 1.5 : 1,
                        ),
                        boxShadow: (focused && i == active)
                            ? const [
                                BoxShadow(color: A.blueTint, spreadRadius: 4),
                              ]
                            : null,
                      ),
                      child: Text(
                        i < text.length ? text[i] : '',
                        style: aText(20, weight: FontWeight.w800),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        Positioned.fill(
          child: Opacity(
            opacity: 0,
            child: TextField(
              controller: _codeCtrl,
              focusNode: _codeFocus,
              keyboardType: TextInputType.number,
              showCursor: false,
              enableInteractiveSelection: false,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(6),
              ],
              onChanged: (_) {
                if (_codeError != null) setState(() => _codeError = null);
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _form() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          tr('Admin sign in', 'تسجيل دخول المشرف'),
          style: aText(28, weight: FontWeight.w800, letterSpacing: -0.4),
        ),
        const SizedBox(height: 8),
        Text(
          tr(
            'Use your authorized staff credentials. Customers and technicians cannot access this portal.',
            'استخدم بيانات المشرف المعتمدة. لا يمكن للعملاء والفنيين الدخول من هنا.',
          ),
          style: aText(
            15,
            weight: FontWeight.w500,
            color: A.grey,
            height: 1.45,
          ),
        ),
        const SizedBox(height: 24),
        if (!_needsVerificationCode) ...[
          _label(tr('Work email', 'بريد العمل')),
          TextField(
            controller: _emailCtrl,
            keyboardType: TextInputType.emailAddress,
            autocorrect: false,
            style: aText(15, weight: FontWeight.w600),
            onChanged: (_) {
              if (_emailError != null) setState(() => _emailError = null);
            },
            decoration: _decoration('admin@fixly.com', errorText: _emailError),
          ),
          const SizedBox(height: 16),
          _label(tr('Password', 'كلمة المرور')),
          TextField(
            controller: _passCtrl,
            obscureText: _hidePass,
            style: aText(15, weight: FontWeight.w600),
            onChanged: (_) {
              if (_passError != null) setState(() => _passError = null);
            },
            decoration: _decoration(
              '••••••••••',
              errorText: _passError,
              suffix: IconButton(
                onPressed: () => setState(() => _hidePass = !_hidePass),
                icon: Icon(
                  _hidePass
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  color: A.grey,
                  size: 20,
                ),
              ),
            ),
          ),
        ] else ...[
          _label(tr('Two-factor verification code', 'رمز التحقق بخطوتين')),
          Text(
            tr(
              'Enter the 6-digit code from your authenticator app or SMS.',
              'أدخل الرمز المكوّن من 6 أرقام من تطبيق المصادقة أو الرسائل.',
            ),
            style: aText(13, weight: FontWeight.w500, color: A.grey),
          ),
          const SizedBox(height: 12),
          _otpBoxes(),
          if (_codeError != null)
            Padding(
              padding: const EdgeInsets.only(top: 8, left: 4, right: 4),
              child: Text(
                _codeError!,
                style: aText(12, weight: FontWeight.w600, color: A.red),
              ),
            ),
          const SizedBox(height: 8),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              onPressed: _isLoading
                  ? null
                  : () {
                      setState(() {
                        _mfaResolver = null;
                        _awaitingServerOtp = false;
                        _smsVerificationId = null;
                        _codeCtrl.clear();
                        _codeError = null;
                      });
                    },
              child: Text(
                tr('Use another account', 'استخدام حساب آخر'),
                style: aText(13, color: A.linkBlue),
              ),
            ),
          ),
        ],
        const SizedBox(height: 24),
        SizedBox(
          height: 52,
          child: ElevatedButton(
            onPressed: _isLoading ? null : _onSignIn,
            style: ElevatedButton.styleFrom(
              backgroundColor: A.navy,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: _isLoading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Text(
                    _needsVerificationCode
                        ? tr('Verify & Sign in', 'تحقق وسجّل الدخول')
                        : tr('Sign in', 'تسجيل الدخول'),
                    style: aText(16, color: Colors.white),
                  ),
          ),
        ),
        const SizedBox(height: 16),
        Center(
          child: GestureDetector(
            onTap: () => showAdminToast(
              context,
              tr(
                'Contact IT: it@fixly.com',
                'تواصل مع قسم تقنية المعلومات: it@fixly.com',
              ),
            ),
            child: Text(
              tr(
                'Contact IT if you lost access',
                'تواصل مع الدعم التقني إذا فقدت الوصول',
              ),
              textAlign: TextAlign.center,
              style: aText(13, color: A.linkBlue),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: A.warnBg,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            tr(
              'Access requires verified Firebase admin privileges and Firebase MFA when enrolled.',
              'يتطلب الدخول صلاحيات مشرف موثقة في Firebase والتحقق بخطوتين عند تفعيله.',
            ),
            style: aText(
              12,
              weight: FontWeight.w600,
              color: A.warnText,
              height: 1.5,
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Locale>(
      valueListenable: appLocale,
      builder: (context, _, _) {
        return Scaffold(
          backgroundColor: A.bg,
          body: LayoutBuilder(
            builder: (context, c) {
              final wide = c.maxWidth >= 900;

              if (wide) {
                return Row(
                  children: [
                    Expanded(child: _brandPanel(compact: false)),
                    SizedBox(
                      width: 560,
                      child: Center(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.all(48),
                          child: _form(),
                        ),
                      ),
                    ),
                  ],
                );
              }

              return SafeArea(
                top: false,
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _brandPanel(compact: true),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(24, 28, 24, 32),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 520),
                            child: _form(),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}
