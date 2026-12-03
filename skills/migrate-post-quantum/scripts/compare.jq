def applicable: map(select(.status != "n/a" and .status != "no-pq-yet"));
def ready: applicable | (map(select(.status == "pq")) | length) as $p | (length) as $t | {p: $p, t: $t, pct: (if $t == 0 then 0 else (100 * $p / $t | floor) end)};
def days(d): (((d + "T00:00:00Z") | fromdate) - (($today + "T00:00:00Z") | fromdate)) / 86400 | floor;
$o[0] as $old | $n[0] as $new
| ($old.items | map({key: .id, value: .}) | from_entries) as $om
| ($new.items | map({key: .id, value: .}) | from_entries) as $nm
| ($old.items | ready) as $ro | ($new.items | ready) as $rn
| ($old.items | map(select(.control == "yours")) | ready) as $yo | ($new.items | map(select(.control == "yours")) | ready) as $yn
| "# Post-quantum progress: \($new.scope)",
  "\($old.taken_at) → \($new.taken_at)",
  "Overall: \($ro.pct)% → \($rn.pct)% (\($rn.p)/\($rn.t)) · Yours: \($yo.pct)% → \($yn.pct)% (\($yn.p)/\($yn.t))",
  "",
  "## Migrated",
  ([$new.items[] | select(.status == "pq" and ($om[.id] // {}).status != null and $om[.id].status != "pq")] | if length == 0 then "  none" else .[] | "  \(.name): \($om[.id].status) → pq (\(.evidence))" end),
  "## Regressed",
  ([$new.items[] | select(.status != "pq" and ($om[.id] // {}).status == "pq")] | if length == 0 then "  none" else .[] | "  \(.name): pq → \(.status) (\(.evidence))" end),
  "## New",
  ([$new.items[] | select($om[.id] == null)] | if length == 0 then "  none" else .[] | "  \(.name): \(.status)" end),
  "## Gone",
  ([$old.items[] | select($nm[.id] == null)] | if length == 0 then "  none" else .[] | "  \(.name)" end),
  "## Fixes logged since \($old.taken_at)",
  ([$fixes[] | select(.at > $old.taken_at)] | if length == 0 then "  none" else .[] | "  \(.at[0:10]) \(.id): \(.what)" end),
  "## Still to do",
  ([$new.items[] | select(.status != "pq" and .status != "n/a" and .status != "no-pq-yet")] | sort_by(.priority) | if length == 0 then "  nothing" else .[] | "  [\(.priority)] \(.name) (\(.control)): \(.status)" end),
  "",
  "Deadlines (NIST IR 8547): classical RSA/ECC deprecated 2030-12-31 (\(days("2030-12-31")) days), disallowed 2035-12-31 (\(days("2035-12-31")) days)."
