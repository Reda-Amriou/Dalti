# Dalti — Market research & product concept (Algeria)

## 1. The problem
- Waiting in line ("la chaîne") is part of daily life in Algeria: post offices, clinics, administrations, barbers, restaurants.
- Post offices are the most extreme case. They act as the country's de facto bank (CCP accounts, Edahabia card), so they are overcrowded, especially **on Saturdays and from the 18th to the 22nd of each month**, when public salaries and pensions are paid. *(Source: "Dalti la poste" project page, Peerlist.)*
- People lose hours standing in line without knowing when their turn will come, and providers can't predict or organise the flow.

## 2. Market signals
- **Connectivity:** about **41 million internet users (85.2% of the population)** at the end of 2026 and about 58 million mobile connections. *(DataReportal, Digital 2027: Algeria.)*
- **Devices:** **Android ≈ 88–89%** of mobile OS share and iOS ≈ 11% (StatCounter, mid-2026). → **Android-first**. Flutter keeps iOS for free.
- **Digitalisation momentum:** Algérie Poste pays Sonelgaz bills through BaridiMob, the Algiers Metro launched the "El Metro" e-ticket app (2026), and SOGRAL sells bus tickets online. Citizens already accept doing public services from their phone.
- **Competition:**
  - **B2B kiosk systems** (Wavetec at Djezzy branches, NOTEASY in Algeria) need hardware in every branch and have no shared consumer app.
  - **Small startups/projects** (RendezVousDZ, "Dalti la poste") each cover one sector.
  - **Regional examples:** Orange Tunisie "No Queue" and La Poste Tunisienne remote tickets show the model works in the Maghreb.
  - → No dominant **multi-sector consumer app** in Algeria. That is Dalti's gap.

## 3. Design decisions driven by the Algerian context
| Insight | Decision in the app |
|---|---|
| Android ≈ 89%, many mid-range phones | Flutter (one codebase), light UI with no heavy images |
| Trilingual country (Arabic, French, English for youth) | **FR / AR / EN** with full **RTL** for Arabic |
| Phone number = identity; email is rarely used | Sign-up with **+213 mobile + SMS code**, validates 05/06/07 numbers |
| Mobile data can be weak or expensive | **SMS fallback alert** option (simulated in MVP) |
| Weekend is Friday–Saturday | Appointment days skip **Friday**; hours shown as Sun–Thu |
| Post-office rush days (18→22, Saturdays) | **Rush-day banner** + **"best time to go"** crowd chart |
| Priority culture (elderly, pregnant women, disabled) | **Priority ticket** option, verified at the desk |
| Not everyone has a smartphone | Provider can add **walk-in** clients, so one line mixes both |
| Fake or resold tickets, no-shows | **QR check-in** at arrival, **Skip** for absents, one active ticket per place |
| Free public services | Free for citizens. Revenue would come from providers (SaaS) |
| Wilaya is how people locate things | Filter by **wilaya** (code + name in AR/FR) |

## 4. Users & value
- **Citizens / clients:** stop standing in line, plan the trip, get alerted.
- **Service providers** (Algérie Poste branches, clinics, doctors, barbers, restaurants): a calmer waiting room, predictable flow, fewer conflicts, statistics (served, no-show rate, peak hours).

## 5. Business model (for the presentation)
- Free for citizens.
- Providers: **freemium** (one counter free), then a monthly subscription per counter. Public institutions through agreements (e.g. Algérie Poste, CNAS centres).
- Later: paid SMS alerts, analytics, and an entrance display screen ("now serving").

## 6. Success metrics
- Average time actually spent waiting on site (target: −50%).
- No-show rate after the alert.
- Share of clients coming through Dalti vs walk-in.
- Provider retention after 3 months.

## Sources
- DataReportal — Digital 2027: Algeria — https://datareportal.com/reports/digital-2027-algeria
- StatCounter — Mobile OS market share Algeria — https://gs.statcounter.com/os-market-share/mobile/algeria
- Peerlist — "Dalti la poste" — https://peerlist.io/youcef/project/daltilaposte
- Algérie 360 — BaridiMob Sonelgaz payment / El Metro app — https://www.algerie360.com
- Wavetec — Djezzy queue management case — https://www.wavetec.com/?p=19753
- RendezVousDZ — https://abderraouf-atsamnia.netlify.app/development/projects/rendezvousdz
- Apple App Store — Orange Tunisie "No Queue" — https://apps.apple.com/us/app/no-queue/id1157655975
