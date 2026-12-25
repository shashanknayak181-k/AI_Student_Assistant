import 'package:cloud_firestore/cloud_firestore.dart';

class FavoriteMessage {
  final String id;
  final String question;
  final String message;
  final String subject;
  final String studyMode;
  final String note;
  final String collection;
  final DateTime createdAt;

  const FavoriteMessage({
    required this.id,
    required this.question,
    required this.message,
    required this.subject,
    required this.studyMode,
    required this.note,
    required this.collection,
    required this.createdAt,
  });

  factory FavoriteMessage.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data() ?? {};

    final timestamp = data['createdAt'];

    DateTime createdAt;

    if (timestamp is Timestamp) {
      createdAt = timestamp.toDate();
    } else if (timestamp is DateTime) {
      createdAt = timestamp;
    } else {
      createdAt = DateTime.now();
    }

    return FavoriteMessage(
      id: document.id,
      question: data['question'] as String? ?? '',
      message: data['message'] as String? ??
          data['response'] as String? ??
          '',
      subject: data['subject'] as String? ?? 'General',
      studyMode: data['studyMode'] as String? ?? 'Learn Mode',
      note: data['note'] as String? ?? '',
      collection: data['collection'] as String? ?? 'General',
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'question': question,
      'message': message,
      'subject': subject,
      'studyMode': studyMode,
      'note': note,
      'collection': collection,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  FavoriteMessage copyWith({
    String? question,
    String? message,
    String? subject,
    String? studyMode,
    String? note,
    String? collection,
  }) {
    return FavoriteMessage(
      id: id,
      question: question ?? this.question,
      message: message ?? this.message,
      subject: subject ?? this.subject,
      studyMode: studyMode ?? this.studyMode,
      note: note ?? this.note,
      collection: collection ?? this.collection,
      createdAt: createdAt,
    );
  }
}