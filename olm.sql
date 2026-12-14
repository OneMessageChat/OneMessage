-- Version 20: Schlüssel für "neuer Schlüssel pro Nachricht" (vodozemac / Olm).
-- Der Server bekommt nur öffentliche Schlüssel. Einmal im SQL Editor ausführen.

create table if not exists olm_ids (
  user_id text primary key,
  ik text not null check (ik ~ '^[A-Za-z0-9+/]{43}$'),
  sk text not null check (sk ~ '^[A-Za-z0-9+/]{43}$'),
  created_at timestamptz not null default now()
);
create table if not exists olm_otks (
  user_id text not null,
  k text not null check (k ~ '^[A-Za-z0-9+/]{43}$'),
  sig text not null check (sig ~ '^[A-Za-z0-9+/]{86}$'),
  fallback boolean not null default false,
  created_at timestamptz not null default now(),
  primary key (user_id, k)
);
alter table olm_ids enable row level security;
alter table olm_otks enable row level security;
revoke all on olm_ids, olm_otks from public, anon, authenticated;

-- Eigene öffentliche Schlüssel hochladen. Der Ausweis-Schlüssel (ik/sk) lässt sich danach nicht mehr ändern.
create or replace function olm_publish(p_id text, p_token text, p_ik text, p_sk text, p_otks jsonb, p_fallback jsonb)
returns integer language plpgsql security definer set search_path = '' as $$
declare o jsonb;
begin
  perform public.check_login(p_id, p_token);
  insert into public.olm_ids (user_id, ik, sk) values (p_id, p_ik, p_sk) on conflict (user_id) do nothing;
  if not exists (select 1 from public.olm_ids where user_id = p_id and ik = p_ik and sk = p_sk) then
    raise exception 'Schlüssel passt nicht zu diesem Konto';
  end if;
  if jsonb_typeof(p_otks) = 'array' then
    if jsonb_array_length(p_otks) > 100 then raise exception 'Zu viele Schlüssel'; end if;
    for o in select * from jsonb_array_elements(p_otks) loop
      insert into public.olm_otks (user_id, k, sig) values (p_id, o->>'k', o->>'s') on conflict do nothing;
    end loop;
  end if;
  if jsonb_typeof(p_fallback) = 'object' then
    delete from public.olm_otks where user_id = p_id and fallback;
    insert into public.olm_otks (user_id, k, sig, fallback) values (p_id, p_fallback->>'k', p_fallback->>'s', true)
      on conflict (user_id, k) do update set fallback = true;
  end if;
  -- Höchstens 100 Einmal-Schlüssel behalten, die ältesten fliegen raus.
  delete from public.olm_otks where user_id = p_id and not fallback and k not in
    (select k from public.olm_otks where user_id = p_id and not fallback order by created_at desc limit 100);
  return (select count(*) from public.olm_otks where user_id = p_id and not fallback);
end $$;

-- Wie viele Einmal-Schlüssel liegen noch bereit? -1 = noch gar nichts hochgeladen.
create or replace function olm_count(p_id text, p_token text) returns integer
language plpgsql security definer set search_path = '' as $$
begin
  perform public.check_login(p_id, p_token);
  if not exists (select 1 from public.olm_ids where user_id = p_id) then return -1; end if;
  return (select count(*) from public.olm_otks where user_id = p_id and not fallback);
end $$;

-- Öffentlicher Ausweis-Schlüssel eines Codes (wie get_key).
create or replace function olm_identity(p_id text) returns jsonb
language sql security definer set search_path = '' as $$
  select jsonb_build_object('ik', ik, 'sk', sk) from public.olm_ids where user_id = p_id;
$$;

-- Einen Einmal-Schlüssel des Gegenübers abholen. Er wird dabei vom Server gelöscht.
create or replace function olm_claim(p_id text, p_token text, p_peer text) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare r record;
begin
  perform public.check_login(p_id, p_token);
  delete from public.olm_otks where ctid = (select ctid from public.olm_otks
    where user_id = p_peer and not fallback order by created_at limit 1 for update skip locked)
    returning k, sig into r;
  if r is null then
    select k, sig into r from public.olm_otks where user_id = p_peer and fallback;
  end if;
  if r is null then return null; end if;
  return (select jsonb_build_object('ik', ik, 'sk', sk, 'k', r.k, 's', r.sig) from public.olm_ids where user_id = p_peer);
end $$;

revoke execute on function olm_publish(text,text,text,text,jsonb,jsonb), olm_count(text,text), olm_identity(text),
  olm_claim(text,text,text) from public, anon, authenticated;
grant execute on function olm_publish(text,text,text,text,jsonb,jsonb), olm_count(text,text), olm_identity(text),
  olm_claim(text,text,text) to anon;
