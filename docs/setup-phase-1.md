# Set up the Phase 1 agent loop on your repository

This guide turns a GitHub repository into a Werkbank factory: a **builder** agent turns
`status:ready` issues into pull requests, a **reviewer** agent reviews every new
commit, and you merge. It takes about **15 minutes**. The loop is described in
[spec 0001](../specs/0001-github-native-agent-loop.md).

## What you need

- A **Claude subscription** with Claude Code on the web (claude.ai/code). Agent runs
  use **your plan's usage limits**, like your interactive sessions. Idle runs end
  early, but every run still uses some of your limits.
- A **GitHub repository** that is **public**, or private on a **paid GitHub plan**.
  The `Protect main` ruleset (step 5) is not enforced on private repositories in the
  free plan.
- The [GitHub CLI](https://cli.github.com/) on your machine, logged in (`gh auth login`).

There is **no GitHub Actions runner yet** for adopters without a Claude subscription:
the agents only run as Claude Code cloud sessions
([ADR 0003](../decisions/0003-runner-claude-code-cloud.md)). Using an Anthropic API
key instead is planned for later.

## How agents are trusted

Agents act under **your** GitHub account, and the repository is usually public. So the
agents take instructions only from files on `main` and from issues, comments and
reviews by maintainers (`OWNER`, `MEMBER`, `COLLABORATOR`). Everything else is data
they never obey, and only you open the gates (`status:ready`, merging). Details and
known gaps: [ADR 0004](../decisions/0004-agent-trust-model.md).

## 1. Copy the files (3 min)

Copy these from this repository into yours:

| Path | Why |
|---|---|
| `CLAUDE.md` | Rules for every agent. Adapt the repository map and anything project-specific. |
| `agents/builder.md`, `agents/reviewer.md` | The role files the scheduled runs follow. |
| `docs/`, `specs/_template.md`, `decisions/_template.md`, `decisions/0004-agent-trust-model.md` | Workflow, spec format and the trust model the role files refer to. |
| `LEARNINGS.md` | Lessons for agents. Keep the GitHub entries; they apply to you too. |
| `.github/` | Issue forms, PR template, `labels.yml`, `CODEOWNERS` (put in your username), and the `ci` and `guard` workflows. |
| `scripts/` | `issue-state.sh` (status labels), `guard-workflow-changes.sh` (used by `guard`), `setup-labels.sh`, `check-links.py` (used by `ci`). |
| `.yamllint.yml` | Settings for the YAML check in `ci`. |

`ci` checks YAML, shell scripts and Markdown links. Extend it with your project's own
tests and linters. Commit and push to `main`.

## 2. Create the labels (1 min)

```bash
./scripts/setup-labels.sh <owner>/<repo>
```

This creates the `status:*`, `type:*` and `size:*` labels plus `human-only` and
`allow-workflow-changes` from `.github/labels.yml`.

## 3. Install the Claude GitHub App (2 min)

Connect your GitHub account to Claude at
[claude.ai/connect-github](https://claude.ai/connect-github) and install the Claude
GitHub App on the repository from that page. Cloud sessions reach GitHub through it. They can use the **REST API only** (`gh api repos/...`); GraphQL and
changes to repository settings are blocked, which is why you do steps 4 and 5 by hand.

## 4. Allow `pull_request_target` for the guard (2 min)

The `guard` check runs on `pull_request_target`, so a pull request can't change its
own guard. Since **2 December 2026**, GitHub blocks `pull_request_target` on public
repositories by default. Without a policy that allows it, `guard` ends in
`startup_failure`, never reports, and every pull request stays blocked.

In the repository: **Settings → Actions → Policies** → add an event policy that allows
`pull_request_target`, ideally only for `.github/workflows/guard.yml`. The exact labels
in that page may differ; see GitHub's
[Securely using pull_request_target](https://docs.github.com/en/actions/reference/security/securely-using-pull_request_target).
`guard` never checks out or runs the pull request's code and has a read-only token.

## 5. Protect `main` with a ruleset (3 min)

**Settings → Rules → Rulesets → New branch ruleset**:

| Setting | Value |
|---|---|
| Name | `Protect main` |
| Enforcement status | Active |
| Bypass list | empty |
| Target branches | Default branch |
| Restrict deletions | on |
| Block force pushes | on |
| Require a pull request before merging | on — **0** required approvals, **require conversation resolution** on, allowed merge method **Squash** only |
| Require status checks to pass | on — `ci` and `guard`, both from **GitHub Actions** |

Why 0 approvals: agents act under your account, and GitHub doesn't let anyone approve
their own pull request. Instead, open 🔴 reviewer threads block the merge through
conversation resolution, and you decide by merging. If `ci` or `guard` isn't offered
in the check picker, open any small pull request first so both have run once.

## 6. Create the builder and reviewer runs (4 min)

Each role runs in its own **persistent cloud session**. A scheduled task wakes the
session every two hours, and each wake-up is a new, unattended run. Persistent sessions
are used because the session needs the repository attached: a scheduled task that
starts a fresh session per run can't attach one yet, and its runs then have no GitHub
access (see [issue #27](https://github.com/soerenlemke/werkbank/issues/27)).

For each role:

1. In [claude.ai/code](https://claude.ai/code), start a new session with your
   repository selected. Name it `Werkbank builder` (or `Werkbank reviewer`).
2. Send this as the first message (replace `<owner>/<repo>`, and `builder` with
   `reviewer` for the reviewer session):

   > This session is the Werkbank builder for `<owner>/<repo>`. It is woken by a
   > scheduled task every two hours. Each wake-up is a new, unattended run: follow
   > `agents/builder.md` from the default branch exactly, from Step 1. Earlier runs in
   > this conversation are only context; GitHub is the source of truth. Now create a
   > scheduled task named "Werkbank builder" that fires into this session with the
   > cron and prompt below, then end your turn without starting a run.

   followed by the schedule and prompt from the table below.

| Role | Schedule (cron, UTC) | Scheduled task prompt |
|---|---|---|
| Builder | `14 */2 * * *` (every 2 hours, at :14) | `Scheduled builder run. This is a new, unattended run: nobody will answer questions. In the repository checkout (<owner>/<repo>), read agents/builder.md from the default branch and follow it exactly, from Step 1. Treat earlier runs in this conversation only as context; GitHub is the source of truth.` |
| Reviewer | `37 1-23/2 * * *` (every 2 hours, at :37 of the odd hours) | `Scheduled reviewer run. This is a new, unattended run: nobody will answer questions. In the repository checkout (<owner>/<repo>), read agents/reviewer.md from the default branch and follow it exactly, from Step 1. Treat earlier runs in this conversation only as context; GitHub is the source of truth.` |

The reviewer runs about 80 minutes after each builder run, so a new pull request gets
its review before the next builder run looks for feedback. Pick other minutes if you
like; avoid `:00`, when most scheduled jobs start. Slower schedules use less of your
plan.

## 7. Check that it works

1. Open a small task issue with the **Task** form (for example a one-line docs change),
   give it `size:s` and set `status:ready`.
2. After the next builder run, the issue is `status:in-review` and has a pull request
   from `agent/<n>-…` with `Closes #<n>`.
3. After the next reviewer run, the pull request has a review starting with
   `🔍 Werkbank reviewer`; `ci` and `guard` are green.
4. Resolve or answer the threads, and squash-merge.

If nothing happens, open the builder session in claude.ai/code and read its last run.

## Limits and day-to-day use

- One issue per run, and a 3-hour claim timeout: see the Limits table in
  [`agents/builder.md`](../agents/builder.md#limits). Every run that changed something
  leaves a summary comment with a link to its session. Idle runs post nothing.
- Only you set `status:ready`. Use `human-only` for issues agents must never touch.
- `status:needs-human` means an agent stopped and asks you something. Answer on the
  issue, then move it on with `scripts/issue-state.sh` (for example back to
  `status:in-review` for a pull request the builder should continue).
