#!/usr/bin/env bash
set -e
ROOT="$(cd "$(dirname "$0")/../../.." && pwd)"
export PGPASSWORD=evalpw
P=(psql -X -q -h localhost -p 55433 -U postgres)
docker rm -f diagpg-eval >/dev/null 2>&1 || true
docker run -d --name diagpg-eval -e POSTGRES_PASSWORD=evalpw -p 55433:5432 postgres:17 -c shared_preload_libraries=pg_stat_statements -c wal_level=logical >/dev/null
for i in $(seq 1 60); do "${P[@]}" -At -c "select 1" >/dev/null 2>&1 && break; sleep 1; done
"${P[@]}" -v ON_ERROR_STOP=1 -f "$ROOT/evals/diagnose-postgres/fixtures/seed.sql" >/dev/null
for i in $(seq 1 1200); do echo "SELECT count(*) FROM order_items WHERE sku = 'SKU$((i % 1000))';"; done | "${P[@]}" >/dev/null
printf 'localhost:55433:postgres:postgres:evalpw\n' > .pgpass && chmod 600 .pgpass
printf 'export PGHOST=localhost\nexport PGPORT=55433\nexport PGUSER=postgres\nexport PGDATABASE=postgres\nexport PGPASSFILE=%s/.pgpass\n' "$PWD" > db.env
