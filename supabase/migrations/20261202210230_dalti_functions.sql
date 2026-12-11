-- All writes go through these functions (security definer, fixed search_path).

create or replace function public.ticket_code(p_prefix text, p_number integer)
returns text language sql immutable set search_path = '' as $$
  select p_prefix || '-' || lpad(p_number::text, 3, '0');
$$;

create or replace function public.short_name(p_full text)
returns text language sql immutable set search_path = '' as $$
  -- "Amine Meziane" -> "Amine M." (privacy in public lines)
  select case
    when position(' ' in trim(p_full)) = 0 then trim(p_full)
    else split_part(trim(p_full), ' ', 1) || ' ' || upper(left(split_part(trim(p_full), ' ', 2), 1)) || '.'
  end;
$$;

-- Sign-up / sign-in by phone (MVP: the SMS code is checked in the app)
create or replace function public.upsert_profile(p_phone text, p_full_name text default null)
returns public.profiles language plpgsql security definer set search_path = '' as $$
declare r public.profiles;
begin
  insert into public.profiles (phone, full_name)
  values (p_phone, coalesce(nullif(trim(p_full_name), ''), 'Client Dalti'))
  on conflict (phone) do update
    set full_name = coalesce(nullif(trim(excluded.full_name), 'Client Dalti'), public.profiles.full_name)
  returning * into r;
  return r;
end $$;

create or replace function public.set_profile_role(p_profile_id uuid, p_role public.user_role, p_establishment_id text default null)
returns public.profiles language plpgsql security definer set search_path = '' as $$
declare r public.profiles;
begin
  update public.profiles
     set role = p_role,
         managed_establishment_id = case when p_role = 'provider' then p_establishment_id else managed_establishment_id end
   where id = p_profile_id
  returning * into r;
  if r.id is null then raise exception 'PROFILE_NOT_FOUND'; end if;
  return r;
end $$;

-- Book a ticket now (atomic numbering with a row lock on the queue)
create or replace function public.book_ticket(p_profile_id uuid, p_service_id uuid, p_priority boolean default false)
returns public.tickets language plpgsql security definer set search_path = '' as $$
declare
  q public.queues; s public.services; pr public.profiles; t public.tickets; v_ahead integer;
begin
  select * into pr from public.profiles where id = p_profile_id;
  if pr.id is null then raise exception 'PROFILE_NOT_FOUND'; end if;
  select * into q from public.queues where service_id = p_service_id for update;
  if q.service_id is null then raise exception 'SERVICE_NOT_FOUND'; end if;
  if q.status = 'closed' then raise exception 'QUEUE_CLOSED'; end if;
  if q.status = 'paused' then raise exception 'QUEUE_PAUSED'; end if;
  if exists (select 1 from public.tickets
              where profile_id = p_profile_id and establishment_id = q.establishment_id
                and status in ('waiting', 'called', 'scheduled')) then
    raise exception 'DUPLICATE_TICKET';
  end if;
  select * into s from public.services where id = p_service_id;
  select count(*) into v_ahead from public.tickets where service_id = p_service_id and status = 'waiting';
  update public.queues set last_issued = last_issued + 1, updated_at = now()
   where service_id = p_service_id returning * into q;
  insert into public.tickets (establishment_id, service_id, profile_id, number, code, client_name,
                              channel, is_priority, initial_ahead)
  values (q.establishment_id, p_service_id, p_profile_id, q.last_issued,
          public.ticket_code(s.prefix, q.last_issued), public.short_name(pr.full_name),
          'online', p_priority, v_ahead)
  returning * into t;
  return t;
end $$;

create or replace function public.book_appointment(p_profile_id uuid, p_service_id uuid, p_at timestamptz)
returns public.tickets language plpgsql security definer set search_path = '' as $$
declare s public.services; pr public.profiles; t public.tickets; v_n integer;
begin
  select * into pr from public.profiles where id = p_profile_id;
  if pr.id is null then raise exception 'PROFILE_NOT_FOUND'; end if;
  select * into s from public.services where id = p_service_id;
  if s.id is null then raise exception 'SERVICE_NOT_FOUND'; end if;
  if p_at <= now() then raise exception 'SLOT_IN_PAST'; end if;
  if exists (select 1 from public.tickets
              where profile_id = p_profile_id and establishment_id = s.establishment_id
                and status in ('waiting', 'called', 'scheduled')) then
    raise exception 'DUPLICATE_TICKET';
  end if;
  v_n := 100 + floor(random() * 800)::integer;
  insert into public.tickets (establishment_id, service_id, profile_id, number, code, client_name,
                              channel, status, appointment_at)
  values (s.establishment_id, s.id, p_profile_id, v_n, 'RDV-' || s.prefix || v_n,
          public.short_name(pr.full_name), 'online', 'scheduled', p_at)
  returning * into t;
  return t;
end $$;

create or replace function public.cancel_ticket(p_ticket_id uuid, p_profile_id uuid)
returns public.tickets language plpgsql security definer set search_path = '' as $$
declare t public.tickets;
begin
  update public.tickets set status = 'cancelled', finished_at = now()
   where id = p_ticket_id and profile_id = p_profile_id and status in ('waiting', 'called', 'scheduled')
  returning * into t;
  if t.id is null then raise exception 'TICKET_NOT_FOUND'; end if;
  return t;
end $$;

-- Provider: serve (or skip) the current client and call the next one.
-- Priority clients are called first. Returns the newly called ticket (or null).
create or replace function public.call_next(p_service_id uuid, p_skip_current boolean default false)
returns public.tickets language plpgsql security definer set search_path = '' as $$
declare q public.queues; cur public.tickets; nxt public.tickets;
begin
  select * into q from public.queues where service_id = p_service_id for update;
  if q.service_id is null then raise exception 'SERVICE_NOT_FOUND'; end if;

  select * into cur from public.tickets
   where service_id = p_service_id and status = 'called' order by called_at nulls first limit 1;
  if cur.id is not null then
    update public.tickets
       set status = case when p_skip_current then 'skipped'::public.ticket_status else 'served'::public.ticket_status end,
           finished_at = now()
     where id = cur.id;
    if p_skip_current then
      update public.queues set skipped_today = skipped_today + 1 where service_id = p_service_id;
    else
      update public.queues set served_today = served_today + 1 where service_id = p_service_id;
    end if;
  end if;

  if q.status <> 'open' then
    update public.queues set updated_at = now() where service_id = p_service_id;
    return null;
  end if;

  select * into nxt from public.tickets
   where service_id = p_service_id and status = 'waiting'
   order by is_priority desc, number asc
   limit 1 for update skip locked;
  if nxt.id is not null then
    update public.tickets set status = 'called', called_at = now() where id = nxt.id returning * into nxt;
    update public.queues set now_serving = nxt.number where service_id = p_service_id;
  end if;
  update public.queues set updated_at = now() where service_id = p_service_id;
  return nxt;
end $$;

create or replace function public.set_queue_status(p_service_id uuid, p_status public.queue_status)
returns public.queues language plpgsql security definer set search_path = '' as $$
declare q public.queues;
begin
  update public.queues set status = p_status, updated_at = now()
   where service_id = p_service_id returning * into q;
  if q.service_id is null then raise exception 'SERVICE_NOT_FOUND'; end if;
  return q;
end $$;

create or replace function public.add_walk_in(p_service_id uuid, p_client_name text default null)
returns public.tickets language plpgsql security definer set search_path = '' as $$
declare q public.queues; s public.services; t public.tickets; v_ahead integer;
begin
  select * into q from public.queues where service_id = p_service_id for update;
  if q.service_id is null then raise exception 'SERVICE_NOT_FOUND'; end if;
  select * into s from public.services where id = p_service_id;
  select count(*) into v_ahead from public.tickets where service_id = p_service_id and status = 'waiting';
  update public.queues set last_issued = last_issued + 1, updated_at = now()
   where service_id = p_service_id returning * into q;
  insert into public.tickets (establishment_id, service_id, number, code, client_name, channel,
                              checked_in, initial_ahead)
  values (q.establishment_id, p_service_id, q.last_issued, public.ticket_code(s.prefix, q.last_issued),
          coalesce(nullif(trim(p_client_name), ''), 'Sur place #' || q.last_issued),
          'walk_in', true, v_ahead)
  returning * into t;
  return t;
end $$;

-- Arrival check-in at the venue: accepts a ticket code (A-042) or the QR payload
-- "DALTI|<ticket id>|<establishment id>|<code>". Returns 'valid', 'already' or 'invalid'.
create or replace function public.check_in(p_establishment_id text, p_input text)
returns text language plpgsql security definer set search_path = '' as $$
declare v_code text := upper(trim(p_input)); t public.tickets;
begin
  if v_code like 'DALTI|%' and array_length(string_to_array(v_code, '|'), 1) = 4 then
    v_code := split_part(v_code, '|', 4);
  end if;
  select * into t from public.tickets
   where establishment_id = p_establishment_id and upper(code) = v_code
     and status in ('waiting', 'called', 'scheduled')
   order by created_at desc limit 1;
  if t.id is null then return 'invalid'; end if;
  if t.checked_in then return 'already'; end if;
  update public.tickets set checked_in = true where id = t.id;
  return 'valid';
end $$;

create or replace function public.rate_ticket(p_ticket_id uuid, p_profile_id uuid, p_rating integer, p_comment text default '')
returns public.reviews language plpgsql security definer set search_path = '' as $$
declare t public.tickets; pr public.profiles; r public.reviews;
begin
  select * into t from public.tickets where id = p_ticket_id and profile_id = p_profile_id;
  if t.id is null then raise exception 'TICKET_NOT_FOUND'; end if;
  if t.status <> 'served' then raise exception 'NOT_SERVED'; end if;
  select * into pr from public.profiles where id = p_profile_id;
  update public.tickets set rating = p_rating where id = p_ticket_id;
  insert into public.reviews (establishment_id, ticket_id, profile_id, author_name, rating, comment)
  values (t.establishment_id, t.id, p_profile_id, public.short_name(pr.full_name), p_rating,
          coalesce(nullif(trim(p_comment), ''), '—'))
  on conflict (ticket_id) do update set rating = excluded.rating, comment = excluded.comment
  returning * into r;
  return r;
end $$;

-- Lock down execution, then expose the API functions to the app (anon key).
revoke execute on all functions in schema public from public;
grant execute on function public.ticket_code(text, integer) to anon, authenticated;
grant execute on function public.short_name(text) to anon, authenticated;
grant execute on function public.upsert_profile(text, text) to anon, authenticated;
grant execute on function public.set_profile_role(uuid, public.user_role, text) to anon, authenticated;
grant execute on function public.book_ticket(uuid, uuid, boolean) to anon, authenticated;
grant execute on function public.book_appointment(uuid, uuid, timestamptz) to anon, authenticated;
grant execute on function public.cancel_ticket(uuid, uuid) to anon, authenticated;
grant execute on function public.call_next(uuid, boolean) to anon, authenticated;
grant execute on function public.set_queue_status(uuid, public.queue_status) to anon, authenticated;
grant execute on function public.add_walk_in(uuid, text) to anon, authenticated;
grant execute on function public.check_in(text, text) to anon, authenticated;
grant execute on function public.rate_ticket(uuid, uuid, integer, text) to anon, authenticated;
