import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  static const String _vapidKey = 'BKrXqB9wjJGFrNraKs5tOoePPZq3bnwVbX7UDdiI1f-1EZqdjITgNuG0ulKlo2NxFiym4QgKE8TgGdBPfglppz8';

  StreamSubscription<String>? _registrationSubscription;
  StreamSubscription<RemoteMessage>? _messageSubscription;

  Future<void> initializeForCurrentUser() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      debugPrint('No logged-in user for notifications.');
      return;
    }

    try {
      final messaging = FirebaseMessaging.instance;

      final settings = await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      if (settings.authorizationStatus == AuthorizationStatus.denied) {
        debugPrint('Notification permission denied.');
        return;
      }

      await _registrationSubscription?.cancel();

      // Listen before registering, so the FID is not missed.
      _registrationSubscription = messaging.onRegistered.listen(
        (installationId) async {
          final currentUser = FirebaseAuth.instance.currentUser;

          if (currentUser?.uid == user.uid) {
            await _saveInstallationId(user.uid, installationId);
          }
        },
        onError: (error) {
          debugPrint('FCM registration error: $error');
        },
      );

      await _messageSubscription?.cancel();

      _messageSubscription = FirebaseMessaging.onMessage.listen(
        (RemoteMessage message) {
          debugPrint(
            'Notification received: ${message.notification?.title}',
          );
        },
      );

      if (kIsWeb) {
        await messaging.register(vapidKey: _vapidKey);
      } else {
        await messaging.register();
      }

      debugPrint('Firebase Messaging registration requested.');
    } catch (e) {
      debugPrint('Notification initialization error: $e');
    }
  }

  Future<void> _saveInstallationId(
    String uid,
    String installationId,
  ) async {
    await FirebaseFirestore.instance.collection('users').doc(uid).set({
      'fcmInstallationIds': FieldValue.arrayUnion([installationId]),
      'fcmInstallationUpdatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    debugPrint('FCM Installation ID saved.');
  }

  Future<void> dispose() async {
    await _registrationSubscription?.cancel();
    await _messageSubscription?.cancel();
  }
}
