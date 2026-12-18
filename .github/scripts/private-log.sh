#!/usr/bin/env bash
# Keeps a full log (a build's output, which can quote code) out of this public repository: it is pushed to the
# branch "ci-logs" of the private logs store (LOGS_REPO / LOGS_TOKEN from pick.sh) as <workflow>/<run>-<name>.txt.
# Prints only the path it was stored under. Usage: private-log.sh <file> <name>
set -uo pipefail
F="$1"; NAME="$2"; [ -s "$F" ] || exit 0
[ -n "${LOGS_REPO:-}" ] && [ -n "${LOGS_TOKEN:-}" ] || { echo "(no logs store: log not kept)"; exit 0; }
D="$RUNNER_TEMP/ci-logs-$RANDOM"; U="https://x-access-token:${LOGS_TOKEN}@github.com/${LOGS_REPO}.git"
P="${GITHUB_WORKFLOW}/$(date -u +%Y%m%d-%H%M%S)-${GITHUB_RUN_ID}-${NAME}.txt"
for TRY in 1 2 3 4; do
  rm -rf "$D"
  git clone -q --depth 1 --branch ci-logs "$U" "$D" 2>/dev/null || { mkdir -p "$D" && git -C "$D" init -q -b ci-logs && git -C "$D" remote add origin "$U"; }
  mkdir -p "$D/$(dirname "$P")" && tail -c 5000000 "$F" > "$D/$P"
  git -C "$D" add -A && git -C "$D" -c user.name="ci" -c user.email="ci@localhost" commit -q -m "$P" >/dev/null 2>&1
  if git -C "$D" push -q origin HEAD:ci-logs 2>/dev/null; then echo "ci-logs/$P"; rm -rf "$D"; exit 0; fi
  sleep $((TRY * 3))
done
echo "(log not kept)"
