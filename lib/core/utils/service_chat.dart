import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fixly/home/ai_chat_screen.dart';
import 'package:flutter/material.dart';

/// اسم الكارت -> قيم specialty المتخزنة في Firestore (technicianProfiles)
const Map<String, List<String>> _specialtyByService = {
  'Electrical': ['Electrical', 'Electrician'],
  'Plumbing': ['Plumbing'],
  'AC': ['Air Conditioning'],
  'Carpentry': ['Carpentry'],
  'Appliances': ['Appliances'],
  // Cleaning / Painting / Other: ضيفهم هنا لو بقى عندك فنيين بالتخصصات دي
};

Future<bool> _hasAvailableTechnician(String serviceName) async {
  final specialties = _specialtyByService[serviceName];
  if (specialties == null) return false;

  final snap = await FirebaseFirestore.instance
      .collection('technicianProfiles')
      .where('specialty', whereIn: specialties)
      .where('isAvailable', isEqualTo: true)
      .limit(1)
      .get();

  return snap.docs.isNotEmpty;
}

Future<void> openServiceChat(
  BuildContext context, {
  String? serviceName,
}) async {
  if (serviceName != null) {
    bool available;
    try {
      available = await _hasAvailableTechnician(serviceName);
    } catch (_) {
      available = true; // لو حصل error في الشبكة ماتمنعش المستخدم
    }
    if (!context.mounted) return;

    if (!available) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('$serviceName غير متاح حالياً')));
      return;
    }
  }

  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => AiChatScreen(
        initialMessage: serviceName == null
            ? null
            : 'I need help with $serviceName.',
        forcedSpecialties: serviceName == null
            ? null
            : _specialtyByService[serviceName],
      ),
    ),
  );
}
