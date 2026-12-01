#Requires -Version 5.1
<#
.SYNOPSIS
    Non-destructive tests for scripts/bootstrap.ps1 and scripts/install.ps1:
    argument validation, exit codes and dry runs. Nothing is installed.

.PARAMETER Shell
    PowerShell executable used to run the scripts under test ('pwsh' or 'powershell').

.EXAMPLE
    .\tests\Test-Scripts.ps1
    .\tests\Test-Scripts.ps1 -Shell powershell
#>
[CmdletBinding()]
param([string] $Shell = $(if ($PSVersionTable.PSVersion.Major -ge 6) { 'pwsh' } else { 'powershell' }))

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$install = Join-Path $root 'scripts\install.ps1'
$bootstrap = Join-Path $root 'scripts\bootstrap.ps1'
$status = Join-Path $root 'scripts\status.ps1'
$setup = Join-Path $root 'setup.ps1'
$setupClaude = Join-Path $root 'scripts\setup-claude.ps1'
$failures = 0

function Invoke-Case([string] $Name, [int] $ExpectedExit, [string[]] $Arguments, [string] $ExpectOutput) {
    $output = & $Shell -NoProfile -NonInteractive -ExecutionPolicy Bypass -File @Arguments 2>&1 | Out-String
    $code = $LASTEXITCODE
    $ok = ($code -eq $ExpectedExit)
    if ($ok -and $ExpectOutput -and ($output -notmatch $ExpectOutput)) { $ok = $false }
    if ($ok) {
        Write-Host "PASS  $Name (exit $code)" -ForegroundColor Green
    } else {
        Write-Host "FAIL  $Name (exit $code, expected $ExpectedExit$(if ($ExpectOutput) { ", output matching '$ExpectOutput'" }))" -ForegroundColor Red
        Write-Host ($output -split "`n" | ForEach-Object { "      $_" } | Out-String)
        $script:failures++
    }
}

Write-Host "Testing with: $Shell"

# --- invalid input -> exit 2, nothing changed
Invoke-Case 'install: unknown group' 2 @($install, '-Group', 'nope') 'Invalid group\(s\): nope'
Invoke-Case 'install: one unknown among valid' 2 @($install, '-Group', 'web,bogus') 'Invalid group\(s\): bogus'
Invoke-Case 'install: empty group' 2 @($install, '-Group', ',') 'valid groups: core, ai, terminal, web, recon, passwords, reversing, utilities, claude-extensions, claude-tools, all'
Invoke-Case 'setup-claude: -Check with -Update' 2 @($setupClaude, '-Check', '-Update') 'cannot be combined'
Invoke-Case 'install: missing catalog' 2 @($install, '-Group', 'core', '-DryRun', '-CatalogPath', 'C:\does\not\exist.json') 'Catalog not found'
Invoke-Case 'bootstrap: unknown bucket' 2 @($bootstrap, '-Bucket', 'nope') 'Unknown bucket'
Invoke-Case 'status: unknown group' 2 @($status, '-Group', 'nope') 'Invalid group\(s\): nope'

# --- no group and no console -> usage error instead of opening the checklist
Invoke-Case 'install: no group, non-interactive' 2 @($install, '-DryRun') 'No group given and no console'
Invoke-Case 'install: -Interactive, non-interactive' 2 @($install, '-Group', 'core', '-Interactive', '-DryRun') 'no console'
Invoke-Case 'install: unknown tool' 2 @($install, '-Group', 'core', '-Exclude', 'nope', '-DryRun') 'Unknown tool\(s\): nope'

# --- -Include / -Exclude pick single tools; metapackages only for groups chosen in full
Invoke-Case 'dry run: -Exclude' 0 @($install, '-Group', 'reversing', '-Exclude', 'cutter,hxd', '-DryRun') '5 tool\(s\): ghidra, x64dbg, radare2, dnspyex, sysinternals'
Invoke-Case 'dry run: -Exclude skips the metapackage' 0 @($install, '-Group', 'utilities', '-Exclude', 'putty', '-DryRun') 'No group was chosen in full'
Invoke-Case 'dry run: -Include only' 0 @($install, '-Include', 'claude-gui,nmap', '-DryRun') '2 tool\(s\): claude-gui, nmap'
Invoke-Case 'dry run: -Group all registers only all' 0 @($install, '-Group', 'all', '-DryRun') '(?s)scoop-security-add/all\s+scoop\s+(would register|registered)(?!.*scoop-security-add/core\s)'
Invoke-Case 'dry run: Claude uses the per-user exe' 0 @($install, '-Group', 'ai', '-DryRun', '-NoWinGet') 'claude-gui\s+exe'
Invoke-Case 'dry run: web needs nonportable and java' 0 @($install, '-Group', 'web', '-DryRun') 'Buckets needed: extras, java, main, nonportable, scoop-security-add'
Invoke-Case 'dry run: own manifests come from this bucket' 0 @($install, '-Group', 'recon', '-DryRun') 'scoop-security-add/subfinder'
Invoke-Case 'dry run: Burp is reported, not failed, without admin' 0 @($install, '-Include', 'burp-suite', '-DryRun') 'burp-suite\s+scoop\s+(needs admin|would install)'
Invoke-Case 'dry run: Claude-Red is a skill repository' 0 @($install, '-Include', 'claude-red', '-DryRun') 'claude-red\s+claude-skill-repo\s+would (install|update)'

# --- the checklist itself, driven by scripted key presses
. (Join-Path $root 'scripts\lib\Common.ps1')
. (Join-Path $root 'scripts\lib\Picker.ps1')
$cat = Get-Catalog -Path (Join-Path $root 'groups.json')
function Invoke-Picker([string[]] $Preselect, [string[]] $Keys) {
    $queue = New-Object System.Collections.Queue
    foreach ($k in $Keys) { $queue.Enqueue((New-Object ConsoleKeyInfo ' ', ([ConsoleKey] $k), $false, $false, $false)) }
    return Select-CatalogTools $cat $Preselect { $queue.Dequeue() } 6>$null
}
$aiNames = @(Get-GroupTools -Catalog $cat -Group ai | ForEach-Object { $_.name })
$coreNames = @(Get-GroupTools -Catalog $cat -Group core | ForEach-Object { $_.name })
$pickerCases = @(
    @{ Name = 'picker: Enter keeps the preselection'; Got = (Invoke-Picker @('ai') @('Enter')); Want = $aiNames }
    @{ Name = 'picker: N then Space on a group header'; Got = (Invoke-Picker @('ai') @('N', 'Spacebar', 'Enter')); Want = $coreNames }
    @{ Name = 'picker: Space on a tool removes it'; Got = (Invoke-Picker @('core') @('DownArrow', 'Spacebar', 'Enter')); Want = @($coreNames | Select-Object -Skip 1) }
    @{ Name = 'picker: Escape cancels'; Got = (Invoke-Picker @('core') @('Escape')); Want = $null }
)
foreach ($c in $pickerCases) {
    if ("$($c.Got -join ',')" -eq "$($c.Want -join ',')" -and ($null -eq $c.Got) -eq ($null -eq $c.Want)) { Write-Host "PASS  $($c.Name)" -ForegroundColor Green }
    else { Write-Host "FAIL  $($c.Name): got '$($c.Got -join ',')', want '$($c.Want -join ',')'" -ForegroundColor Red; $failures++ }
}

# --- dry runs -> exit 0 and list the expected tools
Invoke-Case 'dry run: core' 0 @($install, '-Group', 'core', '-DryRun') '4 tool\(s\): git, 7zip, uv, jdk'
Invoke-Case 'dry run: web' 0 @($install, '-Group', 'web', '-DryRun') '7 tool\(s\): zaproxy, burp-suite, mitmproxy, sqlmap, ffuf, gobuster, nuclei'
Invoke-Case 'dry run: reversing' 0 @($install, '-Group', 'reversing', '-DryRun') '7 tool\(s\): ghidra, x64dbg, radare2, cutter, hxd, dnspyex, sysinternals'
Invoke-Case 'dry run: claude-tools' 0 @($install, '-Group', 'claude-tools', '-DryRun') '6 tool\(s\): rtk, graphify, headroom, ponytail, context-mode, claude-mem'
Invoke-Case 'dry run: claude-tools integrations' 0 @($install, '-Group', 'claude-tools', '-DryRun') 'Configuring 3 integration\(s\)'
Invoke-Case 'dry run: -ScoopOnly skips integrations' 0 @($install, '-Group', 'claude-tools', '-DryRun', '-ScoopOnly') '1 tool\(s\): rtk'
Invoke-Case 'dry run: ai' 0 @($install, '-Group', 'ai', '-DryRun') '2 tool\(s\): claude-code, claude-gui'
Invoke-Case 'dry run: case-insensitive + comma list' 0 @($install, '-Group', 'TERMINAL,utilities', '-DryRun') '6 tool\(s\)'
Invoke-Case 'dry run: all = every tool once' 0 @($install, '-Group', 'all', '-DryRun') '58 tool\(s\)'
Invoke-Case 'dry run: all + web does not duplicate' 0 @($install, '-Group', 'all,web', '-DryRun') '58 tool\(s\)'
Invoke-Case 'dry run: claude-extensions' 0 @($install, '-Group', 'claude-extensions', '-DryRun') '19 tool\(s\): commit-commands'
Invoke-Case 'dry run: claude-extensions needs main/claude-code' 0 @($install, '-Group', 'claude-extensions', '-DryRun') 'Buckets needed: main, scoop-security-add'
Invoke-Case 'dry run: -ScoopOnly drops winget' 0 @($install, '-Group', 'ai', '-DryRun', '-ScoopOnly') '1 tool\(s\): claude-code'

# --- status.ps1 runs and only reports (0 = all installed, 1 = something missing)
$null = & $Shell -NoProfile -NonInteractive -ExecutionPolicy Bypass -File $status -Group terminal,claude-extensions 2>&1
if ($LASTEXITCODE -in 0, 1) { Write-Host "PASS  status: reports (exit $LASTEXITCODE)" -ForegroundColor Green }
else { Write-Host "FAIL  status: exit $LASTEXITCODE" -ForegroundColor Red; $failures++ }

# --- setup-claude.ps1 -Check only reports (0 = SUCCESS, 1 = PARTIAL/FAILED)
$null = & $Shell -NoProfile -NonInteractive -ExecutionPolicy Bypass -File $setupClaude -Check 2>&1
if ($LASTEXITCODE -in 0, 1) { Write-Host "PASS  setup-claude -Check: reports (exit $LASTEXITCODE)" -ForegroundColor Green }
else { Write-Host "FAIL  setup-claude -Check: exit $LASTEXITCODE" -ForegroundColor Red; $failures++ }

# --- setup.ps1 must parse as a script block (that is how 'irm ... | iex' runs it)
try {
    $null = [scriptblock]::Create((Get-Content -LiteralPath $setup -Raw))
    Write-Host 'PASS  setup: parses as a script block' -ForegroundColor Green
} catch { Write-Host "FAIL  setup: $($_.Exception.Message)" -ForegroundColor Red; $failures++ }

if ($failures) {
    Write-Host "$failures test(s) failed" -ForegroundColor Red
    exit 1
}
Write-Host 'All script tests passed' -ForegroundColor Green
exit 0
