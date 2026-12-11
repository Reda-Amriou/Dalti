import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../cubits/lines_cubit.dart';
import '../../cubits/settings_cubit.dart';
import '../../l10n/l10n.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../widgets/common.dart';
import 'home_screen.dart';
import 'ticket_screen.dart';

/// "Mon ticket" tab: active tickets, appointments and booking history.
class TicketsScreen extends StatefulWidget {
  final VoidCallback onExplore;
  const TicketsScreen({super.key, required this.onExplore});

  @override
  State<TicketsScreen> createState() => _TicketsScreenState();
}

class _TicketsScreenState extends State<TicketsScreen> {
  bool _history = false;

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // rebuild when light/dark mode changes
    final l = context.l10n;
    final lines = context.watch<LinesCubit>().state;
    final active = lines.activeTickets;
    final appointments = lines.appointments;
    final history = lines.history;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
        children: [
          PageHeader(eyebrow: l.myTicketsEyebrow, title: l.navTickets),
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<bool>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(
                    value: false,
                    label: Text(
                        '${l.tabActive} (${active.length + appointments.length})')),
                ButtonSegment(
                    value: true,
                    label: Text('${l.navHistory} (${history.length})')),
              ],
              selected: {_history},
              onSelectionChanged: (v) => setState(() => _history = v.first),
            ),
          ),
          const SizedBox(height: 18),
          if (!_history) ...[
            if (active.isEmpty && appointments.isEmpty)
              EmptyState(
                icon: Icons.confirmation_number_outlined,
                title: l.noActive,
                subtitle: l.noActiveSub,
                action: SizedBox(
                  width: 200,
                  child: PrimaryButton(
                      label: l.explore,
                      icon: Icons.search_rounded,
                      onPressed: widget.onExplore),
                ),
              ),
            for (final tk in active)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: ActiveTicketCard(ticket: tk),
              ),
            if (appointments.isNotEmpty)
              SectionHeading(title: l.appointments),
            for (final tk in appointments)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _AppointmentCard(ticket: tk),
              ),
          ] else ...[
            if (history.isEmpty)
              EmptyState(icon: Icons.history_rounded, title: l.historyEmpty)
            else
              GroupedList(
                children: [for (final tk in history) _HistoryRow(ticket: tk)],
              ),
          ],
        ],
      ),
    );
  }
}

class _AppointmentCard extends StatelessWidget {
  final Ticket ticket;
  const _AppointmentCard({required this.ticket});

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // rebuild when light/dark mode changes
    final l = context.l10n;
    final lines = context.watch<LinesCubit>().state;
    final settings = context.watch<SettingsCubit>().state;
    final e = lines.est(ticket.estId);
    final at = ticket.appointmentAt!;
    return AppCard(
      onTap: () => Navigator.of(context).push(MaterialPageRoute(
          builder: (_) => TicketScreen(ticketId: ticket.id))),
      child: Row(
        children: [
          Container(
            width: 56,
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.accentSoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                Text('${at.day}',
                    style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: AppColors.accent)),
                Text(formatTime(at),
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.accent)),
              ],
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(e.name,
                    style: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text(
                    '${loc(e.service(ticket.serviceId).label, settings.lang)} · ${formatDate(at)}',
                    style: TextStyle(
                        fontSize: 12, color: AppColors.muted)),
                const SizedBox(height: 8),
                StatusPill(l.statusScheduled, tone: Tone.accent),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: AppColors.muted),
        ],
      ),
    );
  }
}

class _HistoryRow extends StatelessWidget {
  final Ticket ticket;
  const _HistoryRow({required this.ticket});

  void _rate(BuildContext context) {
    final l = context.l10n;
    final lines = context.read<LinesCubit>().state;
    var stars = 5;
    final comment = TextEditingController();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: EdgeInsets.fromLTRB(
              22, 0, 22, MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(l.rateTitle,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 19, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text(lines.est(ticket.estId).name,
                  style: TextStyle(color: AppColors.muted)),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(5, (i) {
                  return IconButton(
                    iconSize: 38,
                    onPressed: () => setSheet(() => stars = i + 1),
                    icon: Icon(
                        i < stars
                            ? Icons.star_rounded
                            : Icons.star_outline_rounded,
                        color: const Color(0xFFF5A524)),
                  );
                }),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: comment,
                maxLines: 3,
                decoration: inputDeco(l.commentHint),
              ),
              const SizedBox(height: 16),
              PrimaryButton(
                label: l.send,
                onPressed: () async {
                  Navigator.pop(ctx);
                  await runAction(context, () async {
                    await context.read<LinesCubit>().rateTicket(ticket, stars, comment.text);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                        behavior: SnackBarBehavior.floating,
                        content: Text(l.thanksReview),
                      ));
                    }
                  });
                },
              ),
            ],
          ),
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
    final e = lines.est(ticket.estId);
    final (Tone tone, String label) = switch (ticket.status) {
      TicketStatus.served => (Tone.success, l.statusServed),
      TicketStatus.skipped => (Tone.danger, l.statusSkipped),
      TicketStatus.cancelled => (Tone.neutral, l.statusCancelled),
      _ => (Tone.accent, l.pillWaiting),
    };
    return Padding(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          IconBox(categoryIcon(e.category), size: 40),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(e.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w700)),
                const SizedBox(height: 3),
                Text(
                    '${ticket.code} · ${loc(e.service(ticket.serviceId).label, settings.lang)} · ${formatDate(ticket.createdAt)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: 11, color: AppColors.muted)),
                const SizedBox(height: 7),
                StatusPill(label, tone: tone),
              ],
            ),
          ),
          if (ticket.status == TicketStatus.served)
            ticket.rating != null
                ? Stars(ticket.rating!.toDouble(), size: 13)
                : TextButton.icon(
                    onPressed: () => _rate(context),
                    icon: const Icon(Icons.star_outline_rounded, size: 18),
                    label: Text(l.rate),
                  ),
        ],
      ),
    );
  }
}
