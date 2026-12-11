import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../cubits/lines_cubit.dart';
import '../../cubits/settings_cubit.dart';
import '../../l10n/l10n.dart';
import '../../core/theme.dart';
import '../../data/dummy_data.dart';
import '../../data/models.dart';
import '../../widgets/common.dart';
import 'confirm_screen.dart';

/// Establishment details: live line per service, best time to go, reviews.
class EstablishmentScreen extends StatelessWidget {
  final String estId;
  const EstablishmentScreen({super.key, required this.estId});

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // rebuild when light/dark mode changes
    final l = context.l10n;
    final lines = context.watch<LinesCubit>().state;
    final settings = context.watch<SettingsCubit>().state;
    final e = lines.est(estId);
    final w = wilayaByCode(e.wilayaCode);
    final status = lines.estStatus(e.id);

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
          children: [
            Row(
              children: [
                const BackSquareButton(),
                const SizedBox(width: 14),
                Eyebrow(l.details),
              ],
            ),
            // Hero
            Padding(
              padding: const EdgeInsets.only(top: 16, bottom: 22),
              child: Row(
                children: [
                  IconBox(categoryIcon(e.category), size: 74),
                  const SizedBox(width: 18),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        status == QueueStatus.open
                            ? StatusPill(l.openNow)
                            : QueueStatusPill(status),
                        const SizedBox(height: 8),
                        Text(e.name,
                            style: const TextStyle(
                                fontSize: 23,
                                height: 1.15,
                                letterSpacing: -0.8,
                                fontWeight: FontWeight.w800)),
                        const SizedBox(height: 5),
                        Text(
                            '${l.byKey(categorySingularKey(e.category))} · ${e.commune}, ${settings.lang == 'ar' ? w.nameAr : w.name}',
                            style: TextStyle(
                                fontSize: 12, color: AppColors.muted)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            // Stats
            Container(
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(color: AppColors.line),
              ),
              child: IntrinsicHeight(
                child: Row(
                  children: [
                    Expanded(
                        child: _stat(Icons.people_outline_rounded,
                            l.currentLine,
                            '${lines.totalWaiting(e.id)} ${l.persons}')),
                    VerticalDivider(width: 1, color: AppColors.line),
                    Expanded(
                        child: _stat(Icons.schedule_rounded, l.estWait,
                            '~${lines.bestWaitMinutes(e.id)} ${l.minutes}')),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(Icons.location_on_outlined,
                    size: 16, color: AppColors.muted),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(e.address,
                      style: TextStyle(
                          fontSize: 12, color: AppColors.muted)),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Icon(Icons.access_time_rounded,
                    size: 16, color: AppColors.muted),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(l.hoursValue,
                      style: TextStyle(
                          fontSize: 12, color: AppColors.muted)),
                ),
              ],
            ),
            // Services (numbered rows → confirm)
            SectionHeading(title: l.chooseService),
            GroupedList(
              children: [
                for (var i = 0; i < e.services.length; i++)
                  _ServiceRow(est: e, service: e.services[i], index: i),
              ],
            ),
            // Best time to go
            SectionHeading(
                overline: l.tip, title: l.bestTime),
            AppCard(
              shadow: false,
              child: CrowdChart(crowdCurve(e.category, DateTime.now())),
            ),
            // Reviews
            SectionHeading(
              title: l.reviews,
              action: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Stars(e.rating, size: 15),
                  const SizedBox(width: 5),
                  Text('${e.rating.toStringAsFixed(1)} (${e.reviews.length})',
                      style: const TextStyle(
                          fontSize: 12, fontWeight: FontWeight.w700)),
                ],
              ),
            ),
            if (e.reviews.isEmpty)
              Text(l.noReviews,
                  style: TextStyle(color: AppColors.muted))
            else
              GroupedList(
                children: [
                  for (final r in e.reviews.take(5))
                    Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          InitialsAvatar(r.author, size: 34),
                          const SizedBox(width: 11),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(r.author,
                                          style: const TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w700)),
                                    ),
                                    Text(formatDate(r.date),
                                        style: TextStyle(
                                            fontSize: 10,
                                            color: AppColors.muted)),
                                  ],
                                ),
                                const SizedBox(height: 3),
                                Stars(r.rating.toDouble(), size: 13),
                                const SizedBox(height: 5),
                                Text(r.comment,
                                    style: TextStyle(
                                        fontSize: 12,
                                        height: 1.45,
                                        color: AppColors.muted)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _stat(IconData icon, String label, String value) => Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: AppColors.accent, size: 22),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style: TextStyle(
                          fontSize: 11, color: AppColors.muted)),
                  const SizedBox(height: 4),
                  Text(value,
                      style: const TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w800)),
                ],
              ),
            ),
          ],
        ),
      );
}

class _ServiceRow extends StatelessWidget {
  final Establishment est;
  final ServiceType service;
  final int index;
  const _ServiceRow(
      {required this.est, required this.service, required this.index});

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // rebuild when light/dark mode changes
    final l = context.l10n;
    final lines = context.watch<LinesCubit>().state;
    final settings = context.watch<SettingsCubit>().state;
    final q = lines.queue(est.id, service.id);
    final wait = lines.estimateWait(q, service);
    final current = q.current;
    return InkWell(
      onTap: () => Navigator.of(context).push(MaterialPageRoute(
          builder: (_) =>
              ConfirmScreen(estId: est.id, serviceId: service.id))),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 68),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
          child: Row(
            children: [
              Text(two(index + 1),
                  style: TextStyle(
                      fontSize: 12,
                      color: AppColors.accent,
                      fontWeight: FontWeight.w800)),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(loc(service.label, settings.lang),
                        style: const TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text(
                        '${q.waitingCount} ${l.waiting} · ~$wait ${l.min}'
                        '${current != null ? ' · ${l.nowServing} ${lines.codeFor(est.id, service.id, current.number)}' : ''}',
                        style: TextStyle(
                            fontSize: 11, color: AppColors.muted)),
                  ],
                ),
              ),
              if (q.status != QueueStatus.open) ...[
                QueueStatusPill(q.status),
                const SizedBox(width: 6),
              ],
              Icon(Icons.chevron_right_rounded, color: AppColors.muted),
            ],
          ),
        ),
      ),
    );
  }
}
