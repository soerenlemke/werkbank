---
id: 0001
title: GitHub-native agent loop (Phase 1)
status: approved
owner: human
---

# 0001 — GitHub-native agent loop (Phase 1)

## Problem

Today a human has to open Claude Code, paste an issue, wait, and open the PR by hand.
That doesn't scale and can't run while the human is away. We want the factory to keep
building when work is ready — without extra infrastructure and without extra cost
beyond the maintainer's existing Claude subscription.

## Goal

Labelling a well-specified issue `status:ready` is enough to get a reviewed pull
request within a few hours, which the human merges (or sends back) from any device.

## Non-goals / out of scope

- Running several builder agents in parallel (Phase 3)
- Reacting within seconds to a label (scheduled runs are good enough for now)
- Auto-merge of any kind
- Deployment
- Our own server, database or dashboard
- A GitHub Actions runner with API key / OAuth token (later, see "Runners")

## Runners

A **runner** is whatever starts an agent session that has (a) a checkout of the
repository, (b) GitHub REST access, and (c) a role prompt from `agents/<role>.md`.
The role prompts are the product; runners are interchangeable.

| Runner | How it starts | Paid by | Phase |
|---|---|---|---|
| **Claude Code cloud scheduled tasks** | A scheduled task wakes a persistent cloud session per role on a cron schedule | Maintainer's Claude subscription | **1** |
| GitHub Actions + `anthropics/claude-code-action` | Workflow on label / comment events | API key or subscription OAuth token | later |

Decisions: [ADR 0003](../decisions/0003-runner-claude-code-cloud.md), runner details
superseded by [ADR 0005](../decisions/0005-runner-persistent-sessions.md).

## Proposed solution

Two roles, each a scheduled task whose prompt is only: *"You are the Werkbank
&lt;role&gt;. Follow `agents/<role>.md` in the repository exactly."* — so the real
instructions are versioned, reviewed and improved through PRs like any other code.

```
          every N hours                                   every N hours (offset)
 ┌──────────────────────────────┐                ┌──────────────────────────────┐
 │ BUILDER run                  │                │ REVIEWER run                 │
 │ 1. any agent PR with changes │                │ for each open agent/* PR     │
 │    requested? → fix it, stop │                │ whose latest commit has no   │
 │ 2. else pick next ready issue│──── PR ───────►│ agent review yet:            │
 │    claim → build → open PR   │                │ review diff vs. issue + spec │
 │ 3. nothing to do → exit      │◄─ changes ─────│ → REQUEST_CHANGES / COMMENT  │
 └──────────────────────────────┘   requested    └──────────────────────────────┘
                                                              │
                                     human merges (squash) ◄──┘
```

### Builder procedure (to be written as `agents/builder.md`)

1. **Feedback first.** If an open PR from an `agent/*` branch has requested changes or
   unresolved review threads, address them on that branch, reply, and end the run.
2. **Pick an issue.** Otherwise take the lowest-numbered open issue that has
   `status:ready`, `size:s` or `size:m`, no `human-only`, and whose "Depends on"
   issues are all closed.
3. **Claim it.** Replace `status:ready` with `status:in-progress` and comment
   "Claimed by builder run" with a link to the session.
4. **Build it** following `CLAUDE.md`: branch `agent/<n>-<slug>`, tests, PR with
   the template, `Closes #<n>`. Then set `status:in-review`.
5. **Stop rules.** If the issue is unclear, too big, or the run cannot finish: comment
   a summary of what was done and what is missing, set `status:needs-human`, end the run.
6. **One issue per run.** Never start a second issue in the same run.
7. **Idle runs are no-ops.** Nothing to do → change nothing, end the run.

### Reviewer procedure (to be written as `agents/reviewer.md`)

For each open PR from an `agent/*` branch whose latest commit has no review by the
reviewer yet: read the diff, the linked issue and spec (not the builder's
reasoning), check every acceptance criterion, look for bugs, security problems and
scope creep, and post one review — `REQUEST_CHANGES` with inline comments for
blocking problems, otherwise `COMMENT` with a short summary. Never approve, never merge.

### Mechanics

- **GitHub access:** REST only (`gh api repos/...`). GraphQL is not available from
  cloud sessions, so commands like `gh label list` or `gh pr view` fail there.
- **Label transitions** go through one helper script so every role does them the
  same way and an issue never carries two `status:` labels.
- **Guard:** a GitHub Actions check (no AI, free for public repos) fails any
  `agent/*` PR that touches `.github/workflows/`, unless the linked issue carries
  `allow-workflow-changes`.
- **CI baseline:** a GitHub Actions workflow validates Markdown, YAML and shell
  scripts, so there is at least one required status check.
- **Schedule:** builder and reviewer run every 2 hours, offset by one hour
  (configurable; the maintainer sets this when creating the scheduled tasks).
- **Secrets:** none in the repository. The runner uses the maintainer's Claude
  account; GitHub access comes from the Claude GitHub App.

## Acceptance criteria

- [ ] Given an open issue with `status:ready`, `size:s`, no `human-only` and no open
      dependencies, the next builder run claims it (`status:in-progress` + claim comment).
- [ ] The same run opens a PR from `agent/<n>-<slug>` whose body contains `Closes #<n>`
      and the filled-in PR template, and moves the issue to `status:in-review`.
- [ ] Issues with `human-only`, `size:l`, no size label, or open dependencies are never claimed.
- [ ] A builder run never works on more than one issue.
- [ ] If an agent PR has requested changes, the next builder run addresses them before
      claiming any new issue.
- [ ] If the builder cannot finish, the issue gets a summary comment and `status:needs-human`.
- [ ] Every new commit on an agent PR gets exactly one reviewer review.
- [ ] A PR from an `agent/*` branch that changes `.github/workflows/` fails a required
      check unless the linked issue has `allow-workflow-changes`.
- [ ] A run with nothing to do makes no changes on GitHub.
- [ ] `docs/setup-phase-1.md` lets another maintainer with a Claude subscription set
      up the loop on their repository in under 15 minutes.

## Verification

End-to-end on this repository: create a `size:s` docs issue, label it `status:ready`,
wait for the builder and reviewer runs, and check PR, labels and review. Repeat with
a `human-only` issue (must be ignored) and a deliberately ambiguous issue (must end in
`status:needs-human`). Request changes on an agent PR and check the next builder run
fixes them.

## Bootstrap

The builder can't build itself before it exists. Tasks 1–4 below are built in
interactive Claude Code sessions, following `agents/builder.md` by hand as soon as it
exists; the scheduled tasks are activated after task 3 and 4 are merged.

## Risks and open questions

- **Subscription usage:** scheduled runs consume the maintainer's plan limits and compete
  with interactive work. Mitigation: idle runs exit immediately; schedule is adjustable.
- **Prompt injection via public issues and comments:** the repo is public. Only
  maintainers can set `status:ready`; agents treat only the issue body and comments
  by maintainers as instructions. → ADR (task 1).
- **Overlapping runs:** a slow run may still be going when the next starts. Mitigation:
  the builder ends immediately if an issue it claimed is still `status:in-progress`
  without a PR and the claim is less than 3 hours old.
- **Review quality:** an agent reviewing an agent may rubber-stamp. Mitigation:
  separate role prompt focused on finding problems, no access to builder reasoning.

## Tasks

| # | Task | Size | Depends on |
|---|---|---|---|
| 1 | ADR: trust model and prompt-injection mitigation | s | — |
| 2 | `agents/builder.md`: builder role prompt and procedure | m | 1, 3 |
| 3 | `scripts/issue-state.sh`: label transitions and claiming via REST | s | — |
| 4 | `agents/reviewer.md`: reviewer role prompt and procedure | m | 1 |
| 5 | Guard check: agent PRs must not touch `.github/workflows/` + CODEOWNERS | s | — |
| 6 | Builder handles review feedback before new issues | s | 2 |
| 7 | Run limits, overlap protection and run summary comments | s | 2 |
| 8 | `docs/setup-phase-1.md` adoption guide (incl. scheduled task prompts) | s | 2, 4 |
| 9 | CI baseline: Markdown, YAML and shell checks | s | — |
| 10 | Activate the scheduled tasks for this repository (human) | s | 2, 3, 4 |
