---
name: sprint-retro
category: scrum-sprint
description: >
  Prepare a sprint retrospective from the sprint's data: discussion prompts and follow-up.
  Use when the user says "sprint retro", "retrospective prep", "prep the retro", "retro
  prompts", or invokes /sprint-retro. Reads the sprint snapshots and review, checks last
  retro's action items, and keeps every prompt blameless.
codex-short-description: "Data-grounded retro prompts plus last retro's action follow-through"
allowed-tools:
  - Read
  - Write
  - Glob
  - Bash
  - AskUserQuestion
  - Skill
related-skills:
  - sprint-review
  - sprint-snapshot
  - clarity-council
loop-eligible: true
recurrence-hint: on-demand
compatibility: claude-code codex opencode
---

# Sprint Retro Prep

Turns what the sprint's snapshots recorded into a retrospective the team can run: a handful of discussion prompts, each anchored in a data point, and an honest check on whether last retro's actions happened. It prepares the conversation; the team holds it and draws the conclusions.

`sprint-review` reports outcomes *to stakeholders*. This asks the team *why*, for the team.

## Parameters

| Param | Default | Notes |
| :--- | :--- | :--- |
| `Team`, `Inc`, `Sprint` | as `sprint-review` resolves them | config keys in [CONFIG.md](../CONFIG.md) |
| `Format` | `start-stop-continue` | also `4ls` (liked / learned / lacked / longed for), `sailboat` (wind / anchors / rocks / island) |
| `--no-council` | off | skips the blameless-framing pass in Phase 5 |

## Workflow

```text
- [ ] Phase 1: Resolve team, sprint folder, previous sprint folder
- [ ] Phase 2: Gather evidence (trend log, canvases, review, SoS reports, last retro)
- [ ] Phase 3: Find the signals
- [ ] Phase 4: Follow through on last retro's actions
- [ ] Phase 5: Write the prompts
- [ ] Phase 6: Write the retro note
- [ ] Phase 7: Console summary
```

### Phase 1 — Resolve

Same config resolution as `sprint-review` Phase 1, giving `{{output_root}}` (the sprint folder). The **previous sprint folder** is the previous `Sprint <N>` in this INC, or the last sprint of the previous INC.

### Phase 2 — Gather evidence

Read-only. For each source, record *found* or *missing*:

- `{{output_root}}\_snapshots.jsonl`: every row for this sprint, in `snapshot_at` order.
- The persisted canvases in `{{output_root}}` (`start`, `week N`, `end`): per-ticket status at each point.
- `{{output_root}}\reports\sprint-review.md`: commitment verdict, carry-over, impediments. Take what it states; don't recompute it. If it's missing, suggest the user run `/sprint-review` first, and continue from the snapshots, saying so in the note.
- `{{output_root}}\reports\sos-*.md`: trouble areas raised mid-sprint.
- The previous sprint folder's `reports\sprint-retro.md`: its action items.

**Done when** every source is marked found or missing.

### Phase 3 — Find the signals

Check each pattern against the data and mark it *shown*, *not shown*, or *no data*. Use velocity-relevant numbers, as `sprint-review` does (in-review overhead excluded).

- **Late loading**: more than half of the sprint's done points landed in its last fifth (from `by_status.done.points` across the trend rows).
- **Scope churn**: points added beyond the wedge, or added after the sprint midpoint.
- **Repeat carry-over**: a ticket carried over again that was already on the previous sprint's carry-over list.
- **Review queue**: a ticket in In Review on two or more consecutive canvases.
- **Stalled work**: a ticket In Progress with no status change across two or more consecutive canvases.
- **Commitment against trend**: this sprint's commitment ratio next to the trailing sprints'.
- **Warnings that came true**: a mid-sprint SoS trouble area that ended as carry-over.
- **What went well**: a commitment met, an impediment cleared, a trend that improved.

Each shown signal records the number, the file and row it came from, and the tickets as `JIRA:KEY`. Signals describe the system; leave per-person counts out.

**Done when** every pattern carries a mark.

### Phase 4 — Follow through

For each action item in last retro's note: *done*, *not done*, or *can't tell*, with the evidence. *Can't tell* is a fair answer; it becomes a question for the room.

### Phase 5 — Write the prompts

Pick up to five shown signals, strongest first, plus at least one *what went well*. For each, write one prompt in the format's bucket: the data point, then an open question about how the work flowed. For example: *"62% of done points landed in the last two days (trend log, rows 9–10). What made work hard to finish earlier?"*

Unless `--no-council`, run `clarity-council` in single mode with the `scrum-master` lens: check that each prompt is blameless, open, and answerable by the team, and rewrite any that fail.

### Phase 6 — Write the retro note

Write `{{output_root}}\reports\sprint-retro.md` from [TEMPLATE.md](TEMPLATE.md). If it exists, ask before overwriting, as the sprint siblings do.

### Phase 7 — Console summary

Print the team and sprint, the number of signals shown and of last retro's actions done, missing sources, and a link to the note.

## Rules

- **Read-only** on Jira, snapshots, canvases and reports; the retro note is the only write.
- **Prompts, not conclusions.** The note asks; the team answers.
- **Blameless.** No names attached to a problem, no per-person metrics.
- **Every number cites its source.** Missing data is stated, never filled in.

## Quality Loop

If two or more fail, revise and re-check; at most two passes.

- Every prompt opens with a number and its source.
- No prompt names or implies a person.
- At least one prompt covers what went well.
- Every action item from last retro has a status and evidence.
- Missing sources are listed in the note.

<!-- self-evolve:start -->
## Self-Evolve Loop
Journal `~/.ink-and-agency/learnings/sprint-retro.md` (or workspace-local `.ink-and-agency/` where the sandbox confines writes). Read it first; append what the run taught — [SELF-EVOLVE.md](../SELF-EVOLVE.md).
<!-- self-evolve:end -->
