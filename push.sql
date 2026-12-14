create table if not exists push_subs (
  endpoint text primary key check (endpoint ~ '^https://' and length(endpoint) < 1000),
  user_id text not null,
  created_at timestamptz not null default now(),
  last_push timestamptz
);
create table if not exists push_config (
  one boolean primary key default true check (one),
  public_key text not null,
  private_key jsonb not null
);
alter table push_subs enable row level security;
alter table push_config enable row level security;
revoke all on push_subs, push_config from public, anon, authenticated;

create or replace function save_sub(p_id text, p_token text, p_endpoint text) returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform public.check_login(p_id, p_token);
  insert into public.push_subs (endpoint, user_id) values (p_endpoint, p_id)
  on conflict (endpoint) do update set user_id = p_id, created_at = now();
  delete from public.push_subs where user_id = p_id and endpoint not in
    (select endpoint from public.push_subs where user_id = p_id order by created_at desc limit 5);
end $$;

create or replace function remove_sub(p_id text, p_token text, p_endpoint text) returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform public.check_login(p_id, p_token);
  delete from public.push_subs where endpoint = p_endpoint and user_id = p_id;
end $$;

create or replace function push_targets(p_id text, p_token text, p_peer text) returns setof text
language plpgsql security definer set search_path = '' as $$
begin
  perform public.check_login(p_id, p_token);
  if not exists (select 1 from public.messages where sender = p_id and created_at > now() - interval '30 seconds'
    and room = least(p_id collate "C", p_peer collate "C") || '-' || greatest(p_id collate "C", p_peer collate "C")) then
    return;
  end if;
  return query update public.push_subs set last_push = now()
    where user_id = p_peer and (last_push is null or last_push < now() - interval '10 seconds')
    returning endpoint;
end $$;

create or replace function drop_sub(p_endpoint text) returns void
language sql security definer set search_path = '' as $$
  delete from public.push_subs where endpoint = p_endpoint;
$$;

create or replace function vapid(p_public text, p_private jsonb) returns jsonb
language plpgsql security definer set search_path = '' as $$
begin
  if p_public is not null then
    insert into public.push_config (public_key, private_key) values (p_public, p_private) on conflict do nothing;
  end if;
  return (select jsonb_build_object('public', public_key, 'private', private_key) from public.push_config);
end $$;

revoke execute on function save_sub(text,text,text), remove_sub(text,text,text), push_targets(text,text,text),
  drop_sub(text), vapid(text,jsonb) from public, anon, authenticated;
grant execute on function save_sub(text,text,text), remove_sub(text,text,text) to anon;
grant execute on function push_targets(text,text,text), drop_sub(text), vapid(text,jsonb) to service_role;
