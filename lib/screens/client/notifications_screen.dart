import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../cubits/notifications_cubit.dart';
import '../../l10n/l10n.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../widgets/alerts.dart';
import '../../widgets/common.dart';
import 'ticket_screen.dart';

/// "Alertes" tab: history of the alerts (in-app + FCM push), read from the
/// local SQLite database through [NotificationsCubit].
class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  (IconData, Tone) _style(NotifKind k) {
    switch (k) {
      case NotifKind.soon:
        return (Icons.schedule_rounded, Tone.warning);
      case NotifKind.called:
        return (Icons.campaign_outlined, Tone.success);
      case NotifKind.skipped:
        return (Icons.error_outline_rounded, Tone.danger);
      case NotifKind.served:
        return (Icons.check_circle_outline_rounded, Tone.accent);
      case NotifKind.push:
        return (Icons.notifications_active_outlined, Tone.accent);
    }
  }

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // rebuild when light/dark mode changes
    final l = context.l10n;
    final notif = context.watch<NotificationsCubit>().state;
    final list = notif.items;
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
        children: [
          PageHeader(
            eyebrow: l.activity,
            title: l.notifications,
            trailing: list.isEmpty
                ? null
                : TextButton(
                    onPressed: context.read<NotificationsCubit>().markAllRead,
                    child: Text(l.markAllRead,
                        style: const TextStyle(fontSize: 12))),
          ),
          if (list.isEmpty)
            EmptyState(
              icon: Icons.notifications_none_rounded,
              title: l.noNotifications,
              subtitle: l.noNotificationsSub,
            )
          else ...[
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  Expanded(child: Eyebrow(l.today)),
                  TextButton(
                    onPressed: context.read<NotificationsCubit>().clear,
                    child: Text(l.clearHistory,
                        style: const TextStyle(fontSize: 12)),
                  ),
                ],
              ),
            ),
            GroupedList(
              children: [
                for (final n in list)
                  InkWell(
                    onTap: n.ticketId == null
                        ? null
                        : () => Navigator.of(context).push(MaterialPageRoute(
                            builder: (_) =>
                                TicketScreen(ticketId: n.ticketId!))),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(15, 16, 15, 16),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Builder(builder: (_) {
                            final (icon, tone) = _style(n.kind);
                            return IconBox(icon,
                                size: 38,
                                color: toneColor(tone),
                                background: toneSoft(tone));
                          }),
                          const SizedBox(width: 13),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    if (!n.read) ...[
                                      Container(
                                        width: 6,
                                        height: 6,
                                        decoration: BoxDecoration(
                                            color: AppColors.accent,
                                            shape: BoxShape.circle),
                                      ),
                                      const SizedBox(width: 6),
                                    ],
                                    Expanded(
                                      child: Text(notifTitle(l, n),
                                          style: const TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w700)),
                                    ),
                                    Text(
                                        _sameDay(n.at, DateTime.now())
                                            ? formatTime(n.at)
                                            : '${formatDate(n.at)} ${formatTime(n.at)}',
                                        style: TextStyle(
                                            fontSize: 10,
                                            color: AppColors.muted)),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(notifBody(l, n),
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
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
