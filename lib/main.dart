import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:locker/SplashPage.dart';
import 'firebase_options.dart';
// FirestoreLockerService disabled for web; import removed
import 'services/hive_locker_service.dart';
import 'dart:io';
import 'package:locker/services/network_guard.dart';
import 'services/user_session.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Install global HTTP guard to enforce local-only by default
  HttpOverrides.global = GuardedHttpOverrides();
  // Guard Firebase initialization on web to avoid firebase_auth_web build issues
  if (!kIsWeb) {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  }
  // Initialize local Hive storage for lockers and seed if empty
  await HiveLockerService.initAndSeed(rows: 4, cols: 5);
  // Initialize user session storage
  await UserSession.init();
  // Optionally seed Firestore (mobile only) if you still need cloud sync
  // if (!kIsWeb) {
  //   await FirestoreLockerService().seedLockersIfEmpty(rows: 4, cols: 5);
  // }
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
        title: 'Locker', debugShowCheckedModeBanner: false, home: Splashpage());
  }
}
