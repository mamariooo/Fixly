import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../database/firestore_paths.dart';

enum NotificationAudience { customer, technician }

class AppNotification {
  AppNotification({
    this.id,
    required this.title,
    required this.body,
    required this.audience,
    required this.createdAt,
    this.read = false,
  });

  final String? id;
  final String title;
  final String body;
  final NotificationAudience audience;
  final DateTime createdAt;
  bool read;
}

/// إشعارات التطبيق، متخزنة في Firestore (collection `notifications`)
/// وكل إشعار ليه `userId` للمستلم، فالفني بيستلم إشعار العميل على جهازه هو.
/// (الإشعارات اللحظية خارج التطبيق محتاجة FCM + Cloud Function.)
class NotificationStore extends ChangeNotifier {
  NotificationStore._() {
    _bind();
    _authSub = FirebaseAuth.instance.authStateChanges().listen((_) => _bind());
  }
  static final NotificationStore instance = NotificationStore._();

  final FirebaseFirestore _db = FirebaseFirestore.instance;
  StreamSubscription? _sub;
  StreamSubscription? _authSub;
  List<AppNotification> _items = [];

  CollectionReference get _col => _db.collection(FirestorePaths.notifications);

  /// إعداد من صفحة Settings: لو اتقفل، العميل مش بيشوف إشعارات.
  bool customerEnabled = true;

  void setCustomerEnabled(bool value) {
    customerEnabled = value;
    notifyListeners();
  }

  void _bind() {
    _sub?.cancel();
    _items = [];
    notifyListeners();

    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    _sub = _col
        .where('userId', isEqualTo: uid)
        .snapshots()
        .listen(
          (snap) {
            _items = snap.docs.map((d) {
              final m = d.data() as Map<String, dynamic>;
              final ts = m['createdAt'];
              return AppNotification(
                id: d.id,
                title: (m['title'] as String?) ?? '',
                body: (m['body'] as String?) ?? '',
                audience: m['audience'] == 'technician'
                    ? NotificationAudience.technician
                    : NotificationAudience.customer,
                createdAt: ts is Timestamp ? ts.toDate() : DateTime.now(),
                read: m['read'] == true,
              );
            }).toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt));
            notifyListeners();
          },
          onError: (e) => debugPrint('NotificationStore listen error: $e'),
        );
  }

  List<AppNotification> forAudience(NotificationAudience a) {
    if (a == NotificationAudience.customer && !customerEnabled) return const [];
    return _items.where((n) => n.audience == a).toList();
  }

  int unreadCount(NotificationAudience a) =>
      forAudience(a).where((n) => !n.read).length;

  /// بيبعت إشعار للمستخدم [userId] (مش لجهاز المرسل).
  Future<void> add({
    required NotificationAudience audience,
    required String title,
    required String body,
    required String? userId,
  }) async {
    if (userId == null || userId.isEmpty) return;
    try {
      await _col.add({
        'userId': userId,
        'audience': audience.name,
        'title': title,
        'body': body,
        'read': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('NotificationStore add failed: $e');
    }
  }

  Future<void> markAllRead(NotificationAudience a) async {
    final unread = forAudience(a).where((n) => !n.read && n.id != null);
    if (unread.isEmpty) return;
    for (final n in unread) {
      n.read = true;
    }
    notifyListeners();
    try {
      final batch = _db.batch();
      for (final n in unread) {
        batch.update(_col.doc(n.id), {'read': true});
      }
      await batch.commit();
    } catch (e) {
      debugPrint('NotificationStore markAllRead failed: $e');
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    _authSub?.cancel();
    super.dispose();
  }
}
