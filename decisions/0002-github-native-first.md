# 0002 — GitHub-native first

- **Status:** accepted
- **Date:** 2026-12-02

## Context

The factory needs a place to hold the backlog, run agents, review work and keep a
history. We could build our own orchestrator, database and dashboard, or use what a
GitHub repository already provides.

## Decision

Phases 0–2 use only GitHub primitives: issues and labels as the backlog and state
machine, pull requests as the unit of work, GitHub Actions (and cloud agent sessions)
as the runtime, and Markdown files in the repo as the factory's memory.

A dedicated orchestrator (Phase 3) is only built once these primitives demonstrably
limit us; that will be its own decision.

## Consequences

- Adoption is "copy the files, run one script" — no infrastructure to host.
- Every agent action is auditable in GitHub's UI and usable from the GitHub mobile app.
- We inherit GitHub's limits: label-based state is coarse, Actions have time limits,
  parallelism is awkward. We accept this for now.
- We are tied to GitHub; other forges are out of scope until requested.

## Alternatives considered

- Own orchestrator service from day one — more power, but a big upfront build and a
  hosting burden that would slow adoption.
- Linear/Jira as backlog — adds an account and integration for every adopter.
