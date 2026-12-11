create extension if not exists pg_net with schema extensions;

-- When a line moves (new number called), ask the Edge Function to send the
-- FCM alerts ("C'est Dalti !" and "Dalti approche !"). Asynchronous (pg_net).
create or replace function public.notify_line_moved()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  perform net.http_post(
    url := 'https://rkmuxnkihqkpdfsxmhbj.supabase.co/functions/v1/send-turn-alerts',
    body := jsonb_build_object('service_id', new.service_id),
    headers := jsonb_build_object('Content-Type', 'application/json')
  );
  return new;
end $$;
revoke execute on function public.notify_line_moved() from public, anon, authenticated;

create trigger queues_line_moved
after update of now_serving on public.queues
for each row when (new.now_serving is distinct from old.now_serving)
execute function public.notify_line_moved();
