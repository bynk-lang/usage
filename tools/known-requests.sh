#!/usr/bin/env bash
# Sends a known number of requests to an API, so that the totals can be checked.
#
#   tools/known-requests.sh <origin> "<times> <path> <status it answers>"…
set -euo pipefail
[ $# -ge 2 ] || { sed -n '2,4p' "$0" >&2; exit 1; }
origin=$1
shift

for line in "$@"; do
  read -r times path want <<< "$line"
  for ((i = 0; i < times; i++)); do
    got=$(curl -sS -o /dev/null -w '%{http_code}' "$origin$path")
    [ "$got" = "$want" ] || { echo "$path answered $got, not $want" >&2; exit 1; }
  done
  echo "$times × GET $path answered $want"
done
