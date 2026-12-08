import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../core/database/firestore_paths.dart';
import '../core/models/admin_models.dart';
import '../core/models/app_user.dart';
import '../core/services/notification_store.dart';
import '../core/services/storage_service.dart';
import 'admin_home.dart';
import 'admin_theme.dart';
import 'admin_widgets.dart';

/// Admin -> Technicians (review applications, view private ID docs via signed URLs, approve / reject).
class AdminTechniciansPage extends StatefulWidget {
  final VoidCallback? onOpenMenu;

  const AdminTechniciansPage({super.key, this.onOpenMenu});

  @override
  State<AdminTechniciansPage> createState() => _AdminTechniciansPageState();
}

class _AdminTechniciansPageState extends State<AdminTechniciansPage> {
  AdminAppFilterStatus? _filter;
  final Set<String> _processingIds = {};

  String _statusLabel(AdminAppFilterStatus s) {
    switch (s) {
      case AdminAppFilterStatus.pending:
        return tr('Pending', 'قيد المراجعة');
      case AdminAppFilterStatus.approved:
        return tr('Approved', 'تمت الموافقة');
      case AdminAppFilterStatus.rejected:
        return tr('Rejected', 'مرفوض');
    }
  }

  BadgeTone _tone(AdminAppFilterStatus s) {
    switch (s) {
      case AdminAppFilterStatus.pending:
        return BadgeTone.amber;
      case AdminAppFilterStatus.approved:
        return BadgeTone.green;
      case AdminAppFilterStatus.rejected:
        return BadgeTone.red;
    }
  }

  Future<void> _viewDocument(AdminTechApplication item) async {
    final path = item.idDocumentPath;
    if (path == null || path.trim().isEmpty) {
      showAdminToast(
        context,
        tr(
          'No private document file uploaded for this application.',
          'لا يوجد مستند مرفوع لهذا الطلب.',
        ),
      );
      return;
    }

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    try {
      final signedUrl = await StorageService.instance
          .getPrivateDocumentSignedUrl(path);
      if (!mounted) return;
      Navigator.pop(context); // dismiss loader

      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(
            '${tr('ID Document', 'مستند الهوية')} · ${item.name}',
            style: aText(16, weight: FontWeight.w800),
          ),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.network(
                    signedUrl,
                    fit: BoxFit.contain,
                    height: 300,
                    errorBuilder: (_, _, _) => Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        tr(
                          'Preview unavailable for this file type (e.g. PDF).',
                          'المعاينة غير متاحة لهذا النوع من الملفات.',
                        ),
                        style: aText(13, color: A.grey),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  tr(
                    'Temporary signed URL expires automatically in 5 minutes.',
                    'رابط مؤقت وآمن ينتهي تلقائياً خلال 5 دقائق.',
                  ),
                  style: aText(11, weight: FontWeight.w500, color: A.grey),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(tr('Close', 'إغلاق')),
            ),
          ],
        ),
      );
    } catch (e) {
      if (!mounted) return;
      Navigator.pop(context); // dismiss loader
      showAdminToast(
        context,
        tr('Failed to load document: $e', 'تعذر تحميل المستند: $e'),
      );
    }
  }

  Future<String?> _askRejectionReason() async {
    final ctrl = TextEditingController();
    final reason = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr('Reject Application', 'رفض الطلب')),
        content: TextField(
          controller: ctrl,
          maxLines: 2,
          decoration: InputDecoration(
            hintText: tr(
              'Optional reason (e.g. unclear ID photo)',
              'سبب الرفض (اختياري)',
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(tr('Cancel', 'إلغاء')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: Text(
              tr('Reject', 'رفض'),
              style: aText(13, color: A.redText),
            ),
          ),
        ],
      ),
    );
    ctrl.dispose();
    return reason;
  }

  Future<void> _updateApplicationStatus({
    required AdminTechApplication item,
    required bool approve,
  }) async {
    if (_processingIds.contains(item.docId)) return;

    String? rejectionReason;
    if (!approve) {
      rejectionReason = await _askRejectionReason();
      if (rejectionReason == null || !mounted) return;
    }

    setState(() => _processingIds.add(item.docId));

    try {
      final db = FirebaseFirestore.instance;
      final appRef = db
          .collection(FirestorePaths.technicianApplications)
          .doc(item.docId);
      final userRef = db.collection(FirestorePaths.users).doc(item.docId);
      final profileRef = db
          .collection(FirestorePaths.technicianProfiles)
          .doc(item.docId);

      final batch = db.batch();

      if (approve) {
        batch.set(appRef, {
          'status': 'approved',
          'rejectionReason': FieldValue.delete(),
          'reviewedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));

        batch.set(userRef, {
          'role': UserRole.technician.toJson(),
          'isTechnician': true,
          'accountStatus': AccountStatus.active.toFirestore(),
          'activeRole': UserRole.technician.toJson(),
          'technicianSpecialty': item.skill,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));

        batch.set(profileRef, {
          'uid': item.docId,
          'name': item.name,
          'fullName': item.name,
          'phone': item.phone,
          'specialty': item.skill,
          'area': item.area,
          'bio': item.bio,
          'hourlyRate': item.hourlyRate,
          'status': 'active',
          'isAvailable': true,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      } else {
        batch.set(appRef, {
          'status': 'rejected',
          if (rejectionReason != null && rejectionReason.isNotEmpty)
            'rejectionReason': rejectionReason,
          'reviewedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));

        batch.set(userRef, {
          'accountStatus': AccountStatus.rejected.toFirestore(),
          'activeRole': UserRole.client.toJson(),
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));

        batch.set(profileRef, {
          'status': 'rejected',
          'isAvailable': false,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }

      await batch.commit();

      await NotificationStore.instance.add(
        userId: item.docId,
        audience: NotificationAudience.technician,
        title: approve
            ? 'تمت الموافقة على طلب الانضمام كفني'
            : 'تم رفض طلب الانضمام كفني',
        body: approve
            ? 'مبروك! يمكنك الآن التبديل إلى وضع الفني واستقبال الطلبات.'
            : (rejectionReason != null && rejectionReason.isNotEmpty
                  ? 'السبب: $rejectionReason'
                  : 'يمكنك مراجعة البيانات وإعادة التقديم.'),
      );

      if (!mounted) return;
      showAdminToast(
        context,
        approve
            ? tr('Technician approved', 'تمت الموافقة على الفني')
            : tr('Application rejected', 'تم رفض الطلب'),
      );
    } catch (e) {
      if (!mounted) return;
      showAdminToast(
        context,
        tr('Failed to update status: $e', 'حدث خطأ أثناء التحديث: $e'),
      );
    } finally {
      if (mounted) {
        setState(() => _processingIds.remove(item.docId));
      }
    }
  }

  Widget _filterChip(String label, AdminAppFilterStatus? value) {
    final selected = _filter == value;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      showCheckmark: false,
      onSelected: (_) => setState(() => _filter = value),
      labelStyle: aText(13, color: selected ? Colors.white : A.navy),
      selectedColor: A.navy,
      backgroundColor: Colors.white,
      side: const BorderSide(color: A.border),
    );
  }

  Widget _info(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(label, style: aText(13, color: A.grey)),
          ),
          Expanded(
            child: Text(value, style: aText(13, weight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  Widget _card(AdminTechApplication a) {
    final isBusy = _processingIds.contains(a.docId);
    final hasPrivateDoc =
        a.idDocumentPath != null && a.idDocumentPath!.trim().isNotEmpty;

    return AdminCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(a.name, style: aText(17, weight: FontWeight.w800)),
              ),
              AdminBadge(_statusLabel(a.status), tone: _tone(a.status)),
            ],
          ),
          const SizedBox(height: 10),
          _info(tr('Phone', 'التليفون'), a.phone),
          _info(tr('Skill', 'المهارة'), a.skill),
          _info(
            tr('Experience', 'الخبرة'),
            tr('${a.years} years', '${a.years} سنة'),
          ),
          _info(tr('Area', 'المنطقة'), a.area),
          _info(tr('ID file', 'ملف الهوية'), a.idPhoto),
          if (hasPrivateDoc) ...[
            const SizedBox(height: 6),
            TextButton.icon(
              onPressed: () => _viewDocument(a),
              icon: const Icon(Icons.verified_user_outlined, size: 18),
              label: Text(
                tr('View Private ID Document', 'عرض مستند الهوية الآمن'),
                style: aText(13, color: A.blue),
              ),
            ),
          ],
          if (a.status == AdminAppFilterStatus.pending) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: isBusy
                        ? null
                        : () =>
                              _updateApplicationStatus(item: a, approve: false),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(46),
                      foregroundColor: A.redText,
                      side: const BorderSide(color: A.red),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(tr('Reject', 'رفض')),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: isBusy
                        ? null
                        : () =>
                              _updateApplicationStatus(item: a, approve: true),
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size.fromHeight(46),
                      backgroundColor: A.green,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: isBusy
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(tr('Approve', 'موافقة')),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final narrow = MediaQuery.of(context).size.width < 600;
    final pad = narrow ? 16.0 : 32.0;

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection(FirestorePaths.technicianApplications)
          .snapshots(),
      builder: (context, snapshot) {
        final docs = snapshot.data?.docs ?? const [];
        final all = docs.map(AdminTechApplication.fromDoc).toList();

        final pendingCount = all
            .where((a) => a.status == AdminAppFilterStatus.pending)
            .length;
        final approvedCount = all
            .where((a) => a.status == AdminAppFilterStatus.approved)
            .length;
        final rejectedCount = all
            .where((a) => a.status == AdminAppFilterStatus.rejected)
            .length;

        final items = _filter == null
            ? all
            : all.where((a) => a.status == _filter).toList();

        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(pad, 28, pad, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AdminPageHeader(
                title: tr('Technicians', 'الفنيون'),
                subtitle: tr(
                  'Review applications and approve new technicians',
                  'راجع الطلبات ووافق على الفنيين الجدد',
                ),
                onOpenMenu: widget.onOpenMenu,
              ),
              const SizedBox(height: 20),
              AutoFitGrid(
                minItemWidth: 170,
                children: [
                  KpiCard(
                    label: tr('Pending', 'قيد المراجعة'),
                    value: '$pendingCount',
                  ),
                  KpiCard(
                    label: tr('Approved', 'تمت الموافقة'),
                    value: '$approvedCount',
                  ),
                  KpiCard(
                    label: tr('Rejected', 'مرفوض'),
                    value: '$rejectedCount',
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _filterChip('${tr('All', 'الكل')} (${all.length})', null),
                  _filterChip(
                    tr('Pending', 'قيد المراجعة'),
                    AdminAppFilterStatus.pending,
                  ),
                  _filterChip(
                    tr('Approved', 'تمت الموافقة'),
                    AdminAppFilterStatus.approved,
                  ),
                  _filterChip(
                    tr('Rejected', 'مرفوض'),
                    AdminAppFilterStatus.rejected,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (snapshot.connectionState == ConnectionState.waiting)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (snapshot.hasError)
                AdminCard(
                  child: Text(
                    tr(
                      'Error loading applications: ${snapshot.error}',
                      'خطأ في تحميل الطلبات: ${snapshot.error}',
                    ),
                    style: aText(14, color: A.redText),
                  ),
                )
              else if (items.isEmpty)
                AdminCard(
                  child: Text(
                    tr('No applications here yet.', 'مفيش طلبات هنا لسه.'),
                    style: aText(14, color: A.grey),
                  ),
                )
              else
                AutoFitGrid(
                  minItemWidth: 340,
                  children: [for (final a in items) _card(a)],
                ),
            ],
          ),
        );
      },
    );
  }
}
