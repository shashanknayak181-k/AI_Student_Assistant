import 'package:cloud_firestore/cloud_firestore.dart';

class FavoriteMessage {
  final String id;
  final String message;
  final String subject;
  final String studyMode;
  final String note;
  final String collection;
  final DateTime createdAt;

  const FavoriteMessage({
    required this.id,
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

    return FavoriteMessage(
      id: document.id,
      message: data['message'] as String? ?? '',
      subject: data['subject'] as String? ?? 'General',
      studyMode: data['studyMode'] as String? ?? 'Learn Mode',
      note: data['note'] as String? ?? '',
      collection: data['collection'] as String? ?? 'General',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ??
          DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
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
    String? message,
    String? subject,
    String? studyMode,
    String? note,
    String? collection,
  }) {
    return FavoriteMessage(
      id: id,
      message: message ?? this.message,
      subject: subject ?? this.subject,
      studyMode: studyMode ?? this.studyMode,
      note: note ?? this.note,
      collection: collection ?? this.collection,
      createdAt: createdAt,
    );
  }
}