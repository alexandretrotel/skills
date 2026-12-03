# Postgres checks

IDs are for citing in reports and in `log-fix.sh`. "Auto" checks are computed by `scripts/findings.jq` from a snapshot; "manual" ones need a question, a plan, or access the snapshot doesn't have. Thresholds are starting points: a 2% dead-tuple table can matter more than a 40% one if it's the hot path. Before running a fix, read the **Cost** column and say it out loud.

Fix guidance for schemas and queries: if the Supabase `supabase-postgres-best-practices` skill is available (it covers Postgres anywhere), load it with `find-evidence` (its rung 0) rather than improvising. Check version-specific syntax and catalog columns against the server's major version with `find-evidence`.

## Server and versions (V)

| ID | Signal | Threshold | Fix | Cost |
|---|---|---|---|---|
| V1 | Major version end of life | past EOL: critical; < 12 months: warning | Plan a major upgrade (`pg_upgrade`, logical replication, or the platform's upgrade) | Downtime or a migration project |
| V1m | Minor version behind (manual) | Not the latest minor of its major | Minor upgrade: binary swap and restart; read the release notes for required post-steps (reindex, etc.) | Restart |
| V2 | `pg_stat_statements` missing | not in this database | `shared_preload_libraries += pg_stat_statements`, then `CREATE EXTENSION` | Restart for the preload |
| V3 | Extension update available | installed ≠ default version | `ALTER EXTENSION x UPDATE` | Short lock; read the extension's notes |

## Configuration (G)

Memory checks need the machine's RAM, which SQL can't see: ask, or read it from the platform's instance size.

| ID | Signal | Threshold | Fix | Cost |
|---|---|---|---|---|
| G1 | `autovacuum = off` | any | `ALTER SYSTEM SET autovacuum = on` + reload | None |
| G2 | `shared_buffers` default 128MB | default | ~25% of RAM (managed services often set it) | Restart |
| G3 | No `idle_in_transaction_session_timeout` | `0` | e.g. `'5min'` globally or per app role | Reload; kills idle-in-transaction sessions after that time |
| G4 | `random_page_cost = 4` | on SSD or cloud disks | `1.1` | Reload; plans change, so watch Q* on the next run |
| G5 | Signals not recorded | `log_min_duration_statement`, `log_lock_waits`, `track_io_timing`, `log_autovacuum_min_duration`, `log_temp_files` off | e.g. `log_min_duration_statement = '500ms'`, `log_lock_waits = on`, `track_io_timing = on` (check timing overhead with `pg_test_timing`) | Reload; log volume |
| G6 | Setting pending restart | `pending_restart` | Schedule a restart | Restart |
| G7 | `max_connections` > 500 | > 500 | Pooler (PgBouncer, Supavisor, RDS Proxy) and lower the limit | Restart to lower it |
| G8 | `maintenance_work_mem` default | 64MB | 512MB–2GB depending on RAM; `autovacuum_work_mem` separately | Reload |
| G9m | `work_mem` sizing (manual) | Temp spills (Q2, C2) | Raise per role or per query (`SET LOCAL work_mem`) before raising it globally: it applies per sort/hash node, per connection | Memory pressure if global |

## Connections (K)

| ID | Signal | Threshold | Fix | Cost |
|---|---|---|---|---|
| K1 | Connection usage | ≥ 80% warning, ≥ 90% critical of `max_connections - superuser_reserved_connections` | Pooler; find the app leaking connections (`activity_summary` by application/user) | None |
| K2 | Idle in transaction | > 1 min warning, > 1 h critical | Fix the app path that leaves transactions open; then `pg_terminate_backend(pid)` with approval; set G3 | Terminating rolls back that session's work |
| K3 | Long-running active query | > 5 min | Inspect it; `pg_cancel_backend(pid)` before `pg_terminate_backend` | Cancels the user's query |
| K4 | Mostly idle connections | > 70% idle of > 50 | Pooler in transaction mode | App config change |

## Queries (Q)

| ID | Signal | Threshold | Fix | Cost |
|---|---|---|---|---|
| Q1 | Statement dominates total time | > 10% of total, top 5 | `EXPLAIN (ANALYZE, BUFFERS)` on a replica or with approval (ANALYZE **executes** the query: never on writes outside a rolled-back transaction); then an index, a rewrite or fresher stats | Read load while explaining |
| Q2 | Temp spill | > 1 GB written to temp | Index that serves the sort or group, or more `work_mem` for that role | See G9m |
| Q3 | Low cache hit for one statement | < 90% hits and > 100k blocks read | Index, partial index, or fewer columns read | — |
| Q4 | `pg_stat_statements` evicting | `dealloc` > 0 | Raise `pg_stat_statements.max` | Restart |
| Q5 | Query slower than last run | Mean time over the interval ≥ 1.5× the previous mean, ≥ 100 calls (compare.sh) | Compare its plan with the old one: stats (A1), bloat (T1), new data distribution, a dropped index | — |

## Indexes (I)

| ID | Signal | Threshold | Fix | Cost |
|---|---|---|---|---|
| I1 | Unused index | `idx_scan = 0`, not unique or a constraint, > 1 MB, ≥ 7 days of stats (else info). Stronger: no scans during a compare interval | Check replicas too (stats are per node), then `DROP INDEX CONCURRENTLY` | Can't run in a transaction block; recreating later is slow |
| I2 | Duplicate indexes | Same table, columns, opclasses, expressions, predicate | Drop all but one (keep the one backing a constraint) with `DROP INDEX CONCURRENTLY` | As I1 |
| I2m | Overlapping indexes (manual) | `(a)` alongside `(a, b)` | `(a)` is usually redundant unless it's much smaller and hot | As I1 |
| I3 | Invalid index | `indisvalid = false` | `DROP INDEX CONCURRENTLY` then recreate, or `REINDEX INDEX CONCURRENTLY` | Build time, extra I/O |
| I4 | Foreign key without index | Child table > 10 MB | `CREATE INDEX CONCURRENTLY ON child (fk_cols)` | Build time; slows writes slightly |
| I5 | Likely missing index | > 1000 seq scans averaging > 10k rows on a > 100k-row table, more seq than index scans | Find the queries in Q1, `EXPLAIN`, then `CREATE INDEX CONCURRENTLY` (partial or covering if it fits) | As I4 |
| I6m | Index bloat (manual) | Index much larger than expected for its rows | `REINDEX INDEX CONCURRENTLY` | Needs 2× the index's space while building |
| I7m | Index type (manual) | Append-only time column on a huge table | BRIN instead of btree | Build time |

## Tables and storage (T)

| ID | Signal | Threshold | Fix | Cost |
|---|---|---|---|---|
| T1 | Table bloat (estimate) | > 50% and > 100 MB wasted | `pg_repack` (no long lock) if installed; `VACUUM FULL` only in a maintenance window. Find out why (M*) first | `VACUUM FULL` takes ACCESS EXCLUSIVE and 2× space |
| T2 | Low HOT-update ratio | > 100k updates, < 50% HOT, default fillfactor | `ALTER TABLE … SET (fillfactor = 85)` (applies to new pages); avoid indexing frequently updated columns | Rewrite needed to apply to existing pages |
| T3 | Unlogged table | any | Fine for caches; otherwise `ALTER TABLE … SET LOGGED` | Rewrites the table, writes WAL |

## MVCC, vacuum and wraparound (M)

The xmin horizon is the oldest transaction any session, slot, prepared transaction or replica (with `hot_standby_feedback`) still needs. While it's held back, vacuum can't remove dead tuples anywhere, whatever autovacuum's settings.

| ID | Signal | Threshold | Fix | Cost |
|---|---|---|---|---|
| M1 | Dead tuples | > 20% and > 10k on a > 10k-row table | First M6 (horizon), then per-table autovacuum: `ALTER TABLE … SET (autovacuum_vacuum_scale_factor = 0.02)`; `VACUUM (VERBOSE) t` now | Vacuum I/O; no blocking lock |
| M2 | Never vacuumed though modified | > 50k changes | Check `autovacuum_enabled` in reloptions and thresholds; run `VACUUM (ANALYZE)` | As M1 |
| M3 | Database XID age | > 500M warning, > 1.2B critical (writes stop near 2.1B) | Find the oldest tables (`tables[].xid_age`), clear M6 holders, then `VACUUM (FREEZE, VERBOSE)` on them | Heavy I/O; no blocking lock |
| M4 | Multixact age | same thresholds | As M3 | As M3 |
| M5 | Table XID age far past `autovacuum_freeze_max_age` | > 1.5× | Anti-wraparound vacuum is failing or cancelled: check M6, locks, `autovacuum_vacuum_cost_limit` | — |
| M6 | xmin horizon held | Transaction open > 1 h, xmin age > 10M, prepared transactions, slots holding xmin | End the transaction, `COMMIT/ROLLBACK PREPARED`, drop a stale slot, review `hot_standby_feedback` | Ending a transaction rolls it back |
| M7 | All autovacuum workers busy | At snapshot time; matters if it persists across runs | More `autovacuum_max_workers` (restart) or a higher `autovacuum_vacuum_cost_limit` (reload) | I/O |

## WAL and checkpoints (W)

| ID | Signal | Threshold | Fix | Cost |
|---|---|---|---|---|
| W1 | Forced checkpoints | > 20% requested | Raise `max_wal_size` (reload) | More disk for pg_wal, longer crash recovery |
| W2 | Archiving failing | Last failure after last success | Fix `archive_command`/library (credentials, destination full). pg_wal grows until it does | Critical: the disk can fill |
| W3 | pg_wal large | > 2× `max_wal_size` | Find the retainer: R1 slot, W2 archiver, `wal_keep_size` | — |
| W4 | `wal_compression` off | off | `lz4` or `zstd` where supported, else `on` | Reload; some CPU |
| W5m | Disk free (manual) | Not visible from SQL | Ask, or check the platform's metrics; combine with the compare growth rates | — |

## Replication (R)

| ID | Signal | Threshold | Fix | Cost |
|---|---|---|---|---|
| R1 | Inactive slot | Warning; critical if `wal_status` lost/unreserved or > 10 GB retained | Confirm the consumer is gone, then `SELECT pg_drop_replication_slot('name')`; set `max_slot_wal_keep_size` | The consumer must resync |
| R2 | Replica lag | > 60 s or > 1 GB | Replica I/O or CPU, long queries on the replica, network | — |
| R3 | Subscription errors | > 0 | Read the subscriber's logs; often a conflict or missing primary key (S1) | — |
| R4m | Replica conflicts (manual) | `standby.conflicts` growing | `max_standby_streaming_delay`, `hot_standby_feedback` (but see M6) | — |

## Locks (L)

| ID | Signal | Threshold | Fix | Cost |
|---|---|---|---|---|
| L1 | Blocked session | Waiting > 30 s | Follow `blocked_by` to the root blocker; it's often K2 or a DDL waiting behind a long query | — |
| L2 | Deadlocks | > 0 (rate in compare) | Consistent lock ordering in the app; shorter transactions | — |
| L3m | DDL safety (manual) | Before any ALTER | `SET lock_timeout = '5s'` in the same session so DDL fails fast instead of queuing every query behind it | — |

## Cache and I/O (C)

| ID | Signal | Threshold | Fix | Cost |
|---|---|---|---|---|
| C1 | Database cache hit ratio | < 95% info, < 90% warning, with > 1M blocks read | Indexes (I5), more memory, smaller working set | — |
| C2 | Temp bytes | > 10 GB since reset | See Q2 | — |
| C3m | `pg_stat_io` (16+, manual) | Many backend writes or evictions | `shared_buffers`, checkpoint tuning | — |

## Schema design (S)

| ID | Signal | Threshold | Fix | Cost |
|---|---|---|---|---|
| S1 | No primary key | > 1000 rows | Add one (`ALTER TABLE … ADD PRIMARY KEY` builds a unique index first: create it `CONCURRENTLY`, then `ADD CONSTRAINT … USING INDEX`) | Index build |
| S2 | ID range used up | > 50% warning, > 80% critical of min(sequence max, column type max) | Migrate the column to `bigint`: new column plus backfill plus swap, or a rewrite in a window; foreign keys too | Big: plan it, compare.sh gives the deadline |
| S3 | `timestamp` without time zone | any | `timestamptz` for instants (rewrite; check how the app interprets values) | Table rewrite |
| S4 | `json`, `money`, `char(n)` | any | `jsonb`, `numeric`, `text` | Table rewrite |
| S5 | Large unpartitioned table | > 100 GB | Partition if queries and retention follow a key (often time) | Project |
| S6m | Extended statistics (manual) | Correlated columns misestimated in EXPLAIN | `CREATE STATISTICS … (dependencies, ndistinct)` | Cheap |

## Statistics (A)

| ID | Signal | Threshold | Fix | Cost |
|---|---|---|---|---|
| A1 | Stale or missing stats | > 20% and > 10k rows modified since ANALYZE, or never analyzed | `ANALYZE t`; per-table `autovacuum_analyze_scale_factor`; always ANALYZE after bulk loads and `pg_upgrade` | Cheap |
| A2m | Statistics target (manual) | Skewed columns misestimated | `ALTER TABLE … ALTER COLUMN … SET STATISTICS 500` | Cheap |

## Security (X)

| ID | Signal | Threshold | Fix | Cost |
|---|---|---|---|---|
| X1 | Extra login superuser | Not a platform admin role | Revoke `SUPERUSER`; give apps the minimum grants | App may need new grants |
| X2 | `CREATE` on schema public for PUBLIC | true | `REVOKE CREATE ON SCHEMA public FROM PUBLIC` | Apps that create objects there break |
| X3 | Weak authentication | `trust` over the network: critical; `md5`/`password`: warning | `scram-sha-256` in pg_hba.conf, `password_encryption = scram-sha-256`, reset passwords | Clients must support SCRAM |
| X4 | SSL off while listening on the network | — | Enable SSL; `hostssl` lines in pg_hba.conf | Restart on older versions |
| X5 | API-exposed table without RLS | `anon`/`authenticated` can SELECT and RLS is off | `ALTER TABLE … ENABLE ROW LEVEL SECURITY` plus policies; or revoke the grant | Without policies, RLS denies everything: write them first |
| X6 | Login role with BYPASSRLS or CREATEROLE | non-superuser | Keep it for admins only | — |

## Backups (B)

| ID | Signal | Threshold | Fix | Cost |
|---|---|---|---|---|
| B1 | No WAL archiving | `archive_mode = off` on a primary | Managed platforms back up themselves: confirm with the user. Self-hosted: pgBackRest or WAL-G with PITR | Setup |
| B2 | Last archive old | > 24 h while WAL is written | See W2 | — |
| B3m | Restore tested (manual, always ask) | Never tested | A backup that has never been restored is a hope, not a backup: schedule a restore drill | Time |
