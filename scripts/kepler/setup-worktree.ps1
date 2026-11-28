<#
.SYNOPSIS
Prepares a new worktree of this repo with the gitignored files it needs to run.

.DESCRIPTION
Kepler runs this when it creates a worktree. It copies two gitignored things
from the source checkout into the new worktree:

  1. docs/agents/*.local.* -- the Linear coordinates the agent skills resolve.
  2. watch-pr's node_modules -- without it, two bun suites fail to load.

Kepler stops at the first failing command, so each step here fails softly
instead: it logs the failure, the remaining steps still run, and a summary
prints at the end. The exit code is 0 unless an argument is invalid.

Pass the paths Kepler injects:

  pwsh -NoProfile -NonInteractive -File "<SOURCE_PATH>\scripts\kepler\setup-worktree.ps1" `
    -Source "<SOURCE_PATH>" -Worktree "<WORKTREE_PATH>"

.PARAMETER Source
The checkout to copy from: the primary worktree, or the worktree being forked.

.PARAMETER Worktree
The new worktree to set up.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)][ValidateScript({ Test-Path -LiteralPath $_ -PathType Container })]
    [string]$Source,

    [Parameter(Mandatory)][ValidateScript({ Test-Path -LiteralPath $_ -PathType Container })]
    [string]$Worktree
)

$ErrorActionPreference = 'Stop'
$failures = [System.Collections.Generic.List[string]]::new()

function Write-Step([string]$Message) { Write-Host "[setup] $Message" }

function Add-Failure([string]$Message) {
    Write-Host "[setup] WARN: $Message" -ForegroundColor Yellow
    $failures.Add($Message)
}

# Robocopy exit codes below 8 mean success (files copied, skipped, or extra).
function Copy-Tree([string]$From, [string]$To, [string[]]$Files = @(), [string[]]$Options = @()) {
    robocopy $From $To @Files @Options /R:0 /W:0 /NJH /NJS /NP /NDL /NFL | Out-Null
    $code = $LASTEXITCODE
    $global:LASTEXITCODE = 0
    return $code -lt 8
}

function Find-Bun {
    $onPath = Get-Command bun -ErrorAction SilentlyContinue
    if ($onPath) { return $onPath.Source }
    $default = Join-Path $env:USERPROFILE '.bun\bin\bun.exe'
    if (Test-Path -LiteralPath $default) { return $default }
    return $null
}

function Invoke-BunInstall([string]$Directory) {
    $bun = Find-Bun
    if (-not $bun) {
        Add-Failure "bun not found; cannot install in $Directory"
        return $false
    }
    Write-Step "bun install --frozen-lockfile in $Directory"
    & $bun install --frozen-lockfile --cwd $Directory | Out-Host
    $ok = $LASTEXITCODE -eq 0
    $global:LASTEXITCODE = 0
    if (-not $ok) { Add-Failure "bun install failed in $Directory" }
    return $ok
}

function Copy-AgentDocs {
    $from = Join-Path $Source 'docs\agents'
    $to = Join-Path $Worktree 'docs\agents'
    if (-not (Test-Path -LiteralPath $from)) {
        Add-Failure "no docs\agents in $Source; skipped the *.local.* copy"
        return
    }
    if (Copy-Tree $from $to -Files '*.local.*') {
        Write-Step 'copied docs\agents\*.local.*'
    } else {
        Add-Failure 'robocopy failed copying docs\agents\*.local.*'
    }
}

function Copy-WatchPrModules {
    $relative = 'plugins\ph-build\skills\dispatch\scripts'
    $fromDir = Join-Path $Source $relative
    $toDir = Join-Path $Worktree $relative
    $toLock = Join-Path $toDir 'bun.lock'

    if (-not (Test-Path -LiteralPath $toLock)) {
        Write-Step "no $relative\bun.lock in this branch; skipped node_modules"
        return
    }

    # Install into the source first, so this and every later worktree can copy it.
    $fromModules = Join-Path $fromDir 'node_modules'
    if (-not (Test-Path -LiteralPath $fromModules)) {
        Write-Step "no node_modules in $fromDir; installing it there first"
        if (-not (Invoke-BunInstall $fromDir)) {
            # The source install failed; installing straight into the worktree still works.
            Invoke-BunInstall $toDir | Out-Null
            return
        }
    }

    if (Copy-Tree $fromModules (Join-Path $toDir 'node_modules') -Options '/E') {
        Write-Step 'copied watch-pr node_modules'
    } else {
        Add-Failure 'robocopy failed copying watch-pr node_modules'
        Invoke-BunInstall $toDir | Out-Null
        return
    }

    # A branch with a different lockfile needs more than the copy. bun fetches only the difference.
    $fromLock = Join-Path $fromDir 'bun.lock'
    $same = (Test-Path -LiteralPath $fromLock) -and
        ((Get-FileHash -LiteralPath $fromLock).Hash -eq (Get-FileHash -LiteralPath $toLock).Hash)
    if (-not $same) {
        Write-Step 'bun.lock differs from the source; reconciling'
        Invoke-BunInstall $toDir | Out-Null
    }
}

foreach ($step in 'Copy-AgentDocs', 'Copy-WatchPrModules') {
    try {
        & $step
    } catch {
        Add-Failure "$step threw: $($_.Exception.Message)"
    }
}

if ($failures.Count -eq 0) {
    Write-Step 'done'
} else {
    Write-Host "[setup] finished with $($failures.Count) warning(s):" -ForegroundColor Yellow
    $failures | ForEach-Object { Write-Host "  - $_" -ForegroundColor Yellow }
}
exit 0
