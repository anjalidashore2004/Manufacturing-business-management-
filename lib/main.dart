import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart';

import 'app/app.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  final prefs = await SharedPreferences.getInstance();
  final rememberMe = prefs.getBool('rememberMe') ?? true;

  if (kIsWeb) {
    await FirebaseAuth.instance.setPersistence(rememberMe ? Persistence.LOCAL : Persistence.SESSION);
  } else if (!rememberMe) {
    await FirebaseAuth.instance.signOut();
  }

  runApp(const OsswalApp());
}
