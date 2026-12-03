#!/usr/bin/env bash

ver_ge() {
  [ -n "$1" ] && [ "$(printf '%s\n%s\n' "$2" "$1" | sort -V | head -1)" = "$2" ]
}

item() {
  jq -nc --arg id "$1" --arg area "$2" --arg name "$3" --arg control "$4" --arg status "$5" \
    --argjson priority "$6" --arg evidence "$7" --arg fix "${8:-}" \
    '{id: $id, area: $area, name: $name, control: $control, status: $status, priority: $priority, evidence: $evidence, fix: $fix}'
}

modern_openssl() {
  local c v
  for c in "${PQ_OPENSSL:-}" /opt/homebrew/bin/openssl /usr/local/bin/openssl /usr/bin/openssl openssl; do
    [ -n "$c" ] || continue
    command -v "$c" >/dev/null 2>&1 || continue
    v=$("$c" version 2>/dev/null)
    case "$v" in
      OpenSSL\ *) ver_ge "$(echo "$v" | awk '{print $2}')" 3.5 && {
        echo "$c"
        return 0
      } ;;
    esac
  done
  return 1
}
