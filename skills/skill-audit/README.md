# Skill Audit

Audits a skill pack as one system. Each skill can be well-formed on its own and the pack can still be broken where skills meet: a caller passes a flag the callee never defined, cites "step 9" of a skill that numbers its steps two ways, or calls a skill the model isn't allowed to reach. Two skills that load in the same run can also give opposite orders. This skill finds those joints, quotes them, and writes a report. It changes nothing.

## Why this exists

A lint catches what one file gets wrong: a missing field, a dead link, an unknown skill name. It can't catch two skills that disagree, a README whose sample output has drifted from its skill, or an orchestrator relying on a flag that doesn't exist. Those take reading the pack as a whole. This pack learned that from a prompt audit that turned up exactly that class of bug: contracts, contradictions, mirrors, stale specifics. This skill is that audit's procedure, made repeatable.

It separates what's mechanically wrong (fix it) from what's a **decision**, where two texts disagree and only the owner knows which one is intended. Decisions come out as one-line questions, so they can be answered in one sitting.

## Triggers

User-invoked only: type `/skill-audit` (optionally with a folder or a list of skills). The model won't start it on its own; an audit is a maintenance pass you choose to run.

## What it does

1. Runs the pack's lint, if it has one, and carries the findings over.
2. Builds an inventory of every skill: invocation mode, triggers, what it calls and how, what it offers and expects, config keys, absolute rules.
3. Runs eight cross-checks: call contracts, reachability, contradictions, trigger collisions, mirrors, stale specifics, host coupling, dead companions (checking git history before calling a file deleted).
4. Classifies each finding as Wiring, Decision or Portability.
5. Writes `skill-audit-<date>.md` from [REPORT.md](REPORT.md).

### Inputs

- **Scope:** optional; defaults to `skills/` in the current repository.

### Outputs

- One report file: decisions for the owner, findings by kind with `file:line` and quotes, a hit count per check, and what wasn't verified.

### External systems used

- None. It reads files and git history.

## How to use it

```text
You: /skill-audit

Skill: Lint: 0 errors, 2 warnings (carried over). 83 skills in scope; read SKILL.md, siblings, READMEs.
       Checks: contracts 3 · reachability 0 · contradictions 1 · triggers 1 · mirrors 4 ·
       specifics 2 · host coupling 5 · dead companions 1.
       Decisions for you: 2 (D1: may a rebase be aborted? D2: which skill owns "standup prep"?).
       Report: skill-audit-2026-12-21.md
```

Hand the report to a fresh session to fix. The IDs stay stable so the fixer can report back per item.

## It's working if

- Every finding quotes the text and gives `file:line`.
- Disagreements come out as questions for you, not as silent fixes in one direction.
- The checks table lists all eight, including the ones with zero hits.
- *Not verified* names concrete things (a tool it couldn't confirm exists, a file it didn't read). An empty section is a red flag.
- Your working tree is unchanged apart from the report file.

## Anti-patterns

- ❌ **Running it instead of the lint.** The lint is cheaper and catches the mechanical class on every commit; this is for the joints.
- ❌ **Letting it fix as it goes.** Report first. A contradiction fixed in the wrong direction is worse than one left open.
- ❌ **Judging wording by one host.** A line that's dead weight on one model may be doing work on another. Report it as a question, not a defect.

## Related skills

- **[writing-for-agents](../writing-for-agents/)**: the reference to apply when rewording what the audit found.
- **[skill-create](../skill-create/)**: when a finding is really a missing skill.

## Files

- **[SKILL.md](SKILL.md)**: skill entry point (inventory, eight checks, classification)
- **[REPORT.md](REPORT.md)**: the report's shape
