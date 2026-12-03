def applicable: map(select(.status != "n/a" and .status != "no-pq-yet"));
def pct(a; b): if b == 0 then "n/a" else "\((100 * a / b) | floor)%" end;
def line: "  [\(.priority)] \(.name): \(.status) (\(.evidence))" + (if .fix != "" then "\n      fix: \(.fix)" else "" end);
. as $s
| ($s.items | applicable) as $a
| ($a | map(select(.control == "yours"))) as $mine
| ($a | map(select(.control != "yours"))) as $theirs
| "# Post-quantum readiness: \($s.scope), \($s.taken_at)\(if $s.label != "" then " (\($s.label))" else "" end)",
  "Yours: \(pct($mine | map(select(.status == "pq")) | length; $mine | length)) ready (\($mine | map(select(.status == "pq")) | length)/\($mine | length)) · Third parties: \(pct($theirs | map(select(.status == "pq")) | length; $theirs | length)) (\($theirs | map(select(.status == "pq")) | length)/\($theirs | length))",
  "",
  "## To do, in your control (priority 1 = data in transit, 2 = data at rest, 3 = signatures)",
  ($mine | map(select(.status != "pq")) | sort_by(.priority, .id) | if length == 0 then "  nothing" else .[] | line end),
  "",
  "## Not in your control",
  ($theirs | map(select(.status != "pq")) | sort_by(.priority, .id) | if length == 0 then "  nothing" else .[] | line end),
  "",
  "## Waiting on standards (tracked, nothing to do yet)",
  ($s.items | map(select(.status == "no-pq-yet")) | if length == 0 then "  nothing" else .[] | "  \(.name): \(.evidence)" end),
  "",
  "## Already post-quantum or not at risk",
  ($a | map(select(.status == "pq")) | if length == 0 then "  nothing" else .[] | "  \(.name): \(.evidence)" end)
