# Spec format

A spec describes **what** to build and **how we will know it works** — precisely enough
that an agent can split it into tasks and build them without asking questions.

- One file per spec: `specs/NNNN-short-slug.md` (4-digit, increasing number).
- Start from [`specs/_template.md`](../specs/_template.md).
- A spec is approved when its PR is merged. Changes to an approved spec go through a PR too.

## What makes a good spec

| Do | Don't |
|---|---|
| Describe the problem and who has it | Jump straight to a solution |
| Write acceptance criteria that can be checked by a test or a clear manual step | "Should be fast", "nice UX" |
| Say explicitly what is out of scope | Leave the edges open |
| Name the open questions | Hide uncertainty |
| Split into tasks of `size:s` / `size:m` | One giant task |

## Acceptance criteria style

Use **Given / When / Then** or plain checkable statements:

```
- [ ] Given an issue labelled `status:ready`, when the workflow runs,
      then a branch `agent/<n>-<slug>` and a draft PR exist within 30 minutes.
- [ ] The PR body contains `Closes #<n>`.
```

## Spec status

Set in the spec's front matter:

- `draft` — being written, not approved
- `approved` — merged, tasks may be created
- `done` — all tasks closed
- `superseded` — replaced by another spec (link it)
