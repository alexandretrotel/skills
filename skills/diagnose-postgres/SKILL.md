---
name: diagnose-postgres
description: Exhaustive, read-only health check of a PostgreSQL database that can be rerun over time to track progress. Covers version and end of life, configuration, connections and poolers, slow and heavy queries (pg_stat_statements), indexes (unused, duplicate, invalid, missing, foreign keys without index), table bloat and HOT updates, MVCC, dead tuples, autovacuum, transaction ID and multixact wraparound, what holds the xmin horizon, WAL, checkpoints and archiving, replication lag and replication slots, locks and deadlocks, cache and I/O, schema design (missing primary keys, int4 IDs running out, timestamp without time zone), statistics, security (superusers, pg_hba, SSL, RLS on API-exposed tables) and backups. It saves a snapshot per run, compares runs to show what was resolved, what is new or worse, rates and deadlines (wraparound, sequence exhaustion, growth), reports findings by severity with evidence and fix SQL, and applies fixes only with approval, without blocking locks. Use this whenever the user wants to check, audit, diagnose, health-check, tune or "see what's wrong with" a Postgres database (self-hosted, RDS/Aurora, Cloud SQL, Supabase, Neon, Azure, Crunchy, Docker), asks why Postgres is slow or growing, mentions bloat, vacuum, dead tuples, wraparound, WAL, replication slots, unused indexes, connection limits or pg_stat_statements, or wants to know whether things improved since the last check. Use it even if they only ask about one of those areas.
---

# Diagnose Postgres

A database's problems are mostly slow-moving: dead tuples pile up, transaction ID age climbs, a sequence nears its limit, an abandoned slot retains WAL until the disk fills. One snapshot shows the state; two show the trend and the deadline. Run this read-only, save every snapshot, and compare.

Two ways to fail. **Breaking production**: a `VACUUM FULL`, a non-concurrent index build, or a dropped index that a replica uses can take the app down; nothing here writes without the user's approval of that exact statement. **Advice without evidence**: generic tuning tips ("raise shared_buffers") with no number from this database behind them. Every finding cites its value, and every claim about a trend needs two snapshots.

**One-area requests** ("why is this query slow", "is vacuum keeping up"): collect the full snapshot anyway (it's cheap) but answer that area thoroughly first: the plan, the numbers, the fix. Then list at most five other critical or warning findings, one plain line each, and offer the full report.

**Check IDs** (`M3`) go in parentheses in the full report and in the fix log only. Elsewhere say it plainly ("the orders sequence is 88% used and runs out in ~40 days").

## 1. Connect and identify

- **Connection.** Use what the user already has: `PGSERVICE`, `DATABASE_URL`, `PG*` env vars or `.pgpass`. Pass a URL to psql as an argument only when it contains no password. Never put a password in a command line or in your output; if one is needed, ask the user to export `PGPASSWORD` in their shell or add a `.pgpass` line.
- **Which database, which role.** Prod or staging, primary or replica, managed platform or self-hosted. Ask only what you can't infer. A replica gives a partial view: per-node stats (index usage, activity) differ from the primary's.
- **Permissions.** Best with `pg_monitor` (or superuser); without it, some sections come back empty. Don't ask for superuser: report what couldn't be read.
- **Several databases.** Stats views are per database: run once per database that matters.

## 2. Collect

```bash
bash <skill-dir>/scripts/collect.sh [--label before-fix] -- [psql connection args]
```

It runs one read-only session per section (`default_transaction_read_only`, `statement_timeout=30s`, `lock_timeout=1s`), adapts the catalog queries to the server's major version, records sections it can't read under `errors`, evaluates `scripts/findings.jq`, and saves the snapshot to `$XDG_STATE_HOME/diagnose-postgres/<cluster-id>/` (default `~/.local/state/…`, mode 600). The cluster ID is the system identifier plus the database, so replicas of a cluster and other databases don't mix.

Query texts are stored normalized (`$1`) from `pg_stat_statements`, with literals masked in activity; settings that can hold credentials (`archive_command`, `primary_conninfo`) are stored as `(set)`. The snapshot still describes the schema, so treat it as internal, and don't paste it into tickets or chats.

## 3. Report

```bash
bash <skill-dir>/scripts/compare.sh <snapshot>          # baseline = previous snapshot in the same directory
bash <skill-dir>/scripts/compare.sh --list <cluster-dir>
bash <skill-dir>/scripts/compare.sh <older> <newer>     # any baseline
```

It prints findings by severity and, when there's an earlier snapshot, **Since last run**: resolved, new, worse and better findings; fixes logged in between; and trends with deadlines (transaction IDs per day and time to wraparound protection, WAL per day, growth per table, sequences and when they run out, indexes unused during the interval, queries that got slower, forced checkpoints, slot retention). It warns when the comparison is unreliable: restart, stats reset, failover, major upgrade, under an hour apart, or different times of day.

The script is the evidence, not the report. Then:

1. **Read every finding against `references/checks.md`**: its threshold, fix and cost. Drop false positives with a reason (an "unused" index that backs a rare monthly report, a dead-tuple ratio on a 10k-row table nobody queries).
2. **Do the manual checks** marked `m` there: the minor version against the current release (with `find-evidence`), RAM for memory settings, disk free, backups and whether a restore was ever tested (always ask), `EXPLAIN (ANALYZE, BUFFERS)` for the top queries, on a replica or with approval, since ANALYZE executes the query.
3. **Connect the dots.** Findings explain each other: an idle-in-transaction session (K2) holds the horizon (M6), so autovacuum can't clean (M1), so the table bloats (T1) and the query slows (Q5). Report the root cause first and the symptoms under it.

```
## Postgres diagnosis: <db> on <version> (<platform>, primary|replica), <date>
Summary: N critical · N warning · N info. Since <last run>: N resolved, N new, N worse. Already good: <one line>

### Since last run   resolved / new / worse, trends with deadlines, fixes applied
### Critical        will cause an outage or data loss: wraparound, disk or pg_wal filling, archive failing, ID exhaustion, unauthenticated access
- orders.id is an int4 and its sequence is 88% used: inserts fail in ~40 days at 7k/day (S2). Fix: migrate to bigint (plan below).
### Warning         degrading now: bloat, dead tuples, missing indexes, connection pressure, stale stats
### Info            worth doing when convenient
### Not checked     sections without access, and manual checks still open
### Next run        when to run again and what to compare (e.g. after tonight's VACUUM, then weekly)
```

## 4. Fix only what's approved

Propose each fix with its exact SQL, what it locks, how long it may take on this table's size, and how to undo it. Run it only after the user approves that statement. Prefer a maintenance window for anything heavy.

- **Never block**: `CREATE INDEX CONCURRENTLY`, `DROP INDEX CONCURRENTLY`, `REINDEX … CONCURRENTLY` (none of them in a transaction block); plain `VACUUM`, not `VACUUM FULL`; `pg_repack` for bloat if installed. Run DDL with `SET lock_timeout = '5s'` so it fails rather than queues every query behind it.
- **Settings**: `ALTER SYSTEM` + `SELECT pg_reload_conf()` for reloadable ones. Say which ones need a restart (`pending_restart`) and leave the restart to the user. On managed platforms, settings go through the platform's parameter groups, not `ALTER SYSTEM`.
- **Dropping things** (an index, a slot, a role): check replicas and consumers first. An index unused on the primary may serve replica reads.
- **Terminating sessions**: `pg_cancel_backend` before `pg_terminate_backend`, and only with approval; it rolls back their work.
- **Log every applied fix** right after it succeeds, so the next comparison attributes the change:

  ```bash
  bash <skill-dir>/scripts/log-fix.sh <snapshot-or-cluster-dir> <check-id> "<object>" "<sql>"
  ```

Then collect again with a label (`--label after-fix`), compare it against the run before the fix, and report before vs after. Some effects need time (autovacuum catching up, stats accumulating): say when to run the next check.

## Running it over time

- **Interval**: at least an hour between snapshots for rates to mean anything; daily or weekly is better, at the same time of day so load is comparable.
- **Scheduling**: only if the user asks. Then suggest a cron entry or `/schedule` that runs `collect.sh` with a service name, and comparing on demand. Don't install anything on your own.
- **Retention**: snapshots are small JSON files, kept by default. List them with `--list`; delete old ones only with approval.

## Next

Check version-specific behavior, a catalog column or a platform limitation against the server's actual version with `find-evidence`. For fixing schemas and queries, load the vendor's Postgres skill if one exists (e.g. Supabase's `supabase-postgres-best-practices`) with `use-official-skills`. If the real question is whether to change architecture (partitioning, a read replica, a different datastore), run `think-first-principles`. To check that connections to the database use post-quantum TLS, `migrate-post-quantum`. If you're not sure what to run, use `pick-skill`.
