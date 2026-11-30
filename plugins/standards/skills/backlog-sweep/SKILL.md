---
name: backlog-sweep
description: >-
  Grounds each open backlog item in the current code and gives it a verdict: fold, keep, done,
  duplicate, reword, or drop. Use when the user asks to sweep, groom, or clean up a backlog, or asks
  what in it still matters. Not for filing an item (that is log-issue).
---

# Backlog sweep

An item earns nothing by having been filed. Agents file most items as side findings, so a
backlog collects items of uneven value, and a past agent's item may not be worth doing. Each
sweep asks whether an item still deserves doing at all, and drop is as ordinary a verdict as fold.

## The two sweeps

- **Scoped, at every spec's design.** The items under the milestone the spec closes (its `###`
  under `## Milestones`), the items tagged with the spec's initiative, each `## On touch` item
  whose path the spec's files match, and the items that name a file the spec will change. Only
  these can fold. The spec lists the verdicts, and approving the spec approves the backlog edits,
  which the planning session lands that day.
- **Full, on request or when due.** A full sweep is due when `check-backlog --due` prints an item:
  an `## Unplaced` item whose newest date mark (filed, `swept`, or `renumbered from`) is more than
  30 days old, or that carries no date. It sweeps `## Unplaced` first, then every other open item,
  oldest unswept first, at most 40 per run. It runs as a separate session, never beside a scoped
  sweep: a spec whose design finds one due names it in one line for the user. A full sweep folds
  nothing. It goes to the user as a triage list, one row per item, with a proposed disposition of
  `defer` for keep and reword and `drop` for drop, done, and duplicate.

Inactivity is never a reason to drop: Next.js's issue sweep found "inactivity turned out to be a
poor stand-in for relevance" (<https://nextjs.org/blog/how-we-closed-1500-github-issues>).

## The dispatch

One read-only subagent per repo (tools Read, Grep, Glob, and Bash
for `git log` and `git show`). Best practices for Claude Code
(<https://code.claude.com/docs/en/best-practices>): "A fresh reviewer does help". The prompt
carries the backlog path (the project's backlog file),
the commit it reads, the sweep's scope, and for a scoped sweep the spec's path and the files the
spec changes. It reads only list items under the open sections, never `## Won't do`, a roadmap, or a plan
section, and it proposes no item that restates a `## Won't do` entry.

For each item it returns the mechanism as it stands at file:line, one verdict, a one-sentence
reason, for a keep the placement it proposes, and for a fold the fix shape and a size in minutes.

| Verdict | Means | Needs |
| --- | --- | --- |
| `fold` | The spec does it | It lives in lines the spec already rewrites, at the spec's risk class |
| `keep` | Real and worth doing, not now | The mechanism still holds, and a placement: `now`, `milestone <name>`, ``on touch `<path>` ``, `trigger <event>`, or `unplaced` |
| `reword` | Partly fixed or misdescribed | The item cut to what is left |
| `done` | Already fixed | The commit or file:line that fixed it |
| `duplicate` | Another item covers it | The item it merges into |
| `drop` | Not worth doing, or no longer true | The strongest case for keeping it, stated and answered |

The fold bar has no "small and cheap" branch. Several small folds break an estimate, and a fold
from outside the spec's files brings scope the design never priced. Nothing folds into a spec that touches
auth or data code unless it is already in the spec's files.

## Landing the verdicts

The session that ran the sweep edits the backlog in one commit:

- `keep` gains ` *(swept YYYY-MM-DD)*` on its first line, replacing an older stamp, and moves to
  the section its placement names, with its `Placement:` line rewritten to match. The stamp
  restarts the item's 30 days under `--due`.
- `reword` replaces the item's text and gains the stamp.
- `done` and `duplicate` move to the top of `BACKLOG-ARCHIVE.md` as closed items, their
  `Placement:` line replaced by `Done: <proof>` or `Done: duplicate of <item>`.
- `drop` moves to `## Won't do` as `- **#N** <item>: <reason> (<owner>, YYYY-MM-DD)`, with no
  checkbox and no placement, once the user has approved it. It is a standing ruling, never a
  queue: a sweep skips it, nothing restating an entry is filed, and only the user reopens one, by
  moving it back. Drupal's triage docs define the same state: "Closed (won't
  fix)" is a maintainer's decision not to fix an issue, and it may stand even though the issue is valid
  (<https://www.drupal.org/community-initiatives/bug-smash-initiative/issue-queue-triage-intro-and-comment-templates>).
- `fold` stays open until the spec's task closes it.

`check-backlog` prints `ok` before the commit. Inside a task the commit rides the task's branch.
Outside one it is a direct change once the user has approved the triage.

In a repo that hasn't adopted (no `BACKLOG-ARCHIVE.md`), `done` and `duplicate` move to its
`## Done` section, and a keep's placement goes on its `Placement:` line where it stands.
