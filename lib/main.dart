import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'app.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (!DefaultFirebaseOptions.isConfigured) {
    runApp(const SocialVideoApp(
      startupMessage:
          'Add your Firebase web settings to firebase.config.json and restart.',
    ));
    return;
  }

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    runApp(const SocialVideoApp());
  } on FirebaseException catch (error) {
    runApp(SocialVideoApp(
      startupMessage: 'Firebase could not start: ${error.message ?? error.code}',
    ));
  }
}
