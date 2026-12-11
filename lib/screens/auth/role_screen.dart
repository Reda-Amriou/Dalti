import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../cubits/lines_cubit.dart';
import '../../cubits/auth_cubit.dart';
import '../../l10n/l10n.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../widgets/common.dart';

/// Role selection: Client/Citizen or Establishment manager.
class RoleScreen extends StatelessWidget {
  const RoleScreen({super.key});

  void _pickEstablishment(BuildContext context) {
    final l = context.l10n;
    final lines = context.read<LinesCubit>().state;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.7,
        maxChildSize: 0.92,
        builder: (ctx, scroll) => ListView(
          controller: scroll,
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Text(l.chooseEstablishment,
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w800)),
            ),
            for (final e in lines.establishments)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: AppCard(
                  shadow: false,
                  onTap: () {
                    Navigator.pop(ctx);
                    context.read<AuthCubit>().chooseRole(UserRole.provider, estId: e.id);
                  },
                  child: Row(
                    children: [
                      IconBox(categoryIcon(e.category), size: 40),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(e.name,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700)),
                            const SizedBox(height: 3),
                            Text(e.address,
                                style: TextStyle(
                                    fontSize: 12, color: AppColors.muted)),
                          ],
                        ),
                      ),
                      Icon(Icons.chevron_right_rounded,
                          color: AppColors.muted),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // rebuild when light/dark mode changes
    final l = context.l10n;
    final auth = context.watch<AuthCubit>().state;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const DaltiLogo(),
              const SizedBox(height: 36),
              Eyebrow('${l.hello}, ${auth.firstName}'),
              const SizedBox(height: 6),
              Text(l.roleTitle,
                  style: const TextStyle(
                      fontSize: 26,
                      letterSpacing: -0.8,
                      fontWeight: FontWeight.w800)),
              const SizedBox(height: 26),
              _RoleCard(
                icon: Icons.person_outline_rounded,
                title: l.roleClient,
                subtitle: l.roleClientDesc,
                tone: Tone.accent,
                onTap: () => context.read<AuthCubit>().chooseRole(UserRole.client),
              ),
              const SizedBox(height: 12),
              _RoleCard(
                icon: Icons.apartment_rounded,
                title: l.roleProvider,
                subtitle: l.roleProviderDesc,
                tone: Tone.warning,
                onTap: () => _pickEstablishment(context),
              ),
              const Spacer(),
              InfoNote(l.roleNote, icon: Icons.swap_horiz_rounded),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Tone tone;
  final VoidCallback onTap;
  const _RoleCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.tone,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // rebuild when light/dark mode changes
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(18),
      child: Row(
        children: [
          IconBox(icon,
              size: 52, color: toneColor(tone), background: toneSoft(tone)),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text(subtitle,
                    style: TextStyle(
                        color: AppColors.muted, fontSize: 13, height: 1.4)),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: AppColors.muted),
        ],
      ),
    );
  }
}
