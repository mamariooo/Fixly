import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../core/l10n/app_strings.dart';
import '../core/services/auth_service.dart';
import '../core/theme/app_colors.dart';
import '../core/utils/validators.dart';
import '../home/home.dart';
import '../main.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();

  final AuthService _authService = AuthService();

  String? _nameError;
  String? _phoneError;
  String? _emailError;
  String? _passError;
  String? _confirmError;
  bool _isLoading = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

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

  OutlineInputBorder _border(Color c, [double w = 1]) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(16),
    borderSide: BorderSide(color: c, width: w),
  );

  InputDecoration _decoration({
    String? hint,
    Widget? prefix,
    String? errorText,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: _font(16, color: kGrey),
      prefixIcon: prefix,
      prefixIconConstraints: prefix == null
          ? null
          : const BoxConstraints(minWidth: 0, minHeight: 0),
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

  Widget _phoneField() {
    return TextField(
      controller: _phoneCtrl,
      keyboardType: TextInputType.phone,
      style: _inputStyle,
      onChanged: (_) {
        if (_phoneError != null) setState(() => _phoneError = null);
      },
      decoration: _decoration(
        hint: '100 123 4567',
        errorText: _phoneError,
        prefix: Padding(
          padding: const EdgeInsets.only(left: 20, right: 14),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('+20', style: _font(17, weight: FontWeight.w800)),
              const SizedBox(width: 14),
              Container(width: 1, height: 28, color: kBorder),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _onCreateAccount() async {
    final nameError = Validators.fullName(_nameCtrl.text);
    final phoneError = Validators.phone(_phoneCtrl.text);
    final emailError = Validators.email(_emailCtrl.text);
    final passError = Validators.password(_passCtrl.text);
    final confirmError = Validators.confirmPassword(
      _passCtrl.text,
      _confirmCtrl.text,
    );

    setState(() {
      _nameError = nameError;
      _phoneError = phoneError;
      _emailError = emailError;
      _passError = passError;
      _confirmError = confirmError;
    });

    if ([
      nameError,
      phoneError,
      emailError,
      passError,
      confirmError,
    ].any((e) => e != null)) {
      return;
    }

    if (_isLoading) return;
    setState(() => _isLoading = true);

    final trimmedName = _nameCtrl.text.trim();
    final trimmedPhone = _phoneCtrl.text.trim();

    try {
      await _authService.signUpClient(
        fullName: trimmedName,
        phone: trimmedPhone,
        email: _emailCtrl.text,
        password: _passCtrl.text,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            S.t(
              'Account created. Welcome, $trimmedName!',
              'تم إنشاء الحساب. أهلاً بك، $trimmedName!',
            ),
          ),
        ),
      );

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const HomeScreen()),
        (route) => false,
      );
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      if (e.code == 'phone-already-in-use') {
        setState(
          () => _phoneError = S.t(
            'This phone number is already registered',
            'رقم الهاتف مسجل بالفعل',
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              e.message ??
                  S.t(
                    'Unable to create account (${e.code})',
                    'تعذر إنشاء الحساب (${e.code})',
                  ),
            ),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            S.t('Error creating account: $e', 'حدث خطأ أثناء إنشاء الحساب: $e'),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Locale>(
      valueListenable: appLocale,
      builder: (context, _, _) {
        return Scaffold(
          backgroundColor: kBg,
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 16),
                  InkWell(
                    onTap: () => Navigator.maybePop(context),
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: kBorder.withValues(alpha: 0.6),
                        ),
                      ),
                      child: const Icon(
                        Icons.chevron_left,
                        color: kNavy,
                        size: 28,
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),
                  Text(
                    S.k('create_account'),
                    style: _font(32, weight: FontWeight.w800),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    S.k('create_account_sub'),
                    style: _font(17, color: kGrey),
                  ),
                  const SizedBox(height: 24),
                  _label(S.k('full_name')),
                  TextField(
                    controller: _nameCtrl,
                    textCapitalization: TextCapitalization.words,
                    style: _inputStyle,
                    onChanged: (_) {
                      if (_nameError != null) setState(() => _nameError = null);
                    },
                    decoration: _decoration(
                      hint: S.k('full_name'),
                      errorText: _nameError,
                    ),
                  ),
                  const SizedBox(height: 20),
                  _label(S.k('phone')),
                  _phoneField(),
                  const SizedBox(height: 20),
                  _label(S.k('email')),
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
                      hint: S.k('email'),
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
                      if (_passError != null) setState(() => _passError = null);
                    },
                    decoration: _decoration(
                      hint: S.k('password'),
                      errorText: _passError,
                    ),
                  ),
                  const SizedBox(height: 20),
                  _label(S.k('confirm_password')),
                  TextField(
                    controller: _confirmCtrl,
                    obscureText: true,
                    style: _inputStyle,
                    onChanged: (_) {
                      if (_confirmError != null) {
                        setState(() => _confirmError = null);
                      }
                    },
                    decoration: _decoration(
                      hint: S.k('confirm_password'),
                      errorText: _confirmError,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    S.k('terms_agree'),
                    style: _font(14, color: kGrey),
                  ),
                  const SizedBox(height: 28),
                  SizedBox(
                    width: double.infinity,
                    height: 60,
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _onCreateAccount,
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
                              S.k('create_account'),
                              style: _font(
                                18,
                                weight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
