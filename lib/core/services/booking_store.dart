import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../config/platform_config.dart';
import '../database/firestore_paths.dart';
import '../models/booking.dart';
import 'notification_store.dart';

class BookingStore extends ChangeNotifier {
  BookingStore._() {
    startListening();
    _authSub = _auth.authStateChanges().listen((_) => startListening());
  }

  static final BookingStore instance = BookingStore._();

  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  List<Booking> _items = [];
  final Set<String> _declined = {};
  StreamSubscription? _clientSub;
  StreamSubscription? _legacyCustomerSub;
  StreamSubscription? _techSub;
  StreamSubscription? _authSub;
  final Map<String, Booking> _asClient = {};
  final Map<String, Booking> _asLegacyCustomer = {};
  final Map<String, Booking> _asTech = {};

  CollectionReference get _collection =>
      _db.collection(FirestorePaths.serviceRequests);

  /// Listens to bookings for the current user across both canonical `clientId`,
  /// legacy `customerId` (backward compatibility), and `technicianId`.
  void startListening() {
    _clientSub?.cancel();
    _legacyCustomerSub?.cancel();
    _techSub?.cancel();
    _asClient.clear();
    _asLegacyCustomer.clear();
    _asTech.clear();
    _items = [];
    notifyListeners();

    final uid = _auth.currentUser?.uid;
    if (uid == null) return;
    _clientSub = _listenTo('clientId', uid, _asClient);
    _legacyCustomerSub = _listenTo('customerId', uid, _asLegacyCustomer);
    _techSub = _listenTo('technicianId', uid, _asTech);
  }

  StreamSubscription _listenTo(
    String field,
    String uid,
    Map<String, Booking> target,
  ) {
    return _collection
        .where(field, isEqualTo: uid)
        .snapshots()
        .listen(
          (snap) {
            target
              ..clear()
              ..addEntries(
                snap.docs.map(
                  (d) => MapEntry(
                    d.id,
                    Booking.fromMap(d.data() as Map<String, dynamic>, d.id),
                  ),
                ),
              );
            _rebuild();
          },
          onError: (e) => debugPrint('BookingStore listen error ($field): $e'),
        );
  }

  void _rebuild() {
    final merged = <String, Booking>{
      ..._asTech,
      ..._asLegacyCustomer,
      ..._asClient,
    };
    _items = merged.values.toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    notifyListeners();
  }

  // ---------- Client Views ----------
  List<Booking> get active {
    final uid = _auth.currentUser?.uid;
    return _items
        .where(
          (b) =>
              b.status.isActive &&
              (uid == null || b.clientId == null || b.clientId == uid),
        )
        .toList();
  }

  List<Booking> get past {
    final uid = _auth.currentUser?.uid;
    return _items
        .where(
          (b) =>
              !b.status.isActive &&
              (uid == null || b.clientId == null || b.clientId == uid),
        )
        .toList();
  }

  /// Creates a new service request in `service_requests`.
  Future<Booking> create({
    required String service,
    required String issue,
    required String urgency,
    String? address,
    String? paymentMethod,
    String? clientName,
    String? clientPhone,
    String? technicianId,
    String? technicianName,
    String? technicianPhone,
    String? aiSummary,
    bool needsExpert = false,
    List<String> photoUrls = const [],
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw StateError('Authentication required to create a booking.');
    }
    final now = DateTime.now();

    // Fetch canonical user profile details if not supplied.
    String resolvedName = clientName ?? user.displayName ?? 'Fixly Client';
    String? resolvedPhone = clientPhone ?? user.phoneNumber;
    if (clientName == null || clientPhone == null) {
      try {
        final userDoc = await _db
            .collection(FirestorePaths.users)
            .doc(user.uid)
            .get();
        final data = userDoc.data();
        if (data != null) {
          final fn = (data['fullName'] as String?)?.trim();
          final ph = (data['phone'] as String?)?.trim();
          if (clientName == null && fn != null && fn.isNotEmpty) {
            resolvedName = fn;
          }
          if (clientPhone == null && ph != null && ph.isNotEmpty) {
            resolvedPhone = ph;
          }
        }
      } catch (_) {}
    }

    final docRef = _collection.doc();
    final booking = Booking(
      id: docRef.id,
      service: service,
      issue: issue,
      urgency: urgency,
      createdAt: now,
      clientId: user.uid,
      clientName: resolvedName,
      clientPhone: resolvedPhone,
      technicianId: technicianId,
      technicianName: technicianName,
      technicianPhone: technicianPhone,
      address: address,
      paymentMethod: paymentMethod ?? 'Cash',
      aiSummary: aiSummary,
      needsExpert: needsExpert,
      photoUrls: photoUrls,
      status: BookingStatus.pending,
    );

    _items.insert(0, booking);
    notifyListeners();

    try {
      final data = booking.toMap();
      data['createdAt'] = FieldValue.serverTimestamp();
      await docRef.set(data);
    } catch (e) {
      debugPrint('Failed to save booking to Firestore: $e');
      _items.remove(booking);
      notifyListeners();
      rethrow;
    }

    if (technicianId != null && technicianId.isNotEmpty) {
      await NotificationStore.instance.add(
        userId: technicianId,
        audience: NotificationAudience.technician,
        title: 'طلب صيانة جديد',
        body: '${booking.issue} (${booking.service})',
      );
    }
    return booking;
  }

  Future<void> cancel(Booking b) async {
    if (!b.status.isActive) return;
    if (b.status == BookingStatus.inProgress) return;
    final previousStatus = b.status;
    final wasAccepted = b.status == BookingStatus.accepted;

    b.status = BookingStatus.cancelled;
    notifyListeners();

    try {
      await _collection.doc(b.id).update({
        'status': BookingStatus.cancelled.name,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      // Rollback local optimistic update on failure.
      b.status = previousStatus;
      notifyListeners();
      debugPrint('Error cancelling booking: $e');
      rethrow;
    }

    if (wasAccepted && b.technicianId != null && b.technicianId!.isNotEmpty) {
      try {
        await NotificationStore.instance.add(
          userId: b.technicianId,
          audience: NotificationAudience.technician,
          title: 'تم إلغاء الطلب',
          body: b.issue,
        );
      } catch (e) {
        debugPrint('Notification after cancel failed: $e');
      }
    }
  }

  Future<void> rate(Booking b, int stars) async {
    if (b.status != BookingStatus.completed) return;
    final previousRating = b.rating;
    b.rating = stars;
    notifyListeners();

    try {
      await _collection.doc(b.id).update({
        'rating': stars,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      final techId = b.technicianId;
      if (techId != null && techId.isNotEmpty) {
        final techRef = _db
            .collection(FirestorePaths.technicianProfiles)
            .doc(techId);
        await _db.runTransaction((tx) async {
          final snap = await tx.get(techRef);
          if (!snap.exists || snap.data() == null) return;
          final data = snap.data()!;
          final currentCount = (data['ratingCount'] as num?)?.toInt() ?? 0;
          final currentRating = (data['rating'] as num?)?.toDouble() ?? 0.0;
          final newCount = currentCount + 1;
          final newRating = ((currentRating * currentCount) + stars) / newCount;
          tx.update(techRef, {
            'rating': double.parse(newRating.toStringAsFixed(2)),
            'ratingCount': newCount,
            'updatedAt': FieldValue.serverTimestamp(),
          });
        });
      }
    } catch (e) {
      b.rating = previousRating;
      notifyListeners();
      debugPrint('Error rating booking: $e');
      rethrow;
    }
  }

  // ---------- Technician Views ----------
  List<Booking> get pendingRequests => _items
      .where(
        (b) =>
            b.status == BookingStatus.pending &&
            !_declined.contains(b.id) &&
            b.technicianId != null &&
            b.technicianId == _auth.currentUser?.uid,
      )
      .toList();

  List<Booking> get technicianJobs => _items
      .where(
        (b) =>
            b.technicianId != null &&
            b.technicianId == _auth.currentUser?.uid &&
            (b.status == BookingStatus.accepted ||
                b.status == BookingStatus.onTheWay ||
                b.status == BookingStatus.inProgress),
      )
      .toList();

  List<Booking> get completedJobs => _items
      .where(
        (b) =>
            b.technicianId != null &&
            b.technicianId == _auth.currentUser?.uid &&
            b.status == BookingStatus.completed,
      )
      .toList();

  List<Booking> get allForCurrentUser => List.unmodifiable(_items);

  /// Technician accepts request, sets their own price, and calculates
  /// the centralized platform commission.
  Future<bool> accept(
    Booking b, {
    required int proposedPrice,
    String technicianName = 'فني Fixly',
    String? technicianPhone,
    String? technicianNotes,
  }) async {
    final techUid = _auth.currentUser?.uid;
    if (techUid == null) return false;

    final breakdown = PlatformConfig.calculateCommission(proposedPrice);
    final notes = technicianNotes?.trim();

    try {
      await _db.runTransaction((tx) async {
        final ref = _collection.doc(b.id);
        final snap = await tx.get(ref);
        final data = snap.data() as Map<String, dynamic>?;
        if (data == null || data['status'] != BookingStatus.pending.name) {
          throw StateError('booking-not-pending');
        }
        // If a technician is already assigned, only that technician may accept.
        final assigned = (data['technicianId'] as String?)?.trim();
        if (assigned != null &&
            assigned.isNotEmpty &&
            assigned != techUid) {
          throw StateError('booking-assigned-to-other-technician');
        }
        tx.update(ref, {
          'status': BookingStatus.accepted.name,
          'technicianId': techUid,
          'technicianName': technicianName,
          'technicianPhone': technicianPhone ?? b.technicianPhone,
          'proposedPrice': proposedPrice,
          'price': proposedPrice,
          'commissionRate': breakdown.commissionRate,
          'commissionAmount': breakdown.commissionAmount,
          'technicianNetAmount': breakdown.technicianNetAmount,
          if (notes != null && notes.isNotEmpty) 'technicianNotes': notes,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      });
    } catch (e) {
      debugPrint('Error accepting booking: $e');
      return false;
    }

    b.status = BookingStatus.accepted;
    b.proposedPrice = proposedPrice;
    b.price = proposedPrice;
    b.commissionRate = breakdown.commissionRate;
    b.commissionAmount = breakdown.commissionAmount;
    b.technicianNetAmount = breakdown.technicianNetAmount;
    b.technicianId = techUid;
    b.technicianName = technicianName;
    if (technicianPhone != null) b.technicianPhone = technicianPhone;
    if (notes != null && notes.isNotEmpty) b.technicianNotes = notes;
    notifyListeners();

    // Notification must not reverse a successful accept.
    if (b.clientId != null && b.clientId!.isNotEmpty) {
      try {
        final notesSuffix =
            (notes != null && notes.isNotEmpty) ? '\n$notes' : '';
        await NotificationStore.instance.add(
          userId: b.clientId,
          audience: NotificationAudience.customer,
          title: 'تم قبول طلبك وتحديد السعر',
          body:
              'قبل الفني $technicianName طلبك وحدد السعر: $proposedPrice ج.م$notesSuffix',
        );
      } catch (e) {
        debugPrint('Accept notification failed (booking already saved): $e');
      }
    }
    return true;
  }

  Future<void> decline(Booking b) async {
    final previousStatus = b.status;
    _declined.add(b.id);
    b.status = BookingStatus.rejected;
    notifyListeners();

    try {
      await _collection.doc(b.id).update({
        'status': BookingStatus.rejected.name,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      _declined.remove(b.id);
      b.status = previousStatus;
      notifyListeners();
      debugPrint('Error declining booking: $e');
      rethrow;
    }

    if (b.clientId != null && b.clientId!.isNotEmpty) {
      try {
        await NotificationStore.instance.add(
          userId: b.clientId,
          audience: NotificationAudience.customer,
          title: 'تم رفض الطلب',
          body: 'اعتذر الفني عن قبول الطلب. يمكنك اختيار فني آخر متاح.',
        );
      } catch (e) {
        debugPrint('Notification after decline failed: $e');
      }
    }
  }

  Future<void> setPaymentMethod(
    Booking b, {
    required String method,
    bool isPaid = false,
  }) async {
    b.paymentMethod = method;
    b.paymentStatus = isPaid ? 'paid' : 'pending';
    notifyListeners();

    try {
      await _collection.doc(b.id).update({
        'paymentMethod': method,
        'paymentStatus': b.paymentStatus,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('Error updating payment method: $e');
    }
  }

  Future<void> advance(Booking b, {int? price}) async {
    BookingStatus nextStatus;
    String title;
    String body;

    switch (b.status) {
      case BookingStatus.accepted:
        nextStatus = BookingStatus.onTheWay;
        title = 'الفني في الطريق إليك';
        body = '${b.technicianName ?? 'الفني'} في طريقه إلى موقعك الآن.';
        break;
      case BookingStatus.onTheWay:
        nextStatus = BookingStatus.inProgress;
        title = 'بدء العمل';
        body = 'بدأ الفني بالعمل على صيانة: ${b.issue}';
        break;
      case BookingStatus.inProgress:
        nextStatus = BookingStatus.completed;
        title = 'تم إنجاز العمل بنجاح';
        body =
            'يرجى تقييم الفني وسداد المبلغ المتفق عليه (${price ?? b.price ?? 0} ج.م)';
        break;
      default:
        return;
    }

    final previousStatus = b.status;
    final previousPrice = b.price;
    final previousCommissionRate = b.commissionRate;
    final previousCommissionAmount = b.commissionAmount;
    final previousTechnicianNet = b.technicianNetAmount;

    b.status = nextStatus;
    CommissionBreakdown? updatedBreakdown;
    if (nextStatus == BookingStatus.completed && price != null) {
      b.price = price;
      updatedBreakdown = PlatformConfig.calculateCommission(price);
      b.commissionRate = updatedBreakdown.commissionRate;
      b.commissionAmount = updatedBreakdown.commissionAmount;
      b.technicianNetAmount = updatedBreakdown.technicianNetAmount;
    }
    notifyListeners();

    try {
      final updateData = <String, dynamic>{
        'status': nextStatus.name,
        'updatedAt': FieldValue.serverTimestamp(),
      };
      if (nextStatus == BookingStatus.completed && price != null) {
        updateData['price'] = price;
        if (updatedBreakdown != null) {
          updateData['commissionRate'] = updatedBreakdown.commissionRate;
          updateData['commissionAmount'] = updatedBreakdown.commissionAmount;
          updateData['technicianNetAmount'] =
              updatedBreakdown.technicianNetAmount;
        }
      }
      await _collection.doc(b.id).update(updateData);
    } catch (e) {
      // Rollback optimistic local changes.
      b.status = previousStatus;
      b.price = previousPrice;
      b.commissionRate = previousCommissionRate;
      b.commissionAmount = previousCommissionAmount;
      b.technicianNetAmount = previousTechnicianNet;
      notifyListeners();
      debugPrint('Error advancing booking: $e');
      rethrow;
    }

    if (b.clientId != null && b.clientId!.isNotEmpty) {
      try {
        await NotificationStore.instance.add(
          userId: b.clientId,
          audience: NotificationAudience.customer,
          title: title,
          body: body,
        );
      } catch (e) {
        debugPrint('Notification after advance failed: $e');
      }
    }
  }

  @override
  void dispose() {
    _clientSub?.cancel();
    _legacyCustomerSub?.cancel();
    _techSub?.cancel();
    _authSub?.cancel();
    super.dispose();
  }
}
