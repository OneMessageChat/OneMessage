-- One Message: Kontrolle, ob der ECHTE Server genau den offengelegten Code ausführt.
-- Nur lesen, ändert nichts. Im Supabase SQL Editor einfügen und "Run" drücken.
-- Jede Zeile vergleicht den Fingerabdruck (MD5 über Code, Rechte und Spalten) mit schema.sql.
-- Erwartet: alles "gleich" und alle Schutz-Prüfungen "ja".
-- Die erwarteten Werte wurden aus schema.sql erzeugt (siehe README.md, Abschnitt Server).

with f as (
  select 'Funktion' as art, p.proname || '(' || pg_get_function_identity_arguments(p.oid) || ')' as name,
    md5(p.prosrc || '|' || p.prosecdef::text || '|' || coalesce(array_to_string(p.proconfig, ','), '') || '|'
        || has_function_privilege('anon', p.oid, 'EXECUTE')::text) as fp
  from pg_proc p where p.pronamespace = 'public'::regnamespace
  union all
  select 'Tabelle', c.relname,
    md5(coalesce((select string_agg(a.attname || ':' || format_type(a.atttypid, a.atttypmod), ',' order by a.attnum)
                  from pg_attribute a where a.attrelid = c.oid and a.attnum > 0 and not a.attisdropped), '') || '|'
        || (not has_table_privilege('anon', c.oid, 'SELECT') or (c.relrowsecurity and not exists (
              select 1 from pg_policies po where po.schemaname = 'public' and po.tablename = c.relname
              and po.roles && array['anon','public']::name[])))::text)
  from pg_class c where c.relnamespace = 'public'::regnamespace and c.relkind = 'r'
),
erwartet(art, name, fp) as (values
('Funktion','chain_setup(p_id text, p_token text, p_tip text)','f7ad5f910d4392861dd8172eea63cead'),
  ('Funktion','claim_budget_ok(p_peer text)','6d2b128801431a4ca896ba0ea4f7f1cf'),
  ('Funktion','check_login(p_id text, p_token text)','a0c2ad991e764155169ee539b6d83bbc'),
  ('Funktion','delete_account(p_id text, p_token text)','abb01b8a86ae2350af8e982cb014fd32'),
  ('Funktion','drop_sub(p_endpoint text)','6a3845978057ff4c8ee3e00dcd0373c9'),
  ('Funktion','get_key(p_id text)','e82c5bb84e42079d820a5f966f09ad58'),
  ('Funktion','inbox_ack(p_id text, p_token text, p_ids bigint[])','ce997a304f24687c671f3fc650393c12'),
  ('Funktion','inbox_put(p_box text, p_env text)','a6ed9760e2d82e72b26d4e4da56d6e1e'),
  ('Funktion','inbox_put2(p_box text, p_env text, p_pow text)','eaf1e4eef7a3ea9ffa8580b08cddec40'),
  ('Funktion','inbox_take(p_id text, p_token text)','48bb47602c89e6e87a3766f73e13eb22'),
  ('Funktion','login(p_id text, p_otp text)','6cd48e0a00c3d396fadab84dc50e0f25'),
  ('Funktion','logout(p_id text, p_token text)','60695d4fb9453969ac4586811f4d6850'),
  ('Funktion','olm_claim(p_id text, p_token text, p_peer text)','03d8dea453707be76674f4035aa89e99'),
  ('Funktion','olm_claim2(p_peer text)','65a1670d0fdcd6325cd73836e29d23dd'),
  ('Funktion','olm_count(p_id text, p_token text)','faae291903f6d1704c542fd5e2528c5c'),
  ('Funktion','olm_identity(p_id text)','8e513e73985ab9aefc589f849c9802fc'),
  ('Funktion','olm_publish(p_id text, p_token text, p_ik text, p_sk text, p_otks jsonb, p_fallback jsonb)','945cd0eb9c22c3140bd79610a7315e94'),
  ('Funktion','pin_clear(p_id text, p_token text)','9dff9a3e88542bb89f771eb0737f862e'),
  ('Funktion','pin_setup(p_id text, p_token text, p_verifier text, p_secret text)','69e6881122fcbca9b5286d2a5509179b'),
  ('Funktion','pin_setup2(p_id text, p_token text, p_verifier text, p_secret text, p_device text)','dfcd5a1970700c2990f00611d1d007b9'),
  ('Funktion','pin_unlock(p_id text, p_verifier text)','d91cdd933595af5a0eed382898905562'),
  ('Funktion','pin_unlock2(p_id text, p_device text, p_verifier text)','169c82f0150a4bfdea24e78c13b2756a'),
  ('Funktion','pq_get(p_id text)','45f297f6b38d547277858eaf01f2dd8f'),
  ('Funktion','pq_publish(p_id text, p_token text, p_pk text, p_sig text)','7bcbe1ac16e9d64c77dff021d32aa552'),
  ('Funktion','purge_idle()','045fd9e1a183a8dcc99bacf45eadac10'),
  ('Funktion','purge_one(p_id text)','807027af6281a8db6235ad1e2f1fd7d8'),
  ('Funktion','push_ring(p_box text)','dcbf59b9f9bbc1301193983c9c9fabb6'),
  ('Funktion','push_test(p_id text, p_token text)','586f083636425bc929ca54251546fdf1'),
  ('Funktion','rate_check(p_kind text, p_max integer, p_window interval)','88e67d4a750593db8fa249152d10d838'),
  ('Funktion','register(p_id text, p_key text, p_token text)','3f176bdbb6f391439bd37caed5adecc9'),
  ('Funktion','remove_sub(p_id text, p_token text, p_endpoint text)','e77117f7ae701509752bde5a72512c51'),
  ('Funktion','report_bug(p_id text, p_token text, p_text text, p_info text)','94c6f28ae5d3de0cca9a65a4a2909b69'),
  ('Funktion','report_user(p_id text, p_token text, p_target text, p_target_id text, p_reason text, p_text text, p_evidence text)','ddd0ed9727f27bc19faf94f586bc996c'),
  ('Funktion','req_ip()','60b2c2d49342e3dd2294d54acaa9af5d'),
  ('Funktion','save_sub(p_id text, p_token text, p_endpoint text)','e77eca00723f820b3f62bd358047258c'),
  ('Funktion','touch(p_id text, p_token text, p_days integer)','33232869a017a265449c22a4e783bd01'),
  ('Funktion','users_cleanup()','9e6fbc2b04177a8ba321e1fc222156f3'),
  ('Funktion','vapid(p_public text, p_private jsonb)','30e2416b5cd1ac97b92f462209839967'),
  ('Funktion','verify_cancel(p_id text, p_token text, p_tok text)','6ea456ccce102de52e1f5b52f78b4837'),
  ('Funktion','verify_put(p_id text, p_token text, p_tok text, p_box text, p_hours integer)','02de2a600e4b0c44c24c92a38d030d90'),
  ('Funktion','verify_take(p_tok text)','70efd69f141ff8b6c6e0035f9ce9ac47'),
  ('Tabelle','abuse_reports','100a56f017f1b4738090eafd7b135048'),
  ('Tabelle','bug_reports','c295438d7e9d35b8a213f4826be632c8'),
  ('Tabelle','claim_count','93014c2695bdf37e1a00937df8994897'),
  ('Tabelle','claim_log','ca2b09d8e7f9767ef10e07debf86d74a'),
  ('Tabelle','deleted_ids','6cfbd09c17c3543dba926887a911603f'),
  ('Tabelle','inbox','8a470de85d1c52aa22b1f51d8f9df9d9'),
  ('Tabelle','olm_ids','09f4d14d6c765a3dff206126fecdeb54'),
  ('Tabelle','olm_otks','86868220a8a372df3242282da07244cf'),
  ('Tabelle','pin_vault','cfd5451d7eea82f9ff7ba852569c7a2d'),
  ('Tabelle','pq_keys','f601368d932ca751c2847d3dc9930417'),
  ('Tabelle','push_config','ecfbb65ffa518fe2f00c26d2f4aef0d2'),
  ('Tabelle','push_subs','4b395a0d9f69bcd98a577d9912e0559f'),
  ('Tabelle','rate_log','695872e603173faf8763eb23cfddc6d5'),
  ('Tabelle','sessions','4c41cd62d83ea09dfc60189ba0b8ba40'),
  ('Tabelle','users','e557bf153f30f7030df30a9683b53214'),
  ('Tabelle','verify_links','4e1c2cdb0920f85f83a6863ac012b2be')
),
vergleich as (
  select coalesce(e.art, f.art) as art, coalesce(e.name, f.name) as name,
    case when f.fp is null then 'fehlt' when e.fp is null then 'zusätzlich' when e.fp = f.fp then 'gleich' else 'ANDERS' end as ergebnis
  from erwartet e full join f on f.art = e.art and f.name = e.name
),
schutz as (
  select 'Schutz' as art, 'Keine Tabelle für anon/authenticated direkt lesbar oder beschreibbar' as name,
    case when not exists (
      select 1 from pg_class c where c.relnamespace = 'public'::regnamespace and c.relkind = 'r'
      and exists (select 1 from unnest(array['anon','authenticated']) r(rol), unnest(array['SELECT','INSERT','UPDATE','DELETE']) p(priv)
                  where has_table_privilege(r.rol, c.oid, p.priv)
                  and (not c.relrowsecurity or exists (select 1 from pg_policies po where po.schemaname='public' and po.tablename=c.relname
                       and po.roles && array[r.rol,'public']::name[])))
    ) then 'ja' else 'NEIN' end as ergebnis
  union all
  select 'Schutz', 'Interne Funktionen für anon/authenticated gesperrt',
    case when not exists (
      select 1 from pg_proc p where p.pronamespace = 'public'::regnamespace
      and p.proname in ('vapid','push_ring','push_test','drop_sub','purge_one','purge_idle','rate_check','check_login','inbox_put','users_cleanup','claim_budget_ok')
      and (has_function_privilege('anon', p.oid, 'EXECUTE') or has_function_privilege('authenticated', p.oid, 'EXECUTE'))
    ) then 'ja' else 'NEIN' end
)
select art, name, ergebnis from (
  select 0 as o, art, name, ergebnis from schutz
  union all
  select 1, 'Gesamt', count(*) filter (where ergebnis = 'gleich') || ' von ' || (select count(*) from erwartet) || ' gleich', 
    case when count(*) filter (where ergebnis <> 'gleich') = 0 then 'alles gleich' else count(*) filter (where ergebnis <> 'gleich') || ' Abweichungen' end
  from vergleich
  union all
  select 2, art, name, ergebnis from vergleich
) x order by o, (ergebnis in ('gleich','ja')), art, name;
