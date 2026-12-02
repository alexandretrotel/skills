def ts: if . == null then null else (.[0:19] + "Z" | fromdateiso8601) end;
def num: if . == null then null else tonumber end;
def f($id; $sev; $obj; $val; $msg): {id: $id, sev: $sev, object: $obj, value: $val, msg: $msg};
def mb: (. / 1048576 | floor);
def gb: (. / 1073741824 * 10 | floor / 10);
def pct: (. * 1000 | floor / 10);
def hsize: if . >= 1073741824 then "\(gb) GB" else "\(mb) MB" end;
def rel: "\(.schema).\(.name)";
def eol: {"11": "2023-11-09", "12": "2024-11-21", "13": "2025-11-13", "14": "2026-11-12", "15": "2027-11-11", "16": "2028-11-09", "17": "2029-11-08", "18": "2030-11-14", "19": "2031-11-13"};

. as $s
| def setting($n): (($s.settings // []) | map(select(.name == $n)) | first | .setting) // null;
($s.meta.now | ts) as $now
| ($s.meta.stats_reset | ts) as $reset
| (if $reset == null then null else ($now - $reset) / 86400 end) as $stats_days
| (($now - ($s.meta.postmaster_start | ts)) / 86400) as $uptime_days
| ($s.meta.version_num // 0) as $v
| (($v / 10000) | floor | tostring) as $major
| ((setting("max_connections") | num) // 100) as $maxconn
| ((setting("superuser_reserved_connections") | num) // 3) as $reserved
| ((setting("autovacuum_freeze_max_age") | num) // 200000000) as $freeze_max
| ((setting("block_size") | num) // ($s.meta.block_size // 8192)) as $bs
| ($s.tables // []) as $tables
| ($s.indexes // []) as $indexes
| ($s.activity_summary // []) as $act
| [
  (eol[$major] // null | select(. != null) | (. + "T00:00:00Z" | fromdateiso8601) as $e
    | if $e < $now then f("V1"; "critical"; "server"; $s.meta.version; "PostgreSQL \($major) reached end of life on \(eol[$major]): no more security fixes")
      elif $e - $now < 365 * 86400 then f("V1"; "warning"; "server"; $s.meta.version; "PostgreSQL \($major) reaches end of life on \(eol[$major]); plan the major upgrade")
      else empty end),
  (if ([($s.extensions // [])[] | select(.name == "pg_stat_statements")] | length) == 0
     then f("V2"; "warning"; "pg_stat_statements"; null; "pg_stat_statements is not installed in this database: no per-query statistics") else empty end),
  (($s.extensions // [])[] | select(.available != null and .installed != .available)
     | f("V3"; "info"; "extension \(.name)"; "\(.installed) -> \(.available)"; "Extension \(.name) \(.installed) can be updated to \(.available) (ALTER EXTENSION ... UPDATE)")),

  (if setting("autovacuum") == "off" then f("G1"; "critical"; "autovacuum"; "off"; "autovacuum is off: dead tuples and transaction ID age will grow until wraparound shutdown") else empty end),
  (if setting("shared_buffers") == "16384" then f("G2"; "warning"; "shared_buffers"; "128MB"; "shared_buffers is still the 128MB default; typical is ~25% of RAM") else empty end),
  (if setting("idle_in_transaction_session_timeout") == "0" then f("G3"; "warning"; "idle_in_transaction_session_timeout"; "0"; "No idle-in-transaction timeout: a forgotten open transaction can hold back vacuum indefinitely") else empty end),
  (if setting("random_page_cost") == "4" then f("G4"; "info"; "random_page_cost"; "4"; "random_page_cost is the spinning-disk default 4; on SSD/cloud storage 1.1 is usual") else empty end),
  ([("log_min_duration_statement", "-1"), ("log_lock_waits", "off"), ("track_io_timing", "off"), ("log_autovacuum_min_duration", "-1"), ("log_temp_files", "-1")] as [$n, $bad]
     | select(setting($n) == $bad) | f("G5"; "info"; $n; $bad; "\($n) = \($bad): this signal is not being recorded")),
  (($s.settings // [])[] | select(.pending_restart == true) | f("G6"; "warning"; .name; .setting; "\(.name) was changed but needs a restart to take effect")),
  (if $maxconn > 500 then f("G7"; "warning"; "max_connections"; $maxconn; "max_connections = \($maxconn): each backend costs memory; use a pooler instead of raising it") else empty end),
  (if setting("maintenance_work_mem") == "65536" then f("G8"; "info"; "maintenance_work_mem"; "64MB"; "maintenance_work_mem is the 64MB default: slow index builds and vacuums on large tables") else empty end),

  (([$act[] | select(.backend_type == "client backend") | .n] | add // 0) as $used
   | ($used / ([$maxconn - $reserved, 1] | max)) as $ratio
   | if $ratio >= 0.9 then f("K1"; "critical"; "connections"; "\($used)/\($maxconn)"; "\($ratio | pct)% of usable connections in use")
     elif $ratio >= 0.8 then f("K1"; "warning"; "connections"; "\($used)/\($maxconn)"; "\($ratio | pct)% of usable connections in use") else empty end),
  (($s.activity_top // [])[] | select(.state == "idle in transaction" or .state == "idle in transaction (aborted)") | select((.state_age_s // 0) > 60)
     | f("K2"; (if .state_age_s > 3600 then "critical" else "warning" end); "pid \(.pid) (\(.usename // "?")/\(.application_name // ""))"; .state_age_s;
         "Idle in transaction for \(.state_age_s / 60 | floor) min: holds locks and blocks vacuum cleanup")),
  (($s.activity_top // [])[] | select(.state == "active" and .backend_type == "client backend" and (.query_age_s // 0) > 300)
     | f("K3"; "warning"; "pid \(.pid) (\(.usename // "?"))"; .query_age_s; "Query running for \(.query_age_s / 60 | floor) min: \(.query)")),
  (([$act[] | select(.backend_type == "client backend") | .n] | add // 0) as $used
   | ([$act[] | select(.backend_type == "client backend" and .state == "idle") | .n] | add // 0) as $idle
   | if $used > 50 and $idle / $used > 0.7 then f("K4"; "info"; "connections"; "\($idle) idle of \($used)"; "Most connections are idle: a pooler (PgBouncer, Supavisor) would cut memory use") else empty end),

  (($s.statements // []) | (map(.total_ms) | add // 0) as $tot | .[0:5][]
     | select($tot > 0 and .total_ms / $tot > 0.1)
     | f("Q1"; "info"; "queryid \(.queryid)"; (.total_ms / $tot | pct); "\(.total_ms / $tot | pct)% of total query time (\(.calls) calls, \(.mean_ms * 10 | floor / 10) ms avg): \(.query)")),
  (($s.statements // [])[] | select((.temp_blks_written // 0) * $bs > 1073741824)
     | f("Q2"; "warning"; "queryid \(.queryid)"; (.temp_blks_written * $bs | gb); "Spilled \(.temp_blks_written * $bs | gb) GB to temp files: work_mem too small for it or a missing index: \(.query)")),
  (($s.statements // [])[] | select((.shared_blks_read // 0) > 100000 and (.shared_blks_hit / ((.shared_blks_hit + .shared_blks_read) | if . == 0 then 1 else . end)) < 0.9)
     | f("Q3"; "info"; "queryid \(.queryid)"; .shared_blks_read; "Reads mostly from disk (\(.shared_blks_hit / (.shared_blks_hit + .shared_blks_read) | pct)% cache hit): \(.query)")),
  (if ($s.statements_info.dealloc // 0) > 0 then f("Q4"; "info"; "pg_stat_statements"; $s.statements_info.dealloc; "pg_stat_statements evicted entries \($s.statements_info.dealloc) times; raise pg_stat_statements.max") else empty end),

  ($indexes[] | select(.idx_scan == 0 and (.is_unique | not) and (.backs_constraint | not) and .bytes > 1048576)
     | if $stats_days != null and $stats_days >= 7 then f("I1"; "warning"; "\(.schema).\(.name)"; (.bytes | mb); "Never scanned in \($stats_days | floor) days of stats, \(.bytes | mb) MB: costs every write. Check replicas before dropping")
       else f("I1"; "info"; "\(.schema).\(.name)"; (.bytes | mb); "No scans yet, \(.bytes | mb) MB, but stats history is \(if $stats_days == null then "of unknown length (never reset; server up \($uptime_days | floor) days)" else "only \($stats_days | floor) days" end): confirm with a later run before dropping") end),
  ($indexes | group_by([.relid, .indkey, .indclass, .exprs, .pred])[] | select(length > 1)
     | f("I2"; "warning"; (map("\(.schema).\(.name)") | join(" = ")); (map(.bytes) | add | mb); "Duplicate indexes: keep one, drop the rest")),
  ($indexes[] | select(.is_valid == false)
     | f("I3"; "warning"; "\(.schema).\(.name)"; (.bytes | mb); "Invalid index (failed CONCURRENTLY build): maintained on writes, never used. Drop and rebuild")),
  (($s.fk_unindexed // [])[] | select(.table_bytes > 10485760)
     | f("I4"; "warning"; "\(.schema).\(.table_name) (\(.columns))"; (.table_bytes | mb); "Foreign key \(.conname) -> \(.ref_table) has no index: deletes/updates on \(.ref_table) scan this table")),
  ($tables[] | select((.n_live_tup // 0) > 100000 and (.seq_scan // 0) > 1000 and ((.seq_tup_read // 0) / ([.seq_scan, 1] | max)) > 10000 and (.seq_scan > (.idx_scan // 0)))
     | f("I5"; "warning"; rel; .seq_scan; "\(.seq_scan) sequential scans averaging \((.seq_tup_read / .seq_scan) | floor) rows on a \(.n_live_tup)-row table: likely a missing index")),

  (($s.bloat // [])[] | select(.expected_pages > 0) | ((.relpages - .expected_pages) * $bs) as $waste
     | select($waste > 104857600 and (.relpages - .expected_pages) / .relpages > 0.5)
     | f("T1"; "warning"; rel; ($waste | mb); "Estimated \((.relpages - .expected_pages) / .relpages | pct)% bloat (~\($waste | mb) MB): use pg_repack or VACUUM FULL in a window")),
  ($tables[] | select((.n_tup_upd // 0) > 100000 and (.n_tup_hot_upd // 0) / .n_tup_upd < 0.5 and ((.reloptions // []) | map(select(startswith("fillfactor"))) | length) == 0)
     | f("T2"; "info"; rel; ((.n_tup_hot_upd // 0) / .n_tup_upd | pct); "Only \((.n_tup_hot_upd // 0) / .n_tup_upd | pct)% HOT updates on an update-heavy table: consider fillfactor 80-90 or fewer indexed columns")),
  ($tables[] | select(.relpersistence == "u") | f("T3"; "info"; rel; null; "Unlogged table: emptied after a crash and not replicated")),

  ($tables[] | select(.relkind == "r" and (.n_live_tup // 0) > 10000 and (.n_dead_tup // 0) > 10000 and .n_dead_tup / (.n_live_tup + .n_dead_tup) > 0.2)
     | f("M1"; "warning"; rel; (.n_dead_tup / (.n_live_tup + .n_dead_tup) | pct); "\(.n_dead_tup / (.n_live_tup + .n_dead_tup) | pct)% dead tuples (\(.n_dead_tup)): autovacuum is not keeping up or something holds the xmin horizon")),
  ($tables[] | select(.relkind == "r" and .last_vacuum == null and .last_autovacuum == null and ((.n_dead_tup // 0) + (.n_tup_ins // 0)) > 50000)
     | f("M2"; "warning"; rel; null; "Never vacuumed although it has changed: check autovacuum thresholds for this table")),
  (($s.databases // [])[] | select(.xid_age != null) | . as $d
     | if $d.xid_age > 1200000000 then f("M3"; "critical"; "database \($d.datname)"; $d.xid_age; "Transaction ID age \($d.xid_age): wraparound protection stops writes near 2.1 billion")
       elif $d.xid_age > 500000000 then f("M3"; "warning"; "database \($d.datname)"; $d.xid_age; "Transaction ID age \($d.xid_age) (anti-wraparound vacuum starts at \($freeze_max))")
       else empty end),
  (($s.databases // [])[] | select(.mxid_age != null and .mxid_age > 500000000)
     | f("M4"; (if .mxid_age > 1200000000 then "critical" else "warning" end); "database \(.datname)"; .mxid_age; "Multixact ID age \(.mxid_age): heading towards multixact wraparound")),
  ($tables[] | select(.xid_age != null and .xid_age > $freeze_max * 1.5)
     | f("M5"; "warning"; rel; .xid_age; "Table XID age \(.xid_age) is far past autovacuum_freeze_max_age \($freeze_max): its anti-wraparound vacuum is not finishing")),
  (($s.activity_top // [])[] | select((.xmin_age // 0) > 10000000 or ((.xact_age_s // 0) > 3600 and .backend_type == "client backend"))
     | f("M6"; "warning"; "pid \(.pid) (\(.usename // .backend_type))"; (.xact_age_s // .xmin_age); "Transaction open for \((.xact_age_s // 0) / 60 | floor) min holds the xmin horizon: vacuum cannot remove newer dead tuples")),
  (($s.prepared_xacts // [])[] | f("M6"; "warning"; "prepared transaction \(.gid)"; .xid_age; "Prepared transaction since \(.prepared) holds the xmin horizon and locks until COMMIT/ROLLBACK PREPARED")),
  (($s.slots // [])[] | select(((.xmin_age // 0) > 10000000) or ((.catalog_xmin_age // 0) > 10000000))
     | f("M6"; "warning"; "slot \(.slot_name)"; ([.xmin_age, .catalog_xmin_age] | max); "Replication slot holds the xmin horizon (age \([.xmin_age, .catalog_xmin_age] | max))")),
  (([$act[] | select(.backend_type == "autovacuum worker") | .n] | add // 0) as $avw
   | ((setting("autovacuum_max_workers") | num) // 3) as $avmax
   | if $avw >= $avmax then f("M7"; "info"; "autovacuum workers"; "\($avw)/\($avmax)"; "All autovacuum workers busy at snapshot time; if this persists across runs, vacuum is falling behind") else empty end),

  ($s.checkpoints // null | select(. != null and (.timed + .requested) > 10) | (.requested / (.timed + .requested)) as $r
     | select($r > 0.2) | f("W1"; "warning"; "checkpoints"; ($r | pct); "\($r | pct)% of checkpoints forced by WAL volume: raise max_wal_size")),
  ($s.archiver // null | select(. != null and setting("archive_mode") != "off" and (.failed_count // 0) > 0
     and ((.last_failed_time | ts) // 0) > ((.last_archived_time | ts) // 0))
     | f("W2"; "critical"; "archiver"; .failed_count; "WAL archiving is failing (last failure \(.last_failed_time)): pg_wal will fill up and backups/PITR are broken")),
  ($s.wal_dir.bytes // null | select(. != null) | . as $b | (((setting("max_wal_size") | num) // 1024) * 1048576) as $max
     | select($b > 2 * $max) | f("W3"; "warning"; "pg_wal"; ($b | gb); "pg_wal holds \($b | hsize), over twice max_wal_size: a slot, failing archiver or wal_keep_size retains WAL")),
  (if setting("wal_compression") == "off" then f("W4"; "info"; "wal_compression"; "off"; "wal_compression is off: full-page images inflate WAL") else empty end),

  (($s.slots // [])[] | select(.active == false)
     | f("R1"; (if (.wal_status == "lost" or .wal_status == "unreserved" or (.retained_bytes // 0) > 10737418240) then "critical" else "warning" end);
         "slot \(.slot_name)"; ((.retained_bytes // 0) | gb); "Inactive \(.slot_type) slot retains \((.retained_bytes // 0) | hsize) of WAL\(if .wal_status then " (wal_status \(.wal_status))" else "" end): drop it if its consumer is gone")),
  (($s.replication // [])[] | select((.replay_lag_s // 0) > 60 or (.replay_gap_bytes // 0) > 1073741824)
     | f("R2"; "warning"; "replica \(.application_name)"; .replay_lag_s; "Replica behind by \(.replay_lag_s // 0 | floor) s / \((.replay_gap_bytes // 0) | gb) GB")),
  ($s.standby.replay_delay_s // null | select(. != null and . > 60) | f("R2"; "warning"; "this replica"; (. | floor); "Last replayed transaction is \(. | floor) s old (may be normal if the primary is idle)")),
  (($s.subscriptions // [])[] | select((.apply_error_count // 0) + (.sync_error_count // 0) > 0)
     | f("R3"; "warning"; "subscription \(.subname)"; (.apply_error_count + .sync_error_count); "Logical replication errors on this subscription")),

  (($s.activity_top // [])[] | select((.blocked_by_n // 0) > 0 and (.query_age_s // 0) > 30)
     | f("L1"; "warning"; "pid \(.pid)"; .query_age_s; "Blocked for \(.query_age_s) s by pid \(.blocked_by | map(tostring) | join(", ")): \(.query)")),
  (($s.databases // [])[] | select(.datname == $s.meta.database and (.deadlocks // 0) > 0)
     | f("L2"; "info"; "database \(.datname)"; .deadlocks; "\(.deadlocks) deadlocks since stats reset; compare runs to see the rate")),

  (($s.databases // [])[] | select(.datname == $s.meta.database and ((.blks_read // 0) + (.blks_hit // 0)) > 1000000)
     | (.blks_hit / (.blks_hit + .blks_read)) as $h | select($h < 0.95)
     | f("C1"; (if $h < 0.9 then "warning" else "info" end); "database \(.datname)"; ($h | pct); "Buffer cache hit ratio \($h | pct)%: working set larger than shared_buffers + OS cache, or scans missing indexes")),
  (($s.databases // [])[] | select(.datname == $s.meta.database and (.temp_bytes // 0) > 10737418240)
     | f("C2"; "info"; "database \(.datname)"; (.temp_bytes | gb); "\(.temp_bytes | gb) GB written to temp files since stats reset: see Q2 for the queries")),

  ($tables[] | select(.relkind == "r" and (.has_pk | not) and (.relispartition | not) and (.reltuples // 0) > 1000)
     | f("S1"; "warning"; rel; .reltuples; "No primary key: logical replication can't update/delete its rows, and duplicates go unnoticed")),
  (($s.sequences // [])[] | select(.last_value != null)
     | (if (.column_type // "") == "integer" then 2147483647 elif (.column_type // "") == "smallint" then 32767 else null end) as $colmax
     | ([.max_value, ($colmax // .max_value)] | min) as $cap
     | (.last_value / $cap) as $used | select($used > 0.5)
     | f("S2"; (if $used > 0.8 then "critical" else "warning" end); "\(.schema).\(.name)\(if .table_name then " (\(.table_name).\(.column_name) \(.column_type))" else "" end)";
         ($used | pct); "\($used | pct)% of the ID range used: inserts fail at \($cap). Migrate the column to bigint")),
  ([($s.sequences // [])[] | select(.last_value == null and .table_name != null)] | select(length > 0)
     | f("S2"; "info"; "\(length) sequence(s)"; (.[0:5] | map("\(.schema).\(.name)") | join(", ")); "Sequence usage unreadable (no privilege, or never used): ID exhaustion not checked for these")),
  (($s.column_types // []) | group_by(.type)[] | select(length > 0)
     | (.[0].type) as $t
     | if $t == "timestamp without time zone" then f("S3"; "info"; "\(length) column(s)"; (.[0:5] | map("\(.schema).\(.table_name).\(.column_name)") | join(", ")); "timestamp without time zone: values are ambiguous across time zones; prefer timestamptz")
       elif $t == "json" then f("S4"; "info"; "\(length) column(s)"; (.[0:5] | map("\(.schema).\(.table_name).\(.column_name)") | join(", ")); "json instead of jsonb: no indexing, reparsed on every access")
       elif $t == "money" then f("S4"; "info"; "\(length) column(s)"; (.[0:5] | map("\(.schema).\(.table_name).\(.column_name)") | join(", ")); "money type depends on lc_monetary; prefer numeric")
       elif ($t | startswith("character(")) then f("S4"; "info"; "\(length) column(s)"; (.[0:5] | map("\(.schema).\(.table_name).\(.column_name)") | join(", ")); "char(n) pads with spaces; prefer text or varchar")
       else empty end),
  ($tables[] | select(.relkind == "r" and (.relispartition | not) and .total_bytes > 107374182400)
     | f("S5"; "info"; rel; (.total_bytes | gb); "\(.total_bytes | gb) GB unpartitioned: consider partitioning if queries and retention follow a key like time")),

  ($tables[] | select(.relkind == "r" and (.n_live_tup // 0) > 10000 and (.n_mod_since_analyze // 0) > 0.2 * .n_live_tup and .n_mod_since_analyze > 10000)
     | f("A1"; "warning"; rel; .n_mod_since_analyze; "\(.n_mod_since_analyze) rows changed since the last ANALYZE: planner estimates are stale")),
  ($tables[] | select(.relkind == "r" and .last_analyze == null and .last_autoanalyze == null and (.n_live_tup // 0) > 10000)
     | f("A1"; "warning"; rel; null; "Never analyzed: the planner is guessing")),

  (($s.roles // [])[] | select(.rolsuper and .rolcanlogin and (.rolname | IN("postgres", "rdsadmin", "supabase_admin", "cloudsqladmin", "azure_superuser") | not))
     | f("X1"; "warning"; "role \(.rolname)"; null; "Extra login superuser: apps should not connect as superuser")),
  (if $s.public_schema.public_can_create == true then f("X2"; "warning"; "schema public"; null; "Any role can CREATE in schema public (pre-15 default): REVOKE CREATE ON SCHEMA public FROM PUBLIC") else empty end),
  (if setting("password_encryption") == "md5" then f("X3"; "warning"; "password_encryption"; "md5"; "Passwords stored as MD5; switch to scram-sha-256 and reset passwords") else empty end),
  (($s.hba // [])[] | select(.auth_method == "trust" and .type != "local")
     | f("X3"; "critical"; "pg_hba.conf line \(.line_number)"; .address; "trust authentication over the network: no password required")),
  (($s.hba // [])[] | select(.auth_method == "md5" or .auth_method == "password")
     | f("X3"; "warning"; "pg_hba.conf line \(.line_number)"; .auth_method; "\(.auth_method) authentication; use scram-sha-256")),
  (if setting("ssl") == "off" and (setting("listen_addresses") // "") != "localhost" and (setting("listen_addresses") // "") != "" then f("X4"; "warning"; "ssl"; "off"; "SSL is off while listening on the network") else empty end),
  (($s.api_tables_without_rls // []) | group_by([.schema, .name])[]
     | f("X5"; "critical"; "\(.[0].schema).\(.[0].name)"; (map(.exposed_to) | join(", ")); "Readable by the API roles (\(map(.exposed_to) | join(", "))) without row-level security: every row is public")),
  (($s.roles // [])[] | select((.rolbypassrls or .rolcreaterole) and (.rolsuper | not) and .rolcanlogin)
     | f("X6"; "info"; "role \(.rolname)"; null; "Login role with \(if .rolbypassrls then "BYPASSRLS" else "CREATEROLE" end): make sure it's an admin role, not an app role")),

  (if setting("archive_mode") == "off" and ($s.meta.in_recovery | not) then f("B1"; "warning"; "archive_mode"; "off"; "No WAL archiving: no point-in-time recovery unless the platform does backups itself. Confirm how backups are taken") else empty end),
  ($s.archiver // null | select(. != null and setting("archive_mode") != "off" and .last_archived_time != null)
     | (($now - (.last_archived_time | ts)) / 3600) as $h | select($h > 24)
     | f("B2"; "warning"; "archiver"; ($h | floor); "Last WAL archived \($h | floor) h ago"))
]
| map(select(. != null))
| sort_by({"critical": 0, "warning": 1, "info": 2}[.sev], .id, .object)
