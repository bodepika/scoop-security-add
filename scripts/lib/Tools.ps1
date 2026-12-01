#Requires -Version 5.1
<#
.SYNOPSIS
    Per-source detection and installation helpers (Scoop, npm, uv tools, WinGet, direct MSIX,
    Claude Code plugins and skills). Dot-source after Common.ps1.
.NOTES
    Test-* functions only read state and are shared by install.ps1 and status.ps1.
    Install functions return a status string: installed, updated, up to date, or throw.
#>

Set-StrictMode -Version 3.0

function Invoke-Native {
    <# Runs a native command and returns its exit code and stdout lines. Stderr is discarded.
       ErrorActionPreference is relaxed so Windows PowerShell 5.1 does not turn stderr into terminating errors. #>
    param([string] $FilePath, [string[]] $ArgumentList)
    $ErrorActionPreference = 'Continue'
    $out = & $FilePath @ArgumentList 2>$null
    return [pscustomobject]@{ Code = $LASTEXITCODE; Out = @($out | ForEach-Object { "$_" }) }
}

function ConvertFrom-JsonResult($Lines) {
    <# Parses the last JSON object line printed by 'claude ... --json'. #>
    $line = @($Lines | Where-Object { $_.TrimStart().StartsWith('{') }) | Select-Object -Last 1
    if (-not $line) { return $null }
    try { return $line | ConvertFrom-Json } catch { return $null }
}

# ---------------------------------------------------------------------------- prerequisites

function Get-MissingPrerequisite($Tool) {
    return @(@(Get-ToolProperty $Tool 'requires' @()) | Where-Object { -not (Test-ScoopApp (Split-ScoopReference $_).App) })
}

function Install-Prerequisite($Tool) {
    foreach ($req in (Get-MissingPrerequisite $Tool)) {
        Write-Info "Installing prerequisite $req"
        & scoop install $req | Out-Host
        if (-not (Test-ScoopApp (Split-ScoopReference $req).App)) { throw "prerequisite $req could not be installed" }
    }
    Update-SessionPath
}

# ---------------------------------------------------------------------------- npm

function Get-NpmCommand {
    # Prefer npm.cmd: npm.ps1 may be blocked by the execution policy.
    foreach ($name in 'npm.cmd', 'npm') {
        $cmd = Get-Command $name -ErrorAction SilentlyContinue
        if ($cmd) { return $cmd.Source }
    }
    return $null
}

function Test-NpmTool($Tool) {
    $npm = Get-NpmCommand
    if (-not $npm) { return $false }
    return ((Invoke-Native $npm @('ls', '--global', '--depth=0', $Tool.package)).Code -eq 0)
}

# ---------------------------------------------------------------------------- uv tools (Python CLIs)

function Sync-UvEnvironment {
    <# main/uv stores UV_TOOL_DIR etc. in the user environment; a shell opened before uv was installed lacks
       them, and uv would then look for (and install) tools in ~\.local\bin instead. #>
    if (-not (Test-IsWindows)) { return }
    foreach ($name in 'UV_TOOL_DIR', 'UV_TOOL_BIN_DIR', 'UV_PYTHON_INSTALL_DIR', 'UV_PYTHON_BIN_DIR', 'UV_CACHE_DIR') {
        $value = [Environment]::GetEnvironmentVariable($name, 'User')
        if ($value -and -not [Environment]::GetEnvironmentVariable($name, 'Process')) { Set-Item -Path "Env:$name" -Value $value }
    }
    $bin = $env:UV_TOOL_BIN_DIR
    if ($bin -and -not (@($env:Path.Split(';')) -contains $bin)) { $env:Path = "$env:Path;$bin" }
}

function Get-UvCommand {
    Sync-UvEnvironment
    $cmd = Get-Command 'uv.exe', 'uv' -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($cmd) { return $cmd.Source }
    return $null
}

function Get-UvDistributionName($Tool) {
    <# 'headroom-ai[mcp]' -> 'headroom-ai' (the name 'uv tool list/upgrade' use). #>
    return ($Tool.package -split '\[', 2)[0].Trim().ToLowerInvariant()
}

$script:UvTools = $null
function Get-UvToolNames([switch] $Refresh) {
    if ($Refresh -or $null -eq $script:UvTools) {
        $script:UvTools = @()
        $uv = Get-UvCommand
        if ($uv) {
            # Lines look like 'headroom-ai v0.44.0'; executables follow as '- name'.
            $r = Invoke-Native $uv @('tool', 'list')
            if ($r.Code -eq 0) {
                $script:UvTools = @($r.Out | Where-Object { $_ -match '^\S+\s+v\d' } | ForEach-Object { ($_ -split '\s+')[0].ToLowerInvariant() })
            }
        }
    }
    return $script:UvTools
}

function Get-UvToolState($Tool) {
    <# 'uv' (managed by uv), 'external' (command on PATH from another installer, e.g. pip) or 'missing'. #>
    if ((Get-UvToolNames) -contains (Get-UvDistributionName $Tool)) { return 'uv' }
    $cmd = Get-ToolProperty $Tool 'command'
    if ($cmd -and (Get-Command $cmd -CommandType Application -ErrorAction SilentlyContinue)) { return 'external' }
    return 'missing'
}

function Install-UvTool($Tool, [string] $State) {
    $uv = Get-UvCommand
    if (-not $uv) { throw 'uv not found (install main/uv)' }
    if ($State -eq 'uv') {
        $name = Get-UvDistributionName $Tool
        Write-Info "uv tool upgrade $name"
        & $uv tool upgrade $name | Out-Host
        if ($LASTEXITCODE -ne 0) { throw "uv tool upgrade exited with $LASTEXITCODE" }
        return 'updated'
    }
    $uvArgs = @('tool', 'install')
    $python = Get-ToolProperty $Tool 'python'
    if ($python) { $uvArgs += @('--python', $python) }   # uv downloads a managed Python when it is missing
    $uvArgs += $Tool.package
    Write-Info "uv $($uvArgs -join ' ')"
    & $uv @uvArgs | Out-Host
    $code = $LASTEXITCODE
    $null = Get-UvToolNames -Refresh
    if ($code -ne 0 -or (Get-UvToolState $Tool) -ne 'uv') { throw "uv tool install exited with $code" }
    return 'installed'
}

# ---------------------------------------------------------------------------- WinGet

$script:WinGetUsable = $null
function Test-WinGetUsable {
    <# winget can exist but be blocked by policy (AppLocker, disabled App Installer); check that it runs. #>
    if ($null -eq $script:WinGetUsable) {
        $script:WinGetUsable = $false
        if (Test-Command winget) {
            try { $script:WinGetUsable = ((Invoke-Native 'winget' @('--version')).Code -eq 0) } catch { $script:WinGetUsable = $false }
        }
    }
    return $script:WinGetUsable
}

function Test-WinGetPackage([string] $Id) {
    if (-not (Test-WinGetUsable)) { return $false }
    return ((Invoke-Native 'winget' @('list', '--id', $Id, '--exact', '--accept-source-agreements', '--disable-interactivity')).Code -eq 0)
}

# ---------------------------------------------------------------------------- MSIX / AppX

$script:AppxReady = $false
function Get-AppxPackageSafe([string] $Name) {
    <# Get-AppxPackage, loading the Appx module through Windows PowerShell compatibility on PowerShell 7. #>
    if (-not (Test-IsWindows)) { return $null }
    if (-not $script:AppxReady) {
        if ($PSVersionTable.PSVersion.Major -ge 6) {
            Import-Module Appx -UseWindowsPowerShell -WarningAction SilentlyContinue -ErrorAction Stop
        }
        $script:AppxReady = $true
    }
    return Get-AppxPackage -Name $Name -ErrorAction SilentlyContinue | Select-Object -First 1
}

function Get-DesktopAppVersion($Tool) {
    <# Version of a desktop app installed by any route (MSIX or classic installer), or $null. #>
    $direct = Get-ToolProperty $Tool 'direct'
    if ($direct) {
        $pkg = Get-AppxPackageSafe $direct.appxName
        if ($pkg) { return "$($pkg.Version)" }
        $key = Get-ToolProperty $direct 'uninstallKey'
        if ($key) {
            foreach ($hive in 'HKCU:', 'HKLM:') {
                $path = "$hive\Software\Microsoft\Windows\CurrentVersion\Uninstall\$key"
                if (Test-Path -LiteralPath $path) {
                    $v = (Get-ItemProperty -LiteralPath $path -ErrorAction SilentlyContinue).DisplayVersion
                    if ($v) { return "$v" } else { return 'unknown' }
                }
            }
        }
    }
    if (Test-WinGetPackage $Tool.package) { return 'unknown' }
    return $null
}

function Test-DesktopTool($Tool) { return [bool] (Get-DesktopAppVersion $Tool) }

function Read-MsixIdentity([string] $Path) {
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $zip = [IO.Compression.ZipFile]::OpenRead($Path)
    try {
        $entry = $zip.GetEntry('AppxManifest.xml')
        if (-not $entry) { throw 'AppxManifest.xml not found: not an MSIX package' }
        $reader = New-Object IO.StreamReader($entry.Open())
        try { [xml] $xml = $reader.ReadToEnd() } finally { $reader.Dispose() }
        $id = $xml.Package.Identity
        return [pscustomobject]@{ Name = $id.Name; Version = $id.Version; Publisher = $id.Publisher }
    } finally { $zip.Dispose() }
}

function Install-DirectMsix($Tool) {
    <# Downloads the vendor's signed MSIX and installs it per user with Add-AppxPackage (no WinGet, no admin). #>
    $direct = $Tool.direct
    $arch = Get-OSArchitecture
    $url = Get-ToolProperty $direct.url $arch
    if (-not $url) { $url = $direct.url.x64 }   # Windows 11 on ARM runs x64 packages
    $file = Join-Path ([IO.Path]::GetTempPath()) ("{0}-{1}-{2}.msix" -f $Tool.name, $arch, $PID)
    try {
        Write-Info "Downloading $url"
        $oldProgress = $ProgressPreference
        $ProgressPreference = 'SilentlyContinue'   # Invoke-WebRequest is very slow with a progress bar on 5.1
        try { Invoke-WebRequest -Uri $url -OutFile $file -UseBasicParsing } finally { $ProgressPreference = $oldProgress }

        $identity = Read-MsixIdentity $file
        if ($identity.Name -ne $direct.appxName) { throw "downloaded package is '$($identity.Name)', expected '$($direct.appxName)'" }
        # Windows only installs an MSIX whose signing certificate subject equals the manifest Publisher,
        # so pinning the publisher pins the signer. Store-signed packages use a GUID publisher.
        $publisher = Get-ToolProperty $direct 'publisher'
        $signer = Get-ToolProperty $direct 'signer'
        if ($publisher -and $identity.Publisher -ne $publisher) { throw "unexpected publisher '$($identity.Publisher)' (expected '$publisher')" }
        if ($signer -and $identity.Publisher -notmatch [regex]::Escape($signer)) { throw "unexpected publisher '$($identity.Publisher)'" }
        $sig = Get-AuthenticodeSignature -LiteralPath $file
        if ($sig.Status -eq 'Valid') {
            $subject = $sig.SignerCertificate.Subject
            if (($publisher -and $subject -ne $publisher) -or ($signer -and $subject -notmatch [regex]::Escape($signer))) { throw "unexpected signer '$subject'" }
            Write-Info "Signature valid: $($sig.SignerCertificate.Subject)"
        } elseif ($sig.Status -in 'NotSigned', 'HashMismatch', 'NotTrusted') {
            throw "signature check failed: $($sig.Status)"
        } else {
            Write-Info "Signature status '$($sig.Status)'; Add-AppxPackage will verify the package signature."
        }

        $current = Get-AppxPackageSafe $direct.appxName
        if ($current -and ([version] "$($current.Version)" -ge [version] $identity.Version)) { return 'up to date' }
        Write-Info "Add-AppxPackage $($identity.Name) $($identity.Version)"
        try {
            if ($current) { Add-AppxPackage -Path $file -ForceApplicationShutdown -ErrorAction Stop }
            else { Add-AppxPackage -Path $file -ErrorAction Stop }
        } catch {
            # 0x80073D28: the MSIX declares a packaged LocalSystem service, which Windows only registers for administrators.
            if ($_.Exception.Message -match '0x80073D28') { return 'needs admin' }
            throw
        }
        if (-not (Get-AppxPackageSafe $direct.appxName)) { throw 'package not registered after Add-AppxPackage' }
        if ($current) { return 'updated' } else { return 'installed' }
    } finally {
        Remove-Item -LiteralPath $file -ErrorAction SilentlyContinue
    }
}

function Install-DirectUserExe($Tool) {
    <# Vendor's per-user installer (no admin), published next to the MSIX with the same name and an .exe extension. #>
    $direct = $Tool.direct
    $arch = Get-OSArchitecture
    $url = Get-ToolProperty $direct.url $arch
    if (-not $url) { $url = $direct.url.x64 }
    # The 'latest' URL redirects to the versioned MSIX; the user installer sits beside it.
    $req = [Net.HttpWebRequest]::Create($url)
    $req.AllowAutoRedirect = $false
    $resp = $req.GetResponse()
    try { $msix = $resp.Headers['Location'] } finally { $resp.Close() }
    if ($msix -notmatch '^https://.+\.msix$') { throw "could not resolve the latest release from $url" }
    $exeUrl = $msix -replace '\.msix$', '.exe'
    $file = Join-Path ([IO.Path]::GetTempPath()) ("{0}-{1}-{2}.exe" -f $Tool.name, $arch, $PID)
    try {
        Write-Info "Downloading $exeUrl"
        $oldProgress = $ProgressPreference
        $ProgressPreference = 'SilentlyContinue'
        try { Invoke-WebRequest -Uri $exeUrl -OutFile $file -UseBasicParsing } finally { $ProgressPreference = $oldProgress }
        $sig = Get-AuthenticodeSignature -LiteralPath $file
        if ($sig.Status -ne 'Valid') { throw "signature check failed: $($sig.Status)" }
        if ($sig.SignerCertificate.Subject -notmatch [regex]::Escape($direct.signer)) { throw "unexpected signer '$($sig.SignerCertificate.Subject)'" }
        Write-Info "Signature valid: $($sig.SignerCertificate.Subject)"
        $before = Get-DesktopAppVersion $Tool
        Write-Info "$exeUrl $($direct.userExe)"
        $p = Start-Process -FilePath $file -ArgumentList $direct.userExe -Wait -PassThru
        if ($p.ExitCode -ne 0) { throw "installer exited with $($p.ExitCode)" }
        if (-not (Get-DesktopAppVersion $Tool)) { throw 'installer finished but the app is not registered' }
        if ($before) { return 'updated' } else { return 'installed' }
    } finally {
        Remove-Item -LiteralPath $file -ErrorAction SilentlyContinue
    }
}

# ---------------------------------------------------------------------------- Claude Code

function Get-ClaudeCommand {
    foreach ($name in 'claude.exe', 'claude') {
        $cmd = Get-Command $name -ErrorAction SilentlyContinue
        if ($cmd) { return $cmd.Source }
    }
    return $null
}

$script:ClaudePlugins = $null
function Get-ClaudePluginIds([switch] $Refresh) {
    if ($Refresh -or $null -eq $script:ClaudePlugins) {
        $claude = Get-ClaudeCommand
        $script:ClaudePlugins = @()
        if ($claude) {
            $r = Invoke-Native $claude @('plugin', 'list', '--json')
            if ($r.Code -eq 0 -and $r.Out) {
                try { $script:ClaudePlugins = @(($r.Out -join "`n") | ConvertFrom-Json | ForEach-Object { $_.id }) } catch { $script:ClaudePlugins = @() }
            }
        }
    }
    return $script:ClaudePlugins
}

function Test-ClaudePluginTool($Tool) { return ((Get-ClaudePluginIds) -contains $Tool.package) }

$script:ClaudeMarketplacesReady = @{}
function Confirm-ClaudeMarketplace([string] $Claude, [string] $Name, [string] $Repo, [switch] $Refresh) {
    if ($script:ClaudeMarketplacesReady.ContainsKey($Name)) { return }
    $list = Invoke-Native $Claude @('plugin', 'marketplace', 'list', '--json')
    $names = @()
    if ($list.Code -eq 0 -and $list.Out) { try { $names = @(($list.Out -join "`n") | ConvertFrom-Json | ForEach-Object { $_.name }) } catch { $names = @() } }
    if ($names -notcontains $Name) {
        Write-Info "claude plugin marketplace add $Repo"
        $r = ConvertFrom-JsonResult (Invoke-Native $Claude @('plugin', 'marketplace', 'add', $Repo, '--json')).Out
        if (-not $r -or $r.outcome -ne 'ok') { throw "could not add marketplace $Repo$(if ($r) { ": $($r.message)" })" }
    } elseif ($Refresh) {
        Write-Info "claude plugin marketplace update $Name"
        $null = Invoke-Native $Claude @('plugin', 'marketplace', 'update', $Name, '--json')
    }
    $script:ClaudeMarketplacesReady[$Name] = $true
}

function Install-ClaudePlugin($Tool, $Catalog, [bool] $IsInstalled) {
    $claude = Get-ClaudeCommand
    if (-not $claude) { throw 'claude not found (install main/claude-code)' }
    $marketplace = $Tool.package.Split('@')[1]
    Confirm-ClaudeMarketplace $claude $marketplace $Catalog.claudeMarketplaces.$marketplace -Refresh:$IsInstalled
    if ($IsInstalled) {
        Write-Info "claude plugin update $($Tool.package)"
        $r = ConvertFrom-JsonResult (Invoke-Native $claude @('plugin', 'update', $Tool.package, '--json')).Out
        if (-not $r -or $r.outcome -ne 'ok') { throw "plugin update failed$(if ($r) { ": $($r.message)" })" }
        if ((Get-ToolProperty $r 'updateOutcome') -eq 'up_to_date') { return 'up to date' }
        return 'updated'
    }
    Write-Info "claude plugin install $($Tool.package) --scope user"
    $r = ConvertFrom-JsonResult (Invoke-Native $claude @('plugin', 'install', $Tool.package, '--scope', 'user', '--json')).Out
    if (-not $r -or $r.outcome -ne 'ok') { throw "plugin install failed$(if ($r) { ": $($r.message)" })" }
    $null = Get-ClaudePluginIds -Refresh
    return 'installed'
}

function Get-SkillPaths($Tool, [string] $RepoRoot) {
    $src = Join-Path $RepoRoot ($Tool.package -replace '/', '\')
    $dest = Join-Path (Join-Path (Get-ClaudeConfigDir) 'skills') (Split-Path -Leaf $src)
    return [pscustomobject]@{ Source = $src; Destination = $dest }
}

function Get-DirectoryHash([string] $Path) {
    if (-not (Test-Path -LiteralPath $Path)) { return $null }
    $root = (Resolve-Path -LiteralPath $Path).ProviderPath
    $lines = Get-ChildItem -LiteralPath $root -Recurse -File | Sort-Object FullName | ForEach-Object {
        $rel = $_.FullName.Substring($root.Length).TrimStart('\', '/') -replace '\\', '/'
        "$rel $((Get-FileHash -LiteralPath $_.FullName -Algorithm SHA256).Hash)"
    }
    return ($lines -join "`n")
}

function Get-SkillState($Tool, [string] $RepoRoot) {
    <# 'missing', 'current' or 'differs'. #>
    $p = Get-SkillPaths $Tool $RepoRoot
    if (-not (Test-Path -LiteralPath (Join-Path $p.Destination 'SKILL.md'))) { return 'missing' }
    if ((Get-DirectoryHash $p.Source) -eq (Get-DirectoryHash $p.Destination)) { return 'current' }
    return 'differs'
}

function Install-ClaudeSkill($Tool, [string] $RepoRoot) {
    $p = Get-SkillPaths $Tool $RepoRoot
    if (-not (Test-Path -LiteralPath (Join-Path $p.Source 'SKILL.md'))) { throw "skill source not found: $($p.Source)" }
    $existed = Test-Path -LiteralPath $p.Destination
    if ($existed) { Remove-Item -LiteralPath $p.Destination -Recurse -Force }
    $parent = Split-Path -Parent $p.Destination
    if (-not (Test-Path -LiteralPath $parent)) { $null = New-Item -ItemType Directory -Path $parent }
    Copy-Item -LiteralPath $p.Source -Destination $p.Destination -Recurse
    Write-Info "Copied to $($p.Destination)"
    if ($existed) { return 'updated' } else { return 'installed' }
}

# ---------------------------------------------------------------------------- skills from another git repository

function Get-SkillRepoPaths($Tool) {
    <# Shallow clone cache and the record of which skill folders this tool copied to ~/.claude/skills. #>
    $base = if ($env:LOCALAPPDATA) { $env:LOCALAPPDATA } else { Join-Path $HOME '.cache' }
    $slug = ($Tool.package -replace '[^A-Za-z0-9._-]', '-').ToLowerInvariant()
    $cache = Join-Path (Join-Path $base 'scoop-security-add\skill-repos') $slug
    return [pscustomobject]@{
        Clone  = $cache
        Record = "$cache.installed.json"
        Skills = Join-Path (Get-ClaudeConfigDir) 'skills'
        Url    = "https://github.com/$($Tool.package).git"
    }
}

function Get-SkillRepoRecord($Tool) {
    $p = Get-SkillRepoPaths $Tool
    if (-not (Test-Path -LiteralPath $p.Record)) { return $null }
    try { return Get-Content -LiteralPath $p.Record -Raw -Encoding UTF8 | ConvertFrom-Json } catch { return $null }
}

function Get-SkillRepoState($Tool) {
    <# 'missing', 'current' (every recorded skill is present) or 'partial'. #>
    $record = Get-SkillRepoRecord $Tool
    if (-not $record -or -not @($record.skills).Count) { return 'missing' }
    $skills = (Get-SkillRepoPaths $Tool).Skills
    $absent = @($record.skills | Where-Object { -not (Test-Path -LiteralPath (Join-Path (Join-Path $skills $_) 'SKILL.md')) })
    if ($absent.Count) { return 'partial' }
    return 'current'
}

function Find-RepoSkillDirectory([string] $Root) {
    <# Folders that contain a SKILL.md, outermost only (a skill's own sub-folders are copied with it). #>
    $dirs = @(Get-ChildItem -LiteralPath $Root -Recurse -Filter 'SKILL.md' -File | ForEach-Object { $_.Directory.FullName } | Sort-Object -Unique)
    return @($dirs | Where-Object { $d = $_; -not @($dirs | Where-Object { $_ -ne $d -and $d.StartsWith($_ + [IO.Path]::DirectorySeparatorChar) }).Count })
}

function Install-ClaudeSkillRepo($Tool, [bool] $Refresh) {
    if (-not (Test-Command git)) { throw 'git not found (install main/git)' }
    $p = Get-SkillRepoPaths $Tool
    $record = Get-SkillRepoRecord $Tool
    $git = (Get-Command git -CommandType Application | Select-Object -First 1).Source

    if (-not (Test-Path -LiteralPath (Join-Path $p.Clone '.git'))) {
        if (Test-Path -LiteralPath $p.Clone) { Remove-Item -LiteralPath $p.Clone -Recurse -Force }
        $null = New-Item -ItemType Directory -Path (Split-Path -Parent $p.Clone) -Force
        Write-Info "git clone --depth 1 $($p.Url)"
        $r = Invoke-Native $git @('clone', '--quiet', '--depth', '1', $p.Url, $p.Clone)
        if ($r.Code -ne 0) { throw "git clone exited with $($r.Code)" }
    } elseif ($Refresh) {
        Write-Info "git fetch --depth 1 ($($Tool.package))"
        $r = Invoke-Native $git @('-C', $p.Clone, 'fetch', '--quiet', '--depth', '1', 'origin', 'HEAD')
        if ($r.Code -ne 0) { throw "git fetch exited with $($r.Code)" }
        $r = Invoke-Native $git @('-C', $p.Clone, 'reset', '--quiet', '--hard', 'FETCH_HEAD')
        if ($r.Code -ne 0) { throw "git reset exited with $($r.Code)" }
    }
    $commit = ((Invoke-Native $git @('-C', $p.Clone, 'rev-parse', 'HEAD')).Out | Select-Object -First 1)

    $root = $p.Clone
    $sub = Get-ToolProperty $Tool 'path'
    if ($sub) { $root = Join-Path $p.Clone ($sub -replace '/', '\') }
    if (-not (Test-Path -LiteralPath $root)) { throw "folder '$sub' not found in $($Tool.package)" }

    $previous = @(if ($record) { @($record.skills) })
    if ($record -and $record.commit -eq $commit -and (Get-SkillRepoState $Tool) -eq 'current') { return 'up to date' }

    if (-not (Test-Path -LiteralPath $p.Skills)) { $null = New-Item -ItemType Directory -Path $p.Skills -Force }
    $copied = New-Object System.Collections.Generic.List[string]
    $skipped = New-Object System.Collections.Generic.List[string]
    foreach ($dir in (Find-RepoSkillDirectory $root)) {
        $name = Split-Path -Leaf $dir
        if ($copied.Contains($name)) { $skipped.Add("$name (duplicate name)"); continue }
        $dest = Join-Path $p.Skills $name
        # Never overwrite a skill folder this tool did not create (a personal skill or another repository's).
        if ((Test-Path -LiteralPath $dest) -and ($previous -notcontains $name)) { $skipped.Add("$name (already exists)"); continue }
        if (Test-Path -LiteralPath $dest) { Remove-Item -LiteralPath $dest -Recurse -Force }
        Copy-Item -LiteralPath $dir -Destination $dest -Recurse
        $copied.Add($name)
    }
    # Skills removed upstream since the last run.
    foreach ($old in $previous) {
        if (-not $copied.Contains($old)) {
            $dest = Join-Path $p.Skills $old
            if (Test-Path -LiteralPath $dest) { Remove-Item -LiteralPath $dest -Recurse -Force }
        }
    }
    if (-not $copied.Count) { throw "no SKILL.md found under $root" }
    [pscustomobject]@{ package = $Tool.package; commit = $commit; skills = $copied.ToArray() } |
        ConvertTo-Json | Set-Content -LiteralPath $p.Record -Encoding UTF8
    Write-Info "$($copied.Count) skill(s) copied to $($p.Skills)"
    foreach ($s in $skipped) { Write-Warn "skipped $s" }
    if ($record) { return 'updated' } else { return 'installed' }
}

# ---------------------------------------------------------------------------- generic

function Test-ToolInstalled($Tool, [string] $RepoRoot) {
    switch ($Tool.source) {
        'scoop' { return (Test-ScoopApp (Split-ScoopReference $Tool.package).App) }
        'npm' { return (Test-NpmTool $Tool) }
        'uv-tool' { return ((Get-UvToolState $Tool) -ne 'missing') }
        'winget' { return (Test-DesktopTool $Tool) }
        'claude-plugin' { return (Test-ClaudePluginTool $Tool) }
        'claude-skill' { return ((Get-SkillState $Tool $RepoRoot) -ne 'missing') }
        'claude-skill-repo' { return ((Get-SkillRepoState $Tool) -eq 'current') }
    }
    return $false
}
