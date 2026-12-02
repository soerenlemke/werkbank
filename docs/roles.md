# Agent roles

Roles are not separate programs — they are the same agent (e.g. Claude Code) given a
different job, prompt and set of permissions. Separating them keeps each run focused
and lets one agent check another's work.

| Role | Input | Output | Phase |
|---|---|---|---|
| **Spec writer** | `type:idea` issue, rough notes, voice memo transcript | Spec PR in `specs/` + task issues | 1 |
| **Builder** | `status:ready` issue | Pull request | 1 |
| **Reviewer** | Pull request | Review comments; approve or request changes | 1 |
| **QA** | Pull request with UI or behaviour change | E2E results, screenshots attached to the PR | 2 |
| **Triage** | `status:triage` issues, CI failures | Labels, duplicates closed, questions asked | 2 |
| **Nightshift** | Schedule | Dependency updates, flaky-test fixes, next `status:ready` issue started | 2 |
| **Docs** | Merged PRs | Changelog, updated docs | 2 |

## Principles

- **Separation of builder and reviewer.** The reviewer never sees the builder's
  reasoning, only the diff, the issue and the spec — like a real code review.
- **Least privilege.** A role gets only the permissions its job needs. No role has
  production credentials. No role can merge to `main` (in the early phases).
- **Stop and ask.** Every role is allowed — and expected — to set `status:needs-human`
  rather than guess.
- **Leave a trail.** Every role writes what it did as an issue/PR comment.
