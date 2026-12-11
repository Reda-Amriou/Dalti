import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import 'models.dart';

/// Everything loaded from Supabase in one refresh.
class RemoteSnapshot {
  final List<Establishment> establishments;
  final List<QueueState> queues;
  final List<Ticket> myTickets;
  const RemoteSnapshot(this.establishments, this.queues, this.myTickets);
}

/// Error coming from the database, with the code raised by the SQL functions
/// (QUEUE_CLOSED, QUEUE_PAUSED, DUPLICATE_TICKET, …) or 'NETWORK'.
class RemoteError implements Exception {
  final String code;
  RemoteError(this.code);
  @override
  String toString() => 'RemoteError($code)';
}

/// Data layer for the Supabase project "Dalti".
///
/// Reads use the public tables (protected by Row Level Security, read-only).
/// Writes go through SQL functions (RPC) that run atomically on the server,
/// e.g. `book_ticket` locks the line so two people never get the same number.
class DaltiRemote {
  DaltiRemote(this.client);

  final SupabaseClient client;
  RealtimeChannel? _channel;

  // ------------------------------------------------------------------ reads

  /// Downloads everything the app shows, as raw rows (JSON-compatible, so
  /// they can be cached in the local SQLite database).
  Future<Map<String, dynamic>> fetchRaw({String? profileId}) async {
    try {
      final results = await Future.wait<List<Map<String, dynamic>>>([
        client.from('establishments').select(),
        client.from('services').select().order('sort_order'),
        client.from('queues').select(),
        client
            .from('tickets')
            .select()
            .inFilter('status', ['waiting', 'called']).order('number'),
        client
            .from('reviews')
            .select()
            .order('created_at', ascending: false),
        if (profileId != null)
          client
              .from('tickets')
              .select()
              .eq('profile_id', profileId)
              .order('created_at'),
      ]);
      return {
        'profile_id': profileId,
        'establishments': results[0],
        'services': results[1],
        'queues': results[2],
        'live_tickets': results[3],
        'reviews': results[4],
        'my_tickets': profileId != null ? results[5] : <Map<String, dynamic>>[],
      };
    } on PostgrestException catch (e) {
      throw RemoteError(_codeOf(e.message));
    } catch (e) {
      throw RemoteError('NETWORK');
    }
  }

  Future<RemoteSnapshot> load({String? profileId}) async =>
      buildSnapshot(await fetchRaw(profileId: profileId));

  /// Turns raw rows (fresh or from the local cache) into app models.
  static RemoteSnapshot buildSnapshot(Map<String, dynamic> raw) {
    List<Map<String, dynamic>> rows(String k) => [
          for (final r in (raw[k] as List? ?? const []))
            Map<String, dynamic>.from(r as Map)
        ];
    return _build(
      estRows: rows('establishments'),
      serviceRows: rows('services'),
      queueRows: rows('queues'),
      liveTicketRows: rows('live_tickets'),
      reviewRows: rows('reviews'),
      myTicketRows: rows('my_tickets'),
      profileId: raw['profile_id'] as String?,
    );
  }

  static RemoteSnapshot _build({
    required List<Map<String, dynamic>> estRows,
    required List<Map<String, dynamic>> serviceRows,
    required List<Map<String, dynamic>> queueRows,
    required List<Map<String, dynamic>> liveTicketRows,
    required List<Map<String, dynamic>> reviewRows,
    required List<Map<String, dynamic>> myTicketRows,
    String? profileId,
  }) {
    // services grouped by establishment, and uuid -> service lookup
    final servicesByEst = <String, List<ServiceType>>{};
    final serviceById = <String, ({String estId, ServiceType s})>{};
    for (final r in serviceRows) {
      final s = ServiceType(
        id: r['code'] as String,
        prefix: r['prefix'] as String,
        avgMinutes: (r['avg_minutes'] as num).toInt(),
        remoteId: r['id'] as String,
        label: {
          'fr': r['label_fr'] as String,
          'ar': r['label_ar'] as String,
          'en': r['label_en'] as String,
        },
      );
      final estId = r['establishment_id'] as String;
      servicesByEst.putIfAbsent(estId, () => []).add(s);
      serviceById[s.remoteId!] = (estId: estId, s: s);
    }

    final reviewsByEst = <String, List<Review>>{};
    for (final r in reviewRows) {
      reviewsByEst.putIfAbsent(r['establishment_id'] as String, () => []).add(
            Review(
              r['author_name'] as String,
              (r['rating'] as num).toInt(),
              r['comment'] as String? ?? '',
              DateTime.parse(r['created_at'] as String).toLocal(),
            ),
          );
    }

    final establishments = [
      for (final r in estRows)
        Establishment(
          id: r['id'] as String,
          name: r['name'] as String,
          category: EstCategory.values.byName(r['category'] as String),
          wilayaCode: (r['wilaya_code'] as num).toInt(),
          commune: r['commune'] as String,
          address: r['address'] as String,
          phone: r['phone'] as String? ?? '',
          distanceKm: (r['distance_km'] as num).toDouble(),
          acceptsAppointments: r['accepts_appointments'] as bool? ?? false,
          services: servicesByEst[r['id']] ?? const [],
          reviews: reviewsByEst[r['id']] ?? [],
        ),
    ]..sort((a, b) => int.parse(a.id.substring(1)).compareTo(int.parse(b.id.substring(1))));

    // live lines
    final queueByService = <String, QueueState>{};
    for (final r in queueRows) {
      final info = serviceById[r['service_id']];
      if (info == null) continue;
      queueByService[r['service_id'] as String] = QueueState(
        estId: info.estId,
        serviceId: info.s.id,
        nowServing: (r['now_serving'] as num).toInt(),
        lastIssued: (r['last_issued'] as num).toInt(),
        status: QueueStatus.values.byName(r['status'] as String),
        servedToday: (r['served_today'] as num).toInt(),
        skippedToday: (r['skipped_today'] as num).toInt(),
      );
    }
    for (final r in liveTicketRows) {
      if (r['appointment_at'] != null) continue;
      final q = queueByService[r['service_id']];
      if (q == null) continue;
      final mine = profileId != null && r['profile_id'] == profileId;
      q.entries.add(QueueEntry(
        number: (r['number'] as num).toInt(),
        clientName: r['client_name'] as String,
        isWalkIn: r['channel'] == 'walk_in',
        isPriority: r['is_priority'] as bool? ?? false,
        ticketId: mine ? r['id'] as String : null,
        status: r['status'] == 'called' ? EntryStatus.called : EntryStatus.waiting,
        checkedIn: r['checked_in'] as bool? ?? false,
      ));
    }

    final myTickets = <Ticket>[];
    for (final r in myTicketRows) {
      final info = serviceById[r['service_id']];
      if (info == null) continue;
      final appointment = r['appointment_at'] as String?;
      myTickets.add(Ticket(
        id: r['id'] as String,
        estId: info.estId,
        serviceId: info.s.id,
        number: (r['number'] as num).toInt(),
        code: r['code'] as String,
        createdAt: DateTime.parse(r['created_at'] as String).toLocal(),
        initialAhead: (r['initial_ahead'] as num).toInt(),
        isPriority: r['is_priority'] as bool? ?? false,
        appointmentAt: appointment == null ? null : DateTime.parse(appointment).toLocal(),
        status: TicketStatus.values.byName(r['status'] as String),
        checkedIn: r['checked_in'] as bool? ?? false,
      )..rating = (r['rating'] as num?)?.toInt());
    }

    return RemoteSnapshot(establishments, queueByService.values.toList(), myTickets);
  }

  // ------------------------------------------------------------------ writes

  Future<dynamic> _rpc(String fn, Map<String, dynamic> params) async {
    try {
      return await client.rpc(fn, params: params);
    } on PostgrestException catch (e) {
      throw RemoteError(_codeOf(e.message));
    } catch (e) {
      throw RemoteError('NETWORK');
    }
  }

  static String _codeOf(String message) {
    const known = [
      'QUEUE_CLOSED', 'QUEUE_PAUSED', 'DUPLICATE_TICKET', 'PROFILE_NOT_FOUND',
      'SERVICE_NOT_FOUND', 'TICKET_NOT_FOUND', 'SLOT_IN_PAST', 'NOT_SERVED',
    ];
    for (final k in known) {
      if (message.contains(k)) return k;
    }
    return 'SERVER';
  }

  /// Creates or finds the profile of this phone number.
  /// Returns its id and the full name stored in the database.
  Future<({String id, String fullName})> upsertProfile(String phone, String fullName) async {
    final r = await _rpc('upsert_profile', {'p_phone': phone, 'p_full_name': fullName}) as Map;
    return (id: r['id'] as String, fullName: r['full_name'] as String);
  }

  Future<void> setRole(String profileId, String role, {String? establishmentId}) =>
      _rpc('set_profile_role', {
        'p_profile_id': profileId,
        'p_role': role,
        'p_establishment_id': establishmentId,
      });

  /// Returns the new ticket id.
  Future<String> bookTicket(String profileId, String serviceUuid, bool priority) async {
    final r = await _rpc('book_ticket', {
      'p_profile_id': profileId,
      'p_service_id': serviceUuid,
      'p_priority': priority,
    });
    return (r as Map)['id'] as String;
  }

  Future<String> bookAppointment(String profileId, String serviceUuid, DateTime at) async {
    final r = await _rpc('book_appointment', {
      'p_profile_id': profileId,
      'p_service_id': serviceUuid,
      'p_at': at.toUtc().toIso8601String(),
    });
    return (r as Map)['id'] as String;
  }

  Future<void> cancelTicket(String ticketId, String profileId) =>
      _rpc('cancel_ticket', {'p_ticket_id': ticketId, 'p_profile_id': profileId});

  Future<void> callNext(String serviceUuid, {bool skipCurrent = false}) =>
      _rpc('call_next', {'p_service_id': serviceUuid, 'p_skip_current': skipCurrent});

  Future<void> setQueueStatus(String serviceUuid, QueueStatus status) =>
      _rpc('set_queue_status', {'p_service_id': serviceUuid, 'p_status': status.name});

  /// Returns the ticket code (e.g. A-043).
  Future<String> addWalkIn(String serviceUuid, String name) async {
    final r = await _rpc('add_walk_in', {'p_service_id': serviceUuid, 'p_client_name': name});
    return (r as Map)['code'] as String;
  }

  /// Returns 'valid', 'already' or 'invalid'.
  Future<String> checkIn(String establishmentId, String input) async {
    final r = await _rpc('check_in', {'p_establishment_id': establishmentId, 'p_input': input});
    return r as String;
  }

  Future<void> rateTicket(String ticketId, String profileId, int rating, String comment) =>
      _rpc('rate_ticket', {
        'p_ticket_id': ticketId,
        'p_profile_id': profileId,
        'p_rating': rating,
        'p_comment': comment,
      });

  /// Saves this phone's FCM token so the server can send it push alerts.
  Future<void> registerDeviceToken(
          String profileId, String token, String lang, String platform) =>
      _rpc('register_device_token', {
        'p_profile_id': profileId,
        'p_token': token,
        'p_lang': lang,
        'p_platform': platform,
      });

  Future<void> unregisterDeviceToken(String token) =>
      _rpc('unregister_device_token', {'p_token': token});

  // --------------------------------------------------------------- realtime

  /// Calls [onChange] whenever a line or a ticket changes in the database.
  void subscribe(void Function() onChange) {
    _channel?.unsubscribe();
    _channel = client
        .channel('dalti-live')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'queues',
          callback: (_) => onChange(),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'tickets',
          callback: (_) => onChange(),
        )
        .subscribe();
  }

  Future<void> dispose() async {
    await _channel?.unsubscribe();
  }
}
