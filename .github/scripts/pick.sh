#!/usr/bin/env bash
# Finds a private repository by its label (.github/repos.env) and a stored token that opens it ("write": with push),
# then puts <PREFIX>_REPO and <PREFIX>_TOKEN in the job's environment, both masked in the log.
# Usage: pick.sh <LABEL> <PREFIX> [read|write]   Tokens tried: PRIVATE_TOKEN, NEW_TOKEN, OLD_TOKEN.
set -euo pipefail
LABEL="$1"; PFX="$2"; NEED="${3:-read}"; HERE="$(dirname "$0")"
for n in PRIVATE_TOKEN NEW_TOKEN OLD_TOKEN; do
  v="${!n:-}"; [ -n "$v" ] || continue
  r="$("$HERE/repo.sh" "$LABEL" "$v" 2>/dev/null)" || continue
  echo "::add-mask::$r"
  if [ "$NEED" = write ]; then
    p="$(curl -sf -H "Authorization: Bearer $v" -H "Accept: application/vnd.github+json" "https://api.github.com/repos/$r" | jq -r '.permissions.push // false')" || continue
    [ "$p" = true ] || continue
  fi
  { echo "${PFX}_REPO=$r"; echo "${PFX}_TOKEN=$v"; } >> "$GITHUB_ENV"
  echo "$LABEL: found, $NEED ($n)"; exit 0
done
echo "::error::no stored token opens $LABEL ($NEED)"; exit 1
