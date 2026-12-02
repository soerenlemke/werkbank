#!/usr/bin/env bash
# Create or update the Werkbank labels on a GitHub repository.
#
# Usage: ./scripts/setup-labels.sh owner/repo
# Requires: GitHub CLI (gh), authenticated with access to the repository.
# Reads label definitions from .github/labels.yml (simple name/color/description list).
set -euo pipefail

repo="${1:?usage: $0 owner/repo}"
labels_file="$(dirname "$0")/../.github/labels.yml"

command -v gh >/dev/null || { echo "error: GitHub CLI 'gh' not found" >&2; exit 1; }
[ -f "$labels_file" ] || { echo "error: $labels_file not found" >&2; exit 1; }

name="" color="" description=""

flush() {
  if [ -n "$name" ]; then
    echo "→ $name"
    gh label create "$name" --repo "$repo" --color "$color" --description "$description" --force >/dev/null
  fi
  name="" color="" description=""
}

# Strip surrounding whitespace and double quotes from a YAML scalar.
value() { sed -E 's/^[^:]+:[[:space:]]*//; s/^"//; s/"[[:space:]]*$//' <<<"$1"; }

while IFS= read -r line || [ -n "$line" ]; do
  case "$line" in
    "- name:"*)          flush; name="$(value "${line#- }")" ;;
    *"color:"*)          color="$(value "$line")" ;;
    *"description:"*)    description="$(value "$line")" ;;
  esac
done < "$labels_file"
flush

echo "Done. Labels are set up on $repo."
