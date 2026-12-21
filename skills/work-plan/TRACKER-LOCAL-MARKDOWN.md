# Local-markdown tracker

The default tracker for `work-plan` when the repo provides none: plain markdown files in the
repo, one folder per effort.

```text
docs/workplan/<effort-slug>/map.md              # the map issue (label workplan:map)
docs/workplan/<effort-slug>/tickets/NN-slug.md  # child decision tickets
docs/workplan/<effort-slug>/research/*.md       # research-ticket findings (assets)
```

If the repo already keeps planning docs elsewhere, put `docs/workplan/` there instead and say
so in the map.

## Wayfinding operations

| Operation | How it's expressed here |
| :--- | :--- |
| The map | `map.md` with `labels: [workplan:map]` in frontmatter |
| Child ticket | A file under `tickets/`, two-digit id prefix (`01-…`); the id is the filename prefix, the **name** is the frontmatter `title` |
| Ticket type | `labels: [workplan:<type>]` — `research`, `prototype`, `grilling`, or `task` |
| Claim | Set `assignee:` in the ticket frontmatter **before any work**; empty assignee = unclaimed |
| Blocking | `blocked-by: [<ids>]` in the blocked ticket's frontmatter (markdown has no native blocking) |
| Close + resolve | Append a `## Resolution` section, set `status: closed` and `closed: <date>` |
| Frontier query | Open tickets with empty `assignee` whose every `blocked-by` id is closed — see snippet below |

Ticket frontmatter schema:

```yaml
---
title: <the ticket's name — always refer to it by this>
labels: [workplan:grilling]
status: open          # open | closed
assignee:             # claim = your name here, set before work
blocked-by: []        # ids of tickets that must close first
---
```

Frontier query, run from an effort folder (PowerShell 7 runs on every OS; any shell that can
read the frontmatter does the same job):

```powershell
$tickets = Get-ChildItem tickets/*.md | ForEach-Object {
  $fm = ((Get-Content $_ -Raw) -split '---')[1]
  [pscustomobject]@{
    Id      = $_.Name.Substring(0,2)
    Title   = [regex]::Match($fm, 'title:\s*(.+)').Groups[1].Value.Trim()
    Status  = [regex]::Match($fm, 'status:\s*(\w+)').Groups[1].Value
    Claimed = [regex]::Match($fm, 'assignee:\s*(\S+)').Success
    Blocks  = [regex]::Match($fm, 'blocked-by:\s*\[([^\]]*)\]').Groups[1].Value -split ',\s*' -ne ''
  }
}
$closed = ($tickets | Where-Object Status -eq 'closed').Id
$tickets | Where-Object { $_.Status -eq 'open' -and -not $_.Claimed -and -not ($_.Blocks | Where-Object { $_ -notin $closed }) }
```

Everything else (map body sections, ticket sizing, fog rules, one ticket per session) comes
from `SKILL.md`; this file only maps its operations onto files.
