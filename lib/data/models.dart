// Data models for Dalti. Everything is in memory (dummy data) for the MVP.

enum UserRole { client, provider }

/// Named EstCategory (not Category) to avoid a clash with Flutter's
/// `Category` annotation exported by package:flutter/foundation.dart.
enum EstCategory { clinic, post, barber, restaurant }

enum QueueStatus { open, paused, closed }

enum EntryStatus { waiting, called }

enum TicketStatus { waiting, called, served, skipped, cancelled, scheduled }

/// Returns the label in the current language, falling back to French.
String loc(Map<String, String> labels, String lang) =>
    labels[lang] ?? labels['fr'] ?? labels.values.first;

class Wilaya {
  final int code;
  final String name;
  final String nameAr;
  const Wilaya(this.code, this.name, this.nameAr);

  String label(String lang) =>
      '${code.toString().padLeft(2, '0')} · ${lang == 'ar' ? nameAr : name}';
}

class ServiceType {
  final String id;
  final String prefix; // letter printed on the ticket, e.g. "A" -> A-042
  final Map<String, String> label;
  final int avgMinutes; // average service time per client
  final String? remoteId; // uuid of the row in Supabase (null offline)
  const ServiceType({
    required this.id,
    required this.prefix,
    required this.label,
    required this.avgMinutes,
    this.remoteId,
  });
}

class Review {
  final String author;
  final int rating; // 1..5
  final String comment;
  final DateTime date;
  const Review(this.author, this.rating, this.comment, this.date);
}

class Establishment {
  final String id;
  final String name;
  final EstCategory category;
  final int wilayaCode;
  final String commune;
  final String address;
  final String phone;
  final double distanceKm;
  final List<ServiceType> services;
  final bool acceptsAppointments;
  final List<Review> reviews;

  Establishment({
    required this.id,
    required this.name,
    required this.category,
    required this.wilayaCode,
    required this.commune,
    required this.address,
    required this.phone,
    required this.distanceKm,
    required this.services,
    this.acceptsAppointments = false,
    List<Review>? reviews,
  }) : reviews = reviews ?? [];

  double get rating {
    if (reviews.isEmpty) return 0;
    final total = reviews.fold<int>(0, (sum, r) => sum + r.rating);
    return total / reviews.length;
  }

  ServiceType service(String serviceId) =>
      services.firstWhere((s) => s.id == serviceId);
}

/// One person waiting in a queue (online ticket or walk-in added at the desk).
class QueueEntry {
  final int number;
  final String clientName;
  final bool isWalkIn;
  final bool isPriority;
  final String? ticketId; // set when the entry belongs to an app ticket
  EntryStatus status;
  bool checkedIn;

  QueueEntry({
    required this.number,
    required this.clientName,
    this.isWalkIn = false,
    this.isPriority = false,
    this.ticketId,
    this.status = EntryStatus.waiting,
    this.checkedIn = false,
  });
}

/// Live state of one service line (= one counter / guichet) of an establishment.
class QueueState {
  final String estId;
  final String serviceId;
  int nowServing; // last number called (0 = nobody yet)
  int lastIssued; // last number given out
  QueueStatus status;
  int servedToday;
  int skippedToday;
  final List<QueueEntry> entries; // waiting + currently called

  QueueState({
    required this.estId,
    required this.serviceId,
    required this.nowServing,
    required this.lastIssued,
    this.status = QueueStatus.open,
    this.servedToday = 0,
    this.skippedToday = 0,
    List<QueueEntry>? entries,
  }) : entries = entries ?? [];

  String get key => '$estId|$serviceId';

  QueueEntry? get current {
    for (final e in entries) {
      if (e.status == EntryStatus.called) return e;
    }
    return null;
  }

  int get waitingCount =>
      entries.where((e) => e.status == EntryStatus.waiting).length;
}

class Ticket {
  final String id;
  final String estId;
  final String serviceId;
  final int number;
  final String code; // e.g. A-042
  final DateTime createdAt;
  final bool isPriority;
  final DateTime? appointmentAt;
  final int initialAhead; // people ahead when booked (for the progress ring)
  TicketStatus status;
  bool checkedIn;
  bool alertedSoon;
  int? rating;

  Ticket({
    required this.id,
    required this.estId,
    required this.serviceId,
    required this.number,
    required this.code,
    required this.createdAt,
    required this.initialAhead,
    this.isPriority = false,
    this.appointmentAt,
    this.status = TicketStatus.waiting,
    this.checkedIn = false,
    this.alertedSoon = false,
  });

  bool get isActive =>
      status == TicketStatus.waiting ||
      status == TicketStatus.called ||
      status == TicketStatus.scheduled;

  /// Content encoded in the QR code shown at the venue.
  String get qrPayload => 'DALTI|$id|$estId|$code';
}

/// What an alert is about. Texts are built in the UI from the ARB files,
/// so they follow the current language.
enum NotifKind { soon, called, served, skipped, push }

/// An alert shown to the client (stored in the local SQLite database).
class AppNotification {
  final int? id; // local database id
  final NotifKind kind;
  final DateTime at;
  final String? ticketId;
  final String? ticketCode;
  final String? place;
  final int? ahead;
  final String? title; // only for push messages (already translated by the server)
  final String? body;
  bool read;

  AppNotification({
    this.id,
    required this.kind,
    required this.at,
    this.ticketId,
    this.ticketCode,
    this.place,
    this.ahead,
    this.title,
    this.body,
    this.read = false,
  });

  AppNotification copyWith({int? id, bool? read}) => AppNotification(
        id: id ?? this.id,
        kind: kind,
        at: at,
        ticketId: ticketId,
        ticketCode: ticketCode,
        place: place,
        ahead: ahead,
        title: title,
        body: body,
        read: read ?? this.read,
      );

  Map<String, Object?> toRow() => {
        'kind': kind.name,
        'at': at.millisecondsSinceEpoch,
        'ticket_id': ticketId,
        'ticket_code': ticketCode,
        'place': place,
        'ahead': ahead,
        'title': title,
        'body': body,
        'is_read': read ? 1 : 0,
      };

  factory AppNotification.fromRow(Map<String, Object?> r) => AppNotification(
        id: r['id'] as int?,
        kind: NotifKind.values.byName(r['kind'] as String),
        at: DateTime.fromMillisecondsSinceEpoch(r['at'] as int),
        ticketId: r['ticket_id'] as String?,
        ticketCode: r['ticket_code'] as String?,
        place: r['place'] as String?,
        ahead: r['ahead'] as int?,
        title: r['title'] as String?,
        body: r['body'] as String?,
        read: (r['is_read'] as int? ?? 0) == 1,
      );
}

/// Business errors raised by the app logic; translated in the UI.
class DaltiFailure implements Exception {
  final String code; // closed | paused | duplicate | slot | network
  const DaltiFailure(this.code);
  @override
  String toString() => 'DaltiFailure($code)';
}
