#!/usr/bin/env bash
# Writes this run's result to the branch "status" (file <name>.txt): one short, public, non-secret summary
# (never a secret, a log, user data or source code), so the owner (and Claude) can read how a run ended:
#   https://github.com/<repo>/blob/status/<name>.txt
# Usage: status.sh <name> <summary file>
set -euo pipefail
NAME="$1"; SUM="$2"
D="$RUNNER_TEMP/status-$RANDOM"; U="https://x-access-token:${GH_TOKEN}@github.com/${GITHUB_REPOSITORY}.git"
for TRY in 1 2 3 4 5; do
  rm -rf "$D"
  if git clone -q --depth 1 --branch status "$U" "$D" 2>/dev/null; then :; else
    mkdir -p "$D" && git -C "$D" init -q -b status && git -C "$D" remote add origin "$U"; fi
  { echo "run: ${GITHUB_SERVER_URL}/${GITHUB_REPOSITORY}/actions/runs/${GITHUB_RUN_ID}"
    echo "at: $(date -u +%FT%TZ)  commit: ${GITHUB_SHA:0:12}"; echo; cat "$SUM"; } > "$D/$NAME.txt"
  git -C "$D" add "$NAME.txt"
  git -C "$D" -c user.name="github-actions[bot]" -c user.email="41898282+github-actions[bot]@users.noreply.github.com" commit -q -m "$NAME: $(head -1 "$SUM" | cut -c1-60)" || exit 0
  git -C "$D" push -q origin HEAD:status 2>/dev/null && exit 0
  sleep $((TRY * 3))
done
echo "::warning::status not written"
