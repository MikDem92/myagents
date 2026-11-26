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
    .\install.ps1
.EXAMPLE
    .\install.ps1 -Scope Workspace -Workspace C:\code\my-project
.EXAMPLE
    .\install.ps1 -Uninstall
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
    $roleDir = Join-Path $PSScriptRoot $role
    $agentFile = Join-Path $roleDir "$role.agent.md"
    [pscustomobject]@{ Source = $agentFile; Target = Join-Path $agentsDir "$role.agent.md"; Kind = 'agent' }
    $roleSkills = Join-Path $roleDir 'skills'
    if (Test-Path -LiteralPath $roleSkills) {
        Get-ChildItem -LiteralPath $roleSkills -Directory |
            Where-Object { Test-Path -LiteralPath (Join-Path $_.FullName 'SKILL.md') } |
            ForEach-Object {
                [pscustomobject]@{ Source = $_.FullName; Target = Join-Path $skillsDir $_.Name; Kind = 'skill' }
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
    Write-Host 'Uninstall complete.'
    return
}

New-Item -ItemType Directory -Force -Path $agentsDir, $skillsDir | Out-Null

$skipped = 0
foreach ($item in $items) {
    if (-not (Test-Path -LiteralPath $item.Source)) {
        throw "Missing source: $($item.Source)"
    }
    if (Test-Path -LiteralPath $item.Target) {
        if (-not $Force) {
            Write-Warning "Exists, skipped (use -Force to overwrite): $($item.Target)"
            $skipped++
            continue
        }
        Remove-Item -LiteralPath $item.Target -Recurse -Force
    }
    Copy-Item -LiteralPath $item.Source -Destination $item.Target -Recurse
    Write-Host "Installed $($item.Kind): $($item.Target)"
}

Write-Host ''
Write-Host "Done ($Scope scope). Agents: $agentsDir  Skills: $skillsDir"
if ($skipped -gt 0) { Write-Host "$skipped item(s) skipped because they already exist." }
Write-Host 'Start a new chat in VS Code (Copilot harness) and pick "leader" from the agent dropdown.'
