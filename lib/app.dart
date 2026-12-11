import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'core/push_service.dart';
import 'core/theme.dart';
import 'cubits/auth_cubit.dart';
import 'cubits/lines_cubit.dart';
import 'cubits/notifications_cubit.dart';
import 'cubits/settings_cubit.dart';
import 'data/models.dart';
import 'l10n/app_localizations.dart';
import 'screens/auth/role_screen.dart';
import 'screens/auth/welcome_screen.dart';
import 'screens/client/client_shell.dart';
import 'screens/provider/provider_shell.dart';
import 'widgets/alerts.dart';

final GlobalKey<ScaffoldMessengerState> messengerKey =
    GlobalKey<ScaffoldMessengerState>();

class DaltiApp extends StatelessWidget {
  final SettingsCubit settings;
  final AuthCubit auth;
  final NotificationsCubit notifications;
  final LinesCubit lines;
  final PushService? push;

  const DaltiApp({
    super.key,
    required this.settings,
    required this.auth,
    required this.notifications,
    required this.lines,
    this.push,
  });

  @override
  Widget build(BuildContext context) {
    return RepositoryProvider<PushService>.value(
      value: push ?? PushService(),
      child: MultiBlocProvider(
      providers: [
        BlocProvider.value(value: settings),
        BlocProvider.value(value: auth),
        BlocProvider.value(value: notifications),
        BlocProvider.value(value: lines),
      ],
      child: BlocBuilder<SettingsCubit, SettingsState>(
        builder: (context, s) {
          // "Automatique" follows the phone's light/dark setting.
          final systemDark =
              MediaQuery.platformBrightnessOf(context) == Brightness.dark;
          AppColors.dark = switch (s.themeMode) {
            ThemeMode.dark => true,
            ThemeMode.light => false,
            ThemeMode.system => systemDark,
          };
          return MaterialApp(
            title: 'Dalti',
            debugShowCheckedModeBanner: false,
            scaffoldMessengerKey: messengerKey,
            theme: buildTheme(),
            locale: s.locale,
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            builder: (context, child) => AlertBanner(child: child!),
            home: const RootGate(),
          );
        },
      ),
    ),
    );
  }
}

/// Picks the first screen from the session: welcome → role → client/provider.
class RootGate extends StatelessWidget {
  const RootGate({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthCubit>().state;
    if (!auth.loggedIn) return const WelcomeScreen();
    switch (auth.role) {
      case null:
        return const RoleScreen();
      case UserRole.client:
        return const ClientShell();
      case UserRole.provider:
        return const ProviderShell();
    }
  }
}

/// Shows each new alert as a banner (stand-in for a heads-up notification
/// while the app is open). Listens to [NotificationsCubit].
class AlertBanner extends StatelessWidget {
  final Widget child;
  const AlertBanner({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return BlocListener<NotificationsCubit, NotificationsState>(
      listenWhen: (a, b) => b.latest != null && a.latest != b.latest,
      listener: (context, state) {
        final n = state.latest!;
        if (context.read<AuthCubit>().state.role != UserRole.client) return;
        final l = AppLocalizations.of(context);
        final urgent = n.kind == NotifKind.soon || n.kind == NotifKind.called;
        final sms = urgent && context.read<SettingsCubit>().state.smsFallback
            ? '  ·  ${l.smsSent}'
            : '';
        messengerKey.currentState
          ?..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor:
                urgent ? const Color(0xFF367BF5) : const Color(0xFF142B45),
            duration: const Duration(seconds: 4),
            content: Text(
              '🔔 ${notifTitle(l, n)}\n${notifBody(l, n)}$sms',
              style: const TextStyle(color: Colors.white),
            ),
          ));
      },
      child: child,
    );
  }
}
