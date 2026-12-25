import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import '../../models/chat_message.dart';
import '../../models/conversation.dart';

class ConversationService {
  ConversationService({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ??
          FirebaseFirestore.instanceFor(
            app: Firebase.app(),
            databaseId: 'default',
          ),
      _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  CollectionReference<Map<String, dynamic>> get _conversations {
    final user = _auth.currentUser;

    if (user == null) {
      throw StateError('Please sign in first.');
    }

    return _firestore
        .collection('users')
        .doc(user.uid)
        .collection('conversations');
  }

  // Create a new conversation.
  Future<String> createConversation({
    required String title,
    required String subject,
    required String studyMode,
  }) async {
    final document = _conversations.doc();

    await document.set({
      'title': title,
      'subject': subject,
      'studyMode': studyMode,
      'lastMessage': '',
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    return document.id;
  }

  // Save an individual message.
  Future<void> saveMessage({
    required String conversationId,
    required ChatMessage message,
    required String subject,
    required String studyMode,
    String question = '',
    bool isError = false,
  }) async {
    final conversation = _conversations.doc(conversationId);
    final messageDocument = conversation.collection('messages').doc();

    final batch = _firestore.batch();

    batch.set(messageDocument, {
      'text': message.text,
      'isUser': message.isUser,
      'timestamp': Timestamp.fromDate(message.timestamp),
      'question': question,
      'subject': subject,
      'studyMode': studyMode,
      'isError': isError,
    });

    final updates = <String, dynamic>{
      'lastMessage': message.text,
      'subject': subject,
      'studyMode': studyMode,
      'updatedAt': FieldValue.serverTimestamp(),
    };

    if (message.isUser) {
      updates['title'] = message.text.length > 45
          ? '${message.text.substring(0, 45)}...'
          : message.text;
    }

    batch.update(conversation, updates);

    await batch.commit();
  }

  // Watch conversation history.
  Stream<List<Conversation>> watchConversations() {
    return _conversations
        .orderBy('updatedAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map(Conversation.fromFirestore)
          .toList();
    });
  }

  // Load messages from an existing conversation.
  Future<List<ChatMessage>> loadMessages(
    String conversationId,
  ) async {
    final snapshot = await _conversations
        .doc(conversationId)
        .collection('messages')
        .orderBy('timestamp')
        .get();

    return snapshot.docs.map((document) {
      return ChatMessage.fromFirestore(document);
    }).toList();
  }

  // Delete a conversation and all its messages.
  Future<void> deleteConversation(String conversationId) async {
    final conversation = _conversations.doc(conversationId);
    final messages = conversation.collection('messages');

    while (true) {
      final snapshot = await messages.limit(400).get();

      if (snapshot.docs.isEmpty) break;

      final batch = _firestore.batch();

      for (final document in snapshot.docs) {
        batch.delete(document.reference);
      }

      await batch.commit();
    }

    await conversation.delete();
  }
}