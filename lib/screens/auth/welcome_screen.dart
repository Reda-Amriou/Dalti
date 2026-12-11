import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../cubits/settings_cubit.dart';
import '../../l10n/l10n.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import 'login_screen.dart';

/// First screen (matches the "welcome" frame of the Figma design).
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // rebuild when light/dark mode changes
    final l = context.l10n;
    void openAuth(bool register) => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => LoginScreen(register: register)));

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
          child: Column(
            children: [
              Row(
                children: [
                  const DaltiLogo(size: 42),
                  const Spacer(),
                  const LanguageToggle(),
                ],
              ),
              const SizedBox(height: 18),
              const _WelcomeVisual(),
              const SizedBox(height: 8),
              Eyebrow(l.welcomeEyebrow),
              const SizedBox(height: 8),
              Text(l.welcomeTitle,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 28,
                      height: 1.15,
                      letterSpacing: -1,
                      fontWeight: FontWeight.w800,
                      color: AppColors.text)),
              const SizedBox(height: 10),
              Text(l.welcomeBody,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 14, height: 1.6, color: AppColors.muted)),
              const SizedBox(height: 28),
              PrimaryButton(
                  label: l.createAccount, onPressed: () => openAuth(true)),
              const SizedBox(height: 10),
              SecondaryButton(
                  label: l.signIn,
                  foreground: AppColors.brand,
                  onPressed: () => openAuth(false)),
              const SizedBox(height: 16),
              Text(l.legal,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 11, height: 1.5, color: AppColors.muted)),
            ],
          ),
        ),
      ),
    );
  }
}

/// FR / ع / EN switch.
class LanguageToggle extends StatelessWidget {
  const LanguageToggle({super.key});

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // rebuild when light/dark mode changes
    final settings = context.watch<SettingsCubit>().state;
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.sm),
          border: Border.all(color: AppColors.line),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final opt in const [('fr', 'FR'), ('ar', 'ع'), ('en', 'EN')])
              GestureDetector(
                onTap: () => context.read<SettingsCubit>().setLang(opt.$1),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                  decoration: BoxDecoration(
                    color: settings.lang == opt.$1
                        ? AppColors.accentSoft
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(opt.$2,
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: settings.lang == opt.$1
                              ? AppColors.text
                              : AppColors.muted)),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _WelcomeVisual extends StatelessWidget {
  const _WelcomeVisual();

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // rebuild when light/dark mode changes
    final l = context.l10n;
    return SizedBox(
      height: 245,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 210,
            height: 210,
            decoration: BoxDecoration(
                color: AppColors.accentSoft, shape: BoxShape.circle),
          ),
          // Back ticket
          Transform.translate(
            offset: const Offset(28, -12),
            child: Transform.rotate(
              angle: 0.14,
              child: Opacity(
                opacity: 0.5,
                child: _miniTicket(null, 'A-046', null, 145),
              ),
            ),
          ),
          // Front ticket
          Transform.rotate(
            angle: -0.035,
            child: _miniTicket(
                l.yourTicket, 'A-047', l.twoBeforeYou, null),
          ),
          Positioned(
            right: 20,
            bottom: 22,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadius.sm),
                border: Border.all(color: AppColors.line),
                boxShadow: shadowMd,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.notifications_none_rounded,
                      size: 16, color: AppColors.accent),
                  const SizedBox(width: 6),
                  Text(l.turnApproaching,
                      style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.accent)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _miniTicket(String? label, String code, String? caption, double? h) {
    return Container(
      width: 205,
      height: h,
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.accent.withValues(alpha: 0.25)),
        boxShadow: shadowMd,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (label != null) Eyebrow(label),
          if (label == null) Eyebrow(code),
          if (label != null) ...[
            const SizedBox(height: 8),
            Text(code,
                style: TextStyle(
                    fontSize: 38,
                    letterSpacing: -2,
                    fontWeight: FontWeight.w800,
                    color: AppColors.text)),
            const SizedBox(height: 4),
            Text(caption ?? '',
                style: TextStyle(fontSize: 11, color: AppColors.muted)),
            const SizedBox(height: 18),
            const ProgressBar(value: 0.72, height: 5),
          ],
        ],
      ),
    );
  }
}
