#!/usr/bin/env pwsh
<#
.SYNOPSIS
    Generate the Codex-facing artifacts (per-skill metadata, plugin manifest,
    and the CLAUDE.md maintainer mirror) from the canonical markdown sources.

.DESCRIPTION
    The pack is skills-only: every capability lives under skills/ as a SKILL.md,
    which Claude Code reads directly. This script derives everything Codex needs,
    so a skill is authored once and works on both hosts:

      skills/<name>/agents/openai.yaml one per skill: Codex picker metadata
                                       (interface.display_name +
                                       interface.short_description) and, for
                                       user-invoked skills (frontmatter
                                       disable-model-invocation: true), the
                                       policy.allow_implicit_invocation: false
                                       that pairs with it
      plugin.json                      Agent Plugins 1.0.0 manifest at the repo
                                       root (agent-plugins.org). Strictly closed
                                       schema: host-specific metadata rides in
                                       `extensions` under a reverse-domain
                                       namespace, never as a top-level field.
      CLAUDE.md                        mirror of AGENTS.md so Claude Code
                                       maintainers auto-load the same guidance
                                       (avoids a git symlink, which breaks on
                                       Windows checkouts)

    Claude-only frontmatter (allowed-tools, related-skills, loop-eligible) is
    intentionally dropped: Codex governs capability via sandbox_mode and
    session config, and model choice follows the user's session.

    Re-run after adding, renaming, or editing any skill, or after editing
    AGENTS.md. Stale openai.yaml files for removed skills are deleted.

    (Historical: the pack once shipped subagents under agents/ that were
    compiled to .codex/agents/*.toml here. Those were folded into skills.)

.PARAMETER RepoRoot
    Path to the repository root (default: parent of this script's folder)

.EXAMPLE
    ./scripts/convert-agents-to-codex.ps1
#>

param(
    [string]$RepoRoot = (Split-Path -Parent $PSScriptRoot)
)

$ErrorActionPreference = 'Stop'

$skillsDir = Join-Path $RepoRoot 'skills'
$manifest = Join-Path $RepoRoot 'plugin.json'

if (-not (Test-Path $skillsDir)) { throw "skills/ not found under $RepoRoot" }

function ConvertTo-YamlBasicString {
    param([string]$s)
    # Double-quoted YAML scalar: escape backslash and double-quote.
    $s = $s -replace '\\', '\\'
    $s = $s -replace '"', '\"'
    return $s
}

# Read one scalar frontmatter key, supporting plain, folded (>) and literal (|)
# block scalars. Block scalars collapse to a single space-joined line, which is
# what we want for a picker description.
function Get-FrontmatterScalar {
    param([string]$Frontmatter, [string]$Key)
    $lines = $Frontmatter -split '\r?\n'
    for ($i = 0; $i -lt $lines.Count; $i++) {
        if ($lines[$i] -match "^$([regex]::Escape($Key)):\s*(.*)$") {
            $inline = $Matches[1].Trim()
            if ($inline -and $inline -notmatch '^[>|][+-]?$') {
                return $inline.Trim('"').Trim("'")
            }
            # Block scalar: gather deeper-indented following lines.
            $block = @()
            for ($j = $i + 1; $j -lt $lines.Count; $j++) {
                if ($lines[$j] -match '^\s*$') { $block += ''; continue }
                if ($lines[$j] -match '^(\s+)(.*)$') { $block += $Matches[2]; continue }
                break   # dedented to a new top-level key
            }
            return (($block -join ' ') -replace '\s+', ' ').Trim()
        }
    }
    return $null
}

# "work-plan" -> "Work Plan"; acronyms preserved, minor joining words lowercased
# unless first ("plan-to-spec" -> "Plan to Spec").
function ConvertTo-DisplayName {
    param([string]$Slug)
    $keep  = @{ 'sp' = 'SP'; 'cli' = 'CLI'; 'sos' = 'SoS'; 'ai' = 'AI'; 'tdd' = 'TDD' }
    $minor = @('to', 'a', 'an', 'of', 'the', 'in', 'on', 'and', 'or', 'vs', 'for')
    $parts = $Slug -split '-'
    for ($i = 0; $i -lt $parts.Count; $i++) {
        $w = $parts[$i]
        if ($keep.ContainsKey($w))            { $parts[$i] = $keep[$w] }
        elseif ($i -gt 0 -and $w -in $minor)  { $parts[$i] = $w }
        else                                  { $parts[$i] = $w.Substring(0,1).ToUpper() + $w.Substring(1) }
    }
    $parts -join ' '
}

# Codex short_description: prefer an explicit `codex-short-description` override,
# else the first sentence of `description`, trimmed to a picker-friendly length.
function Get-ShortDescription {
    param([string]$Override, [string]$Description)
    if ($Override) { return $Override.Trim() }
    $d = $Description.Trim()
    # First sentence: up to the first '. ', '! ', '? ' or ';' boundary.
    if ($d -match '^(.*?[.!?])(\s|$)') { $d = $Matches[1] }
    elseif ($d -match '^(.*?);') { $d = $Matches[1] }
    $d = $d.TrimEnd('.', ' ')
    if ($d.Length -gt 90) { $d = $d.Substring(0, 87).TrimEnd() + '...' }
    return $d
}

$errors = @()

# --- Per-skill Codex metadata: skills/<name>/agents/openai.yaml -----------
# Hand-authored SKILL.md is the source of truth; this derives the Codex picker
# metadata beside it. User-invoked skills (disable-model-invocation: true) also
# get policy.allow_implicit_invocation: false so Codex keeps them out of the
# model's reach, matching Claude Code.
#
# Discovery is deliberately FLAT: Agent Plugins 1.0.0 (§7.1) fixes skills at the
# immediate children of skills/ and states clients "MUST NOT recursively search
# deeper descendants". A SKILL.md nested any deeper is invisible to conformant
# hosts, so we treat one as a hard error rather than silently shipping a skill
# nobody can invoke. The category a skill belongs to lives in its `category:`
# frontmatter field, not in its path.
$skillYamlCount = 0
$skillMdFiles = Get-ChildItem -Path $skillsDir -Directory |
    ForEach-Object { Join-Path $_.FullName 'SKILL.md' } |
    Where-Object { Test-Path $_ } |
    ForEach-Object { Get-Item $_ } |
    Sort-Object FullName

# Guard: nothing may hide below the flat layer (excluding the agents/ folders we
# generate ourselves, which never contain a SKILL.md).
$nested = @(Get-ChildItem -Path $skillsDir -Recurse -Filter 'SKILL.md' -File |
    Where-Object { $_.Directory.Parent.FullName -ne $skillsDir })
foreach ($n in $nested) {
    $errors += "$([IO.Path]::GetRelativePath($RepoRoot, $n.FullName) -replace '\\','/'): SKILL.md nested below skills/<name>/ -- Agent Plugins clients will not discover it"
}

foreach ($skillMdFile in $skillMdFiles) {
    $skill = $skillMdFile.Directory
    $skillMd = $skillMdFile.FullName
    $raw = Get-Content -Path $skillMd -Raw

    if ($raw -notmatch '(?s)^---\s*\r?\n(.*?)\r?\n---\s*\r?\n') {
        $errors += "${skillMd}: no frontmatter block"
        continue
    }
    $fm = $Matches[1]

    $skillName = Get-FrontmatterScalar $fm 'name'
    $skillDesc = Get-FrontmatterScalar $fm 'description'
    $override = Get-FrontmatterScalar $fm 'codex-short-description'
    if (-not $skillName) { $skillName = $skill.Name }
    if (-not $skillDesc) { $errors += "${skillMd}: missing description"; continue }

    # User-invoked in Claude Code => must be user-invoked in Codex too.
    $userInvoked = $fm -match '(?m)^disable-model-invocation:\s*true\s*$'

    $display = ConvertTo-DisplayName $skillName
    $short = Get-ShortDescription $override $skillDesc

    $relSkillPath = [IO.Path]::GetRelativePath($RepoRoot, $skillMd) -replace '\\', '/'
    $yaml = @(
        "# Generated from $relSkillPath by scripts/convert-agents-to-codex.ps1 -- do not edit by hand."
        "interface:"
        "  display_name: `"$(ConvertTo-YamlBasicString $display)`""
        "  short_description: `"$(ConvertTo-YamlBasicString $short)`""
    )
    if ($userInvoked) {
        $yaml += @(
            "policy:"
            "  allow_implicit_invocation: false"
        )
    }

    $skillAgentsDir = Join-Path $skill.FullName 'agents'
    New-Item -ItemType Directory -Force $skillAgentsDir | Out-Null
    $yamlPath = Join-Path $skillAgentsDir 'openai.yaml'
    $out = ($yaml -join "`n") + "`n"
    [IO.File]::WriteAllText($yamlPath, $out, [Text.UTF8Encoding]::new($false))
    $skillYamlCount++
}

# Remove openai.yaml for skills that no longer exist (folder deleted). Recurse,
# and only treat an agents/openai.yaml as orphaned if its sibling SKILL.md is gone.
Get-ChildItem -Path $skillsDir -Recurse -Filter 'openai.yaml' -File | ForEach-Object {
    $skillDir = $_.Directory.Parent   # <skill>/agents/openai.yaml -> <skill>
    if ($skillDir -and -not (Test-Path (Join-Path $skillDir.FullName 'SKILL.md'))) {
        Write-Host "Removing stale $([IO.Path]::GetRelativePath($RepoRoot,$_.FullName) -replace '\\','/')" -ForegroundColor Yellow
        Remove-Item $_.FullName -Confirm:$false
    }
}

# --- CLAUDE.md maintainer mirror -----------------------------------------
# AGENTS.md is the canonical maintainer guide (Codex auto-loads it). Mirror it
# to a root CLAUDE.md so Claude Code maintainers auto-load the same text. A git
# symlink would be cleaner but materializes as a plain file on Windows checkout,
# so we generate a real copy with a provenance header instead.
$agentsMd = Join-Path $RepoRoot 'AGENTS.md'
$claudeMd = Join-Path $RepoRoot 'CLAUDE.md'
if (Test-Path $agentsMd) {
    $agentsBody = (Get-Content -Path $agentsMd -Raw) -replace "`r`n", "`n"
    $header = "<!-- Generated from AGENTS.md by scripts/convert-agents-to-codex.ps1 -- do not edit by hand. Edit AGENTS.md instead. -->`n`n"
    [IO.File]::WriteAllText($claudeMd, $header + $agentsBody, [Text.UTF8Encoding]::new($false))
}
else {
    $errors += "AGENTS.md not found -- cannot generate CLAUDE.md mirror"
}

# Count skills (informational): every SKILL.md anywhere under skills/
$skillCount = @($skillMdFiles).Count

# Root plugin.json -- Agent Plugins 1.0.0 manifest (https://agent-plugins.org).
# This is the portable manifest every conformant host reads: Codex, Claude Code,
# Cursor, Copilot, Kiro, VS Code.
#
# The schema is CLOSED: $schema, name, version, description, author, homepage,
# repository, license, keywords, extensions -- and nothing else. Two consequences
# for this pack:
#
#   * No top-level `skills` key. Under Agent Plugins the location is fixed at
#     skills/ (§6.1), and Codex's own `skills` field is documented as a
#     supplement to default discovery rather than a replacement -- so the flat
#     skills/<name>/ layout is found by every host without declaring it.
#   * Codex's `interface` presentation block moves under `extensions` in its
#     reverse-domain namespace (§8.1), which is exactly what that field is for.
#     Hosts ignore namespaces they do not implement.
#
# Metadata mirrors .claude-plugin/plugin.json, which stays the version source of
# truth so the Claude Code and Agent Plugins manifests can never diverge.
$claudeManifest = Get-Content (Join-Path $RepoRoot '.claude-plugin/plugin.json') -Raw | ConvertFrom-Json

$manifestObj = [ordered]@{
    '$schema'   = 'https://agent-plugins.org/schemas/1.0.0/plugin.schema.json'
    name        = $claudeManifest.name
    version     = $claudeManifest.version
    description = $claudeManifest.description
    author      = [ordered]@{
        name = $claudeManifest.author.name
        url  = $claudeManifest.author.url
    }
    homepage    = $claudeManifest.homepage
    repository  = $claudeManifest.repository
    license     = $claudeManifest.license
    keywords    = @($claudeManifest.keywords)
    extensions  = [ordered]@{
        # OpenAI reads only extensions["com.openai"] in a portable manifest
        # (developers.openai.com/plugins/build/plugins); com.openai.codex is not a key it documents.
        'com.openai' = [ordered]@{
            interface = [ordered]@{
                displayName      = 'Ink and Agency'
                shortDescription = 'Writing, sprint, codebase, and decision-support skills plus a decision council.'
                developerName    = $claudeManifest.author.name
                category         = 'Productivity'
                websiteURL       = $claudeManifest.homepage
                # Brand presentation. Paths are plugin-relative and start with './'
                # per Agent Plugins containment (SS4.1). Claude Code's manifest and
                # marketplace schemas have no icon field, so the mark only surfaces
                # in hosts that implement this namespace.
                #
                # PNG, not the SVG source: the mark leans on feTurbulence /
                # feDisplacementMap and mix-blend-mode, which non-browser SVG
                # rasterizers drop. assets/logo.png is a headless-Chrome render of
                # assets/logo.svg -- see the assets row in AGENTS.md to regenerate.
                logo             = './assets/logo.png'
                composerIcon     = './assets/logo.png'
                brandColor       = '#CB0162'
            }
        }
    }
}
# Normalize to LF so output is byte-identical on Windows and Linux (CI sync check)
$json = ($manifestObj | ConvertTo-Json -Depth 5) -replace "`r`n", "`n"
[IO.File]::WriteAllText($manifest, $json + "`n", [Text.UTF8Encoding]::new($false))

# Claude Code plugin manifest (.claude-plugin/plugin.json). Claude Code finds
# SKILL.md one level under skills/, which the flat layout now satisfies on its
# own -- but we keep the array enumerated and regenerated so the manifest states
# the roster explicitly and can never drift from the tree. We regenerate ONLY the
# `skills` array; all other keys are hand-authored here and preserved in place.
# Paths are ./skills/<name>.
$skillFolderPaths = @($skillMdFiles | ForEach-Object {
        './' + ([IO.Path]::GetRelativePath($RepoRoot, $_.Directory.FullName) -replace '\\', '/')
    } | Sort-Object)

$claudeManifestPath = Join-Path $RepoRoot '.claude-plugin/plugin.json'
$claudeObj = [ordered]@{}
foreach ($prop in $claudeManifest.PSObject.Properties) {
    if ($prop.Name -eq 'skills') { continue }   # replaced below; keep all others in order
    $claudeObj[$prop.Name] = $prop.Value
}
$claudeObj['skills'] = $skillFolderPaths
$claudeJson = ($claudeObj | ConvertTo-Json -Depth 5) -replace "`r`n", "`n"
[IO.File]::WriteAllText($claudeManifestPath, $claudeJson + "`n", [Text.UTF8Encoding]::new($false))

Write-Host ""
Write-Host "Generated $skillYamlCount skill openai.yaml files in skills/*/agents/" -ForegroundColor Green
Write-Host "Mirrored AGENTS.md -> CLAUDE.md" -ForegroundColor Green
Write-Host "Manifest plugin.json written (Agent Plugins 1.0.0; $skillCount skills at skills/<name>/)" -ForegroundColor Green
Write-Host "Manifest .claude-plugin/plugin.json written ($($skillFolderPaths.Count) skills enumerated)" -ForegroundColor Green

if ($errors.Count -gt 0) {
    Write-Host ""
    $errors | ForEach-Object { Write-Host "[ERROR] $_" -ForegroundColor Red }
    exit 1
}

# Explicit success code so callers that inspect $LASTEXITCODE (e.g.
# bump-version.ps1) see 0 rather than an unset $null after `& this-script`.
exit 0
