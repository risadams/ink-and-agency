# PR Draft

Drafts a pull request (GitHub) or merge request (GitLab) description from what the branch actually contains: the commits, the diff, and the ticket behind them. The result is a **reviewer's map**: why the change exists, what it does in behavioural terms, how it was verified, what could bite on merge, and where to start reading.

## Why this exists

PR descriptions fail in two predictable ways. They restate the file list the reviewer can already see, or they describe the change the author *meant* to make rather than the one on the branch. Both cost the reviewer time, and the second hides gaps. This skill writes from the evidence instead. It names the ticket the why came from, says *not verified* when nothing shows a test run, and checks a fixed list of merge risks (migrations, config, flags, breaking changes, removed symbols, dependency bumps, permissions) rather than trusting memory.

It also closes the pack's **idea → ship** flow for everyone. `implement` builds and `code-review` reviews; until now the step that turns a branch into a reviewable PR lived only in a private skill.

## Triggers

- Saying any of these in chat:
  - "draft a PR" / "write the PR description"
  - "MR description for this branch"
  - "open a pull request"
- Running the slash command: `/pr-draft`
- From `implement`, when its tracking phase is set to draft an MR.

## What it does

1. Pins the range against the base branch and refuses an empty one; asks what to do about uncommitted work.
2. Finds the why: ticket keys in commits or the branch name, a spec you name, or one sentence from you.
3. Reads house style: GitHub or GitLab from the remote, the repo's PR or MR template if there is one, and the title convention from recent history.
4. Builds the description: Why, What changed (behaviour, not files), How it was verified, Risk and rollout, Where to start, Follow-ups.
5. Shows it ready to paste, then offers to write it to a file or open a **draft** PR/MR. It never pushes.

### Inputs

- **Base branch:** optional; defaults to the remote's default branch.
- **Ticket or spec:** optional; found from commits and branch name otherwise.

### Outputs

- A title and description in chat. Optionally a file, or a draft PR/MR once you agree.

### External systems used

- **Git**: commits, diff, remote, history.
- **GitHub / GitLab CLI or tracker tool**: only when you ask it to open the draft.
- **Issue tracker**: to fetch the ticket, when referenced.

## How to use it

```text
You: /pr-draft

Skill: Base: main (origin default). 5 commits, 9 files. Ticket PRJ-1490 (from branch name).
       Template: .github/pull_request_template.md. Titles here use "feat(scope): …".

       feat(export): escape embedded commas in CSV export

       ## Why
       Exports broke in Excel when a field held a comma (PRJ-1490).
       ## What changed
       - Fields containing commas, quotes or newlines are now quoted per RFC 4180.
       - Not in this PR: the ticket's request for a TSV option.
       ## How it was verified
       - New tests: export.test.ts › "quotes fields with embedded commas", "doubles inner quotes".
       ## Risk and rollout
       - None found (no migrations, config, flags, API or dependency changes).
       ## Where to start
       - src/export/csv.ts. Skim: test snapshots under __snapshots__/.

       Write it to a file, or open it as a draft PR? (The branch is pushed.)
```

## It's working if

- Every bullet under *What changed* describes behaviour; none is a bare file name.
- *How it was verified* names real tests from the diff or says *Not verified beyond the existing suite*. It never claims a run you didn't do.
- *Risk and rollout* lists something, or says *None found*. A migration or new env var in the diff that isn't listed there means the run went wrong.
- When the ticket asks for more than the diff delivers, *Not in this PR:* says what's missing.
- It asks before opening anything, and doesn't push.

## Anti-patterns

- ❌ **Using it to describe work that isn't committed.** It reads the branch, so commit first or accept the *uncommitted* marker.
- ❌ **Skipping the why.** If no ticket is referenced, give it one sentence; a PR without a reason gets reviewed as a diff.
- ❌ **Treating *None found* as a guarantee.** It means the fixed risk list was checked against the diff, not that the change is safe.

## Related skills

- **[code-review](../code-review/)**: review the working diff before drafting the PR.
- **[implement](../implement/)**: its tracking phase hands MR drafting to this skill.
- **[branch-rebase](../branch-rebase/)**: bring the branch up to date before you open the PR.

## Files

- **[SKILL.md](SKILL.md)**: skill entry point (range, why, house style, reviewer's map, delivery)
