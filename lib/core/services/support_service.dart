import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../database/firestore_paths.dart';
import '../l10n/app_strings.dart';

class SupportBotReply {
  const SupportBotReply({
    required this.text,
    this.needsHumanIntervention = false,
    this.isOutOfScope = false,
  });
  final String text;
  final bool needsHumanIntervention;
  final bool isOutOfScope;
}

class SupportTicket {
  const SupportTicket({
    required this.id,
    required this.userId,
    required this.userName,
    required this.userRole,
    required this.subject,
    required this.status,
    required this.lastMessage,
    required this.createdAt,
    required this.updatedAt,
  });
  final String id;
  final String userId;
  final String userName;
  final String userRole;
  final String subject;
  final String status;
  final String lastMessage;
  final DateTime createdAt;
  final DateTime updatedAt;

  factory SupportTicket.fromDoc(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    DateTime parse(dynamic value) {
      if (value is Timestamp) return value.toDate();
      if (value is DateTime) return value;
      return DateTime.now();
    }

    return SupportTicket(
      id: doc.id,
      userId: (data['userId'] ?? '').toString(),
      userName: (data['userName'] ?? 'Fixly User').toString(),
      userRole: (data['userRole'] ?? 'client').toString(),
      subject: (data['subject'] ?? 'Support Request').toString(),
      status: (data['status'] ?? 'open').toString(),
      lastMessage: (data['lastMessage'] ?? '').toString(),
      createdAt: parse(data['createdAt']),
      updatedAt: parse(data['updatedAt']),
    );
  }
}

class TicketMessage {
  const TicketMessage({
    required this.id,
    required this.senderId,
    required this.senderRole,
    required this.text,
    required this.createdAt,
  });
  final String id;
  final String senderId;
  final String senderRole;
  final String text;
  final DateTime createdAt;

  factory TicketMessage.fromDoc(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    final raw = data['createdAt'];
    final created = raw is Timestamp
        ? raw.toDate()
        : (raw is DateTime ? raw : DateTime.now());
    return TicketMessage(
      id: doc.id,
      senderId: (data['senderId'] ?? '').toString(),
      senderRole: (data['senderRole'] ?? 'user').toString(),
      text: (data['text'] ?? '').toString(),
      createdAt: created,
    );
  }
}

class SupportService {
  SupportService._();
  static final SupportService instance = SupportService._();
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference get _tickets =>
      _db.collection(FirestorePaths.supportTickets);

  Future<SupportBotReply> askSupportBot(String message) async {
    final lower = message.toLowerCase();
    if (lower.contains('human') ||
        lower.contains('admin') ||
        lower.contains('شكوى') ||
        lower.contains('دعم بشري')) {
      return SupportBotReply(
        text: S.t(
          'I can forward this to Fixly Admin Support.',
          'يمكنني تحويل رسالتك إلى فريق دعم Fixly.',
        ),
        needsHumanIntervention: true,
      );
    }
    return SupportBotReply(
      text: S.t(
        'I can help with registration, bookings, technician applications, profile settings, and app usage.',
        'يمكنني المساعدة في التسجيل والحجوزات وطلبات الفنيين وإعدادات الحساب واستخدام التطبيق.',
      ),
    );
  }

  Future<String> createTicket({
    required String subject,
    required String initialMessage,
    String userRole = 'client',
    bool awaitingAdmin = true,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw StateError('Authentication required.');
    final ref = _tickets.doc();
    await ref.set({
      'userId': user.uid,
      'userName': user.displayName ?? user.email ?? 'Fixly User',
      'userRole': userRole,
      'subject': subject,
      'status': awaitingAdmin ? 'awaiting_admin' : 'open',
      'lastMessage': initialMessage,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    await ref.collection('messages').add({
      'senderId': user.uid,
      'senderRole': 'user',
      'text': initialMessage,
      'createdAt': FieldValue.serverTimestamp(),
    });
    return ref.id;
  }

  Future<void> addUserMessage(String ticketId, String text) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw StateError('Authentication required.');
    final ref = _tickets.doc(ticketId);
    await ref.collection('messages').add({
      'senderId': user.uid,
      'senderRole': 'user',
      'text': text,
      'createdAt': FieldValue.serverTimestamp(),
    });
    await ref.update({
      'lastMessage': text,
      'status': 'awaiting_admin',
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> replyAsAdmin({
    required String ticketId,
    required String targetUserId,
    required String text,
  }) async {
    final admin = FirebaseAuth.instance.currentUser;
    if (admin == null) throw StateError('Admin authentication required.');
    final clean = text.trim();
    if (clean.isEmpty) return;

    final ticketRef = _tickets.doc(ticketId);
    final batch = _db.batch();
    batch.set(ticketRef.collection('messages').doc(), {
      'senderId': admin.uid,
      'senderRole': 'admin',
      'text': clean,
      'createdAt': FieldValue.serverTimestamp(),
    });
    batch.update(ticketRef, {
      'lastMessage': clean,
      'status': 'admin_replied',
      'updatedAt': FieldValue.serverTimestamp(),
    });
    await batch.commit();
  }

  Future<void> updateStatus(String ticketId, String status) async {
    await _tickets.doc(ticketId).update({
      'status': status,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Stream<List<SupportTicket>> watchUserTickets(String uid) {
    return _tickets
        .where('userId', isEqualTo: uid)
        .snapshots()
        .map((snap) => snap.docs.map(SupportTicket.fromDoc).toList());
  }

  Stream<List<SupportTicket>> watchAllTickets() {
    return _tickets.snapshots().map(
      (snap) => snap.docs.map(SupportTicket.fromDoc).toList(),
    );
  }

  Stream<List<TicketMessage>> watchMessages(String ticketId) {
    return _tickets
        .doc(ticketId)
        .collection('messages')
        .orderBy('createdAt')
        .snapshots()
        .map((snap) => snap.docs.map(TicketMessage.fromDoc).toList());
  }
}
