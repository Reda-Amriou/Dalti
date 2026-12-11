import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../cubits/lines_cubit.dart';
import '../../cubits/notifications_cubit.dart';
import '../../l10n/l10n.dart';
import '../../core/theme.dart';
import 'home_screen.dart';
import 'notifications_screen.dart';
import 'profile_screen.dart';
import 'tickets_screen.dart';

/// Client app: Accueil · Mon ticket · Alertes · Profil (as in the Figma design).
class ClientShell extends StatefulWidget {
  const ClientShell({super.key});

  @override
  State<ClientShell> createState() => _ClientShellState();
}

class _ClientShellState extends State<ClientShell> {
  int _index = 0;

  void goTo(int i) {
    setState(() => _index = i);
    if (i == 2) context.read<NotificationsCubit>().markAllRead();
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // rebuild when light/dark mode changes
    final l = context.l10n;
    final lines = context.watch<LinesCubit>().state;
    final notif = context.watch<NotificationsCubit>().state;
    final active = lines.activeTickets.length + lines.appointments.length;
    final pages = [
      HomeScreen(onOpenTickets: () => goTo(1)),
      TicketsScreen(onExplore: () => goTo(0)),
      const NotificationsScreen(),
      const ProfileScreen(),
    ];
    return Scaffold(
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.line)),
        ),
        child: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: goTo,
          backgroundColor: AppColors.surface,
          indicatorColor: AppColors.accentSoft,
          height: 70,
          destinations: [
            NavigationDestination(
                icon: const Icon(Icons.home_outlined),
                selectedIcon:
                    Icon(Icons.home_rounded, color: AppColors.accent),
                label: l.navHome),
            NavigationDestination(
                icon: Badge(
                  isLabelVisible: active > 0,
                  label: Text('$active'),
                  child: const Icon(Icons.confirmation_number_outlined),
                ),
                selectedIcon: Icon(Icons.confirmation_number_rounded,
                    color: AppColors.accent),
                label: l.navTickets),
            NavigationDestination(
                icon: Badge(
                  isLabelVisible: notif.unreadCount > 0,
                  smallSize: 7,
                  child: const Icon(Icons.notifications_none_rounded),
                ),
                selectedIcon: Icon(Icons.notifications_rounded,
                    color: AppColors.accent),
                label: l.navAlerts),
            NavigationDestination(
                icon: const Icon(Icons.person_outline_rounded),
                selectedIcon:
                    Icon(Icons.person_rounded, color: AppColors.accent),
                label: l.navProfile),
          ],
        ),
      ),
    );
  }
}
