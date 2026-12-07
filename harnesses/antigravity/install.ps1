<#
.SYNOPSIS
    Installs (or uninstalls) the myagents Antigravity plugin (leader/senior/junior agents and skills).

.PARAMETER Scope
    User      - install to ~/.gemini/config/plugins/myagents (all workspaces).
    Workspace - install to <Workspace>/.agents/plugins/myagents.

.PARAMETER Workspace
    Target project folder when -Scope Workspace is used. Defaults to the current directory.

.PARAMETER Force
    Overwrite an existing myagents plugin at the destination.

.PARAMETER Uninstall
    Remove the myagents plugin installed by this script from the destination.

.EXAMPLE
    .\harnesses\antigravity\install.ps1
.EXAMPLE
    .\harnesses\antigravity\install.ps1 -Scope Workspace -Workspace C:\code\my-project
.EXAMPLE
    .\harnesses\antigravity\install.ps1 -Uninstall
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
$manifestSrc = Join-Path $PSScriptRoot 'plugin.json'

if ($Scope -eq 'User') {
    $pluginDir = Join-Path $HOME '.gemini\config\plugins\myagents'
} else {
    if (-not (Test-Path -LiteralPath $Workspace -PathType Container)) {
        throw "Workspace folder not found: $Workspace"
    }
    $resolvedWorkspace = (Resolve-Path -LiteralPath $Workspace).Path
    $pluginDir = Join-Path $resolvedWorkspace '.agents\plugins\myagents'
}

if ($Uninstall) {
    if (Test-Path -LiteralPath $pluginDir) {
        Remove-Item -LiteralPath $pluginDir -Recurse -Force
        Write-Host "Removed plugin: $pluginDir"
    } else {
        Write-Host "Nothing to remove: $pluginDir"
    }
    Write-Host 'Uninstall complete.'
    return
}

if (-not (Test-Path -LiteralPath $manifestSrc)) {
    throw "Missing plugin manifest: $manifestSrc"
}

$agentSpecs = foreach ($role in $roles) {
    $fmPath = Join-Path $fmDir "$role.yaml"
    $instPath = Join-Path $srcDir "$role\instructions.md"
    if (-not (Test-Path -LiteralPath $fmPath)) {
        throw "Missing frontmatter source: $fmPath"
    }
    if (-not (Test-Path -LiteralPath $instPath)) {
        throw "Missing instructions source: $instPath"
    }
    [pscustomobject]@{
        Role         = $role
        Frontmatter  = $fmPath
        Instructions = $instPath
    }
}

$skillDirs = foreach ($role in $roles) {
    $roleSkills = Join-Path $srcDir "$role\skills"
    if (Test-Path -LiteralPath $roleSkills) {
        Get-ChildItem -LiteralPath $roleSkills -Directory |
            Where-Object { Test-Path -LiteralPath (Join-Path $_.FullName 'SKILL.md') }
    }
}

if (Test-Path -LiteralPath $pluginDir) {
    if (-not $Force) {
        Write-Warning "Exists, skipped (use -Force to overwrite): $pluginDir"
        return
    }
    Remove-Item -LiteralPath $pluginDir -Recurse -Force
}

$agentsDir = Join-Path $pluginDir 'agents'
$skillsDir = Join-Path $pluginDir 'skills'
New-Item -ItemType Directory -Force -Path $agentsDir, $skillsDir | Out-Null
$utf8NoBom = New-Object System.Text.UTF8Encoding $false

$manifestContent = [System.IO.File]::ReadAllText($manifestSrc, $utf8NoBom)
[System.IO.File]::WriteAllText((Join-Path $pluginDir 'plugin.json'), $manifestContent, $utf8NoBom)
Write-Host "Installed manifest: $(Join-Path $pluginDir 'plugin.json')"

foreach ($spec in $agentSpecs) {
    $fm = [System.IO.File]::ReadAllText($spec.Frontmatter, $utf8NoBom)
    $inst = [System.IO.File]::ReadAllText($spec.Instructions, $utf8NoBom)
    $composed = $fm.TrimEnd("`r", "`n") + "`n" + $inst.TrimStart("`r", "`n")
    $target = Join-Path $agentsDir "myagents-$($spec.Role).md"
    [System.IO.File]::WriteAllText($target, $composed, $utf8NoBom)
    Write-Host "Installed agent: $target"
}

foreach ($skill in $skillDirs) {
    $target = Join-Path $skillsDir $skill.Name
    Copy-Item -LiteralPath $skill.FullName -Destination $target -Recurse
    Write-Host "Installed skill: $target"
}

Write-Host ''
Write-Host "Done ($Scope scope). Plugin installed at: $pluginDir"
Write-Host 'Launch with "agy --agent myagents-leader" or manage the "myagents" plugin in Antigravity Customizations.'
