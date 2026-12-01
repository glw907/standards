# Clear the pressure language and old history from five plugin skills

## Brief

The December prompt audits of the standards plugin found a handful of lines written for older
models. They shout a rule in capitals, push with "be aggressive", cap a reply at a word count, or
explain a process that was retired. Current models overreact to that kind of push and gain nothing
from the history. Every finding sits in a skill a session loads often. This design removes or
rewrites seven passages and the em dashes in one agent. No rule changes. Approving it starts one task
with a pull request and a rerun of the `brainstorming` evaluation.

## Gap

All paths are under `plugins/standards/`.

| Row | File and line | What it says | Change |
| --- | --- | --- | --- |
| 1 (H1) | `skills/receiving-code-review/SKILL.md:29-32` | A `**NEVER:**` list, with "(explicit instruction-file violation)", which points at a file this repo doesn't have | Replace the list and its parenthetical with one line: don't open with praise or agreement, and don't say you'll implement before you verify. The `INSTEAD:` list stays. |
| 2 (H2) | `skills/receiving-code-review/SKILL.md:143-151` | "❌ ANY gratitude expression" and "DELETE IT" | Delete both lines. Keep "The code itself shows you heard the feedback." |
| 3 (H3) | `skills/design-refinement/SKILL.md:93-95` | A sentence on why the retired shape "failed its cold trial" | Delete it. |
| 4 (M2) | `skills/design-refinement/SKILL.md:104-107` | "per-tweak diff review is exactly the ceremony the owner banned" | End the sentence at the cost reason before it. |
| 5 (M1) | `skills/visual-fidelity/SKILL.md:18-19` | "(be aggressive about reviewing the original and matching all features and content)" | Delete the parenthetical. |
| 6 (M3) | `skills/brainstorming/SKILL.md:100` | "Keep it under about 150 words." | "Keep it short: the list that follows, with a sentence or two for each part." |
| 7 | `skills/bubbletea-design/SKILL.md:12` | "Never guess." | Delete it. Lines 222-225 give the real rule: run the binary before reasoning about layout. |
| 8 | `agents/visual-verifier.md:3, 15, 29, 40` | Four em dashes | A colon, a comma, or a period, as each sentence needs. |

`THIRD-PARTY-NOTICES:109-112` lists `receiving-code-review` as a copy of obra/superpowers at
`bb92a7774141`. Rows 1 and 2 change that copy, so the notice gains a "Modified:" line.

## Evidence

- Claude Code best practices, under old advice: "Add IMPORTANT or ALL CAPS to instructions Claude
  keeps missing | Older models sometimes needed the emphasis. Current ones follow a plainly worded
  line, and piling on emphasis mostly makes Claude over-apply the rule."
  (<https://code.claude.com/docs/en/best-practices>)
- Skill authoring best practices: "Don't include information that will become outdated"
  (<https://platform.claude.com/docs/en/agents-and-tools/agent-skills/best-practices>). The two
  `design-refinement` rows are history of that kind.
- The standards audit graded rows 1-3 high confidence and rows 4-6 medium; its finding IDs are in the Row column. The `brainstorming`
  skill has an evaluation, so row 6 lands only if the rerun holds.

## Proposed change

1. Apply the eight rows and the notice line in one commit.
2. Rerun the `brainstorming` evaluation with `scripts/run-evals.sh` before the pull request. If it
   drops, leave row 6 out and say so under `## Decisions`.
3. Run the repo's gate.

The other reading is to rewrite `receiving-code-review`'s pseudo-code steps and drop its other
upstream references, as the workstation audit suggested. That turns a vendored copy into a fork the
plugin then owns. This design keeps to the two rows that the audits graded as pressure.

## Audit findings taken

Standards audit H1, H2, H3, M1, M2, and M3, and its em-dash and notice flags. Workstation audit
plugin findings 1, 5, and 6. Workstation findings 2-4, the rest of the `receiving-code-review`
rewrite, stay out for that reason. Standards L1-L5 stay as the audit advised. The `tui-design`
finding stays report only because that plugin is third-party.
