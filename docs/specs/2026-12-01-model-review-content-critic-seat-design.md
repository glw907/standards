# Name the content critic's model and effort as a judgment seat

## Brief

The `content-draft` skill sends each site draft to a fresh critic that judges its voice and checks
its claims. The skill puts that critic on Sonnet. The workstation's rule puts judgment on Opus
and keeps Sonnet for reads, searches, and mechanical edits. The skill also names no effort, which
the same rule asks of every dispatch. This design moves the critic to Opus at `medium`. It is your
call because it changes what each draft costs. Approving it starts one task with a pull request.

## Gap

`plugins/standards/skills/content-draft/SKILL.md:42-43` dispatches the critic as "general-purpose
with `model: sonnet`, since it has no frontmatter pin and would otherwise inherit the main-loop
model". The reason given is sound, since an unpinned dispatch inherits the session's model. The
choice of Sonnet isn't argued. The critic's two jobs are to list the sentences that read as
machine-written and to doubt the draft's claims. Both are judgment.

## Evidence

- The workstation `CLAUDE.md`: "Every dispatch names a model and an effort (Sonnet for reads,
  searches, and mechanical edits; Opus for judgment)."
- Effort page: Opus 5.5 "supports all five effort levels, and `medium` is the default"
  (<https://platform.claude.com/docs/en/build-with-claude/effort>). The plugin's reviewer agents
  pin `medium`, all but the auth and security reviewer, so the critic would match them.
- The standards audit flagged this line as a conflict with that rule and left it out of its diff,
  because a seat choice is a policy call.

## Proposed change

1. Change the dispatch to "general-purpose with `model: opus` and `effort: medium`". Keep the reason
   for naming a model, and keep the rest of the step.
2. Run the repo's gate.

The other reading is to keep Sonnet and add `effort: medium`, then record that a content critic is a
read, not a judgment. That costs less per draft. Nothing measured says Sonnet's critique is worse,
so this is a choice between cost and the rule.

## Audit findings taken

The standards audit's flag on `content-draft/SKILL.md:42-43`.
