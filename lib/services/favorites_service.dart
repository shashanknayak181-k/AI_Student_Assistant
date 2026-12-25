import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/favorite_message.dart';

class FavoritesService {
  FavoritesService({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  CollectionReference<Map<String, dynamic>> get _favorites {
    final user = _auth.currentUser;

    if (user == null) {
      throw StateError(
        'Please sign in to access your favourites.',
      );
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
    final message = response.trim();

    if (message.isEmpty) {
      throw ArgumentError('Cannot save an empty response.');
    }

    final favorites = _favorites;

    // Check existing documents using the original model.
    final existingMessage = await favorites
        .where('message', isEqualTo: message)
        .limit(1)
        .get();

    if (existingMessage.docs.isNotEmpty) {
      return existingMessage.docs.first.id;
    }

    // Check documents created by the earlier implementation.
    final existingResponse = await favorites
        .where('response', isEqualTo: message)
        .limit(1)
        .get();

    if (existingResponse.docs.isNotEmpty) {
      return existingResponse.docs.first.id;
    }

    // Generate a Firestore document ID.
    final document = favorites.doc();

    await _firestore.runTransaction((transaction) async {
      final existing = await transaction.get(document);

      if (existing.exists) return;

      transaction.set(document, {
        'message': message,
        'question': question.trim(),
        'subject': subject,
        'studyMode': studyMode,
        'note': '',
        'collection': 'General',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });

    return document.id;
  }

  Stream<List<FavoriteMessage>> watchFavorites() {
    return _favorites
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map(FavoriteMessage.fromFirestore)
          .where((favorite) => favorite.message.isNotEmpty)
          .toList();
    });
  }

  Future<List<FavoriteMessage>> getFavorites() async {
    final snapshot = await _favorites
        .orderBy('createdAt', descending: true)
        .get();

    return snapshot.docs
        .map(FavoriteMessage.fromFirestore)
        .where((favorite) => favorite.message.isNotEmpty)
        .toList();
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
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteFavorite(String id) async {
    await _favorites.doc(id).delete();
  }

  Future<bool> isFavorite(String response) async {
    final message = response.trim();

    if (message.isEmpty) return false;

    final result = await _favorites
        .where('message', isEqualTo: message)
        .limit(1)
        .get();

    if (result.docs.isNotEmpty) return true;

    final legacyResult = await _favorites
        .where('response', isEqualTo: message)
        .limit(1)
        .get();

    return legacyResult.docs.isNotEmpty;
  }
}