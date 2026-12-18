#!/usr/bin/env bash
# Prints the "owner/name" of the private repository whose label is given (SERVER_REPO, APP_REPO, ...), found among
# the repositories the token opens by the sha256 in .github/repos.env. Masked in the run's log as soon as it is known.
# Usage: repo.sh <LABEL> [token]   (token: $PRIVATE_TOKEN by default). Prints nothing and fails when not found.
set -euo pipefail
LABEL="$1"; TOKEN="${2:-${PRIVATE_TOKEN:-}}"
[ -n "$TOKEN" ] || exit 1
WANT="$(grep -E "^$LABEL=" "$(dirname "$0")/../repos.env" | cut -d= -f2)"; [ -n "$WANT" ] || exit 1
for P in $(seq 1 10); do
  L="$(curl -sf -H "Authorization: Bearer $TOKEN" -H "Accept: application/vnd.github+json" \
    "https://api.github.com/user/repos?per_page=100&page=$P&affiliation=owner,collaborator,organization_member" | jq -r '.[].full_name')" || exit 1
  [ -n "$L" ] || break
  while read -r R; do
    if [ "$(printf '%s' "$R" | tr 'A-Z' 'a-z' | sha256sum | cut -c1-64)" = "$WANT" ]; then echo "::add-mask::$R" >&2; echo "$R"; exit 0; fi
  done <<< "$L"
done
exit 1
