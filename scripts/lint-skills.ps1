#!/usr/bin/env pwsh
<#
.SYNOPSIS
    Lint and validate every SKILL.md in the pack.

.DESCRIPTION
    The pack is skills-only. This validates skill YAML frontmatter and folder
    consistency:
      - required fields: name, description, category
      - layout is flat (skills/<name>/SKILL.md) per Agent Plugins 1.0.0 §7.1;
        a SKILL.md nested any deeper is an error because conformant clients
        must not search below the immediate children of skills/
      - category resolves to one of the buckets in skills/CATEGORIES.md
      - the root plugin.json conforms to the closed Agent Plugins manifest
        schema, and mcp.json (if present) targets the matching spec version
      - name is lowercase kebab-case (dots allowed) and matches its folder
      - description length bounds (>= 10 error, > 800 warn, > 1024 error)
      - description carries trigger phrasing (use when / when user / triggers on)
        so auto-invocation fires reliably (warn; skipped for user-invoked skills)
      - description trigger phrasing starts within the first 120 chars, so hosts
        that shorten descriptions in their skill listing keep it (warn)
      - body references, across every .md in a skill folder and skills/*.md:
        relative links resolve, `/name` and "invoke `name`" name a real skill
        (or a listed private/non-skill name), no skill invokes a user-invoked
        skill, no {{placeholder}} is left unfilled (errors); no machine-specific
        absolute paths (warn)
      - description first sentence fits the Codex picker label (<= 90 chars) or a
        codex-short-description override is supplied (warn)
      - allowed-tools: core tools spelled correctly; anything else (MCP/custom)
        surfaced as a warning
      - related-skills: every entry resolves to a real skill folder, no
        self-reference, and no non-skill (tool/agent) names leaked in
      - loop-eligible: true requires a recurrence-hint of daily|weekly|on-demand|none
      - self-evolve: optional true|false; every skill carries the Self-Evolve Loop
        footer (markers + section, link resolving to skills/SELF-EVOLVE.md) unless
        it opts out with self-evolve: false — maintained by add-self-evolve.ps1
      - body carries no stale subagent-era boilerplate ("When invoked:", "Query
        context manager", "Integration with other agents", requesting_agent JSON)
        that contradicts the skills-only/run-inline model (warn)
      - large bodies (> 350 lines) should split depth into references/*.md (warn)
      - each skill should ship a sibling README.md (warn)

.PARAMETER SkillsPath
    Path to the skills folder (default: ./skills relative to repo root)

.PARAMETER Verbose
    Show per-skill OK lines.

.EXAMPLE
    ./scripts/lint-skills.ps1
#>

param(
    [string]$SkillsPath = (Join-Path (Split-Path -Parent $PSScriptRoot) 'skills'),
    [switch]$Verbose = $false
)

$ErrorActionPreference = 'Stop'

$ValidTools = @('Read', 'Write', 'Edit', 'Bash', 'Glob', 'Grep', 'WebFetch', 'WebSearch', 'AskUserQuestion', 'Agent', 'Skill', 'TodoWrite', 'NotebookEdit', 'WebFetch')
$ValidRecurrence = @('daily', 'weekly', 'on-demand', 'none')
# The 9 browsability categories from skills/CATEGORIES.md, plus 'featured' for
# skills promoted out of a category (clarity-council). Categories used to be
# folders; the flat Agent Plugins layout makes them frontmatter instead.
$ValidCategories = @(
    'business-product', 'codebase-build', 'developer-experience',
    'exec-function', 'meta-orchestration', 'obsidian',
    'research-analysis', 'scrum-sprint', 'writing', 'featured'
)

$TriggerPattern = '(?i)\buse (this skill )?(when|for|to|before|after|if)\b|\bwhen (the )?user\b|\btriggers? on\b|\bwhen you\b'
$TriggerStartMax = 120

# Names that appear as `/name` or "invoke `name`" in skill text but are not
# skills of this pack. Anything else that looks like a skill reference must
# resolve to a skill folder, or lint fails. Add to these lists deliberately.
$PrivateSkills = @(
    # private skills (skills/CLAUDE.md: they live in _private/, gitignored);
    # public text must mark them "private" or "if installed"
    'mr-review', 'mr-gatekeep', 'mr-draft', 'issue-create', 'issue-backlog-prioritize'
)
$NotSkills = @(
    # host commands, paths, routes and placeholders written in slash form
    'loop', 'run', 'tmp', 'task', 'settings', 'empty', 'skill-name',
    # other people's commands, quoted for contrast (wait-what/README.md)
    'tldr', 'no-fluff', 'talk-normal',
    # retired agent, named in clarity-council/README.md's history
    'council-multi-persona'
)

$errors = @()
$warnings = @()
$validSkills = @()

function Add-Error { param([string]$m) $script:errors += $m; Write-Host "[ERROR] $m" -ForegroundColor Red }
function Add-Warning { param([string]$m) $script:warnings += $m; Write-Host "[WARNING] $m" -ForegroundColor Yellow }
function Add-Ok { param([string]$m) if ($Verbose) { Write-Host "[OK] $m" -ForegroundColor Green } }

function Get-Frontmatter {
    param([string]$filePath)
    $content = Get-Content -Path $filePath -Raw
    if ($content -notmatch '^---\s*\r?\n([\s\S]*?)\r?\n---') { return $null }
    $fm = $matches[1]
    $result = @{}
    $lines = @($fm -split '\r?\n')
    for ($i = 0; $i -lt $lines.Count; $i++) {
        if ($lines[$i] -match '^([A-Za-z0-9_-]+):\s*(.*)$') {
            $key = $matches[1]
            $inline = $matches[2].Trim()
            if ($inline -match '^[>|][+-]?$') {
                # folded (>) or literal (|) block scalar: gather indented lines
                $block = @()
                for ($j = $i + 1; $j -lt $lines.Count; $j++) {
                    if ($lines[$j] -match '^\s*$') { $block += ''; continue }
                    if ($lines[$j] -match '^(\s+)(.*)$') { $block += $matches[2]; continue }
                    break
                }
                $i = $j - 1
                $result[$key] = (($block -join ' ') -replace '\s+', ' ').Trim()
            }
            elseif (-not $inline) {
                # block list: collect following "  - item" lines
                $items = @()
                while ($i + 1 -lt $lines.Count -and $lines[$i + 1] -match '^\s+-\s*(.+)$') {
                    $items += $matches[1].Trim().Trim('"')
                    $i++
                }
                $result[$key] = ($items -join ', ')
            }
            elseif ($inline -match '^\[(.*)\]$') {
                # inline list
                $result[$key] = (($matches[1] -split ',') | ForEach-Object { $_.Trim().Trim('"',"'") } | Where-Object { $_ }) -join ', '
            }
            else {
                $result[$key] = $inline.Trim('"')
            }
        }
    }
    return $result
}

# Pass 1: collect all skill folder names (for related-skills resolution).
# Layout is FLAT -- skills/<name>/SKILL.md -- because Agent Plugins 1.0.0 §7.1
# fixes skills at the immediate children of skills/ and forbids conformant
# clients from searching deeper. A skill's category is frontmatter, not path.
$skillDirs = Get-ChildItem -Path $SkillsPath -Directory |
    Where-Object { Test-Path (Join-Path $_.FullName 'SKILL.md') } |
    Sort-Object Name

# Anything deeper is invisible to conformant hosts -- fail loudly rather than
# ship a skill nobody can invoke.
$nested = @(Get-ChildItem -Path $SkillsPath -Recurse -Filter 'SKILL.md' -File |
    Where-Object { $_.Directory.Parent.FullName -ne (Resolve-Path $SkillsPath).Path })
foreach ($n in $nested) {
    Add-Error "$($n.Directory.Name) : SKILL.md nested below skills/<name>/ - Agent Plugins clients will not discover it (move it to skills/$($n.Directory.Name)/)"
}
$allSkillNames = @{}
foreach ($d in $skillDirs) { $allSkillNames[$d.Name] = $true }
$userOnlySkills = @{}

Write-Host "Linting skills collection ($($skillDirs.Count) skills)..." -ForegroundColor Cyan
Write-Host ""

# Pass 2: validate each SKILL.md
foreach ($dir in $skillDirs) {
    $folder = $dir.Name
    $skillMd = Join-Path $dir.FullName 'SKILL.md'
    $fm = Get-Frontmatter -filePath $skillMd
    if (-not $fm) { Add-Error "$folder : No YAML frontmatter found"; continue }

    # required fields
    foreach ($field in @('name', 'description')) {
        if (-not $fm[$field]) { Add-Error "$folder : Missing required field '$field'" }
    }
    if (-not $fm['name']) { continue }

    $name = $fm['name']
    if ($fm['disable-model-invocation'] -eq 'true') { $userOnlySkills[$folder] = $true }
    # name format
    if ($name -notmatch '^[a-z0-9]([a-z0-9.\-]{0,62}[a-z0-9])?$') {
        Add-Error "$folder : Invalid name format '$name' (lowercase kebab-case)"
    }
    # name matches folder
    if ($name -ne $folder) {
        Add-Error "$folder : name field '$name' does not match folder"
    }
    # category: browsability bucket (drives skills/CATEGORIES.md); required
    # because the flat layout no longer encodes it in the path
    if (-not $fm['category']) {
        Add-Error "$folder : Missing required field 'category' (one of: $($ValidCategories -join ', '))"
    }
    elseif ($fm['category'] -notin $ValidCategories) {
        Add-Error "$folder : Invalid category '$($fm['category'])' (must be: $($ValidCategories -join ', '))"
    }

    # description bounds: >=10 error, >800 soft warn, >1024 hard error
    # (1024 is the validator-backed MAX_DESCRIPTION_LENGTH ceiling)
    if ($fm['description']) {
        $desc = $fm['description']
        $len = $desc.Length
        if ($len -lt 10) { Add-Error "$folder : Description too short (>= 10 chars)" }
        elseif ($len -gt 1024) { Add-Error "$folder : Description over hard cap ($len chars, max 1024)" }
        elseif ($len -gt 800) { Add-Warning "$folder : Description very long ($len chars)" }

        # trigger phrasing drives auto-invocation; user-invoked skills are exempt
        $userInvoked = $fm['disable-model-invocation'] -eq 'true'
        if (-not $userInvoked -and $desc -notmatch ($TriggerPattern + '|\binvoke')) {
            Add-Warning "$folder : Description lacks trigger phrasing ('Use when ...') - weakens auto-invocation"
        }

        # Hosts with many skills installed shorten each description in the
        # listing the model routes on, cutting it somewhere past ~150 chars.
        # Trigger phrasing that starts later than $TriggerStartMax is cut off
        # with it, so put the distinguishing words first.
        if (-not $userInvoked) {
            $tm = [regex]::Match($desc, $TriggerPattern)
            if ($tm.Success -and $tm.Index -gt $TriggerStartMax) {
                Add-Warning "$folder : Trigger phrasing starts at char $($tm.Index) (> $TriggerStartMax); hosts that shorten descriptions cut it off - lead with what the skill does in a few words, then the triggers"
            }
        }

        # Codex picker label is the first sentence trimmed to ~90 chars; warn when
        # it will truncate and no explicit override is supplied
        if (-not $fm['codex-short-description']) {
            $first = $desc
            if ($first -match '^(.*?[.!?])(\s|$)') { $first = $matches[1] }
            elseif ($first -match '^(.*?);') { $first = $matches[1] }
            if ($first.Length -gt 90) {
                Add-Warning "$folder : Description first sentence $($first.Length) chars (>90); add codex-short-description for a clean Codex picker label"
            }
        }
    }

    # allowed-tools: core tools spelled right; others (MCP/custom) => warning
    if ($fm['allowed-tools']) {
        $toolList = @($fm['allowed-tools'] -split ',\s*' | ForEach-Object { $_.Trim() } | Where-Object { $_ })
        $unknown = @($toolList | Where-Object { $_ -notin $ValidTools -and $_ -notmatch '^mcp__' })
        if ($unknown.Count) { Add-Warning "$folder : Non-core tools in allowed-tools: $($unknown -join ', ')" }
    }

    # related-skills: resolve, no self-ref, type-correctness (no tool/mcp names)
    if ($fm['related-skills']) {
        $rel = @($fm['related-skills'] -split ',\s*' | ForEach-Object { $_.Trim() } | Where-Object { $_ })
        foreach ($r in $rel) {
            if ($r -eq $name) { Add-Error "$folder : Self-reference in related-skills" }
            elseif ($r -match '^mcp__' -or $r -in @('Bash','Read','Write','Edit','Glob','Grep','Agent','Skill','AskUserQuestion','WebFetch','WebSearch','TodoWrite')) {
                Add-Error "$folder : Tool name '$r' leaked into related-skills (belongs in allowed-tools)"
            }
            elseif (-not $allSkillNames.ContainsKey($r)) {
                Add-Warning "$folder : related-skill '$r' does not exist"
            }
        }
    }

    # related-agents must not exist anymore (skills-only pack)
    if ($fm['related-agents']) {
        Add-Error "$folder : 'related-agents' is obsolete (pack is skills-only) - fold into related-skills"
    }

    # loop-eligible / recurrence-hint consistency
    if ($fm['loop-eligible'] -eq 'true') {
        if (-not $fm['recurrence-hint']) {
            Add-Error "$folder : loop-eligible=true requires recurrence-hint"
        }
        elseif ($fm['recurrence-hint'] -notin $ValidRecurrence) {
            Add-Error "$folder : invalid recurrence-hint '$($fm['recurrence-hint'])' (must be: $($ValidRecurrence -join ', '))"
        }
    }

    # self-evolve: optional boolean opt-out of the Self-Evolve Loop footer
    if ($fm['self-evolve'] -and $fm['self-evolve'] -notin @('true', 'false')) {
        Add-Error "$folder : invalid self-evolve '$($fm['self-evolve'])' (must be true or false)"
    }

    # --- folded description lines must not end in a hyphen ---------------------
    # YAML joins folded (>) lines with a space, so "/branch-" + "rebase" becomes
    # "/branch- rebase": a name no host can invoke. Wrap at a space instead.
    $body = Get-Content -Path $skillMd -Raw
    if ($body -match '^---\s*\r?\n([\s\S]*?)\r?\n---') {
        $inDesc = $false
        foreach ($l in ($matches[1] -split '\r?\n')) {
            if ($l -match '^description:\s*>') { $inDesc = $true; continue }
            if ($inDesc -and $l -match '^\S') { $inDesc = $false }
            if ($inDesc -and $l -match '[A-Za-z0-9/]-\s*$') {
                Add-Error "$folder : folded description line ends in '-' - YAML joins it with a space ('$($l.Trim())'); wrap at a space instead"
            }
        }
    }

    # --- body hygiene (skills-only pack: no subagent-era orchestration prose) --
    $staleHits = @()
    if ($body -match '(?im)^\s*When invoked:') { $staleHits += 'When invoked:' }
    if ($body -match '(?i)Query context manager') { $staleHits += 'Query context manager' }
    if ($body -match '(?i)Integration with other agents') { $staleHits += 'Integration with other agents' }
    if ($body -match '(?i)requesting_agent') { $staleHits += 'requesting_agent' }
    if ($body -match '(?i)## Communication Protocol') { $staleHits += '## Communication Protocol' }
    if ($staleHits.Count) {
        Add-Warning "$folder : Stale subagent boilerplate ($($staleHits -join ', ')) - pack is skills-only/run-inline"
    }

    # --- Self-Evolve Loop footer invariant (see skills/SELF-EVOLVE.md) ---------
    $optedOut = $fm['self-evolve'] -eq 'false'
    $hasSelfEvolve = $body.Contains('<!-- self-evolve:start -->') -and $body -match '## Self-Evolve Loop'
    if ($optedOut -and $hasSelfEvolve) {
        Add-Error "$folder : self-evolve: false but footer present - run scripts/add-self-evolve.ps1"
    }
    elseif (-not $optedOut -and -not $hasSelfEvolve) {
        Add-Error "$folder : missing Self-Evolve Loop footer - run scripts/add-self-evolve.ps1"
    }
    if ($hasSelfEvolve -and $body -match '\[SELF-EVOLVE\.md\]\(([^)]+)\)') {
        $target = Join-Path $dir.FullName $matches[1]
        if (-not (Test-Path $target)) {
            Add-Error "$folder : Self-Evolve footer link '$($matches[1])' does not resolve - run scripts/add-self-evolve.ps1"
        }
    }

    # --- progressive disclosure: large bodies should split into references/*.md -
    $lineCount = @($body -split '\r?\n').Count
    $hasRefs = @(Get-ChildItem -Path $dir.FullName -Recurse -Filter '*.md' -File |
        Where-Object { $_.Name -ne 'SKILL.md' -and $_.Name -ne 'README.md' -and $_.Directory.Name -ne 'agents' }).Count -gt 0
    if ($lineCount -gt 350 -and -not $hasRefs) {
        Add-Warning "$folder : SKILL.md is $lineCount lines with no supporting .md - split depth into references/*.md"
    }

    # --- docs coverage: each skill should ship a README.md ---------------------
    if (-not (Test-Path (Join-Path $dir.FullName 'README.md'))) {
        Add-Warning "$folder : No sibling README.md"
    }

    Add-Ok "$folder : Valid"
    $validSkills += $folder
}

# --- Body references --------------------------------------------------------
# Frontmatter checks miss what breaks most often: text in a skill body that
# points at something that does not exist. Scans every .md in each skill folder
# (SKILL.md, README.md, sibling docs) plus the pack docs in skills/*.md.
#   - relative markdown links must resolve (error)
#   - `/name`, a fenced usage line starting /name, and "invoke/delegate to
#     `name`" must name a skill, a $PrivateSkills entry or a $NotSkills entry (error)
#   - one skill must not invoke or delegate to a user-invoked skill: the model
#     cannot reach it - suggest the user run it instead (error)
#   - {{placeholders}} left unfilled (XXX, TODO, TBD) (error)
#   - absolute machine paths (drive letters, ~/.claude/skills/) (warn)
$docFiles = @()
foreach ($d in $skillDirs) {
    $docFiles += @(Get-ChildItem -Path $d.FullName -Filter '*.md' -File)
}
$docFiles += @(Get-ChildItem -Path $SkillsPath -Filter '*.md' -File)

foreach ($f in $docFiles) {
    $owner = if ($f.Directory.FullName -eq (Resolve-Path $SkillsPath).Path) { '' } else { $f.Directory.Name }
    $label = if ($owner) { "$owner/$($f.Name)" } else { $f.Name }
    $lines = @((Get-Content -Path $f.FullName -Raw) -split '\r?\n')
    $inFence = $false
    $inTemplate = $false
    for ($i = 0; $i -lt $lines.Count; $i++) {
        $line = $lines[$i]
        $at = "$label`:$($i + 1)"
        if ($line -match '^\s*(```|~~~)') { $inFence = -not $inFence; continue }
        if ($line -match '^\s*<([a-z-]+-template)>\s*$') { $inTemplate = $true; continue }
        if ($line -match '^\s*</([a-z-]+-template)>\s*$') { $inTemplate = $false; continue }

        $names = @()
        if ($inFence) {
            if ($line -match '^\s*/([a-z][a-z0-9-]+)\b') { $names += $matches[1] }
        }
        else {
            foreach ($m in [regex]::Matches($line, '`/([a-z][a-z0-9-]*)(?=[`\s])')) { $names += $m.Groups[1].Value }
        }
        foreach ($m in [regex]::Matches($line, '(?i)\b(invoke[sd]?|delegate to)\s+(the\s+)?\*{0,2}`/?([a-z][a-z0-9-]+)`')) {
            $target = $m.Groups[3].Value
            $names += $target
            if ($userOnlySkills.ContainsKey($target) -and $owner -ne $target) {
                Add-Error "$at : invokes user-invoked skill '$target' - the model cannot reach it; suggest the user run /$target instead"
            }
        }
        foreach ($n in ($names | Select-Object -Unique)) {
            if (-not $allSkillNames.ContainsKey($n) -and $n -notin $PrivateSkills -and $n -notin $NotSkills) {
                Add-Error "$at : '$n' is not a skill in this pack (fix the name, or add it to `$PrivateSkills/`$NotSkills in lint-skills.ps1)"
            }
        }

        foreach ($m in [regex]::Matches($line, '\{\{([^{}]*?)\}\}')) {
            if ($m.Groups[1].Value -cmatch 'X{3,}|\bTODO\b|\bTBD\b') {
                Add-Error "$at : unfilled placeholder '$($m.Value)'"
            }
        }

        if (-not $inFence -and -not $inTemplate) {
            $prose = $line -replace '`[^`]*`', ''
            foreach ($m in [regex]::Matches($prose, '\[[^\]]*\]\(([^)\s]+)\)')) {
                $target = $m.Groups[1].Value
                if ($target -match '^(https?:|mailto:|#)' -or $target -match '[{<]' -or $target -eq 'url') { continue }
                $path = Join-Path $f.Directory.FullName (($target -split '#')[0])
                if (-not (Test-Path -LiteralPath $path)) { Add-Error "$at : link target '$target' does not exist" }
            }
        }

        foreach ($m in [regex]::Matches($line, '(?<![A-Za-z])[A-Za-z]:\\[^\s`|)"]*|~/\.claude/skills/[^\s`]*')) {
            if ($m.Value -match '[<{]|\\you\\|\\my-') { continue }
            Add-Warning "$at : machine-specific path '$($m.Value)' - use a placeholder or a path relative to the skill folder"
        }
    }
}

# --- Agent Plugins 1.0.0 manifest conformance -----------------------------
# The root plugin.json is the portable manifest every conformant host reads
# (Codex, Claude Code, Cursor, Copilot, Kiro, VS Code). Its schema is CLOSED, so
# a stray top-level key is a conformance failure, not a warning. Regenerate with
# scripts/convert-agents-to-codex.ps1 rather than hand-editing.
$AgentPluginsSchema = 'https://agent-plugins.org/schemas/1.0.0/plugin.schema.json'
$AllowedManifestKeys = @('$schema', 'name', 'version', 'description', 'author',
    'homepage', 'repository', 'license', 'keywords', 'extensions')

$manifestPath = Join-Path (Split-Path -Parent $SkillsPath) 'plugin.json'
if (-not (Test-Path $manifestPath)) {
    Add-Error "plugin.json : missing at repo root - Agent Plugins requires a manifest there"
}
else {
    try { $mf = Get-Content $manifestPath -Raw | ConvertFrom-Json } catch { $mf = $null; Add-Error "plugin.json : not valid JSON" }
    if ($mf) {
        $keys = @($mf.PSObject.Properties.Name)
        foreach ($k in $keys) {
            if ($k -notin $AllowedManifestKeys) {
                Add-Error "plugin.json : top-level field '$k' is not in the closed Agent Plugins schema (host-specific data belongs under extensions.<reverse.domain>)"
            }
        }
        if ($mf.'$schema' -ne $AgentPluginsSchema) {
            Add-Error "plugin.json : `$schema must be '$AgentPluginsSchema'"
        }
        if (-not $mf.name) { Add-Error "plugin.json : missing required field 'name'" }
        elseif ($mf.name -notmatch '^(?!.*(?:--|\.\.))[a-z0-9](?:[a-z0-9.-]*[a-z0-9])?$' -or $mf.name.Length -gt 64) {
            Add-Error "plugin.json : name '$($mf.name)' violates the Agent Plugins name constraints (lowercase alphanumeric, '-' and '.', no doubles, 1-64 chars)"
        }
        if ($mf.extensions) {
            foreach ($ns in @($mf.extensions.PSObject.Properties.Name)) {
                if ($ns -notmatch '^[a-z0-9]+(\.[a-z0-9-]+)+$') {
                    Add-Warning "plugin.json : extension namespace '$ns' is not a reverse-domain identifier"
                }
            }
        }
    }
}

# mcp.json is optional (§6.2: an absent fixed location is not an error), but if
# present it must target the matching spec version.
$mcpPath = Join-Path (Split-Path -Parent $SkillsPath) 'mcp.json'
if (Test-Path $mcpPath) {
    try { $mcp = Get-Content $mcpPath -Raw | ConvertFrom-Json } catch { $mcp = $null; Add-Error "mcp.json : not valid JSON" }
    if ($mcp) {
        if ($mcp.'$schema' -ne 'https://agent-plugins.org/schemas/1.0.0/mcp.schema.json') {
            Add-Error "mcp.json : `$schema must be the 1.0.0 mcp schema and match plugin.json's spec version"
        }
        if ($null -eq $mcp.mcpServers) { Add-Error "mcp.json : missing required field 'mcpServers'" }
        foreach ($k in @($mcp.PSObject.Properties.Name)) {
            if ($k -notin @('$schema', 'mcpServers')) { Add-Error "mcp.json : unexpected top-level field '$k'" }
        }
    }
}

Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Validation Summary" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Total skills validated: $($validSkills.Count)" -ForegroundColor Cyan
Write-Host "Errors: $($errors.Count)" -ForegroundColor $(if ($errors.Count -eq 0) { 'Green' } else { 'Red' })
Write-Host "Warnings: $($warnings.Count)" -ForegroundColor $(if ($warnings.Count -eq 0) { 'Green' } else { 'Yellow' })

if ($errors.Count -gt 0) {
    Write-Host ""
    Write-Host "[x] Validation failed with $($errors.Count) error(s)" -ForegroundColor Red
    exit 1
}
Write-Host ""
Write-Host "[ok] Skills validated$(if ($warnings.Count) { " with $($warnings.Count) warning(s)" })" -ForegroundColor Green
exit 0
