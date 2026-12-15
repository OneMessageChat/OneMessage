-- One Message, Version 33
-- 1. Prüf-Links (Einmal-Links zur Schlüsselprüfung)
-- 2. ID automatisch löschen, wenn sie lange nicht benutzt wurde
-- Einmal komplett im Supabase SQL Editor ausführen. Mehrfaches Ausführen schadet nicht.

-- ---------- 1. Prüf-Links ----------
-- Der Server speichert nur einen verschlüsselten Umschlag. Der Schlüssel dazu steckt
-- im Link hinter dem "#" und kommt nie beim Server an. Abholen löscht den Umschlag sofort.
create table if not exists public.verify_links (
  tok text primary key check (tok ~ '^[A-Za-z0-9_-]{22}$'),
  box text not null check (length(box) <= 1000),
  owner text not null,
  created_at timestamptz not null default now(),
  expires_at timestamptz not null
);
alter table public.verify_links enable row level security;
revoke all on public.verify_links from public, anon, authenticated;
create index if not exists verify_links_owner on public.verify_links (owner, created_at);

create or replace function public.verify_put(p_id text, p_token text, p_tok text, p_box text, p_hours int)
returns void language plpgsql security definer set search_path = '' as $$
begin
  perform public.check_login(p_id, p_token);
  delete from public.verify_links where expires_at < now();
  if (select count(*) from public.verify_links
      where owner = p_id and created_at > now() - interval '1 day') >= 20 then
    raise exception 'Zu viele offene Prüf-Links. Bitte morgen wieder.';
  end if;
  insert into public.verify_links (tok, box, owner, expires_at)
  values (p_tok, p_box, p_id, now() + make_interval(hours => greatest(1, least(coalesce(p_hours, 24), 168))));
end $$;

-- Abholen braucht keine Anmeldung: So erfährt der Server nicht, wer den Link öffnet.
-- Der Link-Code hat 128 Bit Zufall, Raten ist aussichtslos.
create or replace function public.verify_take(p_tok text)
returns text language plpgsql security definer set search_path = '' as $$
declare b text;
begin
  delete from public.verify_links where tok = p_tok and expires_at > now() returning box into b;
  return b;
end $$;

create or replace function public.verify_cancel(p_id text, p_token text, p_tok text)
returns void language plpgsql security definer set search_path = '' as $$
begin
  perform public.check_login(p_id, p_token);
  delete from public.verify_links where tok = p_tok and owner = p_id;
end $$;

revoke execute on function public.verify_put(text,text,text,text,int), public.verify_take(text),
  public.verify_cancel(text,text,text) from public, anon, authenticated;
grant execute on function public.verify_put(text,text,text,text,int), public.verify_take(text),
  public.verify_cancel(text,text,text) to anon;

-- ---------- 2. ID bei Inaktivität löschen ----------
-- Gespeichert wird nur der Tag der letzten Nutzung (keine Uhrzeit) und die gewählte Frist.
alter table public.users add column if not exists last_seen date;
alter table public.users add column if not exists idle_days int;

-- Löscht eine ID samt allem, was auf dem Server dazu liegt. Findet die passenden
-- Spalten selbst, damit es zu allen bisherigen Tabellen-Versionen passt.
create or replace function public.purge_one(p_id text)
returns void language plpgsql security definer set search_path = '' as $$
declare t text; c text;
begin
  for t, c in
    select x.t, (select column_name from information_schema.columns
                  where table_schema = 'public' and table_name = x.t
                    and column_name::text = any(x.cols) order by array_position(x.cols, column_name::text) limit 1)
    from (values
      ('olm_otks',     array['user_id']),
      ('olm_ids',      array['user_id']),
      ('push_subs',    array['user_id']),
      ('pin_vault',    array['user_id','id','box','p_id']),
      ('verify_links', array['owner']),
      ('inbox',        array['box','p_box','recipient','rcpt','to_box','dest','mailbox'])
    ) as x(t, cols)
  loop
    if c is not null then
      execute format('delete from public.%I where %I = $1', t, c) using p_id;
    end if;
  end loop;
  delete from public.users where id = p_id;
end $$;

create or replace function public.purge_idle()
returns int language plpgsql security definer set search_path = '' as $$
declare r record; n int := 0;
begin
  for r in select id from public.users
           where idle_days is not null and last_seen is not null
             and last_seen < current_date - idle_days
           limit 50
  loop
    begin
      perform public.purge_one(r.id);
      n := n + 1;
    exception when others then
      raise warning 'purge_one % ging nicht: %', r.id, sqlerrm;
    end;
  end loop;
  return n;
end $$;

-- Die App meldet sich höchstens einmal am Tag: "heute benutzt" und die gewählte Frist (0 = nie löschen).
create or replace function public.touch(p_id text, p_token text, p_days int)
returns void language plpgsql security definer set search_path = '' as $$
begin
  perform public.check_login(p_id, p_token);
  update public.users set last_seen = current_date,
    idle_days = case when p_days in (7, 30, 90, 180) then p_days else null end
  where id = p_id;
  perform public.purge_idle();
end $$;

revoke execute on function public.purge_one(text), public.purge_idle(), public.touch(text,text,int)
  from public, anon, authenticated;
grant execute on function public.touch(text,text,int) to anon;
