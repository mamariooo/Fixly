import 'dart:typed_data';
import 'package:fixly/core/services/ai_models.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';

import '../core/l10n/app_strings.dart';
import '../core/services/fixly_ai_service.dart';
import '../core/services/storage_service.dart';
import '../core/theme/app_colors.dart';
import '../main.dart';
import 'ai_chat_screen.dart';

const Color _iconBg = Color(0xFFDCE9FF);
const Color _dropFill = Color(0xFFF0F5FD);
const Color _dropBorder = Color(0xFFA9BAD3);
const Color _stepInactiveBg = Color(0xFFE6EAF2);
const Color _stepLine = Color(0xFFE1E5EE);

class AiImageAnalysisScreen extends StatefulWidget {
  const AiImageAnalysisScreen({super.key});

  @override
  State<AiImageAnalysisScreen> createState() => _AiImageAnalysisScreenState();
}

class _AiImageAnalysisScreenState extends State<AiImageAnalysisScreen> {
  // 0 = Upload, 1 = Analyzing, 2 = Result
  int _step = 0;
  final ImagePicker _picker = ImagePicker();
  Uint8List? _imageBytes;
  String? _imagePath;
  String? _imageName;
  AiDiagnosisResult? _result;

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

  Future<void> _choosePhoto() async {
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
    if (source == null || !mounted) return;

    try {
      final file = await _picker.pickImage(source: source, imageQuality: 80);
      if (file == null || !mounted) return;
      final bytes = await file.readAsBytes();
      StorageService.instance.validateFile(
        bytes: bytes,
        fileName: file.name,
        isDocument: false,
      );
      if (!mounted) return;

      setState(() {
        _imageBytes = bytes;
        _imagePath = file.path;
        _imageName = file.name;
        _step = 1;
      });

      final diagnosis = await FixlyAiService.instance.diagnoseProblem(
        description: S.t(
          'Analyze this home maintenance problem photo',
          'تحليل صورة مشكلة الصيانة المنزلية المرفقة',
        ),
        imageBytes: bytes,
      );

      if (!mounted) return;

      setState(() {
        _result = diagnosis;
        _step = 2;
      });
    } on StorageException catch (e) {
      if (!mounted) return;
      setState(() => _step = 0);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.message)));
    } catch (_) {
      if (!mounted) return;
      setState(() => _step = 0);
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

  void _reset() {
    setState(() {
      _step = 0;
      _imageBytes = null;
      _imagePath = null;
      _imageName = null;
      _result = null;
    });
  }

  void _continueWithResult() {
    final r = _result;
    if (r == null) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => AiChatScreen(
          initialPhotoBytes: _imageBytes,
          initialPhotoPath: _imagePath,
          initialPhotoName: _imageName,
          initialMessage: S.t(
            'Image analysis detected (${r.serviceCategory}): ${r.issueSummary} (Urgency: ${r.urgency}).',
            'تحليل الصورة أظهر عطل في (${S.categoryLabel(r.serviceCategory)}): ${r.issueSummary} (الأهمية: ${r.urgency}).',
          ),
        ),
      ),
    );
  }

  Widget _header() {
    return Row(
      children: [
        InkWell(
          onTap: () => Navigator.maybePop(context),
          borderRadius: BorderRadius.circular(16),
          child: Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: kBorder.withValues(alpha: 0.6)),
            ),
            child: const Icon(Icons.arrow_back, color: kNavy, size: 24),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Text(
            S.t('AI Image Analysis', 'تحليل الصور بالذكاء الاصطناعي'),
            style: _font(20, weight: FontWeight.w800),
          ),
        ),
      ],
    );
  }

  Widget _stepItem(int index, String label) {
    final active = index <= _step;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 32,
          height: 32,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? kNavy : _stepInactiveBg,
            shape: BoxShape.circle,
          ),
          child: Text(
            '${index + 1}',
            style: GoogleFonts.manrope(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: active ? Colors.white : kGrey,
            ),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: _font(
            14,
            weight: active ? FontWeight.w800 : FontWeight.w600,
            color: active ? kNavy : kGrey,
          ),
        ),
      ],
    );
  }

  Widget _stepLineWidget() {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Container(height: 2, color: _stepLine),
      ),
    );
  }

  Widget _stepper() {
    return Row(
      children: [
        _stepItem(0, S.t('Upload', 'رفع الصورة')),
        _stepLineWidget(),
        _stepItem(1, S.t('Analyzing', 'جاري التحليل')),
        _stepLineWidget(),
        _stepItem(2, S.t('Result', 'النتيجة')),
      ],
    );
  }

  Widget _uploadBox() {
    return GestureDetector(
      onTap: _choosePhoto,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
        decoration: BoxDecoration(
          color: _dropFill,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: _dropBorder, width: 1.5),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                color: _iconBg,
                borderRadius: BorderRadius.circular(28),
              ),
              child: const Icon(Icons.photo_camera, color: kBlue, size: 40),
            ),
            const SizedBox(height: 20),
            Text(
              S.t(
                'Upload a photo of the problem',
                'ارفع صورة واضحة للعطل أو المشكلة',
              ),
              textAlign: TextAlign.center,
              style: _font(20, weight: FontWeight.w800),
            ),
            const SizedBox(height: 10),
            Text(
              S.t(
                'Clear, well-lit photos give better Gemini AI diagnosis and technician matching.',
                'الصور الواضحة تساعد Gemini AI في تحديد العطل بدقة وترشيح الفني الأنسب.',
              ),
              textAlign: TextAlign.center,
              style: _font(14, color: kGrey),
            ),
          ],
        ),
      ),
    );
  }

  Widget _analyzingView() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_imageBytes != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Image.memory(
                _imageBytes!,
                width: 180,
                height: 180,
                fit: BoxFit.cover,
              ),
            ),
          const SizedBox(height: 24),
          const CircularProgressIndicator(color: kBlue),
          const SizedBox(height: 18),
          Text(
            S.k('analysis_pending'),
            textAlign: TextAlign.center,
            style: _font(18, weight: FontWeight.w800),
          ),
        ],
      ),
    );
  }

  Widget _resultRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: _font(12, weight: FontWeight.w800, color: kGrey),
          ),
          const SizedBox(height: 3),
          Text(value, style: _font(16, weight: FontWeight.w800)),
        ],
      ),
    );
  }

  Widget _resultView() {
    final r = _result!;
    final percent = (r.confidence * 100).round();

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_imageBytes != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Image.memory(
                _imageBytes!,
                width: double.infinity,
                height: 200,
                fit: BoxFit.cover,
              ),
            ),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: kBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: r.isFromGemini
                        ? const Color(0xFFDDF3E6)
                        : const Color(0xFFFEF0C7),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    r.isFromGemini
                        ? S.k('gemini_source')
                        : S.k('fallback_source'),
                    style: _font(
                      12,
                      weight: FontWeight.w700,
                      color: r.isFromGemini
                          ? const Color(0xFF14733A)
                          : const Color(0xFF7A2E0E),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                _resultRow(
                  S.k('detected_service'),
                  S.categoryLabel(r.serviceCategory),
                ),
                _resultRow(S.k('possible_issue'), r.issueSummary),
                _resultRow(
                  S.t('Difficulty Level', 'مستوى الخبرة المطلوبة'),
                  r.needsExpert ? S.k('needs_expert') : S.k('general_tech'),
                ),
                _resultRow(S.t('Urgency', 'الأهمية'), r.urgency),
                Text(
                  '${S.k('ai_confidence')}  $percent%',
                  style: _font(12, weight: FontWeight.w800, color: kGrey),
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: r.confidence,
                    minHeight: 7,
                    color: kBlue,
                    backgroundColor: _stepInactiveBg,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _body() {
    switch (_step) {
      case 1:
        return _analyzingView();
      case 2:
        return _resultView();
      default:
        return _uploadBox();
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
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _header(),
                  const SizedBox(height: 16),
                  _stepper(),
                  const SizedBox(height: 16),
                  Expanded(child: _body()),
                  const SizedBox(height: 16),
                  if (_step != 1)
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton(
                        onPressed: _step == 0
                            ? _choosePhoto
                            : _continueWithResult,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: kNavy,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: Text(
                          _step == 0
                              ? S.t('Choose photo', 'اختيار صورة')
                              : S.t(
                                  'Continue to AI Chat & Technician Match',
                                  'المتابعة لترشيح الفني والطلب',
                                ),
                          style: _font(
                            16,
                            weight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  if (_step == 2)
                    Center(
                      child: TextButton(
                        onPressed: _reset,
                        child: Text(
                          S.t('Analyze another photo', 'تحليل صورة أخرى'),
                          style: _font(
                            15,
                            weight: FontWeight.w700,
                            color: kBlue,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
