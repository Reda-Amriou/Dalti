insert into public.wilayas (code, name_fr, name_ar) values
  (6, 'Béjaïa', 'بجاية'), (7, 'Biskra', 'بسكرة'), (9, 'Blida', 'البليدة'),
  (13, 'Tlemcen', 'تلمسان'), (15, 'Tizi Ouzou', 'تيزي وزو'), (16, 'Alger', 'الجزائر'),
  (19, 'Sétif', 'سطيف'), (23, 'Annaba', 'عنابة'), (25, 'Constantine', 'قسنطينة'),
  (30, 'Ouargla', 'ورقلة'), (31, 'Oran', 'وهران'), (35, 'Boumerdès', 'بومرداس');

insert into public.establishments (id, name, category, wilaya_code, commune, address, phone, distance_km, accepts_appointments, join_code) values
  ('e1',  'Algérie Poste — Hydra',            'post',       16, 'Hydra',        'Rue Mohamed Khoudi, Hydra',           '021 00 00 01', 1.2, false, 'DALTI-0001'),
  ('e2',  'Algérie Poste — Bab Ezzouar',      'post',       16, 'Bab Ezzouar',  'Cité 5 Juillet, Bab Ezzouar',         '021 00 00 02', 6.8, false, 'DALTI-0002'),
  ('e3',  'Clinique Ennour',                  'clinic',     16, 'Kouba',        'Boulevard des Martyrs, Kouba',        '021 00 00 03', 3.4, true,  'DALTI-0003'),
  ('e4',  'Coiffure El Bahdja',               'barber',     16, 'Bab El Oued',  'Rue des Trois Horloges, Bab El Oued', '0550 00 00 04', 2.1, true, 'DALTI-0004'),
  ('e5',  'Dar Lahbab — Restaurant',          'restaurant', 16, 'Alger Centre', 'Rue Didouche Mourad, Alger Centre',   '0560 00 00 05', 2.9, false, 'DALTI-0005'),
  ('e6',  'Algérie Poste — Oran Centre',      'post',       31, 'Oran',         'Boulevard de la Soummam, Oran',       '041 00 00 06', 4.0, false, 'DALTI-0006'),
  ('e7',  'Polyclinique El Amel',             'clinic',     25, 'Constantine',  'Cité Daksi, Constantine',             '031 00 00 07', 5.5, true,  'DALTI-0007'),
  ('e8',  'Salon Lmaestro',                   'barber',     31, 'Bir El Djir',  'Hai Khemisti, Bir El Djir',           '0770 00 00 08', 7.3, true, 'DALTI-0008'),
  ('e9',  'Cabinet Dr. Haddad — Cardiologie', 'clinic',      9, 'Blida',        'Avenue Kritli Mokhtar, Blida',        '025 00 00 09', 9.0, true,  'DALTI-0009'),
  ('e10', 'La Corniche — Pizzeria',           'restaurant', 23, 'Annaba',       'Cours de la Révolution, Annaba',      '0661 00 00 10', 3.1, false, 'DALTI-0010'),
  ('e11', 'Algérie Poste — Sétif Centre',     'post',       19, 'Sétif',        'Place Ain El Fouara, Sétif',          '036 00 00 11', 1.8, false, 'DALTI-0011'),
  ('e12', 'Clinique Tiziri',                  'clinic',     15, 'Tizi Ouzou',   'Nouvelle Ville, Tizi Ouzou',          '026 00 00 12', 2.6, true,  'DALTI-0012');

-- Services per category (same catalogue as the app)
with tpl(category, code, prefix, label_fr, label_ar, label_en, avg_minutes, sort_order) as (values
  ('post'::public.est_category, 'ccp', 'A', 'Retrait CCP', 'سحب CCP', 'CCP withdrawal', 4, 1),
  ('post', 'versement', 'B', 'Versement / Virement', 'دفع / تحويل', 'Deposit / Transfer', 6, 2),
  ('post', 'colis', 'C', 'Colis & courrier', 'طرود وبريد', 'Parcels & mail', 5, 3),
  ('post', 'edahabia', 'D', 'Carte Edahabia', 'البطاقة الذهبية', 'Edahabia card', 8, 4),
  ('clinic', 'generale', 'G', 'Médecine générale', 'طب عام', 'General medicine', 15, 1),
  ('clinic', 'pediatrie', 'P', 'Pédiatrie', 'طب الأطفال', 'Paediatrics', 20, 2),
  ('clinic', 'analyses', 'L', 'Prise de sang / analyses', 'تحاليل طبية', 'Blood tests', 6, 3),
  ('barber', 'coupe', 'H', 'Coupe', 'حلاقة', 'Haircut', 20, 1),
  ('barber', 'barbe', 'K', 'Barbe', 'لحية', 'Beard', 10, 2),
  ('restaurant', 'table2', 'T', 'Table 1–2 personnes', 'طاولة 1–2 أشخاص', 'Table for 1–2', 12, 1),
  ('restaurant', 'table4', 'F', 'Table famille (4+)', 'طاولة عائلية (+4)', 'Family table (4+)', 18, 2),
  ('restaurant', 'emporter', 'E', 'À emporter', 'طلب سفري', 'Takeaway', 6, 3)
)
insert into public.services (establishment_id, code, prefix, label_fr, label_ar, label_en, avg_minutes, sort_order)
select e.id, t.code, t.prefix, t.label_fr, t.label_ar, t.label_en, t.avg_minutes, t.sort_order
from public.establishments e join tpl t on t.category = e.category
-- the cardiology practice only offers general consultations
where not (e.id = 'e9' and t.code <> 'generale');

-- Live queues + people already waiting (deterministic pattern)
do $$
declare
  first_names text[] := array['Mohamed','Fatima','Yacine','Amina','Sofiane','Meriem','Walid','Imane','Rachid','Khadidja','Bilal','Nour','Hocine','Selma'];
  initials text[] := array['B.','K.','M.','H.','D.','A.','S.','T.'];
  r record; i integer := 0; n integer; v_now integer; v_wait integer;
begin
  for r in
    select s.id, s.establishment_id, s.prefix
    from public.services s
    order by (substring(s.establishment_id from 2))::integer, s.sort_order
  loop
    i := i + 1;
    v_now := 12 + (i * 7) % 30;
    v_wait := 3 + (i * 5) % 11;
    insert into public.queues (service_id, establishment_id, status, now_serving, last_issued, served_today, skipped_today)
    values (r.id, r.establishment_id, case when i % 13 = 0 then 'paused'::public.queue_status else 'open' end,
            v_now, v_now + v_wait, v_now - 1, i % 3);
    -- the client currently at the counter
    insert into public.tickets (establishment_id, service_id, number, code, client_name, channel, status, checked_in, called_at, created_at)
    values (r.establishment_id, r.id, v_now, public.ticket_code(r.prefix, v_now),
            first_names[1 + i % 14] || ' ' || initials[1 + (i * 3) % 8],
            case when i % 2 = 0 then 'walk_in'::public.ticket_channel else 'online' end,
            'called', true, now() - interval '3 minutes', now() - interval '40 minutes');
    -- people waiting
    for n in 1..v_wait loop
      insert into public.tickets (establishment_id, service_id, number, code, client_name, channel, is_priority,
                                  status, checked_in, initial_ahead, created_at)
      values (r.establishment_id, r.id, v_now + n, public.ticket_code(r.prefix, v_now + n),
              first_names[1 + (i + n) % 14] || ' ' || initials[1 + ((i + n) * 3) % 8],
              case when (i + n) % 3 = 0 then 'walk_in'::public.ticket_channel else 'online' end,
              (i + n) % 9 = 0, 'waiting', (i + n) % 3 = 0, n - 1,
              now() - make_interval(mins => (v_wait - n) * 3 + 2));
    end loop;
  end loop;
end $$;

-- Reviews (3 per establishment)
do $$
declare
  authors text[] := array['Amine B.','Sarah K.','Yacine M.','Nesrine H.','Karim D.','Lina A.'];
  ratings integer[] := array[5,4,3,5,4,2];
  comments text[] := array[
    'J''ai pris mon ticket depuis la maison, je suis arrivé 5 min avant mon tour. Top !',
    'Personnel accueillant, attente raisonnable.',
    'Un peu lent en fin de mois mais au moins on sait où on en est.',
    'خدمة ممتازة، ما بقيتش نستنى في الطابور.',
    'Pratique, surtout le samedi.',
    'Le guichet a fermé plus tôt que prévu.'];
  e record; seed integer := 0; k integer; j integer;
begin
  for e in select id from public.establishments order by (substring(id from 2))::integer loop
    for j in 0..2 loop
      k := (seed + j * 2) % 6;
      insert into public.reviews (establishment_id, author_name, rating, comment, created_at)
      values (e.id, authors[k + 1], ratings[k + 1], comments[k + 1],
              now() - make_interval(days => 2 + j * 5 + seed));
    end loop;
    seed := seed + 1;
  end loop;
end $$;

-- Demo account with a booking history (log in with 0555 12 34 56)
insert into public.profiles (phone, full_name, role) values ('+213 555 12 34 56', 'Amine Meziane', 'client');

insert into public.tickets (establishment_id, service_id, profile_id, number, code, client_name, channel, status, checked_in, created_at, finished_at, rating)
select s.establishment_id, s.id, p.id, v.num, public.ticket_code(s.prefix, v.num), 'Amine M.', 'online',
       v.status::public.ticket_status, true, now() - make_interval(days => v.days_ago),
       now() - make_interval(days => v.days_ago) + interval '25 minutes', v.rating
from (values ('e3', 'generale', 18, 'served', 6, 5), ('e1', 'ccp', 42, 'served', 12, 4),
             ('e4', 'coupe', 9, 'skipped', 20, null::integer)) as v(est, code, num, status, days_ago, rating)
join public.services s on s.establishment_id = v.est and s.code = v.code
cross join public.profiles p
where p.phone = '+213 555 12 34 56';
