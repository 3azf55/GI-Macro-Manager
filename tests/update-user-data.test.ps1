$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot '../scripts/update-user-data.ps1')
function Assert-Test([bool]$Condition, [string]$Message) {
    if (-not $Condition) { throw $Message }
}
function Write-TestFile([string]$Root, [string]$Relative, [string]$Content) {
    $path = Join-Path $Root $Relative
    New-Item (Split-Path -Parent $path) -ItemType Directory -Force | Out-Null
    [IO.File]::WriteAllText($path, $Content, (New-Object Text.UTF8Encoding -ArgumentList $false))
}
$temp = Join-Path ([IO.Path]::GetTempPath()) ('gimm-preservation-test-' + [Guid]::NewGuid().ToString('N'))
$installed = Join-Path $temp 'installed'
$candidate = Join-Path $temp 'candidate'
try {
    $userRecord = @'
[Combo.user_collision]
Id=user_collision
Character=Clorinde
Name=My edited combo
Tooltip=وصف خاص
Tag=Personal, 120 FPS
MacroTrigger=F8
Order=42
BuiltIn=0
Script=Macros\User\Clorinde\custom\run.ahk
EditorFormat=VisualMacroV1

[Combo.user_only]
Id=user_only
Character=Xiao
BuiltIn=0
Script=Macros\User\Xiao\imported\run.ahk

[Combo.legacy_user]
Id=legacy_user
Character=Xiao
Script=Macros\User\Xiao\imported\run.ahk

[Combo.builtin]
Id=builtin
BuiltIn=1
Script=Macros\BuiltIn\builtin.ahk
Order=19
'@
    $releaseRecord = @'
[Catalog]
SchemaVersion=5

[Combo.user_collision]
Id=user_collision
Name=Release example
BuiltIn=0
Script=Macros\User\Clorinde\custom\run.ahk
Order=1

[Combo.builtin]
Id=builtin
Name=New built-in content
BuiltIn=1
Order=2

[Combo.new_builtin]
Id=new_builtin
BuiltIn=1
'@
    Write-TestFile $installed 'Macros/registry.ini' $userRecord
    Write-TestFile $candidate 'Macros/registry.ini' $releaseRecord
    foreach ($name in @('source.ahk','run.ahk','manifest.ini','editor.json')) {
        Write-TestFile $installed "Macros/User/Clorinde/custom/$name" "USER $name محتوى"
        Write-TestFile $candidate "Macros/User/Clorinde/custom/$name" "RELEASE $name"
    }
    Write-TestFile $installed 'Macros/User/Xiao/imported/Engine.ahk' 'A user macro named Engine must survive.'
    Write-TestFile $candidate 'Macros/User/Xiao/new-release-example/run.ahk' 'new example'
    Write-TestFile $candidate 'Engine.ahk' 'obsolete'
    Write-TestFile $candidate 'UMM.Engine.ahk' 'obsolete'
    Write-TestFile $candidate 'GI Macro Manager.ahk' 'current engine'

    # A registry change made after release preparation must be read at staging.
    $userRecord += "`r`n[Combo.saved_after_download]`r`nId=saved_after_download`r`nBuiltIn=0`r`n"
    Write-TestFile $installed 'Macros/registry.ini' $userRecord
    $before = (Get-FileHash (Join-Path $installed 'Macros/registry.ini')).Hash
    Protect-UserMacroData -InstalledRoot $installed -CandidateRoot $candidate
    Remove-LegacyEngineScripts -Root $candidate

    $merged = Read-MacroRegistrySections (Join-Path $candidate 'Macros/registry.ini')
    foreach ($name in @('user_collision','user_only','legacy_user','saved_after_download','new_builtin')) {
        Assert-Test ($merged.Sections.Contains("Combo.$name")) "Missing combo $name"
    }
    Assert-Test ((Get-MacroRegistryValue $merged.Sections['Combo.user_collision'] 'MacroTrigger') -eq 'F8') 'Custom trigger lost.'
    Assert-Test ((Get-MacroRegistryValue $merged.Sections['Combo.user_collision'] 'Tooltip') -eq 'وصف خاص') 'UTF-8 metadata lost.'
    Assert-Test ((Get-MacroRegistryValue $merged.Sections['Combo.user_collision'] 'Name') -eq 'My edited combo') 'Collision overwrote user metadata.'
    Assert-Test ((Get-MacroRegistryValue $merged.Sections['Combo.builtin'] 'Name') -eq 'New built-in content') 'Built-in update missing.'
    Assert-Test ((Get-MacroRegistryValue $merged.Sections['Combo.builtin'] 'Order') -eq '19') 'Built-in order lost.'
    Assert-Test ((Get-MacroRegistryValue $merged.Sections['Catalog'] 'SchemaVersion') -eq '5') 'Release schema lost.'
    foreach ($name in @('source.ahk','run.ahk','manifest.ini','editor.json')) {
        Assert-Test ((Get-FileHash (Join-Path $installed "Macros/User/Clorinde/custom/$name")).Hash -eq
            (Get-FileHash (Join-Path $candidate "Macros/User/Clorinde/custom/$name")).Hash) "User file changed: $name"
    }
    Assert-Test (Test-Path (Join-Path $candidate 'Macros/User/Xiao/imported/Engine.ahk')) 'User Engine.ahk was deleted.'
    Assert-Test (-not (Test-Path (Join-Path $candidate 'Engine.ahk'))) 'Old root engine survived.'
    Assert-Test (-not (Test-Path (Join-Path $candidate 'UMM.Engine.ahk'))) 'Old UMM engine survived.'
    Assert-Test (Test-Path (Join-Path $candidate 'GI Macro Manager.ahk')) 'Current engine was deleted.'
    Assert-Test (Test-Path (Join-Path $candidate 'Macros/User/Xiao/new-release-example/run.ahk')) 'New release example missing.'
    Assert-Test ((Get-FileHash (Join-Path $installed 'Macros/registry.ini')).Hash -eq $before) 'Live registry was mutated during staging.'

    # A preservation failure must happen in the candidate, before activation.
    Remove-Item (Join-Path $candidate 'Macros/registry.ini')
    $failed = $false
    try { Protect-UserMacroData -InstalledRoot $installed -CandidateRoot $candidate }
    catch { $failed = $true }
    Assert-Test $failed 'Missing candidate registry must abort.'
    Assert-Test ((Get-FileHash (Join-Path $installed 'Macros/registry.ini')).Hash -eq $before) 'Preservation failure changed live data.'
    Write-Host 'PASS: user packages, ID collisions, all metadata, fresh registry, new built-ins, byte equality, legacy engine scope and failure safety.'
}
finally { if (Test-Path $temp) { Remove-Item $temp -Recurse -Force } }
