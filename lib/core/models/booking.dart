import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../config/platform_config.dart';
import '../l10n/app_strings.dart';

enum BookingStatus {
  pending,
  accepted,
  rejected,
  onTheWay,
  inProgress,
  completed,
  cancelled,
}

extension BookingStatusX on BookingStatus {
  String get label {
    switch (this) {
      case BookingStatus.pending:
        return 'Pending';
      case BookingStatus.accepted:
        return 'Accepted';
      case BookingStatus.rejected:
        return 'Rejected';
      case BookingStatus.onTheWay:
        return 'On the way';
      case BookingStatus.inProgress:
        return 'In progress';
      case BookingStatus.completed:
        return 'Completed';
      case BookingStatus.cancelled:
        return 'Cancelled';
    }
  }

  String get labelAr {
    switch (this) {
      case BookingStatus.pending:
        return 'بانتظار الفني';
      case BookingStatus.accepted:
        return 'تم القبول وتحديد السعر';
      case BookingStatus.rejected:
        return 'تم الرفض';
      case BookingStatus.onTheWay:
        return 'الفني في الطريق';
      case BookingStatus.inProgress:
        return 'جاري العمل';
      case BookingStatus.completed:
        return 'مكتمل';
      case BookingStatus.cancelled:
        return 'ملغي';
    }
  }

  String get localizedLabel => S.isAr ? labelAr : label;

  bool get isActive =>
      this != BookingStatus.completed &&
      this != BookingStatus.cancelled &&
      this != BookingStatus.rejected;
}

class Booking {
  Booking({
    required this.id,
    required this.service,
    required this.issue,
    required this.urgency,
    required this.createdAt,
    this.clientId,
    this.clientName,
    this.clientPhone,
    this.technicianId,
    this.technicianName,
    this.technicianPhone,
    this.address,
    this.aiSummary,
    this.needsExpert = false,
    this.photoUrls = const [],
    this.proposedPrice,
    this.price,
    this.commissionRate,
    this.commissionAmount,
    this.technicianNetAmount,
    this.paymentMethod,
    this.paymentStatus = 'pending',
    this.status = BookingStatus.pending,
    this.rating,
    this.technicianNotes,
  });

  final String id;
  final String service;
  final String issue;
  final String urgency;
  final DateTime createdAt;
  final String? clientId;
  final String? clientName;
  final String? clientPhone;
  String? technicianId;
  String? technicianName;
  String? technicianPhone;
  final String? address;
  final String? aiSummary;
  final bool needsExpert;
  final List<String> photoUrls;
  int? proposedPrice;
  int? price;
  double? commissionRate;
  int? commissionAmount;
  int? technicianNetAmount;
  String? paymentMethod;
  String paymentStatus;
  BookingStatus status;
  int? rating;
  /// Optional notes the technician sends with the accepted quote.
  String? technicianNotes;

  /// Computes or returns stored commission breakdown for the current price.
  CommissionBreakdown? get commissionBreakdown {
    final p = price ?? proposedPrice;
    if (p == null || p <= 0) return null;
    if (commissionAmount != null && technicianNetAmount != null) {
      return CommissionBreakdown(
        grossPrice: p,
        commissionRate: commissionRate ?? PlatformConfig.defaultCommissionRate,
        commissionAmount: commissionAmount!,
        technicianNetAmount: technicianNetAmount!,
      );
    }
    return PlatformConfig.calculateCommission(
      p,
      overrideRate: commissionRate,
    );
  }

  IconData get icon {
    switch (service.toLowerCase()) {
      case 'air conditioning':
      case 'ac':
      case 'تكييف':
        return Icons.ac_unit;
      case 'plumbing':
      case 'سباكة':
        return Icons.water_drop_outlined;
      case 'electrical':
      case 'كهرباء':
        return Icons.bolt;
      case 'emergency':
      case 'طوارئ':
        return Icons.warning_amber_rounded;
      case 'appliance repair':
      case 'appliances':
      case 'أجهزة منزلية':
        return Icons.settings_outlined;
      case 'carpentry':
      case 'نجارة':
        return Icons.hardware;
      default:
        return Icons.build_outlined;
    }
  }

  static BookingStatus _parseStatus(String? raw) {
    switch (raw?.trim()) {
      case 'assigned':
      case 'accepted':
        return BookingStatus.accepted;
      case 'rejected':
        return BookingStatus.rejected;
      case 'onTheWay':
      case 'on_the_way':
        return BookingStatus.onTheWay;
      case 'inProgress':
      case 'in_progress':
        return BookingStatus.inProgress;
      case 'completed':
      case 'done':
        return BookingStatus.completed;
      case 'cancelled':
      case 'canceled':
        return BookingStatus.cancelled;
      case 'pending':
      default:
        return BookingStatus.pending;
    }
  }

  factory Booking.fromMap(Map<String, dynamic> map, String docId) {
    final status = _parseStatus(map['status'] as String?);

    final rawCreated = map['createdAt'];
    final createdAt = rawCreated is Timestamp
        ? rawCreated.toDate()
        : (rawCreated is DateTime ? rawCreated : DateTime.now());

    final photos =
        (map['photoUrls'] as List?)
            ?.map((e) => e.toString())
            .where((e) => e.isNotEmpty)
            .toList() ??
        (map['imageUrl'] != null && map['imageUrl'].toString().isNotEmpty
            ? [map['imageUrl'].toString()]
            : const <String>[]);

    final priceVal = (map['price'] as num?)?.toInt();
    final proposedVal = (map['proposedPrice'] as num?)?.toInt() ?? priceVal;

    return Booking(
      id: docId,
      service:
          (map['service'] as String?) ??
          (map['category'] as String?) ??
          'General',
      issue:
          (map['issue'] as String?) ?? (map['description'] as String?) ?? '',
      urgency: (map['urgency'] as String?) ?? 'Medium',
      createdAt: createdAt,
      clientId: map['clientId'] as String? ?? map['customerId'] as String?,
      clientName:
          map['clientName'] as String? ?? map['customerName'] as String?,
      clientPhone:
          map['clientPhone'] as String? ?? map['customerPhone'] as String?,
      technicianId: map['technicianId'] as String?,
      technicianName: map['technicianName'] as String?,
      technicianPhone: map['technicianPhone'] as String?,
      address: map['address'] as String? ?? map['area'] as String?,
      aiSummary: map['aiSummary'] as String?,
      needsExpert: (map['needsExpert'] as bool?) ?? false,
      photoUrls: photos,
      proposedPrice: proposedVal,
      price: priceVal ?? proposedVal,
      commissionRate: (map['commissionRate'] as num?)?.toDouble(),
      commissionAmount: (map['commissionAmount'] as num?)?.toInt(),
      technicianNetAmount: (map['technicianNetAmount'] as num?)?.toInt(),
      paymentMethod: map['paymentMethod'] as String?,
      paymentStatus: (map['paymentStatus'] as String?) ?? 'pending',
      status: status,
      rating: (map['rating'] as num?)?.toInt(),
      technicianNotes: map['technicianNotes'] as String?,
    );
  }

  /// Writes canonical fields while maintaining backward-compatible aliases
  /// (`clientId`/`customerId`, `service`/`category`, `issue`/`description`).
  Map<String, dynamic> toMap() {
    final effectivePrice = price ?? proposedPrice;
    final breakdown = effectivePrice != null && effectivePrice > 0
        ? PlatformConfig.calculateCommission(
            effectivePrice,
            overrideRate: commissionRate,
          )
        : null;

    return {
      'service': service,
      'category': service,
      'issue': issue,
      'description': issue,
      'urgency': urgency,
      'createdAt': Timestamp.fromDate(createdAt),
      'clientId': clientId,
      'customerId': clientId,
      'clientName': clientName,
      'customerName': clientName,
      'clientPhone': clientPhone,
      'customerPhone': clientPhone,
      'technicianId': technicianId,
      'technicianName': technicianName,
      'technicianPhone': technicianPhone,
      'address': address,
      'area': address,
      'aiSummary': aiSummary,
      'needsExpert': needsExpert,
      'photoUrls': photoUrls,
      'imageUrl': photoUrls.isNotEmpty ? photoUrls.first : null,
      'proposedPrice': proposedPrice ?? price,
      'price': effectivePrice,
      if (breakdown != null) ...{
        'commissionRate': breakdown.commissionRate,
        'commissionAmount': breakdown.commissionAmount,
        'technicianNetAmount': breakdown.technicianNetAmount,
      },
      'paymentMethod': paymentMethod,
      'paymentStatus': paymentStatus,
      'status': status.name,
      'rating': rating,
      'technicianNotes': technicianNotes,
    };
  }
}
