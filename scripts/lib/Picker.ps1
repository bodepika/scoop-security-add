<#
.SYNOPSIS
    Console checklist to choose which groups and tools install.ps1 installs. Dot-source after Common.ps1.
#>

function Test-InteractiveConsole {
    <# True when a person can answer key presses (not CI, not -NonInteractive, stdin not redirected). #>
    if ($env:CI) { return $false }
    if ([Environment]::GetCommandLineArgs() -match '^-NonI') { return $false }
    try { return -not [Console]::IsInputRedirected } catch { return $false }
}

function Select-CatalogTools {
    <#
    Shows every tool under its group with a checkbox and returns the names of the chosen tools,
    or $null when the user cancels. Space on a group toggles all its tools.
    #>
    param($Catalog, [string[]] $Preselect = @(), [scriptblock] $ReadKey = { [Console]::ReadKey($true) })
    $rows = New-Object System.Collections.Generic.List[object]
    $seen = @{}
    foreach ($g in Get-GroupNames $Catalog) {
        $all = Get-GroupTools -Catalog $Catalog -Group $g
        $tools = @($all | Where-Object { -not $seen.ContainsKey($_.name) })
        if (-not $tools.Count) { continue }   # 'all' only includes the other groups
        $rows.Add([pscustomobject]@{ Label = "$g - $($Catalog.groups.$g.title)"; Tool = $null; Names = @($tools | ForEach-Object { $_.name }) })
        foreach ($t in $tools) {
            $seen[$t.name] = $true
            $rows.Add([pscustomobject]@{ Label = ('{0,-20} {1,-13} {2}' -f $t.name, $t.source, $t.summary); Tool = $t; Names = @($t.name) })
        }
    }
    $selected = @{}
    if ($Preselect.Count) {
        $pre = Get-GroupTools -Catalog $Catalog -Group $Preselect
        foreach ($t in $pre) { $selected[$t.name] = $true }
    }

    $pos = 0
    $top = 0
    while ($true) {
        $height = 25
        try { $height = [Math]::Max(5, [Console]::WindowHeight - 5) } catch { Write-Verbose 'no console window; default height' }
        if ($pos -lt $top) { $top = $pos }
        if ($pos -ge $top + $height) { $top = $pos - $height + 1 }
        Clear-Host
        Write-Host 'Choose what to install:  Up/Down move  Space toggle  A all  N none  Enter install  Esc cancel' -ForegroundColor Cyan
        Write-Host ("{0} of {1} tool(s) selected" -f $selected.Count, $seen.Count) -ForegroundColor DarkGray
        for ($i = $top; $i -lt [Math]::Min($rows.Count, $top + $height); $i++) {
            $r = $rows[$i]
            $on = @($r.Names | Where-Object { $selected.ContainsKey($_) }).Count
            $box = if ($on -eq $r.Names.Count) { '[x]' } elseif ($on) { '[~]' } else { '[ ]' }
            $text = if ($r.Tool) { "    $box $($r.Label)" } else { "$box $($r.Label)" }
            $color = if ($i -eq $pos) { 'Black' } elseif ($r.Tool) { 'Gray' } else { 'Yellow' }
            if ($i -eq $pos) { Write-Host "> $text" -ForegroundColor $color -BackgroundColor Gray }
            else { Write-Host "  $text" -ForegroundColor $color }
        }

        $key = & $ReadKey
        switch ($key.Key) {
            'UpArrow' { $pos = [Math]::Max(0, $pos - 1) }
            'DownArrow' { $pos = [Math]::Min($rows.Count - 1, $pos + 1) }
            'PageUp' { $pos = [Math]::Max(0, $pos - $height) }
            'PageDown' { $pos = [Math]::Min($rows.Count - 1, $pos + $height) }
            'Home' { $pos = 0 }
            'End' { $pos = $rows.Count - 1 }
            'Spacebar' {
                $names = $rows[$pos].Names
                $allOn = -not @($names | Where-Object { -not $selected.ContainsKey($_) }).Count
                foreach ($n in $names) { if ($allOn) { $selected.Remove($n) } else { $selected[$n] = $true } }
            }
            'A' { foreach ($n in $seen.Keys) { $selected[$n] = $true } }
            'N' { $selected.Clear() }
            'Enter' { Clear-Host; return , @($rows | Where-Object { $_.Tool -and $selected.ContainsKey($_.Tool.name) } | ForEach-Object { $_.Tool.name }) }
            { $_ -in 'Escape', 'Q' } { Clear-Host; return $null }
        }
    }
}
