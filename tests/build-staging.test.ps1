$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot '../scripts/update-user-data.ps1')
function Assert-Test([bool]$Condition, [string]$Message) { if (-not $Condition) { throw $Message } }
function Move-Item {
    param($LiteralPath, $Destination, $ErrorAction)
    if (($global:GimmBuildFailFirstMove -and $LiteralPath -eq $global:GimmBuildDist) -or
        ($global:GimmBuildFailActivation -and $LiteralPath -eq $global:GimmBuildPublish)) {
        throw 'Simulated build activation rename failure.'
    }
    Microsoft.PowerShell.Management\Move-Item -LiteralPath $LiteralPath -Destination $Destination -ErrorAction Stop
}
$path = Join-Path $PSScriptRoot '../scripts/build-and-stage.ps1'
$source = [IO.File]::ReadAllText($path)
$ast = [Management.Automation.Language.Parser]::ParseFile($path, [ref]$null, [ref]$null)
$removeFunction = $ast.Find({ param($node) $node -is [Management.Automation.Language.FunctionDefinitionAst] -and $node.Name -eq 'Remove-DirectoryWithRetry' }, $true)
. ([scriptblock]::Create($removeFunction.Extent.Text))
$activation = [regex]::Match($source, '(?s)    if \(Test-Path \$Dist\) \{\r?\n        # Rebuilding.*?(?=\r?\n    \$FinalExe)')
Assert-Test $activation.Success 'Build activation block not found.'
$catchAt = $source.LastIndexOf("`ncatch {")
Assert-Test ($catchAt -ge 0) 'Build rollback handler not found.'
$worker = [scriptblock]::Create("try {`n" + $activation.Value + "`nif (`$failValidation) { throw 'Simulated output validation failure.' }`n}`n" + $source.Substring($catchAt))
$temp = Join-Path ([IO.Path]::GetTempPath()) ('gimm-build-staging-test-' + [Guid]::NewGuid().ToString('N'))
try {
    foreach ($mode in @('success','unchanged','rename-blocked','activation-failed','validation-failed')) {
        $shouldSucceed = $mode -in @('success','unchanged')
        $PackageRoot = Join-Path $temp $mode
        $Dist = Join-Path $PackageRoot 'dist'
        $PublishTemp = Join-Path $PackageRoot '.publish-temp'
        $BuildRollback = $null
        $BuildActivated = $false
        foreach ($root in @($Dist,$PublishTemp)) {
            New-Item (Join-Path $root 'Macros/User/Xiao/example') -ItemType Directory -Force | Out-Null
        }
        $registry = "[Combo.user]`r`nId=user`r`nBuiltIn=0`r`nName=My name`r`nMacroTrigger=F8`r`n"
        [IO.File]::WriteAllText((Join-Path $Dist 'Macros/registry.ini'), $registry)
        [IO.File]::WriteAllText((Join-Path $Dist 'Macros/User/Xiao/example/editor.json'), 'USER DATA')
        [IO.File]::WriteAllText((Join-Path $Dist 'Macros/User/Xiao/example/Engine.ahk'), 'USER ENGINE MACRO')
        [IO.File]::WriteAllText((Join-Path $Dist 'UMM.UI.exe'), 'OLD UI')
        [IO.File]::WriteAllText((Join-Path $Dist 'settings.ini'), 'USER SETTINGS')
        [IO.File]::WriteAllText((Join-Path $Dist 'Engine.ahk'), 'OLD ENGINE')
        $StagedRegistry = Join-Path $PublishTemp 'Macros/registry.ini'
        $preamble = if ($mode -eq 'unchanged') { '' } else { "; release`r`n" }
        [IO.File]::WriteAllText($StagedRegistry, $preamble)
        [IO.File]::WriteAllText((Join-Path $PublishTemp 'Macros/User/Xiao/example/editor.json'), 'RELEASE COLLISION')
        [IO.File]::WriteAllText((Join-Path $PublishTemp 'UMM.UI.exe'), 'NEW UI')
        [IO.File]::WriteAllText((Join-Path $PublishTemp 'Engine.ahk'), 'OBSOLETE SHIPPED ENGINE')
        $global:GimmBuildDist = $Dist
        $global:GimmBuildPublish = $PublishTemp
        $global:GimmBuildFailFirstMove = $mode -eq 'rename-blocked'
        $global:GimmBuildFailActivation = $mode -eq 'activation-failed'
        $failValidation = $mode -eq 'validation-failed'
        $failed = $false
        try { . $worker } catch { $failed = $true }
        Assert-Test ($failed -eq (-not $shouldSucceed)) "Unexpected outcome: $mode"
        Assert-Test ([IO.File]::ReadAllText((Join-Path $Dist 'Macros/User/Xiao/example/editor.json')) -eq 'USER DATA') "$mode lost editor data"
        Assert-Test ([IO.File]::ReadAllText((Join-Path $Dist 'Macros/User/Xiao/example/Engine.ahk')) -eq 'USER ENGINE MACRO') "$mode deleted a user's Engine.ahk"
        Assert-Test ([IO.File]::ReadAllText((Join-Path $Dist 'settings.ini')) -eq 'USER SETTINGS') "$mode lost preferences"
        $text = [IO.File]::ReadAllText((Join-Path $Dist 'Macros/registry.ini'))
        Assert-Test ($text.Contains('Name=My name') -and $text.Contains('MacroTrigger=F8')) "$mode lost registry metadata"
        if ($mode -eq 'success') { Assert-Test ($text.StartsWith($preamble)) 'New registry preamble missing' }
        else { Assert-Test ($text -ceq $registry) "$mode changed the formatting of the unchanged registry" }
        $expectedUi = if ($shouldSucceed) { 'NEW UI' } else { 'OLD UI' }
        Assert-Test ([IO.File]::ReadAllText((Join-Path $Dist 'UMM.UI.exe')) -eq $expectedUi) "$mode left the wrong application"
        if ($shouldSucceed) { Assert-Test (-not (Test-Path (Join-Path $Dist 'Engine.ahk'))) 'Successful build left the old engine.' }
        Write-Host "PASS: actual build staging $mode preserves user data."
    }
}
finally {
    foreach ($name in @('GimmBuildDist','GimmBuildPublish','GimmBuildFailFirstMove','GimmBuildFailActivation')) {
        Remove-Variable $name -Scope Global -ErrorAction SilentlyContinue
    }
    if (Test-Path $temp) { Remove-Item $temp -Recurse -Force }
}
