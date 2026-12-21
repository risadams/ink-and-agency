---
name: skill-audit
category: meta-orchestration
description: Audit a skill pack as one system — calls that don't resolve, contradictions between skills, drifted copies — and report findings and owner decisions without changing anything.
codex-short-description: "Audit a skill pack for broken calls, contradictions, drifted copies"
disable-model-invocation: true
allowed-tools:
  - Read
  - Glob
  - Grep
  - Bash
  - Write
related-skills:
  - writing-for-agents
  - skill-create
loop-eligible: false
compatibility: claude-code codex opencode
---

# Skill Audit

Reads a set of skills as one system and reports where it doesn't hold together. A linter checks each file on its own; this checks the **joints**: what one skill tells the model about another, and whether the other agrees.

It's report-only. Fixing is a separate step, and contradictions are the owner's to settle.

## Scope

Default: the `skills/` folder of the current repository; the user may name another folder or a subset. Read every `SKILL.md` in scope in full, plus each sibling file and `README.md` it points to. If the pack has a mechanical lint (in this pack, `scripts/lint-skills.ps1`), run it first and carry its findings into the report as given. Don't re-derive them.

## 1. Inventory

For every skill in scope, record in a scratch table (not the report):

- invocation: model-invoked, or user-invoked (`disable-model-invocation: true`);
- trigger phrases in its description;
- the skills it calls, and how: invokes, delegates to, or suggests to the user;
- the flags, parameters, step names, and artifacts it **offers**;
- the flags, step names, and artifacts it **expects** from other skills;
- the config keys it reads;
- its absolute rules ("never", "always", "must") and the action each governs.

**Done when** every skill in scope has a row.

## 2. Cross-check

Run each check over the whole inventory. Record every hit with `file:line` and the quoted text.

1. **Call contracts**: every flag, parameter, step, or artifact a caller expects, the callee offers under the same name. A step cited by number is suspect: check it against every numbering scheme the callee has.
2. **Reachability**: a step that has the model call a user-invoked skill cannot run.
3. **Contradictions**: two absolute rules on the same action that can load in one run (caller and callee, or two skills sharing a trigger), or one skill disagreeing with itself (a checklist against its body, a number stated twice).
4. **Trigger collisions**: one phrase in two descriptions.
5. **Mirrors**: a README, example, or sample output that restates the skill and has drifted from it (defaults, step counts, persona lists, flags).
6. **Stale specifics**: values that belong to one person, machine, instance, or date, such as paths, team names, ids, dated anecdotes, or people's names.
7. **Host coupling**: a host mechanism named where intent would do (a tool name, a memory-file layout), in a pack that claims more than one host.
8. **Dead companions**: a file, skill, or section that is referenced and absent. Before calling one deleted, check history: `git log --oneline --diff-filter=D -- '*<name>*'`.

**Done when** each check has run over every skill. The report says so per check, including checks with no hits.

## 3. Classify

Give each finding one kind:

- **Wiring**: wrong on its face; the fix is mechanical.
- **Decision**: two texts disagree, and the smaller edit is no evidence of which one is intended. Write the owner a question that can be answered in one line, and list the findings it blocks.
- **Portability**: it works for the author and breaks elsewhere.

Evidence of intent (the owner's own commit message, a doc that states the rule) turns a Decision into Wiring. Cite that evidence.

## 4. Report

Write `skill-audit-<YYYY-MM-DD>.md` in the current directory, or where the user says, from [REPORT.md](REPORT.md), and give the path.

## Rules

- **Quote the text.** A finding without a quote is a hunch.
- **State the gaps.** Name what you didn't read and didn't run; an audit that hides its gaps reads as complete.
- **Change nothing.** The report may propose a fix; the owner applies it.
- **Severity follows reach.** A step the model cannot perform outranks a stale sample output.

## Quality Loop

If two or more fail, revise and re-check; at most two passes.

- Every finding has `file:line` and a quote.
- Every Decision is phrased as a one-line question with the findings it blocks.
- Every check is listed, with its hit count.
- *Not read / not verified* is present and specific.

<!-- self-evolve:start -->
## Self-Evolve Loop
Journal `~/.ink-and-agency/learnings/skill-audit.md` (or workspace-local `.ink-and-agency/` where the sandbox confines writes). Read it first; append what the run taught — [SELF-EVOLVE.md](../SELF-EVOLVE.md).
<!-- self-evolve:end -->
