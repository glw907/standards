---
name: log-issue
description: >-
  Quick-logs a bug, feature, or improvement to the project backlog. Use when the user says "log
  issue", "track this", "add to backlog", or "note this for later", or notices a problem during
  other work and wants it recorded rather than fixed now.
---

# Log Issue

Quickly capture a bug, feature request, or improvement idea to the project's
backlog file (`backlog_path` in the config, `BACKLOG.md` by default). Infer what you can from context; prompt for anything missing.
The goal is to get the idea written down in under 10 seconds of user effort.

The backlog is sorted by when work happens. Each open item ends with one `Placement:` line, and
the placement names the section it sits in. `check-backlog`, in this plugin's `bin/`, holds that
grammar in every gate, so an item filed out of form fails the next task's gate.

---

## Step 1: Find or create project config

Look for `.claude/project-tracking.json` in the project root.

### Config exists and backlog file exists

Read the config, read the backlog file, proceed to Step 2.

```json
{
  "backlog_path": "BACKLOG.md",
  "domains": ["ops-dashboard", "website", "handbook"]
}
```

A leftover `default_priority` key is ignored. Leave it in place.

### Config sets `"backlog": false`

The repo keeps no backlog. Create no file, say so in one line, and stop. Offer to put the idea in
the plan instead.

### Config exists but backlog file is missing

Do not create it unasked. Ask: "The configured backlog `<backlog_path>` does not exist. Create it?"
On yes, create both files from the templates in Step 4 and proceed to Step 2; on no, stop.

### No questions: a session filing a follow-up

A session filing a follow-up from a task or a review asks nothing, in a repo with no backlog too,
and skips Step 2's "OK?" confirmation. It writes `.claude/project-tracking.json` with the defaults
(`BACKLOG.md` and the repo's name as its one domain) only where that file is missing, and uses an
existing config as it stands. It creates `BACKLOG.md` and `BACKLOG-ARCHIVE.md` from the Step 4
templates where the backlog is missing, and files the item with the placement `unplaced`.

### Config missing or backlog file isn't in the expected format

A `BACKLOG.md` with no `BACKLOG-ARCHIVE.md` beside it is in the expected format: it belongs to a
repo that hasn't adopted (Step 4), and setup leaves it alone. This is first-run setup for an
interactive request. Ask the user these questions in a single message:

1. **Backlog location:** "Where should the backlog file live? (default: `BACKLOG.md`
   at project root)"
2. **Domains:** "What are the main work areas for this project? These become tags
   for categorizing issues. Examples: `frontend`, `backend`, `api`, `infra`, `docs`"

After the user answers:

1. Create `.claude/project-tracking.json` with their answers (create `.claude/` if needed)
2. Create the backlog file and `BACKLOG-ARCHIVE.md` beside it from the templates in Step 4
3. Confirm: "Created backlog config, `BACKLOG.md`, and `BACKLOG-ARCHIVE.md`. Ready to log issues."
4. If the user triggered this skill with an issue to log, continue to Step 2 with
   that issue. Don't make them repeat it.

### Config validation

The config is valid if it has:
- `backlog_path`: string, path to the backlog file relative to project root
- `domains`: array of strings, at least one entry

If any field is missing or malformed, prompt the user for just the broken fields
rather than re-running the full setup.

## Step 2: Gather issue details

Extract what you can from the user's message and current context. You need:

| Field | Required | How to get it |
|-------|----------|---------------|
| **Title** | Yes | Concise, imperative phrasing from the user's description ("Fix modal close on mobile") |
| **Type** | Yes | `bug`, `feature`, or `improvement`; infer from language, confirm if ambiguous |
| **Domain** | Yes | Match against config domains; infer from open files or what the user is working on |
| **Placement** | Yes | When the work happens, from the vocabulary in Step 4; `unplaced` when nothing asks |
| **Description** | No | One or two sentences of context if the title isn't self-explanatory |
| **Initiative** | No | Link to a larger effort this issue serves, if any (tag as `#initiative:<id>`) |
| **Related files** | No | Include if obvious from context (e.g., the file being edited when the issue was noticed) |

Ask for a placement only when the user's words leave it open and the item is plainly not
`unplaced`. A live defect is `now`; work a planned milestone owns is `milestone <name>`; a fix
that should ride the next change to one file or folder is `on touch`; work that waits on an event
is `trigger`. Anything else is `unplaced`, and the next full sweep places it.

A session filing without asking (a task follow-up, a review finding) files only an item that names
its mechanism (a file:line or a reproducible symptom) and what goes wrong if it is left alone, and
only after checking the backlog for an item that already covers it, and never restates a
`## Won't do` entry: those are the user's rulings (`backlog-sweep`, "Landing the verdicts"). It adds the task or PR that
found it to the description. An item that clears none of these goes in the PR body instead, so
the `backlog-sweep` skill is not left to drop it later.

If the user gave enough information to fill everything, confirm the entry in one message
rather than prompting field by field:

> Logging: **#4** `#bug` `#ops-dashboard` Fix modal close on mobile, placement `now`
> OK?

If key fields are missing (especially domain or type), ask in one prompt:

> Got it. Quick question: is this a bug or a feature? And which area: ops-dashboard, website, or handbook?

## Step 3: Assign an issue number

Run `check-backlog --next-id` from the repo root. It prints one more than the highest id in
`BACKLOG.md` and `BACKLOG-ARCHIVE.md`, read from the working tree and from every local and
remote-tracking branch, so an id another branch already filed is not reused. It fetches nothing.

When `check-backlog` is not on `$PATH`, read both files and take one more than the highest
`**#N**` that leads an item. If the backlog is empty, start at 1.

## Step 4: Add to backlog

### File templates

A new backlog starts with the five sections, in this order:

```markdown
# BACKLOG

> Project issue tracker, grouped by when work happens. `/log-issue` files an item and
> `standards:backlog-sweep` checks it against the code. Closed items are in `BACKLOG-ARCHIVE.md`.
>
> Every open item ends with one `Placement:` line that matches its section: `now`, `milestone
> <name>`, `on touch <path>`, `trigger <event>`, or `unplaced`. File a new item under `## Unplaced`
> unless its placement is plain, and number it past the highest id here and in the archive. Close
> an item by moving it to the top of `BACKLOG-ARCHIVE.md`.

## Now

## Milestones

In the order they run. A milestone's spec sweeps its items at design.

## On touch

Each item fires when a task changes the path it names, or when the event it names happens.

## Unplaced

Swept first. Each sweep places these items or drops them.

## Won't do
```

The archive beside it starts with its header alone. Its presence marks the repo as adopted:

```markdown
# Backlog archive

> Closed items from `BACKLOG.md`, newest first. A closed item moves here from the backlog.
```

### An item

```markdown
- [ ] **#12** Fix modal close on mobile `#bug` `#ops-dashboard` *(2026-03-22)*
  editPersonModal doesn't dismiss on phone viewports. `ops/src/templates/people.js`
  Placement: now.
```

- **First line**: `- [ ] **#N** Title text \`#type\` \`#domain\` *(YYYY-MM-DD)*`, with an optional
  `\`#initiative:<id>\`` tag before the date.
- **Detail lines**: indented two spaces, below the first line.
- **Last line**: one indented `Placement:` line, and no other `Placement:` line in the item.
- **New items**: add at the top of their section, most recent first.

### Placements and their sections

| Placement | Files under |
| --- | --- |
| `now` | `## Now` |
| `milestone <name>` | The `###` under `## Milestones` whose text is exactly `<name>` |
| ``on touch `<path>` `` | `## On touch`. One path from the repo root, in code marks, that exists today; a trailing slash marks a directory |
| `trigger <event>` | `## On touch` |
| `unplaced` | `## Unplaced` |

A milestone is named twice: once in the ordered list under `## Milestones`, in its run order, and
once as its `###`. File under a milestone only when both exist; otherwise file the item as
`unplaced` and say which milestone it may belong to in its detail line. Never add an item under
`## Won't do`; only a sweep's approved drop goes there.

### A repo that hasn't adopted

A repo with `BACKLOG.md` but no `BACKLOG-ARCHIVE.md` still uses its older sections. File the item,
with its `Placement:` line, at the top of the first section in the file, and leave the rest of the
file alone. Its adoption task sorts the file into the five sections.

## Step 5: Confirm

Tell the user what was logged, briefly:

> Logged **#12** `#bug` `#ops-dashboard`: Fix modal close on mobile, placement `now`

## Step 6: Commit

Run `check-backlog` from the repo root before committing; it prints `ok`, `not adopted`, or
the faults to fix. Then commit the backlog files alone:

```bash
git add BACKLOG.md BACKLOG-ARCHIVE.md && git commit -m "Backlog: [brief description of change]"
```

Inside a task, the commit rides the task's branch and its PR. Outside one, follow the project's
own rule for direct changes to the default branch.

Use a short commit message like "Backlog: add #26 ops max-width" or "Backlog: close #3".

## Closing issues

When the user says "close issue #3", "mark #3 done", or similar:

1. Cut the item (its first line and every detail line) from `BACKLOG.md`.
2. Change `- [ ]` to `- [x]` and append the completion date: `*(2026-03-22 → 2026-03-25)*`.
3. Replace its `Placement:` line with `Done: <proof>`, naming the commit, PR, or file:line that
   closed it.
4. Insert it at the top of `BACKLOG-ARCHIVE.md`, just below the header.
5. Confirm: "Closed **#3**: Fix modal close on mobile"

In a repo that hasn't adopted, move the item to its `## Done` section instead.

## Changing placement

When the user says "do #2 now" or "move #3 to the beta milestone":

1. Move the item to the section its new placement names.
2. Rewrite its `Placement:` line to match.
3. Confirm the change.

## Adding a domain

When the user references a domain that isn't in the config:

1. Ask: "That domain isn't in the config yet. Add `new-domain` to the list?"
2. If yes, update `.claude/project-tracking.json`

---

## Notes

- Friction goes to the backlog of the repo that owns the fix, filed there from whichever repo met
  it. No repo keeps a separate friction log.
- The backlog lives at `backlog_path`, by default `BACKLOG.md` at the project root (alongside
  `README.md`) so anyone browsing the repo finds it. Commit it to git.
- This is a quick capture tool, not a project management system. If an issue
  needs detailed specs, create a separate document and link to it from the
  issue's detail line.
- If the user is in the middle of other work and mentions something in passing
  ("oh we should also fix X"), offer to log it rather than switching context.
