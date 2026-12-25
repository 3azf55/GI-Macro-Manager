$ErrorActionPreference = "Stop"

$PackageRoot = Split-Path -Parent $PSScriptRoot
$Project = Join-Path $PackageRoot "UIHost\UMM.UI.csproj"
$NuGetConfig = Join-Path $PackageRoot "NuGet.Config"
$Assets = Join-Path $PackageRoot "Assets"
$Macros = Join-Path $PackageRoot "Macros"
$Dist = Join-Path $PackageRoot "dist"
$PublishTemp = Join-Path $PackageRoot ".publish-temp"
$Runtime = "win-x64"
$FpsBuildScript = Join-Path $PSScriptRoot "build-fps-unlocker.ps1"
. (Join-Path $PSScriptRoot "update-user-data.ps1")
$BuildRollback = $null
$BuildActivated = $false

function Invoke-DotNet {
    param(
        [Parameter(Mandatory = $true)]
        [string[]]$Arguments
    )

    & dotnet @Arguments
    $exitCode = $LASTEXITCODE

    if ($exitCode -ne 0) {
        $commandText = "dotnet " + ($Arguments -join " ")
        throw ("dotnet command failed with exit code {0}: {1}" -f $exitCode, $commandText)
    }
}

function Remove-DirectoryWithRetry {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Path,
        [int]$MaximumAttempts = 5
    )

    for ($attempt = 1; $attempt -le $MaximumAttempts; $attempt++) {
        try {
            if (Test-Path -LiteralPath $Path) {
                Remove-Item -LiteralPath $Path -Recurse -Force -ErrorAction Stop
            }

            return
        }
        catch {
            if ($attempt -eq $MaximumAttempts) {
                throw "Unable to remove '$Path'. Close Macro Manager, AutoHotkey, Explorer, and any terminal using that folder. $($_.Exception.Message)"
            }

            Write-Warning "The folder is in use. Retrying in 2 seconds ($attempt/$MaximumAttempts)..."
            Start-Sleep -Seconds 2
        }
    }
}

function Assert-UiHostNotRunningFromDist {
    $distPrefix = [System.IO.Path]::GetFullPath($Dist).TrimEnd('\') + '\'
    $runningUi = @(Get-CimInstance Win32_Process -Filter "Name = 'UMM.UI.exe'" -ErrorAction SilentlyContinue |
        Where-Object {
            $_.ExecutablePath -and $_.ExecutablePath.StartsWith(
                $distPrefix, [System.StringComparison]::OrdinalIgnoreCase)
        })

    if ($runningUi.Count -gt 0) {
        $processIds = ($runningUi | ForEach-Object { $_.ProcessId }) -join ', '
        throw "The UI host is still running from dist (PID: $processIds). Exit Macro Manager completely, then stop only that UMM.UI.exe process before rebuilding."
    }
}

if (-not (Get-Command dotnet -ErrorAction SilentlyContinue)) {
    throw ".NET SDK was not found. Install the .NET 8 SDK, then reopen the terminal."
}

if (-not (Test-Path $Project)) {
    throw "Project file was not found: $Project"
}

if (-not (Test-Path $NuGetConfig)) {
    throw "NuGet.Config was not found: $NuGetConfig"
}

Assert-UiHostNotRunningFromDist
# Always rebuild the native FPS component before staging the package.
$NativeBuildScript = Join-Path $PSScriptRoot "build-fps-unlocker.ps1"

if (-not (Test-Path -LiteralPath $NativeBuildScript -PathType Leaf)) {
    throw "Native build script missing at $NativeBuildScript."
}

Write-Host "Building native FPS component..."
& $NativeBuildScript
# Ensure UnlockerStub.dll is available in FpsUnlocker\Native\ for UMM.UI.csproj validation
$CompiledDll = Join-Path $PackageRoot "FpsUnlocker\Native\UnlockerStub\bin\x64\Release\UnlockerStub.dll"
$TargetDllFolder = Join-Path $PackageRoot "FpsUnlocker\Native"
$TargetDll = Join-Path $TargetDllFolder "UnlockerStub.dll"

New-Item -ItemType Directory -Path $TargetDllFolder -Force | Out-Null

if (Test-Path $CompiledDll) {
    Copy-Item $CompiledDll $TargetDll -Force
} else {
    throw "UnlockerStub.dll missing at $CompiledDll. Please compile it using cl.exe first."
}

# Bypass external build script
# & $FpsBuildScript

if (Test-Path $PublishTemp) {
    Remove-DirectoryWithRetry -Path $PublishTemp
}

New-Item $PublishTemp -ItemType Directory | Out-Null

try {
    Write-Host "Restoring packages from nuget.org..." -ForegroundColor Cyan
    Invoke-DotNet @(
        "restore",
        $Project,
        "--configfile", $NuGetConfig,
        "-r", $Runtime
    )

    Write-Host ""
    Write-Host "Publishing WebView2 host..." -ForegroundColor Cyan
    Invoke-DotNet @(
        "publish",
        $Project,
        "-c", "Release",
        "-r", $Runtime,
        "--self-contained", "false",
        "--no-restore",
        "-o", $PublishTemp
    )

    $UiExe = Join-Path $PublishTemp "UMM.UI.exe"
    if (-not (Test-Path $UiExe)) {
        throw "Publish finished without creating UMM.UI.exe."
    }

    # A successful dotnet publish is not enough if stale WebView assets were
    # staged. Verify every source UI file byte-for-byte before replacing dist.
    $SourceUi = Join-Path $PackageRoot "UIHost\ui"
    $PublishedUi = Join-Path $PublishTemp "ui"
    if (-not (Test-Path -LiteralPath $PublishedUi -PathType Container)) {
        throw "Publish finished without creating the ui folder: $PublishedUi"
    }

    $SourceUiFiles = @(Get-ChildItem -LiteralPath $SourceUi -File -Recurse)
    $PublishedUiFiles = @(Get-ChildItem -LiteralPath $PublishedUi -File -Recurse)
    if ($SourceUiFiles.Count -ne $PublishedUiFiles.Count) {
        throw "Published UI file count does not match the source UI ($($PublishedUiFiles.Count) published, $($SourceUiFiles.Count) source)."
    }

    foreach ($SourceUiFile in $SourceUiFiles) {
        $RelativeUiPath = $SourceUiFile.FullName.Substring($SourceUi.Length).TrimStart('\')
        $PublishedUiFile = Join-Path $PublishedUi $RelativeUiPath
        if (-not (Test-Path -LiteralPath $PublishedUiFile -PathType Leaf)) {
            throw "Published UI file is missing: $RelativeUiPath"
        }

        $SourceUiHash = (Get-FileHash -LiteralPath $SourceUiFile.FullName -Algorithm SHA256).Hash
        $PublishedUiHash = (Get-FileHash -LiteralPath $PublishedUiFile -Algorithm SHA256).Hash
        if ($SourceUiHash -ne $PublishedUiHash) {
            throw "Published UI file is stale: $RelativeUiPath"
        }
    }

    Write-Host "Verified published UI matches UIHost\ui." -ForegroundColor Green

    Copy-Item (Join-Path $PackageRoot "GI Macro Manager.ahk") $PublishTemp -Force
    Copy-Item (Join-Path $PackageRoot "README.md") $PublishTemp -Force
    Copy-Item (Join-Path $PackageRoot "CHANGELOG.md") $PublishTemp -Force
    Copy-Item (Join-Path $PackageRoot "SECURITY.md") $PublishTemp -Force
    Copy-Item (Join-Path $PackageRoot "LICENSE") $PublishTemp -Force
    Copy-Item (Join-Path $PackageRoot "THIRD_PARTY_NOTICES.md") $PublishTemp -Force

    $FpsNoticeOutput = Join-Path $PublishTemp "FpsUnlocker"
    New-Item $FpsNoticeOutput -ItemType Directory -Force | Out-Null
    Copy-Item (Join-Path $PackageRoot "FpsUnlocker\LICENSE-UPSTREAM.txt") $FpsNoticeOutput -Force

    $NativeOutput = Join-Path $PublishTemp "Native"
    New-Item $NativeOutput -ItemType Directory -Force | Out-Null
    Copy-Item $TargetDll $NativeOutput -Force

    $DocsOutput = Join-Path $PublishTemp "docs"
    New-Item $DocsOutput -ItemType Directory -Force | Out-Null
    Copy-Item (Join-Path $PackageRoot "docs\MACRO_CREDITS.md") $DocsOutput -Force

    $EngineFile = Join-Path $PackageRoot "GI Macro Manager.ahk"
    $EngineText = Get-Content $EngineFile -Raw
    $VersionMatch = [regex]::Match($EngineText, 'global AppVersion := "([^"]+)"')
    $BuildVersion = if ($VersionMatch.Success) { $VersionMatch.Groups[1].Value } else { "unknown" }
    $BuildInfo = [ordered]@{
        version = $BuildVersion
        buildDate = (Get-Date -Format "yyyy-MM-dd")
    }
    $BuildInfoPath = Join-Path $PublishTemp "ui\build-info.json"
    $BuildInfoJson = $BuildInfo | ConvertTo-Json
    $Utf8NoBom = New-Object System.Text.UTF8Encoding -ArgumentList $false
    [System.IO.File]::WriteAllText($BuildInfoPath, $BuildInfoJson, $Utf8NoBom)

    $BridgeOutput = Join-Path $PublishTemp "bridge"
    New-Item (Join-Path $BridgeOutput "commands") -ItemType Directory -Force | Out-Null

    $AssetsOutput = Join-Path $PublishTemp "Assets"
    if (Test-Path $Assets) {
        Copy-Item $Assets $AssetsOutput -Recurse -Force
    }
    else {
        New-Item $AssetsOutput -ItemType Directory -Force | Out-Null
    }

    if (Test-Path $Macros) {
        Copy-Item $Macros (Join-Path $PublishTemp "Macros") -Recurse -Force
    }
    else {
        throw "Macros folder was not found: $Macros"
    }

    $StagedRegistry = Join-Path $PublishTemp "Macros\registry.ini"
    if (-not (Test-Path $StagedRegistry)) {
        throw "The staged macro registry was not found: $StagedRegistry"
    }

    $RegistryText = [System.IO.File]::ReadAllText(
        $StagedRegistry,
        [System.Text.Encoding]::UTF8)
    $Utf8NoBom = New-Object System.Text.UTF8Encoding -ArgumentList $false
    [System.IO.File]::WriteAllText(
        $StagedRegistry,
        $RegistryText,
        $Utf8NoBom)

    if (Test-Path $Dist) {
        # Rebuilding an existing installation is also an update: preserve
        # runtime user packages, registry entries and preferences first.
        Protect-UserMacroData -InstalledRoot $Dist -CandidateRoot $PublishTemp
        # Keep the original bytes when merging only changed the blank lines between records.
        $InstalledRegistry = Join-Path $Dist 'Macros\registry.ini'
        if (Test-Path -LiteralPath $InstalledRegistry -PathType Leaf) {
            $installedLines = [IO.File]::ReadAllLines($InstalledRegistry) -ne ''
            $stagedLines = [IO.File]::ReadAllLines($StagedRegistry) -ne ''
            if ([string]::Equals(($installedLines -join "`n"), ($stagedLines -join "`n"), [StringComparison]::Ordinal)) {
                Copy-Item -LiteralPath $InstalledRegistry -Destination $StagedRegistry -Force
            }
        }
        foreach ($name in @('settings.ini', 'bridge', 'UMM.UI.connection.log')) {
            $existing = Join-Path $Dist $name
            if (Test-Path -LiteralPath $existing) {
                Copy-PreservedItem -Source $existing -Destination (Join-Path $PublishTemp $name)
            }
        }
    }
    Remove-LegacyEngineScripts -Root $PublishTemp

    if (Test-Path $Dist) {
        $BuildRollback = Join-Path $PackageRoot ('.dist.rollback.' + [Guid]::NewGuid().ToString('N'))
        # Never delete the live runtime before the new one is activated.
        Move-Item -LiteralPath $Dist -Destination $BuildRollback -ErrorAction Stop
    }

    try {
        Move-Item -LiteralPath $PublishTemp -Destination $Dist -ErrorAction Stop
        $BuildActivated = $true
    }
    catch {
        if ($null -ne $BuildRollback -and (Test-Path -LiteralPath $BuildRollback)) {
            Move-Item -LiteralPath $BuildRollback -Destination $Dist -ErrorAction Stop
            $BuildRollback = $null
        }
        throw
    }

    $FinalExe = Join-Path $Dist "UMM.UI.exe"
    $FinalEngine = Join-Path $Dist "GI Macro Manager.ahk"
    $FinalIcon = Join-Path $Dist "Assets\icons\GIMM.ico"
    $FinalDarkBackground = Join-Path $Dist "ui\assets\background-dark.png"
    $FinalLightBackground = Join-Path $Dist "ui\assets\background-light.jpg"
    $FinalRegistry = Join-Path $Dist "Macros\registry.ini"
    $FinalUi = Join-Path $Dist "ui\index.html"
    $FinalCharacterLibrary = Join-Path $Dist "Assets\characters.txt"
    $FinalLicense = Join-Path $Dist "LICENSE"
    $FinalCredits = Join-Path $Dist "docs\MACRO_CREDITS.md"
    $FinalFpsStub = Join-Path $Dist "Native\UnlockerStub.dll"
    $FinalFpsLicense = Join-Path $Dist "FpsUnlocker\LICENSE-UPSTREAM.txt"
    $FinalPresentMon = Join-Path $Dist "Native\PresentMon\PresentMon-2.5.1-x64.exe"
    $FinalPresentMonLicense = Join-Path $Dist "Native\PresentMon\LICENSE.txt"
    $FinalPresentMonNotices = Join-Path $Dist "Native\PresentMon\THIRD_PARTY.txt"
    $FinalPresentMonReadme = Join-Path $Dist "Native\PresentMon\README.md"

    $RequiredOutputs = @(
        $FinalExe,
        $FinalEngine,
        $FinalIcon,
        $FinalDarkBackground,
        $FinalLightBackground,
        $FinalRegistry,
        $FinalUi,
        $FinalCharacterLibrary,
        $FinalLicense,
        $FinalCredits,
        $FinalFpsStub,
        $FinalFpsLicense,
        $FinalPresentMon,
        $FinalPresentMonLicense,
        $FinalPresentMonNotices,
        $FinalPresentMonReadme
    )

    foreach ($RequiredOutput in $RequiredOutputs) {
        if (-not (Test-Path $RequiredOutput)) {
            throw "The completed dist folder is missing: $RequiredOutput"
        }
    }

    Write-Host ""
    Remove-LegacyEngineScripts -Root $PackageRoot
    if ($null -ne $BuildRollback -and (Test-Path -LiteralPath $BuildRollback)) {
        try { Remove-DirectoryWithRetry -Path $BuildRollback }
        catch { Write-Warning "Build succeeded; the previous runtime remains at $BuildRollback" }
        $BuildRollback = $null
    }
    Write-Host "Build completed successfully:" -ForegroundColor Green
    Write-Host $Dist
    Write-Host ""
    Write-Host "Verified output:" -ForegroundColor Green
    Write-Host $FinalExe
    Write-Host ""
    Write-Host ("Version: {0} | Build date: {1}" -f $BuildVersion, $BuildInfo.buildDate)
    $LegacyUiExe = Join-Path $PackageRoot "UMM.UI.exe"
    if (Test-Path -LiteralPath $LegacyUiExe -PathType Leaf) {
        Write-Warning "A legacy root UMM.UI.exe exists. The updated GI Macro Manager.ahk now prefers dist\UMM.UI.exe."
    }

    Write-Host "Run GI Macro Manager.ahk from the project root or dist\GI Macro Manager.ahk to start the new build."
}
catch {
    $buildFailure = $_
    if ($BuildActivated -and $null -ne $BuildRollback -and (Test-Path -LiteralPath $BuildRollback)) {
        try {
            if (Test-Path -LiteralPath $Dist) { Remove-DirectoryWithRetry -Path $Dist }
            Move-Item -LiteralPath $BuildRollback -Destination $Dist -ErrorAction Stop
            $BuildRollback = $null
        }
        catch {
            throw "Build failed and restoration was blocked. The original runtime is safe at $BuildRollback. $($buildFailure.Exception.Message)"
        }
    }
    if ($null -ne $BuildRollback -and (Test-Path -LiteralPath $BuildRollback)) {
        throw "Build activation failed. The original runtime is safe at $BuildRollback. $($buildFailure.Exception.Message)"
    }
    if (Test-Path $PublishTemp) {
        Remove-Item $PublishTemp -Recurse -Force
    }

    throw $buildFailure
}
