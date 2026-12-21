# Changelog

All notable changes to this project are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [2.1.0] - 2026-12-21

### Added
- Audit a skill pack as one system
- Prepare data-grounded, blameless sprint retros
- Draft PR/MR descriptions from the branch diff and its ticket
- Add CONFIG.md and make the timezone a setting
- Check skill bodies for references that do not resolve
- Ship the local-markdown tracker as a sibling doc

### Changed
- Register pr-draft, sprint-retro and skill-audit across the pack
- Replace author-specific values with run-time config
- List all ten user-invoked skills; fix example path

### Fixed
- Put Codex metadata under extensions.com.openai
- Lead descriptions with what the skill does, then the triggers
- Overwrite without asking when good-morning is the caller
- Replace remaining machine paths found by the new lint
- Repoint skill names that resolve to nothing
- Resolve the vault root instead of using the git repo
- Split SKILL.md at 100 lines, not 500
- Drop the "daily standup prep" trigger
- Suggest user-invoked skills instead of invoking them
- Agree on when a rebase may be aborted
- Repair references to skills, flags, steps and tools that do not exist
- Finish removing the reference-data step

## [2.0.0] - 2026-09-23

### Changed
- Remove pre-council reference data step
- Align plugin metadata and category taxonomy with the 80-skill pack
- Load conditional material on demand; sync docs to 80 skills
- Cull 14 more skills; replace 46 persona files with one lens table
- Trim redundant intro, fix stale persona count (30->46)
- Condense the 8 oversized persona contracts (~45% each)
- Condense scrum-master (~43%), set the tight persona structure
- Compress the self-evolve footer across all 94 skills
- Re-master to a lean, focused pack (289 -> 94)

### Fixed
- Repoint 6 skills' cross-references off culled skills

## [1.8.0] - 2026-09-21

### Changed
- Updates the README to reflect the introduction of a comprehensive security pack, comprising offensive and defensive capabilities. This updates the total skill count from 204 to 289 and Agency skills from 138 to 216.
- Added security auditing, and red-team/blue-team skill sets

## [1.7.0] - 2026-08-10

### Added
- Add six skills, extract shared references, harden the workflow set
- Add plugin logo and brand color for host UIs
- Introduce core vocabulary skills and add new workflow utilities
- Conform to the Agent Plugins 1.0.0 open standard

## [1.6.0] - 2026-08-03

### Changed
- Contined optomizations
- Claude 5 optimizations

### Fixed
- Replace truncated Codex picker labels
- Resolve persona and portability links

## [1.5.2] - 2026-07-28

### Added
- Add core README structure and review guidelines
- Add neurodivergent-friendly executive function skills

### Changed
- Synchronize skill descriptions and README with new capabilities
- Update skill instructions and workflow

## [1.5.1] - 2026-07-27

### Added
- Add prototype skill and wire it into both hosts

## [1.5.0] - 2026-07-16

### Added
- Add self-evolve loop to every skill

### Changed
- Explain how self-evolution works

## [1.4.2] - 2026-07-16

### Fixed
- Generate .claude-plugin skills array so Claude Code loads category-nested skills

## [1.4.1] - 2026-07-15

### Fixed
- infographics-expert: require comma-separated `xychart-beta` x-axis category lists. Space-separated labels (`x-axis ["a" "b" "c"]`) throw a Mermaid `Parse error` and break the whole chart block; added as render-validity rule (e).

## [1.4.0] - 2026-07-15

### Added
- Add 6 skill-quality rules to lint-skills.ps1
- Merge deleted persona content into surviving skills

### Changed
- Bump actions/checkout to v7
- Remove ADRs and scrub references
- Normalize all line endings to LF + add .gitattributes
- Declare compatibility on the last 10 skills
- Frame clarity-council as a featured top-level skill
- Consolidate skill map and composition docs into root README
- Promoted council
- Reclassify 16 advisory skills as council personas
- Scrub internal identifiers from skill docs with generic placeholders
- Promote council personas to a shared skills/persona/ category
- Organize 215 skills into 15 category subfolders
- De-duplicate personas vs top-level skills
- Fold all agents into skills (skills-only pack)
- Fold council agents into the clarity-council skill
- Removed bad upstreams refs
- Expand README with install, update, and invocation guidance

### Fixed
- Don't treat a clean convert as failure in bump-version
- Repair council cross-references after top-level promotion
- Repair broken persona-group references
- Clean skill metadata defects and doc drift

## [1.3.0] - 2026-07-14

### Added

- Baseline snapshot of the Ink and Agency dual-host agent plugin (Claude Code + Codex).
- Prompt-based skills for writing, sprint work, and neurodivergent-friendly workflows.
- Specialist subagent library and a persona council for multi-perspective decisions.
- `convert-agents-to-codex.ps1` generator keeping Codex artifacts in sync with the canonical markdown sources.
- `lint-agents.ps1` frontmatter and taxonomy validation.
- `Validate` GitHub workflow enforcing agent linting and Codex-artifact sync.

---

The releases below predate the merge and were published under the standalone
[risadams/skills](https://github.com/risadams/skills) repository, whose history
is preserved here via `git subtree`.

## [1.2.0] - 2026-06-17

### Added

- Communication & interpretation: `break-it-down` (decode messages and intent).
- Code analysis & understanding: `codebase-explain`, `codebase-improve-architecture`, `codebase-churn`, `codebase-plan-refactor`, `issue-triage`, `issue-dup-find`, `issue-estimate-sp`, `issue-feature-breakdown`, `issue-suggest-component`.
- Collaboration & decisions: `clarity-council`, `grill-me`, `grill-with-docs`, `idea-generate`, `idea-choice`, `idea-decision-maker`.
- Git & merge workflows: `branch-rebase`, `branch-resolve-conflicts`.
- Planning & reporting: `sprint-plan`, `sprint-review`, `sprint-snapshot`, `sprint-sos-report`, `daily-briefing`, `daily-standup-prep`, `good-morning`.
- Writing workflows: `writing-draft-article`, `writing-shape`, `writing-fragments`, `writing-beats`, `writing-cold-open`, `writing-humanize`, `writing-tone-check`, `writing-apology-calibrator`, `writing-social-script`, `writing-rejection-sensitivity-check`.
- Workspace & knowledge: `obsidian-vault`, `obsidian-markdown`, `obsidian-canvas`, `obsidian-charts`, `obsidian-bases`, `obsidian-cli`, `defuddle`.
- Utilities: `hyperfocus-recovery`, `task-initiation`, `time-reality-check`, `energy-budget`, `interest-capture`, `meeting-decompression`, `rejection-sensitivity-check`, `handoff`, `skill-create`.

### Changed

- Reworked the Skills + Agents section with integration patterns and `related-agents` field documentation.
- `branch-resolve-conflicts` now performs full intent preservation for complex conflicts.

## [1.1.0] - 2026-05-19

### Added

- New `writing-*` siblings for outgoing messages: `writing-tone-check`, `writing-apology-calibrator`, `writing-rejection-sensitivity-check`, `writing-social-script`, `writing-cold-open`.
- New Focus & state skills: `task-initiation`, `hyperfocus-recovery`, `time-reality-check`, `energy-budget`, `interest-capture`, `meeting-decompression`.

### Changed

- Renamed `decision-breaker` to `idea-decision-maker`.

## [1.0.0] - 2026-05-18

### Added

- Initial public release of the skills pack.
