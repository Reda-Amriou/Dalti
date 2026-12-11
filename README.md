# Dalti — digital waiting lines for Algeria (Flutter)

Dalti digitises physical waiting lines ("la chaîne"). Citizens take a numbered ticket remotely at clinics, post offices, barbershops and restaurants, follow the line live, and get a push notification when their turn ("Dalti") is near. Managers control the line from a dashboard.

## Sprint requirements → where they are

| Requirement | What we built | Code |
|---|---|---|
| **Cubit** | 4 Cubits: `SettingsCubit`, `AuthCubit`, `LinesCubit`, `NotificationsCubit`, provided with `MultiBlocProvider`, read with `context.watch` / `context.read`, `BlocBuilder` / `BlocListener` | `lib/cubits/`, `lib/app.dart` |
| **Local database** | **SQLite (sqflite):** alerts history + offline cache of the last synced data. **shared_preferences:** user preferences (theme, language…) and session | `lib/data/local_db.dart`, `lib/core/prefs.dart` |
| **Localisation** | FR / AR (RTL) / EN with **ARB files + gen-l10n** (`AppLocalizations`) | `lib/l10n/app_*.arb`, `l10n.yaml` |
| **Backend (partial)** | **Supabase:** PostgreSQL, Row Level Security, SQL functions (RPC), Realtime, Edge Function | `supabase/`, `lib/data/remote.dart` |
| **External services** | Supabase + Firebase | `lib/core/config.dart`, `lib/core/firebase_options.dart` |
| **FCM** | Firebase Cloud Messaging: token saved in Supabase; a database trigger calls the Edge Function `send-turn-alerts`, which sends "Dalti approche !" / "C'est Dalti !" in the user's language | `lib/core/push_service.dart`, `supabase/functions/send-turn-alerts/` |

---

## 1. Run it

Requirements: **Flutter 3.35 or newer** (latest stable recommended: `flutter upgrade`), Android Studio, an Android phone or emulator **with Google Play services** (needed by FCM).

```bash
cd dalti
# 1. Generate the android/ and ios/ folders (lib/ and test/ are kept)
flutter create . --project-name dalti --org dz.dalti --platforms=android,ios
# 2. Packages + generated translations (lib/l10n/app_localizations.dart)
flutter pub get
flutter gen-l10n
# 3. Run
flutter run
```

### Android settings (once, after `flutter create`)

In `android/app/build.gradle.kts` (or `build.gradle`), inside `defaultConfig`, make sure:

```kotlin
minSdk = 23        // Firebase Messaging needs 23 or more (keep it if already higher)
```

In `android/app/src/main/AndroidManifest.xml`, just above `<application`:

```xml
<uses-permission android:name="android.permission.INTERNET"/>
```

The package name must stay **`dz.dalti.dalti`**: it's the Android app registered in Firebase.

### Build the APK (to submit)

```bash
flutter build apk --release
# → build/app/outputs/flutter-apk/app-release.apk
```

Upload `app-release.apk` to Google Drive → Share → **"Anyone with the link"** (or your ENSIA domain) so ENSIA staff can open it.

### Tests and analysis

```bash
flutter analyze
flutter test
```

> **Demo login:** any Algerian mobile number, SMS code **123456**.
> **0555 12 34 56** with "Se connecter" opens the demo account **Amine Meziane**, which already has a booking history in the database.

---

## 2. Demo video script (Sprint 1, no audio)

1. **Welcome** → switch FR / ع / EN (the Arabic UI is right-to-left) → **Créer un compte** → phone → code `123456` → **Client**.
2. **Home**: search, wilaya filter, categories. Open **Algérie Poste — Hydra**.
3. **Retrait CCP** → **Obtenir mon ticket** → live tracker (position, estimated time, QR code).
4. Wait a few seconds: the line moves by itself (demo mode). Show the **"Dalti approche !"** alert, then **"C'est Dalti !"**.
5. **Push notification:** put the app in the background while waiting. The FCM notification appears in the Android notification tray.
6. **Alertes** tab: history read from SQLite. Close and reopen the app: it's still there.
7. **Mon ticket** → History → **Noter** a visit.
8. **Profil**: **Dark mode** (Apparence), language, alert threshold, "Connecté à la base Dalti".
9. **Offline:** turn on airplane mode and restart. The last data comes from the SQLite cache.
10. **Provider:** Profil → Changer de rôle → Gérant → Algérie Poste — Hydra → **Appeler le suivant**, Sauter, Pause, + Client (walk-in) → **Scanner** (check-in) → **Stats**.
11. **Two phones (best demo):** take a ticket as a client on phone A; on phone B (manager of the same place) press "Appeler le suivant". Phone A updates instantly (Realtime) and receives the push (FCM).

---

## 3. Architecture

```
UI (screens, widgets)
   │  context.watch / context.read / BlocBuilder / BlocListener
   ▼
Cubits ───────────────────────────────────────────────────────────────
 SettingsCubit       theme, language, alerts, demo  ─► shared_preferences
 AuthCubit           session, Supabase profile, role ─► shared_preferences + Supabase
 LinesCubit          places, lines, tickets, actions ─► Supabase (RPC + Realtime)
                                                       ─► SQLite cache (offline)
 NotificationsCubit  alerts history                  ─► SQLite
   ▲
 PushService (FCM) ── token ─► Supabase device_tokens
                   ◄─ push ── Edge Function send-turn-alerts ◄─ DB trigger (line moved)
```

```
lib/
├── main.dart              starts prefs, SQLite, Supabase, Firebase, Cubits
├── app.dart               MultiBlocProvider, theme/language, root screen, alert banner
├── cubits/                settings, auth, lines, notifications (Cubit + State)
├── core/                  theme (light/dark), prefs, config, push_service, firebase_options
├── data/                  models, remote (Supabase), local_db (SQLite), dummy_data (offline)
├── l10n/                  app_fr.arb, app_ar.arb, app_en.arb (+ generated app_localizations.dart)
├── widgets/               shared components (cards, pills, metric cards…), alerts texts
└── screens/               auth/, client/, provider/
supabase/
├── migrations/            SQL: schema, functions, dummy data, push tables, trigger
└── functions/send-turn-alerts/   Edge Function (Deno/TypeScript) that sends FCM pushes
test/widget_test.dart      Cubit, preferences and widget tests
```

### Database (Supabase project "Dalti")

Tables: `wilayas`, `establishments`, `services`, `queues` (live state of each line), `tickets`, `reviews`, `profiles`, `device_tokens` (FCM).

- **Reads:** public tables, read-only through Row Level Security. `profiles` and `device_tokens` are private.
- **Writes:** only through SQL functions (`book_ticket`, `call_next`, `check_in`…). Each runs as one transaction on the server, so two phones never get the same number.
- **Realtime:** the app listens to `queues` and `tickets`.
- **Push:** a trigger on `queues.now_serving` calls the Edge Function through `pg_net`.

### Local database (SQLite, `dalti.db`)

| Table | Content |
|---|---|
| `notifications` | id, kind (soon/called/served/skipped/push), date, ticket, place, people ahead, read |
| `cache` | last data downloaded from Supabase (JSON), used to open the app offline |

### Security note (MVP)

The SMS code is a demo code (123456), and the SQL functions trust the profile id sent by the app. Fine for a class demo; Supabase's security advisor flags it as a warning. Production: Supabase Auth with phone OTP + `auth.uid()` in the functions.
