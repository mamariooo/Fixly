import 'package:cloud_firestore/cloud_firestore.dart';

import '../database/firestore_paths.dart';
import '../models/booking.dart';
import '../models/service_request.dart';

/// Backward-compatible wrapper over `service_requests` that writes canonical
/// fields (`clientId` + `customerId`, `service` + `category`, `issue` + `description`)
/// so all reads remain unified with [BookingStore].
class ServiceRequestStore {
  ServiceRequestStore({FirebaseFirestore? firestore})
    : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  CollectionReference get _col =>
      _db.collection(FirestorePaths.serviceRequests);

  Future<String> createRequest({
    required String customerId,
    required String customerName,
    String? customerPhone,
    required String description,
    String? imageUrl,
    String? aiSummary,
    String? category,
    String? area,
  }) async {
    final doc = _col.doc();
    final booking = Booking(
      id: doc.id,
      service: category ?? 'General',
      issue: description,
      urgency: 'Medium',
      createdAt: DateTime.now(),
      clientId: customerId,
      clientName: customerName,
      clientPhone: customerPhone,
      address: area,
      aiSummary: aiSummary,
      photoUrls: imageUrl != null && imageUrl.isNotEmpty ? [imageUrl] : const [],
      status: BookingStatus.pending,
    );
    final data = booking.toMap();
    data['createdAt'] = FieldValue.serverTimestamp();
    await doc.set(data);
    return doc.id;
  }

  Stream<List<ServiceRequest>> watchPending({String? area}) {
    return _col.where('status', isEqualTo: 'pending').snapshots().map((snap) {
      return snap.docs
          .map(
            (d) =>
                ServiceRequest.fromMap(d.data() as Map<String, dynamic>, d.id),
          )
          .toList();
    });
  }

  Stream<List<ServiceRequest>> watchForCustomer(String customerId) {
    return _col
        .where('customerId', isEqualTo: customerId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) {
          return snap.docs
              .map(
                (d) => ServiceRequest.fromMap(
                  d.data() as Map<String, dynamic>,
                  d.id,
                ),
              )
              .toList();
        });
  }

  Future<void> assignToTechnician({
    required String requestId,
    required String technicianId,
  }) async {
    await _col.doc(requestId).update({
      'technicianId': technicianId,
      'status': BookingStatus.accepted.name,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}
