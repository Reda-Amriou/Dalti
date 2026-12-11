import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../cubits/auth_cubit.dart';
import '../../cubits/settings_cubit.dart';
import '../../l10n/l10n.dart';
import '../../core/push_service.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import '../auth/welcome_screen.dart';

/// "Profil" tab = settings (matches the Paramètres frame of the design).
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // rebuild when light/dark mode changes
    final l = context.l10n;
    final auth = context.watch<AuthCubit>().state;
    final settings = context.watch<SettingsCubit>().state;
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
        children: [
          PageHeader(eyebrow: l.yourAccount, title: l.settings),
          AppCard(
            shadow: false,
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                InitialsAvatar(auth.displayName, size: 48),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(auth.displayName,
                          style: const TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 3),
                      Text(auth.phone,
                          textDirection: TextDirection.ltr,
                          style: TextStyle(
                              fontSize: 12, color: AppColors.muted)),
                    ],
                  ),
                ),
                StatusPill(l.roleClient, tone: Tone.accent),
              ],
            ),
          ),
          const SizedBox(height: 24),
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
              subtitle: const {
                'fr': 'Français',
                'ar': 'العربية',
                'en': 'English'
              }[settings.lang],
              trailing: const LanguageToggle(),
            ),
            SettingsRow(
              icon: Icons.notifications_active_outlined,
              title: l.alertThreshold,
              subtitle: '${settings.alertThreshold} ${l.personsLeft}',
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: settings.alertThreshold > 1
                        ? () => context.read<SettingsCubit>().setAlertThreshold(settings.alertThreshold - 1)
                        : null,
                    icon: const Icon(Icons.remove_circle_outline_rounded),
                  ),
                  Text('${settings.alertThreshold}',
                      style: const TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w800)),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: settings.alertThreshold < 10
                        ? () => context.read<SettingsCubit>().setAlertThreshold(settings.alertThreshold + 1)
                        : null,
                    icon: const Icon(Icons.add_circle_outline_rounded),
                  ),
                ],
              ),
            ),
            SettingsRow(
              icon: Icons.sms_outlined,
              title: l.smsFallback,
              subtitle: l.smsDesc,
              trailing: Switch(
                value: settings.smsFallback,
                activeTrackColor: AppColors.accent,
                onChanged: context.read<SettingsCubit>().setSmsFallback,
              ),
            ),
            SettingsRow(
              icon: Icons.play_circle_outline_rounded,
              title: l.demoMode,
              subtitle: l.demoDesc,
              trailing: Switch(
                value: settings.demoMode,
                activeTrackColor: AppColors.accent,
                onChanged: context.read<SettingsCubit>().setDemoMode,
              ),
            ),
          ]),
          const SizedBox(height: 24),
          Eyebrow(l.account),
          const SizedBox(height: 10),
          GroupedList(children: [
            const ConnectionRow(),
            SettingsRow(
              icon: context.read<PushService>().available
                  ? Icons.notifications_active_outlined
                  : Icons.notifications_off_outlined,
              iconColor: context.read<PushService>().available
                  ? AppColors.success
                  : AppColors.muted,
              title: context.read<PushService>().available
                  ? l.pushOn
                  : l.pushOff,
              subtitle: 'Firebase Cloud Messaging',
            ),
            SettingsRow(
              icon: Icons.swap_horiz_rounded,
              title: l.switchRole,
              subtitle: l.switchRoleDesc,
              onTap: context.read<AuthCubit>().switchRole,
            ),
            SettingsRow(
              icon: Icons.shield_outlined,
              title: l.privacy,
              subtitle: l.privacyDesc,
              onTap: () {},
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
