---
name: pr-draft
category: developer-experience
description: >
  Draft a pull request or merge request description from the branch diff and its ticket.
  Use when the user says "draft a PR", "write the PR description", "MR description", "open
  a pull request", or invokes /pr-draft, and when another skill needs a PR or MR drafted.
  Works on GitHub and GitLab; opening the PR is opt-in.
codex-short-description: "Draft a PR/MR description from the branch diff and its ticket"
allowed-tools:
  - Bash
  - Read
  - Glob
  - Grep
  - AskUserQuestion
related-skills:
  - code-review
  - implement
  - branch-rebase
loop-eligible: false
compatibility: claude-code codex opencode
---

# PR Draft

Write the description a reviewer needs from what the branch actually contains: why it exists, what it changes, how it was verified, and where the risk is. The output is a **reviewer's map** — the shortest route through the change for someone who wasn't there.

## Process

### 1. Pin the range

Base is what the user named, else the remote's default branch (`git symbolic-ref --short refs/remotes/origin/HEAD`, falling back to `main`, then `master`). Capture the commits (`git log --format='%h %s%n%b' <base>..HEAD`) and the shape of the diff (`git diff --stat <base>...HEAD`).

Stop before drafting when the range is empty. When `git status --porcelain` shows uncommitted work, name the files and ask: commit first, draft from committed work only, or include them marked *uncommitted*.

**Done when** the base resolves, the range has commits, and you hold the commit list.

### 2. Find the why

In order: ticket keys or issue references in the commits and branch name (`PRJ-123`, `#45`, `Closes #45`), fetched with whatever tracker tool the host has; a spec or ticket the user names; otherwise ask the user for one sentence. Code shows *what* changed; the why comes from a source.

**Done when** there is a stated reason and you can name its source.

### 3. Read the house style

- **Host** — `git remote get-url origin`: GitHub means a pull request, GitLab a merge request, anything else plain markdown.
- **Template** — `.github/pull_request_template.md`, `.github/PULL_REQUEST_TEMPLATE/*.md`, `docs/pull_request_template.md`, `.gitlab/merge_request_templates/*.md`. A template's headings replace the default sections below; fill every one, and mark a section *no evidence* rather than inventing content.
- **Title convention** — read the last ~20 titles that landed on the base (`git log --first-parent --format=%s <base> -20`): conventional-commit prefix or not, where the ticket key goes, case. Match it.

### 4. Build the reviewer's map

Read the diff commit by commit. Default sections:

- **Why** — one to three sentences, linking the ticket.
- **What changed** — grouped by behaviour a user or caller sees, never a file list; at most seven bullets. When the ticket asks for something the diff doesn't do, add *Not in this PR:* and name it.
- **How it was verified** — tests added or changed, by name; commands you saw run in this session or in CI config. With no evidence, write *Not verified beyond the existing suite.*
- **Risk and rollout** — check each, and list what applies: migrations, config or environment changes, feature flags, breaking API or schema changes, removed public symbols, dependency bumps, permission or security-relevant changes. Write *None found* only after checking all of them.
- **Where to start** — the one to three files that carry the logic; name generated, vendored, lockfile, and snapshot changes the reviewer can skim.
- **Follow-ups** — only what the commits or ticket mention.

Title: at most 72 characters, in the house convention.

**Done when** every risk category has been checked and every statement traces to a commit, a hunk, or the ticket.

### 5. Deliver

Show the title and body, ready to paste. Then offer:

- write it to a file;
- open it as a **draft** PR or MR (`gh pr create --draft --title … --body-file …`, `glab mr create --draft …`, or the host's tracker tool) — only once the user agrees, and only for a branch that is already pushed. Pushing is the user's call: ask.

When another skill is the caller, return the title and body to it and let it decide what happens next.

## Rules

- **Credentials stop the draft.** If the diff adds anything that looks like a secret, flag the file and line before writing anything else.
- **One story per PR.** If the commits carry unrelated changes, say so and suggest the split; still draft what's there.

## Quality Loop

Before returning, check the draft. If two or more fail, revise and re-check; at most two passes, then say what still falls short.

- The why names its source.
- *What changed* reads as behaviour, with no file-list bullets.
- Every verification claim matches evidence you saw.
- Every risk category was checked.
- The title follows the convention you observed.

> **Host portability:** command names follow common CLIs (`gh`, `glab`); on a host with a tracker tool instead, use that by intent — see [PORTABILITY.md](../PORTABILITY.md).

<!-- self-evolve:start -->
## Self-Evolve Loop
Journal `~/.ink-and-agency/learnings/pr-draft.md` (or workspace-local `.ink-and-agency/` where the sandbox confines writes). Read it first; append what the run taught — [SELF-EVOLVE.md](../SELF-EVOLVE.md).
<!-- self-evolve:end -->
