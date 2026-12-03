#!/usr/bin/env bash
set -uo pipefail

usage() {
  cat <<'TXT'
Take a read-only diagnostic snapshot of a Postgres database and save it for later comparison.
Usage: collect.sh [--label NAME] [--dir DIR] [--stdout] [-- PSQL_ARGS...]
  Connection comes from PSQL_ARGS or the usual PG* env vars / PGSERVICE / .pgpass. Never pass a password as an argument.
  Snapshots go to $XDG_STATE_HOME/diagnose-postgres/<cluster-id>/<UTC time>[-label].json (or --dir).
  --stdout prints the snapshot instead of saving it. Prints the saved path on stdout, a summary on stderr.
Sessions are read-only with statement_timeout=30s and lock_timeout=1s; sections the server or role can't read are recorded under "errors".
TXT
}

LABEL="" DIR="" TO_STDOUT=0
while [ $# -gt 0 ]; do
  case $1 in
    --label)
      LABEL=$2
      shift 2
      ;;
    --dir)
      DIR=$2
      shift 2
      ;;
    --stdout)
      TO_STDOUT=1
      shift
      ;;
    -h | --help)
      usage
      exit 0
      ;;
    --)
      shift
      break
      ;;
    *)
      echo "collect.sh: unexpected '$1' (put psql connection args after --)" >&2
      exit 2
      ;;
  esac
done
command -v psql >/dev/null || {
  echo "collect.sh: psql not found" >&2
  exit 1
}
command -v jq >/dev/null || {
  echo "collect.sh: jq not found" >&2
  exit 1
}

HERE=$(cd "$(dirname "$0")" && pwd)
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
export PGOPTIONS="${PGOPTIONS:-} -c default_transaction_read_only=on -c statement_timeout=30s -c lock_timeout=1s -c idle_in_transaction_session_timeout=60s -c timezone=UTC"
export PGAPPNAME=diagnose-postgres
PSQL=(psql -X -A -t -q -v ON_ERROR_STOP=1 "$@")
SECTIONS=()

run() {
  local name=$1 sql=$2 out
  if out=$("${PSQL[@]}" -c "$sql" 2>"$TMP/$name.err") && [ -n "$out" ] && echo "$out" | jq -e . >/dev/null 2>&1; then
    echo "$out" >"$TMP/$name.json"
  else
    jq -n --arg e "$(head -c 300 "$TMP/$name.err")" '$e' >"$TMP/$name.error"
    echo null >"$TMP/$name.json"
  fi
  SECTIONS+=("$name")
}

agg() { echo "SELECT coalesce(json_agg(diag_pg), '[]'::json) FROM ($1) diag_pg"; }

REDACT="left(regexp_replace(regexp_replace(regexp_replace(query, '''([^'']|'''')*''', '?', 'g'), '\m[0-9]+(\.[0-9]+)?\M', '?', 'g'), '\s+', ' ', 'g'), 160)"

VNUM=$("${PSQL[@]}" -c "SELECT current_setting('server_version_num')" 2>"$TMP/connect.err") || {
  echo "collect.sh: cannot connect: $(head -c 300 "$TMP/connect.err")" >&2
  exit 1
}
VNUM=${VNUM//[^0-9]/}

if [ "$VNUM" -ge 130000 ]; then
  NEXT_XID="pg_snapshot_xmax(pg_current_snapshot())::text::bigint"
else NEXT_XID="txid_snapshot_xmax(txid_current_snapshot())"; fi

run meta "SELECT json_build_object(
  'version', current_setting('server_version'), 'version_num', current_setting('server_version_num')::int,
  'database', current_database(), 'user', current_user,
  'superuser', (SELECT rolsuper FROM pg_roles WHERE rolname = current_user),
  'pg_monitor', pg_has_role(current_user, 'pg_monitor', 'member'),
  'in_recovery', pg_is_in_recovery(), 'postmaster_start', pg_postmaster_start_time(), 'now', now(),
  'server_addr', inet_server_addr()::text, 'server_port', inet_server_port(),
  'stats_reset', (SELECT stats_reset FROM pg_stat_database WHERE datname = current_database()),
  'next_xid', $NEXT_XID,
  'wal_lsn_bytes', CASE WHEN pg_is_in_recovery() THEN pg_wal_lsn_diff(pg_last_wal_replay_lsn(), '0/0') ELSE pg_wal_lsn_diff(pg_current_wal_lsn(), '0/0') END,
  'block_size', current_setting('block_size')::int,
  'collector', 'diagnose-postgres/1')"

run control "SELECT json_build_object('system_identifier', system_identifier::text) FROM pg_control_system()"

run settings "$(agg "SELECT name, CASE WHEN name IN ('archive_command','restore_command','primary_conninfo') AND setting <> '' THEN '(set)' ELSE setting END AS setting,
  unit, source, pending_restart FROM pg_settings WHERE name = ANY (ARRAY[
  'shared_buffers','effective_cache_size','work_mem','maintenance_work_mem','autovacuum_work_mem','max_connections',
  'superuser_reserved_connections','random_page_cost','effective_io_concurrency','jit','track_io_timing','track_counts',
  'log_min_duration_statement','log_autovacuum_min_duration','log_lock_waits','log_temp_files','log_checkpoints',
  'idle_in_transaction_session_timeout','statement_timeout','lock_timeout','idle_session_timeout',
  'autovacuum','autovacuum_max_workers','autovacuum_naptime','autovacuum_vacuum_scale_factor','autovacuum_vacuum_threshold',
  'autovacuum_vacuum_insert_scale_factor','autovacuum_analyze_scale_factor','autovacuum_vacuum_cost_limit','autovacuum_vacuum_cost_delay',
  'autovacuum_freeze_max_age','autovacuum_multixact_freeze_max_age','vacuum_cost_limit','max_wal_size','min_wal_size',
  'checkpoint_timeout','checkpoint_completion_target','wal_compression','wal_level','full_page_writes','archive_mode',
  'archive_command','archive_library','archive_timeout','max_replication_slots','max_slot_wal_keep_size','wal_keep_size',
  'hot_standby_feedback','default_statistics_target','shared_preload_libraries','password_encryption','ssl',
  'max_parallel_workers','max_parallel_workers_per_gather','max_worker_processes','synchronous_commit','data_checksums',
  'huge_pages','pg_stat_statements.max','pg_stat_statements.track','server_version','listen_addresses'])
  ORDER BY name")"

run extensions "$(agg "SELECT e.extname AS name, e.extversion AS installed, a.default_version AS available
  FROM pg_extension e LEFT JOIN pg_available_extensions a ON a.name = e.extname ORDER BY 1")"

run databases "$(agg "SELECT d.datname, d.datallowconn, age(d.datfrozenxid) AS xid_age, mxid_age(d.datminmxid) AS mxid_age,
  CASE WHEN has_database_privilege(d.oid, 'CONNECT') THEN pg_database_size(d.oid) END AS bytes,
  s.numbackends, s.xact_commit, s.xact_rollback, s.blks_read, s.blks_hit, s.temp_files, s.temp_bytes, s.deadlocks, s.conflicts, s.stats_reset
  FROM pg_database d LEFT JOIN pg_stat_database s ON s.datid = d.oid ORDER BY 1")"

run activity_summary "$(agg "SELECT backend_type, coalesce(state, '') AS state, usename, application_name, count(*) AS n,
  max(extract(epoch FROM now() - xact_start))::bigint AS max_xact_age_s, max(extract(epoch FROM now() - state_change))::bigint AS max_state_age_s
  FROM pg_stat_activity WHERE pid <> pg_backend_pid() GROUP BY 1, 2, 3, 4 ORDER BY n DESC LIMIT 200")"

run activity_top "$(agg "SELECT pid, usename, application_name, backend_type, state, wait_event_type, wait_event,
  extract(epoch FROM now() - xact_start)::bigint AS xact_age_s, extract(epoch FROM now() - query_start)::bigint AS query_age_s,
  extract(epoch FROM now() - state_change)::bigint AS state_age_s, age(backend_xmin) AS xmin_age,
  cardinality(pg_blocking_pids(pid)) AS blocked_by_n, pg_blocking_pids(pid) AS blocked_by, $REDACT AS query
  FROM pg_stat_activity WHERE pid <> pg_backend_pid() AND (xact_start IS NOT NULL OR backend_xmin IS NOT NULL OR state = 'active')
  ORDER BY xact_start NULLS LAST LIMIT 50")"

run prepared_xacts "$(agg "SELECT gid, prepared, owner, database, age(transaction) AS xid_age FROM pg_prepared_xacts ORDER BY prepared")"

if [ "$VNUM" -ge 130000 ]; then SLOTX="wal_status, safe_wal_size,"; else SLOTX=""; fi
run slots "$(agg "SELECT slot_name, slot_type, plugin, database, active, temporary, $SLOTX age(xmin) AS xmin_age, age(catalog_xmin) AS catalog_xmin_age,
  CASE WHEN pg_is_in_recovery() THEN NULL ELSE pg_wal_lsn_diff(pg_current_wal_lsn(), restart_lsn) END AS retained_bytes
  FROM pg_replication_slots ORDER BY 1")"

run replication "$(agg "SELECT application_name, client_addr::text, state, sync_state,
  extract(epoch FROM write_lag) AS write_lag_s, extract(epoch FROM flush_lag) AS flush_lag_s, extract(epoch FROM replay_lag) AS replay_lag_s,
  pg_wal_lsn_diff(sent_lsn, replay_lsn) AS replay_gap_bytes, age(backend_xmin) AS xmin_age FROM pg_stat_replication ORDER BY 1")"

run standby "SELECT json_build_object('replay_delay_s', CASE WHEN pg_is_in_recovery() THEN extract(epoch FROM now() - pg_last_xact_replay_timestamp()) END,
  'conflicts', (SELECT row_to_json(c) FROM pg_stat_database_conflicts c WHERE datname = current_database()))"

if [ "$VNUM" -ge 150000 ]; then
  run subscriptions "$(agg "SELECT s.subname, s.pid, s.last_msg_receipt_time, st.apply_error_count, st.sync_error_count
    FROM pg_stat_subscription s LEFT JOIN pg_stat_subscription_stats st USING (subid) WHERE s.relid IS NULL")"
else
  run subscriptions "$(agg "SELECT subname, pid, last_msg_receipt_time FROM pg_stat_subscription WHERE relid IS NULL")"
fi

[ "$VNUM" -ge 140000 ] && run wal_stats "SELECT row_to_json(w) FROM pg_stat_wal w"
run wal_dir "SELECT json_build_object('bytes', sum(size), 'files', count(*)) FROM pg_ls_waldir()"
run archiver "SELECT row_to_json(a) FROM pg_stat_archiver a"

if [ "$VNUM" -ge 170000 ]; then
  run checkpoints "SELECT json_build_object('timed', num_timed, 'requested', num_requested, 'write_ms', write_time, 'sync_ms', sync_time,
    'buffers', buffers_written, 'stats_reset', stats_reset) FROM pg_stat_checkpointer"
else
  run checkpoints "SELECT json_build_object('timed', checkpoints_timed, 'requested', checkpoints_req, 'write_ms', checkpoint_write_time,
    'sync_ms', checkpoint_sync_time, 'buffers', buffers_checkpoint, 'stats_reset', stats_reset) FROM pg_stat_bgwriter"
fi

[ "$VNUM" -ge 160000 ] && run io "$(agg "SELECT backend_type, object, context, reads, writes, extends, hits, evictions, fsyncs FROM pg_stat_io
  WHERE coalesce(reads, 0) + coalesce(writes, 0) + coalesce(extends, 0) + coalesce(hits, 0) > 0")"

run locks "$(agg "SELECT mode, granted, count(*) AS n FROM pg_locks GROUP BY 1, 2 ORDER BY 3 DESC")"

SYS="n.nspname NOT IN ('pg_catalog', 'information_schema') AND n.nspname !~ '^pg_(toast|temp)'"

run tables "$(agg "SELECT c.oid::bigint AS relid, n.nspname AS schema, c.relname AS name, c.relkind, c.relpersistence, c.relispartition,
  c.reltuples::bigint AS reltuples, c.relpages, pg_total_relation_size(c.oid) AS total_bytes, pg_relation_size(c.oid) AS table_bytes,
  coalesce(pg_total_relation_size(nullif(c.reltoastrelid, 0)), 0) AS toast_bytes, pg_indexes_size(c.oid) AS index_bytes,
  CASE WHEN c.relkind <> 'p' THEN age(c.relfrozenxid) END AS xid_age, CASE WHEN c.relkind <> 'p' THEN mxid_age(c.relminmxid) END AS mxid_age,
  c.reloptions, c.relrowsecurity AS rls, EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = c.oid AND k.contype = 'p') AS has_pk,
  s.seq_scan, s.seq_tup_read, s.idx_scan, s.n_tup_ins, s.n_tup_upd, s.n_tup_del, s.n_tup_hot_upd, s.n_live_tup, s.n_dead_tup,
  s.n_mod_since_analyze, s.last_vacuum, s.last_autovacuum, s.last_analyze, s.last_autoanalyze,
  s.vacuum_count, s.autovacuum_count, s.analyze_count, s.autoanalyze_count,
  io.heap_blks_read, io.heap_blks_hit, io.idx_blks_read, io.idx_blks_hit
  FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace
  LEFT JOIN pg_stat_user_tables s ON s.relid = c.oid LEFT JOIN pg_statio_user_tables io ON io.relid = c.oid
  WHERE c.relkind IN ('r', 'm', 'p') AND $SYS ORDER BY total_bytes DESC LIMIT 1000")"

run bloat "$(agg "WITH w AS (SELECT schemaname, tablename, sum(avg_width * (1 - null_frac)) AS width FROM pg_stats GROUP BY 1, 2)
  SELECT n.nspname AS schema, c.relname AS name, c.relpages,
  ceil(c.reltuples * (28 + w.width) / ((current_setting('block_size')::int - 24) *
    coalesce((SELECT split_part(o, '=', 2)::int FROM unnest(c.reloptions) o WHERE o LIKE 'fillfactor=%'), 100) / 100.0))::bigint AS expected_pages
  FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace JOIN w ON w.schemaname = n.nspname AND w.tablename = c.relname
  WHERE c.relkind IN ('r', 'm') AND c.relpages > 1280 AND c.reltuples > 0 AND $SYS ORDER BY c.relpages DESC LIMIT 300")"

run indexes "$(agg "SELECT i.indexrelid::bigint AS indexrelid, i.indrelid::bigint AS relid, n.nspname AS schema, t.relname AS table_name,
  ic.relname AS name, am.amname AS method, pg_relation_size(i.indexrelid) AS bytes, s.idx_scan, s.idx_tup_read, s.idx_tup_fetch,
  i.indisunique AS is_unique, i.indisprimary AS is_primary, i.indisvalid AS is_valid, i.indisready AS is_ready,
  (EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.indexrelid)) AS backs_constraint,
  i.indkey::text AS indkey, i.indclass::text AS indclass, coalesce(pg_get_expr(i.indexprs, i.indrelid), '') AS exprs,
  coalesce(pg_get_expr(i.indpred, i.indrelid), '') AS pred, pg_get_indexdef(i.indexrelid) AS def, io.idx_blks_read, io.idx_blks_hit
  FROM pg_index i JOIN pg_class ic ON ic.oid = i.indexrelid JOIN pg_class t ON t.oid = i.indrelid
  JOIN pg_namespace n ON n.oid = t.relnamespace JOIN pg_am am ON am.oid = ic.relam
  LEFT JOIN pg_stat_user_indexes s ON s.indexrelid = i.indexrelid LEFT JOIN pg_statio_user_indexes io ON io.indexrelid = i.indexrelid
  WHERE $SYS ORDER BY bytes DESC LIMIT 2000")"

run fk_unindexed "$(agg "SELECT k.conname, n.nspname AS schema, t.relname AS table_name, rt.relname AS ref_table, pg_relation_size(k.conrelid) AS table_bytes,
  (SELECT string_agg(a.attname, ', ' ORDER BY x.ord) FROM unnest(k.conkey) WITH ORDINALITY x(attnum, ord)
     JOIN pg_attribute a ON a.attrelid = k.conrelid AND a.attnum = x.attnum) AS columns
  FROM pg_constraint k JOIN pg_class t ON t.oid = k.conrelid JOIN pg_namespace n ON n.oid = t.relnamespace JOIN pg_class rt ON rt.oid = k.confrelid
  WHERE k.contype = 'f' AND $SYS AND NOT EXISTS (
    SELECT 1 FROM pg_index i WHERE i.indrelid = k.conrelid AND i.indpred IS NULL
      AND (SELECT array_agg(v ORDER BY v) FROM unnest((string_to_array(i.indkey::text, ' ')::int2[])[1:cardinality(k.conkey)]) v)
        = (SELECT array_agg(v ORDER BY v) FROM unnest(k.conkey) v))
  ORDER BY table_bytes DESC LIMIT 300")"

run sequences "$(agg "SELECT s.schemaname AS schema, s.sequencename AS name, s.data_type::text, s.last_value, s.max_value, s.increment_by,
  col.table_name, col.column_name, col.column_type
  FROM pg_sequences s LEFT JOIN LATERAL (
    SELECT t.relname AS table_name, a.attname AS column_name, format_type(a.atttypid, a.atttypmod) AS column_type
    FROM pg_depend d JOIN pg_class sc ON sc.oid = d.objid JOIN pg_namespace sn ON sn.oid = sc.relnamespace
    JOIN pg_class t ON t.oid = d.refobjid JOIN pg_attribute a ON a.attrelid = d.refobjid AND a.attnum = d.refobjsubid
    WHERE d.classid = 'pg_class'::regclass AND d.refclassid = 'pg_class'::regclass AND d.deptype IN ('a', 'i')
      AND sn.nspname = s.schemaname AND sc.relname = s.sequencename LIMIT 1) col ON true
  WHERE s.schemaname NOT IN ('pg_catalog', 'information_schema') ORDER BY 1, 2 LIMIT 1000")"

run column_types "$(agg "SELECT n.nspname AS schema, c.relname AS table_name, a.attname AS column_name, format_type(a.atttypid, a.atttypmod) AS type
  FROM pg_attribute a JOIN pg_class c ON c.oid = a.attrelid JOIN pg_namespace n ON n.oid = c.relnamespace
  WHERE c.relkind IN ('r', 'p') AND NOT c.relispartition AND a.attnum > 0 AND NOT a.attisdropped AND $SYS
    AND a.atttypid IN ('timestamp'::regtype, 'json'::regtype, 'money'::regtype, 'bpchar'::regtype)
  ORDER BY 1, 2, 3 LIMIT 500")"

run extended_stats "SELECT json_build_object('count', count(*)) FROM pg_statistic_ext"

run roles "$(agg "SELECT rolname, rolsuper, rolcreaterole, rolcreatedb, rolreplication, rolbypassrls, rolcanlogin, rolvaliduntil, rolconnlimit
  FROM pg_roles WHERE rolname !~ '^pg_' ORDER BY 1")"

run public_schema "SELECT json_build_object('exists', EXISTS (SELECT 1 FROM pg_namespace WHERE nspname = 'public'),
  'public_can_create', CASE WHEN EXISTS (SELECT 1 FROM pg_namespace WHERE nspname = 'public') THEN has_schema_privilege('public', 'public', 'CREATE') END)"

run hba "$(agg "SELECT line_number, type, database, user_name, address, netmask, auth_method, error FROM pg_hba_file_rules")"

API_ROLES=$("${PSQL[@]}" -c "SELECT string_agg(quote_literal(rolname), ',') FROM pg_roles WHERE rolname IN ('anon', 'authenticated')" 2>/dev/null)
if [ -n "$API_ROLES" ]; then
  run api_tables_without_rls "$(agg "SELECT n.nspname AS schema, c.relname AS name, r.rolname AS exposed_to
    FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace CROSS JOIN (SELECT rolname FROM pg_roles WHERE rolname IN ($API_ROLES)) r
    WHERE c.relkind IN ('r', 'p') AND NOT c.relrowsecurity AND $SYS
      AND has_schema_privilege(r.rolname, n.oid, 'USAGE') AND has_table_privilege(r.rolname, c.oid, 'SELECT')
    ORDER BY 1, 2 LIMIT 300")"
fi

HAS_PGSS=$("${PSQL[@]}" -c "SELECT count(*) FROM pg_extension WHERE extname = 'pg_stat_statements'" 2>/dev/null)
if [ "${HAS_PGSS:-0}" = "1" ]; then
  if [ "$VNUM" -ge 130000 ]; then T=total_exec_time M=mean_exec_time; else T=total_time M=mean_time; fi
  run statements "$(agg "SELECT queryid::text AS queryid, (SELECT rolname FROM pg_roles WHERE oid = userid) AS role, calls,
    $T AS total_ms, $M AS mean_ms, rows, shared_blks_hit, shared_blks_read, temp_blks_written,
    left(regexp_replace(query, '\s+', ' ', 'g'), 160) AS query
    FROM pg_stat_statements WHERE dbid = (SELECT oid FROM pg_database WHERE datname = current_database()) AND query !~ 'diag_pg'
    ORDER BY $T DESC LIMIT 100")"
  [ "$VNUM" -ge 140000 ] && run statements_info "SELECT row_to_json(i) FROM pg_stat_statements_info i"
fi

PROG="{" FILES=()
for s in "${SECTIONS[@]}"; do
  PROG+="\"$s\": \$${s}[0], "
  FILES+=(--slurpfile "$s" "$TMP/$s.json")
done
ERRS=()
for s in "${SECTIONS[@]}"; do [ -f "$TMP/$s.error" ] && ERRS+=(--slurpfile "e_$s" "$TMP/$s.error"); done
EPROG="{"
for s in "${SECTIONS[@]}"; do [ -f "$TMP/$s.error" ] && EPROG+="\"$s\": \$e_${s}[0], "; done
PROG+="\"errors\": ${EPROG%, }}}"
jq -n "${FILES[@]}" ${ERRS[@]+"${ERRS[@]}"} "$PROG" >"$TMP/raw.json" || {
  echo "collect.sh: failed to assemble snapshot" >&2
  exit 1
}

jq -f "$HERE/findings.jq" "$TMP/raw.json" >"$TMP/findings.json" || {
  echo "collect.sh: findings evaluation failed" >&2
  exit 1
}
jq --slurpfile f "$TMP/findings.json" '. + {findings: $f[0]}' "$TMP/raw.json" >"$TMP/snapshot.json"

if [ "$TO_STDOUT" = 1 ]; then
  cat "$TMP/snapshot.json"
  exit 0
fi

SYSID=$(jq -r '.control.system_identifier // empty' "$TMP/snapshot.json")
DB=$(jq -r '.meta.database' "$TMP/snapshot.json")
HOSTID=$(jq -r '.meta.server_addr // empty' "$TMP/snapshot.json")
HOSTID=${HOSTID:-${PGHOST:-local}}
PORT=$(jq -r '.meta.server_port // empty' "$TMP/snapshot.json")
PORT=${PORT:-${PGPORT:-5432}}
if [ -n "$SYSID" ]; then CID="$SYSID-$DB"; else CID="$HOSTID-$PORT-$DB"; fi
CID=$(printf '%s' "$CID" | tr -c 'A-Za-z0-9._-' '_')
DIR=${DIR:-${XDG_STATE_HOME:-$HOME/.local/state}/diagnose-postgres/$CID}
mkdir -p "$DIR" && chmod 700 "$DIR"
NAME=$(date -u +%Y%m%dT%H%M%SZ)${LABEL:+-$(printf '%s' "$LABEL" | tr -c 'A-Za-z0-9._-' '_')}
cp "$TMP/snapshot.json" "$DIR/$NAME.json" && chmod 600 "$DIR/$NAME.json"

jq -r '"\(.meta.database) on PostgreSQL \(.meta.version)\(if .meta.in_recovery then " (replica)" else "" end): " +
  "\([.findings[] | select(.sev == "critical")] | length) critical, \([.findings[] | select(.sev == "warning")] | length) warning, " +
  "\([.findings[] | select(.sev == "info")] | length) info" +
  (if (.errors | length) > 0 then "; could not read: \(.errors | keys | join(", "))" else "" end)' "$DIR/$NAME.json" >&2
echo "$DIR/$NAME.json"
