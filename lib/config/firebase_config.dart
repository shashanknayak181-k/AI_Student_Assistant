import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

Future<FirebaseApp> initializeFirebase() => Firebase.initializeApp(
      options: kIsWeb
          ? const FirebaseOptions(
              apiKey: "AIzaSyDJgL80iD5WfOLCFbd25oPdgKHXMdr0QTU",
              authDomain: "ai-student-assistant-6a0a1.firebaseapp.com",
              projectId: "ai-student-assistant-6a0a1",
              storageBucket: "ai-student-assistant-6a0a1.firebasestorage.app",
              messagingSenderId: "580857287793",
              appId: "1:580857287793:web:13fd252fed3e97e5b977d0",
            )
          : null,
    );
