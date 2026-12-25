param([string]$RuntimeRoot, [string]$DestinationRoot)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'update-user-data.ps1')

function New-MigrationSafeUpdatePayload {
    param([Parameter(Mandatory = $true)][string]$RuntimeRoot,
          [Parameter(Mandatory = $true)][string]$DestinationRoot)
    $source = [IO.Path]::GetFullPath($RuntimeRoot).TrimEnd([char[]]'\/')
    $destination = [IO.Path]::GetFullPath($DestinationRoot).TrimEnd([char[]]'\/')
    $separator = [IO.Path]::DirectorySeparatorChar
    if ($source -eq $destination -or $destination.StartsWith($source + $separator, [StringComparison]::OrdinalIgnoreCase) -or
        $source.StartsWith($destination + $separator, [StringComparison]::OrdinalIgnoreCase)) {
        throw 'Update-package staging must use a separate directory.'
    }
    if (Test-Path -LiteralPath $destination) { throw 'Update-package staging directory already exists.' }
    Copy-PreservedItem -Source $source -Destination $destination
    $user = Join-Path $destination 'Macros\User'
    if (Test-Path -LiteralPath $user) { Remove-Item -LiteralPath $user -Recurse -Force }
    New-Item -Path $user -ItemType Directory -Force | Out-Null

    # Older installers merge the release registry BEFORE copying installed
    # user folders. No shipped User package or ID can collide with their data.
    $registryPath = Join-Path $destination 'Macros\registry.ini'
    $registry = Read-MacroRegistrySections -Path $registryPath
    foreach ($name in @($registry.Sections.Keys)) {
        $body = $registry.Sections[$name]
        if ($name.StartsWith('Combo.', [StringComparison]::OrdinalIgnoreCase) -and
            ((Get-MacroRegistryValue $body 'BuiltIn') -ne '1' -or
             (Get-MacroRegistryValue $body 'Script') -match '^Macros[\\/]User[\\/]')) {
            $registry.Sections.Remove($name)
        }
    }
    $text = New-Object Text.StringBuilder
    [void]$text.AppendLine('; Update package: installed user macros are merged by the installer.')
    foreach ($name in $registry.Sections.Keys) {
        [void]$text.Append('[').Append($name).AppendLine(']')
        [void]$text.Append($registry.Sections[$name].TrimEnd()).Append("`r`n`r`n")
    }
    [IO.File]::WriteAllText($registryPath, $text.ToString(), (New-Object Text.UTF8Encoding -ArgumentList $false))
    Remove-LegacyEngineScripts -Root $destination
}

if ($RuntimeRoot -or $DestinationRoot) {
    if (-not $RuntimeRoot -or -not $DestinationRoot) { throw 'Both runtime and destination roots are required.' }
    New-MigrationSafeUpdatePayload -RuntimeRoot $RuntimeRoot -DestinationRoot $DestinationRoot
}
