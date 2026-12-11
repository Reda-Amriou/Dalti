// Dummy data for the MVP (no backend at this stage).
// Establishment names are fictional examples, except "Algérie Poste" which is
// used as the generic name of the public post-office network the app targets.

import 'models.dart';

const List<Wilaya> kWilayas = [
  Wilaya(6, 'Béjaïa', 'بجاية'),
  Wilaya(7, 'Biskra', 'بسكرة'),
  Wilaya(9, 'Blida', 'البليدة'),
  Wilaya(13, 'Tlemcen', 'تلمسان'),
  Wilaya(15, 'Tizi Ouzou', 'تيزي وزو'),
  Wilaya(16, 'Alger', 'الجزائر'),
  Wilaya(19, 'Sétif', 'سطيف'),
  Wilaya(23, 'Annaba', 'عنابة'),
  Wilaya(25, 'Constantine', 'قسنطينة'),
  Wilaya(30, 'Ouargla', 'ورقلة'),
  Wilaya(31, 'Oran', 'وهران'),
  Wilaya(35, 'Boumerdès', 'بومرداس'),
];

Wilaya wilayaByCode(int code) => kWilayas.firstWhere((w) => w.code == code);

// ---------- Service templates ----------

const _postServices = [
  ServiceType(
    id: 'ccp',
    prefix: 'A',
    avgMinutes: 4,
    label: {'fr': 'Retrait CCP', 'ar': 'سحب CCP', 'en': 'CCP withdrawal'},
  ),
  ServiceType(
    id: 'versement',
    prefix: 'B',
    avgMinutes: 6,
    label: {
      'fr': 'Versement / Virement',
      'ar': 'دفع / تحويل',
      'en': 'Deposit / Transfer'
    },
  ),
  ServiceType(
    id: 'colis',
    prefix: 'C',
    avgMinutes: 5,
    label: {
      'fr': 'Colis & courrier',
      'ar': 'طرود وبريد',
      'en': 'Parcels & mail'
    },
  ),
  ServiceType(
    id: 'edahabia',
    prefix: 'D',
    avgMinutes: 8,
    label: {
      'fr': 'Carte Edahabia',
      'ar': 'البطاقة الذهبية',
      'en': 'Edahabia card'
    },
  ),
];

const _clinicServices = [
  ServiceType(
    id: 'generale',
    prefix: 'G',
    avgMinutes: 15,
    label: {
      'fr': 'Médecine générale',
      'ar': 'طب عام',
      'en': 'General medicine'
    },
  ),
  ServiceType(
    id: 'pediatrie',
    prefix: 'P',
    avgMinutes: 20,
    label: {'fr': 'Pédiatrie', 'ar': 'طب الأطفال', 'en': 'Paediatrics'},
  ),
  ServiceType(
    id: 'analyses',
    prefix: 'L',
    avgMinutes: 6,
    label: {
      'fr': 'Prise de sang / analyses',
      'ar': 'تحاليل طبية',
      'en': 'Blood tests'
    },
  ),
];

const _barberServices = [
  ServiceType(
    id: 'coupe',
    prefix: 'H',
    avgMinutes: 20,
    label: {'fr': 'Coupe', 'ar': 'حلاقة', 'en': 'Haircut'},
  ),
  ServiceType(
    id: 'barbe',
    prefix: 'K',
    avgMinutes: 10,
    label: {'fr': 'Barbe', 'ar': 'لحية', 'en': 'Beard'},
  ),
];

const _restaurantServices = [
  ServiceType(
    id: 'table2',
    prefix: 'T',
    avgMinutes: 12,
    label: {
      'fr': 'Table 1–2 personnes',
      'ar': 'طاولة 1–2 أشخاص',
      'en': 'Table for 1–2'
    },
  ),
  ServiceType(
    id: 'table4',
    prefix: 'F',
    avgMinutes: 18,
    label: {
      'fr': 'Table famille (4+)',
      'ar': 'طاولة عائلية (+4)',
      'en': 'Family table (4+)'
    },
  ),
  ServiceType(
    id: 'emporter',
    prefix: 'E',
    avgMinutes: 6,
    label: {'fr': 'À emporter', 'ar': 'طلب سفري', 'en': 'Takeaway'},
  ),
];

List<Review> _reviews(int seed) {
  final now = DateTime.now();
  const authors = ['Amine B.', 'Sarah K.', 'Yacine M.', 'Nesrine H.', 'Karim D.', 'Lina A.'];
  const ratings = [5, 4, 3, 5, 4, 2];
  const comments = [
    "J'ai pris mon ticket depuis la maison, je suis arrivé 5 min avant mon tour. Top !",
    'Personnel accueillant, attente raisonnable.',
    'Un peu lent en fin de mois mais au moins on sait où on en est.',
    'خدمة ممتازة، ما بقيتش نستنى في الطابور.',
    'Pratique, surtout le samedi.',
    'Le guichet a fermé plus tôt que prévu.',
  ];
  return List.generate(3, (i) {
    final k = (seed + i * 2) % authors.length;
    return Review(authors[k], ratings[k], comments[k],
        now.subtract(Duration(days: 2 + i * 5 + seed)));
  });
}

List<Establishment> buildEstablishments() => [
      Establishment(
        id: 'e1',
        name: 'Algérie Poste — Hydra',
        category: EstCategory.post,
        wilayaCode: 16,
        commune: 'Hydra',
        address: 'Rue Mohamed Khoudi, Hydra',
        phone: '021 00 00 01',
        distanceKm: 1.2,
        services: _postServices,
        reviews: _reviews(0),
      ),
      Establishment(
        id: 'e2',
        name: 'Algérie Poste — Bab Ezzouar',
        category: EstCategory.post,
        wilayaCode: 16,
        commune: 'Bab Ezzouar',
        address: 'Cité 5 Juillet, Bab Ezzouar',
        phone: '021 00 00 02',
        distanceKm: 6.8,
        services: _postServices,
        reviews: _reviews(1),
      ),
      Establishment(
        id: 'e3',
        name: 'Clinique Ennour',
        category: EstCategory.clinic,
        wilayaCode: 16,
        commune: 'Kouba',
        address: 'Boulevard des Martyrs, Kouba',
        phone: '021 00 00 03',
        distanceKm: 3.4,
        services: _clinicServices,
        acceptsAppointments: true,
        reviews: _reviews(2),
      ),
      Establishment(
        id: 'e4',
        name: 'Coiffure El Bahdja',
        category: EstCategory.barber,
        wilayaCode: 16,
        commune: 'Bab El Oued',
        address: 'Rue des Trois Horloges, Bab El Oued',
        phone: '0550 00 00 04',
        distanceKm: 2.1,
        services: _barberServices,
        acceptsAppointments: true,
        reviews: _reviews(3),
      ),
      Establishment(
        id: 'e5',
        name: 'Dar Lahbab — Restaurant',
        category: EstCategory.restaurant,
        wilayaCode: 16,
        commune: 'Alger Centre',
        address: 'Rue Didouche Mourad, Alger Centre',
        phone: '0560 00 00 05',
        distanceKm: 2.9,
        services: _restaurantServices,
        reviews: _reviews(4),
      ),
      Establishment(
        id: 'e6',
        name: 'Algérie Poste — Oran Centre',
        category: EstCategory.post,
        wilayaCode: 31,
        commune: 'Oran',
        address: 'Boulevard de la Soummam, Oran',
        phone: '041 00 00 06',
        distanceKm: 4.0,
        services: _postServices,
        reviews: _reviews(5),
      ),
      Establishment(
        id: 'e7',
        name: 'Polyclinique El Amel',
        category: EstCategory.clinic,
        wilayaCode: 25,
        commune: 'Constantine',
        address: 'Cité Daksi, Constantine',
        phone: '031 00 00 07',
        distanceKm: 5.5,
        services: _clinicServices,
        acceptsAppointments: true,
        reviews: _reviews(6),
      ),
      Establishment(
        id: 'e8',
        name: 'Salon Lmaestro',
        category: EstCategory.barber,
        wilayaCode: 31,
        commune: 'Bir El Djir',
        address: 'Hai Khemisti, Bir El Djir',
        phone: '0770 00 00 08',
        distanceKm: 7.3,
        services: _barberServices,
        acceptsAppointments: true,
        reviews: _reviews(7),
      ),
      Establishment(
        id: 'e9',
        name: 'Cabinet Dr. Haddad — Cardiologie',
        category: EstCategory.clinic,
        wilayaCode: 9,
        commune: 'Blida',
        address: 'Avenue Kritli Mokhtar, Blida',
        phone: '025 00 00 09',
        distanceKm: 9.0,
        services: [_clinicServices[0]],
        acceptsAppointments: true,
        reviews: _reviews(8),
      ),
      Establishment(
        id: 'e10',
        name: 'La Corniche — Pizzeria',
        category: EstCategory.restaurant,
        wilayaCode: 23,
        commune: 'Annaba',
        address: 'Cours de la Révolution, Annaba',
        phone: '0661 00 00 10',
        distanceKm: 3.1,
        services: _restaurantServices,
        reviews: _reviews(9),
      ),
      Establishment(
        id: 'e11',
        name: 'Algérie Poste — Sétif Centre',
        category: EstCategory.post,
        wilayaCode: 19,
        commune: 'Sétif',
        address: 'Place Ain El Fouara, Sétif',
        phone: '036 00 00 11',
        distanceKm: 1.8,
        services: _postServices,
        reviews: _reviews(10),
      ),
      Establishment(
        id: 'e12',
        name: 'Clinique Tiziri',
        category: EstCategory.clinic,
        wilayaCode: 15,
        commune: 'Tizi Ouzou',
        address: 'Nouvelle Ville, Tizi Ouzou',
        phone: '026 00 00 12',
        distanceKm: 2.6,
        services: _clinicServices,
        acceptsAppointments: true,
        reviews: _reviews(11),
      ),
    ];

const _firstNames = [
  'Mohamed', 'Fatima', 'Yacine', 'Amina', 'Sofiane', 'Meriem', 'Walid',
  'Imane', 'Rachid', 'Khadidja', 'Bilal', 'Nour', 'Hocine', 'Selma',
];
const _lastInitials = ['B.', 'K.', 'M.', 'H.', 'D.', 'A.', 'S.', 'T.'];

String randomClientName(int seed) =>
    '${_firstNames[seed % _firstNames.length]} ${_lastInitials[(seed * 3) % _lastInitials.length]}';

/// Seeds realistic-looking live queues for every establishment/service.
List<QueueState> buildQueues(List<Establishment> establishments) {
  final queues = <QueueState>[];
  var i = 0;
  for (final est in establishments) {
    for (final s in est.services) {
      i++;
      final nowServing = 12 + (i * 7) % 30;
      final waiting = 3 + (i * 5) % 11;
      final q = QueueState(
        estId: est.id,
        serviceId: s.id,
        nowServing: nowServing,
        lastIssued: nowServing + waiting,
        servedToday: nowServing - 1,
        skippedToday: i % 3,
        status: (i % 13 == 0) ? QueueStatus.paused : QueueStatus.open,
      );
      q.entries.add(QueueEntry(
        number: nowServing,
        clientName: randomClientName(i),
        status: EntryStatus.called,
        checkedIn: true,
        isWalkIn: i.isEven,
      ));
      for (var n = 1; n <= waiting; n++) {
        q.entries.add(QueueEntry(
          number: nowServing + n,
          clientName: randomClientName(i + n),
          isWalkIn: (i + n) % 3 == 0,
          isPriority: (i + n) % 9 == 0,
        ));
      }
      queues.add(q);
    }
  }
  return queues;
}

/// Typical crowd level per hour (08h → 16h), 0..1. Used for "best time to go".
List<double> crowdCurve(EstCategory c, DateTime day) {
  switch (c) {
    case EstCategory.post:
      final rush = (day.day >= 18 && day.day <= 22) || day.weekday == DateTime.saturday;
      final base = [0.7, 0.95, 0.9, 0.75, 0.6, 0.55, 0.5, 0.4, 0.3];
      return base.map((v) => rush ? (v * 1.15).clamp(0.0, 1.0).toDouble() : v * 0.8).toList();
    case EstCategory.clinic:
      return [0.9, 0.85, 0.7, 0.55, 0.4, 0.45, 0.5, 0.35, 0.2];
    case EstCategory.barber:
      return [0.2, 0.3, 0.4, 0.5, 0.45, 0.6, 0.8, 0.9, 0.95];
    case EstCategory.restaurant:
      return [0.1, 0.15, 0.3, 0.6, 0.95, 0.9, 0.5, 0.25, 0.3];
  }
}
