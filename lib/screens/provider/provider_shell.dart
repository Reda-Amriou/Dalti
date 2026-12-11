import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../cubits/lines_cubit.dart';
import '../../cubits/auth_cubit.dart';
import '../../l10n/l10n.dart';
import '../../core/theme.dart';
import 'dashboard_screen.dart';
import 'provider_settings_screen.dart';
import 'scan_checkin_screen.dart';
import 'stats_screen.dart';

/// Establishment manager app: File · Scanner · Stats · Réglages.
class ProviderShell extends StatefulWidget {
  const ProviderShell({super.key});

  @override
  State<ProviderShell> createState() => _ProviderShellState();
}

class _ProviderShellState extends State<ProviderShell> {
  int _index = 0;
  String? _serviceId;

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // rebuild when light/dark mode changes
    final l = context.l10n;
    final lines = context.watch<LinesCubit>().state;
    final auth = context.watch<AuthCubit>().state;
    final est = lines.est(auth.managedEstId);
    // Selected counter/service (reset if the managed establishment changed).
    if (_serviceId == null || !est.services.any((x) => x.id == _serviceId)) {
      _serviceId = est.services.first.id;
    }
    final waiting = lines.totalWaiting(est.id);
    final pages = [
      DashboardScreen(
        serviceId: _serviceId!,
        onServiceChanged: (id) => setState(() => _serviceId = id),
      ),
      const ScanCheckinScreen(),
      const StatsScreen(),
      const ProviderSettingsScreen(),
    ];
    return Scaffold(
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
            border: Border(top: BorderSide(color: AppColors.line))),
        child: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: (i) => setState(() => _index = i),
          backgroundColor: AppColors.surface,
          indicatorColor: AppColors.accentSoft,
          height: 70,
          destinations: [
            NavigationDestination(
                icon: Badge(
                  isLabelVisible: waiting > 0,
                  label: Text('$waiting'),
                  child: const Icon(Icons.format_list_numbered_rounded),
                ),
                label: l.navDashboard),
            NavigationDestination(
                icon: const Icon(Icons.qr_code_scanner_rounded),
                label: l.navScan),
            NavigationDestination(
                icon: const Icon(Icons.insights_rounded),
                label: l.navStats),
            NavigationDestination(
                icon: const Icon(Icons.settings_outlined),
                label: l.settings),
          ],
        ),
      ),
    );
  }
}
