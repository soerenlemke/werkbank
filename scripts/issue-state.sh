#!/usr/bin/env bash
# Move an issue to a new workflow status (see docs/workflow.md).
#
# Usage: ./scripts/issue-state.sh <owner/repo> <issue-number> <status> [comment]
#
#   <status>   one of: triage, needs-spec, ready, in-progress, in-review,
#              needs-human, blocked, done, not-planned
#              (the "status:" prefix is optional; done and not-planned are for
#              closed issues)
#   [comment]  optional comment to post on the issue after the transition
#
# Afterwards the issue carries exactly one status:* label. The new label is added
# before old ones are removed, so the issue is never without a status.
# Uses only the GitHub REST API (gh api), which works from Claude Code cloud sessions.
set -euo pipefail

usage() { echo "usage: $0 <owner/repo> <issue-number> <status> [comment]" >&2; exit 2; }

[ $# -ge 3 ] && [ $# -le 4 ] || usage
repo="$1" issue="$2" status="${3#status:}" comment="${4:-}"

valid_statuses="triage needs-spec ready in-progress in-review needs-human blocked done not-planned"

[[ "$repo" =~ ^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$ ]] || { echo "error: invalid repository '$repo'" >&2; usage; }
[[ "$issue" =~ ^[0-9]+$ ]] || { echo "error: invalid issue number '$issue'" >&2; usage; }
case " $valid_statuses " in
  *" $status "*) ;;
  *) echo "error: unknown status '$status' (valid: $valid_statuses)" >&2; exit 2 ;;
esac
command -v gh >/dev/null || { echo "error: GitHub CLI 'gh' not found" >&2; exit 1; }

new_label="status:$status"
api="repos/$repo/issues/$issue"

# Label names contain only [a-z:-]; ':' is the only character that needs encoding in a path.
encode() { printf '%s' "${1//:/%3A}"; }

trap 'echo "error: GitHub API call failed while moving $repo#$issue to $new_label" >&2' ERR

current_labels="$(gh api "$api/labels?per_page=100" --jq '.[].name')"

gh api -X POST "$api/labels" -f "labels[]=$new_label" >/dev/null

while IFS= read -r label; do
  if [[ "$label" == status:* && "$label" != "$new_label" ]]; then
    gh api -X DELETE "$api/labels/$(encode "$label")" >/dev/null
  fi
done <<< "$current_labels"

if [ -n "$comment" ]; then
  gh api -X POST "$api/comments" -f "body=$comment" >/dev/null
fi

echo "#$issue → $new_label"
