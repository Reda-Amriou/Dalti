-- Dalti: digital waiting lines for Algeria
create type public.est_category as enum ('clinic', 'post', 'barber', 'restaurant');
create type public.queue_status as enum ('open', 'paused', 'closed');
create type public.ticket_status as enum ('waiting', 'called', 'served', 'skipped', 'cancelled', 'scheduled');
create type public.ticket_channel as enum ('online', 'walk_in');
create type public.user_role as enum ('client', 'provider');

create table public.wilayas (
  code smallint primary key,
  name_fr text not null,
  name_ar text not null
);

create table public.establishments (
  id text primary key,
  name text not null,
  category public.est_category not null,
  wilaya_code smallint not null references public.wilayas(code),
  commune text not null,
  address text not null,
  phone text,
  distance_km numeric(5,1) not null default 0,
  accepts_appointments boolean not null default false,
  join_code text not null unique,
  created_at timestamptz not null default now()
);
create index establishments_wilaya_idx on public.establishments(wilaya_code);
create index establishments_category_idx on public.establishments(category);

create table public.services (
  id uuid primary key default gen_random_uuid(),
  establishment_id text not null references public.establishments(id) on delete cascade,
  code text not null,
  prefix text not null check (char_length(prefix) between 1 and 2),
  label_fr text not null,
  label_ar text not null,
  label_en text not null,
  avg_minutes smallint not null check (avg_minutes > 0),
  sort_order smallint not null default 0,
  unique (establishment_id, code)
);

-- Live state of one line (one counter / guichet)
create table public.queues (
  service_id uuid primary key references public.services(id) on delete cascade,
  establishment_id text not null references public.establishments(id) on delete cascade,
  status public.queue_status not null default 'open',
  now_serving integer not null default 0,
  last_issued integer not null default 0,
  served_today integer not null default 0,
  skipped_today integer not null default 0,
  updated_at timestamptz not null default now()
);
create index queues_establishment_idx on public.queues(establishment_id);

create table public.profiles (
  id uuid primary key default gen_random_uuid(),
  phone text not null unique,
  full_name text not null,
  role public.user_role,
  managed_establishment_id text references public.establishments(id) on delete set null,
  created_at timestamptz not null default now()
);

-- A ticket = one person in a line (online booking, appointment or walk-in)
create table public.tickets (
  id uuid primary key default gen_random_uuid(),
  establishment_id text not null references public.establishments(id) on delete cascade,
  service_id uuid not null references public.services(id) on delete cascade,
  profile_id uuid references public.profiles(id) on delete set null,
  number integer not null,
  code text not null,
  client_name text not null,
  channel public.ticket_channel not null default 'online',
  is_priority boolean not null default false,
  status public.ticket_status not null default 'waiting',
  checked_in boolean not null default false,
  initial_ahead integer not null default 0,
  appointment_at timestamptz,
  created_at timestamptz not null default now(),
  called_at timestamptz,
  finished_at timestamptz,
  rating smallint check (rating between 1 and 5)
);
create index tickets_service_status_idx on public.tickets(service_id, status, number);
create index tickets_profile_idx on public.tickets(profile_id, created_at desc);
create index tickets_establishment_idx on public.tickets(establishment_id);

create table public.reviews (
  id uuid primary key default gen_random_uuid(),
  establishment_id text not null references public.establishments(id) on delete cascade,
  ticket_id uuid unique references public.tickets(id) on delete set null,
  profile_id uuid references public.profiles(id) on delete set null,
  author_name text not null,
  rating smallint not null check (rating between 1 and 5),
  comment text not null default '',
  created_at timestamptz not null default now()
);
create index reviews_establishment_idx on public.reviews(establishment_id, created_at desc);
create index reviews_profile_idx on public.reviews(profile_id);

-- Row Level Security: the public catalogue and live lines are readable;
-- all writes go through the security-definer functions (next migration).
alter table public.wilayas enable row level security;
alter table public.establishments enable row level security;
alter table public.services enable row level security;
alter table public.queues enable row level security;
alter table public.profiles enable row level security;
alter table public.tickets enable row level security;
alter table public.reviews enable row level security;

create policy "wilayas readable" on public.wilayas for select to anon, authenticated using (true);
create policy "establishments readable" on public.establishments for select to anon, authenticated using (true);
create policy "services readable" on public.services for select to anon, authenticated using (true);
create policy "queues readable" on public.queues for select to anon, authenticated using (true);
create policy "tickets readable" on public.tickets for select to anon, authenticated using (true);
create policy "reviews readable" on public.reviews for select to anon, authenticated using (true);
-- profiles: no policy => not readable directly (phone numbers stay private)

-- Realtime: the app listens to live lines and tickets
alter publication supabase_realtime add table public.queues, public.tickets;
