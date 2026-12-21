# Sprint Retro

Prepares a sprint retrospective from what the sprint's snapshots actually recorded. You get a short set of discussion prompts, each opening with a number and where it came from, plus an honest status for every action item the team agreed last retro. It writes one note into the sprint folder. It doesn't run the meeting or decide what the team should change.

## Why this exists

Retros drift toward whatever the loudest memory in the room is, and action items quietly evaporate between sprints. The sprint skills already capture the evidence: a trend row per snapshot, canvases at start, weekly and end, a sprint review, scrum-of-scrums reports. This skill reads that evidence back as questions ("62% of done points landed in the last two days. What made work hard to finish earlier?") and puts last retro's commitments on the table before new ones get made.

It's blameless by construction: signals describe how work flowed, never who did what. An optional council pass rewrites any prompt that points at a person.

## Triggers

- Saying any of these in chat:
  - "sprint retro" / "prep the retro"
  - "retrospective prep" / "retro prompts"
- Running the slash command: `/sprint-retro` (with an optional team, `--inc`, `--sprint`, `--format`)

## What it does

1. Resolves the team and sprint folder the same way `sprint-review` does, plus the previous sprint's folder.
2. Gathers the trend log, the persisted canvases, the sprint review, SoS reports, and last retro's note, marking each found or missing.
3. Checks a fixed set of patterns: late loading, scope churn, repeat carry-over, review queue, stalled work, commitment against trend, mid-sprint warnings that came true, and what went well.
4. Gives each of last retro's actions a status of done, not done or can't tell, with evidence.
5. Writes up to five prompts plus at least one positive, in your chosen format (start/stop/continue, 4Ls, sailboat), and checks them for blameless framing.
6. Writes `reports/sprint-retro.md` with an empty actions table for the team to fill in. Next sprint reads it back.

### Inputs

- **Team / INC / sprint:** resolved as in the other sprint skills; see [CONFIG.md](../CONFIG.md).
- **Format:** optional, default `start-stop-continue`.

### Outputs

- `{{output_root}}/reports/sprint-retro.md`, from [TEMPLATE.md](TEMPLATE.md).
- A console summary.

### External systems used

- The Obsidian vault only. It reads what `sprint-snapshot`, `sprint-review` and `sprint-sos-report` wrote. No Jira calls.

## How to use it

```text
You: /sprint-retro

Skill: Aurora, INC 28, Sprint 2. Sources: trend log ✓, canvases ✓ (start, week 1, week 2, end),
       sprint-review ✓, SoS ✓ (2), last retro ✓.
       Signals shown: late loading, review queue, repeat carry-over, what went well.
       Last retro's actions: 2 done, 1 not done, 1 can't tell.
       Saved: [sprint-retro.md](Scrum Teams/Aurora/Scrum 📅/INC 28/Sprint 2/reports/sprint-retro.md)
```

Run `/sprint-review` first when you can. The retro reuses its commitment and carry-over numbers instead of recomputing them.

## It's working if

- Every prompt opens with a number and names the file it came from.
- No prompt names a person or ranks anyone. A prompt that does means the council pass was skipped or failed.
- Last retro's actions each have a status, and *can't tell* shows up when the data really can't tell.
- Missing sources are listed in the note's frontmatter, not papered over.
- The *Actions from this retro* table is empty when the note is written.

## Anti-patterns

- ❌ **Reading the prompts as findings.** They're questions with evidence attached. The team may know why the numbers look that way.
- ❌ **Running it before the sprint's end snapshot.** Late loading and carry-over need the end of the sprint to mean anything.
- ❌ **Using it for per-person performance.** The skill leaves per-member data out on purpose.

## Related skills

- **[sprint-review](../sprint-review/)**: the stakeholder report; run it first.
- **[sprint-snapshot](../sprint-snapshot/)**: writes the trend log and canvases this reads.
- **[sprint-sos-report](../sprint-sos-report/)**: mid-sprint trouble areas, checked against how the sprint ended.
- **[clarity-council](../clarity-council/)**: the blameless-framing pass.

## Files

- **[SKILL.md](SKILL.md)**: skill entry point (sources, signals, follow-through, prompts)
- **[TEMPLATE.md](TEMPLATE.md)**: the retro note's shape
