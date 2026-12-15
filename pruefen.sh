#!/bin/sh
# Prüft den Server-Code von One Message auf einer frischen, leeren Datenbank.
# Braucht PostgreSQL 15 oder neuer (psql, createdb). Aufruf:  sh pruefen.sh
# Verbindung über die üblichen Variablen PGHOST, PGPORT, PGUSER.
set -e
cd "$(dirname "$0")"
DB=onemessage_nachweis
dropdb --if-exists "$DB" >/dev/null 2>&1 || true
createdb "$DB"
psql -q -X -v ON_ERROR_STOP=1 -d "$DB" <<'SQL'
do $$ begin
  if not exists (select 1 from pg_roles where rolname='anon') then create role anon nologin; end if;
  if not exists (select 1 from pg_roles where rolname='authenticated') then create role authenticated nologin; end if;
  if not exists (select 1 from pg_roles where rolname='service_role') then create role service_role nologin; end if;
end $$;
SQL
psql -q -X -v ON_ERROR_STOP=1 -d "$DB" -f schema.sql >/dev/null
psql -q -X -d "$DB" -f pruefungen.sql | tee bericht_server.txt
dropdb "$DB"
