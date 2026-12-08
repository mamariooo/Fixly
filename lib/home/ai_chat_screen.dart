import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart';
import '../core/services/fixly_ai_service.dart';
import 'BookingsTab.dart';
import 'nearby_technicians_screen.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../core/database/user_repository.dart';
import '../core/l10n/app_strings.dart';
import '../core/models/technician_model.dart';
import '../core/services/booking_store.dart';
import '../core/services/database_seeder.dart';

import '../core/services/profile_store.dart';
import '../core/services/storage_service.dart';
import '../core/theme/app_colors.dart';
import '../core/utils/address_dialog.dart';
import '../main.dart';

import 'ai_chat_models.dart';
import 'ai_chat_widgets.dart';

class AiChatScreen extends StatefulWidget {
  const AiChatScreen({
    super.key,
    this.initialMessage,
    this.preSelectedTechnician,
    this.initialPhotoPath,
    this.initialPhotoBytes,
    this.initialPhotoName,
  });

  final String? initialMessage;
  final TechnicianModel? preSelectedTechnician;
  final String? initialPhotoPath;
  final Uint8List? initialPhotoBytes;
  final String? initialPhotoName;

  @override
  State<AiChatScreen> createState() => _AiChatScreenState();
}

class _AiChatScreenState extends State<AiChatScreen> {
  final _inputCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  final ImagePicker _picker = ImagePicker();

  bool _isTyping = false;
  bool _isCreatingBooking = false;
  final Set<String> _requestedTechIds = {};
  final List<PendingAiPhoto> _attachedPhotos = [];
  PendingAiPhoto? _activeDraftPhoto;
  String? _userPreferredArea;

  final List<AiChatMessage> _messages = [];

  @override
  void initState() {
    super.initState();
    _loadPreferredArea();

    _messages.add(
      AiChatMessage.ai(
        S.t(
          'Hello! I am Fixly AI Maintenance Assistant. Describe your home maintenance problem or attach a photo, and I will analyze it and match you with verified technicians.',
          'مرحباً بك! أنا مساعد Fixly الذكي للصيانة. اشرح لي مشكلة الصيانة المنزلية أو أرفق صورة وسأقوم بتحليلها وترشيح الفنيين المناسبين من قاعدة البيانات.',
        ),
        options: S.isAr
            ? const [
                'التكييف مش بيسقع وبيطلع صوت',
                'عندي تسريب مياه في المطبخ',
                'فيشة أو مفتاح كهرباء بيشرز',
              ]
            : const [
                'AC is running but not cooling',
                'Water leak under the kitchen sink',
                'Electrical socket is sparking',
              ],
      ),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final initBytes = widget.initialPhotoBytes;
      if (initBytes != null && initBytes.isNotEmpty) {
        final name = widget.initialPhotoName ?? 'problem_photo.jpg';
        _handleIncomingPhoto(
          name,
          initBytes,
          mimeType: _inferMimeType(name),
          initialText: widget.initialMessage,
        );
      } else if (widget.initialMessage != null &&
          widget.initialMessage!.trim().isNotEmpty) {
        _send(widget.initialMessage!);
      }
    });
  }

  String _inferMimeType(String fileName) {
    final lower = fileName.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    return 'image/jpeg';
  }

  Future<void> _loadPreferredArea() async {
    final addr = ProfileStore.instance.defaultAddress?.address;
    if (addr != null && addr.trim().isNotEmpty) {
      _userPreferredArea = addr.trim();
      return;
    }
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    try {
      final user = await UserRepository().getUserById(uid);
      if (user?.area != null && user!.area!.trim().isNotEmpty) {
        _userPreferredArea = user.area!.trim();
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _inputCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _handleIncomingPhoto(
    String fileName,
    Uint8List bytes, {
    required String mimeType,
    String? initialText,
  }) async {
    final photo = PendingAiPhoto(
      fileName: fileName,
      bytes: bytes,
      mimeType: mimeType,
    );
    _attachedPhotos.add(photo);

    setState(() {
      _messages.add(
        AiChatMessage.user(
          initialText ??
              S.t(
                'Attached problem photo for analysis',
                'أرفقت صورة المشكلة للتحليل',
              ),
          photoBytes: bytes,
        ),
      );
    });
    _scrollToBottom();

    await _diagnoseAndReply(
      initialText ??
          S.t('Analyze attached problem photo', 'فحص الصورة المرفقة'),
      photo: photo,
    );
  }

  Future<void> _diagnoseAndReply(
    String userText, {
    PendingAiPhoto? photo,
  }) async {
    setState(() => _isTyping = true);
    _scrollToBottom();

    try {
      final diagnosis = await FixlyAiService.instance.diagnoseProblem(
        description: userText,
        imageBytes: photo?.bytes,
        mimeType: photo?.mimeType ?? 'image/jpeg',
      );

      if (!mounted) return;

      if (diagnosis.isOutOfScope) {
        setState(() {
          _isTyping = false;
          _messages.add(
            AiChatMessage.ai(
              diagnosis.outOfScopeMessage ?? diagnosis.issueSummary,
            ),
          );
        });
        _scrollToBottom();
        return;
      }

      List<TechnicianModel> allTechnicians = [];
      String? fetchError;
      try {
        allTechnicians = await DatabaseSeeder.instance.getTechnicians(
          onlyAvailable: true,
        );
      } catch (e) {
        fetchError = e.toString();
      }

      if (!mounted) return;

      if (fetchError != null) {
        setState(() {
          _isTyping = false;
          _messages.add(
            AiChatMessage.summary(
              service: diagnosis.serviceCategory,
              urgency: diagnosis.urgency,
              issue: diagnosis.issueSummary,
              needsExpert: diagnosis.needsExpert,
              confidence: diagnosis.confidence,
              safetyAdvice: diagnosis.safetyAdvice,
              technicianBrief: diagnosis.technicianBrief,
              source: diagnosis.source,
              fallbackReason: diagnosis.fallbackReason,
            ),
          );
          _messages.add(
            AiChatMessage.ai(
              S.t(
                'Could not load technicians from Firestore right now ($fetchError). Please check your connection and try again.',
                'تعذر جلب بيانات الفنيين من قاعدة البيانات حالياً. يرجى التأكد من الاتصال والمحاولة مرة أخرى.',
              ),
            ),
          );
        });
        _scrollToBottom();
        return;
      }

      final matchOutcome = FixlyAiService.instance.matchTechnicians(
        technicians: allTechnicians,
        diagnosis: diagnosis,
        preferredArea: _userPreferredArea,
      );

      setState(() {
        _isTyping = false;

        if (diagnosis.safetyAdvice.isNotEmpty) {
          _messages.add(AiChatMessage.ai(diagnosis.safetyAdvice));
        }

        _messages.add(
          AiChatMessage.summary(
            service: diagnosis.serviceCategory,
            urgency: diagnosis.urgency,
            issue: diagnosis.issueSummary,
            needsExpert: diagnosis.needsExpert,
            confidence: diagnosis.confidence,
            safetyAdvice: diagnosis.safetyAdvice,
            technicianBrief: diagnosis.technicianBrief,
            source: diagnosis.source,
            fallbackReason: diagnosis.fallbackReason,
          ),
        );

        _messages.add(
          AiChatMessage.recommendation(
            matchOutcome.allSuitable,
            bestMatch: matchOutcome.bestMatch,
            bestMatchExplanation: matchOutcome.bestMatchExplanation,
            service: diagnosis.serviceCategory,
            issue: diagnosis.issueSummary,
            urgency: diagnosis.urgency,
            needsExpert: diagnosis.needsExpert,
            technicianBrief: diagnosis.technicianBrief,
          ),
        );
      });
      _scrollToBottom();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isTyping = false;
        _messages.add(
          AiChatMessage.ai(
            S.t(
              'An error occurred during diagnosis: $e',
              'حدث خطأ أثناء التشخيص: $e',
            ),
          ),
        );
      });
      _scrollToBottom();
    } finally {
      if (mounted && _isTyping) {
        setState(() => _isTyping = false);
      }
    }
  }

  void _send(String text) {
    final t = text.trim();
    final photo = _activeDraftPhoto;
    if ((t.isEmpty && photo == null) || _isTyping) return;

    if (photo != null) {
      _attachedPhotos.add(photo);
    }

    setState(() {
      _messages.add(
        AiChatMessage.user(
          t.isNotEmpty
              ? t
              : S.t(
                  'Attached problem photo for analysis',
                  'أرفقت صورة المشكلة للتحليل',
                ),
          photoBytes: photo?.bytes,
        ),
      );
      _activeDraftPhoto = null;
    });
    _inputCtrl.clear();
    _scrollToBottom();

    _diagnoseAndReply(
      t.isNotEmpty
          ? t
          : S.t(
              'Please analyze the attached problem photo',
              'يرجى تحليل صورة العطل المرفقة',
            ),
      photo: photo,
    );
  }

  Future<void> _pickPhoto(ImageSource source) async {
    try {
      final file = await _picker.pickImage(source: source, imageQuality: 80);
      if (file == null || !mounted) return;

      final bytes = await file.readAsBytes();
      if (bytes.isEmpty) {
        throw const FormatException('Empty image bytes');
      }

      StorageService.instance.validateFile(
        bytes: bytes,
        fileName: file.name,
        isDocument: false,
      );
      if (!mounted) return;

      final photo = PendingAiPhoto(
        fileName: file.name,
        bytes: bytes,
        mimeType: _inferMimeType(file.name),
      );

      setState(() => _activeDraftPhoto = photo);
    } on StorageException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.message)));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            S.t(
              'Could not load the selected photo',
              'تعذر قراءة أو فتح الصورة المختارة',
            ),
          ),
        ),
      );
    }
  }

  Future<void> _sendJobToTechnician({
    required TechnicianModel tech,
    required String service,
    required String issue,
    required String urgency,
    required bool needsExpert,
    String? aiSummary,
  }) async {
    if (_isCreatingBooking) return;

    final profile = ProfileStore.instance;
    String? address = profile.defaultAddress?.address;

    if (address == null) {
      address = await askAddress(context);
      if (address == null || !mounted) return;
      profile.addAddress(S.t('Home', 'المنزل'), address);
    }

    setState(() => _isCreatingBooking = true);

    try {
      final uploadedUrls = <String>[];
      for (final photo in _attachedPhotos) {
        final uploadRes = await StorageService.instance.uploadPublicImage(
          bytes: photo.bytes,
          fileName: photo.fileName,
          folder: StorageFolder.serviceRequests,
        );
        if (uploadRes.publicUrl != null && uploadRes.publicUrl!.isNotEmpty) {
          uploadedUrls.add(uploadRes.publicUrl!);
        }
      }

      await BookingStore.instance.create(
        service: service,
        issue: issue,
        urgency: urgency,
        address: address,
        paymentMethod: 'Cash',
        technicianId: tech.id,
        technicianName: tech.name,
        technicianPhone: tech.phone,
        aiSummary: aiSummary,
        needsExpert: needsExpert,
        photoUrls: uploadedUrls,
      );

      if (!mounted) return;
      setState(() {
        _attachedPhotos.clear();
        _activeDraftPhoto = null;
        _requestedTechIds.add(tech.id);
        _messages.add(
          AiChatMessage.success(
            S.t(
              'Your request has been sent to ${tech.name} with problem details${uploadedUrls.isNotEmpty ? ' and ${uploadedUrls.length} uploaded photo(s)' : ''}.\nThe technician will review and set their service price shortly.',
              'تم إرسال الطلب بنجاح إلى الفني (${tech.name}) مع تفاصيل العطل${uploadedUrls.isNotEmpty ? ' و(${uploadedUrls.length}) صورة مرفوعة' : ''}.\nسيقوم الفني بمراجعة الطلب وتحديد السعر قريباً.',
            ),
            selectedTech: tech,
          ),
        );
      });
      _scrollToBottom();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            S.t('Failed to send request: $e', 'فشل إرسال الطلب: $e'),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _isCreatingBooking = false);
    }
  }

  Widget _messageItem(int i) {
    final m = _messages[i];
    final isLast = i == _messages.length - 1;

    switch (m.role) {
      case AiChatRole.user:
        return AiUserBubble(text: m.text ?? '', bytes: m.photoBytes);
      case AiChatRole.ai:
        return Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: kNavy,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.auto_awesome, color: kAiCyan, size: 18),
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AiBotBubble(text: m.text ?? ''),
                  if (m.options.isNotEmpty && isLast) ...[
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: m.options.map((opt) {
                        return InkWell(
                          onTap: () => _send(opt),
                          borderRadius: BorderRadius.circular(20),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: kNavy, width: 1.2),
                            ),
                            child: Text(
                              opt,
                              style: aiChatFont(13, weight: FontWeight.w700),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ],
              ),
            ),
          ],
        );
      case AiChatRole.summary:
        return AiSummaryCard(message: m);
      case AiChatRole.techRecommendation:
        return AiRecommendationCard(
          message: m,
          requestedTechIds: _requestedTechIds,
          isCreatingBooking: _isCreatingBooking,
          onSendRequest: (tech, msg) => _sendJobToTechnician(
            tech: tech,
            service: msg.service ?? 'General',
            issue: msg.issue ?? 'Service Request',
            urgency: msg.urgency ?? 'Medium',
            needsExpert: msg.needsExpert,
            aiSummary: msg.technicianBrief,
          ),
          onOpenNearby: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => NearbyTechniciansScreen(
                  initialCategory: 'All',
                  problemDiagnosis: m.issue,
                ),
              ),
            );
          },
        );
      case AiChatRole.success:
        return AiBookingSuccessCard(
          text: m.text ?? '',
          onTrackBookings: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const BookingsTab()),
            );
          },
        );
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
            child: Column(
              children: [
                AiChatHeader(onBack: () => Navigator.maybePop(context)),
                Expanded(
                  child: ListView.separated(
                    controller: _scrollCtrl,
                    padding: const EdgeInsets.all(16),
                    itemCount: _messages.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 14),
                    itemBuilder: (_, i) => _messageItem(i),
                  ),
                ),
                if (_isTyping)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 8,
                    ),
                    child: Row(
                      children: [
                        const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: kAiCyan,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          S.k('analysis_pending'),
                          style: aiChatFont(13, color: kGrey),
                        ),
                      ],
                    ),
                  ),
                AiChatInputBar(
                  controller: _inputCtrl,
                  pendingPhoto: _activeDraftPhoto,
                  isSending: _isTyping,
                  onPickPhoto: () => _pickPhoto(ImageSource.gallery),
                  onClearPhoto: () => setState(() => _activeDraftPhoto = null),
                  onSend: () => _send(_inputCtrl.text),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
