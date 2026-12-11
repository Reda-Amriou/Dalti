import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../cubits/lines_cubit.dart';
import '../../cubits/auth_cubit.dart';
import '../../cubits/settings_cubit.dart';
import '../../l10n/l10n.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../widgets/common.dart';

/// Provider dashboard: control the line (call next, skip, pause, close,
/// add walk-in) for one counter/service. Mobile version of the design.
class DashboardScreen extends StatelessWidget {
  final String serviceId;
  final ValueChanged<String> onServiceChanged;
  const DashboardScreen(
      {super.key, required this.serviceId, required this.onServiceChanged});

  String _todayLabel(String lang) {
    final d = DateTime.now();
    const fr = ['LUNDI', 'MARDI', 'MERCREDI', 'JEUDI', 'VENDREDI', 'SAMEDI', 'DIMANCHE'];
    const ar = ['الإثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت', 'الأحد'];
    const en = ['MONDAY', 'TUESDAY', 'WEDNESDAY', 'THURSDAY', 'FRIDAY', 'SATURDAY', 'SUNDAY'];
    final names = lang == 'ar' ? ar : (lang == 'en' ? en : fr);
    return '${names[d.weekday - 1]} ${formatDate(d)}';
  }

  Future<void> _addWalkIn(BuildContext context) async {
    final l = context.l10n;
    final auth = context.read<AuthCubit>().state;
    final name = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.addWalkin),
        content: TextField(
          controller: name,
          autofocus: true,
          decoration: inputDeco(l.walkinName),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(l.cancel)),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(l.add)),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      String? code;
      await runAction(context, () async {
        code = await context.read<LinesCubit>().addWalkIn(auth.managedEstId, serviceId, name.text);
      });
      if (code != null && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text('${l.walkinAdded} $code'),
        ));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // rebuild when light/dark mode changes
    final l = context.l10n;
    final lines = context.watch<LinesCubit>().state;
    final auth = context.watch<AuthCubit>().state;
    final settings = context.watch<SettingsCubit>().state;
    final est = lines.est(auth.managedEstId);
    final service = est.service(serviceId);
    final q = lines.queue(est.id, serviceId);
    final cur = q.current;
    final waitingList =
        q.entries.where((e) => e.status == EntryStatus.waiting).toList();
    final prio = waitingList.where((e) => e.isPriority).toList();
    final next = prio.isNotEmpty
        ? prio.first
        : (waitingList.isNotEmpty ? waitingList.first : null);
    final avgWait = lines.estimateWait(q, service);
    final rate = (60 / service.avgMinutes).toStringAsFixed(1);
    String code(int n) => lines.codeFor(est.id, serviceId, n);

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 28),
        children: [
          // Header
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Eyebrow(_todayLabel(settings.lang)),
                    const SizedBox(height: 5),
                    Text('${l.hello}, ${auth.firstName}',
                        style: const TextStyle(
                            fontSize: 24,
                            letterSpacing: -0.8,
                            fontWeight: FontWeight.w800)),
                  ],
                ),
              ),
              FilledButton.icon(
                onPressed: () => _addWalkIn(context),
                icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
                label: Text(l.addShort),
              ),
            ],
          ),
          const SizedBox(height: 14),
          // Establishment badge
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.line),
            ),
            child: Row(
              children: [
                IconBox(categoryIcon(est.category), size: 37),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(est.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 13, fontWeight: FontWeight.w700)),
                      Text('${l.managerOf} · ${est.commune}',
                          style: TextStyle(
                              fontSize: 11, color: AppColors.muted)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // Counter / service selector
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final sv in est.services)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 7),
                    child: ChoiceChip(
                      label: Text(
                          '${sv.prefix} · ${loc(sv.label, settings.lang)} (${lines.queue(est.id, sv.id).waitingCount})'),
                      selected: sv.id == serviceId,
                      showCheckmark: false,
                      selectedColor: AppColors.accentSoft,
                      backgroundColor: AppColors.surface,
                      side: BorderSide(
                          color: sv.id == serviceId
                              ? Colors.transparent
                              : AppColors.line),
                      labelStyle: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: sv.id == serviceId
                              ? AppColors.accent
                              : AppColors.muted),
                      onSelected: (_) => onServiceChanged(sv.id),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // Metrics 2x2
          Row(children: [
            Expanded(
                child: MetricCard(
                    icon: Icons.confirmation_number_outlined,
                    tone: Tone.accent,
                    label: l.inQueue,
                    value: '${q.waitingCount}',
                    caption: l.persons)),
            const SizedBox(width: 10),
            Expanded(
                child: MetricCard(
                    icon: Icons.schedule_rounded,
                    tone: Tone.warning,
                    label: l.avgWait,
                    value: '$avgWait',
                    caption: l.minutes)),
          ]),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(
                child: MetricCard(
                    icon: Icons.check_circle_outline_rounded,
                    tone: Tone.success,
                    label: l.servedToday,
                    value: '${q.servedToday}',
                    caption: '${q.skippedToday} ${l.skippedToday}')),
            const SizedBox(width: 10),
            Expanded(
                child: MetricCard(
                    icon: Icons.speed_rounded,
                    tone: Tone.neutral,
                    label: l.pace,
                    value: '$rate/h',
                    caption: l.paceNormal)),
          ]),
          const SizedBox(height: 14),
          // Now serving panel
          AppCard(
            padding: const EdgeInsets.all(18),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Eyebrow('${l.counter} ${service.prefix}'),
                          const SizedBox(height: 4),
                          Text(l.currentTicket,
                              style: const TextStyle(
                                  fontSize: 17, fontWeight: FontWeight.w800)),
                        ],
                      ),
                    ),
                    q.status == QueueStatus.open
                        ? StatusPill(l.lineActive)
                        : QueueStatusPill(q.status),
                  ],
                ),
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.symmetric(vertical: 16),
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.navy,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: Column(
                    children: [
                      Eyebrow(l.now, color: const Color(0x8CFFFFFF)),
                      const SizedBox(height: 4),
                      Text(cur == null ? '—' : code(cur.number),
                          textDirection: TextDirection.ltr,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 44,
                              letterSpacing: -2,
                              fontWeight: FontWeight.w800)),
                      Text(loc(service.label, settings.lang),
                          style: const TextStyle(
                              color: Color(0xA6FFFFFF), fontSize: 12)),
                    ],
                  ),
                ),
                if (cur != null)
                  _PersonRow(entry: cur)
                else
                  Text(l.nobodyCalled,
                      style: TextStyle(color: AppColors.muted)),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: SizedBox(
                        height: 48,
                        child: FilledButton.icon(
                          onPressed: q.status == QueueStatus.open &&
                                  (cur != null || next != null)
                              ? () => runAction(context, () => context.read<LinesCubit>().callNext(est.id, serviceId))
                              : null,
                          icon: const Icon(Icons.check_rounded, size: 18),
                          label: Text(
                              cur != null ? l.markServed : l.callNext,
                              overflow: TextOverflow.ellipsis),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 2,
                      child: SizedBox(
                        height: 48,
                        child: OutlinedButton.icon(
                          onPressed: cur != null && q.status == QueueStatus.open
                              ? () => runAction(
                                  context,
                                  () => context.read<LinesCubit>().callNext(est.id, serviceId,
                                      skipCurrent: true))
                              : null,
                          icon: const Icon(Icons.skip_next_rounded, size: 18),
                          label: Text(l.skip),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextButton.icon(
                        style: TextButton.styleFrom(
                            foregroundColor: AppColors.muted),
                        onPressed: q.status == QueueStatus.closed
                            ? null
                            : () => runAction(
                                context,
                                () => context.read<LinesCubit>().setQueueStatus(
                                    est.id,
                                    serviceId,
                                    q.status == QueueStatus.paused
                                        ? QueueStatus.open
                                        : QueueStatus.paused)),
                        icon: Icon(
                            q.status == QueueStatus.paused
                                ? Icons.play_arrow_rounded
                                : Icons.pause_rounded,
                            size: 18),
                        label: Text(q.status == QueueStatus.paused
                            ? l.resume
                            : l.pause),
                      ),
                    ),
                    Expanded(
                      child: TextButton.icon(
                        style: TextButton.styleFrom(
                            foregroundColor: q.status == QueueStatus.closed
                                ? AppColors.success
                                : AppColors.danger),
                        onPressed: () => runAction(
                            context,
                            () => context.read<LinesCubit>().setQueueStatus(
                                est.id,
                                serviceId,
                                q.status == QueueStatus.closed
                                    ? QueueStatus.open
                                    : QueueStatus.closed)),
                        icon: Icon(
                            q.status == QueueStatus.closed
                                ? Icons.lock_open_rounded
                                : Icons.lock_outline_rounded,
                            size: 18),
                        label: Text(q.status == QueueStatus.closed
                            ? l.openQueue
                            : l.closeQueue),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          // Next client panel
          AppCard(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Eyebrow(l.nextClient),
                          const SizedBox(height: 4),
                          Text(next == null ? l.lineDone : code(next.number),
                              style: const TextStyle(
                                  fontSize: 17, fontWeight: FontWeight.w800)),
                        ],
                      ),
                    ),
                    if (next != null)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.schedule_rounded,
                              size: 16, color: AppColors.warning),
                          const SizedBox(width: 4),
                          Text('~${service.avgMinutes} ${l.min}',
                              style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.warning)),
                        ],
                      ),
                  ],
                ),
                if (next == null)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 28),
                    child: Center(
                      child: Column(
                        children: [
                          Icon(Icons.check_circle_outline_rounded,
                              size: 32, color: AppColors.success),
                          const SizedBox(height: 10),
                          Text(l.everyoneServed,
                              style: TextStyle(
                                  color: AppColors.success,
                                  fontWeight: FontWeight.w700)),
                        ],
                      ),
                    ),
                  )
                else ...[
                  const SizedBox(height: 18),
                  _PersonRow(entry: next),
                  Container(
                    margin: const EdgeInsets.symmetric(vertical: 16),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      border: Border.symmetric(
                          horizontal: BorderSide(color: AppColors.line)),
                    ),
                    child: Row(
                      children: [
                        _meta(l.arrival,
                            next.checkedIn ? l.arrived : l.onTheWay),
                        _meta(l.priorityShort,
                            next.isPriority ? l.yes : l.normal),
                        _meta(l.channel,
                            next.isWalkIn ? l.walkin : l.online),
                      ],
                    ),
                  ),
                  PrimaryButton(
                    label: '${l.call} ${code(next.number)}',
                    icon: Icons.campaign_outlined,
                    color: AppColors.accent,
                    onPressed: q.status == QueueStatus.open
                        ? () => runAction(
                            context, () => context.read<LinesCubit>().callNext(est.id, serviceId))
                        : null,
                  ),
                ],
              ],
            ),
          ),
          // Queue list
          SectionHeading(
            title: l.waitingLine,
            action: Text(l.realtime,
                style: TextStyle(fontSize: 11, color: AppColors.muted)),
          ),
          if (waitingList.isEmpty)
            Text(l.nobody, style: TextStyle(color: AppColors.muted))
          else
            GroupedList(
              children: [
                for (var i = 0; i < waitingList.length; i++)
                  Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 56,
                          child: Text(code(waitingList[i].number),
                              textDirection: TextDirection.ltr,
                              style: const TextStyle(
                                  fontSize: 13, fontWeight: FontWeight.w800)),
                        ),
                        Expanded(
                          child: Text(waitingList[i].clientName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 13)),
                        ),
                        if (waitingList[i].isPriority)
                          Padding(
                            padding: const EdgeInsetsDirectional.only(end: 6),
                            child: StatusPill(l.priorityShort,
                                tone: Tone.danger),
                          ),
                        StatusPill(
                          waitingList[i].isWalkIn
                              ? l.walkin
                              : (waitingList[i].checkedIn
                                  ? l.arrived
                                  : l.online),
                          tone: waitingList[i].isWalkIn
                              ? Tone.neutral
                              : (waitingList[i].checkedIn
                                  ? Tone.success
                                  : Tone.accent),
                        ),
                        const SizedBox(width: 8),
                        Text('~${(i + 1) * service.avgMinutes}′',
                            style: TextStyle(
                                fontSize: 11, color: AppColors.muted)),
                      ],
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _meta(String label, String value) => Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: TextStyle(fontSize: 10, color: AppColors.muted)),
            const SizedBox(height: 4),
            Text(value,
                style: const TextStyle(
                    fontSize: 12, fontWeight: FontWeight.w700)),
          ],
        ),
      );
}

class _PersonRow extends StatelessWidget {
  final QueueEntry entry;
  const _PersonRow({required this.entry});

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // rebuild when light/dark mode changes
    final l = context.l10n;
    return Row(
      children: [
        InitialsAvatar(entry.clientName, size: 46),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(entry.clientName,
                  style: const TextStyle(
                      fontSize: 14, fontWeight: FontWeight.w700)),
              const SizedBox(height: 3),
              Text(
                  '${entry.isWalkIn ? l.walkin : l.online}'
                  '${entry.isPriority ? ' · ${l.priorityShort}' : ''}'
                  ' · ${entry.checkedIn ? l.arrived : l.onTheWay}',
                  style:
                      TextStyle(fontSize: 11, color: AppColors.muted)),
            ],
          ),
        ),
      ],
    );
  }
}
