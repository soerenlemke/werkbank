# Workflow

Werkbank runs on GitHub issues, labels and pull requests. Everything an agent does is
visible there, so the factory is easy to follow, easy to audit, and needs no extra
infrastructure.

## Issue lifecycle

```
            ┌──────────────┐
 new issue ─►status:triage │
            └──────┬───────┘
                   │ worth doing?
         ┌─────────┴──────────┐
         ▼                    ▼
 ┌─────────────────┐     closed (won't do) → status:not-planned
 │status:needs-spec│
 └───────┬─────────┘
         │ spec merged in specs/, split into tasks
         ▼
 ┌─────────────┐  agent claims  ┌──────────────────┐  PR opened  ┌─────────────────┐
 │status:ready ├───────────────►│status:in-progress├────────────►│status:in-review │
 └─────────────┘                └────────┬─────────┘             └───────┬─────────┘
         ▲                               │ stuck / question              │ review agent + CI green
         │                               ▼                               ▼
         │                      ┌──────────────────┐     human merges → closed → status:done
         └──────────────────────┤status:needs-human│◄── changes the agent can't resolve
              human answers     └──────────────────┘
```

`status:blocked` can be set at any stage when the issue waits on another issue
(name the blocker in a comment).

When an issue is closed, it gets its final status: `status:done` if it was completed
(usually by a merged pull request), `status:not-planned` if it was closed as not
planned or as a duplicate.

## Labels

Created by [`scripts/setup-labels.sh`](../scripts/setup-labels.sh) from
[`.github/labels.yml`](../.github/labels.yml).

**Status** — exactly one per issue, open or closed. Change it with
[`scripts/issue-state.sh`](../scripts/issue-state.sh), which keeps it at exactly one:

```bash
./scripts/issue-state.sh owner/repo 42 in-progress "Claimed by builder run"
```

| Label | Meaning |
|---|---|
| `status:triage` | New, not yet looked at |
| `status:needs-spec` | Worth doing, but needs a spec or clarification first |
| `status:ready` | Fully specified; an agent may pick it up |
| `status:in-progress` | An agent (or human) is working on it |
| `status:in-review` | A PR is open and under review |
| `status:needs-human` | Waiting for a human decision or answer |
| `status:blocked` | Waiting on something else |
| `status:done` | Closed as completed (set when the issue is closed) |
| `status:not-planned` | Closed as not planned or as a duplicate (set when the issue is closed) |

**Type** — one per issue: `type:idea`, `type:feature`, `type:bug`, `type:chore`, `type:docs`.

**Size** — set before `status:ready`: `size:s` (< 1 h agent time), `size:m` (one
session). `size:l` means *split it first*; an `size:l` issue is never `status:ready`.

**Special**: `human-only` — agents must never work on it (security, credentials,
billing, legal, release decisions).

## Definition of Ready

An issue may get `status:ready` only when **all** of these hold:

- [ ] It links to a spec (or is small enough to be fully described in the issue)
- [ ] It has testable acceptance criteria
- [ ] It says how to verify the result
- [ ] It says what is out of scope
- [ ] It is `size:s` or `size:m`
- [ ] It does not depend on an open issue (or the dependency is named)

## Definition of Done

- [ ] Every acceptance criterion is met and ticked in the PR
- [ ] Tests / checks pass in CI
- [ ] The review agent has no unresolved blocking findings
- [ ] Docs, `LEARNINGS.md` and decisions are updated where relevant
- [ ] A human merged it

## Human gates

The factory is autonomous between the gates, never across them. A human:

1. decides what moves from `status:triage` to `status:needs-spec` (what is worth building),
2. approves specs (merges the spec PR),
3. merges every code PR to `main`,
4. owns everything labelled `human-only`.

As trust grows, gate 3 can be relaxed for specific, low-risk categories (e.g.
`type:docs`, dependency updates) — recorded as a decision in `decisions/`.
