# 0001 — Record architecture decisions

- **Status:** accepted
- **Date:** 2026-12-02

## Context

Agents start every session with no memory of earlier discussions. Without a written
record they re-open settled questions, or silently contradict earlier choices.

## Decision

We keep lightweight architecture decision records (ADRs) in `decisions/`, one file per
decision, numbered `NNNN-slug.md`, based on `decisions/_template.md`. Decisions are
never edited after acceptance except to mark them superseded; a new decision replaces
an old one.

## Consequences

- Agents must read relevant decisions before changing an area (see `CLAUDE.md`).
- Any PR that makes an architectural choice adds a decision record.
- Some overhead per decision; kept small by the short template.

## Alternatives considered

- Wiki pages — not versioned with the code, invisible to agents working in the repo.
- Decisions only in PR descriptions — hard to find later.
