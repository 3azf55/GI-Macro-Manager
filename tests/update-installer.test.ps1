# Runs the actual embedded installer against temporary filesystem fixtures.
# Process restart, elapsed waits and directory-lock failures are simulated.
$ErrorActionPreference = 'Stop'
function Assert-Test([bool]$Condition, [string]$Message) { if (-not $Condition) { throw $Message } }
function Write-FixtureFile([string]$Root, [string]$Relative, [string]$Content) {
    $path = Join-Path $Root $Relative
    New-Item (Split-Path -Parent $path) -ItemType Directory -Force | Out-Null
    [IO.File]::WriteAllText($path, $Content, (New-Object Text.UTF8Encoding -ArgumentList $false))
}
function Start-Process { param($FilePath, $WorkingDirectory) $global:GimmTestRestartCount++ }
function Start-Sleep { param($Milliseconds, $Seconds) }
function Move-Item {
    param($LiteralPath, $Destination, $ErrorAction)
    if ($global:GimmTestForceFallback -and $LiteralPath -eq $global:GimmTestInstall) {
        throw 'Simulated Explorer directory lock.'
    }
    Microsoft.PowerShell.Management\Move-Item -LiteralPath $LiteralPath -Destination $Destination -ErrorAction Stop
}
function Copy-Item {
    param([Parameter(Position=0)][Alias('Path')]$LiteralPath,
          [Parameter(Position=1)]$Destination, [switch]$Force)
    $source = $LiteralPath
    if ($global:GimmTestFailActivation -and $source -match '[\\/]\.installed\.update\.' -and
        $Destination.StartsWith($global:GimmTestInstall + [IO.Path]::DirectorySeparatorChar)) {
        throw 'Simulated activation copy failure.'
    }
    Microsoft.PowerShell.Management\Copy-Item -LiteralPath $source -Destination $Destination -Force
}
$source = [IO.File]::ReadAllText((Join-Path $PSScriptRoot '../UIHost/UpdateService.cs'))
$scriptMatch = [regex]::Match($source, '(?s)const string script = """\r?\n(.*?)\r?\n""";')
Assert-Test $scriptMatch.Success 'Embedded installer not found.'
$temp = Join-Path ([IO.Path]::GetTempPath()) ('gimm-installer-test-' + [Guid]::NewGuid().ToString('N'))
$previousAppData = $env:LOCALAPPDATA
$startingLocation = Get-Location
try {
    foreach ($mode in @('swap','in-place','rollback')) {
        $case = Join-Path $temp $mode
        $installed = Join-Path $case 'installed'
        $update = Join-Path $case 'update'
        $payload = Join-Path $update 'payload'
        $resultPath = Join-Path $case 'result.json'
        $env:LOCALAPPDATA = Join-Path $case 'local-data'
        $registry = "[Combo.personal]`r`nId=personal`r`nBuiltIn=0`r`nName=Personal name`r`nTag=Custom`r`nMacroTrigger=F9`r`nScript=Macros\User\Xiao\personal\run.ahk`r`n"
        Write-FixtureFile $installed 'Macros/registry.ini' $registry
        foreach ($name in @('source.ahk','run.ahk','manifest.ini','editor.json','Engine.ahk')) {
            Write-FixtureFile $installed "Macros/User/Xiao/personal/$name" "USER $name"
            Write-FixtureFile $payload "Macros/User/Xiao/personal/$name" "RELEASE COLLISION $name"
        }
        Write-FixtureFile $installed 'Engine.ahk' 'OLD ENGINE'
        Write-FixtureFile $installed 'UMM.Engine.ahk' 'OLD ALIAS'
        Write-FixtureFile $installed 'UMM.UI.exe' 'OLD UI'
        Write-FixtureFile $installed 'ui/index.html' 'OLD HTML'
        Write-FixtureFile $installed 'settings.ini' 'USER SETTINGS'
        foreach ($name in @('GI Macro Manager.ahk','UMM.UI.exe','ui/index.html','Assets/characters.txt',
            'Native/UnlockerStub.dll','Native/PresentMon/PresentMon-2.5.1-x64.exe',
            'Native/PresentMon/LICENSE.txt','Native/PresentMon/THIRD_PARTY.txt','Native/PresentMon/README.md')) {
            Write-FixtureFile $payload $name "RELEASE $name"
        }
        Write-FixtureFile $payload 'Engine.ahk' 'obsolete alias included in a release'
        Write-FixtureFile $payload 'UMM.Engine.ahk' 'obsolete alias included in a release'
        Write-FixtureFile $payload 'Macros/registry.ini' "[Combo.personal]`r`nId=personal`r`nBuiltIn=0`r`nName=Release name`r`n`r`n[Combo.new]`r`nId=new`r`nBuiltIn=1`r`n"
        Copy-Item -LiteralPath (Join-Path $PSScriptRoot '../scripts/update-user-data.ps1') -Destination (Join-Path $payload 'update-user-data.ps1')
        $installer = Join-Path $case 'apply.ps1'
        [IO.File]::WriteAllText($installer, $scriptMatch.Groups[1].Value, (New-Object Text.UTF8Encoding -ArgumentList $false))
        $global:GimmTestInstall = $installed
        $global:GimmTestForceFallback = $mode -ne 'swap'
        $global:GimmTestFailActivation = $mode -eq 'rollback'
        $global:GimmTestRestartCount = 0
        & $installer -InstallRoot $installed -PayloadRoot $payload -UpdateRoot $update -ResultPath $resultPath -TargetVersion 'test'
        $result = Get-Content -LiteralPath $resultPath -Raw | ConvertFrom-Json
        foreach ($name in @('source.ahk','run.ahk','manifest.ini','editor.json','Engine.ahk')) {
            Assert-Test ([IO.File]::ReadAllText((Join-Path $installed "Macros/User/Xiao/personal/$name")) -eq "USER $name") "$mode lost user file $name"
        }
        Assert-Test ([IO.File]::ReadAllText((Join-Path $installed 'settings.ini')) -eq 'USER SETTINGS') "$mode lost preferences"
        $finalRegistry = [IO.File]::ReadAllText((Join-Path $installed 'Macros/registry.ini'))
        Assert-Test ($finalRegistry.Contains('Name=Personal name') -and $finalRegistry.Contains('MacroTrigger=F9')) "$mode lost user metadata"
        if ($mode -eq 'rollback') {
            Assert-Test ($result.status -eq 'error') 'Failed activation must report failure.'
            Assert-Test ($finalRegistry -eq $registry) 'Rollback must restore the original registry exactly.'
            Assert-Test ([IO.File]::ReadAllText((Join-Path $installed 'UMM.UI.exe')) -eq 'OLD UI') 'Rollback did not restore the original application.'
            Assert-Test (Test-Path (Join-Path $installed 'Engine.ahk')) 'Rollback must keep the usable old engine.'
        }
        else {
            Assert-Test ($result.status -eq 'success') "$mode update did not succeed: $($result.message)"
            Assert-Test ($finalRegistry.Contains('[Combo.new]')) "$mode lost new release combo"
            Assert-Test (-not (Test-Path (Join-Path $installed 'Engine.ahk'))) "$mode left an obsolete root engine"
            Assert-Test (-not (Test-Path (Join-Path $installed 'UMM.Engine.ahk'))) "$mode left an obsolete root alias"
            Assert-Test ($global:GimmTestRestartCount -eq 1) "$mode did not request restart"
            $backup = @(Get-ChildItem (Join-Path $env:LOCALAPPDATA 'MacroManager/UpdateBackups') -Recurse -File | Where-Object Name -eq 'editor.json')
            Assert-Test ($backup.Count -eq 1) "$mode did not retain a user-data backup"
            Assert-Test ([IO.File]::ReadAllText($backup[0].FullName) -eq 'USER editor.json') "$mode backup was altered"
        }
        Write-Host "PASS: actual installer $mode transaction preserves user data."
    }
}
finally {
    Set-Location -LiteralPath $startingLocation.Path
    $env:LOCALAPPDATA = $previousAppData
    foreach ($name in @('GimmTestInstall','GimmTestForceFallback','GimmTestFailActivation','GimmTestRestartCount')) {
        Remove-Variable $name -Scope Global -ErrorAction SilentlyContinue
    }
    if (Test-Path $temp) { Remove-Item $temp -Recurse -Force }
}
