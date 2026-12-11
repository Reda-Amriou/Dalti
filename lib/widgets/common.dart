import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubits/lines_cubit.dart';
import '../cubits/settings_cubit.dart';
import '../l10n/app_localizations.dart';
import '../l10n/l10n.dart';
import '../core/theme.dart';
import '../data/models.dart';

// Reusable widgets mirroring the components of the Dalti Figma design.

/// "D" logo mark + wordmark.
class DaltiLogo extends StatelessWidget {
  final bool compact;
  final double size;
  const DaltiLogo({super.key, this.compact = false, this.size = 36});

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // rebuild when light/dark mode changes
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: size,
            height: size,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.brand,
              borderRadius: BorderRadius.circular(size * 0.3),
            ),
            child: Text('D',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: size * 0.55,
                    fontWeight: FontWeight.w800)),
          ),
          if (!compact) ...[
            const SizedBox(width: 10),
            Text('dalti',
                style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -1,
                    color: AppColors.text)),
          ],
        ],
      ),
    );
  }
}

/// Small uppercase label above titles ("eyebrow" / "overline").
class Eyebrow extends StatelessWidget {
  final String text;
  final Color? color;
  const Eyebrow(this.text, {super.key, this.color});

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // rebuild when light/dark mode changes
    return Text(text.toUpperCase(),
        style: TextStyle(
            color: color ?? AppColors.muted,
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.3));
  }
}

/// Page title with eyebrow, used at the top of every tab.
class PageHeader extends StatelessWidget {
  final String eyebrow;
  final String title;
  final Widget? trailing;
  final bool showBack;
  const PageHeader(
      {super.key,
      required this.eyebrow,
      required this.title,
      this.trailing,
      this.showBack = false});

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // rebuild when light/dark mode changes
    return Padding(
      padding: const EdgeInsets.only(bottom: 22),
      child: Row(
        children: [
          if (showBack) ...[
            const BackSquareButton(),
            const SizedBox(width: 14),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Eyebrow(eyebrow),
                const SizedBox(height: 5),
                Text(title,
                    style: TextStyle(
                        fontSize: 24,
                        height: 1.2,
                        letterSpacing: -0.6,
                        fontWeight: FontWeight.w800,
                        color: AppColors.text)),
              ],
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

/// 38×38 bordered square button (back, close, icons).
class SquareIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final Widget? badge;
  const SquareIconButton(
      {super.key, required this.icon, this.onTap, this.badge});

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // rebuild when light/dark mode changes
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.sm),
        side: BorderSide(color: AppColors.line),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.sm),
        onTap: onTap,
        child: SizedBox(
          width: 40,
          height: 40,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Icon(icon, size: 20, color: AppColors.text),
              if (badge != null) Positioned(top: 7, right: 7, child: badge!),
            ],
          ),
        ),
      ),
    );
  }
}

class BackSquareButton extends StatelessWidget {
  const BackSquareButton({super.key});

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // rebuild when light/dark mode changes
    // Arrow automatically mirrors in RTL (Arabic).
    return SquareIconButton(
      icon: Icons.arrow_back_rounded,
      onTap: () => Navigator.of(context).maybePop(),
    );
  }
}

/// Navy primary button (full width).
class PrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Color? color;
  const PrimaryButton(
      {super.key,
      required this.label,
      this.onPressed,
      this.icon,
      this.color});

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // rebuild when light/dark mode changes
    final style = FilledButton.styleFrom(backgroundColor: color ?? AppColors.brand);
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: icon == null
          ? FilledButton(
              style: style, onPressed: onPressed, child: Text(label))
          : FilledButton.icon(
              style: style,
              onPressed: onPressed,
              icon: Icon(icon, size: 20),
              label: Text(label)),
    );
  }
}

/// White bordered secondary button (full width).
class SecondaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Color? foreground;
  const SecondaryButton(
      {super.key,
      required this.label,
      this.onPressed,
      this.icon,
      this.foreground});

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // rebuild when light/dark mode changes
    final style = foreground == null
        ? null
        : OutlinedButton.styleFrom(
            foregroundColor: foreground,
            side: BorderSide(color: foreground!.withValues(alpha: 0.4)));
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: icon == null
          ? OutlinedButton(
              style: style, onPressed: onPressed, child: Text(label))
          : OutlinedButton.icon(
              style: style,
              onPressed: onPressed,
              icon: Icon(icon, size: 20),
              label: Text(label)),
    );
  }
}

/// White rounded bordered card.
class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? color;
  final bool shadow;
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(15),
    this.onTap,
    this.color,
    this.shadow = true,
  });

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // rebuild when light/dark mode changes
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.md),
        boxShadow: shadow ? shadowSm : null,
      ),
      child: Material(
        color: color ?? AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          side: BorderSide(color: AppColors.line),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

/// Rounded square with an icon on a soft background.
class IconBox extends StatelessWidget {
  final IconData icon;
  final double size;
  final Color? color;
  final Color? background;
  const IconBox(this.icon,
      {super.key,
      this.size = 45,
      this.color,
      this.background});

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // rebuild when light/dark mode changes
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: background ?? AppColors.accentSoft,
        borderRadius: BorderRadius.circular(size * 0.27),
      ),
      child: Icon(icon, color: color ?? AppColors.accent, size: size * 0.5),
    );
  }
}

enum Tone { success, warning, neutral, accent, danger }

Color toneColor(Tone t) {
  switch (t) {
    case Tone.success:
      return AppColors.success;
    case Tone.warning:
      return AppColors.warning;
    case Tone.neutral:
      return AppColors.muted;
    case Tone.accent:
      return AppColors.accent;
    case Tone.danger:
      return AppColors.danger;
  }
}

Color toneSoft(Tone t) {
  switch (t) {
    case Tone.success:
      return AppColors.successSoft;
    case Tone.warning:
      return AppColors.warningSoft;
    case Tone.neutral:
      return AppColors.bg;
    case Tone.accent:
      return AppColors.accentSoft;
    case Tone.danger:
      return AppColors.dangerSoft;
  }
}

/// Status pill with a dot (Ouvert / En attente / …).
class StatusPill extends StatelessWidget {
  final String text;
  final Tone tone;
  final bool onDark;
  const StatusPill(this.text,
      {super.key, this.tone = Tone.success, this.onDark = false});

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // rebuild when light/dark mode changes
    final c = toneColor(tone);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: onDark ? c.withValues(alpha: 0.2) : toneSoft(tone),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                  color: onDark ? Colors.white : c, shape: BoxShape.circle)),
          const SizedBox(width: 6),
          Text(text,
              style: TextStyle(
                  color: onDark ? Colors.white : c,
                  fontSize: 11,
                  fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}

class QueueStatusPill extends StatelessWidget {
  final QueueStatus status;
  const QueueStatusPill(this.status, {super.key});

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // rebuild when light/dark mode changes
    final l = context.l10n;
    switch (status) {
      case QueueStatus.open:
        return StatusPill(l.open, tone: Tone.success);
      case QueueStatus.paused:
        return StatusPill(l.paused, tone: Tone.warning);
      case QueueStatus.closed:
        return StatusPill(l.closed, tone: Tone.neutral);
    }
  }
}

/// Section heading: overline + title + optional action on the end.
class SectionHeading extends StatelessWidget {
  final String? overline;
  final String title;
  final Widget? action;
  const SectionHeading(
      {super.key, this.overline, required this.title, this.action});

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // rebuild when light/dark mode changes
    return Padding(
      padding: const EdgeInsets.only(top: 26, bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (overline != null) ...[
                  Eyebrow(overline!),
                  const SizedBox(height: 4),
                ],
                Text(title,
                    style: TextStyle(
                        fontSize: 18,
                        letterSpacing: -0.3,
                        fontWeight: FontWeight.w800,
                        color: AppColors.text)),
              ],
            ),
          ),
          if (action != null) action!,
        ],
      ),
    );
  }
}

/// Blue information note with an icon.
class InfoNote extends StatelessWidget {
  final String text;
  final IconData icon;
  final Tone tone;
  const InfoNote(this.text,
      {super.key,
      this.icon = Icons.notifications_none_rounded,
      this.tone = Tone.accent});

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // rebuild when light/dark mode changes
    final c = toneColor(tone);
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: toneSoft(tone),
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: c, size: 20),
          const SizedBox(width: 10),
          Expanded(
              child: Text(text,
                  style: TextStyle(color: c, fontSize: 13, height: 1.45))),
        ],
      ),
    );
  }
}

/// Grouped list container with dividers (service list, settings…).
class GroupedList extends StatelessWidget {
  final List<Widget> children;
  const GroupedList({super.key, required this.children});

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // rebuild when light/dark mode changes
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) Divider(height: 1, color: AppColors.line),
            children[i],
          ],
        ],
      ),
    );
  }
}

/// Settings-style row: icon box, title/subtitle, trailing widget.
class SettingsRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final Color? iconColor;
  const SettingsRow({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // rebuild when light/dark mode changes
    return Material(
      color: AppColors.surface,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 62),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                IconBox(icon,
                    size: 34,
                    color: iconColor ?? AppColors.accent,
                    background: (iconColor ?? AppColors.accent).withValues(alpha: 0.1)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          style: const TextStyle(
                              fontSize: 14, fontWeight: FontWeight.w700)),
                      if (subtitle != null) ...[
                        const SizedBox(height: 3),
                        Text(subtitle!,
                            style: TextStyle(
                                fontSize: 12, color: AppColors.muted)),
                      ],
                    ],
                  ),
                ),
                trailing ??
                    (onTap != null
                        ? Icon(Icons.chevron_right_rounded,
                            color: AppColors.muted)
                        : const SizedBox.shrink()),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Small rounded progress bar.
class ProgressBar extends StatelessWidget {
  final double value; // 0..1
  final Color? color;
  final Color? track;
  final double height;
  const ProgressBar(
      {super.key,
      required this.value,
      this.color,
      this.track,
      this.height = 6});

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // rebuild when light/dark mode changes
    return ClipRRect(
      borderRadius: BorderRadius.circular(99),
      child: SizedBox(
        height: height,
        child: LinearProgressIndicator(
          value: value.clamp(0.0, 1.0).toDouble(),
          color: color ?? AppColors.accent,
          backgroundColor: track ?? AppColors.line,
        ),
      ),
    );
  }
}

class Stars extends StatelessWidget {
  final double value;
  final double size;
  const Stars(this.value, {super.key, this.size = 16});

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // rebuild when light/dark mode changes
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (i) {
        final icon = value >= i + 1
            ? Icons.star_rounded
            : (value > i ? Icons.star_half_rounded : Icons.star_outline_rounded);
        return Icon(icon, size: size, color: const Color(0xFFF5A524));
      }),
    );
  }
}

/// Metric card used on the provider dashboard.
class MetricCard extends StatelessWidget {
  final IconData icon;
  final Tone tone;
  final String label;
  final String value;
  final String? caption;
  const MetricCard(
      {super.key,
      required this.icon,
      required this.tone,
      required this.label,
      required this.value,
      this.caption});

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // rebuild when light/dark mode changes
    final c = tone == Tone.neutral ? AppColors.text : toneColor(tone);
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconBox(icon, size: 36, color: c, background: toneSoft(tone)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: 10,
                        letterSpacing: 0.8,
                        fontWeight: FontWeight.w700,
                        color: AppColors.muted)),
                const SizedBox(height: 4),
                Text(value,
                    style: TextStyle(
                        fontSize: 22,
                        letterSpacing: -0.8,
                        fontWeight: FontWeight.w800,
                        color: AppColors.text)),
                if (caption != null)
                  Text(caption!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 10, color: AppColors.muted)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Simple bar chart (no package) showing crowd level per hour (08h → 16h).
class CrowdChart extends StatelessWidget {
  final List<double> values;
  const CrowdChart(this.values, {super.key});

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // rebuild when light/dark mode changes
    final l = context.l10n;
    final nowHour = DateTime.now().hour;
    var minIdx = 0;
    for (var i = 1; i < values.length; i++) {
      if (values[i] < values[minIdx]) minIdx = i;
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 108,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: List.generate(values.length, (i) {
              final hour = 8 + i;
              final isNow = hour == nowHour;
              final color = i == minIdx
                  ? AppColors.success
                  : (values[i] > 0.75
                      ? AppColors.warning
                      : AppColors.accent.withValues(alpha: 0.35));
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Container(
                        height: 76 * values[i] + 6,
                        decoration: BoxDecoration(
                          color: color,
                          borderRadius: BorderRadius.circular(6),
                          border: isNow
                              ? Border.all(color: AppColors.navy, width: 2)
                              : null,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text('${hour}h',
                          style: TextStyle(
                              fontSize: 10,
                              color: isNow ? AppColors.text : AppColors.muted,
                              fontWeight:
                                  isNow ? FontWeight.w800 : FontWeight.w400)),
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            _legend(AppColors.success, l.quiet),
            const SizedBox(width: 14),
            _legend(AppColors.warning, l.busy),
          ],
        ),
      ],
    );
  }

  Widget _legend(Color c, String label) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                  color: c, borderRadius: BorderRadius.circular(3))),
          const SizedBox(width: 5),
          Text(label,
              style: TextStyle(fontSize: 12, color: AppColors.muted)),
        ],
      );
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? action;
  const EmptyState(
      {super.key,
      required this.icon,
      required this.title,
      this.subtitle,
      this.action});

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // rebuild when light/dark mode changes
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconBox(icon, size: 70),
          const SizedBox(height: 18),
          Text(title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          if (subtitle != null) ...[
            const SizedBox(height: 8),
            Text(subtitle!,
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.muted, height: 1.5)),
          ],
          if (action != null) ...[const SizedBox(height: 20), action!],
        ],
      ),
    );
  }
}

/// Initials avatar (e.g. "AM").
class InitialsAvatar extends StatelessWidget {
  final String name;
  final double size;
  const InitialsAvatar(this.name, {super.key, this.size = 42});

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // rebuild when light/dark mode changes
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    final initials = parts.take(2).map((p) => p[0].toUpperCase()).join();
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
          color: AppColors.accentSoft, shape: BoxShape.circle),
      child: Text(initials.isEmpty ? '?' : initials,
          style: TextStyle(
              color: AppColors.accent,
              fontSize: size * 0.3,
              fontWeight: FontWeight.w800)),
    );
  }
}

String two(int n) => n.toString().padLeft(2, '0');

String formatDate(DateTime d) => '${two(d.day)}/${two(d.month)}/${d.year}';

String formatTime(DateTime d) => '${two(d.hour)}:${two(d.minute)}';

/// Runs a Cubit action (often a Supabase call) and shows its error, if any,
/// as a red snackbar in the current language.
Future<void> runAction(BuildContext context, Future<void> Function() action) async {
  try {
    await action();
  } on DaltiFailure catch (f) {
    if (!context.mounted) return;
    final l = context.l10n;
    final message = switch (f.code) {
      'closed' => l.errClosed,
      'paused' => l.errPaused,
      'duplicate' => l.errDuplicate,
      'slot' => l.errSlot,
      _ => l.errNetwork,
    };
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.danger,
      content: Text(message, style: const TextStyle(color: Colors.white)),
    ));
  }
}

/// "Automatique (système)", "Mode clair" or "Mode sombre".
String themeModeLabel(AppLocalizations l, ThemeMode m) => switch (m) {
      ThemeMode.system => l.themeSystem,
      ThemeMode.light => l.themeLight,
      ThemeMode.dark => l.themeDark,
    };

/// System / Light / Dark switch (saved locally on the phone).
class ThemeModeSelector extends StatelessWidget {
  const ThemeModeSelector({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final settings = context.watch<SettingsCubit>().state;
    return SegmentedButton<ThemeMode>(
      showSelectedIcon: false,
      style: SegmentedButton.styleFrom(
        visualDensity: VisualDensity.compact,
        selectedBackgroundColor: AppColors.accentSoft,
        selectedForegroundColor: AppColors.accent,
      ),
      segments: [
        ButtonSegment(
            value: ThemeMode.system,
            icon: const Icon(Icons.brightness_auto_outlined, size: 18),
            tooltip: l.themeSystem),
        ButtonSegment(
            value: ThemeMode.light,
            icon: const Icon(Icons.light_mode_outlined, size: 18),
            tooltip: l.themeLight),
        ButtonSegment(
            value: ThemeMode.dark,
            icon: const Icon(Icons.dark_mode_outlined, size: 18),
            tooltip: l.themeDark),
      ],
      selected: {settings.themeMode},
      onSelectionChanged: (v) => context.read<SettingsCubit>().setThemeMode(v.first),
    );
  }
}

/// Shows whether the app is connected to the Supabase database.
class ConnectionRow extends StatelessWidget {
  const ConnectionRow({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final lines = context.watch<LinesCubit>().state;
    final (tone, title, subtitle) = lines.connecting
        ? (Tone.warning, l.connecting, l.connectingDesc)
        : lines.online
            ? (Tone.success, l.onlineDb, l.onlineDbDesc)
            : (
                Tone.neutral,
                l.offlineMode,
                lines.fromCache && lines.syncedAt != null
                    ? l.offlineCacheDesc(
                        '${formatDate(lines.syncedAt!)} ${formatTime(lines.syncedAt!)}')
                    : l.offlineModeDesc
              );
    return SettingsRow(
      icon: lines.online ? Icons.cloud_done_outlined : Icons.cloud_off_outlined,
      iconColor: toneColor(tone),
      title: title,
      subtitle: subtitle,
      trailing: lines.online || lines.connecting || !lines.hasRemote
          ? null
          : TextButton(onPressed: context.read<LinesCubit>().connect, child: Text(l.retry)),
    );
  }
}
