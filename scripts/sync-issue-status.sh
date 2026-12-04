#!/usr/bin/env bash
# Set the status label that matches an issue's open/closed state (spec 0002, part B).
#
# Usage: ./scripts/sync-issue-status.sh <owner/repo> <issue-number>
#        ./scripts/sync-issue-status.sh <owner/repo> --backfill
#
#   closed as completed       → status:done
#   closed for another reason → status:not-planned
#   open (reopened)           → status:triage
#
# Pull requests are ignored. An issue whose only status label is already the target
# is left alone. --backfill applies the "closed" rule to every closed issue that has
# neither status:done nor status:not-planned.
#
# Labels are changed with scripts/issue-state.sh, without a comment (no notifications).
# Runs in .github/workflows/issue-status.yml and locally. Uses only the GitHub REST API
# and reads only issue numbers, states and labels — never titles or bodies.
set -euo pipefail

usage() { echo "usage: $0 <owner/repo> <issue-number|--backfill>" >&2; exit 2; }

[ $# -eq 2 ] || usage
repo="$1" target="$2"
[[ "$repo" =~ ^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$ ]] || { echo "error: invalid repository '$repo'" >&2; usage; }
[[ "$target" =~ ^[0-9]+$ || "$target" == "--backfill" ]] || { echo "error: invalid issue number '$target'" >&2; usage; }
command -v gh >/dev/null || { echo "error: GitHub CLI 'gh' not found" >&2; exit 1; }

here="$(cd "$(dirname "$0")" && pwd)"

sync_one() {
  local issue="$1" info state reason is_pr status current
  # No field may be empty: tab is IFS whitespace, so `read` would merge an empty
  # field with its neighbour (state_reason is null for pull requests).
  info="$(gh api "repos/$repo/issues/$issue" \
    --jq '[.state, (.state_reason // "none"), (.pull_request != null)] | @tsv')"
  IFS=$'\t' read -r state reason is_pr <<< "$info"

  if [ "$is_pr" = "true" ]; then
    echo "#$issue is a pull request — skipped"
    return 0
  fi

  if [ "$state" = "closed" ]; then
    if [ "$reason" = "completed" ]; then status="done"; else status="not-planned"; fi
  else
    status="triage"
  fi

  current="$(gh api "repos/$repo/issues/$issue/labels?per_page=100" \
    --jq '[.[].name | select(startswith("status:"))] | join(" ")')"
  if [ "$current" = "status:$status" ]; then
    echo "#$issue already has status:$status — nothing to do"
    return 0
  fi

  "$here/issue-state.sh" "$repo" "$issue" "$status"
}

if [ "$target" != "--backfill" ]; then
  sync_one "$target"
  exit 0
fi

# Backfill: page through all closed issues (the list also contains pull requests).
page=1
while :; do
  # One line per issue on the page: "<number> <needs-sync>", so the page size is known.
  rows="$(gh api "repos/$repo/issues?state=closed&per_page=100&page=$page" --jq '
    .[] | "\(.number) \((.pull_request == null)
            and ([.labels[].name] | (index("status:done") or index("status:not-planned")) | not))"')"
  count=0
  while read -r issue needs_sync; do
    [ -n "$issue" ] || continue
    count=$((count + 1))
    if [ "$needs_sync" = "true" ]; then sync_one "$issue"; fi
  done <<< "$rows"
  [ "$count" -eq 100 ] || break
  page=$((page + 1))
done
echo "Backfill done."
