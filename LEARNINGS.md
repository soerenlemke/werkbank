# Learnings

Short, concrete lessons for the next agent or human. Newest first.
One entry = date, area, what happened, what to do instead. Remove entries that are no
longer true (in a PR, saying why).

<!--
## YYYY-MM-DD — <area>
**What happened:** ...
**Do instead:** ...
-->

## 2026-12-02 — GitHub access from Claude Code cloud sessions
**What happened:** `gh label list` failed with HTTP 403: GraphQL is not available from
cloud sessions. Changing repository settings (rulesets, branch protection) via the API
is also blocked there — by design.
**Do instead:** Use the REST API (`gh api repos/<owner>/<repo>/...`) for issues, labels
and pull requests. Repository settings are changed by a human in the GitHub UI.

## 2026-12-02 — process
**What happened:** The project started; no lessons yet.
**Do instead:** When something surprises you, write it down here in the same PR.
