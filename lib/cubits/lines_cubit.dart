import 'dart:async';
import 'dart:math';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/dummy_data.dart';
import '../data/local_db.dart';
import '../data/models.dart';
import '../data/remote.dart';
import 'auth_cubit.dart';
import 'notifications_cubit.dart';
import 'settings_cubit.dart';

/// Everything about places and waiting lines, as one immutable snapshot.
/// A new [LinesState] is emitted every time something changes, so the
/// widgets listening with `context.watch<LinesCubit>()` rebuild.
class LinesState {
  final List<Establishment> establishments;
  final Map<String, QueueState> queues; // key: "estId|serviceId"
  final List<Ticket> tickets; // the signed-in user's tickets
  final bool online; // data comes live from Supabase
  final bool connecting;
  final bool hasRemote; // Supabase is configured
  final bool fromCache; // offline, showing the last synced data (SQLite)
  final DateTime? syncedAt;
  final int revision;

  const LinesState({
    required this.establishments,
    required this.queues,
    required this.tickets,
    this.online = false,
    this.connecting = false,
    this.hasRemote = false,
    this.fromCache = false,
    this.syncedAt,
    this.revision = 0,
  });

  // ------------------------------------------------------------- queries

  Establishment est(String id) => establishments.firstWhere((e) => e.id == id);

  QueueState queue(String estId, String serviceId) =>
      queues['$estId|$serviceId']!;

  List<QueueState> queuesOf(String estId) =>
      queues.values.where((q) => q.estId == estId).toList();

  int totalWaiting(String estId) =>
      queuesOf(estId).fold(0, (sum, q) => sum + q.waitingCount);

  /// Overall status of an establishment (open if at least one line is open).
  QueueStatus estStatus(String estId) {
    final qs = queuesOf(estId);
    if (qs.any((q) => q.status == QueueStatus.open)) return QueueStatus.open;
    if (qs.any((q) => q.status == QueueStatus.paused)) return QueueStatus.paused;
    return QueueStatus.closed;
  }

  /// Shortest estimated wait (minutes) among the establishment's services.
  int bestWaitMinutes(String estId) {
    final e = est(estId);
    var best = 1 << 30;
    for (final s in e.services) {
      final q = queues['$estId|${s.id}'];
      if (q == null) continue;
      final w = estimateWait(q, s);
      if (w < best) best = w;
    }
    return best == 1 << 30 ? 0 : best;
  }

  int estimateWait(QueueState q, ServiceType s) {
    final current = q.current != null ? 1 : 0;
    return (q.waitingCount * s.avgMinutes) + (current * s.avgMinutes ~/ 2);
  }

  List<Ticket> get activeTickets =>
      tickets.where((t) => t.isActive && t.appointmentAt == null).toList();

  List<Ticket> get appointments =>
      tickets.where((t) => t.status == TicketStatus.scheduled).toList();

  List<Ticket> get history =>
      tickets.where((t) => !t.isActive).toList().reversed.toList();

  Ticket ticket(String id) => tickets.firstWhere((t) => t.id == id);

  bool hasTicket(String id) => tickets.any((t) => t.id == id);

  /// People still in front of this ticket in its line.
  int peopleAhead(Ticket tk) {
    if (tk.status != TicketStatus.waiting) return 0;
    final q = queues['${tk.estId}|${tk.serviceId}'];
    if (q == null) return 0;
    return q.entries
        .where((e) =>
            e.status == EntryStatus.waiting &&
            e.ticketId != tk.id &&
            (e.number < tk.number || (e.isPriority && !tk.isPriority)))
        .length;
  }

  int ticketWaitMinutes(Ticket tk) {
    final s = est(tk.estId).service(tk.serviceId);
    final q = queues['${tk.estId}|${tk.serviceId}'];
    final current = q?.current != null ? s.avgMinutes ~/ 2 : 0;
    return peopleAhead(tk) * s.avgMinutes + current;
  }

  /// 0..1 progress of a ticket from booking to being called.
  double ticketProgress(Ticket tk) {
    if (tk.status == TicketStatus.called || tk.status == TicketStatus.served) {
      return 1;
    }
    if (tk.status != TicketStatus.waiting) return 0;
    final total = tk.initialAhead + 1;
    final done = total - peopleAhead(tk);
    return (done / total).clamp(0.05, 1.0).toDouble();
  }

  String codeFor(String estId, String serviceId, int number) =>
      ticketCode(est(estId).service(serviceId), number);

  static String ticketCode(ServiceType s, int number) =>
      '${s.prefix}-${number.toString().padLeft(3, '0')}';
}

/// Business logic of the lines.
///
/// * **Online:** data comes from Supabase. Every action calls a SQL function
///   (RPC) on the server; Supabase Realtime pushes the changes made by other
///   phones, and the data is reloaded.
/// * **Offline:** the last synced data is read from the local SQLite cache
///   (or the built-in dummy data on the very first launch) and the same rules
///   are applied locally.
class LinesCubit extends Cubit<LinesState> {
  LinesCubit({
    this.remote,
    this.db,
    required this.auth,
    required this.settings,
    required this.notifications,
  }) : super(const LinesState(establishments: [], queues: {}, tickets: [])) {
    _establishments = buildEstablishments();
    for (final q in buildQueues(_establishments)) {
      _queues[q.key] = q;
    }
    if (auth.state.loggedIn) _seedHistory();
    _lastProfile = auth.state.profileId;
    _lastLoggedIn = auth.state.loggedIn;
    _emit();
    _authSub = auth.stream.listen(_onAuthChanged);
    _timer = Timer.periodic(const Duration(seconds: 5), (_) => _tick());
  }

  final DaltiRemote? remote;
  final LocalDb? db;
  final AuthCubit auth;
  final SettingsCubit settings;
  final NotificationsCubit notifications;

  static const _cacheKey = 'snapshot';

  final _rng = Random(7);
  Timer? _timer;
  Timer? _debounce;
  StreamSubscription<AuthState>? _authSub;
  int _ticketSeq = 1000;
  int _revision = 0;

  List<Establishment> _establishments = [];
  final Map<String, QueueState> _queues = {};
  final List<Ticket> _tickets = [];
  final Set<String> _alertedIds = {};
  bool _online = false;
  bool _connecting = false;
  bool _fromCache = false;
  DateTime? _syncedAt;
  String? _lastProfile;
  bool _lastLoggedIn = false;

  bool get _useRemote => remote != null && _online;

  void _emit() {
    if (isClosed) return;
    emit(LinesState(
      establishments: _establishments,
      queues: _queues,
      tickets: List.unmodifiable(_tickets),
      online: _online,
      connecting: _connecting,
      hasRemote: remote != null,
      fromCache: _fromCache,
      syncedAt: _syncedAt,
      revision: ++_revision,
    ));
  }

  // ============================================================ sync

  /// Opens the app quickly from the SQLite cache, then loads live data from
  /// Supabase and starts listening to changes (Realtime).
  Future<void> start() async {
    await _loadCache();
    await connect();
  }

  Future<void> _loadCache() async {
    if (db == null) return;
    try {
      final raw = await db!.readCache(_cacheKey);
      if (raw is! Map) return;
      final data = Map<String, dynamic>.from(raw);
      // The cached tickets belong to whoever was signed in at that time.
      if (data['profile_id'] != auth.state.profileId) {
        data['my_tickets'] = <Map<String, dynamic>>[];
        data['profile_id'] = auth.state.profileId;
      }
      _apply(DaltiRemote.buildSnapshot(data), notify: false);
      _fromCache = true;
      _syncedAt = await db!.cacheDate(_cacheKey);
      _emit();
    } catch (_) {
      // corrupted or old cache: ignore, the dummy data stays
    }
  }

  Future<void> connect() async {
    if (remote == null || _connecting) return;
    _connecting = true;
    _emit();
    try {
      await auth.ensureProfile();
      await _reload();
      _online = true;
      _fromCache = false;
      remote!.subscribe(_scheduleRefresh);
    } on RemoteError {
      _online = false;
    } finally {
      _connecting = false;
      _emit();
    }
  }

  /// Debounced reload, triggered by Supabase Realtime events.
  void _scheduleRefresh() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () async {
      try {
        await _reload();
        _online = true;
      } on RemoteError {
        // keep the last data on screen
      }
      _emit();
    });
  }

  Future<void> _reload() async {
    final raw = await remote!.fetchRaw(profileId: auth.state.profileId);
    _syncedAt = DateTime.now();
    if (db != null) unawaited(db!.saveCache(_cacheKey, raw));
    _apply(DaltiRemote.buildSnapshot(raw));
  }

  void _apply(RemoteSnapshot snap, {bool notify = true}) {
    final previous = {for (final tk in _tickets) tk.id: tk.status};
    _establishments = snap.establishments;
    _queues
      ..clear()
      ..addEntries(snap.queues.map((q) => MapEntry(q.key, q)));
    _tickets
      ..clear()
      ..addAll(snap.myTickets);
    for (final tk in _tickets) {
      tk.alertedSoon = _alertedIds.contains(tk.id);
    }
    if (notify) {
      _alertStatusChanges(previous);
      _checkSoonAlerts();
    }
  }

  void _onAuthChanged(AuthState a) {
    final changed = a.profileId != _lastProfile || a.loggedIn != _lastLoggedIn;
    _lastProfile = a.profileId;
    _lastLoggedIn = a.loggedIn;
    if (!changed) return;
    if (!a.loggedIn) {
      _tickets.clear();
      _alertedIds.clear();
      notifications.clear();
      _emit();
    }
    if (_useRemote) _scheduleRefresh();
  }

  // ============================================================ alerts

  void _alertStatusChanges(Map<String, TicketStatus> previous) {
    for (final tk in _tickets) {
      final before = previous[tk.id];
      if (before == null || before == tk.status) continue;
      final kind = switch (tk.status) {
        TicketStatus.called => NotifKind.called,
        TicketStatus.served => NotifKind.served,
        TicketStatus.skipped => NotifKind.skipped,
        _ => null,
      };
      if (kind == null) continue;
      notifications.add(AppNotification(
        kind: kind,
        at: DateTime.now(),
        ticketId: tk.id,
        ticketCode: tk.code,
        place: _est(tk.estId).name,
      ));
    }
  }

  /// "Dalti approche !" when few people are left ahead (threshold = setting).
  void _checkSoonAlerts() {
    final threshold = settings.state.alertThreshold;
    final view = _view();
    for (final tk in _tickets) {
      if (tk.status != TicketStatus.waiting || tk.alertedSoon) continue;
      final ahead = view.peopleAhead(tk);
      if (ahead <= threshold) {
        tk.alertedSoon = true;
        _alertedIds.add(tk.id);
        notifications.add(AppNotification(
          kind: NotifKind.soon,
          at: DateTime.now(),
          ticketId: tk.id,
          ticketCode: tk.code,
          place: _est(tk.estId).name,
          ahead: ahead,
        ));
      }
    }
  }

  LinesState _view() => LinesState(
      establishments: _establishments, queues: _queues, tickets: _tickets);

  Establishment _est(String id) => _establishments.firstWhere((e) => e.id == id);

  QueueState _queue(String estId, String serviceId) =>
      _queues['$estId|$serviceId']!;

  // ============================================================ server calls

  Future<T> _server<T>(Future<T> Function() call) async {
    try {
      final result = await call();
      await _reload();
      _emit();
      return result;
    } on RemoteError catch (e) {
      throw DaltiFailure(switch (e.code) {
        'QUEUE_CLOSED' => 'closed',
        'QUEUE_PAUSED' => 'paused',
        'DUPLICATE_TICKET' => 'duplicate',
        'SLOT_IN_PAST' => 'slot',
        _ => 'network',
      });
    }
  }

  Future<String> _profileId() async {
    final id = await auth.ensureProfile();
    if (id == null) throw const DaltiFailure('network');
    return id;
  }

  String _serviceUuid(String estId, String serviceId) =>
      _est(estId).service(serviceId).remoteId!;

  // ============================================================ client actions

  /// Takes a ticket now. Throws [DaltiFailure] (closed, paused, duplicate…).
  Future<Ticket> bookTicket(String estId, String serviceId,
      {bool priority = false}) async {
    if (_useRemote) {
      final pid = await _profileId();
      final id = await _server(() =>
          remote!.bookTicket(pid, _serviceUuid(estId, serviceId), priority));
      return state.ticket(id);
    }
    return _localBook(estId, serviceId, priority);
  }

  Future<Ticket> bookAppointment(
      String estId, String serviceId, DateTime at) async {
    if (_useRemote) {
      final pid = await _profileId();
      final id = await _server(() =>
          remote!.bookAppointment(pid, _serviceUuid(estId, serviceId), at));
      return state.ticket(id);
    }
    return _localAppointment(estId, serviceId, at);
  }

  Future<void> cancelTicket(Ticket tk) async {
    if (_useRemote) {
      final pid = await _profileId();
      await _server(() => remote!.cancelTicket(tk.id, pid));
      return;
    }
    _queues['${tk.estId}|${tk.serviceId}']
        ?.entries
        .removeWhere((e) => e.ticketId == tk.id);
    tk.status = TicketStatus.cancelled;
    _emit();
  }

  Future<void> rateTicket(Ticket tk, int stars, String comment) async {
    if (_useRemote) {
      final pid = await _profileId();
      await _server(() => remote!.rateTicket(tk.id, pid, stars, comment));
      return;
    }
    tk.rating = stars;
    _est(tk.estId).reviews.insert(
          0,
          Review(auth.state.displayName, stars,
              comment.trim().isEmpty ? '—' : comment.trim(), DateTime.now()),
        );
    _emit();
  }

  // ============================================================ provider actions

  /// Serves (or skips) the current client and calls the next one.
  /// Priority clients first. Online, the database trigger then sends the
  /// FCM push alerts to the clients concerned.
  Future<void> callNext(String estId, String serviceId,
      {bool skipCurrent = false}) async {
    if (_useRemote) {
      await _server(() => remote!
          .callNext(_serviceUuid(estId, serviceId), skipCurrent: skipCurrent));
      return;
    }
    _localCallNext(estId, serviceId, skipCurrent: skipCurrent);
    _emit();
  }

  Future<void> setQueueStatus(
      String estId, String serviceId, QueueStatus status) async {
    if (_useRemote) {
      await _server(
          () => remote!.setQueueStatus(_serviceUuid(estId, serviceId), status));
      return;
    }
    _queue(estId, serviceId).status = status;
    _emit();
  }

  /// Adds a client without the app ("sur place") and returns the ticket code.
  Future<String> addWalkIn(String estId, String serviceId, String name) async {
    if (_useRemote) {
      return _server(
          () => remote!.addWalkIn(_serviceUuid(estId, serviceId), name));
    }
    final q = _queue(estId, serviceId);
    q.lastIssued++;
    q.entries.add(QueueEntry(
      number: q.lastIssued,
      clientName: name.trim().isEmpty ? 'Sur place #${q.lastIssued}' : name.trim(),
      isWalkIn: true,
      checkedIn: true,
    ));
    _emit();
    return LinesState.ticketCode(_est(estId).service(serviceId), q.lastIssued);
  }

  /// Verifies a ticket at the venue (code or QR payload).
  /// Returns 'valid', 'already' or 'invalid'.
  Future<String> checkIn(String estId, String input) async {
    if (_useRemote) return _server(() => remote!.checkIn(estId, input));
    var code = input.trim().toUpperCase();
    if (code.startsWith('DALTI|')) {
      final parts = code.split('|');
      if (parts.length == 4) code = parts[3];
    }
    for (final q in _queues.values.where((q) => q.estId == estId)) {
      final s = _est(estId).service(q.serviceId);
      for (final e in q.entries) {
        if (LinesState.ticketCode(s, e.number) == code) {
          if (e.checkedIn) return 'already';
          e.checkedIn = true;
          for (final tk in _tickets.where((t) => t.id == e.ticketId)) {
            tk.checkedIn = true;
          }
          _emit();
          return 'valid';
        }
      }
    }
    return 'invalid';
  }

  // ============================================================ offline logic

  Ticket _localBook(String estId, String serviceId, bool priority) {
    final q = _queue(estId, serviceId);
    if (q.status == QueueStatus.closed) throw const DaltiFailure('closed');
    if (q.status == QueueStatus.paused) throw const DaltiFailure('paused');
    if (_tickets.any((tk) => tk.estId == estId && tk.isActive)) {
      throw const DaltiFailure('duplicate');
    }
    final s = _est(estId).service(serviceId);
    q.lastIssued++;
    final number = q.lastIssued;
    final tk = Ticket(
      id: 'T${_ticketSeq++}',
      estId: estId,
      serviceId: serviceId,
      number: number,
      code: LinesState.ticketCode(s, number),
      createdAt: DateTime.now(),
      isPriority: priority,
      initialAhead: q.waitingCount,
    );
    q.entries.add(QueueEntry(
      number: number,
      clientName: auth.state.displayName,
      isPriority: priority,
      ticketId: tk.id,
    ));
    _tickets.add(tk);
    _checkSoonAlerts();
    _emit();
    return tk;
  }

  Ticket _localAppointment(String estId, String serviceId, DateTime at) {
    if (_tickets.any((tk) => tk.estId == estId && tk.isActive)) {
      throw const DaltiFailure('duplicate');
    }
    final s = _est(estId).service(serviceId);
    final number = 100 + _rng.nextInt(800);
    final tk = Ticket(
      id: 'T${_ticketSeq++}',
      estId: estId,
      serviceId: serviceId,
      number: number,
      code: 'RDV-${s.prefix}$number',
      createdAt: DateTime.now(),
      appointmentAt: at,
      initialAhead: 0,
      status: TicketStatus.scheduled,
    );
    _tickets.add(tk);
    _emit();
    return tk;
  }

  void _localCallNext(String estId, String serviceId, {bool skipCurrent = false}) {
    final q = _queue(estId, serviceId);
    final previous = {for (final tk in _tickets) tk.id: tk.status};
    final cur = q.current;
    if (cur != null) {
      q.entries.remove(cur);
      if (skipCurrent) {
        q.skippedToday++;
      } else {
        q.servedToday++;
      }
      for (final tk in _tickets.where((t) => t.id == cur.ticketId)) {
        tk.status = skipCurrent ? TicketStatus.skipped : TicketStatus.served;
      }
    }
    if (q.status == QueueStatus.open) {
      final waiting =
          q.entries.where((e) => e.status == EntryStatus.waiting).toList();
      if (waiting.isNotEmpty) {
        final prio = waiting.where((e) => e.isPriority).toList();
        final next = prio.isNotEmpty ? prio.first : waiting.first;
        next.status = EntryStatus.called;
        q.nowServing = next.number;
        for (final tk in _tickets.where((t) => t.id == next.ticketId)) {
          tk.status = TicketStatus.called;
        }
      }
    }
    _alertStatusChanges(previous);
    _checkSoonAlerts();
  }

  void _seedHistory() {
    final now = DateTime.now();
    final past = [
      ('e3', 'generale', 18, TicketStatus.served, 5, 6),
      ('e1', 'ccp', 42, TicketStatus.served, 4, 12),
      ('e4', 'coupe', 9, TicketStatus.skipped, null, 20),
    ];
    for (final p in past) {
      final s = _est(p.$1).service(p.$2);
      _tickets.add(Ticket(
        id: 'T${_ticketSeq++}',
        estId: p.$1,
        serviceId: p.$2,
        number: p.$3,
        code: LinesState.ticketCode(s, p.$3),
        createdAt: now.subtract(Duration(days: p.$6)),
        initialAhead: 8,
        status: p.$4,
      )..rating = p.$5);
    }
  }

  // ============================================================ demo simulation
  // Makes the demo feel alive: lines where the user waits move forward, and
  // new clients arrive at the line the provider manages.

  /// Stops the simulation timer (used by tests).
  void stopSimulation() => _timer?.cancel();

  Future<void> _tick() async {
    if (!settings.state.demoMode || !auth.state.loggedIn) return;
    if (_useRemote) {
      await _remoteTick();
    } else {
      _localTick();
    }
  }

  Future<void> _remoteTick() async {
    try {
      final touched = <String>{};
      // .toList(): a realtime reload may replace the data during the awaits
      for (final tk in _tickets
          .where((t) =>
              t.appointmentAt == null &&
              (t.status == TicketStatus.waiting ||
                  t.status == TicketStatus.called))
          .toList()) {
        if (!touched.add('${tk.estId}|${tk.serviceId}')) continue;
        final q = _queues['${tk.estId}|${tk.serviceId}'];
        if (q == null || q.status != QueueStatus.open) continue;
        // when it's the user's turn, leave a few seconds to see it
        final chance = tk.status == TicketStatus.called ? 0.3 : 0.55;
        if (_rng.nextDouble() < chance) {
          await remote!.callNext(_serviceUuid(tk.estId, tk.serviceId));
        }
      }
      if (auth.state.role == UserRole.provider) {
        for (final q in _queues.values
            .where((q) => q.estId == auth.state.managedEstId)
            .toList()) {
          if (q.status == QueueStatus.open &&
              q.waitingCount < 14 &&
              _rng.nextDouble() < 0.08) {
            await remote!.addWalkIn(_serviceUuid(q.estId, q.serviceId),
                randomClientName(_rng.nextInt(1000)));
          }
        }
      }
    } on RemoteError {
      // next tick will try again
    }
  }

  void _localTick() {
    var changed = false;
    final provider = auth.state.role == UserRole.provider;
    for (final q in _queues.values.toList()) {
      if (q.status != QueueStatus.open) continue;
      // the provider controls their own line manually
      if (provider && q.estId == auth.state.managedEstId) continue;
      final mine = _tickets.any(
          (tk) => tk.isActive && tk.estId == q.estId && tk.serviceId == q.serviceId);
      if (_rng.nextDouble() < (mine ? 0.55 : 0.2)) {
        final cur = q.current;
        if (cur == null || cur.ticketId == null || _rng.nextDouble() < 0.5) {
          _localCallNext(q.estId, q.serviceId);
          changed = true;
        }
      }
      if (_rng.nextDouble() < 0.12 && q.waitingCount < 14) {
        q.lastIssued++;
        q.entries.add(QueueEntry(
          number: q.lastIssued,
          clientName: randomClientName(q.lastIssued),
          isWalkIn: _rng.nextBool(),
        ));
        changed = true;
      }
    }
    if (provider) {
      for (final q in _queues.values
          .where((q) => q.estId == auth.state.managedEstId)) {
        if (q.status == QueueStatus.open &&
            _rng.nextDouble() < 0.1 &&
            q.waitingCount < 14) {
          q.lastIssued++;
          q.entries.add(QueueEntry(
            number: q.lastIssued,
            clientName: randomClientName(q.lastIssued + 3),
          ));
          changed = true;
        }
      }
    }
    if (changed) _emit();
  }

  @override
  Future<void> close() async {
    _timer?.cancel();
    _debounce?.cancel();
    await _authSub?.cancel();
    await remote?.dispose();
    return super.close();
  }
}
