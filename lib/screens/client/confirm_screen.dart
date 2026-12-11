import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../cubits/lines_cubit.dart';
import '../../cubits/settings_cubit.dart';
import '../../l10n/l10n.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../widgets/common.dart';
import 'ticket_screen.dart';

/// "Last step" screen: take a ticket now, or book an appointment.
class ConfirmScreen extends StatefulWidget {
  final String estId;
  final String serviceId;
  const ConfirmScreen({super.key, required this.estId, required this.serviceId});

  @override
  State<ConfirmScreen> createState() => _ConfirmScreenState();
}

class _ConfirmScreenState extends State<ConfirmScreen> {
  bool _appointment = false;
  bool _priority = false;
  DateTime? _day;
  String? _slot;

  /// Next 7 working days (Friday is the weekend in Algeria).
  List<DateTime> get _days {
    final out = <DateTime>[];
    var d = DateTime.now();
    while (out.length < 7) {
      d = d.add(const Duration(days: 1));
      if (d.weekday != DateTime.friday) out.add(DateTime(d.year, d.month, d.day));
    }
    return out;
  }

  static const _slots = [
    '08:30', '09:00', '09:30', '10:00', '10:30', '11:00',
    '13:30', '14:00', '14:30', '15:00', '15:30',
  ];

  String _dayLabel(DateTime d, String lang) {
    const fr = ['Lun', 'Mar', 'Mer', 'Jeu', 'Ven', 'Sam', 'Dim'];
    const ar = ['الإثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت', 'الأحد'];
    const en = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final names = lang == 'ar' ? ar : (lang == 'en' ? en : fr);
    return '${names[d.weekday - 1]} ${d.day}/${d.month}';
  }

  bool _busy = false;

  Future<void> _confirm() async {
    if (_busy) return;
    setState(() => _busy = true);
    final lines = context.read<LinesCubit>();
    Ticket? tk;
    await runAction(context, () async {
      if (_appointment) {
        if (_day == null || _slot == null) throw const DaltiFailure('slot');
        final parts = _slot!.split(':');
        final at = DateTime(_day!.year, _day!.month, _day!.day,
            int.parse(parts[0]), int.parse(parts[1]));
        tk = await lines.bookAppointment(widget.estId, widget.serviceId, at);
      } else {
        tk = await lines.bookTicket(widget.estId, widget.serviceId,
            priority: _priority);
      }
    });
    if (!mounted) return;
    if (tk == null) {
      setState(() => _busy = false);
      return;
    }
    Navigator.of(context).pushReplacement(MaterialPageRoute(
        builder: (_) => TicketScreen(ticketId: tk!.id, justBooked: true)));
  }

  Widget _choice(String label, bool selected, VoidCallback onTap) {
    return Material(
      color: selected ? AppColors.accentSoft : AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.sm),
        side: BorderSide(color: selected ? AppColors.accent : AppColors.line),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.sm),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Text(label,
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: selected ? AppColors.accent : AppColors.text)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // rebuild when light/dark mode changes
    final l = context.l10n;
    final lines = context.watch<LinesCubit>().state;
    final settings = context.watch<SettingsCubit>().state;
    final e = lines.est(widget.estId);
    final service = e.service(widget.serviceId);
    final q = lines.queue(e.id, service.id);
    final wait = lines.estimateWait(q, service);
    final serviceName = loc(service.label, settings.lang);

    Widget summary(String label, String value) => Expanded(
          child: Column(
            children: [
              Text(label,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 10, color: AppColors.muted)),
              const SizedBox(height: 6),
              Text(value,
                  style: const TextStyle(
                      fontSize: 17, fontWeight: FontWeight.w800)),
            ],
          ),
        );

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(22, 16, 22, 28),
          children: [
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: SquareIconButton(
                  icon: Icons.close_rounded,
                  onTap: () => Navigator.of(context).pop()),
            ),
            const SizedBox(height: 14),
            const Center(
                child: IconBox(Icons.confirmation_number_outlined, size: 70)),
            const SizedBox(height: 18),
            Center(child: Eyebrow(l.lastStep)),
            const SizedBox(height: 9),
            Text(
                _appointment
                    ? l.bookAppointmentQ
                    : l.takeTicketQ,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: 25, fontWeight: FontWeight.w800)),
            const SizedBox(height: 10),
            Text(
              l.joinLineLead(serviceName, e.name),
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 13, height: 1.6, color: AppColors.muted),
            ),
            if (e.acceptsAppointments) ...[
              const SizedBox(height: 20),
              SegmentedButton<bool>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(
                      value: false,
                      icon: const Icon(Icons.bolt_rounded),
                      label: Text(l.modeNow)),
                  ButtonSegment(
                      value: true,
                      icon: const Icon(Icons.event_outlined),
                      label: Text(l.modeAppointment)),
                ],
                selected: {_appointment},
                onSelectionChanged: (v) =>
                    setState(() => _appointment = v.first),
              ),
            ],
            if (!_appointment) ...[
              Container(
                margin: const EdgeInsets.only(top: 24, bottom: 14),
                padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 4),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(color: AppColors.line),
                ),
                child: IntrinsicHeight(
                  child: Row(
                    children: [
                      summary(l.peopleBefore, '${q.waitingCount}'),
                      VerticalDivider(width: 1, color: AppColors.line),
                      summary(l.estWait, '~$wait ${l.min}'),
                      VerticalDivider(width: 1, color: AppColors.line),
                      summary(l.distance,
                          '${e.distanceKm.toStringAsFixed(1)} ${l.km}'),
                    ],
                  ),
                ),
              ),
              GroupedList(children: [
                SettingsRow(
                  icon: Icons.accessible_forward_rounded,
                  iconColor: AppColors.warning,
                  title: l.priority,
                  subtitle: l.priorityDesc,
                  trailing: Switch(
                    value: _priority,
                    activeTrackColor: AppColors.accent,
                    onChanged: (v) => setState(() => _priority = v),
                  ),
                ),
              ]),
              const SizedBox(height: 14),
              InfoNote(l.weWillNotify(settings.alertThreshold)),
            ] else ...[
              const SizedBox(height: 22),
              Text(l.chooseDay,
                  style: const TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w700)),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final d in _days)
                    _choice(_dayLabel(d, settings.lang), _day == d,
                        () => setState(() => _day = d)),
                ],
              ),
              const SizedBox(height: 18),
              Text(l.chooseSlot,
                  style: const TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w700)),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final slot in _slots)
                    _choice(slot, _slot == slot,
                        () => setState(() => _slot = slot)),
                ],
              ),
              const SizedBox(height: 16),
              InfoNote(l.appointmentNote,
                  icon: Icons.event_available_outlined),
            ],
            const SizedBox(height: 22),
            PrimaryButton(
              label: _appointment ? l.confirmAppointment : l.getTicket,
              icon: _appointment
                  ? Icons.event_available_rounded
                  : Icons.confirmation_number_outlined,
              onPressed: _busy ? null : _confirm,
            ),
            const SizedBox(height: 6),
            TextButton(
              style: TextButton.styleFrom(foregroundColor: AppColors.muted),
              onPressed: () => Navigator.of(context).pop(),
              child: Text(l.cancel),
            ),
          ],
        ),
      ),
    );
  }
}
