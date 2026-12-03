# 0003 — Phase 1 runs agents as Claude Code cloud scheduled tasks

- **Status:** superseded by [0005](0005-runner-persistent-sessions.md) (runner details; the rest still holds)
- **Date:** 2026-12-02

## Context

Phase 1 needs something that starts agent sessions with a checkout of the repository
and GitHub access. The obvious option, GitHub Actions with
`anthropics/claude-code-action`, needs either an Anthropic API key (billed per use, on
top of a subscription) or a subscription OAuth token generated with
`claude setup-token` on a local machine.

The maintainer wants the factory to run on their existing Claude subscription, without
extra cost and without depending on a local machine — Claude Code running in the
cloud was the starting idea of the project.

## Decision

Phase 1 uses **Claude Code cloud scheduled tasks** as the runner: one scheduled task
per role (builder, reviewer) starts a fresh cloud session on a cron schedule.

The task prompt only points to the role file (`agents/<role>.md`); all real
instructions live in the repository. This keeps the runner thin and replaceable: a
GitHub Actions runner can later execute the same role files.

Deterministic checks that need no AI (guard, CI) run in GitHub Actions, which is
free for public repositories.

## Consequences

- No API key and no secret in the repository; runs use the maintainer's plan limits.
- Work is picked up on a schedule (hours), not instantly on label events.
- Cloud sessions reach GitHub through REST only (no GraphQL), so all scripts and role
  prompts use `gh api repos/...`.
- Adopters without a Claude subscription need the GitHub Actions runner, which is
  not built yet. The setup guide must say so.
- Scheduled tasks live in the maintainer's Claude account, not in the repository;
  the setup guide documents their exact prompts and schedules.

## Alternatives considered

- GitHub Actions + API key — extra, usage-based cost; rejected for now.
- GitHub Actions + subscription OAuth token — needs `claude setup-token` on a local
  machine and a yearly token renewal; possible later as a second runner.
