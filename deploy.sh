#!/usr/bin/env bash
# Deploys one copy of Bynk Usage, for one API.
#
#   CLOUDFLARE_ACCOUNT_ID=<account> ./deploy.sh <folder> <the API's src folder> [options for `bynk deploy`]
#
# <folder> keeps the `bynk.deploy.lock` of what this copy has on Cloudflare. The API's
# routes are read from its source and go only into the deployed Worker, never into this
# checkout. Run it again when they change.
#
# Works with the bash 3.2 and the tools that macOS has.
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
fail() { echo "deploy.sh: $*" >&2; exit 1; }

if [ $# -lt 2 ]; then fail "usage: ./deploy.sh <folder> <the API's src folder> [options]"; fi
folder=$1
api=$2
shift 2
[ -d "$api" ] || fail "$api isn't a folder"
[ -n "${CLOUDFLARE_ACCOUNT_ID:-}" ] || fail "set CLOUDFLARE_ACCOUNT_ID to the account of the Worker to count"
command -v bynk > /dev/null || fail "Bynk isn't installed: see https://bynk-lang.dev"
command -v python3 > /dev/null || fail "python3 isn't installed"
mkdir -p "$folder"
lock="$(cd "$folder" && pwd)/bynk.deploy.lock"

# A copy is built, so that this checkout stays clean.
work=$(mktemp -d)
keep_lock() {
  status=$?
  # Also after a failure: what was created on Cloudflare must not be forgotten.
  if [ -f "$work/bynk.deploy.lock" ] && ! cmp -s "$work/bynk.deploy.lock" "$lock"; then
    cp "$work/bynk.deploy.lock" "$lock"
    echo "Updated $lock. Commit it."
  fi
  rm -rf "$work"
  exit "$status"
}
trap keep_lock EXIT
for part in bynk.toml bynk.schema.lock migrations src; do cp -R "$here/$part" "$work/"; done
if [ -f "$lock" ]; then cp "$lock" "$work/bynk.deploy.lock"; fi
"$here/tools/make-routes.py" "$api" "$work/src/usage/counter/routes.bynk"

cd "$work"
bynk deploy . "$@"
