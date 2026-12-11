import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'core/config.dart';
import 'core/prefs.dart';
import 'core/push_service.dart';
import 'cubits/auth_cubit.dart';
import 'cubits/lines_cubit.dart';
import 'cubits/notifications_cubit.dart';
import 'cubits/settings_cubit.dart';
import 'data/local_db.dart';
import 'data/remote.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 1. Local preferences (theme, language, alerts, session) — shared_preferences
  final prefs = await LocalPrefs.load();

  // 2. Local database (alerts history + offline cache) — sqflite
  LocalDb? db;
  try {
    db = await LocalDb.open();
  } catch (e) {
    debugPrint('SQLite unavailable: $e');
  }

  // 3. Backend — Supabase (database, SQL functions, realtime)
  DaltiRemote? remote;
  if (SupabaseConfig.enabled) {
    try {
      await Supabase.initialize(
        url: SupabaseConfig.url,
        anonKey: SupabaseConfig.publishableKey,
      );
      remote = DaltiRemote(Supabase.instance.client);
    } catch (e) {
      debugPrint('Supabase unavailable: $e');
    }
  }

  // 4. Push notifications — Firebase Cloud Messaging
  final push = PushService();
  await push.init();

  // 5. State management — Cubits
  final settings = SettingsCubit(prefs: prefs);
  final auth = AuthCubit(prefs: prefs, remote: remote);
  final notifications = NotificationsCubit(db: db);
  await notifications.load();
  final lines = LinesCubit(
    remote: remote,
    db: db,
    auth: auth,
    settings: settings,
    notifications: notifications,
  );

  _connectPush(push, remote, auth, settings, notifications);

  runApp(DaltiApp(
    settings: settings,
    auth: auth,
    notifications: notifications,
    lines: lines,
    push: push,
  ));

  lines.start(); // SQLite cache first, then live data from Supabase
}

/// Saves this phone's FCM token on the server for the signed-in user (in
/// their language), removes it on logout, and turns received pushes into
/// in-app alerts.
void _connectPush(PushService push, DaltiRemote? remote, AuthCubit auth,
    SettingsCubit settings, NotificationsCubit notifications) {
  String? registered;

  Future<void> sync() async {
    final token = push.token;
    if (remote == null || token == null) return;
    final profileId = auth.state.profileId;
    try {
      if (!auth.state.loggedIn || profileId == null) {
        if (registered != null) {
          await remote.unregisterDeviceToken(token);
          registered = null;
        }
        return;
      }
      final key = '$profileId|$token|${settings.state.lang}';
      if (key == registered) return;
      await remote.registerDeviceToken(
          profileId, token, settings.state.lang, 'android');
      registered = key;
    } on RemoteError {
      // retried at the next change
    }
  }

  push.tokens.listen((_) => sync());
  auth.stream.listen((_) => sync());
  settings.stream.listen((_) => sync());
  push.messages.listen(notifications.add);
  sync();
}
