#!/usr/bin/env bash
# Fail if an agent pull request changes .github/workflows/ without permission.
#
# Usage: ./scripts/guard-workflow-changes.sh <owner/repo> <pr-number>
#
# A pull request is an agent PR if its head branch starts with "agent/". Such a PR
# may change files under .github/workflows/ only if an issue it closes
# ("Closes #n", "Fixes #n", "Resolves #n" in the PR body) carries the label
# "allow-workflow-changes" — a label only maintainers set (decisions/0004).
#
# Runs in .github/workflows/guard.yml and locally. Uses only the GitHub REST API.
set -euo pipefail

[ $# -eq 2 ] || { echo "usage: $0 <owner/repo> <pr-number>" >&2; exit 2; }
repo="$1" pr="$2"
[[ "$repo" =~ ^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$ ]] || { echo "error: invalid repository '$repo'" >&2; exit 2; }
[[ "$pr" =~ ^[0-9]+$ ]] || { echo "error: invalid pull request number '$pr'" >&2; exit 2; }

allow_label="allow-workflow-changes"

head_ref="$(gh api "repos/$repo/pulls/$pr" --jq '.head.ref')"
if [[ "$head_ref" != agent/* ]]; then
  echo "ok: '$head_ref' is not an agent branch — nothing to guard"
  exit 0
fi

workflow_files="$(gh api --paginate "repos/$repo/pulls/$pr/files?per_page=100" --jq '.[].filename' \
  | grep '^\.github/workflows/' || true)"
if [ -z "$workflow_files" ]; then
  echo "ok: agent PR #$pr does not touch .github/workflows/"
  exit 0
fi

echo "Agent PR #$pr changes workflow files:"
while IFS= read -r file; do echo "  - $file"; done <<< "$workflow_files"

# Issues closed by the PR, from its body. The body is untrusted text: it is only
# searched for issue numbers, never executed.
linked_issues="$(gh api "repos/$repo/pulls/$pr" --jq '.body // ""' \
  | grep -oiE '\b(close[sd]?|fix(e[sd])?|resolve[sd]?) +#[0-9]+' \
  | grep -oE '[0-9]+$' | sort -un || true)"

for issue in $linked_issues; do
  if gh api "repos/$repo/issues/$issue/labels?per_page=100" --jq '.[].name' | grep -qx "$allow_label"; then
    echo "ok: linked issue #$issue carries '$allow_label'"
    exit 0
  fi
done

echo "::error::Agent PRs may not change .github/workflows/ unless a linked issue carries the '$allow_label' label (set by a maintainer)."
echo "Linked issues checked: ${linked_issues:-none}"
exit 1
