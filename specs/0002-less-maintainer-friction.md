---
id: 0002
title: Less maintainer friction — suggestions in the review body, final status on closed issues
status: approved
owner: human
---

# 0002 — Less maintainer friction

Covers #26 and #28. Both are small fixes to the Phase 1 loop
([spec 0001](0001-github-native-agent-loop.md)) that came out of its first days of use.

## Problem

1. **🟡 suggestions block the merge.** The reviewer posts every finding as an inline
   thread. The `Protect main` ruleset requires all threads to be resolved, and only the
   maintainer may resolve threads that aren't the reviewer's own fixed 🔴 findings. So
   even a "looks good" pull request stays blocked until the maintainer resolves each 🟡
   thread by hand, often on the phone (#21, #23, #29). Worse, replying to such a thread
   counts as new maintainer feedback and costs a builder run.
2. **Closed issues keep a stale status.** An issue keeps its last `status:*` label after
   it is closed (#9 and #31 show `status:in-review`, #27 `status:triage`, #25
   `status:needs-human`). Label views mislead, and later metrics (lead time,
   throughput, Phase 4) can't rely on the labels.

## Goal

A "looks good" pull request with only suggestions is **mergeable right away**, and every
closed issue carries a status label that says how it ended.

## Non-goals / out of scope

- Changing what counts as 🔴 blocking or 🟡 suggestion.
- Letting agents resolve threads (that stays a human gate, see
  [ADR 0004](../decisions/0004-agent-trust-model.md)).
- Tidying labels on pull requests (they have no `status:*` labels).
- Metrics or dashboards built on the new labels.

## Proposed solution

### A — Suggestions go into the review body (#26)

**Reviewer** (`agents/reviewer.md`):

- Inline threads are only for 🔴 blocking findings.
- 🟡 suggestions go into the review body, in a section `### Suggestions`, as a numbered
  list. Each item starts with its location (`path:line`, or `general`).
- The marker gets a count: `<!-- werkbank-reviewer verdict=… sha=… suggestions=<n> -->`.
  Existing parsers keep working, because they only look for `verdict=` and `sha=`.
- A suggestion that an earlier review of the same pull request already made is not
  repeated. That way a declined suggestion doesn't come back on every new commit.

**Builder** (`agents/builder.md`, Step 2): condition 1 ("reviewer verdict") also applies
when the newest reviewer review for the head SHA has `suggestions=` greater than 0,
whatever its verdict. The builder handles each suggestion **once**: it either applies it
in a new commit or explains in its summary comment why not. No threads, so nothing to
resolve. The maintainer may merge at any time without waiting for this.

### B — Final status on closed issues (#28)

Two new status labels:

| Label | Meaning |
|---|---|
| `status:done` | Closed as completed (usually by a merged pull request) |
| `status:not-planned` | Closed as not planned or as a duplicate |

A new workflow `.github/workflows/issue-status.yml` (no AI, no secrets):

- `on: issues: [closed, reopened]`, plus `workflow_dispatch` to backfill.
- **Closed:** `state_reason` `completed` → `status:done`; anything else →
  `status:not-planned`. Every other `status:*` label is removed.
- **Reopened:** → `status:triage`, so a human decides again.
- **Backfill** (`workflow_dispatch`): applies the "closed" rule to every closed issue
  (not pull requests) that has no final status yet.
- Uses `scripts/issue-state.sh` without a comment, so no notification noise. Only the
  issue number is read from the event; titles and bodies are never used.
- `permissions: issues: write` only. This is the first workflow with a write token,
  limited to issue labels.

`scripts/issue-state.sh` accepts the two new statuses. `docs/workflow.md` describes
them: "exactly one status label per issue", open or closed.

## Acceptance criteria

**A**

- [ ] `agents/reviewer.md` says that inline comments are only for 🔴 findings, and that
      🟡 suggestions go into a `### Suggestions` list in the review body, each with
      `path:line` or `general`.
- [ ] The reviewer's marker line includes `suggestions=<n>`. Both role files and
      `LEARNINGS.md` describe the same format.
- [ ] `agents/reviewer.md` tells the reviewer not to repeat suggestions from its
      earlier reviews of the same pull request.
- [ ] `agents/builder.md` Step 2 makes a pull request "need feedback work" when the
      newest reviewer review for the head SHA has `suggestions=` > 0 and the builder
      has not posted a conversation comment after it. Each suggestion is applied or
      declined with a reason, once.
- [ ] After both changes, a reviewer run on a pull request with only 🟡 findings
      leaves **no unresolved threads**.

**B**

- [ ] `.github/labels.yml` defines `status:done` and `status:not-planned`.
      `scripts/issue-state.sh` accepts both.
- [ ] Closing an issue as completed leaves exactly one status label, `status:done`.
      Closing it as not planned leaves `status:not-planned`.
- [ ] Reopening a closed issue leaves exactly `status:triage`.
- [ ] Running the workflow by hand sets a final status on every closed issue that
      lacks one, and changes nothing on pull requests or open issues.
- [ ] The workflow has `permissions: issues: write` only, pins its actions to a commit
      SHA like `ci.yml`, and passes `yamllint --strict`.
- [ ] `docs/workflow.md` lists both labels and shows them in the lifecycle.

## Verification

- **A:** the next agent pull request after both tasks are merged. Its review has
  `suggestions=` in the marker, 🟡 findings only in the body, and no open 🟡 threads.
  The builder's next run answers the suggestions in one comment.
- **B:**
  - Run `shellcheck` and `yamllint` (CI).
  - The maintainer runs `scripts/setup-labels.sh` once, so the new labels exist with
    their colours.
  - Close and reopen a test issue, and check its labels after each step.
  - Trigger the backfill from the Actions tab, then check that
    `gh api "repos/<repo>/issues?state=closed&per_page=100"` shows a final status on
    every closed issue.

## Risks and open questions

- **Should the builder act on suggestions at all**, or leave them to the maintainer?
  This spec says yes, once. A maintainer who merges before the builder's next run
  simply skips them. — maintainer decides at spec approval.
- **Race:** the maintainer merges while a builder run is pushing suggestion fixes. The
  commit lands on a merged branch and is lost. That is acceptable for suggestions.
- **Label names** `status:done` / `status:not-planned` follow GitHub's close reasons.
  — maintainer decides.
- **Write token:** the new workflow can change issue labels. It runs the base branch's
  workflow on `issues` events, never pull request code, so it is the same trust model
  as `guard`.
- The workflow task changes `.github/workflows/`, so its issue needs
  `allow-workflow-changes` (set by the maintainer) and a human review.

## Tasks

| # | Task | Size | Depends on |
|---|---|---|---|
| 1 | Reviewer: 🟡 suggestions in the review body, `suggestions=<n>` in the marker, no repeats (`agents/reviewer.md`, `LEARNINGS.md`) | s | — |
| 2 | Builder: handle body suggestions once in Step 2 (`agents/builder.md`) | s | 1 |
| 3 | `status:done` and `status:not-planned`: `labels.yml`, `issue-state.sh`, `docs/workflow.md` | s | — |
| 4 | Workflow `issue-status.yml` for closed/reopened issues, plus backfill (needs `allow-workflow-changes`) | s | 3 |
| 5 | Run `setup-labels.sh`, trigger the backfill, check the labels (human) | s | 3, 4 |
