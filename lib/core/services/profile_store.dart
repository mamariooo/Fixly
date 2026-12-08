import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../database/firestore_paths.dart';
import '../models/technician_model.dart';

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

  factory SavedAddress.fromMap(Map<String, dynamic> map) {
    return SavedAddress(
      id: (map['id'] ?? '').toString(),
      label: (map['label'] ?? 'Home').toString(),
      address: (map['address'] ?? '').toString(),
      isDefault: (map['isDefault'] as bool?) ?? false,
    );
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'label': label,
    'address': address,
    'isDefault': isDefault,
  };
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
  final String? last4;
  bool isDefault;
  String get label => isCard ? '$title •••• $last4' : title;
}

/// Persists saved addresses and favorite technician IDs in Firestore under
/// `users/{uid}` while keeping an in-memory cache for snappy UI updates.
class ProfileStore extends ChangeNotifier {
  ProfileStore._() {
    _loadForCurrentUser();
    _authSub = _auth.authStateChanges().listen((_) => _loadForCurrentUser());
  }
  static final ProfileStore instance = ProfileStore._();

  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  StreamSubscription? _authSub;

  final List<SavedAddress> _addresses = [];
  final List<PaymentMethod> _payments = [
    PaymentMethod(id: 'cash', title: 'Cash', isCard: false, isDefault: true),
  ];
  final Set<String> _favorites = {};
  int _counter = 0;

  Future<void> _loadForCurrentUser() async {
    _addresses.clear();
    _favorites.clear();
    notifyListeners();

    final uid = _auth.currentUser?.uid;
    if (uid == null) return;

    try {
      final doc = await _db.collection(FirestorePaths.users).doc(uid).get();
      final data = doc.data();
      if (data == null) return;

      final rawAddrs = data['savedAddresses'] as List?;
      if (rawAddrs != null) {
        _addresses.addAll(
          rawAddrs.whereType<Map<String, dynamic>>().map(SavedAddress.fromMap),
        );
      }

      final rawFavs = data['favoriteTechnicians'] as List?;
      if (rawFavs != null) {
        _favorites.addAll(rawFavs.map((e) => e.toString()));
      }
      notifyListeners();
    } catch (e) {
      debugPrint('ProfileStore load notice: $e');
    }
  }

  Future<void> _persistAddresses() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return;
    try {
      await _db.collection(FirestorePaths.users).doc(uid).set({
        'savedAddresses': _addresses.map((a) => a.toMap()).toList(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('ProfileStore persist addresses error: $e');
    }
  }

  Future<void> _persistFavorites() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return;
    try {
      await _db.collection(FirestorePaths.users).doc(uid).set({
        'favoriteTechnicians': _favorites.toList(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('ProfileStore persist favorites error: $e');
    }
  }

  // ---------- Addresses ----------
  List<SavedAddress> get addresses => List.unmodifiable(_addresses);

  void addAddress(String label, String address) {
    _addresses.add(
      SavedAddress(
        id: 'A${DateTime.now().millisecondsSinceEpoch}_${++_counter}',
        label: label,
        address: address,
        isDefault: _addresses.isEmpty,
      ),
    );
    notifyListeners();
    _persistAddresses();
  }

  void updateAddress(SavedAddress a, String label, String address) {
    a.label = label;
    a.address = address;
    notifyListeners();
    _persistAddresses();
  }

  void removeAddress(SavedAddress a) {
    _addresses.remove(a);
    if (a.isDefault && _addresses.isNotEmpty) {
      _addresses.first.isDefault = true;
    }
    notifyListeners();
    _persistAddresses();
  }

  void setDefaultAddress(SavedAddress a) {
    for (final x in _addresses) {
      x.isDefault = x == a;
    }
    notifyListeners();
    _persistAddresses();
  }

  // ---------- Settlement methods ----------
  List<PaymentMethod> get payments => List.unmodifiable(_payments);

  void addCard(String title, String last4) {
    _payments.add(
      PaymentMethod(
        id: 'P${++_counter}',
        title: title,
        isCard: true,
        last4: last4,
      ),
    );
    notifyListeners();
  }

  void removePayment(PaymentMethod p) {
    if (!p.isCard) return;
    final wasDefault = p.isDefault;
    _payments.remove(p);
    if (wasDefault) _payments.first.isDefault = true;
    notifyListeners();
  }

  void setDefaultPayment(PaymentMethod p) {
    for (final x in _payments) {
      x.isDefault = x == p;
    }
    notifyListeners();
  }

  SavedAddress? get defaultAddress {
    for (final a in _addresses) {
      if (a.isDefault) return a;
    }
    return null;
  }

  PaymentMethod get defaultPayment =>
      _payments.firstWhere((p) => p.isDefault, orElse: () => _payments.first);

  // ---------- Favorites (keyed by technicianId / uid) ----------
  Set<String> get favoriteIds => Set.unmodifiable(_favorites);

  bool isFavorite(String technicianId) => _favorites.contains(technicianId);

  void toggleFavorite(String technicianId) {
    if (technicianId.isEmpty) return;
    if (!_favorites.remove(technicianId)) {
      _favorites.add(technicianId);
    }
    notifyListeners();
    _persistFavorites();
  }

  /// Loads full [TechnicianModel]s for currently favorited technician IDs.
  /// Fetches from `technicianProfiles` in Firestore. Returns empty list when
  /// there are no favorites or the user is signed out.
  Future<List<TechnicianModel>> loadFavoriteTechnicians() async {
    if (_favorites.isEmpty) return const [];
    try {
      final ids = _favorites.toList();
      final List<TechnicianModel> result = [];
      // Firestore whereIn supports up to 30 values per query.
      for (var i = 0; i < ids.length; i += 30) {
        final chunk = ids.sublist(i, i + 30 > ids.length ? ids.length : i + 30);
        final snap = await _db
            .collection(FirestorePaths.technicianProfiles)
            .where(FieldPath.documentId, whereIn: chunk)
            .get();
        for (final doc in snap.docs) {
          result.add(TechnicianModel.fromMap(doc.data(), doc.id));
        }
      }
      return result;
    } catch (e) {
      debugPrint('ProfileStore loadFavoriteTechnicians error: $e');
      return const [];
    }
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }
}
