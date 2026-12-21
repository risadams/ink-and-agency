# Skill audit report template

Fill every section, including the ones with nothing to report: an empty section says the check ran.

```markdown
# Skill audit: {{pack or folder}} — {{YYYY-MM-DD}}

## Scope

- Skills in scope: {{n}} ({{folder}})
- Read in full: {{what}}
- Not read: {{what, and why}}
- Lint run: {{command and result, or "no lint in this pack"}}

## Decisions for the owner

| ID | Question | Blocks |
| :--- | :--- | :--- |
| D1 | {{one-line question}} | {{finding IDs}} |

## Findings

### Wiring

**W1. `{{skill}}:{{line}}`** — "{{quoted text}}". {{What it points at, and why that doesn't resolve.}} Mirrors: {{other files repeating it, or none found}}.

### Decision

**C1. `{{skill}}:{{line}}` against `{{skill}}:{{line}}`** — "{{quote}}" / "{{quote}}". Waits on D{{n}}.

### Portability

**P1. `{{skill}}:{{line}}`** — "{{quoted text}}". {{Who it breaks for.}}

### From the lint

{{Lint findings, carried over as reported.}}

## Checks

| # | Check | Hits |
| :--- | :--- | :--- |
| 1 | Call contracts | {{n}} |
| 2 | Reachability | {{n}} |
| 3 | Contradictions | {{n}} |
| 4 | Trigger collisions | {{n}} |
| 5 | Mirrors | {{n}} |
| 6 | Stale specifics | {{n}} |
| 7 | Host coupling | {{n}} |
| 8 | Dead companions | {{n}} |

## Not verified

- {{Each claim the audit makes without having run or fetched what would confirm it.}}
```

Number findings once and keep the IDs stable: whoever fixes them reports back per ID.
