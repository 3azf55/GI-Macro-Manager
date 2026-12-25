$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot '../scripts/prepare-update-package.ps1')
function Assert-Test([bool]$Condition, [string]$Message) { if (-not $Condition) { throw $Message } }
$temp = Join-Path ([IO.Path]::GetTempPath()) ('gimm-update-package-test-' + [Guid]::NewGuid().ToString('N'))
$runtime = Join-Path $temp 'runtime'
$candidate = Join-Path $temp 'update'
try {
    New-Item (Join-Path $runtime 'Macros/User/Xiao/example') -ItemType Directory -Force | Out-Null
    [IO.File]::WriteAllText((Join-Path $runtime 'Macros/User/Xiao/example/run.ahk'), 'bundled example')
    $registry = "[Combo.example]`r`nId=example`r`nBuiltIn=0`r`nScript=Macros\User\Xiao\example\run.ahk`r`n`r`n[Combo.new_builtin]`r`nId=new_builtin`r`nBuiltIn=1`r`nScript=Macros\BuiltIn\new.ahk`r`n"
    [IO.File]::WriteAllText((Join-Path $runtime 'Macros/registry.ini'), $registry)
    [IO.File]::WriteAllText((Join-Path $runtime 'Engine.ahk'), 'obsolete')
    [IO.File]::WriteAllText((Join-Path $runtime 'GI Macro Manager.ahk'), 'new engine')
    New-MigrationSafeUpdatePayload -RuntimeRoot $runtime -DestinationRoot $candidate
    Assert-Test (@(Get-ChildItem (Join-Path $candidate 'Macros/User') -Recurse -File).Count -eq 0) 'Update payload must not contain shipped user packages.'
    $safe = Read-MacroRegistrySections (Join-Path $candidate 'Macros/registry.ini')
    Assert-Test (-not $safe.Sections.Contains('Combo.example')) 'Old updater would collide with a user ID.'
    Assert-Test ($safe.Sections.Contains('Combo.new_builtin')) 'True built-in additions must remain in update payload.'
    Assert-Test (Test-Path (Join-Path $runtime 'Macros/User/Xiao/example/run.ahk')) 'Fresh-install examples were changed.'
    Assert-Test ([IO.File]::ReadAllText((Join-Path $runtime 'Macros/registry.ini')) -eq $registry) 'Fresh-install registry was changed.'
    Assert-Test (-not (Test-Path (Join-Path $candidate 'Engine.ahk'))) 'Update ships obsolete engine.'
    Assert-Test (Test-Path (Join-Path $candidate 'GI Macro Manager.ahk')) 'Update is missing current engine.'
    $failed = $false
    try { New-MigrationSafeUpdatePayload -RuntimeRoot $runtime -DestinationRoot $runtime }
    catch { $failed = $true }
    Assert-Test $failed 'Preparation must reject the live runtime as its destination.'
    Write-Host 'PASS: migration-safe canonical update payload, fresh-install examples unchanged, new built-ins retained and staging path safety.'
}
finally { if (Test-Path $temp) { Remove-Item $temp -Recurse -Force } }
