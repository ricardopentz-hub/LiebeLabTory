import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_storage/firebase_storage.dart';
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
    if (DefaultFirebaseOptions.useEmulators) {
      final host = DefaultFirebaseOptions.emulatorHost;
      await FirebaseAuth.instance.useAuthEmulator(host, 9099);
      FirebaseFirestore.instance.useFirestoreEmulator(host, 8080);
      FirebaseStorage.instance.useStorageEmulator(host, 9199);
    }
    runApp(const SocialVideoApp());
  } on FirebaseException catch (error) {
    runApp(SocialVideoApp(
      startupMessage: 'Firebase could not start: ${error.message ?? error.code}',
    ));
  }
}
