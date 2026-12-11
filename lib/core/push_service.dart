import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import '../data/models.dart';
import 'firebase_options.dart';

/// Messages received while the app is in the background or closed.
/// Android shows them in the notification tray by itself; nothing else to do.
@pragma('vm:entry-point')
Future<void> firebaseBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.android);
}

/// Firebase Cloud Messaging (FCM).
///
/// 1. asks the notification permission (Android 13+),
/// 2. gets this phone's FCM token, which the app saves in Supabase
///    (`device_tokens`) through `register_device_token`,
/// 3. converts messages received while the app is open into in-app alerts.
///
/// The messages themselves are sent by the Supabase Edge Function
/// `send-turn-alerts`, triggered by the database each time a line moves.
class PushService {
  String? token;
  bool available = false;

  final _messages = StreamController<AppNotification>.broadcast();
  final _tokens = StreamController<String>.broadcast();

  /// Alerts received while the app is open (foreground) or tapped.
  Stream<AppNotification> get messages => _messages.stream;

  /// New FCM token (first launch or refresh) to save on the server.
  Stream<String> get tokens => _tokens.stream;

  Future<void> init() async {
    if (!DefaultFirebaseOptions.configured || kIsWeb) return;
    try {
      await Firebase.initializeApp(options: DefaultFirebaseOptions.android);
      FirebaseMessaging.onBackgroundMessage(firebaseBackgroundHandler);
      final fcm = FirebaseMessaging.instance;
      await fcm.requestPermission(alert: true, badge: true, sound: true);
      token = await fcm.getToken();
      available = true;
      if (token != null) _tokens.add(token!);
      fcm.onTokenRefresh.listen((t) {
        token = t;
        _tokens.add(t);
      });
      FirebaseMessaging.onMessage.listen((m) => _messages.add(_toAlert(m)));
      FirebaseMessaging.onMessageOpenedApp
          .listen((m) => _messages.add(_toAlert(m)));
    } catch (e) {
      debugPrint('FCM unavailable: $e');
      available = false;
    }
  }

  AppNotification _toAlert(RemoteMessage m) {
    final data = m.data;
    // "soon"/"called" pushes become the same alerts as the in-app ones
    // (texts in the current language, and no duplicate if both arrive).
    return AppNotification(
      kind: NotifKind.values.asNameMap()[data['kind']] ?? NotifKind.push,
      at: m.sentTime ?? DateTime.now(),
      ticketId: data['ticket_id'] as String?,
      ticketCode: data['code'] as String?,
      place: data['place'] as String?,
      ahead: int.tryParse('${data['ahead'] ?? ''}'),
      title: m.notification?.title ?? 'Dalti',
      body: m.notification?.body ?? '',
    );
  }

  Future<void> dispose() async {
    await _messages.close();
    await _tokens.close();
  }
}
