# 0005 — Phase 1 runs agents in persistent cloud sessions woken by scheduled tasks

- **Status:** accepted
- **Date:** 2026-12-03
- **Supersedes:** [0003](0003-runner-claude-code-cloud.md) (the runner part only)

## Context

[ADR 0003](0003-runner-claude-code-cloud.md) chose Claude Code cloud scheduled tasks
as the Phase 1 runner, with each scheduled task starting a **fresh** cloud session per
run.

When the factory was switched on (#13), those fresh sessions had no access to the
repository. They had no tool to attach it, and `gh api` answered 403, so the builder
could not work. A scheduled task created from a session can't set a repository
source. A session created with the repository as its source can.

Since 2026-12-02 21:14 UTC the factory has run on persistent sessions, and it has
built, reviewed and fixed pull requests unattended (#21, #23, #29).

## Decision

Each role (builder, reviewer) has its **own persistent cloud session** with the
repository attached. One **scheduled task per role** fires into that session on a cron
schedule. Each firing is a new, unattended run.

- The scheduled task's prompt only points to `agents/<role>.md` on the default branch,
  as in ADR 0003. It also says to treat earlier runs in the conversation only as
  context, with GitHub as the source of truth.
- Each session gets a short setup text: in this repository an appended system prompt,
  for adopters the first message (Phase 1 setup guide, #9, step 6). The reviewer's text
  adds "Never read the builder's session."
- The rest of ADR 0003 still holds: no API key, runs on the maintainer's plan limits,
  REST only, guard and CI in GitHub Actions, and a GitHub Actions runner later.

## Consequences

- The runner works today without an API key or a local machine.
- **Context builds up across runs.** Sessions are compacted automatically, but a run
  can still be biased by earlier runs. That is why the prompt and role files say that
  GitHub is the source of truth, and why builder and reviewer never share a session.
- **Sessions can break.** An archived or failed session silently stops its role.
  Signs: no run summaries, or a failed last run in the scheduled task list. The fix is
  to create a new session and point the scheduled task at it (setup guide, step 6).
- **Sessions act under the maintainer's Claude account.** Like the shared GitHub
  identity ([ADR 0004](0004-agent-trust-model.md), "Known gap"), only instructions keep
  a run from reading other sessions of that account, such as the reviewer reading the
  builder, or from changing scheduled tasks. A separate account or workspace for agents
  is part of #22.
- The setup is not in the repository. It lives in the maintainer's Claude account and
  is documented in the setup guide.

## Alternatives considered

- **Fresh session per run (ADR 0003):** no repository access today, so rejected for
  now. Revisit if scheduled tasks can carry a repository: fresh sessions avoid context
  carry-over.
- **One session for both roles:** simpler, but the reviewer would see the builder's
  reasoning, which breaks the independent review. Rejected.
- **GitHub Actions with an API key or OAuth token:** see ADR 0003. This is still the
  planned second runner.
- **Cron on a local machine:** needs a computer that is always on, which is against
  the project's starting idea.
