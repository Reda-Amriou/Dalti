import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/local_db.dart';
import '../data/models.dart';

class NotificationsState {
  final List<AppNotification> items; // newest first
  final AppNotification? latest; // last alert added (shown as a banner)

  const NotificationsState({this.items = const [], this.latest});

  int get unreadCount => items.where((n) => !n.read).length;
}

/// Alerts history (in-app alerts + FCM pushes), saved in the local SQLite
/// database so it is still there after restarting the app.
class NotificationsCubit extends Cubit<NotificationsState> {
  NotificationsCubit({this.db}) : super(const NotificationsState());

  final LocalDb? db;

  Future<void> load() async {
    if (db == null) return;
    emit(NotificationsState(items: await db!.notifications()));
  }

  Future<void> add(AppNotification n) async {
    // Same alert for the same ticket already received (in-app + push): skip.
    if (n.ticketId != null &&
        n.kind != NotifKind.push &&
        state.items.any((x) => x.ticketId == n.ticketId && x.kind == n.kind)) {
      return;
    }
    var saved = n;
    if (db != null) {
      final id = await db!.insertNotification(n);
      saved = n.copyWith(id: id);
    }
    emit(NotificationsState(items: [saved, ...state.items], latest: saved));
  }

  Future<void> markAllRead() async {
    await db?.markAllRead();
    emit(NotificationsState(
      items: [for (final n in state.items) n.copyWith(read: true)],
      latest: state.latest,
    ));
  }

  Future<void> clear() async {
    await db?.clearNotifications();
    emit(const NotificationsState());
  }
}
