import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../cubits/lines_cubit.dart';
import '../../cubits/auth_cubit.dart';
import '../../cubits/settings_cubit.dart';
import '../../l10n/l10n.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import '../auth/welcome_screen.dart';
import '../client/scan_join_screen.dart';

/// Provider settings: establishment QR poster, language, role, logout.
class ProviderSettingsScreen extends StatelessWidget {
  const ProviderSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // rebuild when light/dark mode changes
    final l = context.l10n;
    final lines = context.watch<LinesCubit>().state;
    final auth = context.watch<AuthCubit>().state;
    final settings = context.watch<SettingsCubit>().state;
    final est = lines.est(auth.managedEstId);
    final code = ScanJoinScreen.codeOf(est.id);
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 28),
        children: [
          PageHeader(eyebrow: est.name, title: l.settings),
          // QR poster to display at the entrance so clients join remotely.
          AppCard(
            shadow: false,
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                QrImageView(
                    data: code,
                    version: QrVersions.auto,
                    size: 110,
                    backgroundColor: Colors.white),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Eyebrow(l.entranceQr),
                      const SizedBox(height: 6),
                      Text(code,
                          textDirection: TextDirection.ltr,
                          style: const TextStyle(
                              fontSize: 18, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 6),
                      Text(l.entranceQrDesc,
                          style: TextStyle(
                              fontSize: 12,
                              height: 1.4,
                              color: AppColors.muted)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          Eyebrow(l.preferencesLocal),
          const SizedBox(height: 10),
          GroupedList(children: [
            SettingsRow(
              icon: Icons.contrast_rounded,
              title: l.appearance,
              subtitle: themeModeLabel(l, settings.themeMode),
              trailing: const ThemeModeSelector(),
            ),
            SettingsRow(
              icon: Icons.language_rounded,
              title: l.language,
              trailing: const LanguageToggle(),
            ),
            SettingsRow(
              icon: Icons.play_circle_outline_rounded,
              title: l.demoMode,
              subtitle: l.demoDescProvider,
              trailing: Switch(
                value: settings.demoMode,
                activeTrackColor: AppColors.accent,
                onChanged: context.read<SettingsCubit>().setDemoMode,
              ),
            ),
            const ConnectionRow(),
            SettingsRow(
              icon: Icons.swap_horiz_rounded,
              title: l.switchRole,
              subtitle: l.switchRoleDesc,
              onTap: context.read<AuthCubit>().switchRole,
            ),
            SettingsRow(
              icon: Icons.info_outline_rounded,
              title: l.about,
              subtitle: l.aboutText,
            ),
          ]),
          const SizedBox(height: 20),
          TextButton.icon(
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            onPressed: context.read<AuthCubit>().logout,
            icon: const Icon(Icons.logout_rounded),
            label: Text(l.logout),
          ),
        ],
      ),
    );
  }
}
