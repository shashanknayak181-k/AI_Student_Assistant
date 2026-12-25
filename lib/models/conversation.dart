import 'package:cloud_firestore/cloud_firestore.dart';

class Conversation {
  final String id;
  final String title;
  final String subject;
  final String studyMode;
  final String lastMessage;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Conversation({
    required this.id,
    required this.title,
    required this.subject,
    required this.studyMode,
    required this.lastMessage,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Conversation.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data() ?? {};

    DateTime readDate(dynamic value) {
      if (value is Timestamp) return value.toDate();
      if (value is DateTime) return value;
      return DateTime.now();
    }

    return Conversation(
      id: document.id,
      title: data['title'] ?? 'New conversation',
      subject: data['subject'] ?? 'General',
      studyMode: data['studyMode'] ?? 'Learn Mode',
      lastMessage: data['lastMessage'] ?? '',
      createdAt: readDate(data['createdAt']),
      updatedAt: readDate(data['updatedAt']),
    );
  }
}