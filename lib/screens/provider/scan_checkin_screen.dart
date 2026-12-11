import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../cubits/lines_cubit.dart';
import '../../cubits/auth_cubit.dart';
import '../../l10n/l10n.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../widgets/common.dart';

/// Provider verifies a client's ticket at arrival (QR or code) to block fake
/// tickets. MVP: the camera scan is simulated by tapping an expected client.
class ScanCheckinScreen extends StatefulWidget {
  const ScanCheckinScreen({super.key});

  @override
  State<ScanCheckinScreen> createState() => _ScanCheckinScreenState();
}

class _ScanCheckinScreenState extends State<ScanCheckinScreen> {
  final _code = TextEditingController();
  String? _result; // 'valid' | 'already' | 'invalid'
  String _lastCode = '';

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _verify(String input) async {
    final auth = context.read<AuthCubit>().state;
    final code = input.trim().toUpperCase();
    String? result;
    await runAction(context, () async {
      result = await context.read<LinesCubit>().checkIn(auth.managedEstId, input);
    });
    if (!mounted || result == null) return;
    setState(() {
      _lastCode = code;
      _result = result;
    });
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // rebuild when light/dark mode changes
    final l = context.l10n;
    final lines = context.watch<LinesCubit>().state;
    final auth = context.watch<AuthCubit>().state;
    final est = lines.est(auth.managedEstId);
    // Online clients (app tickets or seeded online entries) not yet checked in.
    final expected = <(String, QueueEntry)>[];
    for (final q in lines.queuesOf(est.id)) {
      for (final e in q.entries) {
        if (!e.isWalkIn && !e.checkedIn) {
          expected.add((lines.codeFor(est.id, q.serviceId, e.number), e));
        }
      }
    }

    Widget? resultCard;
    if (_result != null) {
      final (tone, icon, text) = switch (_result) {
        'valid' => (Tone.success, Icons.verified_rounded, l.validTicket),
        'already' => (Tone.warning, Icons.info_outline_rounded, l.alreadyChecked),
        _ => (Tone.danger, Icons.gpp_bad_outlined, l.invalidTicket),
      };
      resultCard = Container(
        margin: const EdgeInsets.only(top: 14),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: toneSoft(tone),
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: Row(
          children: [
            Icon(icon, color: toneColor(tone), size: 30),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_lastCode,
                      style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: toneColor(tone))),
                  const SizedBox(height: 2),
                  Text(text, style: TextStyle(color: toneColor(tone))),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 28),
        children: [
          PageHeader(eyebrow: est.name, title: l.scanTitle),
          Text(l.scanSub,
              style: TextStyle(
                  fontSize: 13, height: 1.5, color: AppColors.muted)),
          const SizedBox(height: 16),
          Container(
            height: 170,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.lg),
              gradient: const RadialGradient(
                center: Alignment(0, -0.2),
                radius: 1,
                colors: [Color(0xFF35445A), Color(0xFF192638), Color(0xFF0B1220)],
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.qr_code_scanner_rounded,
                    size: 60, color: Colors.white.withValues(alpha: 0.6)),
                const SizedBox(height: 10),
                Text(l.cameraNote,
                    style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.7),
                        fontSize: 12)),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Directionality(
                  textDirection: TextDirection.ltr,
                  child: TextField(
                    controller: _code,
                    textCapitalization: TextCapitalization.characters,
                    decoration: inputDeco(l.scanHint,
                        icon: Icons.confirmation_number_outlined),
                    onSubmitted: (v) => _verify(v),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                height: 52,
                child: FilledButton(
                  onPressed: () => _verify(_code.text),
                  child: Text(l.verifyTicket),
                ),
              ),
            ],
          ),
          if (resultCard != null) resultCard,
          SectionHeading(
              title: l.expectedArrivals,
              action: Text('${expected.length}',
                  style: TextStyle(
                      fontWeight: FontWeight.w800, color: AppColors.accent))),
          if (expected.isEmpty)
            Text(l.nobody, style: TextStyle(color: AppColors.muted))
          else
            GroupedList(
              children: [
                for (final (code, e) in expected)
                  Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 58,
                          child: Text(code,
                              textDirection: TextDirection.ltr,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w800, fontSize: 13)),
                        ),
                        Expanded(
                          child: Text(e.clientName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 13)),
                        ),
                        TextButton.icon(
                          onPressed: () => _verify(code),
                          icon: const Icon(Icons.qr_code_scanner_rounded,
                              size: 18),
                          label: Text(l.simulateScan),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
