---
id: 0001
title: GitHub-native agent loop (Phase 1)
status: draft
owner: human
---

# 0001 — GitHub-native agent loop (Phase 1)

## Problem

Today a human has to open Claude Code, paste an issue, wait, and open the PR by hand.
That doesn't scale and can't run while the human is away. We want the factory to keep
building when work is ready — with no infrastructure beyond a GitHub repository.

## Goal

Labelling a well-specified issue `status:ready` is enough to get a reviewed,
CI-checked pull request, which the human merges (or sends back) from any device.

## Non-goals / out of scope

- Running several agents in parallel on one repo (Phase 3)
- Scheduled / unattended pickup of the next issue (Phase 2, "Nightshift")
- Auto-merge of any kind
- Deployment
- Our own server, database or dashboard

## Proposed solution

Use GitHub Actions as the runtime and Claude Code (via the official GitHub Action /
Claude Code in headless mode) as the agent.

```
issue labelled status:ready
        │
        ▼
[builder workflow]  ── relabel status:in-progress
        │           ── run Claude Code with CLAUDE.md + issue + linked spec
        │           ── push branch agent/<n>-<slug>, open PR "Closes #<n>"
        ▼
PR opened ── relabel issue status:in-review
        │
        ├──► [CI workflow]       tests / lint / checks
        └──► [reviewer workflow] Claude Code reviews diff vs. issue + spec,
                                  posts review (approve / request changes)
        │
        ▼
human merges ──► issue closed
        │
agent stuck / question ──► comment + status:needs-human
```

Key design points:

- **Trigger:** `issues: labeled` with label `status:ready`; ignored if the issue also
  has `human-only` or is not `size:s`/`size:m`.
- **Concurrency:** one builder run per issue (`concurrency` group per issue number);
  max one builder run per repo at a time in Phase 1.
- **Budgets:** hard timeout per run (e.g. 30 min) and a max-turns limit; on hitting a
  limit the agent comments what it got done and sets `status:needs-human`.
- **Permissions:** builder may write contents + pull requests + issues; it may not
  modify `.github/workflows/` (enforced by a check that fails the PR, plus CODEOWNERS).
- **Feedback loop:** a review comment containing `@claude` on an agent PR triggers a
  follow-up builder run on the same branch.
- **Secrets:** only the model credential, stored as a repository secret.

## Acceptance criteria

- [ ] Given an issue with `status:ready` and `size:s`, when the label is added, then
      within 30 minutes a PR exists from branch `agent/<n>-<slug>` whose body contains
      `Closes #<n>` and the filled-in PR template.
- [ ] While the builder runs, the issue carries `status:in-progress`; once the PR is
      open it carries `status:in-review`.
- [ ] Issues labelled `human-only`, `size:l`, or without a size label are not picked
      up; the workflow comments why.
- [ ] Every agent PR receives an automated review from the reviewer workflow.
- [ ] A PR that changes `.github/workflows/` from an `agent/*` branch fails a required check.
- [ ] If the builder hits its time or turn limit, it comments a summary on the issue and
      sets `status:needs-human`.
- [ ] Commenting `@claude <instruction>` on an agent PR produces a new commit on that
      PR's branch addressing the instruction.
- [ ] The setup is documented in `docs/setup-phase-1.md` so another repo can adopt it
      in under 15 minutes.

## Verification

End-to-end on this repository: create a `size:s` docs issue, label it `status:ready`,
and observe the PR, labels and review. Repeat with a `human-only` issue (must be
ignored) and a deliberately ambiguous issue (must end in `status:needs-human`).

## Risks and open questions

- **Auth for Claude Code in Actions:** API key vs. subscription token — which does the
  maintainer use? → human decides.
- **Cost control:** how do we report spend per issue? → may stay out of Phase 1.
- **Prompt injection via issue text:** issues from outside contributors could steer
  the agent. Mitigation: only trigger on labels, which only maintainers can set;
  agents have no secrets beyond the model credential. → write ADR.
- **Review quality:** an agent reviewing an agent may rubber-stamp. Mitigation:
  separate prompt focused on finding problems, no access to builder reasoning.

## Tasks

| # | Task | Size | Depends on |
|---|---|---|---|
| 1 | ADR: trust model and prompt-injection mitigation for agent workflows | s | — |
| 2 | Builder workflow: trigger, label guards, run Claude Code, open PR | m | 1 |
| 3 | Label transitions (`in-progress`, `in-review`, `needs-human`) | s | 2 |
| 4 | Reviewer workflow on agent PRs | m | 2 |
| 5 | Guard check: agent PRs must not touch `.github/workflows/` + CODEOWNERS | s | — |
| 6 | `@claude` follow-up on PR comments | s | 2 |
| 7 | Budget limits and timeout handling | s | 2 |
| 8 | `docs/setup-phase-1.md` adoption guide | s | 2, 4 |
