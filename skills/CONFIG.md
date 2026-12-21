# Run-time configuration

Some skills need values that belong to one user, not to the pack: where their Obsidian vault
lives, which Jira project and team are theirs, which Jira field holds Story Points, which
timezone their dates use. No skill hardcodes these. Every skill resolves them the same way, so
a value given once serves every skill that needs it.

## Resolving a value

1. **Look it up** in the host's persistent notes. Each value has a key: a note name and the line
   in it that holds the value, e.g. `reference_obsidian_vault.md` with the line
   `**Vault root:** <absolute path>`. On Claude Code the notes are memory files; on other hosts,
   use whatever persistent-notes facility the host offers. A value already in context counts.
2. **Ask once** if the value is missing or reads `<unset>`. Offer the skill's recommended default
   if it names one. Never invent a value.
3. **Record the answer** under the same key so the next run does not ask. If the host has no
   persistent notes, ask on every run and suggest the user record the value in the project's
   agent instructions (e.g. `AGENTS.md`).
4. **Don't take these values as plain arguments** unless the skill says it does: a value typed
   into one run is silently wrong in the next.

A run that must not stop for questions (e.g. a phase of `good-morning`) skips any optional
value it cannot resolve, says what it skipped, and carries on.

## Keys

| Value | Placeholder | Key: note, line | If missing | Used by |
| :--- | :--- | :--- | :--- | :--- |
| Obsidian vault root | `{{vault_root}}` | `reference_obsidian_vault.md`, `**Vault root:**` | Ask | daily-briefing, daily-standup-prep, good-morning, obsidian-vault, sprint-plan, sprint-snapshot |
| Timezone (IANA name, e.g. `Europe/Berlin`) | `{{timezone}}` | `reference_timezone.md`, `**Timezone:**` | Use the machine's local timezone; don't ask | daily-briefing, daily-standup-prep, good-morning, sprint-plan, sprint-snapshot |
| Default Jira project key | `{{jira_project}}` | `reference_jira_default_project.md`, `**Default Jira project key:**` | Ask | daily-standup-prep, implement, issue-draft-release-notes, issue-dup-find, issue-suggest-component, plan-to-spec, plan-to-tickets, sprint-snapshot |
| Jira Story Points field id | `{{story_points_field}}` | `reference_jira_default_project.md`, `**Story Points field:**` | Ask (a Jira field search for "Story Points" finds it) | sprint-snapshot |
| Default Confluence space | `{{confluence_space}}` | `reference_confluence_default_space.md` | Ask | daily-standup-prep, implement, plan-to-spec |
| Default scrum team | `{{default_team}}` | `reference_default_scrum_team.md` | Ask | daily-standup-prep, sprint-plan, sprint-snapshot |
| Team Jira labels | — | `reference_team_jira_labels.md` (one table row per team) | Ask per team | sprint-snapshot |
| Default scrum master | — | `reference_default_scrum_master.md` | Ask | sprint-review |
| GitLab base URL, project path, group id | `{{gitlab_group}}` (group id) | `reference_gitlab_config.md`, `**GitLab group id:**` and siblings | Ask | daily-standup-prep, issue-draft-release-notes |
| Default git repository | `{{git_repo_path}}` | `reference_git_repo_path.md`, `**Git repo path:**` | Ask; skip git commits if the user has none | daily-standup-prep |
| Team calendar ICS URL | — | `reference_team_calendar_ics.md`, `**Team Calendar ICS URL:**` | Skip the OOO digest and say so | good-morning |
| Spec staging directory | `<staging>` | `reference_plan_staging_dir.md` | Ask, offering `./specs/`; a path passed this run wins | plan-to-spec, plan-to-tickets |

A skill's own config table can add keys of its own; it follows the same four steps. When you
add a key that more than one skill reads, add it here.
