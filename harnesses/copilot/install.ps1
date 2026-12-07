<#
.SYNOPSIS
    Installs (or uninstalls) the leader/senior/junior Copilot agents and their skills.

.PARAMETER Scope
    User      - install to ~/.copilot/agents and ~/.copilot/skills (all workspaces).
    Workspace - install to <Workspace>/.github/agents and <Workspace>/.github/skills.

.PARAMETER Workspace
    Target project folder when -Scope Workspace is used. Defaults to the current directory.

.PARAMETER Force
    Overwrite agents/skills that already exist at the destination.

.PARAMETER Uninstall
    Remove the agents and skills installed by this script from the destination.

.EXAMPLE
    .\harnesses\copilot\install.ps1
.EXAMPLE
    .\harnesses\copilot\install.ps1 -Scope Workspace -Workspace C:\code\my-project
.EXAMPLE
    .\harnesses\copilot\install.ps1 -Uninstall
#>
[CmdletBinding()]
param(
    [ValidateSet('User', 'Workspace')]
    [string]$Scope = 'User',
    [string]$Workspace = (Get-Location).Path,
    [switch]$Force,
    [switch]$Uninstall
)

$ErrorActionPreference = 'Stop'
$roles = @('leader', 'senior', 'junior')
$repoRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$srcDir = Join-Path $repoRoot 'src'
$fmDir = Join-Path $PSScriptRoot 'frontmatter'

if ($Scope -eq 'User') {
    $base = Join-Path $HOME '.copilot'
} else {
    if (-not (Test-Path -LiteralPath $Workspace -PathType Container)) {
        throw "Workspace folder not found: $Workspace"
    }
    $base = Join-Path (Resolve-Path -LiteralPath $Workspace).Path '.github'
}
$agentsDir = Join-Path $base 'agents'
$skillsDir = Join-Path $base 'skills'

$items = foreach ($role in $roles) {
    $roleDir = Join-Path $srcDir $role
    [pscustomobject]@{
        Kind         = 'agent'
        Frontmatter  = Join-Path $fmDir "$role.yaml"
        Instructions = Join-Path $roleDir 'instructions.md'
        Target       = Join-Path $agentsDir "myagents-$role.agent.md"
    }
    $roleSkills = Join-Path $roleDir 'skills'
    if (Test-Path -LiteralPath $roleSkills) {
        Get-ChildItem -LiteralPath $roleSkills -Directory |
            Where-Object { Test-Path -LiteralPath (Join-Path $_.FullName 'SKILL.md') } |
            ForEach-Object {
                [pscustomobject]@{
                    Kind   = 'skill'
                    Source = $_.FullName
                    Target = Join-Path $skillsDir $_.Name
                }
            }
    }
}

if ($Uninstall) {
    foreach ($item in $items) {
        if (Test-Path -LiteralPath $item.Target) {
            Remove-Item -LiteralPath $item.Target -Recurse -Force
            Write-Host "Removed $($item.Kind): $($item.Target)"
        }
    }
    foreach ($role in $roles) {
        $legacyTarget = Join-Path $agentsDir "$role.agent.md"
        if (Test-Path -LiteralPath $legacyTarget) {
            Remove-Item -LiteralPath $legacyTarget -Force
            Write-Host "Removed legacy agent: $legacyTarget"
        }
    }
    Write-Host 'Uninstall complete.'
    return
}

foreach ($item in $items) {
    if ($item.Kind -eq 'agent') {
        if (-not (Test-Path -LiteralPath $item.Frontmatter)) {
            throw "Missing frontmatter source: $($item.Frontmatter)"
        }
        if (-not (Test-Path -LiteralPath $item.Instructions)) {
            throw "Missing instructions source: $($item.Instructions)"
        }
    } else {
        if (-not (Test-Path -LiteralPath $item.Source)) {
            throw "Missing source: $($item.Source)"
        }
    }
}

New-Item -ItemType Directory -Force -Path $agentsDir, $skillsDir | Out-Null
$utf8NoBom = New-Object System.Text.UTF8Encoding $false

$skipped = 0
foreach ($item in $items) {
    if (Test-Path -LiteralPath $item.Target) {
        if (-not $Force) {
            Write-Warning "Exists, skipped (use -Force to overwrite): $($item.Target)"
            $skipped++
            continue
        }
        Remove-Item -LiteralPath $item.Target -Recurse -Force
    }
    if ($item.Kind -eq 'agent') {
        $fm = [System.IO.File]::ReadAllText($item.Frontmatter, $utf8NoBom)
        $inst = [System.IO.File]::ReadAllText($item.Instructions, $utf8NoBom)
        $composed = $fm.TrimEnd("`r", "`n") + "`n" + $inst.TrimStart("`r", "`n")
        [System.IO.File]::WriteAllText($item.Target, $composed, $utf8NoBom)
    } else {
        Copy-Item -LiteralPath $item.Source -Destination $item.Target -Recurse
    }
    Write-Host "Installed $($item.Kind): $($item.Target)"
}

foreach ($role in $roles) {
    $legacyTarget = Join-Path $agentsDir "$role.agent.md"
    if (Test-Path -LiteralPath $legacyTarget) {
        Write-Warning "Legacy agent file found: $legacyTarget (from an older install). Run with -Uninstall to remove it, or delete it manually."
    }
}

Write-Host ''
Write-Host "Done ($Scope scope). Agents: $agentsDir  Skills: $skillsDir"
if ($skipped -gt 0) { Write-Host "$skipped item(s) skipped because they already exist." }
Write-Host 'Start a new chat in VS Code (Copilot harness) and pick "myagents-leader" from the agent dropdown.'
