import '../data/models.dart';
import '../l10n/app_localizations.dart';

/// Title of an alert in the current language.
String notifTitle(AppLocalizations l, AppNotification n) => switch (n.kind) {
      NotifKind.soon => l.alertSoonTitle,
      NotifKind.called => l.alertCalledTitle,
      NotifKind.served => l.statusServed,
      NotifKind.skipped => l.statusSkipped,
      NotifKind.push => n.title ?? 'Dalti',
    };

/// Body of an alert in the current language.
String notifBody(AppLocalizations l, AppNotification n) => switch (n.kind) {
      NotifKind.soon => l.alertSoonBody(n.ahead ?? 0, n.place ?? ''),
      NotifKind.called => l.alertCalledBody(n.ticketCode ?? ''),
      NotifKind.served => l.alertServedBody(n.place ?? ''),
      NotifKind.skipped => l.alertSkippedBody(n.ticketCode ?? ''),
      NotifKind.push => n.body ?? '',
    };
