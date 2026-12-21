# Sprint retro note template

Fill every placeholder. Keep the section order and frontmatter keys so retro notes stay comparable sprint to sprint.

```markdown
---
type: sprint-retro
team: {{team}}
inc: {{inc}}
sprint: {{sprint}}
format: {{format}}
generated: {{YYYY-MM-DD}}
sources_found: [{{sources_found}}]
sources_missing: [{{sources_missing}}]
council: {{council_lens_or_none}}
---

# {{team}} — Sprint {{sprint}} (INC {{inc}}) retro

## Data at a glance

| Measure | Value | Source |
| :--- | :--- | :--- |
| Commitment (velocity-relevant) | {{ratio}} — {{met_or_missed}} | {{source}} |
| Velocity vs trailing average | {{velocity}} vs {{avg}} | {{source}} |
| Scope added vs wedge | {{added}} vs {{wedge}} | {{source}} |
| Carry-over | {{n}} tickets, {{pts}} pts | {{source}} |
| Done points in the last fifth of the sprint | {{pct}} | {{source}} |

## Last retro's actions

| Action | Status | Evidence |
| :--- | :--- | :--- |
| {{action}} | done / not done / can't tell | {{evidence}} |

## Discussion prompts

### {{bucket_1}}   <!-- e.g. Start / Stop / Continue -->

- **{{data point}}** ({{source}}). {{open question}}

### {{bucket_2}}

- ...

## Parking lot

Signals with thin or missing data, worth a glance if there's time:

- {{signal}} — {{why the data is thin}}

## Actions from this retro

| Action | Owner | Due | How we'll know |
| :--- | :--- | :--- | :--- |
|  |  |  |  |
```

The last table stays empty: the team fills it in the room. Next sprint's run reads it back in Phase 4.
