import 'dart:ui' show PathMetric;

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';

import '../core/database/user_repository.dart';
import '../core/l10n/app_strings.dart';
import '../core/services/auth_service.dart';
import '../core/services/storage_service.dart';
import '../core/services/technician_application_store.dart';
import '../core/theme/app_colors.dart';
import '../core/utils/validators.dart';
import '../main.dart';
import 'Technician_Login.dart';

class TechnicianApplyScreen extends StatefulWidget {
  const TechnicianApplyScreen({super.key});

  @override
  State<TechnicianApplyScreen> createState() => _TechnicianApplyScreenState();
}

class _TechnicianApplyScreenState extends State<TechnicianApplyScreen> {
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _yearsCtrl = TextEditingController();
  final _areaCtrl = TextEditingController();
  final _passCtrl = TextEditingController();

  final AuthService _authService = AuthService();

  final List<String> _skills = const [
    'Air Conditioning',
    'Electrical',
    'Plumbing',
    'Carpentry',
    'Painting',
    'Appliances',
  ];
  String? _selectedSkill;

  String? _idPhotoName;
  Uint8List? _idDocumentBytes;
  final ImagePicker _picker = ImagePicker();

  String? _nameError;
  String? _phoneError;
  String? _emailError;
  String? _skillError;
  String? _yearsError;
  String? _areaError;
  String? _idError;
  String? _passError;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _yearsCtrl.dispose();
    _areaCtrl.dispose();
    _passCtrl.dispose();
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
      errorText: errorText,
      errorStyle: _font(13, weight: FontWeight.w600, color: C.error),
      errorBorder: _border(C.error),
      focusedErrorBorder: _border(C.error, 1.5),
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
        hint: '101 234 5678',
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

  Widget _skillDropdown() {
    return InputDecorator(
      decoration: _decoration(errorText: _skillError).copyWith(
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _selectedSkill,
          isExpanded: true,
          hint: Text(
            S.k('select_main_skill'),
            style: _font(16, color: kGrey),
          ),
          icon: const Icon(Icons.keyboard_arrow_down, color: kNavy),
          borderRadius: BorderRadius.circular(16),
          dropdownColor: Colors.white,
          style: _inputStyle,
          items: _skills
              .map(
                (s) => DropdownMenuItem(
                  value: s,
                  child: Text(S.categoryLabel(s)),
                ),
              )
              .toList(),
          onChanged: (v) => setState(() {
            _selectedSkill = v;
            _skillError = null;
          }),
        ),
      ),
    );
  }

  Future<void> _pickIdPhoto() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: Text(S.k('take_photo')),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: Text(S.k('choose_gallery')),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null) return;

    try {
      final file = await _picker.pickImage(source: source, imageQuality: 80);
      if (file == null || !mounted) return;
      final bytes = await file.readAsBytes();
      StorageService.instance.validateFile(
        bytes: bytes,
        fileName: file.name,
        isDocument: true,
      );
      if (!mounted) return;
      setState(() {
        _idPhotoName = file.name;
        _idDocumentBytes = bytes;
        _idError = null;
      });
    } on StorageException catch (e) {
      if (!mounted) return;
      setState(() => _idError = e.message);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            S.t(
              'Could not open the camera/gallery',
              'تعذر فتح الكاميرا أو المعرض',
            ),
          ),
        ),
      );
    }
  }

  Future<void> _submit() async {
    final nameError = Validators.fullName(_nameCtrl.text);
    final phoneError = Validators.phone(_phoneCtrl.text);
    final emailError = Validators.email(_emailCtrl.text);
    final skillError = _selectedSkill == null
        ? S.k('select_main_skill')
        : null;
    final yearsError = Validators.years(_yearsCtrl.text);
    final areaError = Validators.required(
      _areaCtrl.text,
      S.k('required_field'),
    );
    final idError = _idPhotoName == null || _idDocumentBytes == null
        ? S.t('National ID photo is required', 'صورة إثبات الهوية مطلوبة')
        : null;
    final passError = Validators.password(_passCtrl.text);

    setState(() {
      _nameError = nameError;
      _phoneError = phoneError;
      _emailError = emailError;
      _skillError = skillError;
      _yearsError = yearsError;
      _areaError = areaError;
      _idError = idError;
      _passError = passError;
    });

    if ([
      nameError,
      phoneError,
      emailError,
      skillError,
      yearsError,
      areaError,
      idError,
      passError,
    ].any((e) => e != null)) {
      return;
    }

    if (_isSubmitting) return;
    setState(() => _isSubmitting = true);

    final name = _nameCtrl.text.trim();
    final rawPhone = _phoneCtrl.text.trim();
    final normalizedPhone = normalizeEgyptPhone(rawPhone);
    final email = _emailCtrl.text.trim();
    final skill = _selectedSkill!;
    final years = _yearsCtrl.text.trim();
    final area = _areaCtrl.text.trim();
    final idPhotoName = _idPhotoName!;
    final idBytes = _idDocumentBytes!;

    User? createdUser;
    try {
      final authResult = await _authService.signUpTechnician(
        fullName: name,
        phone: rawPhone,
        email: email,
        password: _passCtrl.text,
        area: area,
        specialty: skill,
      );
      createdUser = authResult.firebaseUser;

      // Upload supporting National ID document securely to private Supabase bucket.
      final upload = await StorageService.instance.uploadPrivateDocument(
        bytes: idBytes,
        fileName: idPhotoName,
      );

      await TechnicianApplicationStore.instance.submitApplication(
        uid: createdUser.uid,
        fullName: name,
        phone: normalizedPhone,
        email: email,
        skill: skill,
        years: years,
        area: area,
        idPhotoName: idPhotoName,
        idDocumentPath: upload.path,
      );

      await _authService.signOut();

      if (!mounted) return;

      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          title: Text(S.k('app_received_title')),
          content: Text(S.k('app_received_body')),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(S.k('ok')),
            ),
          ],
        ),
      );
      if (!mounted) return;

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const TechnicianLoginScreen()),
        (route) => route.isFirst,
      );
    } on FirebaseAuthException catch (e) {
      if (createdUser != null) {
        await _authService.rollbackNewUser(createdUser);
      }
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
                    'Unable to submit application (${e.code})',
                    'تعذر إرسال الطلب (${e.code})',
                  ),
            ),
          ),
        );
      }
    } catch (e) {
      if (createdUser != null) {
        await _authService.rollbackNewUser(createdUser);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            S.t('Unable to submit application: $e', 'تعذر إرسال الطلب: $e'),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Widget _uploadBox() {
    return GestureDetector(
      onTap: _pickIdPhoto,
      child: CustomPaint(
        painter: _DashedBorderPainter(
          color: _idError != null ? C.error : kBorder,
          radius: 16,
        ),
        child: Container(
          width: double.infinity,
          height: 86,
          padding: const EdgeInsets.symmetric(horizontal: 28),
          alignment: AlignmentDirectional.centerStart,
          child: Row(
            children: [
              Icon(
                Icons.file_upload_outlined,
                color: _idPhotoName == null ? kGrey : kNavy,
                size: 26,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  _idPhotoName ?? S.k('upload_photo'),
                  overflow: TextOverflow.ellipsis,
                  style: _font(17, color: _idPhotoName == null ? kGrey : kNavy),
                ),
              ),
            ],
          ),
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
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 16),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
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
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              S.k('join_as_tech'),
                              style: _font(24, weight: FontWeight.w800),
                            ),
                            Text(
                              S.k('we_review_every_app'),
                              style: _font(14, color: kGrey),
                            ),
                          ],
                        ),
                      ),
                    ],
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
                  _label(S.k('main_skill')),
                  _skillDropdown(),
                  const SizedBox(height: 20),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _label(S.k('years_experience')),
                            TextField(
                              controller: _yearsCtrl,
                              keyboardType: TextInputType.number,
                              style: _inputStyle,
                              onChanged: (_) {
                                if (_yearsError != null) {
                                  setState(() => _yearsError = null);
                                }
                              },
                              decoration: _decoration(
                                hint: '0',
                                errorText: _yearsError,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _label(S.k('area')),
                            TextField(
                              controller: _areaCtrl,
                              style: _inputStyle,
                              onChanged: (_) {
                                if (_areaError != null) {
                                  setState(() => _areaError = null);
                                }
                              },
                              decoration: _decoration(
                                hint: S.k('area'),
                                errorText: _areaError,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  _label(S.k('national_id_photo')),
                  _uploadBox(),
                  if (_idError != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8, left: 4, right: 4),
                      child: Text(
                        _idError!,
                        style: _font(
                          13,
                          weight: FontWeight.w600,
                          color: C.error,
                        ),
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
                      hint: S.k('at_least_8_chars'),
                      errorText: _passError,
                    ),
                  ),
                  const SizedBox(height: 28),
                  SizedBox(
                    width: double.infinity,
                    height: 60,
                    child: ElevatedButton(
                      onPressed: _isSubmitting ? null : _submit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: kNavy,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                      child: _isSubmitting
                          ? const SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                color: Colors.white,
                              ),
                            )
                          : Text(
                              S.k('submit_application'),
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

class _DashedBorderPainter extends CustomPainter {
  final Color color;
  final double radius;
  static const double dashWidth = 6;
  static const double dashGap = 4;

  _DashedBorderPainter({required this.color, this.radius = 16});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius)),
      );

    for (final PathMetric metric in path.computeMetrics()) {
      double distance = 0;
      while (distance < metric.length) {
        canvas.drawPath(
          metric.extractPath(distance, distance + dashWidth),
          paint,
        );
        distance += dashWidth + dashGap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedBorderPainter old) =>
      old.color != color || old.radius != radius;
}
