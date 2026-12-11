-- FCM: phones registered for push alerts
create table public.device_tokens (
  token text primary key,
  profile_id uuid not null references public.profiles(id) on delete cascade,
  lang text not null default 'fr' check (lang in ('fr', 'ar', 'en')),
  platform text not null default 'android',
  updated_at timestamptz not null default now()
);
create index device_tokens_profile_idx on public.device_tokens(profile_id);
alter table public.device_tokens enable row level security;
-- no policy: tokens are private, only reachable through the functions below

-- Each alert is sent once per ticket
alter table public.tickets
  add column notified_soon boolean not null default false,
  add column notified_called boolean not null default false;

create or replace function public.register_device_token(p_profile_id uuid, p_token text, p_lang text default 'fr', p_platform text default 'android')
returns void language plpgsql security definer set search_path = '' as $$
begin
  if not exists (select 1 from public.profiles where id = p_profile_id) then
    raise exception 'PROFILE_NOT_FOUND';
  end if;
  insert into public.device_tokens (token, profile_id, lang, platform, updated_at)
  values (p_token, p_profile_id, coalesce(nullif(p_lang, ''), 'fr'), p_platform, now())
  on conflict (token) do update
    set profile_id = excluded.profile_id, lang = excluded.lang,
        platform = excluded.platform, updated_at = now();
end $$;

create or replace function public.unregister_device_token(p_token text)
returns void language sql security definer set search_path = '' as $$
  delete from public.device_tokens where token = p_token;
$$;

-- Used by the Edge Function: who must be alerted on this line right now?
-- Returns the ticket that was just called, and the online tickets that have
-- `p_threshold` people or fewer ahead of them, with their phones' tokens.
create or replace function public.pending_push_alerts(p_service_id uuid, p_threshold integer default 3)
returns table (ticket_id uuid, kind text, code text, place text, ahead integer, token text, lang text)
language sql stable security definer set search_path = '' as $$
  with waiting as (
    select t.*, (row_number() over (order by t.is_priority desc, t.number) - 1)::integer as ahead
    from public.tickets t
    where t.service_id = p_service_id and t.status = 'waiting'
  ), targets as (
    select t.id, 'called'::text as kind, t.code, t.establishment_id, t.profile_id, 0 as ahead
    from public.tickets t
    where t.service_id = p_service_id and t.status = 'called'
      and not t.notified_called and t.profile_id is not null
    union all
    select w.id, 'soon', w.code, w.establishment_id, w.profile_id, w.ahead
    from waiting w
    where w.ahead <= p_threshold and not w.notified_soon and w.profile_id is not null
  )
  select tg.id, tg.kind, tg.code, e.name, tg.ahead, d.token, d.lang
  from targets tg
  join public.establishments e on e.id = tg.establishment_id
  join public.device_tokens d on d.profile_id = tg.profile_id;
$$;

create or replace function public.mark_push_sent(p_ticket_ids uuid[], p_kind text)
returns void language sql security definer set search_path = '' as $$
  update public.tickets
     set notified_called = notified_called or p_kind = 'called',
         notified_soon = notified_soon or p_kind in ('soon', 'called')
   where id = any(p_ticket_ids);
$$;

revoke execute on function public.pending_push_alerts(uuid, integer) from public, anon, authenticated;
revoke execute on function public.mark_push_sent(uuid[], text) from public, anon, authenticated;
grant execute on function public.pending_push_alerts(uuid, integer) to service_role;
grant execute on function public.mark_push_sent(uuid[], text) to service_role;
grant execute on function public.register_device_token(uuid, text, text, text) to anon, authenticated;
grant execute on function public.unregister_device_token(text) to anon, authenticated;
