create or replace function delete_account(p_id text, p_token text) returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform public.check_login(p_id, p_token);
  delete from public.messages where sender = p_id or room like p_id || '-%' or room like '%-' || p_id;
  delete from public.push_subs where user_id = p_id;
  delete from public.olm_otks where user_id = p_id;
  delete from public.olm_ids where user_id = p_id;
  delete from public.users where id = p_id;
end $$;
revoke execute on function delete_account(text,text) from public, anon, authenticated;
grant execute on function delete_account(text,text) to anon;
