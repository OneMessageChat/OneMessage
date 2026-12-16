-- One Message: Server-Update 16 (16.12.2026)
-- Im Supabase SQL Editor einfügen und "Run" drücken. Kann mehrmals ausgeführt werden.
-- Löscht keine Konten und keine Nachrichten. Setzt Server-Update 15 voraus.
-- Die Grenzen gegen Missbrauch halten jetzt auch, wenn jemand viele Anfragen genau gleichzeitig schickt.

begin;

create or replace function public.rate_check(p_kind text, p_max integer, p_window interval) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO ''
    AS $$
declare v_tag text := public.ip_tag();
begin
  if v_tag = 'unbekannt' then return; end if; -- ohne IP-Angabe nicht alle zusammen sperren
  -- Gleichzeitige Anfragen derselben Adresse nacheinander zählen, sonst rutschen viele auf einmal durch.
  perform pg_advisory_xact_lock(hashtextextended('rate|' || p_kind || '|' || v_tag, 0));
  delete from public.rate_log where at < now() - interval '1 hour';
  if (select count(*) from public.rate_log where ip_hash = v_tag and kind = p_kind and at > now() - p_window) >= p_max then
    raise exception 'Zu viele Anfragen, bitte später nochmal';
  end if;
  insert into public.rate_log (ip_hash, kind) values (v_tag, p_kind);
end $$;

create or replace function public.claim_budget_ok(p_peer text) RETURNS boolean
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO ''
    AS $$
declare h int; d int;
begin
  perform pg_advisory_xact_lock(hashtextextended('claim|' || p_peer, 0));
  delete from public.claim_count where at < now() - interval '24 hours';
  insert into public.claim_count (target, at) values (p_peer, date_trunc('hour', now()));
  select count(*) filter (where at >= date_trunc('hour', now())), count(*)
    into h, d from public.claim_count where target = p_peer;
  return h <= 10 and d <= 30;
end $$;

create or replace function public.inbox_put(p_box text, p_env text) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO ''
    AS $$
declare n int; total bigint;
begin
  n := octet_length(p_env);
  -- Nur die vier festen Größen der App (2, 16, 128 und 512 KB, als Base64 mit Hülle).
  if n is null or n not in (2856, 21972, 174888, 699176) or p_env !~ '^[A-Za-z0-9+/]+={0,2}$' then raise exception 'Ungültiger Umschlag'; end if;
  perform public.rate_check('put', 300, interval '1 minute');
  if n > 21972 then perform public.rate_check('gross', 300, interval '1 hour'); end if;
  if not exists (select 1 from public.users where id = p_box) then raise exception 'Unbekannter Empfänger'; end if;
  -- Pro Briefkasten nacheinander, damit die Grenzen auch bei gleichzeitigem Einwerfen halten.
  perform pg_advisory_xact_lock(hashtextextended('box|' || p_box, 0));
  if (select count(*) from public.inbox where box = p_box) >= 500
     or (select coalesce(sum(octet_length(env)), 0) from public.inbox where box = p_box) + n > 20000000 then
    raise exception 'Der Briefkasten ist voll';
  end if;
  -- Ab 200 MB nur noch kleine Umschläge (Text), damit niemand mit großen den ganzen Server sperrt.
  select coalesce(sum(octet_length(env)), 0) into total from public.inbox;
  if total + n > 300000000 or (n > 21972 and total + n > 200000000) then
    raise exception 'Der Server ist gerade voll';
  end if;
  insert into public.inbox (box, env) values (p_box, p_env);
end $$;

commit;

-- Kontrolle: überall muss true stehen.
select 'Grenze pro Adresse' as pruefung, (select prosrc like '%advisory%' from pg_proc where oid = 'public.rate_check(text,integer,interval)'::regprocedure) as ok
union all select 'Grenze pro Briefkasten', (select prosrc like '%advisory%' from pg_proc where oid = 'public.inbox_put(text,text)'::regprocedure)
union all select 'Grenze für Einmal-Schlüssel', (select prosrc like '%advisory%' from pg_proc where oid = 'public.claim_budget_ok(text)'::regprocedure)
union all select 'Von außen weiter gesperrt', not (has_function_privilege('anon', 'public.rate_check(text,integer,interval)', 'EXECUTE') or has_function_privilege('anon', 'public.inbox_put(text,text)', 'EXECUTE') or has_function_privilege('anon', 'public.claim_budget_ok(text)', 'EXECUTE'));
