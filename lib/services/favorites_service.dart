import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/favorite_message.dart';

class FavoritesService {
  final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;

  final FirebaseAuth _auth = FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>> get _favorites {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('Please sign in to access favourites.');
    }

    return _firestore
        .collection('users')
        .doc(user.uid)
        .collection('favorites');
  }

  Future<String> saveFavorite({
    required String question,
    required String response,
    required String subject,
    required String studyMode,
  }) async {
    final existing = await _favorites
        .where('response', isEqualTo: response)
        .limit(1)
        .get();

    if (existing.docs.isNotEmpty) {
      return existing.docs.first.id;
    }

    final document = await _favorites.add({
      'question': question,
      'response': response,
      'subject': subject,
      'studyMode': studyMode,
      'note': '',
      'collection': 'General',
      'createdAt': FieldValue.serverTimestamp(),
    });

    return document.id;
  }

  Stream<List<FavoriteMessage>> watchFavorites() {
    return _favorites
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((document) {
        final data = document.data();

        final timestamp = data['createdAt'];

        return FavoriteMessage(
          id: document.id,
          question: data['question'] as String? ?? '',
          response: data['response'] as String? ?? '',
          subject: data['subject'] as String? ?? 'General',
          studyMode: data['studyMode'] as String? ?? 'Learn Mode',
          note: data['note'] as String? ?? '',
          collection: data['collection'] as String? ?? 'General',
          createdAt: timestamp is Timestamp
              ? timestamp.toDate()
              : DateTime.now(),
        );
      }).toList();
    });
  }

  Future<void> updateFavorite({
    required String id,
    required String note,
    required String collection,
  }) async {
    await _favorites.doc(id).update({
      'note': note.trim(),
      'collection': collection.trim().isEmpty
          ? 'General'
          : collection.trim(),
    });
  }

  Future<void> deleteFavorite(String id) async {
    await _favorites.doc(id).delete();
  }

  Future<bool> isFavorite(String response) async {
    final result = await _favorites
        .where('response', isEqualTo: response)
        .limit(1)
        .get();

    return result.docs.isNotEmpty;
  }
}