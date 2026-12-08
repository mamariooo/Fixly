import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../database/firestore_paths.dart';

enum NotificationAudience { customer, technician }

class AppNotification {
  AppNotification({
    required this.id,
    required this.userId,
    required this.title,
    required this.body,
    required this.audience,
    required this.createdAt,
    this.read = false,
  });

  final String id;
  final String userId;
  final String title;
  final String body;
  final NotificationAudience audience;
  final DateTime createdAt;
  bool read;

  factory AppNotification.fromMap(Map<String, dynamic> map, String docId) {
    final rawAudience = (map['audience'] ?? 'customer').toString();
    final audience = rawAudience == 'technician'
        ? NotificationAudience.technician
        : NotificationAudience.customer;
    final rawCreated = map['createdAt'];
    final created = rawCreated is Timestamp
        ? rawCreated.toDate()
        : (rawCreated is DateTime ? rawCreated : DateTime.now());

    return AppNotification(
      id: docId,
      userId: (map['userId'] ?? '').toString(),
      title: (map['title'] ?? '').toString(),
      body: (map['body'] ?? '').toString(),
      audience: audience,
      createdAt: created,
      read: (map['read'] as bool?) ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'title': title,
      'body': body,
      'audience': audience.name,
      'read': read,
      'createdAt': FieldValue.serverTimestamp(),
    };
  }
}

/// Persistent Firestore-backed notification store scoped per authenticated user.
class NotificationStore extends ChangeNotifier {
  NotificationStore._() {
    _loadPrefs();
    _startListening();
    _authSub = _auth.authStateChanges().listen((_) => _startListening());
  }

  static final NotificationStore instance = NotificationStore._();
  static const String _prefEnabledKey = 'notifications_customer_enabled';

  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  final List<AppNotification> _items = [];
  StreamSubscription? _sub;
  StreamSubscription? _authSub;

  bool customerEnabled = true;

  CollectionReference get _col => _db.collection(FirestorePaths.notifications);

  Future<void> _loadPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      customerEnabled = prefs.getBool(_prefEnabledKey) ?? true;
      notifyListeners();
    } catch (_) {}
  }

  Future<void> setCustomerEnabled(bool value) async {
    customerEnabled = value;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_prefEnabledKey, value);
    } catch (_) {}
  }

  void _startListening() {
    _sub?.cancel();
    _items.clear();
    notifyListeners();

    final uid = _auth.currentUser?.uid;
    if (uid == null) return;

    _sub = _col
        .where('userId', isEqualTo: uid)
        .snapshots()
        .listen(
          (snap) {
            _items
              ..clear()
              ..addAll(
                snap.docs.map(
                  (d) => AppNotification.fromMap(
                    d.data() as Map<String, dynamic>,
                    d.id,
                  ),
                ),
              );
            _items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
            notifyListeners();
          },
          onError: (e) {
            debugPrint('NotificationStore listen error: $e');
          },
        );
  }

  List<AppNotification> forAudience(NotificationAudience a) =>
      _items.where((n) => n.audience == a).toList();

  int unreadCount(NotificationAudience a) =>
      _items.where((n) => n.audience == a && !n.read).length;

  /// Adds a persistent notification for a specific [userId] (or current user
  /// if omitted).
  Future<void> add({
    required NotificationAudience audience,
    required String title,
    required String body,
    String? userId,
  }) async {
    final targetUid = userId ?? _auth.currentUser?.uid;
    if (targetUid == null || targetUid.isEmpty) return;

    // Respect opt-out only when notifying the current client locally.
    if (targetUid == _auth.currentUser?.uid &&
        audience == NotificationAudience.customer &&
        !customerEnabled) {
      return;
    }

    try {
      await _col.add({
        'userId': targetUid,
        'title': title,
        'body': body,
        'audience': audience.name,
        'read': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('NotificationStore add error: $e');
    }
  }

  Future<void> markAllRead(NotificationAudience a) async {
    final unread = _items.where((n) => n.audience == a && !n.read).toList();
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
      debugPrint('NotificationStore markAllRead error: $e');
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    _authSub?.cancel();
    super.dispose();
  }
}
