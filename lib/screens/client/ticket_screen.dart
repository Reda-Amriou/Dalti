import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../cubits/lines_cubit.dart';
import '../../cubits/settings_cubit.dart';
import '../../l10n/l10n.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../widgets/common.dart';

/// Live queue tracker for one ticket ("File en direct" in the design).
class TicketScreen extends StatefulWidget {
  final String ticketId;
  final bool justBooked;
  const TicketScreen({super.key, required this.ticketId, this.justBooked = false});

  @override
  State<TicketScreen> createState() => _TicketScreenState();
}

class _TicketScreenState extends State<TicketScreen> {
  @override
  void initState() {
    super.initState();
    if (widget.justBooked) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final l = context.l10n;
        final lines = context.read<LinesCubit>().state;
        if (!lines.hasTicket(widget.ticketId)) return;
        final tk = lines.ticket(widget.ticketId);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.success,
          content: Text(tk.appointmentAt != null
              ? l.appointmentBooked
              : '${l.ticketBooked} ${tk.code}'),
        ));
      });
    }
  }

  Future<void> _cancel(Ticket tk) async {
    final l = context.l10n;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.cancelTicket),
        content: Text(l.cancelConfirm),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(l.no)),
          TextButton(
              style: TextButton.styleFrom(foregroundColor: AppColors.danger),
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(l.yes)),
        ],
      ),
    );
    if (ok == true && mounted) {
      await runAction(context, () async {
        await context.read<LinesCubit>().cancelTicket(tk);
        if (mounted) Navigator.of(context).pop();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // rebuild when light/dark mode changes
    final l = context.l10n;
    final lines = context.watch<LinesCubit>().state;
    final settings = context.watch<SettingsCubit>().state;
    // The ticket may disappear (e.g. after signing out or switching to the
    // online data): leave the screen gracefully.
    if (!lines.hasTicket(widget.ticketId)) {
      return Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              const Padding(
                padding: EdgeInsets.all(16),
                child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: BackSquareButton()),
              ),
              Expanded(
                child: EmptyState(
                    icon: Icons.confirmation_number_outlined,
                    title: l.noActive),
              ),
            ],
          ),
        ),
      );
    }
    final tk = lines.ticket(widget.ticketId);
    final e = lines.est(tk.estId);
    final service = e.service(tk.serviceId);
    final q = lines.queue(tk.estId, tk.serviceId);
    final ahead = lines.peopleAhead(tk);
    final wait = lines.ticketWaitMinutes(tk);
    final progress = lines.ticketProgress(tk);
    final isLive =
        tk.status == TicketStatus.waiting || tk.status == TicketStatus.called;

    // Status pill + message depending on state.
    late final Tone tone;
    late final String pill;
    late final String message;
    late final String sub;
    switch (tk.status) {
      case TicketStatus.waiting:
        final soon = ahead <= settings.alertThreshold;
        tone = Tone.warning;
        pill = l.pillWaiting;
        message = ahead == 0
            ? l.youAreNext
            : l.nBeforeYou(ahead);
        sub = soon ? l.statusSoon : l.stayClose;
      case TicketStatus.called:
        tone = Tone.success;
        pill = l.pillCalled;
        message = l.statusCalled;
        sub = l.missedRule;
      case TicketStatus.served:
        tone = Tone.success;
        pill = l.statusServed;
        message = l.statusServed;
        sub = formatDate(tk.createdAt);
      case TicketStatus.skipped:
        tone = Tone.danger;
        pill = l.statusSkipped;
        message = l.statusSkipped;
        sub = l.missedRule;
      case TicketStatus.cancelled:
        tone = Tone.neutral;
        pill = l.statusCancelled;
        message = l.statusCancelled;
        sub = formatDate(tk.createdAt);
      case TicketStatus.scheduled:
        tone = Tone.accent;
        pill = l.statusScheduled;
        message =
            '${formatDate(tk.appointmentAt!)} · ${formatTime(tk.appointmentAt!)}';
        sub = l.appointmentNote;
    }

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
          children: [
            Row(
              children: [
                const BackSquareButton(),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Eyebrow(isLive ? l.liveLine : l.ticketTitle),
                      const SizedBox(height: 4),
                      Text(e.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 19, fontWeight: FontWeight.w800)),
                    ],
                  ),
                ),
                if (isLive) const _LiveDot(),
              ],
            ),
            // Hero
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 22),
              child: Column(
                children: [
                  Eyebrow(l.yourTicket),
                  const SizedBox(height: 7),
                  Text(tk.code,
                      textDirection: TextDirection.ltr,
                      style: TextStyle(
                          fontSize: 54,
                          height: 1,
                          letterSpacing: -3,
                          fontWeight: FontWeight.w800,
                          color: AppColors.text)),
                  const SizedBox(height: 10),
                  StatusPill(pill, tone: tone),
                  const SizedBox(height: 18),
                  Text(message,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 5),
                  Text(sub,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontSize: 12, color: AppColors.muted)),
                  const SizedBox(height: 4),
                  Text(loc(service.label, settings.lang),
                      style: TextStyle(
                          fontSize: 12, color: AppColors.accent)),
                ],
              ),
            ),
            if (isLive) ...[
              // 3 stats
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: AppColors.bg,
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  border: Border.all(color: AppColors.line),
                ),
                child: Row(
                  children: [
                    _queueStat(l.inProgress,
                        q.nowServing == 0 ? '—' : lines.codeFor(tk.estId, tk.serviceId, q.nowServing),
                        l.now, false),
                    _queueStat(l.yourPosition,
                        '${ahead + 1}', l.inLine, true,
                        sup: l.ordinalSuffix),
                    _queueStat(l.estTime, '~$wait', l.minutes, false),
                  ],
                ),
              ),
              // Progress
              Container(
                margin: const EdgeInsets.only(top: 16),
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(color: AppColors.line),
                ),
                child: Column(
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Eyebrow(l.progress),
                              const SizedBox(height: 4),
                              Text(l.yourWait,
                                  style: const TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w800)),
                            ],
                          ),
                        ),
                        Text('${(progress * 100).round()}%',
                            style: TextStyle(
                                color: AppColors.accent,
                                fontSize: 14,
                                fontWeight: FontWeight.w800)),
                      ],
                    ),
                    const SizedBox(height: 20),
                    ProgressBar(value: progress, height: 8),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        _timeLabel(l.ticketTaken, formatTime(tk.createdAt),
                            CrossAxisAlignment.start),
                        const Spacer(),
                        _timeLabel(l.expectedTime,
                            formatTime(DateTime.now().add(Duration(minutes: wait))),
                            CrossAxisAlignment.end),
                      ],
                    ),
                  ],
                ),
              ),
            ],
            if (tk.isActive) ...[
              // QR check-in
              Container(
                margin: const EdgeInsets.only(top: 16),
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(color: AppColors.line),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.line),
                      ),
                      child: QrImageView(
                        data: tk.qrPayload,
                        version: QrVersions.auto,
                        size: 104,
                        backgroundColor: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Eyebrow(l.checkin),
                          const SizedBox(height: 6),
                          Text(l.showQr,
                              style: const TextStyle(
                                  fontSize: 13, height: 1.45)),
                          const SizedBox(height: 10),
                          tk.checkedIn
                              ? StatusPill(l.checkedIn)
                              : StatusPill(l.notCheckedIn,
                                  tone: Tone.neutral),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (isLive) ...[
              const SizedBox(height: 14),
              InfoNote(l.notifEnabled(settings.alertThreshold)),
            ],
            if (tk.isActive) ...[
              const SizedBox(height: 18),
              SecondaryButton(
                label: l.cancelTicket,
                icon: Icons.close_rounded,
                foreground: AppColors.danger,
                onPressed: () => _cancel(tk),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _queueStat(String label, String value, String small, bool highlight,
      {String? sup}) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 4),
        decoration: highlight
            ? BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(12),
                boxShadow: shadowSm,
              )
            : null,
        child: Column(
          children: [
            Text(label,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 10, color: AppColors.muted)),
            const SizedBox(height: 5),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text.rich(
                TextSpan(children: [
                  TextSpan(
                      text: value,
                      style: const TextStyle(
                          fontSize: 22, fontWeight: FontWeight.w800)),
                  if (sup != null)
                    TextSpan(
                        text: sup,
                        style: const TextStyle(
                            fontSize: 11, fontWeight: FontWeight.w700)),
                ]),
                textDirection: TextDirection.ltr,
              ),
            ),
            const SizedBox(height: 3),
            Text(small,
                style: TextStyle(fontSize: 10, color: AppColors.muted)),
          ],
        ),
      ),
    );
  }

  Widget _timeLabel(String label, String value, CrossAxisAlignment align) =>
      Column(
        crossAxisAlignment: align,
        children: [
          Text(label,
              style: TextStyle(fontSize: 10, color: AppColors.muted)),
          const SizedBox(height: 2),
          Text(value,
              style: const TextStyle(
                  fontSize: 13, fontWeight: FontWeight.w800)),
        ],
      );
}

class _LiveDot extends StatelessWidget {
  const _LiveDot();

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // rebuild when light/dark mode changes
    final l = context.l10n;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: AppColors.success,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.successSoft, width: 2),
          ),
        ),
        const SizedBox(width: 5),
        Text(l.live,
            style: TextStyle(
                color: AppColors.success,
                fontSize: 10,
                fontWeight: FontWeight.w800)),
      ],
    );
  }
}
