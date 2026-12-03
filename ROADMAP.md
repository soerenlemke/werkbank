# Roadmap

## Phase 0 — Conventions ✅

The repository is ready for agents to work in.

- [x] `CLAUDE.md` with rules for agents
- [x] Workflow, roles and spec format documented (`docs/`)
- [x] Spec and decision templates
- [x] Label definitions + setup script
- [x] Issue forms (idea, task, bug) and PR template
- [x] Labels created on GitHub
- [x] Phase 1 task issues created (#2 – #9)
- [x] Phase 1 spec approved (#1)

## Phase 1 — GitHub-native agent loop ✅

`status:ready` issue → scheduled builder session (Claude Code in the cloud) → PR →
scheduled reviewer session + CI → human merge. Runs on the maintainer's Claude
subscription, no API key ([ADR 0003](decisions/0003-runner-claude-code-cloud.md),
[ADR 0005](decisions/0005-runner-persistent-sessions.md)).
Spec: [specs/0001-github-native-agent-loop.md](specs/0001-github-native-agent-loop.md)

- [x] Status script, CI checks, workflow guard, trust model (ADR 0004)
- [x] Builder and reviewer role files, incl. review feedback, run limits and summaries
- [x] Factory switched on: two persistent sessions, woken every two hours (#13)
- [x] End-to-end check: normal issue → merged PR, `human-only` left alone, unclear
      issue → `status:needs-human` (#13)
- [x] Setup guide for other repositories ([docs/setup-phase-1.md](docs/setup-phase-1.md))

Follow-up polish: spec 0002 for #26 and #28 (PR #33).

## Phase 2 — Nightshift

Scheduled runs: triage new issues, pick up the next `status:ready` issue, update
dependencies, fix flaky tests, write the changelog. Daily digest to the maintainer.

## Phase 3 — Orchestrator

Parallel agents (one worktree each), per-issue budgets and cost reporting, a
mobile-friendly dashboard ("what is running, what waits for me, what did it cost").

## Phase 4 — Production feedback loop

Errors, logs and user feedback from a running app become triaged issues automatically.
Needs a demo app to run against.

## Ideas parking lot

- Voice memo → spec draft
- Preview deployments per PR with screenshots in the PR
- "Trust levels": auto-merge for low-risk categories after a track record
- Metrics: lead time per issue, review rejection rate, cost per merged PR
- Template repository / `npx create-werkbank` for adoption
- Second runner: GitHub Actions + `claude-code-action` (API key or OAuth token) for adopters without a subscription
