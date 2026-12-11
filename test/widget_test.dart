import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:dalti/app.dart';
import 'package:dalti/core/prefs.dart';
import 'package:dalti/cubits/auth_cubit.dart';
import 'package:dalti/cubits/lines_cubit.dart';
import 'package:dalti/cubits/notifications_cubit.dart';
import 'package:dalti/cubits/settings_cubit.dart';
import 'package:dalti/data/models.dart';
import 'package:dalti/screens/auth/login_screen.dart';

// These tests run the Cubits in offline mode (no Supabase, no SQLite), on the
// built-in dummy data. The same rules are enforced server-side by the SQL
// functions in supabase/migrations.

class Harness {
  final settings = SettingsCubit();
  late final auth = AuthCubit();
  final notifications = NotificationsCubit();
  late final LinesCubit lines = LinesCubit(
    auth: auth,
    settings: settings,
    notifications: notifications,
  )..stopSimulation();

  Future<void> signInAsClient() async {
    await auth.login('Amine Meziane', '+213 555 12 34 56');
    await auth.chooseRole(UserRole.client);
  }

  Future<void> dispose() async {
    await lines.close();
    await auth.close();
    await settings.close();
    await notifications.close();
  }
}

void main() {
  group('LinesCubit (offline mode)', () {
    late Harness h;
    setUp(() async {
      h = Harness();
      h.settings.setDemoMode(false);
      await h.signInAsClient();
    });
    tearDown(() => h.dispose());

    test('booking a ticket adds the client at the end of the line', () async {
      final before = h.lines.state.queue('e1', 'ccp').waitingCount;
      final tk = await h.lines.bookTicket('e1', 'ccp');
      final s = h.lines.state;
      expect(s.queue('e1', 'ccp').waitingCount, before + 1);
      expect(s.peopleAhead(tk), before);
      expect(tk.code.startsWith('A-'), isTrue);
      expect(s.activeTickets, contains(tk));
    });

    test('every change emits a new state', () async {
      final states = <LinesState>[];
      final sub = h.lines.stream.listen(states.add);
      await h.lines.bookTicket('e1', 'ccp');
      await Future<void>.delayed(Duration.zero);
      expect(states, isNotEmpty);
      await sub.cancel();
    });

    test('only one active ticket per establishment', () async {
      await h.lines.bookTicket('e1', 'ccp');
      expect(
        () => h.lines.bookTicket('e1', 'colis'),
        throwsA(isA<DaltiFailure>().having((f) => f.code, 'code', 'duplicate')),
      );
    });

    test('call next moves the line until the client is called, then served',
        () async {
      final tk = await h.lines.bookTicket('e1', 'ccp');
      var guard = 0;
      while (tk.status == TicketStatus.waiting && guard++ < 100) {
        await h.lines.callNext('e1', 'ccp');
      }
      expect(tk.status, TicketStatus.called);
      await h.lines.callNext('e1', 'ccp');
      expect(tk.status, TicketStatus.served);
      expect(h.lines.state.history, contains(tk));
    });

    test('priority client is called before earlier normal clients', () async {
      final q = h.lines.state.queue('e1', 'versement');
      final priorityAhead = q.entries
          .where((e) => e.isPriority && e.status == EntryStatus.waiting)
          .length;
      final normalAhead = q.waitingCount - priorityAhead;
      final tk =
          await h.lines.bookTicket('e1', 'versement', priority: true);
      for (var i = 0; i <= priorityAhead; i++) {
        await h.lines.callNext('e1', 'versement');
      }
      expect(tk.status, TicketStatus.called);
      expect(normalAhead, greaterThan(0)); // normal clients were skipped over
    });

    test('paused line refuses new tickets', () async {
      await h.lines.setQueueStatus('e3', 'generale', QueueStatus.paused);
      expect(
        () => h.lines.bookTicket('e3', 'generale'),
        throwsA(isA<DaltiFailure>().having((f) => f.code, 'code', 'paused')),
      );
    });

    test('QR check-in validates codes of the establishment only', () async {
      final tk = await h.lines.bookTicket('e1', 'ccp');
      expect(await h.lines.checkIn('e1', tk.qrPayload), 'valid');
      expect(await h.lines.checkIn('e1', tk.code), 'already');
      expect(await h.lines.checkIn('e1', 'Z-999'), 'invalid');
      expect(tk.checkedIn, isTrue);
    });

    test('alerts: "soon" then "called", once each', () async {
      final tk = await h.lines.bookTicket('e1', 'ccp');
      var guard = 0;
      while (tk.status == TicketStatus.waiting && guard++ < 100) {
        await h.lines.callNext('e1', 'ccp');
      }
      await Future<void>.delayed(Duration.zero);
      final kinds = h.notifications.state.items
          .where((n) => n.ticketId == tk.id)
          .map((n) => n.kind)
          .toList();
      expect(kinds.where((k) => k == NotifKind.soon).length, 1);
      expect(kinds.where((k) => k == NotifKind.called).length, 1);
      expect(h.notifications.state.unreadCount, greaterThan(0));
    });

    test('logout clears the user tickets and alerts', () async {
      await h.lines.bookTicket('e1', 'ccp');
      await h.auth.logout();
      await Future<void>.delayed(Duration.zero);
      expect(h.lines.state.tickets, isEmpty);
      expect(h.notifications.state.items, isEmpty);
    });
  });

  group('NotificationsCubit', () {
    test('ignores the same alert twice (in-app + FCM push)', () async {
      final c = NotificationsCubit();
      final n = AppNotification(
          kind: NotifKind.called, at: DateTime.now(), ticketId: 't1');
      await c.add(n);
      await c.add(AppNotification(
          kind: NotifKind.called, at: DateTime.now(), ticketId: 't1'));
      expect(c.state.items.length, 1);
      await c.markAllRead();
      expect(c.state.unreadCount, 0);
      await c.close();
    });
  });

  group('Local preferences (shared_preferences)', () {
    test('settings and session are restored after a restart', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await LocalPrefs.load();
      SettingsCubit(prefs: prefs)
        ..setThemeMode(ThemeMode.dark)
        ..setLang('ar')
        ..setAlertThreshold(5)
        ..setSmsFallback(false);
      final auth = AuthCubit(prefs: prefs);
      await auth.login('Sarah Kaci', '+213 661 23 45 67');
      await auth.chooseRole(UserRole.client);

      // "Restart" the app with the same storage.
      final prefs2 = await LocalPrefs.load();
      final s2 = SettingsCubit(prefs: prefs2).state;
      final a2 = AuthCubit(prefs: prefs2).state;
      expect(s2.themeMode, ThemeMode.dark);
      expect(s2.lang, 'ar');
      expect(s2.isRtl, isTrue);
      expect(s2.alertThreshold, 5);
      expect(s2.smsFallback, isFalse);
      expect(a2.loggedIn, isTrue);
      expect(a2.userName, 'Sarah Kaci');
      expect(a2.role, UserRole.client);

      await auth.logout();
      final prefs3 = await LocalPrefs.load();
      expect(AuthCubit(prefs: prefs3).state.loggedIn, isFalse);
      expect(SettingsCubit(prefs: prefs3).state.themeMode, ThemeMode.dark);
    });
  });

  test('Algerian mobile number validation', () {
    expect(LoginScreen.isValidAlgerianMobile('0555 12 34 56'), isTrue);
    expect(LoginScreen.isValidAlgerianMobile('661234567'), isTrue);
    expect(LoginScreen.isValidAlgerianMobile('0212345678'), isFalse);
    expect(LoginScreen.isValidAlgerianMobile('12345'), isFalse);
  });

  testWidgets('welcome screen shows and opens sign-up', (tester) async {
    final h = Harness();
    await tester.pumpWidget(DaltiApp(
      settings: h.settings,
      auth: h.auth,
      notifications: h.notifications,
      lines: h.lines,
    ));
    await tester.pumpAndSettle();
    expect(find.text('dalti'), findsOneWidget);
    await tester.tap(find.text('Créer un compte').first);
    await tester.pumpAndSettle();
    expect(find.byType(TextFormField), findsNWidgets(2));
  });
}
