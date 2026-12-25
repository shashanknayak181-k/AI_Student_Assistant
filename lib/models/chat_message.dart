import 'package:cloud_firestore/cloud_firestore.dart';

class ChatMessage {
  final String text;
  final bool isUser;
  final DateTime timestamp;
  final String question;
  final String subject;
  final String studyMode;
  final bool isError;

  ChatMessage({
    required this.text,
    required this.isUser,
    DateTime? timestamp,
    this.question = '',
    this.subject = 'General',
    this.studyMode = 'Learn Mode',
    this.isError = false,
  }) : timestamp = timestamp ?? DateTime.now();

  factory ChatMessage.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data() ?? {};

    final storedTimestamp = data['timestamp'];

    return ChatMessage(
      text: data['text'] ?? '',
      isUser: data['isUser'] ?? false,
      timestamp: storedTimestamp is Timestamp
          ? storedTimestamp.toDate()
          : DateTime.now(),
      question: data['question'] ?? '',
      subject: data['subject'] ?? 'General',
      studyMode: data['studyMode'] ?? 'Learn Mode',
      isError: data['isError'] ?? false,
    );
  }
}