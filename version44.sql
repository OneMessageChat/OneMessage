-- One Message, Version 44
-- 1. Quanten-sichere Schlüssel (ML-KEM-768, öffentlich, vom Besitzer unterschrieben)
-- 2. Spam-Schutz für Briefkästen: Einwerfen nur mit kleiner Rechenaufgabe (inbox_put2)
-- 3. Beim Löschen einer ID verschwinden auch ihr Quanten-Schlüssel und ihre Prüf-Links
-- Einmal komplett im Supabase SQL Editor ausführen. Mehrfaches Ausführen schadet nicht.
-- Voraussetzung: version33.sql wurde schon ausgeführt.

-- ---------- 1. Quanten-sichere Schlüssel ----------
create table if not exists public.pq_keys (
  user_id text primary key,
  pk text not null check (length(pk) between 1500 and 1700),
  sig text not null check (length(sig) <= 200),
  updated_at timestamptz not null default now()
);
alter table public.pq_keys enable row level security;
revoke all on public.pq_keys from public, anon, authenticated;

create or replace function public.pq_publish(p_id text, p_token text, p_pk text, p_sig text)
returns void language plpgsql security definer set search_path = '' as $$
begin
  perform public.check_login(p_id, p_token);
  if exists (select 1 from public.pq_keys where user_id = p_id and updated_at > now() - interval '1 hour') then
    raise exception 'Quanten-Schlüssel höchstens einmal pro Stunde ändern.';
  end if;
  insert into public.pq_keys (user_id, pk, sig) values (p_id, p_pk, p_sig)
  on conflict (user_id) do update set pk = excluded.pk, sig = excluded.sig, updated_at = now();
end $$;

-- Öffentlich lesbar, wie die anderen öffentlichen Schlüssel. Die App prüft die Unterschrift selbst.
create or replace function public.pq_get(p_id text)
returns jsonb language sql security definer set search_path = '' as $$
  select jsonb_build_object('pk', pk, 'sig', sig) from public.pq_keys where user_id = p_id
$$;

revoke execute on function public.pq_publish(text,text,text,text), public.pq_get(text) from public, anon, authenticated;
grant execute on function public.pq_publish(text,text,text,text), public.pq_get(text) to anon;

-- ---------- 2. Spam-Schutz für Briefkästen ----------
-- Wer einen Umschlag einwirft, muss vorher eine kleine Rechenaufgabe lösen (etwa 16 000 Versuche).
-- Für ein Handy ist das ein Augenblick, für jemanden, der Millionen Umschläge verschicken will, teuer.
-- Der Server sieht dabei keinen Absender. Danach geht der Umschlag ganz normal an inbox_put.
create or replace function public.inbox_put2(p_box text, p_env text, p_pow text)
returns void language plpgsql security definer set search_path = '' as $$
declare d bytea;
begin
  if p_pow is null or length(p_pow) > 16 or p_pow !~ '^[0-9a-z]+$' then
    raise exception 'Rechenaufgabe fehlt.';
  end if;
  d := pg_catalog.sha256(convert_to(
         p_box || ':' || encode(pg_catalog.sha256(convert_to(p_env, 'UTF8')), 'hex') || ':' || p_pow, 'UTF8'));
  if get_byte(d, 0) <> 0 or get_byte(d, 1) >= 4 then
    raise exception 'Rechenaufgabe falsch gelöst.';
  end if;
  perform public.inbox_put(p_box, p_env);
end $$;

revoke execute on function public.inbox_put2(text,text,text) from public, anon, authenticated;
grant execute on function public.inbox_put2(text,text,text) to anon;

-- ---------- 3. Aufräumen beim Löschen einer ID ----------
create or replace function public.users_cleanup() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  delete from public.pq_keys where user_id = old.id;
  delete from public.verify_links where owner = old.id;
  return old;
end $$;
drop trigger if exists users_cleanup on public.users;
create trigger users_cleanup after delete on public.users for each row execute function public.users_cleanup();

-- ---------- SPÄTER (erst wenn alle die neue Version haben!) ----------
-- Dann nimmt der Server nur noch Umschläge mit gelöster Rechenaufgabe an.
-- Die Zeile unten dafür einzeln ausführen (ohne die zwei Striche davor):
-- revoke execute on function public.inbox_put(text,text) from public, anon, authenticated;
