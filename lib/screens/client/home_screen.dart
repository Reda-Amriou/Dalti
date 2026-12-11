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
import 'establishment_screen.dart';
import 'scan_join_screen.dart';
import 'ticket_screen.dart';

class HomeScreen extends StatefulWidget {
  final VoidCallback onOpenTickets;
  const HomeScreen({super.key, required this.onOpenTickets});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _query = '';
  EstCategory? _category;
  int? _wilaya;

  bool get _isRushDay {
    final now = DateTime.now();
    return (now.day >= 18 && now.day <= 22) || now.weekday == DateTime.saturday;
  }

  void _pickWilaya() {
    final l = context.l10n;
    final settings = context.read<SettingsCubit>().state;
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
              maxHeight: MediaQuery.of(ctx).size.height * 0.7),
          child: ListView(
            shrinkWrap: true,
            children: [
              ListTile(
                leading: const Icon(Icons.public_rounded),
                title: Text(l.allWilayas),
                trailing: _wilaya == null
                    ? Icon(Icons.check_rounded, color: AppColors.accent)
                    : null,
                onTap: () {
                  setState(() => _wilaya = null);
                  Navigator.pop(ctx);
                },
              ),
              for (final w in kWilayas)
                ListTile(
                  leading: const Icon(Icons.location_on_outlined),
                  title: Text(w.label(settings.lang)),
                  trailing: _wilaya == w.code
                      ? Icon(Icons.check_rounded, color: AppColors.accent)
                      : null,
                  onTap: () {
                    setState(() => _wilaya = w.code);
                    Navigator.pop(ctx);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _chip(String label, bool selected, VoidCallback onTap,
      {IconData? icon}) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 7),
      child: Material(
        color: selected ? AppColors.accentSoft : AppColors.surface,
        shape: StadiumBorder(
            side: BorderSide(
                color: selected ? Colors.transparent : AppColors.line)),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon,
                      size: 15,
                      color: selected ? AppColors.accent : AppColors.muted),
                  const SizedBox(width: 5),
                ],
                Text(label,
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight:
                            selected ? FontWeight.w700 : FontWeight.w500,
                        color: selected ? AppColors.accent : AppColors.muted)),
              ],
            ),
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
    final auth = context.watch<AuthCubit>().state;
    final settings = context.watch<SettingsCubit>().state;
    final q = _query.toLowerCase();
    final list = lines.establishments.where((e) {
      if (_category != null && e.category != _category) return false;
      if (_wilaya != null && e.wilayaCode != _wilaya) return false;
      if (q.isEmpty) return true;
      final w = wilayaByCode(e.wilayaCode);
      return e.name.toLowerCase().contains(q) ||
          e.commune.toLowerCase().contains(q) ||
          w.name.toLowerCase().contains(q) ||
          w.nameAr.contains(_query);
    }).toList()
      ..sort((a, b) => a.distanceKm.compareTo(b.distanceKm));
    final active = lines.activeTickets;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
        children: [
          // Header: greeting + avatar
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Eyebrow('${l.hello}, ${auth.firstName}'),
                    const SizedBox(height: 5),
                    Text(l.homeQuestion,
                        style: const TextStyle(
                            fontSize: 24,
                            height: 1.2,
                            letterSpacing: -0.8,
                            fontWeight: FontWeight.w800)),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              InitialsAvatar(auth.displayName),
            ],
          ),
          const SizedBox(height: 22),
          // Search
          TextField(
            onChanged: (v) => setState(() => _query = v),
            decoration: inputDeco(l.searchHint, icon: Icons.search_rounded)
                .copyWith(fillColor: AppColors.bg),
          ),
          const SizedBox(height: 10),
          // Scan an establishment QR code to join its line directly
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
            onTap: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => const ScanJoinScreen())),
            child: Row(
              children: [
                const IconBox(Icons.qr_code_scanner_rounded, size: 38),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l.scanEntryTitle,
                          style: const TextStyle(
                              fontSize: 14, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 3),
                      Text(l.scanEntrySub,
                          style: TextStyle(
                              fontSize: 12, color: AppColors.muted)),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: AppColors.muted),
              ],
            ),
          ),
          // Active ticket(s)
          for (final tk in active) ...[
            const SizedBox(height: 18),
            ActiveTicketCard(ticket: tk),
          ],
          // Rush-day insight (post offices: 18 → 22 of the month & Saturdays)
          if (_isRushDay || _category == EstCategory.post) ...[
            const SizedBox(height: 18),
            InfoNote('${l.rushTitle} — ${l.rushBody}',
                icon: Icons.groups_outlined, tone: Tone.warning),
          ],
          SectionHeading(
            overline: l.aroundYou,
            title: l.institutions,
            action: TextButton(
              onPressed: () => _pickWilaya(),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.location_on_outlined, size: 16),
                  const SizedBox(width: 3),
                  Text(_wilaya == null
                      ? l.allWilayas
                      : wilayaByCode(_wilaya!).label(settings.lang)),
                ],
              ),
            ),
          ),
          // Category chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _chip(l.catAll, _category == null,
                    () => setState(() => _category = null)),
                for (final c in EstCategory.values)
                  _chip(l.byKey(categoryKey(c)), _category == c,
                      () => setState(() => _category = c),
                      icon: categoryIcon(c)),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Text('${list.length} ${l.results}',
                  style:
                      TextStyle(fontSize: 11, color: AppColors.muted)),
              const Spacer(),
              Text(l.sortedDistance,
                  style:
                      TextStyle(fontSize: 11, color: AppColors.muted)),
            ],
          ),
          const SizedBox(height: 10),
          if (list.isEmpty)
            EmptyState(icon: Icons.search_off_rounded, title: l.noResults)
          else
            for (final e in list)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: EstablishmentCard(est: e),
              ),
        ],
      ),
    );
  }
}

/// Institution card (as in the Figma design).
class EstablishmentCard extends StatelessWidget {
  final Establishment est;
  const EstablishmentCard({super.key, required this.est});

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // rebuild when light/dark mode changes
    final l = context.l10n;
    final lines = context.watch<LinesCubit>().state;
    final settings = context.watch<SettingsCubit>().state;
    final w = wilayaByCode(est.wilayaCode);
    final status = lines.estStatus(est.id);
    final waiting = lines.totalWaiting(est.id);
    final wait = lines.bestWaitMinutes(est.id);
    void open() => Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => EstablishmentScreen(estId: est.id)));
    return AppCard(
      onTap: open,
      child: Row(
        children: [
          IconBox(categoryIcon(est.category)),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(est.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 14, fontWeight: FontWeight.w700)),
                    ),
                    const SizedBox(width: 8),
                    QueueStatusPill(status),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                    '${l.byKey(categorySingularKey(est.category))} · ${est.commune}, ${settings.lang == 'ar' ? w.nameAr : w.name}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style:
                        TextStyle(color: AppColors.muted, fontSize: 12)),
                const SizedBox(height: 9),
                Wrap(
                  spacing: 14,
                  runSpacing: 4,
                  children: [
                    _meta(Icons.people_outline_rounded,
                        '$waiting ${l.persons}'),
                    _meta(Icons.schedule_rounded, '~$wait ${l.min}'),
                    _meta(Icons.near_me_outlined,
                        '${est.distanceKm.toStringAsFixed(1)} ${l.km}'),
                    _meta(Icons.star_outline_rounded,
                        est.rating.toStringAsFixed(1)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _meta(IconData icon, String text) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: AppColors.muted),
          const SizedBox(width: 4),
          Text(text,
              style: TextStyle(fontSize: 11, color: AppColors.muted)),
        ],
      );
}

/// Navy "active ticket" card (home screen), live-updated.
class ActiveTicketCard extends StatelessWidget {
  final Ticket ticket;
  const ActiveTicketCard({super.key, required this.ticket});

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // rebuild when light/dark mode changes
    final l = context.l10n;
    final lines = context.watch<LinesCubit>().state;
    final settings = context.watch<SettingsCubit>().state;
    final e = lines.est(ticket.estId);
    final service = e.service(ticket.serviceId);
    final called = ticket.status == TicketStatus.called;
    final ahead = lines.peopleAhead(ticket);
    final wait = lines.ticketWaitMinutes(ticket);
    final progress = lines.ticketProgress(ticket);
    const white60 = Color(0xADFFFFFF);

    Widget glance(String label, String value, String? small) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(color: white60, fontSize: 11)),
            const SizedBox(height: 4),
            Text.rich(TextSpan(children: [
              TextSpan(
                  text: value,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.w800)),
              if (small != null)
                TextSpan(
                    text: small,
                    style: const TextStyle(color: white60, fontSize: 12)),
            ])),
          ],
        );

    return Material(
      color: called ? AppColors.success : AppColors.navy,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).push(MaterialPageRoute(
            builder: (_) => TicketScreen(ticketId: ticket.id))),
        child: Stack(
          children: [
            // Decorative ring (top corner), as in the design.
            PositionedDirectional(
              top: -55,
              end: -50,
              child: Container(
                width: 140,
                height: 140,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                      color: Colors.white.withValues(alpha: 0.05), width: 28),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Eyebrow(l.yourActiveTicket, color: white60),
                            const SizedBox(height: 5),
                            Text(
                              called
                                  ? l.statusCalled
                                  : (ahead <= settings.alertThreshold
                                      ? l.soonCalled
                                      : l.statusWaiting),
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700),
                            ),
                          ],
                        ),
                      ),
                      StatusPill(
                          called ? l.pillCalled : l.pillWaiting,
                          tone: called ? Tone.success : Tone.warning,
                          onDark: called),
                    ],
                  ),
                  const SizedBox(height: 22),
                  Row(
                    children: [
                      Expanded(
                          flex: 12,
                          child: glance(l.yourNumber, ticket.code, null)),
                      _divider(),
                      Expanded(
                          flex: 10,
                          child: glance(l.position, '${ahead + 1}',
                              l.ordinalSuffix)),
                      _divider(),
                      Expanded(
                          flex: 12,
                          child: glance(
                              l.estTime, '~$wait', ' ${l.min}')),
                    ],
                  ),
                  const SizedBox(height: 16),
                  ProgressBar(
                      value: progress,
                      track: Colors.white.withValues(alpha: 0.16),
                      color: called ? Colors.white : AppColors.accent),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                            '${e.name} · ${loc(service.label, settings.lang)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style:
                                const TextStyle(color: white60, fontSize: 12)),
                      ),
                      Text(l.follow,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w700)),
                      const SizedBox(width: 4),
                      const Icon(Icons.arrow_forward_rounded,
                          color: Colors.white, size: 16),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _divider() => Container(
        width: 1,
        height: 40,
        margin: const EdgeInsetsDirectional.only(end: 14),
        color: Colors.white.withValues(alpha: 0.15),
      );
}
