# Werkbank

**An open-source software factory run by AI agents — and steered by you.**

Werkbank is a set of conventions, templates and automations that turn a GitHub
repository into a factory: ideas go in, specs get written, AI agents (Claude Code
running in the cloud) build the work in small pull requests, other agents review and
test it, and you approve — from your laptop or your phone.

> Status: **Phase 1 done** — builder and reviewer agents run unattended in the cloud;
> you merge. The factory is being built by the factory: this repository is its own
> first customer.

## The loop

```
 idea / feedback ──► spec ──► issue ──► agent builds ──► PR ──► review + CI ──► merge ──► deploy
        ▲                                                                                 │
        └──────────────────────── errors, usage, feedback from production ◄───────────────┘
```

Writing code is no longer the bottleneck. **Specification** (what exactly should be
built?) and **verification** (how do we know it's right?) are. Werkbank is designed
around those two things:

- **Specs before code.** Every non-trivial change starts as a spec with acceptance
  criteria in [`specs/`](specs/).
- **Small, agent-sized issues.** An issue is `status:ready` only if an agent can finish
  it in one session without asking questions.
- **Gates, not trust.** Tests, type checks, an independent review agent and a human
  merge decision stand between an agent and `main`.
- **The factory remembers.** Decisions live in [`decisions/`](decisions/), lessons
  in [`LEARNINGS.md`](LEARNINGS.md), so agents don't repeat mistakes.

## How work flows

| Stage | Label | Who |
|---|---|---|
| Raw idea | `status:triage` + `type:idea` | anyone |
| Needs a spec | `status:needs-spec` | spec agent / human |
| Ready to build | `status:ready` | builder agent picks it up |
| Being built | `status:in-progress` | builder agent |
| PR open, under review | `status:in-review` | review agent + CI |
| Waiting for a decision | `status:needs-human` | you |
| Blocked | `status:blocked` | — |
| Closed, completed | `status:done` | set when the issue is closed |
| Closed, won't do | `status:not-planned` | set when the issue is closed |

Details: [docs/workflow.md](docs/workflow.md) · Spec format: [docs/spec-format.md](docs/spec-format.md)
· Agent roles: [docs/roles.md](docs/roles.md)

## Roadmap

| Phase | Goal | Status |
|---|---|---|
| 0 | Repo conventions: CLAUDE.md, spec format, labels, issue/PR templates | ✅ done |
| 1 | GitHub-native loop: `status:ready` issue → cloud agent → PR → review agent → CI → human merge | ✅ done — [spec](specs/0001-github-native-agent-loop.md), [setup guide](docs/setup-phase-1.md) |
| 2 | Nightshift: scheduled runs that triage, pick the next issue, and tidy up | planned |
| 3 | Orchestrator: parallel agents, budgets, dashboard | idea |
| 4 | Production feedback loop: errors and user feedback become issues automatically | idea |

See [ROADMAP.md](ROADMAP.md).

## Using Werkbank in your own project (Phase 0)

1. Copy `CLAUDE.md`, `docs/`, `specs/_template.md`, `decisions/_template.md`,
   `LEARNINGS.md` and `.github/` into your repository, and adapt `CLAUDE.md`.
2. Create the labels: `./scripts/setup-labels.sh owner/repo` (needs the
   [GitHub CLI](https://cli.github.com/)).
3. Write ideas as issues, turn them into specs, split specs into `status:ready` tasks,
   and point Claude Code at them.

To let agents build and review `status:ready` issues on a schedule (Phase 1), follow
[docs/setup-phase-1.md](docs/setup-phase-1.md) — about 15 minutes.

## Contributing

Humans and agents are both welcome — see [CONTRIBUTING.md](CONTRIBUTING.md).

## License

[MIT](LICENSE)
