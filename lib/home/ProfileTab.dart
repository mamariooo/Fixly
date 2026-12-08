import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';

import '../Login/Login.dart';
import '../core/database/user_repository.dart';
import '../core/l10n/app_strings.dart';
import '../core/models/app_user.dart';
import '../core/services/auth_service.dart';
import '../core/services/notification_store.dart';
import '../core/services/storage_service.dart';
import '../core/services/technician_application_store.dart';
import '../core/utils/address_dialog.dart';
import '../core/utils/validators.dart';
import '../main.dart';
import 'Dashboard_Technician/technician_home_screen.dart';
import 'Profile_pages.dart';
import 'notification_screen.dart';

const Color _iconBg = Color(0xFFDCE9FF);
const Color _avatarText = Color(0xFF1B4FA8);
const Color _redBg = Color(0xFFFDE2E1);
const Color _redText = Color(0xFFB42318);
const Color _chevron = Color(0xFF8A94A6);

class ProfileTab extends StatefulWidget {
  const ProfileTab({super.key});

  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> {
  final AuthService _authService = AuthService();
  final UserRepository _userRepo = UserRepository();

  String _name = 'Client';
  String _phone = '';
  String _area = '';
  String? _photoUrl;
  bool _isTechnician = false;
  bool _canOperateTech = false;
  bool _techPending = false;
  bool _techRejected = false;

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

  String get _phoneDisplay {
    if (_phone.isEmpty) return S.t('No phone added', 'لم يتم إضافة هاتف');
    final digits = _phone.replaceAll(RegExp(r'\D'), '');
    if (digits.startsWith('20') && digits.length == 12) {
      return '+20 ${digits.substring(2)}';
    }
    return '+20 ${digits.replaceFirst(RegExp(r'^0'), '')}';
  }

  String get _initials {
    final parts = _name.trim().split(RegExp(r'\s+'));
    final result = parts
        .take(2)
        .map((p) => p.isEmpty ? '' : p[0].toUpperCase())
        .join();
    return result.isEmpty ? 'U' : result;
  }

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    if (user.displayName != null && user.displayName!.trim().isNotEmpty) {
      setState(() => _name = user.displayName!.trim());
    }

    final appUser = await _userRepo.getUserById(user.uid);
    if (!mounted || appUser == null) return;

    setState(() {
      if (appUser.fullName.trim().isNotEmpty) {
        _name = appUser.fullName.trim();
      }
      if (appUser.phone != null && appUser.phone!.trim().isNotEmpty) {
        _phone = appUser.phone!.trim();
      }
      if (appUser.area != null && appUser.area!.trim().isNotEmpty) {
        _area = appUser.area!.trim();
      }
      _photoUrl = appUser.photoUrl;
      _isTechnician = appUser.isTechnician;
      _canOperateTech = appUser.canOperateAsTechnician;
      _techPending = appUser.isPendingTechnician;
      _techRejected = appUser.accountStatus == AccountStatus.rejected;
    });
  }

  Future<void> _logout() async {
    await _authService.signOut();
    if (!mounted) return;
    Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  /// Submits a proper Technician Application with required supporting ID
  /// document upload (never bypassing admin review!).
  Future<void> _showApplyTechnicianModal() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    String selectedSpecialty = 'Air Conditioning';
    bool isExpert = false;
    final yearsCtrl = TextEditingController(text: '3');
    final areaCtrl = TextEditingController(
      text: _area.isEmpty ? 'القاهرة' : _area,
    );
    final rateCtrl = TextEditingController(text: '200');
    final bioCtrl = TextEditingController();
    String? idFileName;
    Uint8List? idBytes;
    String? modalError;
    bool submitting = false;

    const specialties = [
      'Air Conditioning',
      'Plumbing',
      'Electrical',
      'Appliances',
      'Carpentry',
    ];

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              24,
              20,
              24,
              MediaQuery.of(ctx).viewInsets.bottom + 24,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  S.k('become_tech'),
                  style: _font(20, weight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                Text(
                  S.t(
                    'Submit your technician profile and National ID document for Admin review. You will keep your Client account and can switch modes once approved.',
                    'قدّم بياناتك ومستند الهوية لمراجعة الإدارة. ستحتفظ بحسابك كعميل ويمكنك التبديل لوضع الفني فور الموافقة.',
                  ),
                  style: _font(13, color: kGrey),
                ),
                const SizedBox(height: 16),
                Text(
                  S.k('main_skill'),
                  style: _font(14, weight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                DropdownButtonFormField<String>(
                  initialValue: selectedSpecialty,
                  decoration: InputDecoration(
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  items: specialties
                      .map(
                        (s) => DropdownMenuItem(
                          value: s,
                          child: Text(S.categoryLabel(s)),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setLocal(() => selectedSpecialty = v);
                  },
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: yearsCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: S.k('years_experience'),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: rateCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: '${S.k('estimated_rate')} (${S.egp})',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: areaCtrl,
                  decoration: InputDecoration(
                    labelText: S.k('area'),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: bioCtrl,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: S.t('Short Bio / Experience', 'نبذة عن خبرتك'),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    S.t(
                      'Certified Master Expert (10+ years)',
                      'خبير معتمد (خبرة أكثر من 10 سنوات)',
                    ),
                    style: _font(14, weight: FontWeight.w700),
                  ),
                  value: isExpert,
                  onChanged: (v) => setLocal(() => isExpert = v),
                ),
                OutlinedButton.icon(
                  onPressed: submitting
                      ? null
                      : () async {
                          final picked = await ImagePicker().pickImage(
                            source: ImageSource.gallery,
                            imageQuality: 80,
                          );
                          if (picked == null) return;
                          try {
                            final b = await picked.readAsBytes();
                            StorageService.instance.validateFile(
                              bytes: b,
                              fileName: picked.name,
                              isDocument: true,
                            );
                            setLocal(() {
                              idFileName = picked.name;
                              idBytes = b;
                              modalError = null;
                            });
                          } on StorageException catch (e) {
                            setLocal(() => modalError = e.message);
                          }
                        },
                  icon: const Icon(Icons.upload_file),
                  label: Text(idFileName ?? S.k('upload_photo')),
                ),
                if (modalError != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    modalError!,
                    style: _font(12, weight: FontWeight.w700, color: _redText),
                  ),
                ],
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: submitting
                        ? null
                        : () async {
                            final yearsErr = Validators.years(yearsCtrl.text);
                            final areaVal = areaCtrl.text.trim();
                            if (yearsErr != null || areaVal.isEmpty) {
                              setLocal(
                                () => modalError = S.t(
                                  'Please enter valid years and service area.',
                                  'يرجى إدخال سنوات الخبرة ومنطقة العمل.',
                                ),
                              );
                              return;
                            }
                            if (idBytes == null || idFileName == null) {
                              setLocal(
                                () => modalError = S.t(
                                  'National ID document is required.',
                                  'مستند إثبات الهوية مطلوب.',
                                ),
                              );
                              return;
                            }

                            setLocal(() {
                              submitting = true;
                              modalError = null;
                            });

                            try {
                              final upload = await StorageService.instance
                                  .uploadPrivateDocument(
                                    bytes: idBytes!,
                                    fileName: idFileName!,
                                  );

                              final rate =
                                  int.tryParse(rateCtrl.text.trim()) ?? 180;

                              await TechnicianApplicationStore.instance
                                  .submitApplication(
                                    uid: user.uid,
                                    fullName: _name,
                                    phone: _phone,
                                    email: user.email ?? '',
                                    skill: selectedSpecialty,
                                    years: yearsCtrl.text.trim(),
                                    area: areaVal,
                                    idPhotoName: idFileName!,
                                    idDocumentPath: upload.path,
                                    bio: bioCtrl.text.trim(),
                                    hourlyRate: rate,
                                    isExpert: isExpert,
                                  );

                              if (mounted) {
                                setState(() {
                                  _isTechnician = true;
                                  _techPending = true;
                                  _techRejected = false;
                                  _canOperateTech = false;
                                });
                              }
                              if (ctx.mounted) Navigator.pop(ctx);
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(S.k('app_received_body')),
                                  ),
                                );
                              }
                            } catch (e) {
                              setLocal(() {
                                submitting = false;
                                modalError = e.toString();
                              });
                            }
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: kNavy,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: submitting
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            S.k('submit_application'),
                            style: _font(
                              16,
                              weight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    disposeLater([yearsCtrl, areaCtrl, rateCtrl, bioCtrl]);
  }

  Future<void> _editProfile() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final nameCtrl = TextEditingController(text: _name);
    final rawPhoneDigits = _phone.replaceAll(RegExp(r'^\+?20'), '');
    final phoneCtrl = TextEditingController(text: rawPhoneDigits);
    String? nameError;
    String? phoneError;
    bool saving = false;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text(S.k('edit_profile')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  labelText: S.k('full_name'),
                  errorText: nameError,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(
                  labelText: S.k('phone'),
                  prefixText: '+20 ',
                  errorText: phoneError,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.pop(ctx),
              child: Text(S.k('cancel')),
            ),
            TextButton(
              onPressed: saving
                  ? null
                  : () async {
                      final n = Validators.fullName(nameCtrl.text);
                      final p = Validators.phone(phoneCtrl.text);
                      if (n != null || p != null) {
                        setLocal(() {
                          nameError = n;
                          phoneError = p;
                        });
                        return;
                      }

                      final cleanPhone = phoneCtrl.text.replaceAll(
                        RegExp(r'[\s\-]'),
                        '',
                      );
                      setLocal(() => saving = true);

                      try {
                        final newName = nameCtrl.text.trim();
                        final normalizedPhone = normalizeEgyptPhone(cleanPhone);

                        await _userRepo.updateSafeProfile(
                          uid: user.uid,
                          fullName: newName,
                          phone: cleanPhone,
                        );
                        await user.updateDisplayName(newName);

                        if (!mounted) return;
                        setState(() {
                          _name = newName;
                          _phone = normalizedPhone;
                        });
                        if (ctx.mounted) Navigator.pop(ctx);
                      } on FirebaseAuthException catch (e) {
                        setLocal(() {
                          saving = false;
                          phoneError = e.message ?? S.k('error_generic');
                        });
                      } catch (_) {
                        setLocal(() {
                          saving = false;
                          phoneError = S.k('error_generic');
                        });
                      }
                    },
              child: saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(S.k('save')),
            ),
          ],
        ),
      ),
    );

    disposeLater([nameCtrl, phoneCtrl]);
  }

  Widget _iconBox(IconData icon, {Color bg = _iconBg, Color fg = kBlue}) {
    return Container(
      width: 56,
      height: 56,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Icon(icon, color: fg, size: 24),
    );
  }

  Widget _tile({
    required IconData icon,
    required String title,
    Widget? trailing,
    VoidCallback? onTap,
    bool showDivider = true,
    bool showChevron = true,
    Color iconBg = _iconBg,
    Color iconFg = kBlue,
    Color titleColor = kNavy,
  }) {
    return Column(
      children: [
        InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
            child: Row(
              children: [
                _iconBox(icon, bg: iconBg, fg: iconFg),
                const SizedBox(width: 18),
                Expanded(
                  child: Text(
                    title,
                    style: _font(
                      17,
                      weight: FontWeight.w800,
                      color: titleColor,
                    ),
                  ),
                ),
                if (trailing != null)
                  trailing
                else if (showChevron)
                  const Icon(Icons.chevron_right, color: _chevron, size: 28),
              ],
            ),
          ),
        ),
        if (showDivider)
          Divider(
            height: 1,
            thickness: 1,
            color: kBorder.withValues(alpha: 0.5),
          ),
      ],
    );
  }

  Widget _card(List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: kBorder.withValues(alpha: 0.7)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(children: children),
    );
  }

  Widget _languageToggle(String currentCode) {
    Widget option(String label, String code) {
      final selected = currentCode == code;
      return GestureDetector(
        onTap: () => changeLanguage(code),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          decoration: BoxDecoration(
            color: selected ? kNavy : Colors.transparent,
            borderRadius: BorderRadius.circular(30),
          ),
          child: Text(
            label,
            style: GoogleFonts.manrope(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: selected ? Colors.white : kGrey,
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(34),
        border: Border.all(color: kBorder.withValues(alpha: 0.8)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [option('EN', 'en'), option('AR', 'ar')],
      ),
    );
  }

  Widget _header() {
    return Row(
      children: [
        CircleAvatar(
          radius: 52,
          backgroundColor: _iconBg,
          backgroundImage: _photoUrl != null && _photoUrl!.startsWith('http')
              ? NetworkImage(_photoUrl!)
              : null,
          child: _photoUrl == null || !_photoUrl!.startsWith('http')
              ? Text(
                  _initials,
                  style: _font(32, weight: FontWeight.w800, color: _avatarText),
                )
              : null,
        ),
        const SizedBox(width: 20),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(_name, style: _font(24, weight: FontWeight.w800)),
              const SizedBox(height: 2),
              Text(
                _phoneDisplay,
                style: _font(15, weight: FontWeight.w600, color: kGrey),
              ),
              const SizedBox(height: 6),
              GestureDetector(
                onTap: _editProfile,
                child: Text(
                  S.k('edit_profile'),
                  style: _font(16, weight: FontWeight.w800, color: kBlue),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Locale>(
      valueListenable: appLocale,
      builder: (context, locale, _) {
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _header(),
              const SizedBox(height: 20),
              _card([
                if (_isTechnician && _canOperateTech)
                  _tile(
                    icon: Icons.swap_horiz,
                    title: S.k('switch_to_tech'),
                    iconBg: const Color(0xFFDCE9FF),
                    iconFg: const Color(0xFF1B4FA8),
                    titleColor: const Color(0xFF1B4FA8),
                    showDivider: false,
                    onTap: () async {
                      final uid = FirebaseAuth.instance.currentUser?.uid;
                      if (uid == null) return;
                      try {
                        await _userRepo.switchActiveRole(
                          uid,
                          UserRole.technician,
                        );
                      } catch (e) {
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(
                          context,
                        ).showSnackBar(SnackBar(content: Text('$e')));
                        return;
                      }
                      if (!context.mounted) return;
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const TechnicianHomeScreen(),
                        ),
                      );
                    },
                  )
                else if (_isTechnician && _techPending)
                  _tile(
                    icon: Icons.hourglass_top,
                    title: S.k('tech_pending_review'),
                    iconBg: const Color(0xFFFFF3D6),
                    iconFg: const Color(0xFF8A5300),
                    titleColor: const Color(0xFF8A5300),
                    showDivider: false,
                    showChevron: false,
                  )
                else if (_isTechnician && _techRejected)
                  _tile(
                    icon: Icons.refresh,
                    title: S.k('tech_rejected_reapply'),
                    iconBg: _redBg,
                    iconFg: _redText,
                    titleColor: _redText,
                    showDivider: false,
                    onTap: _showApplyTechnicianModal,
                  )
                else
                  _tile(
                    icon: Icons.handyman_outlined,
                    title: S.k('become_tech'),
                    iconBg: const Color(0xFFFFF3D6),
                    iconFg: const Color(0xFF8A5300),
                    titleColor: const Color(0xFF8A5300),
                    showDivider: false,
                    onTap: _showApplyTechnicianModal,
                  ),
              ]),
              const SizedBox(height: 20),
              _card([
                _tile(
                  icon: Icons.location_on_outlined,
                  title: S.k('saved_locations'),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const SavedLocationsScreen(),
                    ),
                  ),
                ),
                _tile(
                  icon: Icons.credit_card_outlined,
                  title: S.k('settlement_method'),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const PaymentMethodsScreen(),
                    ),
                  ),
                ),
                _tile(
                  icon: Icons.history,
                  title: S.k('service_history'),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const ServiceHistoryScreen(),
                    ),
                  ),
                ),
                _tile(
                  icon: Icons.favorite_border,
                  title: S.k('favorites'),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const FavoritesScreen()),
                  ),
                  showDivider: false,
                ),
              ]),
              const SizedBox(height: 24),
              _card([
                _tile(
                  icon: Icons.notifications_none,
                  title: S.k('notifications'),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const NotificationsScreen(
                        audience: NotificationAudience.customer,
                      ),
                    ),
                  ),
                ),
                _tile(
                  icon: Icons.language,
                  title: S.k('language'),
                  trailing: _languageToggle(locale.languageCode),
                ),
                _tile(
                  icon: Icons.settings_outlined,
                  title: S.k('settings'),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const SettingsScreen()),
                  ),
                ),
                _tile(
                  icon: Icons.help_outline,
                  title: S.k('help_support'),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const HelpSupportScreen(),
                    ),
                  ),
                  showDivider: false,
                ),
              ]),
              const SizedBox(height: 24),
              _card([
                _tile(
                  icon: Icons.logout,
                  title: S.logout,
                  iconBg: _redBg,
                  iconFg: _redText,
                  titleColor: _redText,
                  showChevron: false,
                  showDivider: false,
                  onTap: _logout,
                ),
              ]),
            ],
          ),
        );
      },
    );
  }
}
