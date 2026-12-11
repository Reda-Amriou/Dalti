import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../cubits/lines_cubit.dart';
import '../../cubits/auth_cubit.dart';
import '../../cubits/settings_cubit.dart';
import '../../l10n/l10n.dart';
import '../../core/theme.dart';
import '../../data/dummy_data.dart';
import '../../data/models.dart';
import '../../widgets/common.dart';

/// Simple daily statistics for the establishment.
class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // rebuild when light/dark mode changes
    final l = context.l10n;
    final lines = context.watch<LinesCubit>().state;
    final auth = context.watch<AuthCubit>().state;
    final settings = context.watch<SettingsCubit>().state;
    final est = lines.est(auth.managedEstId);
    final queues = lines.queuesOf(est.id);
    final served = queues.fold<int>(0, (a, q) => a + q.servedToday);
    final skipped = queues.fold<int>(0, (a, q) => a + q.skippedToday);
    final waiting = queues.fold<int>(0, (a, q) => a + q.waitingCount);
    final total = served + skipped;
    final noShow = total == 0 ? 0 : (skipped * 100 / total).round();
    final entries = queues.expand((q) => q.entries).toList();
    final online = entries.isEmpty
        ? 0
        : (entries.where((e) => !e.isWalkIn).length * 100 / entries.length)
            .round();
    final maxServed =
        queues.fold<int>(1, (m, q) => q.servedToday > m ? q.servedToday : m);

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 28),
        children: [
          PageHeader(eyebrow: est.name, title: l.statsTitle),
          Row(children: [
            Expanded(
                child: MetricCard(
                    icon: Icons.check_circle_outline_rounded,
                    tone: Tone.success,
                    label: l.servedToday,
                    value: '$served')),
            const SizedBox(width: 10),
            Expanded(
                child: MetricCard(
                    icon: Icons.people_outline_rounded,
                    tone: Tone.accent,
                    label: l.inQueue,
                    value: '$waiting')),
          ]),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(
                child: MetricCard(
                    icon: Icons.person_off_outlined,
                    tone: Tone.danger,
                    label: l.noShowRate,
                    value: '$noShow%')),
            const SizedBox(width: 10),
            Expanded(
                child: MetricCard(
                    icon: Icons.smartphone_rounded,
                    tone: Tone.neutral,
                    label: l.onlineShare,
                    value: '$online%')),
          ]),
          SectionHeading(title: l.perService),
          AppCard(
            shadow: false,
            child: Column(
              children: [
                for (final q in queues) ...[
                  Row(
                    children: [
                      Expanded(
                        child: Text(loc(est.service(q.serviceId).label, settings.lang),
                            style: const TextStyle(
                                fontSize: 13, fontWeight: FontWeight.w700)),
                      ),
                      Text('${q.servedToday} · ${q.waitingCount} ${l.waiting}',
                          style: TextStyle(
                              fontSize: 12, color: AppColors.muted)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ProgressBar(value: q.servedToday / maxServed, height: 8),
                  const SizedBox(height: 14),
                ],
              ],
            ),
          ),
          SectionHeading(overline: l.tip, title: l.crowdToday),
          AppCard(
            shadow: false,
            child: CrowdChart(crowdCurve(est.category, DateTime.now())),
          ),
          const SizedBox(height: 14),
          if (est.category == EstCategory.post)
            InfoNote('${l.rushTitle} — ${l.rushBodyProvider}',
                icon: Icons.groups_outlined, tone: Tone.warning),
        ],
      ),
    );
  }
}
