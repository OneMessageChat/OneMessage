-- One Message, Version 32
-- 1. Nutzer melden  2. Neue "Klingel" für Benachrichtigungen (passend zu notify.ts aus Version 32)
-- Einmal komplett im Supabase SQL Editor ausführen. Mehrfaches Ausführen schadet nicht.

-- ---------- 1. Nutzer melden ----------
create table if not exists public.abuse_reports (
  id bigint generated always as identity primary key,
  created_at timestamptz not null default now(),
  reporter text not null,
  target_code text not null check (length(target_code) <= 128),
  target_id text check (length(target_id) <= 16),
  reason text not null check (reason in ('spam','harass','illegal','scam','other')),
  details text check (length(details) <= 1000),
  evidence text check (length(evidence) <= 8000),
  done boolean not null default false
);
alter table public.abuse_reports enable row level security;
revoke all on public.abuse_reports from public, anon, authenticated;

create or replace function public.report_user(p_id text, p_token text, p_target text, p_target_id text,
  p_reason text, p_text text, p_evidence text) returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform public.check_login(p_id, p_token);
  if p_target = p_id then raise exception 'Du kannst dich nicht selbst melden.'; end if;
  if (select count(*) from public.abuse_reports
      where reporter = p_id and created_at > now() - interval '1 day') >= 10 then
    raise exception 'Zu viele Meldungen heute. Bitte morgen wieder.';
  end if;
  insert into public.abuse_reports (reporter, target_code, target_id, reason, details, evidence)
  values (p_id, p_target, nullif(p_target_id, ''), p_reason, nullif(p_text, ''), nullif(p_evidence, ''));
end $$;

revoke execute on function public.report_user(text,text,text,text,text,text,text) from public, anon, authenticated;
grant execute on function public.report_user(text,text,text,text,text,text,text) to anon;

-- ---------- 2. Klingel für Benachrichtigungen ----------
-- Klingelt beim Briefkasten-Code p_box, aber höchstens alle 10 Sekunden
-- und nur, wenn in den letzten 2 Minuten wirklich Post für ihn angekommen ist.
create or replace function public.push_ring(p_box text) returns setof text
language plpgsql security definer set search_path = '' as $$
declare bcol text; tcol text; has_mail boolean := true;
begin
  select column_name into bcol from information_schema.columns
   where table_schema = 'public' and table_name = 'inbox'
     and column_name in ('box','p_box','recipient','rcpt','code','to_box','dest','mailbox')
   order by ordinal_position limit 1;
  select column_name into tcol from information_schema.columns
   where table_schema = 'public' and table_name = 'inbox' and data_type like 'timestamp%'
   order by ordinal_position limit 1;
  if bcol is not null and tcol is not null then
    execute format('select exists(select 1 from public.inbox where %I = $1 and %I > now() - interval ''2 minutes'')', bcol, tcol)
      into has_mail using p_box;
  end if;
  if not has_mail then return; end if;
  return query update public.push_subs set last_push = now()
    where user_id = p_box and (last_push is null or last_push < now() - interval '10 seconds')
    returning endpoint;
end $$;

-- Probe-Benachrichtigung an die eigenen Geräte, höchstens alle 30 Sekunden.
create or replace function public.push_test(p_id text, p_token text) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare eps text[];
begin
  perform public.check_login(p_id, p_token);
  if exists (select 1 from public.push_subs where user_id = p_id and last_push > now() - interval '30 seconds') then
    return jsonb_build_object('wait', true, 'endpoints', '[]'::jsonb);
  end if;
  with u as (update public.push_subs set last_push = now() where user_id = p_id returning endpoint)
  select coalesce(array_agg(endpoint), '{}') into eps from u;
  return jsonb_build_object('wait', false, 'endpoints', to_jsonb(eps));
end $$;

revoke execute on function public.push_ring(text), public.push_test(text,text) from public, anon, authenticated;
grant execute on function public.push_ring(text), public.push_test(text,text) to service_role;
