import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../core/database/user_repository.dart';
import '../core/l10n/app_strings.dart';
import '../core/services/auth_service.dart';
import '../core/theme/app_colors.dart';
import '../core/utils/validators.dart';
import '../home/home.dart';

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
      hintStyle: GoogleFonts.manrope(color: kGrey),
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
      errorStyle: GoogleFonts.manrope(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: C.error,
      ),
      errorBorder: _border(C.error),
      focusedErrorBorder: _border(C.error, 1.5),
    );
  }

  TextStyle get _inputStyle => GoogleFonts.manrope(fontSize: 17, color: kNavy);

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      text,
      style: GoogleFonts.manrope(
        fontSize: 15,
        fontWeight: FontWeight.w700,
        color: kNavy,
      ),
    ),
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
              Text(
                '+20',
                style: GoogleFonts.manrope(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: kNavy,
                ),
              ),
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
    final trimmedName = _nameCtrl.text.trim();
    final trimmedPhone = _phoneCtrl.text.trim();
    if (await UserRepository().isPhoneTaken(trimmedPhone)) {
      if (!mounted) return;
      setState(
        () => _phoneError = S.t(
          'This phone number is already registered',
          'رقم الهاتف مسجل بالفعل',
        ),
      );
      return;
    }
    if (_isLoading) return;
    setState(() => _isLoading = true);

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
              'تم إنشاء الحساب. أهلاً بك يا $trimmedName!',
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
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            S.t(
              'An error occurred while creating the account: $e',
              'حدث خطأ أثناء إنشاء الحساب: $e',
            ),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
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
                    border: Border.all(color: kBorder.withValues(alpha: 0.6)),
                  ),
                  child: const Icon(Icons.chevron_left, color: kNavy, size: 28),
                ),
              ),
              const SizedBox(height: 28),
              Text(
                S.t('Create Account', 'إنشاء حساب'),
                style: GoogleFonts.manrope(
                  fontSize: 34,
                  fontWeight: FontWeight.w800,
                  color: kNavy,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                S.t('Takes under a minute.', 'لن يستغرق الأمر أكثر من دقيقة.'),
                style: GoogleFonts.manrope(fontSize: 17, color: kGrey),
              ),
              const SizedBox(height: 24),
              _label(S.t('Full name', 'الاسم بالكامل')),
              TextField(
                controller: _nameCtrl,
                textCapitalization: TextCapitalization.words,
                style: _inputStyle,
                onChanged: (_) {
                  if (_nameError != null) setState(() => _nameError = null);
                },
                decoration: _decoration(
                  hint: S.t('Full name', 'الاسم بالكامل'),
                  errorText: _nameError,
                ),
              ),
              const SizedBox(height: 20),
              _label(S.t('Phone', 'رقم الهاتف')),
              _phoneField(),
              const SizedBox(height: 20),
              _label(S.t('Email', 'البريد الإلكتروني')),
              TextField(
                controller: _emailCtrl,
                keyboardType: TextInputType.emailAddress,
                style: _inputStyle,
                onChanged: (_) {
                  if (_emailError != null) setState(() => _emailError = null);
                },
                decoration: _decoration(
                  hint: S.t('Email', 'البريد الإلكتروني'),
                  errorText: _emailError,
                ),
              ),
              const SizedBox(height: 20),
              _label(S.password),
              TextField(
                controller: _passCtrl,
                obscureText: true,
                style: _inputStyle,
                onChanged: (_) {
                  if (_passError != null) setState(() => _passError = null);
                },
                decoration: _decoration(
                  hint: S.password,
                  errorText: _passError,
                ),
              ),
              const SizedBox(height: 20),
              _label(S.t('Confirm password', 'تأكيد كلمة المرور')),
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
                  hint: S.t('Confirm password', 'تأكيد كلمة المرور'),
                  errorText: _confirmError,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                S.t(
                  'By continuing you agree to the Terms and Privacy Policy.',
                  'بالمتابعة فإنك توافق على الشروط وسياسة الخصوصية.',
                ),
                style: GoogleFonts.manrope(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: kGrey,
                ),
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
                          S.t('Create Account', 'إنشاء حساب'),
                          style: GoogleFonts.manrope(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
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
  }
}
