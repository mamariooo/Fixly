import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../database/firestore_paths.dart';

class SavedAddress {
  SavedAddress({
    required this.id,
    required this.label,
    required this.address,
    this.isDefault = false,
  });

  final String id;
  String label;
  String address;
  bool isDefault;

  Map<String, dynamic> toMap() => {
    'id': id,
    'label': label,
    'address': address,
    'isDefault': isDefault,
  };

  factory SavedAddress.fromMap(Map<String, dynamic> m) => SavedAddress(
    id: (m['id'] as String?) ?? '',
    label: (m['label'] as String?) ?? '',
    address: (m['address'] as String?) ?? '',
    isDefault: m['isDefault'] == true,
  );
}

class PaymentMethod {
  PaymentMethod({
    required this.id,
    required this.title,
    required this.isCard,
    this.last4,
    this.isDefault = false,
  });

  final String id;
  final String title;
  final bool isCard;
  final String? last4; // آخر 4 أرقام بس. مش بنخزن رقم الكارت كامل
  bool isDefault;
  String get label => isCard ? '$title •••• $last4' : title;

  Map<String, dynamic> toMap() => {
    'id': id,
    'title': title,
    'isCard': isCard,
    'last4': last4,
    'isDefault': isDefault,
  };

  factory PaymentMethod.fromMap(Map<String, dynamic> m) => PaymentMethod(
    id: (m['id'] as String?) ?? '',
    title: (m['title'] as String?) ?? '',
    isCard: m['isCard'] == true,
    last4: m['last4'] as String?,
    isDefault: m['isDefault'] == true,
  );
}

class TechnicianInfo {
  const TechnicianInfo(this.name, this.skill, this.rating);

  final String name;
  final String skill;
  final double rating;
}

/// بيانات البروفايل (العناوين، طرق الدفع، المفضلة).
/// متخزنة في Firestore على `users/{uid}/data/profile` ومتزامنة عند تسجيل الدخول.
/// الـ API فضل متزامن (sync) عشان الشاشات الحالية ما تتغيرش.
class ProfileStore extends ChangeNotifier {
  ProfileStore._() {
    _bind();
    _authSub = FirebaseAuth.instance.authStateChanges().listen((_) => _bind());
  }
  static final ProfileStore instance = ProfileStore._();

  static const List<TechnicianInfo> technicians = [
    TechnicianInfo('Hossam Ali', 'Plumbing', 4.8),
    TechnicianInfo('Mona Adel', 'Air Conditioning', 4.9),
    TechnicianInfo('Omar Khaled', 'Electrical', 4.7),
    TechnicianInfo('Sara Mahmoud', 'Cleaning', 4.6),
  ];

  StreamSubscription? _authSub;
  String? _uid;
  bool _loaded = false;

  final List<SavedAddress> _addresses = [];
  final List<PaymentMethod> _payments = [_cash()];
  final Set<String> _favorites = {};
  int _counter = 0;

  static PaymentMethod _cash() =>
      PaymentMethod(id: 'cash', title: 'Cash', isCard: false, isDefault: true);

  DocumentReference? get _doc {
    final uid = _uid;
    if (uid == null) return null;
    return FirebaseFirestore.instance
        .collection(FirestorePaths.users)
        .doc(uid)
        .collection('data')
        .doc('profile');
  }

  Future<void> _bind() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == _uid && _loaded) return;
    _uid = uid;
    _loaded = false;

    _addresses.clear();
    _payments
      ..clear()
      ..add(_cash());
    _favorites.clear();
    _counter = 0;
    notifyListeners();

    final doc = _doc;
    if (doc == null) return;
    try {
      final snap = await doc.get();
      if (_uid != uid) return; // المستخدم اتغير أثناء التحميل
      final m = snap.data() as Map<String, dynamic>?;
      if (m != null) {
        _addresses.addAll(
          ((m['addresses'] as List?) ?? const []).map(
            (e) => SavedAddress.fromMap(Map<String, dynamic>.from(e as Map)),
          ),
        );
        final pays = ((m['payments'] as List?) ?? const []).map(
          (e) => PaymentMethod.fromMap(Map<String, dynamic>.from(e as Map)),
        );
        if (pays.isNotEmpty) {
          _payments
            ..clear()
            ..addAll(pays);
        }
        _favorites.addAll(((m['favorites'] as List?) ?? const []).cast<String>());
        _counter = (m['counter'] as num?)?.toInt() ?? 0;
      }
    } catch (e) {
      debugPrint('ProfileStore load failed: $e');
    }
    _loaded = true;
    notifyListeners();
  }

  Future<void> _save() async {
    final doc = _doc;
    if (doc == null || !_loaded) return;
    try {
      await doc.set({
        'addresses': _addresses.map((a) => a.toMap()).toList(),
        'payments': _payments.map((p) => p.toMap()).toList(),
        'favorites': _favorites.toList(),
        'counter': _counter,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('ProfileStore save failed: $e');
    }
  }

  void _changed() {
    notifyListeners();
    _save();
  }

  // ---------- العناوين ----------
  List<SavedAddress> get addresses => List.unmodifiable(_addresses);

  void addAddress(String label, String address) {
    _addresses.add(SavedAddress(
      id: 'A${++_counter}',
      label: label,
      address: address,
      isDefault: _addresses.isEmpty,
    ));
    _changed();
  }

  void updateAddress(SavedAddress a, String label, String address) {
    a.label = label;
    a.address = address;
    _changed();
  }

  void removeAddress(SavedAddress a) {
    _addresses.remove(a);
    if (a.isDefault && _addresses.isNotEmpty) {
      _addresses.first.isDefault = true;
    }
    _changed();
  }

  void setDefaultAddress(SavedAddress a) {
    for (final x in _addresses) {
      x.isDefault = x == a;
    }
    _changed();
  }

  // ---------- طرق الدفع ----------
  List<PaymentMethod> get payments => List.unmodifiable(_payments);

  void addCard(String title, String last4) {
    _payments.add(PaymentMethod(
      id: 'P${++_counter}',
      title: title,
      isCard: true,
      last4: last4,
    ));
    _changed();
  }

  void removePayment(PaymentMethod p) {
    if (!p.isCard) return; // الكاش مينفعش يتمسح
    final wasDefault = p.isDefault;
    _payments.remove(p);
    if (wasDefault) _payments.first.isDefault = true;
    _changed();
  }

  void setDefaultPayment(PaymentMethod p) {
    for (final x in _payments) {
      x.isDefault = x == p;
    }
    _changed();
  }

  // ---------- الافتراضي (بيستخدمه الحجز) ----------
  SavedAddress? get defaultAddress {
    for (final a in _addresses) {
      if (a.isDefault) return a;
    }
    return null;
  }

  PaymentMethod get defaultPayment =>
      _payments.firstWhere((p) => p.isDefault, orElse: () => _payments.first);

  // ---------- المفضلة ----------
  bool isFavorite(String name) => _favorites.contains(name);

  void toggleFavorite(String name) {
    if (!_favorites.remove(name)) _favorites.add(name);
    _changed();
  }

  List<TechnicianInfo> get favoriteTechnicians =>
      technicians.where((t) => _favorites.contains(t.name)).toList();

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }
}
