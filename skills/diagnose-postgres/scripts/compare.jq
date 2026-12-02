def ts: if . == null then null else (.[0:19] + "Z" | fromdateiso8601) end;
def r1: (. * 10 | round / 10);
def pct: (. * 1000 | round / 10);
def hsize: if . == null then "?" elif (. | fabs) >= 1073741824 then "\(. / 1073741824 | r1) GB" elif (. | fabs) >= 1048576 then "\(. / 1048576 | r1) MB" else "\(. / 1024 | r1) kB" end;
def big: if . >= 1000000 then "\(. / 1000000 | r1)M" elif . >= 1000 then "\(. / 1000 | r1)k" else "\(. | r1)" end;
def rank: {"critical": 0, "warning": 1, "info": 2}[.];
def key: "\(.id) \(.object)";
def delta($a; $b): if $a == null or $b == null then null elif $b < $a then null else $b - $a end;

$new[0] as $n
| ($old[0] // null) as $o
| ($fixes[0] // []) as $fx
| ($n.findings // []) as $nf
| {
    database: $n.meta.database, version: $n.meta.version, at: $n.meta.now, replica: $n.meta.in_recovery,
    counts: {critical: ([$nf[] | select(.sev == "critical")] | length), warning: ([$nf[] | select(.sev == "warning")] | length), info: ([$nf[] | select(.sev == "info")] | length)},
    findings: $nf,
    errors: ($n.errors // {}),
    since: (
      if $o == null then null else
        (($n.meta.now | ts) - ($o.meta.now | ts)) as $secs
        | ($secs / 86400) as $days
        | ($secs < 3600) as $short
        | def per($x): if $short then "+\($x | hsize) in \($secs / 60 | floor) min" else "\($x / $days | hsize)/day" end;
          def pern($x): if $short then "+\($x | big) in \($secs / 60 | floor) min" else "\($x / $days | big)/day" end;
          def ago: if $secs < 3600 then "\($secs / 60 | floor) min" elif $secs < 172800 then "\($secs / 3600 | r1) h" else "\($days | r1) days" end;
          ([
            (if ($o.control.system_identifier // null) != ($n.control.system_identifier // null) or $o.meta.database != $n.meta.database then "different cluster or database: comparison is not meaningful" else empty end),
            (if $o.meta.postmaster_start != $n.meta.postmaster_start then "server restarted at \($n.meta.postmaster_start): counters may have been reset (always after a crash)" else empty end),
            (if $o.meta.stats_reset != $n.meta.stats_reset then "statistics were reset at \($n.meta.stats_reset // "?"): counter deltas are partial" else empty end),
            (if $o.meta.in_recovery != $n.meta.in_recovery then "primary/replica role changed (failover?)" else empty end),
            (if (($o.meta.version_num / 10000) | floor) != (($n.meta.version_num / 10000) | floor) then "major version changed from \($o.meta.version) to \($n.meta.version)" else empty end),
            (if $secs < 3600 then "only \($secs / 60 | floor) min between runs: rates are noisy; wait at least an hour" else empty end),
            (((($o.meta.now | ts) % 86400) / 3600 | floor) as $ho | ((($n.meta.now | ts) % 86400) / 3600 | floor) as $hn
              | if ([($ho - $hn) | fabs, 24 - (($ho - $hn) | fabs)] | min) > 4 then "runs taken at different times of day (\($ho):00 vs \($hn):00 UTC): load may differ" else empty end)
          ]) as $caveats
        | ($o.findings // []) as $of
        | ($of | map({key: key, value: .}) | from_entries) as $om
        | ($nf | map({key: key, value: .}) | from_entries) as $nm
        | {
            from: $o.meta.now, days: ($days | r1), ago: ago, short: $short, caveats: $caveats,
            resolved: [$of[] | select($nm[key] == null)],
            new: [$nf[] | select($om[key] == null)],
            worse: [$nf[] | select($om[key] != null and (.sev | rank) < ($om[key].sev | rank)) | . + {was: $om[key].sev, was_value: $om[key].value}],
            better: [$nf[] | select($om[key] != null and (.sev | rank) > ($om[key].sev | rank)) | . + {was: $om[key].sev, was_value: $om[key].value}],
            unchanged: ([$nf[] | select($om[key] != null and .sev == $om[key].sev)] | length),
            fixes: [$fx[] | select((.at | ts) > ($o.meta.now | ts) and (.at | ts) <= ($n.meta.now | ts))],
            trends: (if $days <= 0 then [] else [
              (delta($o.meta.next_xid; $n.meta.next_xid) as $dx | select($dx != null)
                | ($dx / $days) as $rate
                | ([($n.databases // [])[] | .xid_age // 0] | max // 0) as $age
                | {metric: "Transaction IDs", rate: pern($dx),
                   note: (if $rate > 0 and ($short | not) then "max database age \($age | big); wraparound protection in \(((2000000000 - $age) / $rate) as $d | if $d > 3650 then "over 10 years" else "~\($d | floor) days" end) at this pace" else null end)}),
              (delta($o.meta.wal_lsn_bytes; $n.meta.wal_lsn_bytes) as $dw | select($dw != null) | {metric: "WAL written", rate: per($dw), note: null}),
              (([($o.databases // [])[] | select(.datname == $o.meta.database)][0].bytes) as $a
                | ([($n.databases // [])[] | select(.datname == $n.meta.database)][0].bytes) as $b
                | select($a != null and $b != null) | {metric: "Database size", rate: per($b - $a), note: "now \($b | hsize)"}),
              (([($o.databases // [])[] | select(.datname == $o.meta.database)][0]) as $a | ([($n.databases // [])[] | select(.datname == $n.meta.database)][0]) as $b
                | select($a != null and $b != null)
                | (delta($a.xact_commit + $a.xact_rollback; $b.xact_commit + $b.xact_rollback) | select(. != null) | {metric: "Transactions", rate: "\(. / $secs | r1)/s", note: null}),
                  (delta($a.deadlocks; $b.deadlocks) | select(. != null and . > 0) | {metric: "Deadlocks", rate: "+\(.)", note: "\(. / $days | r1)/day"}),
                  (delta($a.temp_bytes; $b.temp_bytes) | select(. != null and . > 0) | {metric: "Temp files written", rate: per(.), note: null})),
              (delta($o.checkpoints.timed + $o.checkpoints.requested; $n.checkpoints.timed + $n.checkpoints.requested) as $all
                | delta($o.checkpoints.requested; $n.checkpoints.requested) as $req
                | select($all != null and $req != null and $all > 0)
                | {metric: "Checkpoints forced by WAL volume", rate: "\($req / $all | pct)%", note: "\($all) checkpoints in the interval"}),
              (delta($o.archiver.failed_count; $n.archiver.failed_count) | select(. != null and . > 0) | {metric: "WAL archive failures", rate: "+\(.)", note: "archiving is failing now"}),
              (($o.tables // []) | map({key: (.relid | tostring), value: .}) | from_entries) as $ot
              | ([($n.tables // [])[] | . as $t | $ot[$t.relid | tostring] as $p | select($p != null)
                   | {name: "\($t.schema).\($t.name)", growth: ($t.total_bytes - $p.total_bytes),
                      dead: ($t.n_dead_tup // 0), dead_was: ($p.n_dead_tup // 0),
                      av: delta($p.autovacuum_count; $t.autovacuum_count), mod: delta($p.n_tup_upd + $p.n_tup_del; $t.n_tup_upd + $t.n_tup_del)}]) as $tg
              | (($tg | map(select(.growth > (if $short then 1048576 else 1048576 * $days end))) | sort_by(-.growth) | .[0:5][])
                   | {metric: "Table growth \(.name)", rate: per(.growth), note: null}),
                (($tg | map(select(.dead > 10000 and .dead > 1.5 * .dead_was and (.av // 0) == 0)) | .[0:5][])
                   | {metric: "Dead tuples \(.name)", rate: "\(.dead_was | big) -> \(.dead | big)", note: "no autovacuum ran in the interval"}),
              (($o.indexes // []) | map({key: (.indexrelid | tostring), value: .}) | from_entries) as $oi
              | ([($n.indexes // [])[] | . as $i | $oi[$i.indexrelid | tostring] as $p
                   | select($p != null and ($i.is_unique | not) and ($i.backs_constraint | not) and $i.bytes > 1048576 and delta($p.idx_scan; $i.idx_scan) == 0)
                   | "\($i.schema).\($i.name) (\($i.bytes | hsize))"]) as $unused
              | (select(($unused | length) > 0) | {metric: "Indexes with no scans during the interval", rate: "\($unused | length)", note: ($unused[0:10] | join(", "))}),
              (($o.sequences // []) | map({key: "\(.schema).\(.name)", value: .}) | from_entries) as $os
              | (($n.sequences // [])[] | . as $q | $os["\($q.schema).\($q.name)"] as $p
                  | select($p != null and $q.last_value != null and $p.last_value != null and $q.last_value > $p.last_value)
                  | (if ($q.column_type // "") == "integer" then 2147483647 elif ($q.column_type // "") == "smallint" then 32767 else $q.max_value end) as $colcap
                  | ([$q.max_value, $colcap] | min) as $cap
                  | (($q.last_value - $p.last_value) / $days) as $rate
                  | select($q.last_value / $cap > 0.25 or ($cap - $q.last_value) / $rate < 3650)
                  | {metric: "Sequence \($q.schema).\($q.name)", rate: pern($q.last_value - $p.last_value), note: "\($q.last_value / $cap | pct)% used\(if $short then "" else "; full in \((($cap - $q.last_value) / $rate) as $d | if $d > 3650 then "over 10 years" else "~\($d | floor) days" end)" end)"}),
              (($o.statements // []) | map({key: .queryid, value: .}) | from_entries) as $oq
              | ([($n.statements // [])[] | . as $q | $oq[$q.queryid] as $p | select($p != null)
                   | delta($p.calls; $q.calls) as $dc | delta($p.total_ms; $q.total_ms) as $dt
                   | select($dc != null and $dc >= 100 and $dt != null and $p.mean_ms > 0)
                   | ($dt / $dc) as $mean | select($mean / $p.mean_ms > 1.5)
                   | {metric: "Slower query \($q.queryid)", rate: "\($mean / $p.mean_ms | r1)x", note: "\($p.mean_ms | r1) ms -> \($mean | r1) ms avg over \($dc | big) calls: \($q.query)"}]
                 | sort_by(-(.rate | rtrimstr("x") | tonumber)) | .[0:5][]),
              (([($n.slots // [])[] | select(.active == false)] | map({key: .slot_name, value: .}) | from_entries) as $ns
                | (($o.slots // [])[] | . as $p | $ns[$p.slot_name] as $q | select($q != null and $p.retained_bytes != null and $q.retained_bytes != null)
                    | {metric: "Inactive slot \($q.slot_name) retained WAL", rate: per($q.retained_bytes - $p.retained_bytes), note: "now \($q.retained_bytes | hsize)"}))
            ] end)
          }
      end)
  }
