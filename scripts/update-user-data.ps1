# Shared by the release installer and local build staging. Requires PS 5.1+.
# Only the two legacy engine names at the application root are obsolete.
function Remove-LegacyEngineScripts {
    param([Parameter(Mandatory = $true)][string]$Root)
    foreach ($name in @('Engine.ahk', 'UMM.Engine.ahk')) {
        $path = Join-Path $Root $name
        if (Test-Path -LiteralPath $path -PathType Leaf) {
            Remove-Item -LiteralPath $path -Force -ErrorAction Stop
        }
    }
}

function Copy-PreservedItem {
    param([string]$Source, [string]$Destination)
    $item = Get-Item -LiteralPath $Source -Force -ErrorAction Stop
    if (($item.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0) {
        throw "User data must not contain symbolic links or junctions: $Source"
    }
    if ($item.PSIsContainer) {
        New-Item -Path $Destination -ItemType Directory -Force | Out-Null
        foreach ($child in @(Get-ChildItem -LiteralPath $Source -Force)) {
            Copy-PreservedItem -Source $child.FullName -Destination (Join-Path $Destination $child.Name)
        }
    }
    else {
        New-Item -Path (Split-Path -Parent $Destination) -ItemType Directory -Force | Out-Null
        Copy-Item -LiteralPath $Source -Destination $Destination -Force -ErrorAction Stop
    }
}

function Read-MacroRegistrySections {
    param([string]$Path)
    $text = [IO.File]::ReadAllText($Path, [Text.Encoding]::UTF8)
    $matches = [regex]::Matches($text, '(?m)^\[([^\]\r\n]+)\][ \t]*\r?$')
    $sections = [ordered]@{}
    for ($index = 0; $index -lt $matches.Count; $index++) {
        $match = $matches[$index]
        $start = $match.Index + $match.Length
        $end = if ($index + 1 -lt $matches.Count) { $matches[$index + 1].Index } else { $text.Length }
        $sections[$match.Groups[1].Value.Trim()] = $text.Substring($start, $end - $start).TrimStart([char[]]"`r`n")
    }
    $preamble = if ($matches.Count) { $text.Substring(0, $matches[0].Index) } else { $text }
    return @{ Preamble = $preamble; Sections = $sections }
}

function Get-MacroRegistryValue {
    param([string]$Body, [string]$Key)
    $match = [regex]::Match($Body, '(?im)^[ \t]*' + [regex]::Escape($Key) + '[ \t]*=[ \t]*([^\r\n]*)')
    if ($match.Success) { return $match.Groups[1].Value.Trim() }
    return ''
}

function Merge-UserMacroRegistry {
    param([string]$InstalledPath, [string]$CandidatePath)
    if (-not (Test-Path -LiteralPath $InstalledPath -PathType Leaf)) { return }
    if (-not (Test-Path -LiteralPath $CandidatePath -PathType Leaf)) {
        throw 'The candidate macro registry is missing.'
    }
    $installed = Read-MacroRegistrySections -Path $InstalledPath
    $candidate = Read-MacroRegistrySections -Path $CandidatePath
    foreach ($name in $installed.Sections.Keys) {
        $body = $installed.Sections[$name]
        $isCombo = $name.StartsWith('Combo.', [StringComparison]::OrdinalIgnoreCase)
        $builtIn = Get-MacroRegistryValue -Body $body -Key 'BuiltIn'
        $script = Get-MacroRegistryValue -Body $body -Key 'Script'
        $isUserCombo = $isCombo -and ($builtIn -ne '1' -or $script -match '^Macros[\\/]User[\\/]')
        if ($isUserCombo -or -not $candidate.Sections.Contains($name)) {
            # Keep the entire installed record: ID, source, editor metadata,
            # custom hotkey, tags, description and order, including collisions.
            $candidate.Sections[$name] = $body
        }
        elseif ($isCombo) {
            $order = Get-MacroRegistryValue -Body $body -Key 'Order'
            if ($order -ne '') {
                $replacement = $candidate.Sections[$name]
                if ($replacement -match '(?im)^[ \t]*Order[ \t]*=') {
                    $replacement = [regex]::Replace($replacement, '(?im)^[ \t]*Order[ \t]*=[^\r\n]*', ('Order=' + $order))
                }
                else { $replacement = $replacement.TrimEnd() + "`r`nOrder=$order`r`n" }
                $candidate.Sections[$name] = $replacement
            }
        }
    }
    $result = New-Object Text.StringBuilder
    [void]$result.Append($candidate.Preamble)
    if ($result.Length -and -not $result.ToString().EndsWith("`n")) { [void]$result.AppendLine() }
    foreach ($name in $candidate.Sections.Keys) {
        [void]$result.Append('[').Append($name).AppendLine(']')
        [void]$result.Append($candidate.Sections[$name].TrimEnd([char[]]"`r`n")).Append("`r`n`r`n")
    }
    [IO.File]::WriteAllText($CandidatePath, $result.ToString(), (New-Object Text.UTF8Encoding -ArgumentList $false))
}

function Protect-UserMacroData {
    param([Parameter(Mandatory = $true)][string]$InstalledRoot,
          [Parameter(Mandatory = $true)][string]$CandidateRoot)
    $installedUser = Join-Path $InstalledRoot 'Macros\User'
    $candidateUser = Join-Path $CandidateRoot 'Macros\User'
    if (Test-Path -LiteralPath $installedUser -PathType Container) {
        # Copy AFTER the release payload, so an included example cannot
        # overwrite a user's macro package with the same directory or ID.
        Copy-PreservedItem -Source $installedUser -Destination $candidateUser
        foreach ($file in @(Get-ChildItem -LiteralPath $installedUser -Recurse -File -Force)) {
            $relative = $file.FullName.Substring($installedUser.TrimEnd([char[]]'\/').Length).TrimStart([char[]]'\/')
            $copied = Join-Path $candidateUser $relative
            if (-not (Test-Path -LiteralPath $copied -PathType Leaf) -or
                (Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash -ne
                (Get-FileHash -LiteralPath $copied -Algorithm SHA256).Hash) {
                throw "A user macro file was not preserved: $relative"
            }
        }
    }
    # Read the current registry only after the application has stopped.
    Merge-UserMacroRegistry -InstalledPath (Join-Path $InstalledRoot 'Macros\registry.ini') `
        -CandidatePath (Join-Path $CandidateRoot 'Macros\registry.ini')
}
