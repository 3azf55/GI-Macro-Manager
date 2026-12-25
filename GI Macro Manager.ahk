#MaxHotkeysPerInterval 9999
#HotkeyInterval 2000
#KeyHistory 0
#NoEnv
DetectHiddenWindows, On
#SingleInstance Force
#Persistent
#InstallMouseHook
#InstallKeybdHook
#UseHook On
#MaxThreadsPerHotkey 1
#MaxThreadsBuffer Off
SendMode Input
SetBatchLines, -1
SetMouseDelay, -1
SetKeyDelay, -1, -1
SetWinDelay, -1
SetControlDelay, -1
SetDefaultMouseSpeed, 0
ListLines, Off
Process, Priority,, AboveNormal
CoordMode, Mouse, Screen
CoordMode, ToolTip, Screen

; Run the manager and every process it launches at one consistent integrity
; level. The /restart marker prevents a failed UAC elevation from relaunching
; forever.
if (!A_IsAdmin) {
    fullCommandLine := DllCall("GetCommandLine", "Str")
    alreadyRestarted := RegExMatch(fullCommandLine, "i)(?:^|\s)/restart(?:\s|$)")

    if (!alreadyRestarted) {
        if (A_IsCompiled)
            elevatedCommand := "*RunAs """ . A_ScriptFullPath . """ /restart"
        else
            elevatedCommand := "*RunAs """ . A_AhkPath . """ """ . A_ScriptFullPath . """ /restart"

        launchFailed := false
        try {
            Run, %elevatedCommand%, %A_ScriptDir%, UseErrorLevel
            if (ErrorLevel)
                launchFailed := true
        } catch e {
            launchFailed := true
        }

        if (!launchFailed)
            ExitApp
    }

    MsgBox, 48, Macro Manager, Administrator permission is required to run Macro Manager.`nPlease accept the Windows UAC prompt and start it again.
    ExitApp
}

global CurrentCharacter := ""
global CurrentMacro := ""
global CurrentCatalogSchemaVersion := 4
global AppMode := "CharacterCombos"
global AutoDialogueEnabled := false
global AutoLootReady := false
global AutoDialogueReady := false
global SoundsEnabled := true
global TooltipsEnabled := true
global MacroRunning := false
global StopRequested := false
global HotkeyScope := "GameOnly"

global TriggerKey := ""
global TriggerDownHotkey := ""
global TriggerUpHotkey := ""
global ComboToggleKey := ""
global ComboToggleHotkey := ""
global CharacterToggleKey := ""
global CharacterToggleHotkey := ""
global AutoDialogueKey := ""
global AutoDialogueHotkey := ""
global InterfaceKey := ""
global InterfaceHotkey := ""
global RecorderHotkey := ""
global AutoLootKey := ""
global AutoLootHotkey := ""
global AutoLootEnabled := false
global AutoLootEpoch := 0
global ManagedHotkeyWindowSelector := ""
global MacroTriggerByHotkey := {}
global MacroTriggerBindings := []
global ActiveMacroTriggerKey := ""

global ConfigFile := A_ScriptDir . "\settings.ini"
global AutoHotkeyV11DownloadUrl := "https://www.autohotkey.com/download/1.1/"
global LState := false
global RState := false
global QState := false
global FState := false
global EState := false
global WState := false
global ShiftState := false
global AState := false
global DState := false
global TimerResolutionOn := false
global PerformanceModeOn := false

global AssetsDir := ""
global IconDir := ""
global SoundDir := ""
global AppVersion := "v1.7.8"
global AutoLaunchExePath := ""
global AutoLaunchEnabled := false
global AutoShutdownEnabled := true
global AutoShutdownGameSeen := false
global AutoShutdownMissingSince := 0
global WebUIHwnd := 0
global WebUIPid := 0
global WebUIExePath := ""
global WebUIConnected := false
global WebUILaunchTick := 0
global WebUIBringToFrontPending := false

global WebBridgeDir := ""
global WebBridgeCommandDir := ""
global WebBridgeStateFile := ""
global WebBridgeLastStateTick := 0
global WebBridgeInitialized := false
global WebNoticeSequence := 0
global WebErrorSequence := 0

global MacroRootDir := ""
global MacroRegistryFile := ""
global MacroCatalog := []
global MacroById := {}
global CharacterCatalog := {}
global CharacterOrder := []
global CharacterLibrary := {}
global CharacterLibraryOrder := []
global PendingMacroImport := ""
global MacroImportQueue := []
global MacroImportProcessing := false
global ActiveMacroPid := 0
global MacroPreviewPath := ""
global MacroPreviewExecuting := false

OnExit, CleanupOnExit

CheckAutoHotkeyV11OnFirstRun()
ResolveProjectPaths()
MacroCatalog_Initialize()
LoadRuntimeSettings()
LoadHotkeySettings()
RefreshMacroSpecificHotkeys()
if (AutoLaunchEnabled)
    RunAutoLaunchApp()
SetupTrayMenu()
UpdateTrayText()

WebUI_FileBridgeInitialize()
SetTimer, WebUIFileBridgeTick, 200, -20
SetTimer, AutoShutdownWatchTick, 1000

if (!LaunchWebUI())
    MsgBox, 48, Macro Manager, Unable to open the WebView2 interface.`nMacro Manager will remain available from the tray menu.
return


CheckAutoHotkeyV11OnFirstRun() {
    global ConfigFile, AutoHotkeyV11DownloadUrl

    IniRead, checkCompleted, %ConfigFile%, Prerequisites, AutoHotkeyV11CheckCompleted, 0
    if (checkCompleted = 1 || checkCompleted = "true" || checkCompleted = "ON")
        return

    isAvailable := IsAutoHotkeyV11Installed()

    ; This is intentionally a one-time prerequisite check. A successful check
    ; is silent; a missing installation shows one actionable warning only.
    IniWrite, 1, %ConfigFile%, Prerequisites, AutoHotkeyV11CheckCompleted
    if (isAvailable)
        return

    message := "AutoHotkey v1.1 is required to run Macro Manager macros."
        . "`n`nDownload: " . AutoHotkeyV11DownloadUrl
        . "`n`nOpen the official download page now?"
    MsgBox, 52, AutoHotkey v1.1 required, %message%
    IfMsgBox, Yes
        Run, %AutoHotkeyV11DownloadUrl%,, UseErrorLevel
}


IsAutoHotkeyV11Installed() {
    ; When the source script is already running under v1.1, the required
    ; interpreter is available even if it was installed in a custom folder.
    if (!A_IsCompiled && RegExMatch(A_AhkVersion, "^1\.1(?:\.|$)"))
        return true

    originalRegistryView := (A_PtrSize = 8) ? 64 : 32
    isRegistered := IsAutoHotkeyV11RegisteredInView(32)
    if (A_Is64bitOS && !isRegistered)
        isRegistered := IsAutoHotkeyV11RegisteredInView(64)
    SetRegView, %originalRegistryView%

    if (isRegistered)
        return true

    candidates := []
    candidates.Push(A_ProgramFiles . "\AutoHotkey\AutoHotkey.exe")
    EnvGet, programFiles64, ProgramW6432
    EnvGet, programFiles32, ProgramFiles(x86)
    if (programFiles64 != "")
        candidates.Push(programFiles64 . "\AutoHotkey\AutoHotkey.exe")
    if (programFiles32 != "")
        candidates.Push(programFiles32 . "\AutoHotkey\AutoHotkey.exe")

    for index, candidate in candidates {
        if (IsAutoHotkeyV11Executable(candidate))
            return true
    }

    return false
}


IsAutoHotkeyV11RegisteredInView(registryView) {
    SetRegView, %registryView%

    registryKeys := []
    registryKeys.Push("HKEY_LOCAL_MACHINE\SOFTWARE\AutoHotkey")
    registryKeys.Push("HKEY_CURRENT_USER\SOFTWARE\AutoHotkey")
    registryKeys.Push("HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\AutoHotkey")
    registryKeys.Push("HKEY_CURRENT_USER\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\AutoHotkey")

    for index, registryKey in registryKeys {
        RegRead, registeredVersion, %registryKey%, Version
        if (!ErrorLevel && RegExMatch(registeredVersion, "^1\.1(?:\.|$)"))
            return true

        RegRead, registeredVersion, %registryKey%, DisplayVersion
        if (!ErrorLevel && RegExMatch(registeredVersion, "^1\.1(?:\.|$)"))
            return true

        RegRead, installDirectory, %registryKey%, InstallDir
        if (ErrorLevel || installDirectory = "")
            RegRead, installDirectory, %registryKey%, InstallLocation

        if (!ErrorLevel && installDirectory != ""
            && IsAutoHotkeyV11Executable(RTrim(installDirectory, "\/") . "\AutoHotkey.exe"))
            return true
    }

    return false
}


IsAutoHotkeyV11Executable(executablePath) {
    if (!FileExist(executablePath))
        return false

    FileGetVersion, executableVersion, %executablePath%
    return !ErrorLevel && RegExMatch(executableVersion, "^1\.1(?:\.|$)")
}

ToggleCombo:
    SetMode(GetNextCombo(CurrentCharacter, CurrentMacro), true)
return

ToggleAutoDialogue:
    AutoDialogue_SetEnabled(!AutoDialogueEnabled)
    ShowShortcutTooltip(AutoDialogueReady ? "Auto Dialogue: " . (AutoDialogueEnabled ? "ON" : "OFF") : "Calibrate Auto Dialogue first", 900)
    dialogueToggleHeldKey := AutoDialogueKey
    KeyWait, %dialogueToggleHeldKey%
return

ToggleCharacter:
    SetCharacter(GetNextCharacter(CurrentCharacter), true)
return

SelectDynamicCharacter:
    SetCharacter(A_ThisMenuItem)
return

SelectDynamicCombo:
    dynamicComboId := MacroCatalog_FindComboIdByMenuLabel(CurrentCharacter, A_ThisMenuItem)
    if (dynamicComboId != "")
        SetMode(dynamicComboId)
return

MacroSpecificTrigger_Down:
    if (MacroRunning || !IsManagedHotkeyScopeActive())
        return

    macroTriggerKey := MacroSpecificTrigger_KeyFromThisHotkey(A_ThisHotkey)
    macroTriggerComboId := MacroSpecificTrigger_GetComboId(macroTriggerKey)
    if (macroTriggerComboId = "")
        return

    ; A custom trigger belongs to one character. Keep the global hotkey
    ; registered so character switching stays instant, but ignore it unless
    ; its owner is the character currently selected by the user.
    macroTriggerCombo := MacroCatalog_GetCombo(macroTriggerComboId)
    if (!IsObject(macroTriggerCombo) || macroTriggerCombo.character != CurrentCharacter)
        return

    StopRequested := false
    MacroRunning := true
    ActiveMacroTriggerKey := macroTriggerKey
    WebUI_SendState()
    PlayFeedbackSound("trigger")
    StartTimerResolution()

    try {
        RunMacroProcessById(macroTriggerComboId, macroTriggerKey)
    } finally {
        StopActiveMacroProcess()
        ReleaseAll()
        StopTimerResolution()
        MacroRunning := false
        StopRequested := false
        ActiveMacroTriggerKey := ""
        WebUI_SendState()
    }
return

MacroSpecificTrigger_Up:
    macroTriggerKey := MacroSpecificTrigger_KeyFromThisHotkey(A_ThisHotkey)
    if (ActiveMacroTriggerKey != "" && NormalizeHotkeyName(ActiveMacroTriggerKey) = NormalizeHotkeyName(macroTriggerKey)) {
        StopRequested := true
        StopActiveMacroProcess()
    }
return

Trigger_Down:
    if (MacroRunning)
        return

    if (!IsManagedHotkeyScopeActive())
        return

    StopRequested := false
    MacroRunning := true
    WebUI_SendState()
    PlayFeedbackSound("trigger")
    StartTimerResolution()

    try {
        if (MacroPreviewPath != "")
            RunMacroPreviewProcess(TriggerKey)
        else
            RunSelectedMacroProcess()
    } finally {
        StopActiveMacroProcess()
        ReleaseAll()
        StopTimerResolution()
        MacroRunning := false
        StopRequested := false
        WebUI_SendState()
    }
return

Trigger_Up:
    StopRequested := true
    StopActiveMacroProcess()
return

WebUIFileBridgeTick:
    WebUI_FileBridgeTick()
return

MacroCatalogImportQueueTick:
    MacroCatalog_ProcessImportQueue()
return


ShowSettingsGui:
    if (!LaunchWebUI())
        MsgBox, 48, Macro Manager, Unable to open the WebView2 interface.
return

ShowInterface:
    if (!LaunchWebUI(true))
        TrayTip, Macro Manager, Unable to open the WebView2 interface., 5, 3
return

ResetAllHotkeys:
    ResetHotkeysToDefault()
return

ReloadScript:
    Reload
return

ExitScript:
    ExitApp
return

TrayNoOp:
return


WebUI_FileBridgeInitialize() {
    global WebBridgeDir, WebBridgeCommandDir, WebBridgeStateFile
    global WebBridgeInitialized, WebBridgeLastStateTick

    WebBridgeDir := A_ScriptDir . "\bridge"
    WebBridgeCommandDir := WebBridgeDir . "\commands"
    WebBridgeStateFile := WebBridgeDir . "\state.txt"

    FileCreateDir, %WebBridgeDir%
    FileCreateDir, %WebBridgeCommandDir%

    ; Remove abandoned temporary files and stale commands from previous runs.
    Loop, Files, %WebBridgeCommandDir%\*.tmp, F
        FileDelete, %A_LoopFileFullPath%

    Loop, Files, %WebBridgeCommandDir%\*.cmd, F
        FileDelete, %A_LoopFileFullPath%

    WebBridgeInitialized := true
    WebBridgeLastStateTick := 0
    WebUI_FileBridgeWriteState()
    return true
}


WebUI_FileBridgeTick() {
    global MacroRunning, WebBridgeInitialized, WebBridgeLastStateTick

    if (!WebBridgeInitialized)
        return

    ; Priority -20 prevents this timer from interrupting normal-priority macro
    ; execution. This guard also avoids disk access while a combo is running.
    if (MacroRunning)
        return

    WebUI_FileBridgeProcessCommands()

    if ((A_TickCount - WebBridgeLastStateTick) >= 1000)
        WebUI_FileBridgeWriteState()
}


WebUI_FileBridgeProcessCommands() {
    global WebBridgeCommandDir
    global WebUIHwnd, WebUIPid, WebUIConnected, WebUILaunchTick
    global WebUIBringToFrontPending

    pattern := WebBridgeCommandDir . "\*.cmd"

    Loop, Files, %pattern%, F
    {
        commandPath := A_LoopFileFullPath
        payload := ""

        WebUI_ReadCommandPayload(commandPath, payload)

        ; Delete first so a command is never executed twice.
        FileDelete, %commandPath%

        if (payload = "")
            continue

        message := WebUI_ParsePayload(payload)
        if (!IsObject(message) || !message.HasKey("__valid") || !message.__valid) {
            WebUI_SendError("The interface command was rejected because its payload is invalid.", "INVALID_BRIDGE_PAYLOAD")
            continue
        }
        message.Delete("__valid")

        action := message.HasKey("action") ? message.action : ""
        if (!WebUI_IsAllowedAction(action)) {
            WebUI_SendError("The interface requested an unsupported action.", "UNSUPPORTED_BRIDGE_ACTION")
            continue
        }

        if (action = "uiReady") {
            if (message.HasKey("uiPid") && (message.uiPid + 0) > 0)
                WebUIPid := message.uiPid + 0
            if (message.HasKey("hwnd") && (message.hwnd + 0) > 0)
                WebUIHwnd := message.hwnd + 0

            WebUIConnected := true
            WebUILaunchTick := 0
            if (WebUIBringToFrontPending) {
                WebUI_PromoteWindow(WebUIHwnd, true)
                WebUIBringToFrontPending := false
            }
            WebUI_FileBridgeWriteState()
            continue
        }

        if (action = "uiClosed") {
            closedPid := message.HasKey("uiPid") ? (message.uiPid + 0) : 0
            if (!closedPid || closedPid = WebUIPid) {
                WebUIHwnd := 0
                WebUIPid := 0
                WebUIConnected := false
                WebUILaunchTick := 0
            }
            continue
        }

        WebUI_HandleCommand(message)
    }
}


WebUI_ReadCommandPayload(commandPath, ByRef payload) {
    payload := ""
    commandFile := ""

    try {
        ; Inspect the command as raw bytes before decoding it. AutoHotkey v1
        ; strings are NUL-terminated, so searching decoded text for Chr(0)
        ; makes an empty-string needle and rejects every valid command.
        commandFile := FileOpen(commandPath, "r")
        if !IsObject(commandFile)
            return false

        byteCount := commandFile.Length
        if (byteCount <= 0 || byteCount > 65536) {
            commandFile.Close()
            return false
        }

        VarSetCapacity(rawPayload, byteCount, 0)
        readCount := commandFile.RawRead(rawPayload, byteCount)
        commandFile.Close()
        commandFile := ""

        if (readCount != byteCount)
            return false

        Loop, %byteCount%
        {
            if (NumGet(rawPayload, A_Index - 1, "UChar") = 0)
                return false
        }

        payload := StrGet(&rawPayload, byteCount, "UTF-8")
        return (payload != "")
    } catch e {
        if IsObject(commandFile)
            commandFile.Close()
        payload := ""
        return false
    }
}


WebUI_FileBridgeWriteState(payload := "") {
    global WebBridgeStateFile, WebBridgeLastStateTick, WebBridgeInitialized
    global SoundsEnabled, MacroRunning, AppMode, HotkeyScope
    global CurrentCharacter, CurrentMacro
    global TriggerKey, ComboToggleKey, CharacterToggleKey, AutoDialogueKey, InterfaceKey, RecorderHotkey, AutoLootKey
    global AutoShutdownEnabled, AutoLaunchExePath, AutoLaunchEnabled, AppVersion, PendingMacroImport
    global AutoDialogueEnabled, AutoLootEnabled, AutoLootEpoch

    if (!WebBridgeInitialized || WebBridgeStateFile = "")
        return false

    if (payload = "") {
        importConflictRequestId := ""
        importConflictName := ""
        importConflictCharacter := ""
        importConflictSuggestedName := ""
        importConflictReplaceAllowed := 0
        importConflictError := ""
        if IsObject(PendingMacroImport) {
            importConflictRequestId := PendingMacroImport.requestId
            importConflictName := PendingMacroImport.comboName
            importConflictCharacter := PendingMacroImport.characterName
            importConflictSuggestedName := PendingMacroImport.suggestedName
            importConflictReplaceAllowed := PendingMacroImport.replaceAllowed ? 1 : 0
            importConflictError := PendingMacroImport.error
        }

        enginePid := DllCall("GetCurrentProcessId", "UInt")
        payload := "type=state"
            . "`nenginePid=" . enginePid
            . "`nheartbeat=" . A_TickCount
            . "`ntooltipsEnabled=" . (TooltipsEnabled ? 1 : 0)
            . "`nsoundsEnabled=" . (SoundsEnabled ? 1 : 0)
            . "`nmacroRunning=" . (MacroRunning ? 1 : 0)
            . "`nappMode=" . AppMode
            . "`nhotkeyScope=" . HotkeyScope
            . "`ncharacter=" . CurrentCharacter
            . "`ncombo=" . CurrentMacro
            . "`ncomboDisplay=" . GetComboDisplay(CurrentMacro)
            . "`ncatalogJson=" . MacroCatalog_ToJson()
            . "`ntriggerKey=" . TriggerKey
            . "`ncomboToggleKey=" . ComboToggleKey
            . "`ncharacterToggleKey=" . CharacterToggleKey
            . "`nautoDialogueKey=" . AutoDialogueKey
            . "`ninterfaceKey=" . InterfaceKey
            . "`nrecorderHotkey=" . RecorderHotkey
            . "`nautoLootKey=" . AutoLootKey
            . "`nautoLootEnabled=" . (AutoLootEnabled ? 1 : 0)
            . "`nautoDialogueEnabled=" . (AutoDialogueEnabled ? 1 : 0)
            . "`nautoLootEpoch=" . AutoLootEpoch
            . "`nautoLootReceiver=" . A_ScriptHwnd
            . "`nautoLaunchPath=" . AutoLaunchExePath
            . "`nautoLaunchEnabled=" . (AutoLaunchEnabled ? 1 : 0)
            . "`nautoShutdownEnabled=" . (AutoShutdownEnabled ? 1 : 0)
            . "`nimportConflictRequestId=" . importConflictRequestId
            . "`nimportConflictName=" . importConflictName
            . "`nimportConflictCharacter=" . importConflictCharacter
            . "`nimportConflictSuggestedName=" . importConflictSuggestedName
            . "`nimportConflictReplaceAllowed=" . importConflictReplaceAllowed
            . "`nimportConflictError=" . importConflictError
            . "`nversion=" . AppVersion
    }

    tempPath := WebBridgeStateFile . "." . DllCall("GetCurrentProcessId", "UInt") . ".tmp"
    FileDelete, %tempPath%

    success := false
    try {
        stateFile := FileOpen(tempPath, "w", "UTF-8-RAW")
        if IsObject(stateFile) {
            stateFile.Write(payload)
            stateFile.Close()
            FileMove, %tempPath%, %WebBridgeStateFile%, 1
            success := !ErrorLevel
        }
    } catch e {
        success := false
    }

    if (success)
        WebBridgeLastStateTick := A_TickCount
    else
        FileDelete, %tempPath%

    return success
}


WebUI_FindWindowByPid(processId) {
    if (!processId)
        return 0

    WinGet, windowList, List, ahk_pid %processId%
    Loop, %windowList%
    {
        hwnd := windowList%A_Index%
        if (hwnd && DllCall("IsWindow", "Ptr", hwnd))
            return hwnd
    }

    return 0
}


WebUI_PromoteWindow(hwnd, temporarilyTopMost := false) {
    if (!hwnd || !DllCall("IsWindow", "Ptr", hwnd))
        return false

    WinShow, ahk_id %hwnd%
    WinRestore, ahk_id %hwnd%
    ; Clear a persistent topmost state left by an older engine build. When F11
    ; requests promotion, notify the current C# host directly. It keeps itself
    ; above the game only while focused and clears TopMost on deactivation.
    WinSet, AlwaysOnTop, Off, ahk_id %hwnd%
    if (temporarilyTopMost)
        PostMessage, 0x8001, 0, 0,, ahk_id %hwnd%
    else
        PostMessage, 0x8002, 0, 0,, ahk_id %hwnd%
    WinActivate, ahk_id %hwnd%
    return true
}

WebUI_ActivateExisting(bringToFront := false) {
    global WebUIHwnd, WebUIPid, WebUIConnected, WebUILaunchTick
    global WebUIBringToFrontPending

    if (WebUIHwnd && DllCall("IsWindow", "Ptr", WebUIHwnd)) {
        WebUI_PromoteWindow(WebUIHwnd, bringToFront)
        if (bringToFront)
            WebUIBringToFrontPending := false
        WebUI_SendState()
        return true
    }

    WebUIHwnd := 0

    if (!WebUIPid)
        return false

    Process, Exist, %WebUIPid%
    if (ErrorLevel != WebUIPid) {
        WebUIPid := 0
        WebUIConnected := false
        WebUILaunchTick := 0
        return false
    }

    discoveredHwnd := WebUI_FindWindowByPid(WebUIPid)
    if (discoveredHwnd) {
        WebUIHwnd := discoveredHwnd
        WebUIConnected := true
        WebUI_PromoteWindow(WebUIHwnd, bringToFront)
        if (bringToFront)
            WebUIBringToFrontPending := false
        WebUI_SendState()
        return true
    }

    ; The process exists but its window is not ready yet. During the first
    ; five seconds this is a normal startup race, so never launch a duplicate.
    if (WebUILaunchTick && (A_TickCount - WebUILaunchTick) < 5000)
        return true

    ; A UI process without a window after the startup period is stale.
    WebUIPid := 0
    WebUIConnected := false
    WebUILaunchTick := 0
    return false
}


LaunchWebUI(bringToFront := false) {
    global WebUIHwnd, WebUIPid, WebUIExePath, WebUILaunchTick
    global WebUIBringToFrontPending

    if (bringToFront)
        WebUIBringToFrontPending := true

    if (WebUI_ActivateExisting(bringToFront))
        return true

    WebUIExePath := ResolveWebUIExePath()
    if (WebUIExePath = "") {
        WebUIBringToFrontPending := false
        TrayTip, Macro Manager, WebView2 UI executable was not found. Build UIHost and place UMM.UI.exe beside this script., 5, 2
        return false
    }

    SplitPath, WebUIExePath, uiExeName, uiExeDir
    enginePid := DllCall("GetCurrentProcessId", "UInt")
    command := """" . WebUIExePath . """ --engine-pid " . enginePid
        . " --root """ . A_ScriptDir . """"

    WebUILaunchTick := A_TickCount
    Run, %command%, %uiExeDir%, UseErrorLevel, WebUIPid
    if (ErrorLevel) {
        WebUIPid := 0
        WebUILaunchTick := 0
        WebUIBringToFrontPending := false
        TrayTip, Macro Manager, Failed to start the WebView2 interface., 5, 3
        return false
    }

    return true
}

ResolveWebUIExePath() {
    candidates := []
    ; build-and-stage.ps1 publishes the current UI into dist. Prefer that
    ; output when this source-tree engine is launched so an older executable
    ; beside the project files can never hide a successful rebuild.
    candidates.Push(A_ScriptDir . "\dist\UMM.UI.exe")
    candidates.Push(A_ScriptDir . "\UMM.UI.exe")
    candidates.Push(A_ScriptDir . "\UMM.UI\UMM.UI.exe")
    candidates.Push(A_ScriptDir . "\UIHost\bin\Release\net8.0-windows\win-x64\publish\UMM.UI.exe")
    candidates.Push(A_ScriptDir . "\UIHost\bin\Release\net8.0-windows\publish\UMM.UI.exe")

    for index, candidate in candidates {
        if FileExist(candidate)
            return candidate
    }

    return ""
}

WebUI_ParsePayload(payload) {
    result := {__valid: false}

    ; FileOpen normally consumes a UTF-8 BOM, but tolerate both its decoded
    ; form and the raw byte sequence so commands from older UI builds remain
    ; compatible with the strict parser.
    if (SubStr(payload, 1, 1) = Chr(0xFEFF))
        payload := SubStr(payload, 2)
    else if (SubStr(payload, 1, 3) = Chr(0xEF) . Chr(0xBB) . Chr(0xBF))
        payload := SubStr(payload, 4)

    if (payload = "" || StrLen(payload) > 32768)
        return result

    lineCount := 0

    Loop, Parse, payload, `n, `r
    {
        line := A_LoopField
        if (line = "")
            continue

        lineCount += 1
        if (lineCount > 32)
            return result

        equalsPos := InStr(line, "=")
        if (equalsPos <= 1)
            return result

        key := SubStr(line, 1, equalsPos - 1)
        value := SubStr(line, equalsPos + 1)

        if (!RegExMatch(key, "^[A-Za-z][A-Za-z0-9]{0,63}$")
            || result.HasKey(key)
            || !WebUI_IsSafeProtocolValue(value, 16384))
            return result

        result[key] := value
    }

    if (!result.HasKey("action") || result.action = "")
        return result

    result.__valid := true
    return result
}

WebUI_IsSafeProtocolValue(value, maximumLength) {
    if (StrLen(value) > maximumLength)
        return false

    ; Avoid relying on a regex range containing \x00. AutoHotkey v1 builds
    ; differ in how that pattern is compiled, which caused valid bridge
    ; commands to be rejected on startup on some machines.
    Loop, Parse, value
    {
        codePoint := Asc(A_LoopField)
        if (codePoint < 32 || codePoint = 127)
            return false
    }

    return true
}

WebUI_IsAllowedAction(action) {
    static allowedActions := "|uiReady|uiClosed|requestState|setCharacter|setCombo|setSoundsEnabled|setTooltipsEnabled|importMacro|importMacroFiles|resolveImportConflict|editMacro|deleteMacro|exportMacro|reorderMacros|refreshMacroCatalog|startMacroPreview|stopMacroPreview|setAutoLootEnabled|setAutoDialogueEnabled|setAutomationReady|setHotkey|setHotkeyScope|resetHotkeys|setAutoLaunchPath|setAutoLaunchEnabled|setAutoShutdownEnabled|browseAutoLaunch|startGame|clearAutoLaunch|reloadEngine|exitEngine|"
    return InStr(allowedActions, "|" . action . "|", true)
}

WebUI_HandleCommand(message) {
    global MacroRunning, SoundsEnabled
    global AutoShutdownEnabled, AutoLaunchExePath, AutoLaunchEnabled, ConfigFile
    global CurrentCharacter, CurrentMacro, CharacterOrder

    action := message.HasKey("action") ? message.action : ""
    value := message.HasKey("value") ? message.value : ""

    if (action = "setAutomationReady") {
        Automation_SetReady(WebUI_ToBool(message.loot), WebUI_ToBool(message.dialogue))
        return
    }
    if (action = "setAutoDialogueEnabled") {
        AutoDialogue_SetEnabled(WebUI_ToBool(value))
        return
    }
    if (action = "setAutoLootEnabled") {
        AutoLoot_SetEnabled(WebUI_ToBool(value))
        return
    }

    if (action = "requestState") {
        WebUI_SendState()
        return
    }

    if (action = "setCharacter") {
        if (MacroRunning) {
            WebUI_SendError("Release the trigger before changing character.")
            return
        }
        SetCharacter(value)
        return
    }

    if (action = "setCombo") {
        if (MacroRunning) {
            WebUI_SendError("Release the trigger before changing combo.")
            return
        }
        SetMode(value)
        return
    }

    if (action = "setTooltipsEnabled") {
        TooltipsEnabled := WebUI_ToBool(value)
        IniWrite, % (TooltipsEnabled ? 1 : 0), %ConfigFile%, Settings, TooltipsEnabled
        if (!TooltipsEnabled) {
            SetTimer, HideTooltip, Off
            ToolTip
        }
        WebUI_SendState()
        return
    }
    if (action = "setSoundsEnabled") {
        desired := WebUI_ToBool(value)
        if (desired != SoundsEnabled)
            ToggleSoundsEnabled()
        else
            WebUI_SendState()
        return
    }

    if (action = "importMacro") {
        characterName := message.HasKey("character") ? message.character : ""
        MacroCatalog_Import(characterName)
        return
    }

    if (action = "importMacroFiles") {
        characterName := message.HasKey("character") ? message.character : ""
        fileCount := message.HasKey("fileCount") ? message.fileCount : ""
        if (!RegExMatch(fileCount, "^\d{1,2}$") || fileCount < 1 || fileCount > 20) {
            WebUI_SendError("Drop between 1 and 20 .ahk files at a time.")
            return
        }
        paths := []
        Loop, %fileCount%
            paths.Push(message.HasKey("sourcePath" . A_Index) ? message["sourcePath" . A_Index] : "")
        MacroCatalog_QueueImports(characterName, paths)
        return
    }

    if (action = "resolveImportConflict") {
        requestId := message.HasKey("requestId") ? message.requestId : ""
        decision := message.HasKey("decision") ? message.decision : ""
        renamedName := message.HasKey("comboName") ? message.comboName : ""
        MacroCatalog_ResolveImportConflict(requestId, decision, renamedName)
        return
    }

    if (action = "editMacro") {
        comboId := message.HasKey("comboId") ? message.comboId : ""
        comboName := message.HasKey("comboName") ? message.comboName : ""
        tooltipName := message.HasKey("tooltip") ? message.tooltip : ""
        tagName := message.HasKey("tag") ? message.tag : ""
        MacroCatalog_Edit(comboId, comboName, tooltipName, tagName)
        return
    }

    if (action = "deleteMacro") {
        comboId := message.HasKey("comboId") ? message.comboId : value
        MacroCatalog_DeleteImported(comboId)
        return
    }

    if (action = "exportMacro") {
        comboId := message.HasKey("comboId") ? message.comboId : value
        MacroCatalog_Export(comboId)
        return
    }

    if (action = "reorderMacros") {
        if (MacroRunning) {
            WebUI_SendError("Release the trigger before reordering macros.")
            return
        }

        characterName := message.HasKey("character") ? message.character : ""
        orderedComboIds := message.HasKey("comboIds") ? message.comboIds : ""
        MacroCatalog_Reorder(characterName, orderedComboIds)
        return
    }

    if (action = "refreshMacroCatalog") {
        if (MacroRunning) {
            WebUI_SendError("Release the trigger before refreshing the macro library.")
            return
        }

        preferredComboId := message.HasKey("preferredComboId") ? message.preferredComboId : ""
        if (!MacroCatalog_Load()) {
            WebUI_SendError("The macro was saved, but the macro library could not be reloaded.")
            return
        }

        preferredCombo := MacroCatalog_GetCombo(preferredComboId)
        if (IsObject(preferredCombo)) {
            CurrentCharacter := preferredCombo.character
            CurrentMacro := preferredCombo.id
        } else if (!IsValidComboForCharacter(CurrentCharacter, CurrentMacro)) {
            CurrentCharacter := CharacterOrder.Length() ? CharacterOrder[1] : ""
            CurrentMacro := GetDefaultComboForCharacter(CurrentCharacter)
        }

        SaveRuntimeSettings()
        SetupTrayMenu()
        UpdateTrayText()
        WebUI_SendState()
        return
    }

    if (action = "startMacroPreview") {
        previewId := message.HasKey("previewId") ? message.previewId : ""
        MacroPreview_Start(previewId)
        return
    }

    if (action = "stopMacroPreview") {
        MacroPreview_Stop()
        return
    }

    if (action = "setHotkey") {
        target := message.HasKey("target") ? message.target : ""
        WebUI_SetHotkey(target, value)
        return
    }

    if (action = "setHotkeyScope") {
        SetHotkeyScope(value)
        return
    }

    if (action = "resetHotkeys") {
        if (MacroRunning) {
            WebUI_SendError("Release the trigger before resetting hotkeys.")
            return
        }
        ResetHotkeysToDefault()
        SetupTrayMenu()
        UpdateTrayText()
        WebUI_SendState()
        return
    }

    if (action = "setAutoLaunchPath") {
        if (value = "") {
            ClearAutoLaunchExePath()
            return
        }

        SplitPath, value, fileName, fileDir, fileExt
        StringLower, fileExt, fileExt
        if (!FileExist(value) || fileExt != "exe") {
            WebUI_SendError("Select a valid executable file.")
            return
        }

        previousPath := AutoLaunchExePath
        AutoLaunchExePath := value
        if (!RefreshManagedHotkeyScope()) {
            AutoLaunchExePath := previousPath
            WebUI_SendError("The game path was not saved because its hotkeys could not be rebound safely.")
            return
        }

        IniWrite, %AutoLaunchExePath%, %ConfigFile%, Settings, AutoLaunchExe
        WebUI_SendState()
        ShowModeTooltip("Game executable saved", 1000)
        return
    }

    if (action = "setAutoShutdownEnabled") {
        AutoShutdown_SetEnabled(WebUI_ToBool(value))
        return
    }

    if (action = "setAutoLaunchEnabled") {
        AutoLaunchEnabled := (AutoLaunchExePath != "" && FileExist(AutoLaunchExePath)) ? WebUI_ToBool(value) : false
        IniWrite, % (AutoLaunchEnabled ? 1 : 0), %ConfigFile%, Settings, AutoLaunchEnabled
        WebUI_SendState()
        return
    }

    if (action = "browseAutoLaunch") {
        BrowseForAutoLaunchExe(false)
        return
    }

    if (action = "startGame") {
        RunAutoLaunchApp(true)
        return
    }

    if (action = "clearAutoLaunch") {
        ClearAutoLaunchExePath()
        return
    }

    if (action = "reloadEngine") {
        Reload
        return
    }

    if (action = "exitEngine") {
        ExitApp
        return
    }
}

WebUI_SetHotkey(target, newKey) {
    global MacroRunning

    if (MacroRunning) {
        WebUI_SendError("Release the trigger before changing hotkeys.")
        return false
    }

    if (!IsAllowedKeyForTarget(newKey, target)) {
        WebUI_SendError("This key is reserved, invalid, or already assigned.")
        return false
    }

    success := false
    if (target = "Trigger")
        success := SetTriggerHotkey(newKey, true)
    else if (target = "ComboToggle")
        success := SetComboToggleHotkey(newKey, true)
    else if (target = "CharacterToggle")
        success := SetCharacterToggleHotkey(newKey, true)
    else if (target = "AutoDialogue")
        success := SetAutoDialogueHotkey(newKey, true)
    else if (target = "Interface")
        success := SetInterfaceHotkey(newKey, true)
    else if (target = "Recorder")
        success := SetRecorderHotkey(newKey, true)
    else if (target = "AutoLoot")
        success := SetAutoLootHotkey(newKey, true)

    if (!success) {
        WebUI_SendError("AutoHotkey could not register that key.")
        return false
    }

    SetupTrayMenu()
    UpdateTrayText()
    WebUI_SendState()
    ShowModeTooltip("Hotkey updated", 900)
    return true
}

WebUI_ToBool(value) {
    StringLower, lowerValue, value
    return (lowerValue = "1" || lowerValue = "true" || lowerValue = "on" || lowerValue = "yes")
}

WebUI_SendState() {
    global WebUIHwnd

    fileResult := WebUI_FileBridgeWriteState()

    messageResult := false
    if (WebUIHwnd && DllCall("IsWindow", "Ptr", WebUIHwnd)) {
        global SoundsEnabled, MacroRunning, AppMode, HotkeyScope
        global CurrentCharacter, CurrentMacro
        global TriggerKey, ComboToggleKey, CharacterToggleKey, AutoDialogueKey, InterfaceKey, RecorderHotkey, AutoLootKey
        global AutoShutdownEnabled, AutoLaunchExePath, AutoLaunchEnabled, AppVersion, PendingMacroImport
        global AutoDialogueEnabled, AutoLootEnabled, AutoLootEpoch

        importConflictRequestId := ""
        importConflictName := ""
        importConflictCharacter := ""
        importConflictSuggestedName := ""
        importConflictReplaceAllowed := 0
        importConflictError := ""
        if IsObject(PendingMacroImport) {
            importConflictRequestId := PendingMacroImport.requestId
            importConflictName := PendingMacroImport.comboName
            importConflictCharacter := PendingMacroImport.characterName
            importConflictSuggestedName := PendingMacroImport.suggestedName
            importConflictReplaceAllowed := PendingMacroImport.replaceAllowed ? 1 : 0
            importConflictError := PendingMacroImport.error
        }

        payload := "type=state"
            . "`ntooltipsEnabled=" . (TooltipsEnabled ? 1 : 0)
            . "`nsoundsEnabled=" . (SoundsEnabled ? 1 : 0)
            . "`nmacroRunning=" . (MacroRunning ? 1 : 0)
            . "`nappMode=" . AppMode
            . "`nhotkeyScope=" . HotkeyScope
            . "`ncharacter=" . CurrentCharacter
            . "`ncombo=" . CurrentMacro
            . "`ncomboDisplay=" . GetComboDisplay(CurrentMacro)
            . "`ncatalogJson=" . MacroCatalog_ToJson()
            . "`ntriggerKey=" . TriggerKey
            . "`ncomboToggleKey=" . ComboToggleKey
            . "`ncharacterToggleKey=" . CharacterToggleKey
            . "`nautoDialogueKey=" . AutoDialogueKey
            . "`ninterfaceKey=" . InterfaceKey
            . "`nrecorderHotkey=" . RecorderHotkey
            . "`nautoLootKey=" . AutoLootKey
            . "`nautoLootEnabled=" . (AutoLootEnabled ? 1 : 0)
            . "`nautoDialogueEnabled=" . (AutoDialogueEnabled ? 1 : 0)
            . "`nautoLootEpoch=" . AutoLootEpoch
            . "`nautoLootReceiver=" . A_ScriptHwnd
            . "`nautoLaunchPath=" . AutoLaunchExePath
            . "`nautoLaunchEnabled=" . (AutoLaunchEnabled ? 1 : 0)
            . "`nautoShutdownEnabled=" . (AutoShutdownEnabled ? 1 : 0)
            . "`nimportConflictRequestId=" . importConflictRequestId
            . "`nimportConflictName=" . importConflictName
            . "`nimportConflictCharacter=" . importConflictCharacter
            . "`nimportConflictSuggestedName=" . importConflictSuggestedName
            . "`nimportConflictReplaceAllowed=" . importConflictReplaceAllowed
            . "`nimportConflictError=" . importConflictError
            . "`nversion=" . AppVersion

        messageResult := WebUI_SendMessage(payload)
    }

    return fileResult || messageResult
}

WebUI_SendNotice(message) {
    global WebBridgeDir, WebNoticeSequence

    WebNoticeSequence += 1
    noticeId := A_NowUTC . "-" . A_TickCount . "-" . WebNoticeSequence

    safeMessage := StrReplace(message, "`r", " ")
    safeMessage := StrReplace(safeMessage, "`n", " ")
    payload := "type=notice`nmessage=" . safeMessage
        . "`ncreatedUtc=" . A_NowUTC
        . "`nnoticeId=" . noticeId

    messageFile := WebBridgeDir . "\error.txt"
    tempFile := messageFile . ".tmp"
    FileDelete, %tempFile%
    try {
        output := FileOpen(tempFile, "w", "UTF-8-RAW")
        if IsObject(output) {
            output.Write(payload)
            output.Close()
            FileMove, %tempFile%, %messageFile%, 1
        }
    } catch e {
        FileDelete, %tempFile%
    }
    WebUI_SendMessage(payload)
}

WebUI_SendError(message, errorCode := "") {
    global WebBridgeDir, WebErrorSequence

    WebErrorSequence += 1
    errorId := A_NowUTC . "-" . A_TickCount . "-" . WebErrorSequence
    safeMessage := StrReplace(message, "`r", " ")
    safeMessage := StrReplace(safeMessage, "`n", " ")
    payload := "type=error`nmessage=" . safeMessage
        . "`ncreatedUtc=" . A_NowUTC
        . "`nerrorId=" . errorId
    if (errorCode != "")
        payload .= "`nerrorCode=" . errorCode

    errorFile := WebBridgeDir . "\error.txt"
    tempFile := errorFile . ".tmp"
    FileDelete, %tempFile%

    try {
        output := FileOpen(tempFile, "w", "UTF-8-RAW")
        if IsObject(output) {
            output.Write(payload)
            output.Close()
            FileMove, %tempFile%, %errorFile%, 1
        }
    } catch e {
        FileDelete, %tempFile%
    }

    WebUI_SendMessage(payload)
}

WebUI_SendMessage(payload) {
    global WebUIHwnd, WebUIConnected

    if (!WebUIHwnd || !DllCall("IsWindow", "Ptr", WebUIHwnd)) {
        WebUIHwnd := 0
        WebUIConnected := false
        return false
    }

    VarSetCapacity(copyData, 3 * A_PtrSize, 0)
    byteCount := (StrLen(payload) + 1) * 2
    NumPut(1, copyData, 0, "UPtr")
    NumPut(byteCount, copyData, A_PtrSize, "UInt")
    NumPut(&payload, copyData, 2 * A_PtrSize, "UPtr")

    senderHwnd := A_ScriptHwnd
    dataAddress := &copyData
    SendMessage, 0x4A, %senderHwnd%, %dataAddress%,, ahk_id %WebUIHwnd%,,,, 1000
    if (ErrorLevel = "FAIL") {
        WebUIHwnd := 0
        WebUIConnected := false
        return false
    }

    WebUIConnected := true
    return true
}


MacroCatalog_Initialize() {
    global MacroRootDir, MacroRegistryFile

    MacroRootDir := A_ScriptDir . "\Macros"
    MacroRegistryFile := MacroRootDir . "\registry.ini"

    if !InStr(FileExist(MacroRootDir), "D")
        FileCreateDir, %MacroRootDir%
    if !InStr(FileExist(MacroRootDir . "\User"), "D")
        FileCreateDir, % MacroRootDir . "\User"

    if (!FileExist(MacroRegistryFile)) {
        MsgBox, 48, Macro Manager, Macro registry was not found:`n%MacroRegistryFile%
        ExitApp
    }

    ; AutoHotkey v1 INI enumeration can ignore the first section when a
    ; UTF-8 BOM appears directly before its opening bracket.
    if (!MacroCatalog_RemoveUtf8Bom()) {
        MsgBox, 48, Macro Manager, The macro registry encoding could not be normalized:`n%MacroRegistryFile%
        ExitApp
    }

    ; Compatibility migrations are schema-gated and normally run once.
    ; Daily startup reads only the dynamic registry after the schema is current.
    if (!MacroCatalog_ApplyMigrations()) {
        MsgBox, 48, Macro Manager, Some legacy macro packages could not be upgraded.`nThey will be retried on the next startup.
    }

    ; Convert registered timestamped import folders and IDs to the stable
    ; package format. Failures remain registered under their previous ID.
    if (!MacroCatalog_NormalizeLegacyImportedPackages())
        MsgBox, 48, Macro Manager, Some older imported macro package names could not be normalized.`nThey will be retried on the next startup.

    ; Recover complete manifest-backed packages that are missing from the
    ; registry. Source-only folders are intentionally ignored.
    MacroCatalog_RegisterOrphanImports()

    if (!MacroCatalog_Load()) {
        MsgBox, 48, Macro Manager, No valid macro packages were found in:`n%MacroRegistryFile%
        ExitApp
    }
}

MacroCatalog_RemoveUtf8Bom() {
    global MacroRegistryFile

    inputFile := FileOpen(MacroRegistryFile, "r")
    if (!IsObject(inputFile))
        return false

    fileLength := inputFile.Length
    if (fileLength < 3) {
        inputFile.Close()
        return true
    }

    firstByte := inputFile.ReadUChar()
    secondByte := inputFile.ReadUChar()
    thirdByte := inputFile.ReadUChar()

    if (firstByte != 0xEF || secondByte != 0xBB || thirdByte != 0xBF) {
        inputFile.Close()
        return true
    }

    remainingLength := fileLength - 3
    VarSetCapacity(fileData, remainingLength, 0)
    bytesRead := 0

    if (remainingLength > 0)
        bytesRead := inputFile.RawRead(fileData, remainingLength)

    inputFile.Close()

    if (remainingLength > 0 && bytesRead != remainingLength)
        return false

    tempPath := MacroRegistryFile . ".nobom." . A_TickCount . ".tmp"
    FileDelete, %tempPath%

    outputFile := FileOpen(tempPath, "w")
    if (!IsObject(outputFile))
        return false

    bytesWritten := 0
    if (remainingLength > 0)
        bytesWritten := outputFile.RawWrite(fileData, remainingLength)

    outputFile.Close()

    if (remainingLength > 0 && bytesWritten != remainingLength) {
        FileDelete, %tempPath%
        return false
    }

    FileMove, %tempPath%, %MacroRegistryFile%, 1
    if (ErrorLevel) {
        FileDelete, %tempPath%
        return false
    }

    return true
}


MacroCatalog_NormalizePackagePath(path) {
    path := StrReplace(path, "/", "\")
    path := RTrim(path, "\")
    StringLower, path, path
    return path
}

MacroCatalog_ReadPackageManifest(manifestPath) {
    metadata := {}

    if (!FileExist(manifestPath))
        return metadata

    FileRead, manifestText, %manifestPath%
    if (ErrorLevel)
        return metadata

    if (Asc(SubStr(manifestText, 1, 1)) = 0xFEFF)
        manifestText := SubStr(manifestText, 2)

    inMacroSection := false
    Loop, Parse, manifestText, `n, `r
    {
        line := Trim(A_LoopField, " `t")
        if (line = "" || SubStr(line, 1, 1) = ";")
            continue

        if (SubStr(line, 1, 1) = "[" && SubStr(line, 0) = "]") {
            sectionName := Trim(SubStr(line, 2, StrLen(line) - 2))
            StringLower, sectionName, sectionName
            inMacroSection := (sectionName = "macro")
            continue
        }

        if (!inMacroSection)
            continue

        separator := InStr(line, "=")
        if (!separator)
            continue

        keyName := Trim(SubStr(line, 1, separator - 1))
        keyValue := Trim(SubStr(line, separator + 1))
        StringLower, keyName, keyName
        metadata[keyName] := keyValue
    }

    return metadata
}

MacroCatalog_ReadExportMetadata(sourcePath) {
    metadata := {}

    if (!FileExist(sourcePath))
        return metadata

    FileRead, sourceText, %sourcePath%
    if (ErrorLevel)
        return metadata

    if (Asc(SubStr(sourceText, 1, 1)) = 0xFEFF)
        sourceText := SubStr(sourceText, 2)

    Loop, Parse, sourceText, `n, `r
    {
        if (A_Index > 80)
            break

        line := Trim(A_LoopField, " `t")
        if (line = "")
            continue
        if (SubStr(line, 1, 1) != ";")
            break

        if (!RegExMatch(line, "i)^;\s*([^:]+):\s*(.*)$", fieldMatch))
            continue

        fieldName := Trim(fieldMatch1)
        fieldValue := Trim(fieldMatch2)
        StringLower, fieldName, fieldName
        fieldName := LTrim(fieldName, "@")

        ; The first managed header is authoritative. Older exported files may
        ; contain a second, stale header in their embedded source; it must not
        ; overwrite the current metadata that appears first in the file.
        if (fieldName = "character" && !metadata.HasKey("character"))
            metadata["character"] := fieldValue
        else if ((fieldName = "macro" || fieldName = "name") && !metadata.HasKey("name"))
            metadata["name"] := fieldValue
        else if ((fieldName = "tooltip" || fieldName = "description") && !metadata.HasKey("tooltip"))
            metadata["tooltip"] := fieldValue
        else if ((fieldName = "tag" || fieldName = "tags") && !metadata.HasKey("tag"))
            metadata["tag"] := fieldValue
        else if (fieldName = "execution mode" && !metadata.HasKey("executionmode"))
            metadata["executionmode"] := fieldValue
        else if (fieldName = "detected trigger" && !metadata.HasKey("detectedtrigger"))
            metadata["detectedtrigger"] := fieldValue
        else if (fieldName = "macro trigger" && !metadata.HasKey("macrotrigger"))
            metadata["macrotrigger"] := fieldValue
    }

    return metadata
}

MacroCatalog_WritePackageManifest(manifestPath, comboId, characterName, imageName, comboName, tooltipName, tagName, macroTrigger := "") {
    manifestText := "[Macro]`r`n"
        . "Id=" . comboId . "`r`n"
        . "Character=" . characterName . "`r`n"
        . "Image=" . imageName . "`r`n"
        . "Name=" . comboName . "`r`n"
        . "Tooltip=" . tooltipName . "`r`n"
        . "Tag=" . tagName . "`r`n"
        . "MacroTrigger=" . macroTrigger . "`r`n"
        . "Source=source.ahk`r`n"
        . "ManagedPackage=1`r`n"
        . "PackageFormat=2`r`n"
        . "Version=2`r`n"

    return MacroCatalog_WriteAtomicText(manifestPath, manifestText)
}

MacroCatalog_NormalizeLegacyImportedPackages() {
    global MacroRegistryFile, ConfigFile

    knownIds := {}
    IniRead, sections, %MacroRegistryFile%
    if (sections = "ERROR")
        return true

    Loop, Parse, sections, `n, `r
    {
        section := Trim(A_LoopField)
        if (SubStr(section, 1, 6) != "Combo.")
            continue

        IniRead, knownId, %MacroRegistryFile%, %section%, Id,
        knownId := Trim(knownId)
        if (knownId != "")
            knownIds[knownId] := true
    }

    failedCount := 0
    Loop, Parse, sections, `n, `r
    {
        oldSection := Trim(A_LoopField)
        if (SubStr(oldSection, 1, 6) != "Combo.")
            continue

        IniRead, oldId, %MacroRegistryFile%, %oldSection%, Id,
        IniRead, characterName, %MacroRegistryFile%, %oldSection%, Character,
        IniRead, imageName, %MacroRegistryFile%, %oldSection%, Image,
        IniRead, comboName, %MacroRegistryFile%, %oldSection%, Name,
        IniRead, tooltipName, %MacroRegistryFile%, %oldSection%, Tooltip,
        IniRead, tagName, %MacroRegistryFile%, %oldSection%, Tag,
        IniRead, scriptRelative, %MacroRegistryFile%, %oldSection%, Script,
        IniRead, builtInValue, %MacroRegistryFile%, %oldSection%, BuiltIn, 0
        IniRead, orderValue, %MacroRegistryFile%, %oldSection%, Order, 0
        IniRead, executionMode, %MacroRegistryFile%, %oldSection%, ExecutionMode,
        IniRead, detectedTrigger, %MacroRegistryFile%, %oldSection%, DetectedTrigger,
        IniRead, macroTrigger, %MacroRegistryFile%, %oldSection%, MacroTrigger,

        oldId := Trim(oldId)
        characterName := Trim(characterName)
        comboName := Trim(comboName)
        scriptRelative := Trim(scriptRelative)

        if (builtInValue != 0 || oldId = "" || characterName = "" || comboName = "" || scriptRelative = "")
            continue

        oldScript := MacroCatalog_ResolvePath(scriptRelative)
        SplitPath, oldScript, , oldPackageDir
        SplitPath, oldPackageDir, oldPackageName, characterDir

        if (SubStr(oldId, 1, 5) != "user_" && SubStr(oldPackageName, 1, 5) != "user_")
            continue

        sourcePath := oldPackageDir . "\source.ahk"
        if (!FileExist(sourcePath)) {
            failedCount += 1
            continue
        }

        newId := ""
        newPackageName := ""
        if (!MacroCatalog_SelectStableIdentity(characterName, comboName, characterDir, oldPackageDir, knownIds, newId, newPackageName)) {
            failedCount += 1
            continue
        }

        newPackageDir := characterDir . "\" . newPackageName
        movedPackage := false

        if (MacroCatalog_NormalizePackagePath(newPackageDir) != MacroCatalog_NormalizePackagePath(oldPackageDir)) {
            FileMoveDir, %oldPackageDir%, %newPackageDir%, 0
            if (ErrorLevel) {
                failedCount += 1
                continue
            }
            movedPackage := true
        } else {
            newPackageDir := oldPackageDir
        }

        newSource := newPackageDir . "\source.ahk"
        newRunner := newPackageDir . "\run.ahk"
        normalizedMode := ""
        normalizedTrigger := ""

        if (!MacroCatalog_CreateImportedRunner(newSource, newRunner, newId, normalizedMode, normalizedTrigger)) {
            if (movedPackage)
                FileMoveDir, %newPackageDir%, %oldPackageDir%, 0
            failedCount += 1
            continue
        }

        if (executionMode = "")
            executionMode := normalizedMode
        if (detectedTrigger = "")
            detectedTrigger := normalizedTrigger

        newSection := "Combo." . newId
        newRelativeScript := SubStr(newRunner, StrLen(A_ScriptDir) + 2)

        IniWrite, %newId%, %MacroRegistryFile%, %newSection%, Id
        IniWrite, %characterName%, %MacroRegistryFile%, %newSection%, Character
        IniWrite, %imageName%, %MacroRegistryFile%, %newSection%, Image
        IniWrite, %comboName%, %MacroRegistryFile%, %newSection%, Name
        IniWrite, %tooltipName%, %MacroRegistryFile%, %newSection%, Tooltip
        IniWrite, %tagName%, %MacroRegistryFile%, %newSection%, Tag
        IniWrite, %newRelativeScript%, %MacroRegistryFile%, %newSection%, Script
        IniWrite, 0, %MacroRegistryFile%, %newSection%, BuiltIn
        IniWrite, %orderValue%, %MacroRegistryFile%, %newSection%, Order
        IniWrite, %executionMode%, %MacroRegistryFile%, %newSection%, ExecutionMode
        IniWrite, %detectedTrigger%, %MacroRegistryFile%, %newSection%, DetectedTrigger
        IniWrite, %macroTrigger%, %MacroRegistryFile%, %newSection%, MacroTrigger

        if (ErrorLevel) {
            IniDelete, %MacroRegistryFile%, %newSection%
            if (movedPackage)
                FileMoveDir, %newPackageDir%, %oldPackageDir%, 0
            failedCount += 1
            continue
        }

        manifestPath := newPackageDir . "\manifest.ini"
        if (!MacroCatalog_WritePackageManifest(manifestPath, newId, characterName, imageName, comboName, tooltipName, tagName, macroTrigger)) {
            IniDelete, %MacroRegistryFile%, %newSection%
            if (movedPackage)
                FileMoveDir, %newPackageDir%, %oldPackageDir%, 0
            failedCount += 1
            continue
        }

        IniDelete, %MacroRegistryFile%, %oldSection%
        if (ErrorLevel) {
            IniDelete, %MacroRegistryFile%, %newSection%
            if (movedPackage)
                FileMoveDir, %newPackageDir%, %oldPackageDir%, 0
            oldManifestPath := oldPackageDir . "\manifest.ini"
            MacroCatalog_WritePackageManifest(oldManifestPath, oldId, characterName, imageName, comboName, tooltipName, tagName, macroTrigger)
            failedCount += 1
            continue
        }

        IniRead, savedCombo, %ConfigFile%, State, Combo,
        if (savedCombo = oldId)
            IniWrite, %newId%, %ConfigFile%, State, Combo

        IniRead, savedLastCombo, %ConfigFile%, LastCombo, %characterName%,
        if (savedLastCombo = oldId)
            IniWrite, %newId%, %ConfigFile%, LastCombo, %characterName%

        knownIds.Delete(oldId)
        knownIds[newId] := true
    }

    return (failedCount = 0)
}


MacroCatalog_RegisterOrphanImports() {
    global MacroRegistryFile, MacroRootDir

    registeredPackages := {}
    knownIds := {}
    maximumOrder := 0

    IniRead, sections, %MacroRegistryFile%
    if (sections != "ERROR") {
        Loop, Parse, sections, `n, `r
        {
            section := Trim(A_LoopField)
            if (SubStr(section, 1, 6) != "Combo.")
                continue

            IniRead, registeredId, %MacroRegistryFile%, %section%, Id,
            IniRead, registeredCharacter, %MacroRegistryFile%, %section%, Character,
            IniRead, registeredScript, %MacroRegistryFile%, %section%, Script,
            IniRead, registeredOrder, %MacroRegistryFile%, %section%, Order, 0

            registeredId := Trim(registeredId)
            registeredCharacter := Trim(registeredCharacter)
            registeredScript := Trim(registeredScript)

            if (registeredId != "")
                knownIds[registeredId] := true

            if (registeredScript != "") {
                absoluteScript := MacroCatalog_ResolvePath(registeredScript)
                SplitPath, absoluteScript, , registeredDir
                if (registeredDir != "")
                    registeredPackages[MacroCatalog_NormalizePackagePath(registeredDir)] := true
            }

            registeredOrder += 0
            if (registeredOrder > maximumOrder)
                maximumOrder := registeredOrder
        }
    }

    userRoot := MacroRootDir . "\User"
    if !InStr(FileExist(userRoot), "D")
        return 0

    recoveredCount := 0
    characterPattern := userRoot . "\*"

    Loop, Files, %characterPattern%, D
    {
        characterFolder := A_LoopFileName
        characterDir := A_LoopFileFullPath

        if (characterFolder = ".trash" || SubStr(characterFolder, 1, 1) = ".")
            continue

        packagePattern := characterDir . "\*"
        Loop, Files, %packagePattern%, D
        {
            packageDir := A_LoopFileFullPath
            packageKey := MacroCatalog_NormalizePackagePath(packageDir)

            if (registeredPackages.HasKey(packageKey))
                continue

            manifestPath := packageDir . "\manifest.ini"
            sourcePath := packageDir . "\source.ahk"

            ; Never publish a folder just because it contains executable code.
            ; Automatic recovery requires an explicit package manifest.
            if (!FileExist(manifestPath) || !FileExist(sourcePath))
                continue

            manifestMetadata := MacroCatalog_ReadPackageManifest(manifestPath)
            exportMetadata := MacroCatalog_ReadExportMetadata(sourcePath)

            characterName := Trim(manifestMetadata["character"])
            if (!MacroCatalog_IsSafeField(characterName, 50))
                continue
            if (MacroCatalog_Slug(characterName) != characterFolder)
                continue

            comboName := Trim(manifestMetadata["name"])
            if (!MacroCatalog_IsSafeField(comboName, 60))
                comboName := Trim(exportMetadata["name"])
            if (!MacroCatalog_IsSafeField(comboName, 60))
                continue

            tooltipName := Trim(manifestMetadata["tooltip"])
            if (tooltipName = "")
                tooltipName := Trim(exportMetadata["tooltip"])
            if (tooltipName != "" && !MacroCatalog_IsSafeField(tooltipName, 80))
                tooltipName := ""

            tagName := Trim(manifestMetadata["tag"])
            if (!MacroCatalog_IsAllowedTag(tagName))
                tagName := Trim(exportMetadata["tag"])
            if (!MacroCatalog_IsAllowedTag(tagName))
                tagName := ""

            macroTrigger := Trim(manifestMetadata["macrotrigger"])
            if (macroTrigger = "")
                macroTrigger := Trim(exportMetadata["macrotrigger"])
            if (macroTrigger != "" && (!IsAllowedBasicHotkey(macroTrigger) || IsApplicationHotkeyKey(macroTrigger) || MacroSpecificTrigger_KeyInUse(macroTrigger)))
                macroTrigger := ""

            imageName := Trim(manifestMetadata["image"])
            if (!MacroCatalog_IsSafeField(imageName, 80))
                imageName := characterName . ".png"

            comboId := ""
            packageName := ""
            if (!MacroCatalog_SelectStableIdentity(characterName, comboName, characterDir, packageDir, knownIds, comboId, packageName))
                continue

            targetDir := characterDir . "\" . packageName
            if (MacroCatalog_NormalizePackagePath(targetDir) != packageKey) {
                FileMoveDir, %packageDir%, %targetDir%, 0
                if (ErrorLevel)
                    continue

                packageDir := targetDir
                packageKey := MacroCatalog_NormalizePackagePath(packageDir)
                manifestPath := packageDir . "\manifest.ini"
                sourcePath := packageDir . "\source.ahk"
            }

            runnerPath := packageDir . "\run.ahk"
            executionMode := ""
            detectedTrigger := ""

            ; Recreate the runner so generated labels use the stable combo ID.
            if (!MacroCatalog_CreateImportedRunner(sourcePath, runnerPath, comboId, executionMode, detectedTrigger))
                continue

            relativeScript := SubStr(runnerPath, StrLen(A_ScriptDir) + 2)
            maximumOrder += 10
            section := "Combo." . comboId

            IniWrite, %comboId%, %MacroRegistryFile%, %section%, Id
            IniWrite, %characterName%, %MacroRegistryFile%, %section%, Character
            IniWrite, %imageName%, %MacroRegistryFile%, %section%, Image
            IniWrite, %comboName%, %MacroRegistryFile%, %section%, Name
            IniWrite, %tooltipName%, %MacroRegistryFile%, %section%, Tooltip
            IniWrite, %tagName%, %MacroRegistryFile%, %section%, Tag
            IniWrite, %relativeScript%, %MacroRegistryFile%, %section%, Script
            IniWrite, 0, %MacroRegistryFile%, %section%, BuiltIn
            IniWrite, %maximumOrder%, %MacroRegistryFile%, %section%, Order
            IniWrite, %executionMode%, %MacroRegistryFile%, %section%, ExecutionMode
            IniWrite, %detectedTrigger%, %MacroRegistryFile%, %section%, DetectedTrigger
            IniWrite, %macroTrigger%, %MacroRegistryFile%, %section%, MacroTrigger

            if (ErrorLevel) {
                IniDelete, %MacroRegistryFile%, %section%
                continue
            }

            if (!MacroCatalog_WritePackageManifest(manifestPath, comboId, characterName, imageName, comboName, tooltipName, tagName, macroTrigger)) {
                IniDelete, %MacroRegistryFile%, %section%
                continue
            }

            knownIds[comboId] := true
            registeredPackages[packageKey] := true
            recoveredCount += 1
        }
    }

    return recoveredCount
}

MacroCatalog_ApplyMigrations() {
    global ConfigFile, CurrentCatalogSchemaVersion

    IniRead, savedSchema, %ConfigFile%, System, CatalogSchemaVersion, 0
    if (savedSchema = "ERROR" || savedSchema = "")
        savedSchema := 0
    savedSchema += 0

    if (savedSchema < 1) {
        MacroCatalog_MigrateLegacyBuiltIns()
        if (MacroCatalog_HasLegacyBuiltIns())
            return false

        savedSchema := 1
        IniWrite, %savedSchema%, %ConfigFile%, System, CatalogSchemaVersion
    }

    if (savedSchema < CurrentCatalogSchemaVersion) {
        MacroCatalog_UpgradeImportedRunners()
        if (MacroCatalog_HasOutdatedGeneratedRunners())
            return false

        savedSchema := CurrentCatalogSchemaVersion
        IniWrite, %savedSchema%, %ConfigFile%, System, CatalogSchemaVersion
    }

    return true
}

MacroCatalog_HasLegacyBuiltIns() {
    global MacroRegistryFile

    IniRead, sections, %MacroRegistryFile%
    if (sections = "ERROR")
        return false

    Loop, Parse, sections, `n, `r
    {
        section := Trim(A_LoopField)
        if (SubStr(section, 1, 6) != "Combo.")
            continue

        IniRead, builtInValue, %MacroRegistryFile%, %section%, BuiltIn, 0
        if (builtInValue = 1)
            return true
    }

    return false
}

MacroCatalog_HasOutdatedGeneratedRunners() {
    global MacroRegistryFile

    IniRead, sections, %MacroRegistryFile%
    if (sections = "ERROR")
        return false

    Loop, Parse, sections, `n, `r
    {
        section := Trim(A_LoopField)
        if (SubStr(section, 1, 6) != "Combo.")
            continue

        IniRead, scriptRelative, %MacroRegistryFile%, %section%, Script,
        scriptRelative := Trim(scriptRelative)
        if (scriptRelative = "")
            continue

        runnerPath := MacroCatalog_ResolvePath(scriptRelative)
        SplitPath, runnerPath, runnerName
        StringLower, runnerNameLower, runnerName
        if (runnerNameLower != "run.ahk" || !FileExist(runnerPath))
            continue

        FileRead, runnerText, %runnerPath%
        if (ErrorLevel)
            continue

        if InStr(runnerText, "Macro Manager generated runner v5")
            continue

        if InStr(runnerText, "Macro Manager generated runner v4")
            return true
        if InStr(runnerText, "Macro Manager generated runner v1")
            return true
        if InStr(runnerText, "Macro Manager generated runner v2")
            return true
        if InStr(runnerText, "Macro Manager generated runner v3")
            return true
        if InStr(runnerText, "#Include %A_ScriptDir%\source.ahk")
            return true
    }

    return false
}

MacroCatalog_BuildStandaloneSource(sourcePath, visited := "") {
    if (!FileExist(sourcePath))
        return ""

    if (!IsObject(visited))
        visited := {}

    sourceKey := sourcePath
    StringLower, sourceKey, sourceKey
    if (visited.HasKey(sourceKey))
        return "; Skipped recursive include: " . sourcePath . "`r`n"
    visited[sourceKey] := true

    SplitPath, sourcePath, sourceName, sourceDir
    FileRead, sourceText, %sourcePath%
    if (ErrorLevel)
        return ""

    output := ""
    Loop, Parse, sourceText, `n, `r
    {
        line := A_LoopField

        if RegExMatch(line
            , "i)^\s*#Include(?:Again)?\s+(?:\*i\s+)?%A_ScriptDir%\\(.+?\.ahk)\s*$"
            , includeMatch) {
            includeRelative := includeMatch1
            includePath := sourceDir . "\" . includeRelative

            if FileExist(includePath) {
                includeText := MacroCatalog_BuildStandaloneSource(includePath, visited)
                if (includeText != "") {
                    output .= "`r`n; ===== BEGIN INLINED: "
                        . includeRelative . " =====`r`n"
                    output .= includeText
                    if (SubStr(output, 0) != "`n")
                        output .= "`r`n"
                    output .= "; ===== END INLINED: "
                        . includeRelative . " =====`r`n`r`n"
                    continue
                }
            }
        }

        output .= line . "`r`n"
    }

    return output
}

MacroCatalog_StripManagedExportHeaders(sourceText) {
    ; Import stores the selected file intact as source. Without removing an
    ; earlier Macro Manager export header, every export would accumulate stale
    ; Name/Description/Tag lines below the new header.
    Loop, 20
    {
        if !RegExMatch(sourceText
            , "is)^\x{FEFF}?[ \t\r\n]*;[ \t]*Macro Manager export[ \t]*\R(?:[ \t]*;[^\r\n]*\R|[ \t]*\R)*?[ \t]*;[ \t]*Exported:[^\r\n]*(?:\R|$)(?:[ \t]*\R)*"
            , managedHeader)
            break

        sourceText := SubStr(sourceText, StrLen(managedHeader) + 1)
    }

    return sourceText
}

MacroCatalog_MigrateLegacyBuiltIns() {
    global MacroRegistryFile, MacroRootDir

    IniRead, sections, %MacroRegistryFile%
    if (sections = "ERROR")
        return 0

    converted := 0
    failed := 0

    Loop, Parse, sections, `n, `r
    {
        section := Trim(A_LoopField)
        if (SubStr(section, 1, 6) != "Combo.")
            continue

        IniRead, builtInValue, %MacroRegistryFile%, %section%, BuiltIn, 0
        if (builtInValue != 1)
            continue

        IniRead, comboId, %MacroRegistryFile%, %section%, Id,
        IniRead, characterName, %MacroRegistryFile%, %section%, Character,
        IniRead, scriptRelative, %MacroRegistryFile%, %section%, Script,

        comboId := Trim(comboId)
        characterName := Trim(characterName)
        scriptRelative := Trim(scriptRelative)
        sourcePath := MacroCatalog_ResolvePath(scriptRelative)

        if (comboId = "" || characterName = "" || !FileExist(sourcePath)) {
            failed += 1
            continue
        }

        relativeDir := "Macros\User\" . MacroCatalog_Slug(characterName)
            . "\" . MacroCatalog_Slug(comboId)
        absoluteDir := A_ScriptDir . "\" . relativeDir
        targetSource := absoluteDir . "\source.ahk"

        standaloneSource := MacroCatalog_BuildStandaloneSource(sourcePath)
        if (standaloneSource = "") {
            failed += 1
            continue
        }

        FileCreateDir, %absoluteDir%
        if (ErrorLevel) {
            failed += 1
            continue
        }

        tempSource := targetSource . ".tmp." . A_TickCount
        FileDelete, %tempSource%
        FileAppend, %standaloneSource%, %tempSource%, UTF-8-RAW
        if (ErrorLevel) {
            FileDelete, %tempSource%
            failed += 1
            continue
        }

        FileMove, %tempSource%, %targetSource%, 1
        if (ErrorLevel) {
            FileDelete, %tempSource%
            failed += 1
            continue
        }

        relativeSource := relativeDir . "\source.ahk"
        IniWrite, %relativeSource%, %MacroRegistryFile%, %section%, Script
        IniWrite, 0, %MacroRegistryFile%, %section%, BuiltIn

        if (ErrorLevel) {
            failed += 1
            continue
        }

        converted += 1
    }

    return converted
}

MacroCatalog_Export(comboId) {
    global MacroRunning

    if (MacroRunning) {
        WebUI_SendError("Release the trigger before exporting a macro.")
        return false
    }

    comboId := Trim(comboId)
    combo := MacroCatalog_GetCombo(comboId)
    if (!IsObject(combo)) {
        WebUI_SendError("The selected macro no longer exists.")
        return false
    }

    runPath := MacroCatalog_ResolvePath(combo.script)
    SplitPath, runPath, runName, packageDir
    sourcePath := packageDir . "\source.ahk"
    if (!FileExist(sourcePath))
        sourcePath := runPath

    standaloneSource := MacroCatalog_BuildStandaloneSource(sourcePath)
    if (standaloneSource = "") {
        WebUI_SendError("Unable to read the selected macro source.")
        return false
    }
    standaloneSource := MacroCatalog_StripManagedExportHeaders(standaloneSource)
    if (Trim(standaloneSource, " `t`r`n") = "") {
        WebUI_SendError("The selected macro source is empty after removing old export metadata.")
        return false
    }

    defaultName := MacroCatalog_Slug(combo.character . " - " . combo.name) . ".ahk"
    defaultPath := A_Desktop . "\" . defaultName
    FileSelectFile, exportPath, S16, %defaultPath%, Export AutoHotkey macro, AutoHotkey scripts (*.ahk)
    if (ErrorLevel || exportPath = "")
        return false

    SplitPath, exportPath,,, exportExtension
    StringLower, exportExtension, exportExtension
    if (exportExtension != "ahk")
        exportPath .= ".ahk"

    header := "; Macro Manager export`r`n"
        . "; UMM Metadata Version: 2`r`n"
        . "; Character: " . combo.character . "`r`n"
        . "; Macro: " . combo.name . "`r`n"
        . "; Description: " . combo.tooltip . "`r`n"
        . "; Tooltip: " . combo.tooltip . "`r`n"
        . "; Tags: " . combo.tag . "`r`n"
        . "; Tag: " . combo.tag . "`r`n"
        . "; Execution mode: " . combo.executionMode . "`r`n"
        . "; Detected trigger: " . combo.detectedTrigger . "`r`n"
        . "; Macro trigger: " . combo.macroTrigger . "`r`n"
        . "; Exported: " . A_NowUTC . " UTC`r`n`r`n"

    tempPath := exportPath . ".tmp." . A_TickCount
    FileDelete, %tempPath%
    exportText := header . standaloneSource
    FileAppend, %exportText%, %tempPath%, UTF-8-RAW
    if (ErrorLevel) {
        FileDelete, %tempPath%
        WebUI_SendError("Unable to create the exported AHK file.")
        return false
    }

    FileMove, %tempPath%, %exportPath%, 1
    if (ErrorLevel) {
        FileDelete, %tempPath%
        WebUI_SendError("Unable to save the exported AHK file.")
        return false
    }

    WebUI_SendNotice("Exported " . combo.name . ".")
    return true
}

MacroCatalog_ParseHotkeyLine(line, ByRef triggerName, ByRef inlineBody) {
    triggerName := ""
    inlineBody := ""

    trimmedLine := Trim(line)
    if (trimmedLine = "" || SubStr(trimmedLine, 1, 1) = ";")
        return false

    ; Hotstrings begin with ":" and are not selected as the macro entry point.
    if (SubStr(trimmedLine, 1, 1) = ":")
        return false

    ; Covers common AHK v1 keyboard/mouse/joystick hotkeys, modifiers,
    ; wildcard/pass-through prefixes, and custom combinations such as a & b.
    if !RegExMatch(line, "^\s*([~*$<>#!+^&A-Za-z0-9_ \t]+?)::(.*)$", hotkeyMatch)
        return false

    candidate := Trim(hotkeyMatch1)
    if (candidate = "" || InStr(candidate, ":"))
        return false

    triggerName := candidate
    inlineBody := hotkeyMatch2
    return true
}

MacroCatalog_CanonicalHotkey(triggerName) {
    canonical := Trim(triggerName)
    canonical := RegExReplace(canonical, "i)\s+Up$")
    canonical := RegExReplace(canonical, "^[~*$]+")
    canonical := RegExReplace(canonical, "\s+", " ")
    StringLower, canonical, canonical
    return canonical
}

MacroCatalog_SplitSourceLines(sourceText) {
    lines := []
    Loop, Parse, sourceText, `n, `r
        lines.Push(A_LoopField)
    return lines
}

MacroCatalog_FindPrimaryHotkey(lines, ByRef hotkeyIndex, ByRef triggerName, ByRef inlineBody) {

    hotkeyIndex := 0
    triggerName := ""
    inlineBody := ""

    fallbackIndex := 0
    fallbackTrigger := ""
    fallbackBody := ""

    for lineIndex, line in lines {
        parsedTrigger := ""
        parsedBody := ""
        if (!MacroCatalog_ParseHotkeyLine(line, parsedTrigger, parsedBody))
            continue

        if (!fallbackIndex) {
            fallbackIndex := lineIndex
            fallbackTrigger := parsedTrigger
            fallbackBody := parsedBody
        }

        ; Prefer a key-down hotkey. An Up-only hotkey is used only when no
        ; normal hotkey exists in the file.
        if !RegExMatch(parsedTrigger, "i)\s+Up$") {
            hotkeyIndex := lineIndex
            triggerName := parsedTrigger
            inlineBody := parsedBody
            return true
        }
    }

    if (fallbackIndex) {
        hotkeyIndex := fallbackIndex
        triggerName := fallbackTrigger
        inlineBody := fallbackBody
        return true
    }

    return false
}

MacroCatalog_BraceDelta(line) {
    ; This lightweight depth tracker is used only to avoid treating a return
    ; inside a normal function as the end of the auto-execute section.
    codeLine := line
    commentAt := InStr(codeLine, ";")
    if (commentAt)
        codeLine := SubStr(codeLine, 1, commentAt - 1)

    openCount := StrLen(codeLine) - StrLen(StrReplace(codeLine, "{", ""))
    closeCount := StrLen(codeLine) - StrLen(StrReplace(codeLine, "}", ""))
    return openCount - closeCount
}

MacroCatalog_FindAutoExecuteReturn(lines, hotkeyIndex) {
    depth := 0

    for lineIndex, line in lines {
        if (lineIndex >= hotkeyIndex)
            break

        trimmedLine := Trim(line)
        if (depth = 0 && RegExMatch(trimmedLine, "i)^return(?:\s*;.*)?$"))
            return lineIndex

        depth += MacroCatalog_BraceDelta(line)
        if (depth < 0)
            depth := 0
    }

    return 0
}

MacroCatalog_WriteAtomicText(targetPath, text) {
    static writeSequence := 0
    writeSequence += 1
    tempPath := targetPath . ".tmp." . DllCall("GetCurrentProcessId", "UInt")
        . "." . A_TickCount . "." . writeSequence

    ; Dropped imports run inside try. FileDelete on a new, missing temporary
    ; path throws there instead of merely setting ErrorLevel. Guard cleanup,
    ; and catch I/O failures locally so callers still receive a boolean.
    if (!MacroCatalog_DeleteTemporaryFile(tempPath))
        return false

    try {
        FileAppend, %text%, %tempPath%, UTF-8-RAW
        writeFailed := ErrorLevel
    } catch e {
        writeFailed := true
    }
    if (writeFailed) {
        MacroCatalog_DeleteTemporaryFile(tempPath)
        return false
    }

    ; WebView2 metadata saves and security scanners can briefly hold the INI
    ; file on Windows. Retry the same atomic replacement instead of reporting
    ; a permanent reorder failure for a transient sharing violation.
    Loop, 5
    {
        try {
            FileMove, %tempPath%, %targetPath%, 1
            moveFailed := ErrorLevel
        } catch e {
            moveFailed := true
        }
        if (!moveFailed)
            return true
        Sleep, 40
    }

    MacroCatalog_DeleteTemporaryFile(tempPath)
    return false
}

MacroCatalog_DeleteTemporaryFile(tempPath) {
    if (!FileExist(tempPath))
        return true
    try {
        FileDelete, %tempPath%
        return !ErrorLevel
    } catch e {
        return false
    }
}

MacroCatalog_RewriteImportedStateCalls(line, shimName) {
    if (!InStr(line, "GetKeyState"))
        return line

    ; Preserve comments. Rewrite function-style GetKeyState(...) calls only.
    commentAt := InStr(line, ";")
    if (commentAt) {
        codePart := SubStr(line, 1, commentAt - 1)
        commentPart := SubStr(line, commentAt)
    } else {
        codePart := line
        commentPart := ""
    }

    codePart := RegExReplace(codePart, "i)\bGetKeyState\s*\(", shimName . "(")
    return codePart . commentPart
}

MacroCatalog_CreateImportedRunner(sourcePath, runnerPath, comboId, ByRef executionMode, ByRef detectedTrigger) {

    executionMode := ""
    detectedTrigger := ""

    FileRead, sourceText, %sourcePath%
    if (ErrorLevel)
        return false

    ; The host uses AutoHotkey v1. A v2 script cannot be safely rewritten or
    ; executed by the same interpreter.
    if RegExMatch(sourceText, "im)^\s*#Requires\s+AutoHotkey\s+v2") {
        executionMode := "UnsupportedV2"
        return false
    }

    lines := MacroCatalog_SplitSourceLines(sourceText)
    hotkeyIndex := 0
    hotkeyName := ""
    hotkeyBody := ""

    if (MacroCatalog_FindPrimaryHotkey(lines, hotkeyIndex, hotkeyName, hotkeyBody)) {

        executionMode := "AutoTrigger"
        detectedTrigger := hotkeyName

        suffix := MacroCatalog_Slug(comboId)
        entryLabel := "__MM_ImportedEntry_" . suffix
        entryUpLabel := "__MM_ImportedEntryUp_" . suffix
        invokeLabel := "__MM_InvokeImported_" . suffix
        stateShimName := "__MM_GetKeyState_" . suffix
        canonicalShimName := "__MM_CanonicalKey_" . suffix
        triggerStateVar := "__MM_OriginalTrigger_" . suffix
        canonicalTrigger := MacroCatalog_CanonicalHotkey(hotkeyName)
        autoReturnIndex := MacroCatalog_FindAutoExecuteReturn(lines, hotkeyIndex)

        output := "; Macro Manager generated runner v5`r`n"
            . "; Original trigger detected automatically: "
            . hotkeyName . "`r`n"
            . "#NoEnv`r`n"
            . "#NoTrayIcon`r`n"
            . "#SingleInstance Force`r`n"
            . "#Persistent`r`n"
            . "#MaxThreadsPerHotkey 1`r`n"
            . "#MaxThreadsBuffer Off`r`n"
            . "SendMode Input`r`n"
            . "SetBatchLines, -1`r`n"
            . "SetMouseDelay, -1`r`n"
            . "SetKeyDelay, -1, -1`r`n"
            . "SetWinDelay, -1`r`n"
            . "SetControlDelay, -1`r`n"
            . "SetDefaultMouseSpeed, 0`r`n"
            . "ListLines, Off`r`n"
            . "Process, Priority,, High`r`n"
            . "SetWorkingDir, %A_ScriptDir%`r`n"
            . triggerStateVar . " := " . Chr(34) . canonicalTrigger
            . Chr(34) . "`r`n`r`n"

        for lineIndex, line in lines {
            ; A common AHK layout has an explicit top-level return before the
            ; first hotkey. Schedule the automatic invocation immediately
            ; before that return so initialization completes first.
            if (autoReturnIndex && lineIndex = autoReturnIndex)
                output .= "SetTimer, " . invokeLabel . ", -1`r`n"

            parsedTrigger := ""
            parsedBody := ""
            isHotkeyLine := MacroCatalog_ParseHotkeyLine(line, parsedTrigger, parsedBody)

            if (lineIndex = hotkeyIndex) {
                ; When there is no explicit auto-execute return, insert one at
                ; the location where the original hotkey previously ended the
                ; auto-execute section.
                if (!autoReturnIndex) {
                    output .= "SetTimer, " . invokeLabel . ", -1`r`n"
                    output .= "return`r`n`r`n"
                }

                output .= entryLabel . ":`r`n"
                if (Trim(hotkeyBody) != "") {
                    rewrittenHotkeyBody := MacroCatalog_RewriteImportedStateCalls(hotkeyBody, stateShimName)
                    output .= rewrittenHotkeyBody . "`r`n"
                    output .= "return`r`n"
                }
                continue
            }

            ; Neutralize a paired "key Up" declaration for the same original
            ; trigger. Trigger release is controlled by the parent engine,
            ; which terminates the child and calls ReleaseAll().
            if (isHotkeyLine && RegExMatch(parsedTrigger, "i)\s+Up$") && MacroCatalog_CanonicalHotkey(parsedTrigger) = canonicalTrigger) {
                output .= entryUpLabel . ":`r`n"
                if (Trim(parsedBody) != "") {
                    rewrittenUpBody := MacroCatalog_RewriteImportedStateCalls(parsedBody, stateShimName)
                    output .= rewrittenUpBody . "`r`n"
                    output .= "return`r`n"
                }
                continue
            }

            rewrittenLine := MacroCatalog_RewriteImportedStateCalls(line, stateShimName)
            output .= rewrittenLine . "`r`n"
        }

        ; The parent owns Trigger state and terminates this child on release.
        ; Report the original script Trigger as held while this child is alive.
        output .= "`r`n" . canonicalShimName . "(keyName) {`r`n"
            . "    keyName := Trim(keyName)`r`n"
            . "    keyName := RegExReplace(keyName, " . Chr(34) . "i)\s+Up$" . Chr(34) . ")`r`n"
            . "    keyName := RegExReplace(keyName, " . Chr(34) . "^[~*$]+" . Chr(34) . ")`r`n"
            . "    keyName := RegExReplace(keyName, " . Chr(34) . "\s+" . Chr(34) . ", " . Chr(34) . " " . Chr(34) . ")`r`n"
            . "    StringLower, keyName, keyName`r`n"
            . "    return keyName`r`n"
            . "}`r`n`r`n"
            . stateShimName . "(keyName, mode := " . Chr(34) . Chr(34) . ") {`r`n"
            . "    global " . triggerStateVar . "`r`n"
            . "    canonicalKey := " . canonicalShimName . "(keyName)`r`n"
            . "    if (canonicalKey = " . triggerStateVar
            . " && (mode = " . Chr(34) . Chr(34)
            . " || mode = " . Chr(34) . "P" . Chr(34) . "))`r`n"
            . "        return true`r`n"
            . "    return GetKeyState(keyName, mode)`r`n"
            . "}`r`n`r`n"
            . invokeLabel . ":`r`n"
            . "Gosub, " . entryLabel . "`r`n"
            . "return`r`n"

        return MacroCatalog_WriteAtomicText(runnerPath, output)
    }

    if RegExMatch(sourceText, "im)^\s*RunMacro\s*\(") {
        executionMode := "RunMacro"
        output := "; Macro Manager generated runner v5`r`n"
            . "#NoEnv`r`n#NoTrayIcon`r`n#SingleInstance Force`r`n"
            . "#MaxThreadsPerHotkey 1`r`n#MaxThreadsBuffer Off`r`n"
            . "SendMode Input`r`n"
            . "SetBatchLines, -1`r`n"
            . "SetMouseDelay, -1`r`nSetKeyDelay, -1, -1`r`n"
            . "SetWinDelay, -1`r`nSetControlDelay, -1`r`n"
            . "SetDefaultMouseSpeed, 0`r`nListLines, Off`r`n"
            . "Process, Priority,, High`r`n"
            . "SetWorkingDir, %A_ScriptDir%`r`n"
            . "#Include %A_ScriptDir%\source.ahk`r`n"
            . "if IsFunc(" . Chr(34) . "RunMacro" . Chr(34) . ")`r`n"
            . "    Func(" . Chr(34) . "RunMacro" . Chr(34) . ").Call()`r`n"
            . "ExitApp`r`n"
        return MacroCatalog_WriteAtomicText(runnerPath, output)
    }

    ; No explicit hotkey and no RunMacro(): execute the source's original
    ; auto-execute section as-is when Macro Manager's trigger starts it.
    executionMode := "AutoExecute"
    output := "; Macro Manager generated runner v5`r`n"
        . "#NoEnv`r`n#NoTrayIcon`r`n#SingleInstance Force`r`n"
        . "#MaxThreadsPerHotkey 1`r`n#MaxThreadsBuffer Off`r`n"
        . "SendMode Input`r`n"
        . "SetBatchLines, -1`r`n"
        . "SetMouseDelay, -1`r`nSetKeyDelay, -1, -1`r`n"
        . "SetWinDelay, -1`r`nSetControlDelay, -1`r`n"
        . "SetDefaultMouseSpeed, 0`r`nListLines, Off`r`n"
        . "Process, Priority,, High`r`n"
        . "SetWorkingDir, %A_ScriptDir%`r`n"
        . "#Include %A_ScriptDir%\source.ahk`r`n"
    return MacroCatalog_WriteAtomicText(runnerPath, output)
}

MacroCatalog_UpgradeImportedRunners() {
    global MacroRegistryFile

    IniRead, sections, %MacroRegistryFile%
    if (sections = "ERROR")
        return 0

    upgraded := 0

    Loop, Parse, sections, `n, `r
    {
        section := Trim(A_LoopField)
        if (SubStr(section, 1, 6) != "Combo.")
            continue

        IniRead, comboId, %MacroRegistryFile%, %section%, Id,
        IniRead, scriptRelative, %MacroRegistryFile%, %section%, Script,
        comboId := Trim(comboId)
        scriptRelative := Trim(scriptRelative)

        if (comboId = "" || scriptRelative = "")
            continue

        runnerPath := MacroCatalog_ResolvePath(scriptRelative)
        SplitPath, runnerPath, runnerName, packageDir
        StringLower, runnerNameLower, runnerName

        if (runnerNameLower != "run.ahk")
            continue

        sourcePath := packageDir . "\source.ahk"
        if (!FileExist(sourcePath) || !FileExist(runnerPath))
            continue

        FileRead, runnerText, %runnerPath%
        if (ErrorLevel)
            continue

        ; Keep current runners unchanged. Rebuild generated v4 runners so
        ; they receive the maximum-speed performance header.
        if InStr(runnerText, "Macro Manager generated runner v5")
            continue

        ; Upgrade old include wrappers and generated AutoTrigger runners.
        ; Custom user-authored run.ahk files remain untouched.
        isGeneratedWrapper := InStr(runnerText, "#Include %A_ScriptDir%\source.ahk") || InStr(runnerText, "Macro Manager generated runner v3") || InStr(runnerText, "Macro Manager generated runner v4")
        if (!isGeneratedWrapper)
            continue

        executionMode := ""
        detectedTrigger := ""
        if (!MacroCatalog_CreateImportedRunner(sourcePath, runnerPath, comboId, executionMode, detectedTrigger))
            continue

        IniWrite, %executionMode%, %MacroRegistryFile%, %section%, ExecutionMode
        IniWrite, %detectedTrigger%, %MacroRegistryFile%, %section%, DetectedTrigger
        upgraded += 1
    }

    return upgraded
}

MacroCatalog_LoadCharacterLibrary() {
    global AssetsDir, CharacterLibrary, CharacterLibraryOrder

    CharacterLibrary := {}
    CharacterLibraryOrder := []
    libraryPath := AssetsDir . "\characters.txt"
    if (!FileExist(libraryPath))
        return false

    Loop, Read, %libraryPath%
    {
        line := Trim(A_LoopReadLine)
        if (line = "" || SubStr(line, 1, 1) = "#")
            continue

        fields := StrSplit(line, "|")
        if (fields.Length() < 2)
            continue

        characterName := Trim(fields[1])
        imageName := Trim(fields[2])
        iconName := fields.Length() >= 3 ? Trim(fields[3]) : ""
        if (!MacroCatalog_IsSafeField(characterName, 50)
            || !MacroCatalog_IsSafeField(imageName, 80)
            || InStr(imageName, "\") || InStr(imageName, "/") || InStr(imageName, ".."))
            continue
        if (iconName != "" && (!MacroCatalog_IsSafeField(iconName, 80)
            || InStr(iconName, "\") || InStr(iconName, "/") || InStr(iconName, "..")))
            continue
        if (!FileExist(AssetsDir . "\portraits\" . imageName))
            continue
        ; A configured icon may be supplied later; missing icons use the default.
        if (CharacterLibrary.HasKey(characterName))
            continue

        CharacterLibrary[characterName] := {name: characterName, image: imageName, icon: iconName}
        CharacterLibraryOrder.Push(characterName)
    }

    return CharacterLibraryOrder.Length() > 0
}

MacroCatalog_Load() {
    global MacroRegistryFile, MacroCatalog, MacroById, CharacterCatalog, CharacterOrder
    global CharacterLibrary, CharacterLibraryOrder
    global TriggerKey, RecorderHotkey

    MacroCatalog := []
    MacroById := {}
    CharacterCatalog := {}
    CharacterOrder := []

    if (!MacroCatalog_LoadCharacterLibrary())
        return false

    IniRead, sections, %MacroRegistryFile%
    if (sections = "ERROR")
        return false

    ; Assets\characters.txt is the developer-owned source of truth. Every
    ; valid entry is visible automatically, including a newly added character
    ; that does not have any combos yet. Runtime users cannot hide or add
    ; characters through the interface.
    for libraryIndex, characterName in CharacterLibraryOrder {
        libraryCharacter := CharacterLibrary[characterName]
        CharacterCatalog[characterName] := {name: characterName, image: libraryCharacter.image, combos: []}
        CharacterOrder.Push(characterName)
    }

    Loop, Parse, sections, `n, `r
    {
        section := Trim(A_LoopField)
        if (SubStr(section, 1, 10) = "Character.")
            continue
        if (SubStr(section, 1, 6) != "Combo.")
            continue

        IniRead, comboId, %MacroRegistryFile%, %section%, Id,
        IniRead, characterName, %MacroRegistryFile%, %section%, Character,
        IniRead, imageName, %MacroRegistryFile%, %section%, Image,
        IniRead, comboName, %MacroRegistryFile%, %section%, Name,
        IniRead, tooltipName, %MacroRegistryFile%, %section%, Tooltip,
        IniRead, tagName, %MacroRegistryFile%, %section%, Tag,
        IniRead, scriptPath, %MacroRegistryFile%, %section%, Script,
        IniRead, builtInValue, %MacroRegistryFile%, %section%, BuiltIn, 0
        IniRead, orderValue, %MacroRegistryFile%, %section%, Order, 9999
        IniRead, executionMode, %MacroRegistryFile%, %section%, ExecutionMode,
        IniRead, detectedTrigger, %MacroRegistryFile%, %section%, DetectedTrigger,
        IniRead, macroTrigger, %MacroRegistryFile%, %section%, MacroTrigger,

        comboId := Trim(comboId)
        characterName := Trim(characterName)
        comboName := Trim(comboName)
        scriptPath := Trim(scriptPath)
        macroTrigger := Trim(macroTrigger)
        if (!CharacterCatalog.HasKey(characterName))
            continue
        if (macroTrigger != "" && !IsAllowedBasicHotkey(macroTrigger))
            macroTrigger := ""
        if (comboId = "" || characterName = "" || comboName = "" || scriptPath = "")
            continue
        if (MacroById.HasKey(comboId))
            continue

        absoluteScript := MacroCatalog_ResolvePath(scriptPath)
        if (!FileExist(absoluteScript))
            continue

        ; Repair metadata lost by older project-folder recovery. Registry values
        ; remain authoritative; only an empty Tag inherits portable metadata.
        tagName := MacroCatalog_NormalizeTag(tagName)
        if (tagName = "__INVALID_TAG__")
            tagName := ""

        if (tagName = "") {
            SplitPath, absoluteScript, , packageDir
            manifestMetadata := MacroCatalog_ReadPackageManifest(packageDir . "\manifest.ini")
            manifestHasTag := manifestMetadata.HasKey("tag")
            portableTag := manifestHasTag
                ? MacroCatalog_NormalizeTag(manifestMetadata["tag"])
                : "__INVALID_TAG__"

            ; A present but empty manifest Tag is an explicit "None" choice.
            ; Fall back to export headers only for old/invalid manifests that
            ; did not record an authoritative tag value.
            if (!manifestHasTag || portableTag = "__INVALID_TAG__") {
                sourcePath := packageDir . "\source.ahk"
                exportMetadata := MacroCatalog_ReadExportMetadata(sourcePath)
                portableTag := MacroCatalog_NormalizeTag(exportMetadata["tag"])
            }

            if (portableTag != "" && portableTag != "__INVALID_TAG__") {
                tagName := portableTag
                IniWrite, %tagName%, %MacroRegistryFile%, %section%, Tag
            }
        }

        imageName := CharacterCatalog[characterName].image

        combo := {id: comboId
            , character: characterName
            , image: imageName
            , name: comboName
            , tooltip: tooltipName
            , tag: tagName
            , script: scriptPath
            , builtIn: (builtInValue = 1)
            , order: orderValue + 0
            , executionMode: executionMode
            , detectedTrigger: detectedTrigger
            , macroTrigger: macroTrigger}

        MacroCatalog.Push(combo)
        MacroById[comboId] := combo

        CharacterCatalog[characterName].combos.Push(combo)
    }

    MacroCatalog_SortCombosByOrder()
    if (TriggerKey != "" && RecorderHotkey != "")
        RefreshMacroSpecificHotkeys()
    return CharacterOrder.Length() > 0
}

MacroCatalog_SortCombosByOrder() {
    global CharacterCatalog, CharacterOrder

    for characterIndex, characterName in CharacterOrder {
        if (!CharacterCatalog.HasKey(characterName))
            continue

        combos := CharacterCatalog[characterName].combos
        comboCount := combos.Length()
        if (comboCount < 2)
            continue

        comboIndex := 2
        while (comboIndex <= comboCount) {
            currentCombo := combos[comboIndex]
            previousIndex := comboIndex - 1

            while (previousIndex >= 1) {
                previousCombo := combos[previousIndex]
                if (previousCombo.order <= currentCombo.order)
                    break

                combos[previousIndex + 1] := previousCombo
                previousIndex -= 1
            }

            combos[previousIndex + 1] := currentCombo
            comboIndex += 1
        }
    }
}

MacroCatalog_ResolvePath(relativeOrAbsolute) {
    if RegExMatch(relativeOrAbsolute, "i)^[A-Z]:\\|^\\\\")
        return relativeOrAbsolute
    return A_ScriptDir . "\" . relativeOrAbsolute
}

MacroCatalog_GetCombo(comboId) {
    global MacroById
    if (MacroById.HasKey(comboId))
        return MacroById[comboId]
    return ""
}

MacroCatalog_CharacterExists(characterName) {
    global CharacterCatalog
    return CharacterCatalog.HasKey(characterName)
}

MacroCatalog_IsSafeField(value, maximumLength := 80) {
    value := Trim(value)
    if (value = "" || StrLen(value) > maximumLength)
        return false
    if RegExMatch(value, "[\r\n\t=|]")
        return false
    return true
}

MacroCatalog_IsAllowedTag(tagName) {
    return MacroCatalog_NormalizeTag(tagName) != "__INVALID_TAG__"
}

MacroCatalog_NormalizeTag(tagName) {
    normalized := Trim(tagName)
    if (normalized = "")
        return ""

    if (!WebUI_IsSafeProtocolValue(normalized, 128) || RegExMatch(normalized, "[\x7F-\x9F=|]"))
        return "__INVALID_TAG__"

    normalized := StrReplace(normalized, ";", "`n")
    normalized := StrReplace(normalized, ",", "`n")
    tags := []
    seen := {}
    hasTestingTag := false

    Loop, Parse, normalized, `n, `r
    {
        token := Trim(A_LoopField, " `t")
        if (token = "")
            continue

        token := RegExReplace(token, "\s+", " ")
        StringLower, identity, token

        if (identity = "testing") {
            hasTestingTag := true
            continue
        }

        if RegExMatch(token, "i)^\d+ FPS$")
            token := SubStr(token, 1, StrLen(token) - 3) . "FPS"
        if (!seen.HasKey(identity)) {
            seen[identity] := true
            tags.Push(token)
        }
    }

    result := ""
    for index, tag in tags
        result .= (result = "" ? "" : ", ") . tag
    if (hasTestingTag)
        result .= (result = "" ? "" : ", ") . "TESTING"
    if (StrLen(result) > 128)
        return "__INVALID_TAG__"
    return result
}

MacroCatalog_ComboIdentityExists(characterName, comboName, tooltipName, tagName, excludedComboId := "") {
    existingCombo := MacroCatalog_FindComboByIdentity(characterName, comboName, tooltipName, tagName, excludedComboId)
    return IsObject(existingCombo)
}

MacroCatalog_SanitizeDisplayField(value, maximumLength) {
    value := RegExReplace(value, "[\r\n\t=|]+", " ")
    value := RegExReplace(Trim(value), "\s+", " ")
    return SubStr(value, 1, maximumLength)
}

MacroCatalog_InferNameFromFile(sourcePath) {
    SplitPath, sourcePath, , , , sourceName
    sourceName := RegExReplace(sourceName, "[_-]+", " ")
    sourceName := MacroCatalog_SanitizeDisplayField(sourceName, 60)
    return sourceName != "" ? sourceName : "Imported macro"
}

MacroCatalog_FindComboByIdentity(characterName, comboName, tooltipName, tagName, excludedComboId := "") {
    global CharacterCatalog

    if (!CharacterCatalog.HasKey(characterName))
        return ""

    normalizedName := Trim(comboName)
    normalizedTooltip := Trim(tooltipName)
    normalizedTag := MacroCatalog_NormalizeTag(tagName)
    StringLower, normalizedName, normalizedName
    for comboIndex, combo in CharacterCatalog[characterName].combos {
        if (combo.id = excludedComboId)
            continue
        existingName := Trim(combo.name)
        StringLower, existingName, existingName
        if (existingName = normalizedName
            && Trim(combo.tooltip) = normalizedTooltip
            && MacroCatalog_NormalizeTag(combo.tag) = normalizedTag)
            return combo
    }

    return ""
}

MacroCatalog_SuggestUniqueName(characterName, preferredName, tooltipName, tagName) {
    preferredName := MacroCatalog_SanitizeDisplayField(preferredName, 60)
    if (preferredName = "")
        preferredName := "Imported macro"
    if (!IsObject(MacroCatalog_FindComboByIdentity(characterName, preferredName, tooltipName, tagName)))
        return preferredName

    Loop, 999
    {
        suffix := " (" . (A_Index + 1) . ")"
        candidate := SubStr(preferredName, 1, 60 - StrLen(suffix)) . suffix
        if (!IsObject(MacroCatalog_FindComboByIdentity(characterName, candidate, tooltipName, tagName)))
            return candidate
    }

    return ""
}

MacroCatalog_SetImportConflictError(message) {
    global PendingMacroImport

    if !IsObject(PendingMacroImport)
        return false
    PendingMacroImport.error := MacroCatalog_SanitizeDisplayField(message, 160)
    WebUI_SendState()
    return false
}

MacroCatalog_BeginDuplicateImport(importRequest, existingCombo) {
    global PendingMacroImport

    if (!IsObject(importRequest) || !IsObject(existingCombo))
        return false

    suggestedName := MacroCatalog_SuggestUniqueName(existingCombo.character, importRequest.comboName, importRequest.tooltipName, importRequest.tagName)
    if (suggestedName = "") {
        WebUI_SendError("Unable to suggest a unique macro name.")
        return false
    }

    importRequest.requestId := A_NowUTC . "-" . A_TickCount
    importRequest.existingComboId := existingCombo.id
    importRequest.suggestedName := suggestedName
    importRequest.replaceAllowed := !existingCombo.builtIn
    importRequest.error := ""
    PendingMacroImport := importRequest
    WebUI_SendState()
    return true
}

MacroCatalog_ResolveImportConflict(requestId, decision, renamedName := "") {
    global PendingMacroImport

    requestId := Trim(requestId)
    decision := Trim(decision)
    StringLower, decision, decision

    if (!IsObject(PendingMacroImport) || requestId = ""
        || requestId != PendingMacroImport.requestId) {
        WebUI_SendError("This import choice is no longer active. Select the AHK file again.")
        return false
    }

    if (decision = "cancel") {
        PendingMacroImport := ""
        WebUI_SendState()
        return true
    }

    if (!FileExist(PendingMacroImport.sourcePath)) {
        PendingMacroImport := ""
        WebUI_SendState()
        WebUI_SendError("The selected AHK file is no longer available. Select it again.")
        return false
    }

    if (decision = "rename") {
        renamedName := MacroCatalog_SanitizeDisplayField(renamedName, 60)
        if (!MacroCatalog_IsSafeField(renamedName, 60))
            return MacroCatalog_SetImportConflictError("Enter a valid non-empty macro name.")
        renamedDuplicate := MacroCatalog_FindComboByIdentity(PendingMacroImport.characterName, renamedName, PendingMacroImport.tooltipName, PendingMacroImport.tagName)
        if IsObject(renamedDuplicate)
            return MacroCatalog_SetImportConflictError("A macro with the same name, description, and tags already exists for this character.")

        importRequest := PendingMacroImport
        importRequest.comboName := renamedName
        PendingMacroImport := ""
        WebUI_SendState()
        return MacroCatalog_CompleteImport(importRequest, "new")
    }

    if (decision = "replace") {
        existingCombo := MacroCatalog_GetCombo(PendingMacroImport.existingComboId)
        if (!IsObject(existingCombo) || existingCombo.character != PendingMacroImport.characterName
            || existingCombo.name != PendingMacroImport.comboName
            || existingCombo.tooltip != PendingMacroImport.tooltipName
            || MacroCatalog_NormalizeTag(existingCombo.tag) != MacroCatalog_NormalizeTag(PendingMacroImport.tagName))
            return MacroCatalog_SetImportConflictError("The existing macro changed. Cancel and select the file again.")
        if (existingCombo.builtIn)
            return MacroCatalog_SetImportConflictError("Built-in macros cannot be replaced. Change the name or cancel.")

        importRequest := PendingMacroImport
        PendingMacroImport := ""
        WebUI_SendState()
        return MacroCatalog_CompleteImport(importRequest, "replace", existingCombo)
    }

    return MacroCatalog_SetImportConflictError("Choose Replace, Change name, or Cancel.")
}

MacroCatalog_Slug(value) {
    slug := RegExReplace(value, "[^A-Za-z0-9_-]+", "_")
    slug := Trim(slug, "_")
    if (slug = "")
        slug := "macro"
    return slug
}


MacroCatalog_IdExistsInRegistry(comboId) {
    global MacroRegistryFile

    section := "Combo." . comboId
    missingValue := "__MM_MISSING_ID__"
    IniRead, existingId, %MacroRegistryFile%, %section%, Id, %missingValue%
    return (existingId != missingValue)
}

MacroCatalog_SelectStableIdentity(characterName, comboName, characterDir, currentPackageDir, knownIds, ByRef comboId, ByRef packageName) {

    packageBase := MacroCatalog_Slug(comboName)
    idBase := MacroCatalog_Slug(characterName . "_" . comboName)
    currentKey := MacroCatalog_NormalizePackagePath(currentPackageDir)
    suffix := 1

    Loop, 1000
    {
        suffixText := (suffix = 1) ? "" : "_" . suffix
        candidatePackage := packageBase . suffixText
        candidateId := idBase . suffixText
        candidateDir := characterDir . "\" . candidatePackage
        candidateKey := MacroCatalog_NormalizePackagePath(candidateDir)

        idTaken := (IsObject(knownIds) && knownIds.HasKey(candidateId)) || MacroCatalog_IdExistsInRegistry(candidateId)
        directoryTaken := InStr(FileExist(candidateDir), "D") && candidateKey != currentKey

        if (!idTaken && !directoryTaken) {
            comboId := candidateId
            packageName := candidatePackage
            return true
        }

        suffix += 1
    }

    return false
}

MacroCatalog_GetNextOrder() {
    global MacroRegistryFile

    maximumOrder := 0
    IniRead, sections, %MacroRegistryFile%
    if (sections = "ERROR")
        return 10

    Loop, Parse, sections, `n, `r
    {
        section := Trim(A_LoopField)
        if (SubStr(section, 1, 6) != "Combo.")
            continue

        IniRead, orderValue, %MacroRegistryFile%, %section%, Order, 0
        orderValue += 0
        if (orderValue > maximumOrder)
            maximumOrder := orderValue
    }

    return maximumOrder + 10
}

MacroCatalog_RollbackImportReplacement(originalRegistryText, macroFolder, backupFolder) {
    global MacroRegistryFile

    if InStr(FileExist(macroFolder), "D")
        FileRemoveDir, %macroFolder%, 1
    if InStr(FileExist(backupFolder), "D")
        FileMoveDir, %backupFolder%, %macroFolder%, R
    MacroCatalog_WriteAtomicText(MacroRegistryFile, originalRegistryText)
    MacroCatalog_Load()
}

MacroCatalog_ReplaceImported(existingCombo, sourcePath, characterName, comboName, tooltipName, tagName, macroTrigger) {
    global MacroRegistryFile, MacroRootDir, CharacterLibrary
    global CurrentCharacter, CurrentMacro

    if (!IsObject(existingCombo) || existingCombo.builtIn) {
        WebUI_SendError("The existing macro is protected and cannot be replaced.")
        return false
    }

    comboId := existingCombo.id
    existingScript := MacroCatalog_ResolvePath(existingCombo.script)
    SplitPath, existingScript, existingScriptName, macroFolder
    macroFolder := RTrim(macroFolder, "\/")
    if (!MacroCatalog_IsPathInsideUserRoot(macroFolder)) {
        WebUI_SendError("The existing macro folder is outside Macros\User and cannot be replaced.")
        return false
    }

    FileRead, originalRegistryText, %MacroRegistryFile%
    if (ErrorLevel) {
        WebUI_SendError("Unable to read the macro catalog before replacement.")
        return false
    }

    stageRoot := MacroRootDir . "\User\.import-stage"
    stageFolder := stageRoot . "\" . MacroCatalog_Slug(comboId)
        . "_" . A_NowUTC . "_" . A_TickCount
    FileCreateDir, %stageFolder%
    if (ErrorLevel) {
        WebUI_SendError("Unable to prepare the replacement macro.")
        return false
    }

    stagedSource := stageFolder . "\source.ahk"
    FileCopy, %sourcePath%, %stagedSource%, 1
    if (ErrorLevel) {
        FileRemoveDir, %stageFolder%, 1
        FileRemoveDir, %stageRoot%
        WebUI_SendError("Unable to copy the selected AHK file.")
        return false
    }

    stagedRunner := stageFolder . "\run.ahk"
    executionMode := ""
    detectedTrigger := ""
    if (!MacroCatalog_CreateImportedRunner(stagedSource, stagedRunner, comboId, executionMode, detectedTrigger)) {
        FileRemoveDir, %stageFolder%, 1
        FileRemoveDir, %stageRoot%
        if (executionMode = "UnsupportedV2")
            WebUI_SendError("AutoHotkey v2 files are not supported by this AutoHotkey v1 engine.")
        else
            WebUI_SendError("Unable to analyze and prepare the replacement AHK file.")
        return false
    }

    imageName := CharacterLibrary.HasKey(characterName)
        ? CharacterLibrary[characterName].image
        : existingCombo.image
    stagedManifest := stageFolder . "\manifest.ini"
    if (!MacroCatalog_WritePackageManifest(stagedManifest, comboId, characterName, imageName, comboName, tooltipName, tagName, macroTrigger)) {
        FileRemoveDir, %stageFolder%, 1
        FileRemoveDir, %stageRoot%
        WebUI_SendError("Unable to prepare the replacement macro manifest.")
        return false
    }

    trashRoot := MacroRootDir . "\User\.trash"
    backupFolder := trashRoot . "\replace_" . MacroCatalog_Slug(comboId)
        . "_" . A_NowUTC . "_" . A_TickCount
    FileCreateDir, %trashRoot%
    if (ErrorLevel) {
        FileRemoveDir, %stageFolder%, 1
        FileRemoveDir, %stageRoot%
        WebUI_SendError("Unable to prepare a rollback copy for the existing macro.")
        return false
    }

    FileMoveDir, %macroFolder%, %backupFolder%, R
    if (ErrorLevel) {
        FileRemoveDir, %stageFolder%, 1
        FileRemoveDir, %stageRoot%
        FileRemoveDir, %trashRoot%
        WebUI_SendError("Unable to back up the existing macro. Close programs using its files and try again.")
        return false
    }

    FileMoveDir, %stageFolder%, %macroFolder%, R
    if (ErrorLevel) {
        FileMoveDir, %backupFolder%, %macroFolder%, R
        FileRemoveDir, %stageFolder%, 1
        FileRemoveDir, %stageRoot%
        FileRemoveDir, %trashRoot%
        WebUI_SendError("Unable to activate the replacement macro. The original macro was restored.")
        return false
    }

    replacementScript := SubStr(macroFolder . "\run.ahk", StrLen(A_ScriptDir) + 2)
    replacement := {id: comboId
        , character: characterName
        , image: imageName
        , name: comboName
        , tooltip: tooltipName
        , tag: tagName
        , script: replacementScript
        , builtIn: false
        , order: existingCombo.order
        , executionMode: executionMode
        , detectedTrigger: detectedTrigger
        , macroTrigger: macroTrigger}

    if (!MacroCatalog_WriteComboSection(replacement) || !MacroCatalog_Load()) {
        MacroCatalog_RollbackImportReplacement(originalRegistryText, macroFolder, backupFolder)
        FileRemoveDir, %stageRoot%
        FileRemoveDir, %trashRoot%
        WebUI_SendError("The replacement could not be registered. The original macro was restored.")
        return false
    }

    FileRemoveDir, %backupFolder%, 1
    FileRemoveDir, %stageRoot%
    FileRemoveDir, %trashRoot%

    CurrentCharacter := characterName
    CurrentMacro := comboId
    SaveRuntimeSettings()
    SetupTrayMenu()
    UpdateTrayText()
    WebUI_SendState()

    replacementNotice := "Replaced " . comboName . " for " . characterName . "."
    if (executionMode = "AutoTrigger")
        replacementNotice .= " Detected trigger " . detectedTrigger
            . " and its GetKeyState checks are now controlled by Macro Manager."
    WebUI_SendNotice(replacementNotice)
    return true
}

MacroCatalog_QueueImports(characterName, paths) {
    global MacroImportQueue
    if (!IsObject(paths) || paths.Length() < 1 || paths.Length() + MacroImportQueue.Length() > 20
        || !MacroCatalog_IsSafeField(characterName, 50) || !MacroCatalog_CharacterExists(characterName)) {
        WebUI_SendError("Drop up to 20 valid .ahk files for an existing character.")
        return false
    }
    for index, sourcePath in paths {
        SplitPath, sourcePath, , , extension
        if (!WebUI_IsSafeProtocolValue(sourcePath, 2048) || !FileExist(sourcePath)
            || InStr(FileExist(sourcePath), "D") || extension != "ahk") {
            WebUI_SendError("The dropped .ahk files are no longer available.")
            return false
        }
    }
    for index, sourcePath in paths
        MacroImportQueue.Push({characterName: characterName, sourcePath: sourcePath})
    SetTimer, MacroCatalogImportQueueTick, 100, -20
    return true
}

MacroCatalog_ProcessImportQueue() {
    global MacroImportQueue, MacroImportProcessing, MacroRunning, PendingMacroImport
    if (MacroImportProcessing || MacroRunning || IsObject(PendingMacroImport))
        return
    if (!MacroImportQueue.Length()) {
        SetTimer, MacroCatalogImportQueueTick, Off
        return
    }
    MacroImportProcessing := true
    request := MacroImportQueue.RemoveAt(1)
    try {
        MacroCatalog_Import(request.characterName, request.sourcePath)
    } catch e {
        SplitPath, % request.sourcePath, sourceName
        WebUI_SendError("Unable to import " . sourceName
            . ". Check that the file and macro folder are accessible, then try again.")
    } finally {
        MacroImportProcessing := false
    }
}

MacroCatalog_Import(characterName, sourcePath := "") {
    global MacroRunning, PendingMacroImport, MacroImportQueue, MacroImportProcessing

    if (sourcePath = "" && (MacroImportQueue.Length() || MacroImportProcessing)) {
        WebUI_SendError("Wait for the dropped files to finish importing first.")
        return false
    }

    if (MacroRunning) {
        WebUI_SendError("Release the trigger before importing a macro.")
        return false
    }

    characterName := Trim(characterName)

    if (!MacroCatalog_IsSafeField(characterName, 50)) {
        WebUI_SendError("Choose a valid character name.")
        return false
    }

    if (!MacroCatalog_CharacterExists(characterName)) {
        WebUI_SendError("The selected character is no longer available.")
        return false
    }

    if IsObject(PendingMacroImport) {
        WebUI_SendError("Finish or cancel the current import choice first.")
        WebUI_SendState()
        return false
    }

    if (sourcePath = "") {
        FileSelectFile, sourcePath, 3,, Import AutoHotkey macro, AutoHotkey scripts (*.ahk)
        if (ErrorLevel || sourcePath = "")
            return false
    }
    SplitPath, sourcePath, , , extension
    if (!FileExist(sourcePath) || InStr(FileExist(sourcePath), "D") || extension != "ahk") {
        WebUI_SendError("The selected .ahk file is no longer available.")
        return false
    }

    ; Read explicit comment metadata when present. Plain AHK files require no
    ; import form: their display name is derived from the filename instead.
    exportMetadata := MacroCatalog_ReadExportMetadata(sourcePath)
    comboName := MacroCatalog_SanitizeDisplayField(exportMetadata["name"], 60)
    if (comboName = "")
        comboName := MacroCatalog_InferNameFromFile(sourcePath)
    tooltipName := MacroCatalog_SanitizeDisplayField(exportMetadata["tooltip"], 80)
    tagName := MacroCatalog_NormalizeTag(exportMetadata["tag"])
    if (tagName = "__INVALID_TAG__")
        tagName := ""
    macroTrigger := Trim(exportMetadata["macrotrigger"])

    importRequest := {sourcePath: sourcePath
        , characterName: characterName
        , comboName: comboName
        , tooltipName: tooltipName
        , tagName: tagName
        , macroTrigger: macroTrigger
        , metadata: exportMetadata}

    existingCombo := MacroCatalog_FindComboByIdentity(characterName, comboName, tooltipName, tagName)
    if IsObject(existingCombo)
        return MacroCatalog_BeginDuplicateImport(importRequest, existingCombo)

    return MacroCatalog_CompleteImport(importRequest, "new")
}

MacroCatalog_CompleteImport(importRequest, duplicateChoice, existingCombo := "") {
    global MacroRegistryFile, MacroRootDir, MacroById, CurrentCharacter, CurrentMacro
    global CharacterLibrary

    if !IsObject(importRequest) {
        WebUI_SendError("The pending macro import is invalid.")
        return false
    }

    sourcePath := importRequest.sourcePath
    characterName := importRequest.characterName
    comboName := importRequest.comboName
    tooltipName := importRequest.tooltipName
    tagName := importRequest.tagName
    macroTrigger := importRequest.macroTrigger
    exportMetadata := importRequest.metadata

    ; Replacing a plain AHK file updates its executable content without
    ; silently erasing catalog details that the file did not explicitly
    ; provide. Managed export headers remain authoritative when present.
    if (duplicateChoice = "replace" && IsObject(existingCombo)) {
        if (!exportMetadata.HasKey("tooltip"))
            tooltipName := existingCombo.tooltip
        if (!exportMetadata.HasKey("tag"))
            tagName := existingCombo.tag
        if (!exportMetadata.HasKey("macrotrigger"))
            macroTrigger := existingCombo.macroTrigger
    }

    replacedComboId := (duplicateChoice = "replace" && IsObject(existingCombo))
        ? existingCombo.id
        : ""
    if (macroTrigger != "" && (!IsAllowedBasicHotkey(macroTrigger)
        || IsApplicationHotkeyKey(macroTrigger)
        || MacroSpecificTrigger_KeyInUse(macroTrigger, replacedComboId)))
        macroTrigger := ""

    if (!MacroCatalog_IsSafeField(comboName, 60)) {
        WebUI_SendError("Unable to infer a valid macro name from the selected file.")
        return false
    }

    if (duplicateChoice = "replace")
        return MacroCatalog_ReplaceImported(existingCombo, sourcePath, characterName, comboName, tooltipName, tagName, macroTrigger)

    characterFolder := MacroCatalog_Slug(characterName)
    characterDir := A_ScriptDir . "\Macros\User\" . characterFolder
    FileCreateDir, %characterDir%
    if (ErrorLevel) {
        WebUI_SendError("Unable to create the character macro folder.")
        return false
    }

    comboId := ""
    packageName := ""
    if (!MacroCatalog_SelectStableIdentity(characterName, comboName, characterDir, "", MacroById, comboId, packageName)) {
        WebUI_SendError("Unable to create a stable macro ID.")
        return false
    }

    relativeDir := "Macros\User\" . characterFolder . "\" . packageName
    absoluteDir := A_ScriptDir . "\" . relativeDir
    FileCreateDir, %absoluteDir%
    if (ErrorLevel) {
        WebUI_SendError("Unable to create the imported macro folder.")
        return false
    }

    copiedSource := absoluteDir . "\source.ahk"
    FileCopy, %sourcePath%, %copiedSource%, 1
    if (ErrorLevel) {
        FileRemoveDir, %absoluteDir%, 1
        WebUI_SendError("Unable to copy the selected AHK file.")
        return false
    }

    wrapperPath := absoluteDir . "\run.ahk"
    executionMode := ""
    detectedTrigger := ""

    if (!MacroCatalog_CreateImportedRunner(copiedSource, wrapperPath, comboId, executionMode, detectedTrigger)) {
        FileRemoveDir, %absoluteDir%, 1
        if (executionMode = "UnsupportedV2")
            WebUI_SendError("AutoHotkey v2 files are not supported by this AutoHotkey v1 engine.")
        else
            WebUI_SendError("Unable to analyze and prepare the imported AHK file.")
        return false
    }

    section := "Combo." . comboId
    relativeScript := relativeDir . "\run.ahk"
    IniWrite, %comboId%, %MacroRegistryFile%, %section%, Id
    IniWrite, %characterName%, %MacroRegistryFile%, %section%, Character
    characterImage := CharacterLibrary[characterName].image
    IniWrite, %characterImage%, %MacroRegistryFile%, %section%, Image
    IniWrite, %comboName%, %MacroRegistryFile%, %section%, Name
    IniWrite, %tooltipName%, %MacroRegistryFile%, %section%, Tooltip
    IniWrite, %tagName%, %MacroRegistryFile%, %section%, Tag
    IniWrite, %relativeScript%, %MacroRegistryFile%, %section%, Script
    IniWrite, 0, %MacroRegistryFile%, %section%, BuiltIn
    nextOrder := MacroCatalog_GetNextOrder()
    IniWrite, %nextOrder%, %MacroRegistryFile%, %section%, Order
    IniWrite, %executionMode%, %MacroRegistryFile%, %section%, ExecutionMode
    IniWrite, %detectedTrigger%, %MacroRegistryFile%, %section%, DetectedTrigger
    IniWrite, %macroTrigger%, %MacroRegistryFile%, %section%, MacroTrigger

    if (ErrorLevel) {
        IniDelete, %MacroRegistryFile%, %section%
        FileRemoveDir, %absoluteDir%, 1
        WebUI_SendError("Unable to register the imported macro.")
        return false
    }

    ; Keep imported folders portable. A manifest makes the registration
    ; explicit and allows safe recovery in another project tree.
    manifestPath := absoluteDir . "\manifest.ini"
    if (!MacroCatalog_WritePackageManifest(manifestPath, comboId, characterName, characterImage, comboName, tooltipName, tagName, macroTrigger)) {
        IniDelete, %MacroRegistryFile%, %section%
        FileRemoveDir, %absoluteDir%, 1
        WebUI_SendError("Unable to write the imported macro manifest.")
        return false
    }

    if (!MacroCatalog_Load()) {
        WebUI_SendError("The macro was copied, but the catalog could not be reloaded.")
        return false
    }

    SetCharacter(characterName)
    SetMode(comboId)
    SetupTrayMenu()
    UpdateTrayText()
    WebUI_SendState()

    importNotice := "Imported " . comboName . " for " . characterName . "."
    if (executionMode = "AutoTrigger")
        importNotice .= " Detected trigger " . detectedTrigger
            . " and its GetKeyState checks are now controlled by Macro Manager."
    else if (executionMode = "AutoExecute")
        importNotice .= " Its auto-execute section will run from Macro Manager's trigger."
    else
        importNotice .= " RunMacro() will run from Macro Manager's trigger."

    WebUI_SendNotice(importNotice)
    return true
}

MacroCatalog_Edit(comboId, comboName, tooltipName, tagName) {
    global MacroRunning

    if (MacroRunning) {
        WebUI_SendError("Release the trigger before editing a macro.")
        return false
    }

    comboId := Trim(comboId)
    comboName := Trim(comboName)
    tooltipName := Trim(tooltipName)
    tagName := MacroCatalog_NormalizeTag(tagName)
    combo := MacroCatalog_GetCombo(comboId)

    if (!IsObject(combo)) {
        WebUI_SendError("The selected macro no longer exists.")
        return false
    }
    if (!MacroCatalog_IsSafeField(comboName, 60)) {
        WebUI_SendError("Macro name is required and cannot contain tabs, line breaks, =, or |.")
        return false
    }
    if (tooltipName != "" && !MacroCatalog_IsSafeField(tooltipName, 80)) {
        WebUI_SendError("Description cannot contain tabs, line breaks, =, or |.")
        return false
    }
    if (tagName = "__INVALID_TAG__") {
        WebUI_SendError("Invalid macro tags.")
        return false
    }
    if (MacroCatalog_ComboIdentityExists(combo.character, comboName, tooltipName, tagName, combo.id)) {
        WebUI_SendError("A macro with the same name, description, and tags already exists for this character.")
        return false
    }

    oldName := combo.name
    oldTooltip := combo.tooltip
    oldTag := combo.tag
    combo.name := comboName
    combo.tooltip := tooltipName
    combo.tag := tagName

    if (!MacroCatalog_WriteComboSection(combo)) {
        combo.name := oldName
        combo.tooltip := oldTooltip
        combo.tag := oldTag
        MacroCatalog_WriteComboSection(combo)
        WebUI_SendError("Unable to save the macro details.")
        return false
    }

    absoluteScript := MacroCatalog_ResolvePath(combo.script)
    SplitPath, absoluteScript, , packageDir
    manifestPath := packageDir . "\manifest.ini"
    if (!MacroCatalog_WritePackageManifest(manifestPath, combo.id, combo.character, combo.image, combo.name, combo.tooltip, combo.tag, combo.macroTrigger)) {
        combo.name := oldName
        combo.tooltip := oldTooltip
        combo.tag := oldTag
        MacroCatalog_WriteComboSection(combo)
        MacroCatalog_WritePackageManifest(manifestPath, combo.id, combo.character, combo.image, combo.name, combo.tooltip, combo.tag, combo.macroTrigger)
        WebUI_SendError("Unable to update the macro manifest.")
        return false
    }

    if (!MacroCatalog_Load()) {
        WebUI_SendError("The macro details were saved, but the catalog could not be reloaded.")
        return false
    }

    SetupTrayMenu()
    UpdateTrayText()
    WebUI_SendState()
    WebUI_SendNotice("Updated " . comboName . ".")
    return true
}

MacroCatalog_Reorder(characterName, orderedComboIds) {
    global MacroRegistryFile, CharacterCatalog, CurrentCharacter, CurrentMacro

    characterName := Trim(characterName)
    if (characterName = "" || !CharacterCatalog.HasKey(characterName)) {
        WebUI_SendError("The selected character is no longer available.")
        return false
    }

    characterCombos := CharacterCatalog[characterName].combos
    expectedCount := characterCombos.Length()
    if (expectedCount < 2)
        return true

    orderedIds := []
    seenIds := {}

    Loop, Parse, orderedComboIds, |
    {
        comboId := Trim(A_LoopField)
        if (comboId = "" || seenIds.HasKey(comboId)) {
            WebUI_SendError("The macro order request is invalid.")
            return false
        }

        combo := MacroCatalog_GetCombo(comboId)
        if (!IsObject(combo) || combo.character != characterName) {
            WebUI_SendError("The macro order does not match the selected character.")
            return false
        }

        seenIds[comboId] := true
        orderedIds.Push(comboId)
    }

    if (orderedIds.Length() != expectedCount) {
        WebUI_SendError("The macro order is incomplete.")
        return false
    }

    for comboIndex, combo in characterCombos {
        if (!seenIds.HasKey(combo.id)) {
            WebUI_SendError("The macro order is incomplete.")
            return false
        }
    }

    FileRead, originalRegistryText, %MacroRegistryFile%
    if (ErrorLevel) {
        WebUI_SendError("Unable to read the macro catalog before reordering.")
        return false
    }

    orderBySection := {}
    for orderIndex, comboId in orderedIds {
        sectionKey := "Combo." . comboId
        StringLower, sectionKey, sectionKey
        orderBySection[sectionKey] := orderIndex * 10
    }

    updatedRegistryText := ""
    if (!MacroCatalog_RewriteOrders(originalRegistryText, orderBySection, updatedRegistryText)
        || !MacroCatalog_WriteAtomicText(MacroRegistryFile, updatedRegistryText)) {
        WebUI_SendError("Unable to save the new macro order.")
        return false
    }

    if (!MacroCatalog_Load()) {
        MacroCatalog_WriteAtomicText(MacroRegistryFile, originalRegistryText)
        MacroCatalog_Load()
        WebUI_SendError("The catalog could not be reloaded after reordering. The previous order was restored.")
        return false
    }

    if (!IsValidComboForCharacter(CurrentCharacter, CurrentMacro)) {
        CurrentCharacter := characterName
        CurrentMacro := GetDefaultComboForCharacter(characterName)
        SaveRuntimeSettings()
    }

    SetupTrayMenu()
    UpdateTrayText()
    WebUI_SendState()
    return true
}

MacroCatalog_RewriteOrders(originalRegistryText, orderBySection, ByRef updatedRegistryText) {
    lines := []
    currentSectionKey := ""
    foundSections := {}
    writtenOrders := {}

    Loop, Parse, originalRegistryText, `n, `r
    {
        registryLine := A_LoopField

        if RegExMatch(registryLine, "^\s*\[([^\]]+)\]\s*$", sectionMatch) {
            if (currentSectionKey != "" && orderBySection.HasKey(currentSectionKey)
                && !writtenOrders.HasKey(currentSectionKey)) {
                lines.Push("Order=" . orderBySection[currentSectionKey])
                writtenOrders[currentSectionKey] := true
            }

            currentSectionKey := Trim(sectionMatch1)
            StringLower, currentSectionKey, currentSectionKey
            if (orderBySection.HasKey(currentSectionKey))
                foundSections[currentSectionKey] := true
        }

        if (currentSectionKey != "" && orderBySection.HasKey(currentSectionKey)
            && RegExMatch(registryLine, "i)^\s*Order\s*=")) {
            ; Normalize the first Order key and remove accidental duplicates.
            if (!writtenOrders.HasKey(currentSectionKey)) {
                lines.Push("Order=" . orderBySection[currentSectionKey])
                writtenOrders[currentSectionKey] := true
            }
            continue
        }

        lines.Push(registryLine)
    }

    if (currentSectionKey != "" && orderBySection.HasKey(currentSectionKey)
        && !writtenOrders.HasKey(currentSectionKey)) {
        lines.Push("Order=" . orderBySection[currentSectionKey])
        writtenOrders[currentSectionKey] := true
    }

    for sectionKey, orderValue in orderBySection {
        if (!foundSections.HasKey(sectionKey) || !writtenOrders.HasKey(sectionKey))
            return false
    }

    updatedRegistryText := ""
    for lineIndex, registryLine in lines
        updatedRegistryText .= (lineIndex = 1 ? "" : "`r`n") . registryLine

    return true
}

MacroCatalog_WriteComboSection(combo) {
    global MacroRegistryFile

    if (!IsObject(combo))
        return false

    section := "Combo." . combo.id
    IniWrite, % combo.id, %MacroRegistryFile%, %section%, Id
    IniWrite, % combo.character, %MacroRegistryFile%, %section%, Character
    IniWrite, % combo.image, %MacroRegistryFile%, %section%, Image
    IniWrite, % combo.name, %MacroRegistryFile%, %section%, Name
    IniWrite, % combo.tooltip, %MacroRegistryFile%, %section%, Tooltip
    IniWrite, % combo.tag, %MacroRegistryFile%, %section%, Tag
    IniWrite, % combo.script, %MacroRegistryFile%, %section%, Script
    IniWrite, % (combo.builtIn ? 1 : 0), %MacroRegistryFile%, %section%, BuiltIn
    IniWrite, % combo.order, %MacroRegistryFile%, %section%, Order
    IniWrite, % combo.executionMode, %MacroRegistryFile%, %section%, ExecutionMode
    IniWrite, % combo.detectedTrigger, %MacroRegistryFile%, %section%, DetectedTrigger
    IniWrite, % combo.macroTrigger, %MacroRegistryFile%, %section%, MacroTrigger
    return !ErrorLevel
}

MacroCatalog_IsPathInsideUserRoot(path) {
    userRoot := A_ScriptDir . "\Macros\User"
    path := RTrim(path, "\/")
    userRoot := RTrim(userRoot, "\/")

    if (StrLen(path) <= StrLen(userRoot))
        return false

    expectedPrefix := userRoot . "\"
    return InStr(path, expectedPrefix, false) = 1
}

MacroCatalog_DeleteImported(comboId) {
    global MacroRegistryFile, MacroRootDir, CurrentCharacter, CurrentMacro
    global MacroRunning, StopRequested, ConfigFile, ActiveMacroPid
    global MacroCatalog, CharacterCatalog, CharacterOrder

    comboId := Trim(comboId)
    combo := MacroCatalog_GetCombo(comboId)

    if (!IsObject(combo)) {
        WebUI_SendError("The selected macro no longer exists.")
        return false
    }

    if (!CharacterCatalog.HasKey(combo.character)) {
        WebUI_SendError("The selected character is no longer available.")
        return false
    }

    if (combo.builtIn) {
        WebUI_SendError("This legacy macro was not migrated. Restart Macro Manager and try again.")
        return false
    }

    scriptPath := MacroCatalog_ResolvePath(combo.script)
    SplitPath, scriptPath, scriptFileName, macroFolder
    macroFolder := RTrim(macroFolder, "\/")

    if (!MacroCatalog_IsPathInsideUserRoot(macroFolder)) {
        WebUI_SendError("The macro folder is outside Macros\User and was not deleted.")
        return false
    }

    if (MacroRunning) {
        StopRequested := true
        StopActiveMacroProcess()
        ReleaseAll()
    }

    Loop, 20 {
        if (!ActiveMacroPid)
            break
        Process, Exist, %ActiveMacroPid%
        if (ErrorLevel != ActiveMacroPid)
            break
        Sleep, 25
    }

    trashRoot := MacroRootDir . "\User\.trash"
    FileCreateDir, %trashRoot%
    trashFolder := trashRoot . "\" . MacroCatalog_Slug(combo.id)
        . "_" . A_NowUTC . "_" . A_TickCount

    FileMoveDir, %macroFolder%, %trashFolder%, R
    if (ErrorLevel) {
        WebUI_SendError("Unable to remove the macro folder. Close any program using its files and try again.")
        return false
    }

    section := "Combo." . combo.id
    IniDelete, %MacroRegistryFile%, %section%
    if (ErrorLevel) {
        FileMoveDir, %trashFolder%, %macroFolder%, R
        WebUI_SendError("Unable to remove the macro from the registry.")
        return false
    }

    if (!MacroCatalog_Load()) {
        MacroCatalog_WriteComboSection(combo)
        FileMoveDir, %trashFolder%, %macroFolder%, R
        MacroCatalog_Load()
        WebUI_SendError("The catalog could not be reloaded. Nothing was removed.")
        return false
    }

    FileRemoveDir, %trashFolder%, 1
    if (ErrorLevel) {
        MacroCatalog_WriteComboSection(combo)
        FileMoveDir, %trashFolder%, %macroFolder%, R
        MacroCatalog_Load()
        SetupTrayMenu()
        UpdateTrayText()
        WebUI_SendState()
        WebUI_SendError("Unable to delete all macro files. Nothing was removed.")
        return false
    }

    SplitPath, macroFolder,, characterFolder
    FileRemoveDir, %characterFolder%
    FileRemoveDir, %trashRoot%

    deletedWasSelected := (CurrentMacro = combo.id)
    deletedCharacter := combo.character

    IniRead, savedCombo, %ConfigFile%, LastCombo, %deletedCharacter%,
    replacementForDeletedCharacter := GetDefaultComboForCharacter(deletedCharacter)

    if (replacementForDeletedCharacter != "")
        IniWrite, %replacementForDeletedCharacter%, %ConfigFile%, LastCombo, %deletedCharacter%
    else
        IniDelete, %ConfigFile%, LastCombo, %deletedCharacter%

    if (deletedWasSelected || !IsValidComboForCharacter(CurrentCharacter, CurrentMacro)) {
        if (CharacterCatalog.HasKey(deletedCharacter)) {
            CurrentCharacter := deletedCharacter
        } else {
            CurrentCharacter := CharacterOrder.Length() ? CharacterOrder[1] : ""
        }
        CurrentMacro := GetDefaultComboForCharacter(CurrentCharacter)
    }

    SaveRuntimeSettings()
    SetupTrayMenu()
    UpdateTrayText()
    WebUI_SendState()
    WebUI_SendNotice("Deleted " . combo.name . " from " . deletedCharacter . ".")
    return true
}

MacroCatalog_JsonEscape(value) {
    value := StrReplace(value, Chr(92), Chr(92) . Chr(92))
    value := StrReplace(value, Chr(34), Chr(92) . Chr(34))
    value := StrReplace(value, "`r", " ")
    value := StrReplace(value, "`n", " ")
    value := StrReplace(value, "`t", " ")
    return value
}

MacroCatalog_ToJson() {
    global CharacterCatalog, CharacterOrder
    q := Chr(34)
    json := "{"
    firstCharacter := true

    for characterIndex, characterName in CharacterOrder {
        if (!CharacterCatalog.HasKey(characterName))
            continue
        character := CharacterCatalog[characterName]
        if (!firstCharacter)
            json .= ","
        firstCharacter := false

        json .= q . MacroCatalog_JsonEscape(characterName) . q . ":{"
        json .= q . "image" . q . ":" . q . MacroCatalog_JsonEscape(character.image) . q . ","
        json .= q . "combos" . q . ":["

        firstCombo := true
        for comboIndex, combo in character.combos {
            if (!firstCombo)
                json .= ","
            firstCombo := false
            json .= "{" . q . "value" . q . ":" . q . MacroCatalog_JsonEscape(combo.id) . q
            json .= "," . q . "label" . q . ":" . q . MacroCatalog_JsonEscape(combo.name) . q
            json .= "," . q . "tooltip" . q . ":" . q . MacroCatalog_JsonEscape(combo.tooltip) . q
            json .= "," . q . "tags" . q . ":" . q . MacroCatalog_JsonEscape(combo.tag) . q
            json .= "," . q . "builtIn" . q . ":" . (combo.builtIn ? "true" : "false")
            if (combo.macroTrigger != "")
                json .= "," . q . "macroTrigger" . q . ":" . q . MacroCatalog_JsonEscape(combo.macroTrigger) . q
            if RegExMatch(combo.tag, "i)(?:^|,\s*)TESTING(?:\s*,|$)")
                json .= "," . q . "testing" . q . ":true"
            if RegExMatch(combo.tag, "i)(?:^|,\s*)(\d+) FPS(?:\s*,|$)", fpsMatch)
                json .= "," . q . "fps" . q . ":" . q . fpsMatch1 . " FPS" . q
            json .= "}"
        }
        json .= "]}"
    }
    json .= "}"
    return json
}

IsApplicationHotkeyKey(keyName) {
    global TriggerKey, ComboToggleKey, CharacterToggleKey, AutoDialogueKey, InterfaceKey, RecorderHotkey, AutoLootKey

    normalized := NormalizeHotkeyName(keyName)
    if (normalized = "")
        return false
    return normalized = NormalizeHotkeyName(TriggerKey)
        || normalized = NormalizeHotkeyName(ComboToggleKey)
        || normalized = NormalizeHotkeyName(CharacterToggleKey)
        || normalized = NormalizeHotkeyName(AutoDialogueKey)
        || normalized = NormalizeHotkeyName(InterfaceKey)
        || normalized = NormalizeHotkeyName(RecorderHotkey)
        || normalized = NormalizeHotkeyName(AutoLootKey)
}

MacroSpecificTrigger_KeyInUse(keyName, excludedComboId := "") {
    global MacroCatalog

    normalized := NormalizeHotkeyName(keyName)
    if (normalized = "")
        return false
    for index, combo in MacroCatalog {
        if (combo.id != excludedComboId && NormalizeHotkeyName(combo.macroTrigger) = normalized)
            return true
    }
    return false
}

DisableMacroSpecificHotkeys() {
    global MacroTriggerBindings, MacroTriggerByHotkey

    UseManagedHotkeyContext()
    for index, binding in MacroTriggerBindings {
        downHotkey := binding.down
        upHotkey := binding.up
        try Hotkey, %downHotkey%, Off
        try Hotkey, %upHotkey%, Off
    }
    ClearManagedHotkeyContext()
    MacroTriggerBindings := []
    MacroTriggerByHotkey := {}
}

RefreshMacroSpecificHotkeys() {
    global MacroCatalog, MacroTriggerBindings, MacroTriggerByHotkey

    DisableMacroSpecificHotkeys()
    used := {}
    UseManagedHotkeyContext()
    for index, combo in MacroCatalog {
        keyName := Trim(combo.macroTrigger)
        normalized := NormalizeHotkeyName(keyName)
        if (keyName = "" || !IsAllowedBasicHotkey(keyName) || IsApplicationHotkeyKey(keyName) || used.HasKey(normalized))
            continue

        downHotkey := "$*" . keyName
        upHotkey := "$*" . keyName . " Up"
        try {
            Hotkey, %downHotkey%, MacroSpecificTrigger_Down, On
            Hotkey, %upHotkey%, MacroSpecificTrigger_Up, On
        } catch e {
            try Hotkey, %downHotkey%, Off
            try Hotkey, %upHotkey%, Off
            continue
        }

        used[normalized] := true
        MacroTriggerByHotkey[normalized] := combo.id
        MacroTriggerBindings.Push({down: downHotkey, up: upHotkey})
    }
    ClearManagedHotkeyContext()
    return true
}

MacroSpecificTrigger_KeyFromThisHotkey(hotkeyName) {
    keyName := RegExReplace(Trim(hotkeyName), "i)\s+Up$")
    return RegExReplace(keyName, "^[~*$]+")
}

MacroSpecificTrigger_GetComboId(keyName) {
    global MacroTriggerByHotkey
    normalized := NormalizeHotkeyName(keyName)
    return MacroTriggerByHotkey.HasKey(normalized) ? MacroTriggerByHotkey[normalized] : ""
}

RunSelectedMacroProcess() {
    global CurrentMacro, ActiveMacroPid, StopRequested, TriggerKey

    return RunMacroProcessById(CurrentMacro, TriggerKey)
}

RunMacroProcessById(comboId, triggerKey) {
    global ActiveMacroPid

    combo := MacroCatalog_GetCombo(comboId)
    if (!IsObject(combo)) {
        WebUI_SendError("The selected macro is missing from the catalog.")
        return false
    }

    scriptPath := MacroCatalog_ResolvePath(combo.script)
    if (!FileExist(scriptPath)) {
        WebUI_SendError("Macro file not found: " . scriptPath)
        return false
    }

    StopActiveMacroProcess()
    SplitPath, scriptPath, scriptName, scriptDir
    command := Chr(34) . A_AhkPath . Chr(34) . " " . Chr(34) . scriptPath . Chr(34)
        . " " . Chr(34) . triggerKey . Chr(34)
    Run, %command%, %scriptDir%, UseErrorLevel, childPid
    if (ErrorLevel || !childPid) {
        WebUI_SendError("Unable to start the selected macro process.")
        return false
    }

    ActiveMacroPid := childPid
    MonitorMacroChild(childPid, triggerKey)
    return true
}

MonitorMacroChild(childPid, triggerKey) {
    global ActiveMacroPid, StopRequested

    ; A zero-time wait checks only the launched process. Keep AHK Sleep
    ; interruptible so the trigger-up hotkey can still cancel immediately.
    handle := DllCall("OpenProcess", "UInt", 0x100000, "Int", false, "UInt", childPid, "Ptr") ; SYNCHRONIZE
    try {
        while (ActiveMacroPid = childPid) {
            status := handle ? DllCall("WaitForSingleObject", "Ptr", handle, "UInt", 0, "UInt") : -1
            if (status = 0)
                break
            if (status != 0x102) { ; Fall back if the handle or wait is unavailable.
                Process, Exist, %childPid%
                if (ErrorLevel != childPid)
                    break
            }
            if (StopRequested || !GetKeyState(triggerKey, "P") || !IsConfiguredGameWindowActive()) {
                if (ActiveMacroPid = childPid)
                    Process, Close, %childPid%
                break
            }
            Sleep, 10
        }
    } finally {
        if (handle)
            DllCall("CloseHandle", "Ptr", handle)
        if (ActiveMacroPid = childPid)
            ActiveMacroPid := 0
    }
}

StopActiveMacroProcess() {
    global ActiveMacroPid
    if (!ActiveMacroPid)
        return

    processId := ActiveMacroPid
    ActiveMacroPid := 0
    Process, Exist, %processId%
    if (ErrorLevel = processId)
        Process, Close, %processId%
}

MacroPreview_Start(previewId) {
    global MacroPreviewPath, MacroRunning, TriggerKey

    if (MacroRunning) {
        WebUI_SendError("Release the macro trigger before testing changes.")
        return false
    }

    if (!RegExMatch(previewId, "^[0-9a-f]{32}$")) {
        WebUI_SendError("The temporary macro test identifier is invalid.")
        return false
    }

    previewDir := A_ScriptDir . "\bridge\macro-previews"
    previewPath := previewDir . "\" . previewId . ".ahk"
    if (!FileExist(previewPath)) {
        WebUI_SendError("The temporary macro test file is missing.")
        return false
    }

    MacroPreview_Stop(false)
    MacroPreviewPath := previewPath
    WebUI_SendMessage("type=macroPreviewState`nrunning=1`nmessage=Test ready. Press " . TriggerKey . " to run the edited macro.")
    return true
}

MacroPreview_Stop(notify := true) {
    global MacroPreviewPath, MacroPreviewExecuting

    ; An idle/armed preview owns no pressed inputs. Editor startup and close
    ; both call this function; unconditional ReleaseAll injected RButton-up
    ; into whatever window was under the cursor and could open its menu.
    wasExecuting := MacroPreviewExecuting
    if (wasExecuting)
        StopActiveMacroProcess()
    MacroPreviewExecuting := false
    if (MacroPreviewPath != "")
        FileDelete, %MacroPreviewPath%
    MacroPreviewPath := ""
    if (wasExecuting)
        ReleaseAll()
    if (notify)
        WebUI_SendMessage("type=macroPreviewState`nrunning=0")
}

RunMacroPreviewProcess(triggerKey) {
    global MacroPreviewPath, MacroPreviewExecuting, ActiveMacroPid

    previewPath := MacroPreviewPath
    if (previewPath = "" || !FileExist(previewPath)) {
        MacroPreview_Stop()
        WebUI_SendError("The temporary macro test is no longer available.")
        return false
    }

    SplitPath, previewPath, previewName, previewDir
    if (!RegExMatch(previewName, "^[0-9a-f]{32}\.ahk$")) {
        MacroPreview_Stop()
        WebUI_SendError("The temporary macro test path is invalid.")
        return false
    }

    StopActiveMacroProcess()
    command := Chr(34) . A_AhkPath . Chr(34) . " " . Chr(34) . previewPath . Chr(34)
        . " " . Chr(34) . triggerKey . Chr(34)
    Run, %command%, %previewDir%, UseErrorLevel, childPid
    if (ErrorLevel || !childPid) {
        WebUI_SendError("Unable to start the temporary macro test.")
        return false
    }

    ActiveMacroPid := childPid
    MacroPreviewExecuting := true
    MonitorMacroChild(childPid, triggerKey)
    MacroPreviewExecuting := false
    return true
}


ResolveProjectPaths() {
    global AssetsDir, IconDir, SoundDir

    candidates := []
    candidates.Push(A_ScriptDir . "\assets")
    candidates.Push(A_ScriptDir . "\Assets")
    candidates.Push(A_ScriptDir . "\assists")
    candidates.Push(A_ScriptDir . "\..\assets")
    candidates.Push(A_ScriptDir . "\..\Assets")
    candidates.Push(A_ScriptDir . "\..\assists")

    AssetsDir := ""
    for index, candidate in candidates {
        if !InStr(FileExist(candidate), "D")
            continue

        hasIcons := InStr(FileExist(candidate . "\icons"), "D")
        hasPortraits := InStr(FileExist(candidate . "\portraits"), "D")
        hasSounds := InStr(FileExist(candidate . "\sounds"), "D")
        if (hasIcons || hasPortraits || hasSounds) {
            AssetsDir := candidate
            break
        }
    }

    if (AssetsDir = "")
        AssetsDir := A_ScriptDir . "\Assets"

    IconDir := AssetsDir . "\icons"
    portraitDir := AssetsDir . "\portraits"
    SoundDir := AssetsDir . "\sounds"

    if !InStr(FileExist(AssetsDir), "D")
        FileCreateDir, %AssetsDir%
    if !InStr(FileExist(IconDir), "D")
        FileCreateDir, %IconDir%
    if !InStr(FileExist(portraitDir), "D")
        FileCreateDir, %portraitDir%
    if !InStr(FileExist(SoundDir), "D")
        FileCreateDir, %SoundDir%
}


LoadRuntimeSettings() {
    global ConfigFile, CurrentCharacter, CurrentMacro
    global AppMode, SoundsEnabled, AutoShutdownEnabled, AutoLaunchExePath, AutoLaunchEnabled, HotkeyScope
    global CharacterOrder

    defaultCharacter := CharacterOrder.Length() ? CharacterOrder[1] : ""
    IniRead, SavedCharacter, %ConfigFile%, State, Character, %defaultCharacter%
    IniRead, SavedCombo, %ConfigFile%, State, Combo,
    IniRead, savedTooltips, %ConfigFile%, Settings, TooltipsEnabled, 1
    TooltipsEnabled := (savedTooltips = 1)
    IniRead, SavedSounds, %ConfigFile%, Settings, SoundsEnabled, 1
    IniRead, SavedHotkeyScope, %ConfigFile%, Settings, HotkeyScope, GameOnly
    IniRead, SavedAutoLaunchExe, %ConfigFile%, Settings, AutoLaunchExe,
    IniRead, SavedAutoLaunchEnabled, %ConfigFile%, Settings, AutoLaunchEnabled, 0
    IniRead, savedAutoShutdown, %ConfigFile%, Settings, AutoShutdownEnabled, 1
    IniRead, shutdownDefaultVersion, %ConfigFile%, Settings, AutoShutdownDefaultVersion, 0
    if (shutdownDefaultVersion != 1) {
        savedAutoShutdown := 1
        IniWrite, 1, %ConfigFile%, Settings, AutoShutdownEnabled
        IniWrite, 1, %ConfigFile%, Settings, AutoShutdownDefaultVersion
    }
    AutoShutdownEnabled := (savedAutoShutdown = 1)
    ; Reset the old implicit ON default once; later explicit choices persist.
    IniRead, AutoLaunchOptInVersion, %ConfigFile%, Settings, AutoLaunchOptInVersion, 0
    if (AutoLaunchOptInVersion != 1) {
        SavedAutoLaunchEnabled := 0
        IniWrite, 0, %ConfigFile%, Settings, AutoLaunchEnabled
        IniWrite, 1, %ConfigFile%, Settings, AutoLaunchOptInVersion
    }

    ; v1.7.5 removed the global macro ON/OFF state. Clean up the obsolete key
    ; while preserving all current character, combo, and preference values.
    IniDelete, %ConfigFile%, State, Enabled

    if (!MacroCatalog_CharacterExists(SavedCharacter))
        SavedCharacter := defaultCharacter

    if (SavedCombo = "Off")
        SavedCombo := ""

    if (!IsValidComboForCharacter(SavedCharacter, SavedCombo)) {
        IniRead, SavedLastCombo, %ConfigFile%, LastCombo, %SavedCharacter%,
        if (IsValidComboForCharacter(SavedCharacter, SavedLastCombo))
            SavedCombo := SavedLastCombo
        else
            SavedCombo := GetDefaultComboForCharacter(SavedCharacter)
    }

    if (SavedHotkeyScope != "GameOnly" && SavedHotkeyScope != "Everywhere")
        SavedHotkeyScope := "GameOnly"

    CurrentCharacter := SavedCharacter
    CurrentMacro := SavedCombo
    AppMode := "CharacterCombos"
    SoundsEnabled := (SavedSounds = 1 || SavedSounds = "true" || SavedSounds = "ON")
    HotkeyScope := SavedHotkeyScope
    AutoLaunchExePath := (SavedAutoLaunchExe = "ERROR") ? "" : SavedAutoLaunchExe
    AutoLaunchEnabled := (SavedAutoLaunchEnabled = 1 || SavedAutoLaunchEnabled = "true" || SavedAutoLaunchEnabled = "ON")

}


SaveRuntimeSettings() {
    global ConfigFile, CurrentCharacter, CurrentMacro
    global AppMode, SoundsEnabled, AutoShutdownEnabled, AutoLaunchExePath, AutoLaunchEnabled, HotkeyScope

    soundsValue := SoundsEnabled ? 1 : 0

    IniWrite, %CurrentCharacter%, %ConfigFile%, State, Character
    IniWrite, %CurrentMacro%, %ConfigFile%, State, Combo
    if (CurrentCharacter != "" && CurrentMacro != "")
        IniWrite, %CurrentMacro%, %ConfigFile%, LastCombo, %CurrentCharacter%
    IniWrite, %AppMode%, %ConfigFile%, State, AppMode
    IniWrite, %soundsValue%, %ConfigFile%, Settings, SoundsEnabled
    IniWrite, %HotkeyScope%, %ConfigFile%, Settings, HotkeyScope
    IniWrite, %AutoLaunchExePath%, %ConfigFile%, Settings, AutoLaunchExe
    IniWrite, % (AutoShutdownEnabled ? 1 : 0), %ConfigFile%, Settings, AutoShutdownEnabled
    IniWrite, % (AutoLaunchEnabled ? 1 : 0), %ConfigFile%, Settings, AutoLaunchEnabled
}

GetGameHotkeyWindowSelector(executablePath := "") {
    global AutoLaunchExePath

    if (executablePath = "")
        executablePath := AutoLaunchExePath

    exeName := ""
    if (executablePath != "")
        SplitPath, executablePath, exeName, , exeExtension

    StringLower, exeExtension, exeExtension
    if (exeName = "" || exeExtension != "exe" || RegExMatch(exeName, "[\r\n\t]"))
        exeName := "GenshinImpact.exe"

    return "ahk_exe " . exeName
}

IsConfiguredGameWindowActive() {
    return !!WinActive(GetGameHotkeyWindowSelector())
}

GetManagedHotkeyWindowSelector() {
    global HotkeyScope

    if (HotkeyScope = "Everywhere")
        return ""

    return GetGameHotkeyWindowSelector()
}

IsManagedHotkeyScopeActive() {
    global HotkeyScope

    return (HotkeyScope = "Everywhere") || IsConfiguredGameWindowActive()
}

RefreshManagedHotkeyScope() {
    global TriggerKey, ComboToggleKey, CharacterToggleKey, AutoDialogueKey, InterfaceKey, RecorderHotkey, AutoLootKey
    global ManagedHotkeyWindowSelector

    if (TriggerKey = "" || ComboToggleKey = "" || CharacterToggleKey = "" || AutoDialogueKey = "" || InterfaceKey = "" || RecorderHotkey = "" || AutoLootKey = "") {
        ManagedHotkeyWindowSelector := GetManagedHotkeyWindowSelector()
        return true
    }

    DisableMacroSpecificHotkeys()
    keys := {Trigger: TriggerKey
        , ComboToggle: ComboToggleKey
        , CharacterToggle: CharacterToggleKey
        , AutoDialogue: AutoDialogueKey
        , Interface: InterfaceKey
        , Recorder: RecorderHotkey, AutoLoot: AutoLootKey}
    success := ApplyHotkeyConfiguration(keys, false, true)
    if (success)
        RefreshMacroSpecificHotkeys()
    return success
}



RunAutoLaunchApp(reportErrors := false) {
    global AutoLaunchExePath

    if (AutoLaunchExePath = "" || !FileExist(AutoLaunchExePath)) {
        if (!reportErrors)
            return false

        MsgBox, 64, Macro Manager, The game path is not configured.`nSelect the game executable now.
        return BrowseForAutoLaunchExe(true)
    }

    SplitPath, AutoLaunchExePath, exeName, exeDir, exeExtension
    StringLower, exeExtension, exeExtension
    if (exeExtension != "exe") {
        if (!reportErrors)
            return false

        MsgBox, 48, Macro Manager, The saved game path is not a valid executable.`nSelect the game executable again.
        return BrowseForAutoLaunchExe(true)
    }

    if (exeName != "") {
        Process, Exist, %exeName%
        if (ErrorLevel) {
            if (reportErrors)
                WebUI_SendError("The selected game is already running.")
            return false
        }
    }

    ; The short-lived host launcher applies Startup DLL settings for both
    ; manual and automatic starts, even before the main UI is ready.
    launcherPath := ResolveWebUIExePath()
    if (launcherPath = "") {
        WebUI_SendError("Build the UI host before starting the game.")
        return false
    }
    runTarget := """" . launcherPath . """ --launch-game """ . AutoLaunchExePath . """"
    Run, %runTarget%, %exeDir%, UseErrorLevel
    if (ErrorLevel) {
        if (reportErrors)
            WebUI_SendError("Unable to start the selected game.")
        return false
    }

    return true
}

BrowseForAutoLaunchExe(startAfterSelect := false) {
    global AutoLaunchExePath, ConfigFile

    FileSelectFile, selectedExe, 3,, Select the game executable, Executable (*.exe)
    if (ErrorLevel || selectedExe = "")
        return false

    SplitPath, selectedExe, selectedName, selectedDir, selectedExtension
    StringLower, selectedExtension, selectedExtension
    if (!FileExist(selectedExe) || selectedExtension != "exe") {
        WebUI_SendError("Select a valid executable file.")
        return false
    }

    previousPath := AutoLaunchExePath
    AutoLaunchExePath := selectedExe
    if (!RefreshManagedHotkeyScope()) {
        AutoLaunchExePath := previousPath
        WebUI_SendError("The game path was not saved because its hotkeys could not be rebound safely.")
        return false
    }

    IniWrite, %AutoLaunchExePath%, %ConfigFile%, Settings, AutoLaunchExe
    WebUI_SendState()

    if (startAfterSelect)
        return RunAutoLaunchApp(true)

    return true
}


ClearAutoLaunchExePath() {
    global AutoLaunchExePath, ConfigFile

    previousPath := AutoLaunchExePath
    AutoLaunchExePath := ""
    if (!RefreshManagedHotkeyScope()) {
        AutoLaunchExePath := previousPath
        WebUI_SendError("The game path could not be cleared because its hotkeys could not be rebound safely.")
        return false
    }

    IniWrite, %AutoLaunchExePath%, %ConfigFile%, Settings, AutoLaunchExe
    WebUI_SendState()
    ShowModeTooltip("Game executable cleared", 1100)
    return true
}

IsValidComboForCharacter(characterName, comboName) {
    combo := MacroCatalog_GetCombo(comboName)
    return IsObject(combo) && combo.character = characterName
}


GetDefaultComboForCharacter(characterName) {
    global CharacterCatalog
    if (!CharacterCatalog.HasKey(characterName))
        return ""
    combos := CharacterCatalog[characterName].combos
    if (combos.Length() < 1)
        return ""
    return combos[1].id
}


GetNextCombo(characterName, comboName) {
    global CharacterCatalog
    if (!CharacterCatalog.HasKey(characterName))
        return ""
    combos := CharacterCatalog[characterName].combos
    count := combos.Length()
    if (count < 1)
        return ""
    for index, combo in combos {
        if (combo.id = comboName) {
            nextIndex := index >= count ? 1 : index + 1
            return combos[nextIndex].id
        }
    }
    return combos[1].id
}

GetNextCharacter(characterName) {
    global CharacterOrder
    count := CharacterOrder.Length()
    if (count < 1)
        return ""
    for index, currentName in CharacterOrder {
        if (currentName = characterName) {
            nextIndex := index >= count ? 1 : index + 1
            return CharacterOrder[nextIndex]
        }
    }
    return CharacterOrder[1]
}


GetComboDisplay(comboName) {
    combo := MacroCatalog_GetCombo(comboName)
    if (!IsObject(combo))
        return comboName
    return combo.name
}


GetComboMenuLabel(comboName) {
    combo := MacroCatalog_GetCombo(comboName)
    if (!IsObject(combo))
        return comboName
    label := combo.name
    if (combo.tag != "")
        label .= " (" . combo.tag . ")"
    return label
}

MacroCatalog_FindComboIdByMenuLabel(characterName, menuLabel) {
    global CharacterCatalog
    if (!CharacterCatalog.HasKey(characterName))
        return ""
    for index, combo in CharacterCatalog[characterName].combos {
        if (GetComboMenuLabel(combo.id) = menuLabel)
            return combo.id
    }
    return ""
}


PlayFeedbackSound(name) {
    global SoundDir, SoundsEnabled

    if (!SoundsEnabled)
        return false

    wavPath := SoundDir . "\" . name . ".wav"
    mp3Path := SoundDir . "\" . name . ".mp3"

    if FileExist(wavPath) {
        flags := 0x00020003  ; SND_ASYNC | SND_NODEFAULT | SND_FILENAME
        if (A_IsUnicode)
            return !!DllCall("winmm\PlaySoundW", "WStr", wavPath, "Ptr", 0, "UInt", flags)
        return !!DllCall("winmm\PlaySoundA", "AStr", wavPath, "Ptr", 0, "UInt", flags)
    }

    if FileExist(mp3Path) {
        SoundPlay, %mp3Path%
        return !ErrorLevel
    }

    return false
}



GetSkipIconPath() {
    global IconDir

    skipIcon := IconDir . "\Skip.ico"
    if FileExist(skipIcon)
        return skipIcon

    lowerSkipIcon := IconDir . "\skip.ico"
    if FileExist(lowerSkipIcon)
        return lowerSkipIcon

    return IconDir . "\default.ico"
}


GetCharacterAssetPath(baseDir, characterName, extension) {
    candidates := []
    candidates.Push(characterName)

    compactName := StrReplace(characterName, " ", "")
    if (compactName != "" && compactName != characterName)
        candidates.Push(compactName)

    slugName := MacroCatalog_Slug(characterName)
    if (slugName != "" && slugName != characterName && slugName != compactName)
        candidates.Push(slugName)

    for index, candidateName in candidates {
        candidatePath := baseDir . "\" . candidateName . "." . extension
        if FileExist(candidatePath)
            return candidatePath
    }

    return ""
}


GetCharacterIconPath(characterName := "") {
    global IconDir, CurrentCharacter

    if (characterName = "")
        characterName := CurrentCharacter

    iconPath := GetCharacterAssetPath(IconDir, characterName, "ico")
    if (iconPath = "")
        iconPath := IconDir . "\default.ico"

    return iconPath
}


SetTrayIconByCharacter() {
    iconPath := GetCharacterIconPath()

    if FileExist(iconPath) {
        Menu, Tray, Icon, %iconPath%
    } else {
        Menu, Tray, Icon
    }
}



LoadHotkeySettings() {
    global ConfigFile

    IniRead, savedTrigger, %ConfigFile%, Settings, TriggerKey, XButton2
    IniRead, savedComboToggle, %ConfigFile%, Settings, ComboToggleKey, F10
    IniRead, savedCharacterToggle, %ConfigFile%, Settings, CharacterToggleKey, F9
    IniRead, savedAutoDialogue, %ConfigFile%, Settings, AutoDialogueKey, ERROR
    IniRead, savedInterface, %ConfigFile%, Settings, InterfaceKey, F11
    IniRead, savedRecorder, %ConfigFile%, Settings, RecorderHotkey, F7
    IniRead, savedAutoLoot, %ConfigFile%, Settings, AutoLootKey, ERROR
    if (savedAutoDialogue = "ERROR") {
        occupied := {}
        for index, existing in [savedTrigger, savedComboToggle, savedCharacterToggle, savedInterface, savedRecorder, savedAutoLoot]
            occupied[NormalizeHotkeyName(existing)] := true
        savedAutoDialogue := FindAvailableFallbackHotkey("F8", occupied)
    }
    if (savedAutoLoot = "ERROR") {
        ; Add the new role without resetting an existing user's F6 assignment.
        occupied := {}
        for index, existing in [savedTrigger, savedComboToggle, savedCharacterToggle, savedAutoDialogue, savedInterface, savedRecorder]
            occupied[NormalizeHotkeyName(existing)] := true
        savedAutoLoot := FindAvailableFallbackHotkey("F6", occupied)
    }

    resolved := ResolveHotkeyConfiguration(savedTrigger, savedComboToggle, savedCharacterToggle, savedAutoDialogue, savedInterface, savedRecorder, savedAutoLoot)

    if (!ApplyHotkeyConfiguration(resolved, true, false)) {
        defaults := GetDefaultHotkeyConfiguration()
        if (!ApplyHotkeyConfiguration(defaults, true, false)) {
            MsgBox, 16, Macro Manager, The application hotkeys could not be registered.
            ExitApp
        }
    }
}

SetupTrayMenu() {
    global CharacterToggleKey, AutoDialogueKey, CurrentCharacter, AppMode, HotkeyScope
    global CharacterCatalog, CharacterOrder

    Menu, Tray, NoStandard
    Menu, Tray, DeleteAll


    Menu, ModeMenu, Add, __init__, SelectDynamicCombo
    Menu, ModeMenu, DeleteAll
    if (CharacterCatalog.HasKey(CurrentCharacter)) {
        for index, combo in CharacterCatalog[CurrentCharacter].combos {
            comboLabel := GetComboMenuLabel(combo.id)
            Menu, ModeMenu, Add, %comboLabel%, SelectDynamicCombo
        }
    }

    Menu, CharacterMenu, Add, __init__, SelectDynamicCharacter
    Menu, CharacterMenu, DeleteAll
    for index, characterName in CharacterOrder
        Menu, CharacterMenu, Add, %characterName%, SelectDynamicCharacter

    scopeLabel := (HotkeyScope = "Everywhere") ? "Everywhere" : "Game only"
    statusLabel := "Character combos | " . scopeLabel
    Menu, Tray, Add, %statusLabel%, TrayNoOp
    Menu, Tray, Disable, %statusLabel%
    Menu, Tray, Add
    Menu, Tray, Add, Settings, ShowSettingsGui
    Menu, Tray, Default, Settings
    Menu, Tray, Click, 1
    Menu, Tray, Add, Select Character`t%CharacterToggleKey%, :CharacterMenu
    Menu, Tray, Add, Select Combo, :ModeMenu
    Menu, Tray, Add

    Menu, Tray, Add, Reset Hotkeys, ResetAllHotkeys
    Menu, Tray, Add
    Menu, Tray, Add, Reload, ReloadScript
    Menu, Tray, Add, Exit, ExitScript
    SetTrayIconByCharacter()
}



SetCharacter(characterName, showShortcutFeedback := false) {
    global CurrentCharacter, CurrentMacro, MacroRunning, ConfigFile

    if (MacroRunning) {
        if (showShortcutFeedback)
            ShowShortcutTooltip("Release the trigger before changing character", 1200)
        return false
    }

    if (!MacroCatalog_CharacterExists(characterName))
        return false

    if (CurrentCharacter != "" && IsValidComboForCharacter(CurrentCharacter, CurrentMacro))
        IniWrite, %CurrentMacro%, %ConfigFile%, LastCombo, %CurrentCharacter%

    CurrentCharacter := characterName
    IniRead, savedCombo, %ConfigFile%, LastCombo, %CurrentCharacter%,
    if (IsValidComboForCharacter(CurrentCharacter, savedCombo))
        CurrentMacro := savedCombo
    else
        CurrentMacro := GetDefaultComboForCharacter(CurrentCharacter)

    SaveRuntimeSettings()
    SetupTrayMenu()
    UpdateTrayText()

    PlayFeedbackSound("character")
    WebUI_SendState()
    if (showShortcutFeedback)
        ShowShortcutTooltip("Character: " . CurrentCharacter, 1000)
    return true
}



SetMode(modeName, showShortcutFeedback := false) {
    global CurrentMacro, CurrentCharacter, MacroRunning

    if (MacroRunning) {
        if (showShortcutFeedback)
            ShowShortcutTooltip("Release the trigger before changing combo", 1200)
        return false
    }

    if (!IsValidComboForCharacter(CurrentCharacter, modeName))
        return false

    CurrentMacro := modeName
    SaveRuntimeSettings()
    SetupTrayMenu()
    UpdateTrayText()
    PlayFeedbackSound("combo")
    WebUI_SendState()
    if (showShortcutFeedback)
        ShowShortcutTooltip("Combo: " . GetComboDisplay(CurrentMacro))
    return true
}

UseManagedHotkeyContext(selector := "__MANAGED__") {
    global ManagedHotkeyWindowSelector

    if (selector = "__MANAGED__")
        selector := ManagedHotkeyWindowSelector

    if (selector = "")
        Hotkey, IfWinActive
    else
        Hotkey, IfWinActive, %selector%
}

ClearManagedHotkeyContext() {
    Hotkey, IfWinActive
}



SetTriggerHotkey(newKey, save := true, validatePeers := true) {
    global TriggerKey, TriggerDownHotkey, TriggerUpHotkey, ConfigFile

    newKey := Trim(newKey)
    if (validatePeers) {
        if (!IsAllowedKeyForTarget(newKey, "Trigger"))
            return false
    } else if (!IsAllowedBasicHotkey(newKey)) {
        return false
    }

    oldDown := TriggerDownHotkey
    oldUp := TriggerUpHotkey
    oldKey := TriggerKey

    UseManagedHotkeyContext()

    if (oldDown != "") {
        Hotkey, %oldDown%, Off
        Hotkey, %oldUp%, Off
    }

    newDown := "$*" . newKey
    newUp := "$*" . newKey . " Up"

    try {
        Hotkey, %newDown%, Trigger_Down, On
        Hotkey, %newUp%, Trigger_Up, On
    } catch e {
        if (oldDown != "") {
            Hotkey, %oldDown%, Trigger_Down, On
            Hotkey, %oldUp%, Trigger_Up, On
        }
        TriggerKey := oldKey
        TriggerDownHotkey := oldDown
        TriggerUpHotkey := oldUp
        ClearManagedHotkeyContext()
        return false
    }

    ClearManagedHotkeyContext()

    TriggerKey := newKey
    TriggerDownHotkey := newDown
    TriggerUpHotkey := newUp

    if (save)
        IniWrite, %TriggerKey%, %ConfigFile%, Settings, TriggerKey

    return true
}

SetComboToggleHotkey(newKey, save := true, validatePeers := true) {
    global ComboToggleKey, ComboToggleHotkey, ConfigFile

    newKey := Trim(newKey)
    if (validatePeers) {
        if (!IsAllowedKeyForTarget(newKey, "ComboToggle"))
            return false
    } else if (!IsAllowedBasicHotkey(newKey)) {
        return false
    }

    oldHk := ComboToggleHotkey
    oldKey := ComboToggleKey

    UseManagedHotkeyContext()

    if (oldHk != "")
        Hotkey, %oldHk%, Off

    newHk := "$*" . newKey

    try {
        Hotkey, %newHk%, ToggleCombo, On
    } catch e {
        if (oldHk != "")
            Hotkey, %oldHk%, ToggleCombo, On
        ComboToggleKey := oldKey
        ComboToggleHotkey := oldHk
        ClearManagedHotkeyContext()
        return false
    }

    ClearManagedHotkeyContext()

    ComboToggleKey := newKey
    ComboToggleHotkey := newHk

    if (save)
        IniWrite, %ComboToggleKey%, %ConfigFile%, Settings, ComboToggleKey

    return true
}

SetCharacterToggleHotkey(newKey, save := true, validatePeers := true) {
    global CharacterToggleKey, CharacterToggleHotkey, ConfigFile

    newKey := Trim(newKey)
    if (validatePeers) {
        if (!IsAllowedKeyForTarget(newKey, "CharacterToggle"))
            return false
    } else if (!IsAllowedBasicHotkey(newKey)) {
        return false
    }

    oldHk := CharacterToggleHotkey
    oldKey := CharacterToggleKey

    UseManagedHotkeyContext()

    if (oldHk != "")
        Hotkey, %oldHk%, Off

    newHk := "$*" . newKey

    try {
        Hotkey, %newHk%, ToggleCharacter, On
    } catch e {
        if (oldHk != "")
            Hotkey, %oldHk%, ToggleCharacter, On
        CharacterToggleKey := oldKey
        CharacterToggleHotkey := oldHk
        ClearManagedHotkeyContext()
        return false
    }

    ClearManagedHotkeyContext()

    CharacterToggleKey := newKey
    CharacterToggleHotkey := newHk

    if (save)
        IniWrite, %CharacterToggleKey%, %ConfigFile%, Settings, CharacterToggleKey

    return true
}

SetAutoDialogueHotkey(newKey, save := true, validatePeers := true) {
    global AutoDialogueKey, AutoDialogueHotkey, ConfigFile

    newKey := Trim(newKey)
    if (validatePeers) {
        if (!IsAllowedKeyForTarget(newKey, "AutoDialogue"))
            return false
    } else if (!IsAllowedBasicHotkey(newKey)) {
        return false
    }

    oldHk := AutoDialogueHotkey
    oldKey := AutoDialogueKey

    ClearManagedHotkeyContext()

    if (oldHk != "")
        Hotkey, %oldHk%, Off

    newHk := "$*" . newKey

    try {
        Hotkey, %newHk%, ToggleAutoDialogue, On
    } catch e {
        if (oldHk != "")
            Hotkey, %oldHk%, ToggleAutoDialogue, On
        AutoDialogueKey := oldKey
        AutoDialogueHotkey := oldHk
        ClearManagedHotkeyContext()
        return false
    }

    ClearManagedHotkeyContext()

    AutoDialogueKey := newKey
    AutoDialogueHotkey := newHk

    if (save)
        IniWrite, %AutoDialogueKey%, %ConfigFile%, Settings, AutoDialogueKey

    return true
}

SetInterfaceHotkey(newKey, save := true, validatePeers := true) {
    global InterfaceKey, InterfaceHotkey, ConfigFile

    newKey := Trim(newKey)
    if (validatePeers) {
        if (!IsAllowedKeyForTarget(newKey, "Interface"))
            return false
    } else if (!IsAllowedBasicHotkey(newKey)) {
        return false
    }

    oldHk := InterfaceHotkey
    oldKey := InterfaceKey

    ; The interface shortcut stays global even when gameplay shortcuts are
    ; limited to the game window.
    ClearManagedHotkeyContext()
    if (oldHk != "")
        Hotkey, %oldHk%, Off

    newHk := "$*" . newKey
    try {
        Hotkey, %newHk%, ShowInterface, On
    } catch e {
        if (oldHk != "")
            Hotkey, %oldHk%, ShowInterface, On
        InterfaceKey := oldKey
        InterfaceHotkey := oldHk
        return false
    }

    InterfaceKey := newKey
    InterfaceHotkey := newHk
    if (save)
        IniWrite, %InterfaceKey%, %ConfigFile%, Settings, InterfaceKey
    return true
}

SetAutoLootHotkey(newKey, save := true, validatePeers := true) {
    global AutoLootKey, AutoLootHotkey, ConfigFile

    newKey := Trim(newKey)
    if (validatePeers) {
        if (!IsAllowedKeyForTarget(newKey, "AutoLoot"))
            return false
    } else if (!IsAllowedBasicHotkey(newKey)) {
        return false
    }

    oldHk := AutoLootHotkey
    oldKey := AutoLootKey

    ; The toggle stays global so it can always switch pickup off.
    ; The C# AutoLootService independently restricts all input to Genshin.
    ClearManagedHotkeyContext()
    if (oldHk != "")
        Hotkey, %oldHk%, Off

    newHk := "$*" . newKey
    try {
        Hotkey, %newHk%, ToggleAutoLoot, On
    } catch e {
        if (oldHk != "")
            Hotkey, %oldHk%, ToggleAutoLoot, On
        AutoLootKey := oldKey
        AutoLootHotkey := oldHk
        return false
    }

    AutoLootKey := newKey
    AutoLootHotkey := newHk
    if (save)
        IniWrite, %AutoLootKey%, %ConfigFile%, Settings, AutoLootKey
    return true
}

SetRecorderHotkey(newKey, save := true, validatePeers := true) {
    global RecorderHotkey, ConfigFile

    newKey := Trim(newKey)
    if (validatePeers) {
        if (!IsAllowedKeyForTarget(newKey, "Recorder"))
            return false
    } else if (!IsAllowedBasicHotkey(newKey)) {
        return false
    }

    RecorderHotkey := newKey
    if (save)
        IniWrite, %RecorderHotkey%, %ConfigFile%, Settings, RecorderHotkey
    return true
}

GetDefaultHotkeyConfiguration() {
    return {Trigger: "XButton2", ComboToggle: "F10", CharacterToggle: "F9", AutoDialogue: "F8", Interface: "F11", Recorder: "F7", AutoLoot: "F6"}
}

NormalizeHotkeyName(keyName) {
    keyName := Trim(keyName)
    StringLower, lowerKey, keyName
    return lowerKey
}

IsAllowedBasicHotkey(keyName) {
    keyName := Trim(keyName)
    if (keyName = "" || keyName = "ERROR")
        return false

    lowerKey := NormalizeHotkeyName(keyName)

    ; These keys are used directly by gameplay or macro input and must not be
    ; captured globally by an application shortcut. Keep WASD complete.
    reserved := "|lbutton|rbutton|q|w|e|a|s|d|f|shift|lshift|rshift|wheelup|wheeldown|wheelleft|wheelright|"
    if InStr(reserved, "|" . lowerKey . "|")
        return false

    return true
}

IsAllowedKeyForTarget(keyName, target) {
    global TriggerKey, ComboToggleKey, CharacterToggleKey, AutoDialogueKey, InterfaceKey, RecorderHotkey, AutoLootKey

    if (target != "Trigger" && target != "ComboToggle" && target != "CharacterToggle" && target != "AutoDialogue" && target != "Interface" && target != "Recorder" && target != "AutoLoot")
        return false

    if (!IsAllowedBasicHotkey(keyName))
        return false

    lowerKey := NormalizeHotkeyName(keyName)
    lowerTrigger := NormalizeHotkeyName(TriggerKey)
    lowerCombo := NormalizeHotkeyName(ComboToggleKey)
    lowerCharacter := NormalizeHotkeyName(CharacterToggleKey)
    lowerDialogue := NormalizeHotkeyName(AutoDialogueKey)
    lowerInterface := NormalizeHotkeyName(InterfaceKey)
    lowerRecorder := NormalizeHotkeyName(RecorderHotkey)
    lowerAutoLoot := NormalizeHotkeyName(AutoLootKey)

    if (target != "Trigger" && lowerKey = lowerTrigger)
        return false
    if (target != "ComboToggle" && lowerKey = lowerCombo)
        return false
    if (target != "CharacterToggle" && lowerKey = lowerCharacter)
        return false
    if (target != "AutoDialogue" && lowerKey = lowerDialogue)
        return false
    if (target != "Interface" && lowerKey = lowerInterface)
        return false
    if (target != "Recorder" && lowerKey = lowerRecorder)
        return false
    if (target != "AutoLoot" && lowerKey = lowerAutoLoot)
        return false

    if (MacroSpecificTrigger_KeyInUse(lowerKey))
        return false

    return true
}

IsValidHotkeyConfiguration(keys) {
    if (!IsObject(keys))
        return false

    used := {}
    order := ["Trigger", "ComboToggle", "CharacterToggle", "AutoDialogue", "Interface", "Recorder", "AutoLoot"]

    for index, target in order {
        keyName := keys[target]
        if (!IsAllowedBasicHotkey(keyName) || MacroSpecificTrigger_KeyInUse(keyName))
            return false

        normalized := NormalizeHotkeyName(keyName)
        if (used.HasKey(normalized))
            return false

        used[normalized] := true
    }

    return true
}

FindAvailableFallbackHotkey(preferredKey, used) {
    candidates := [preferredKey, "XButton2", "XButton1"
        , "F24", "F23", "F22", "F21", "F20", "F19", "F18", "F17", "F16", "F15", "F14", "F13"
        , "F12", "F11", "F10", "F9", "F8", "F7", "F6", "F5", "F4", "F3", "F2", "F1"
        , "Tab", "CapsLock", "Backspace", "Enter", "Insert", "Delete", "Home", "End", "PgUp", "PgDn"
        , "Up", "Down", "Left", "Right", "Space", "B", "C", "G", "H", "I", "J", "K", "L", "M", "N", "O", "P", "R", "T", "U", "V", "X", "Y", "Z"]

    for index, candidate in candidates {
        normalized := NormalizeHotkeyName(candidate)
        if (IsAllowedBasicHotkey(candidate) && !used.HasKey(normalized) && !MacroSpecificTrigger_KeyInUse(candidate))
            return candidate
    }

    return ""
}

ResolveHotkeyConfiguration(savedTrigger, savedComboToggle, savedCharacterToggle, savedAutoDialogue, savedInterface, savedRecorder, savedAutoLoot) {
    defaults := GetDefaultHotkeyConfiguration()
    keys := {Trigger: Trim(savedTrigger), ComboToggle: Trim(savedComboToggle), CharacterToggle: Trim(savedCharacterToggle), AutoDialogue: Trim(savedAutoDialogue), Interface: Trim(savedInterface), Recorder: Trim(savedRecorder), AutoLoot: Trim(savedAutoLoot)}
    order := ["Trigger", "ComboToggle", "CharacterToggle", "AutoDialogue", "Interface", "Recorder", "AutoLoot"]
    counts := {}

    ; Replace individually invalid values before duplicate analysis.
    for index, target in order {
        if (!IsAllowedBasicHotkey(keys[target]))
            keys[target] := defaults[target]

        normalized := NormalizeHotkeyName(keys[target])
        counts[normalized] := counts.HasKey(normalized) ? counts[normalized] + 1 : 1
    }

    ; A duplicated saved value is ambiguous. Reset every role in that
    ; collision to its own default instead of silently allowing one to win.
    for index, target in order {
        normalized := NormalizeHotkeyName(keys[target])
        if (counts[normalized] > 1)
            keys[target] := defaults[target]
    }

    ; Defaults can still collide with a valid custom assignment. Resolve any
    ; remaining collision deterministically from a safe fallback pool.
    used := {}
    for index, target in order {
        candidate := keys[target]
        normalized := NormalizeHotkeyName(candidate)

        if (!IsAllowedBasicHotkey(candidate) || used.HasKey(normalized) || MacroSpecificTrigger_KeyInUse(candidate))
            candidate := FindAvailableFallbackHotkey(defaults[target], used)

        if (candidate = "")
            return defaults

        keys[target] := candidate
        used[NormalizeHotkeyName(candidate)] := true
    }

    return keys
}

SaveHotkeyConfiguration(keys) {
    global ConfigFile

    IniWrite, % keys.Trigger, %ConfigFile%, Settings, TriggerKey
    IniWrite, % keys.ComboToggle, %ConfigFile%, Settings, ComboToggleKey
    IniWrite, % keys.CharacterToggle, %ConfigFile%, Settings, CharacterToggleKey
    IniWrite, % keys.AutoDialogue, %ConfigFile%, Settings, AutoDialogueKey
    IniWrite, % keys.Interface, %ConfigFile%, Settings, InterfaceKey
    IniWrite, % keys.Recorder, %ConfigFile%, Settings, RecorderHotkey
    IniWrite, % keys.AutoLoot, %ConfigFile%, Settings, AutoLootKey
}

ClearManagedHotkeyState() {
    global TriggerKey, TriggerDownHotkey, TriggerUpHotkey
    global ComboToggleKey, ComboToggleHotkey
    global CharacterToggleKey, CharacterToggleHotkey
    global AutoDialogueKey, AutoDialogueHotkey
    global InterfaceKey, InterfaceHotkey
    global RecorderHotkey, AutoLootKey, AutoLootHotkey

    TriggerKey := ""
    TriggerDownHotkey := ""
    TriggerUpHotkey := ""
    ComboToggleKey := ""
    ComboToggleHotkey := ""
    CharacterToggleKey := ""
    CharacterToggleHotkey := ""
    AutoDialogueKey := ""
    AutoDialogueHotkey := ""
    InterfaceKey := ""
    InterfaceHotkey := ""
    RecorderHotkey := ""
    AutoLootKey := ""
    AutoLootHotkey := ""
}

ApplyHotkeyConfiguration(keys, save := true, restoreOnFailure := true) {
    global TriggerKey, ComboToggleKey, CharacterToggleKey, AutoDialogueKey, InterfaceKey, RecorderHotkey, AutoLootKey
    global ManagedHotkeyWindowSelector

    if (!IsValidHotkeyConfiguration(keys))
        return false

    previous := {Trigger: TriggerKey, ComboToggle: ComboToggleKey, CharacterToggle: CharacterToggleKey, AutoDialogue: AutoDialogueKey, Interface: InterfaceKey, Recorder: RecorderHotkey, AutoLoot: AutoLootKey}
    previousSelector := ManagedHotkeyWindowSelector

    DisableAllManagedHotkeys()
    ClearManagedHotkeyState()
    ManagedHotkeyWindowSelector := GetManagedHotkeyWindowSelector()

    success := SetTriggerHotkey(keys.Trigger, false, false) && SetComboToggleHotkey(keys.ComboToggle, false, false) && SetCharacterToggleHotkey(keys.CharacterToggle, false, false) && SetAutoDialogueHotkey(keys.AutoDialogue, false, false) && SetInterfaceHotkey(keys.Interface, false, false) && SetRecorderHotkey(keys.Recorder, false, false) && SetAutoLootHotkey(keys.AutoLoot, false, false)

    if (success) {
        if (save)
            SaveHotkeyConfiguration(keys)
        return true
    }

    DisableAllManagedHotkeys()
    ClearManagedHotkeyState()

    if (restoreOnFailure && IsValidHotkeyConfiguration(previous)) {
        ManagedHotkeyWindowSelector := previousSelector
        SetTriggerHotkey(previous.Trigger, false, false)
        SetComboToggleHotkey(previous.ComboToggle, false, false)
        SetCharacterToggleHotkey(previous.CharacterToggle, false, false)
        SetAutoDialogueHotkey(previous.AutoDialogue, false, false)
        SetInterfaceHotkey(previous.Interface, false, false)
        SetRecorderHotkey(previous.Recorder, false, false)
        SetAutoLootHotkey(previous.AutoLoot, false, false)
    } else {
        ManagedHotkeyWindowSelector := previousSelector
    }

    return false
}

SetHotkeyScope(scopeName) {
    global HotkeyScope, MacroRunning

    scopeName := Trim(scopeName)
    if (scopeName != "GameOnly" && scopeName != "Everywhere") {
        WebUI_SendError("Choose either Game only or Everywhere.")
        return false
    }

    if (MacroRunning) {
        WebUI_SendError("Release the trigger before changing hotkey scope.")
        return false
    }

    if (HotkeyScope = scopeName) {
        WebUI_SendState()
        return true
    }

    previousScope := HotkeyScope
    HotkeyScope := scopeName
    if (!RefreshManagedHotkeyScope()) {
        HotkeyScope := previousScope
        RefreshManagedHotkeyScope()
        WebUI_SendError("The hotkey scope could not be changed safely.")
        return false
    }

    SaveRuntimeSettings()
    SetupTrayMenu()
    UpdateTrayText()
    WebUI_SendState()
    scopeLabel := (HotkeyScope = "Everywhere") ? "Everywhere" : "Game only"
    ShowModeTooltip("Hotkeys: " . scopeLabel, 1000)
    return true
}

DisableAllManagedHotkeys() {
    global TriggerDownHotkey, TriggerUpHotkey
    global ComboToggleHotkey, CharacterToggleHotkey, AutoDialogueHotkey
    global InterfaceHotkey, AutoLootHotkey

    UseManagedHotkeyContext()

    if (TriggerDownHotkey != "") {
        Hotkey, %TriggerDownHotkey%, Off
        if (TriggerUpHotkey != "")
            Hotkey, %TriggerUpHotkey%, Off
    }

    if (ComboToggleHotkey != "")
        Hotkey, %ComboToggleHotkey%, Off

    if (CharacterToggleHotkey != "")
        Hotkey, %CharacterToggleHotkey%, Off

    ClearManagedHotkeyContext()

    if (AutoDialogueHotkey != "")
        Hotkey, %AutoDialogueHotkey%, Off

    if (InterfaceHotkey != "")
        Hotkey, %InterfaceHotkey%, Off
    if (AutoLootHotkey != "")
        Hotkey, %AutoLootHotkey%, Off
}


ResetHotkeysToDefault() {
    global MacroRunning

    if (MacroRunning) {
        ShowModeTooltip("Release the trigger before resetting hotkeys", 1200)
        return
    }

    defaults := GetDefaultHotkeyConfiguration()
    defaults := ResolveHotkeyConfiguration(defaults.Trigger, defaults.ComboToggle, defaults.CharacterToggle, defaults.AutoDialogue, defaults.Interface, defaults.Recorder, defaults.AutoLoot)
    if (!ApplyHotkeyConfiguration(defaults, true, true)) {
        ShowModeTooltip("Hotkeys could not be reset", 1500)
        return
    }

    SetupTrayMenu()
    UpdateTrayText()
    WebUI_SendState()
    ShowModeTooltip("Hotkeys reset to default", 1500)
}

UpdateTrayText() {
    global CurrentCharacter, CurrentMacro, AppMode, TriggerKey, HotkeyScope
    global CharacterCatalog, CharacterOrder

    if (CharacterCatalog.HasKey(CurrentCharacter)) {
        for index, combo in CharacterCatalog[CurrentCharacter].combos {
            comboLabel := GetComboMenuLabel(combo.id)
            Menu, ModeMenu, Uncheck, %comboLabel%
        }
        currentComboLabel := GetComboMenuLabel(CurrentMacro)
        ; A newly enabled character can legitimately have no macros yet. AutoHotkey's
        ; Menu command rejects a blank item name, so leave the menu unchecked until
        ; the first combo is created or imported for that character.
        if (currentComboLabel != "")
            Menu, ModeMenu, Check, %currentComboLabel%
    }

    for index, characterName in CharacterOrder
        Menu, CharacterMenu, Uncheck, %characterName%
    Menu, CharacterMenu, Check, %CurrentCharacter%

    scopeLabel := (HotkeyScope = "Everywhere") ? "Everywhere" : "Game only"
    trayTip := "Character combos" . "`nHotkeys: " . scopeLabel . "`nTrigger: " . TriggerKey
    trayTip .= "`nCharacter: " . CurrentCharacter . "`nCombo: " . GetComboDisplay(CurrentMacro)
    Menu, Tray, Tip, %trayTip%
    SetTrayIconByCharacter()
}



ToggleSoundsEnabled() {
    global SoundsEnabled, ConfigFile

    if (SoundsEnabled) {
        PlayFeedbackSound("off")
        SoundsEnabled := false
    } else {
        SoundsEnabled := true
        PlayFeedbackSound("on")
    }

    soundsValue := SoundsEnabled ? 1 : 0
    IniWrite, %soundsValue%, %ConfigFile%, Settings, SoundsEnabled
    WebUI_SendState()
    ShowModeTooltip("Sounds: " . (SoundsEnabled ? "ON" : "OFF"), 900)
}

F_Down() {
    global FState
    DllCall("keybd_event", "UChar", 0x46, "UChar", 0x21, "UInt", 0, "UPtr", 0)
    FState := true
}

F_Up() {
    global FState
    DllCall("keybd_event", "UChar", 0x46, "UChar", 0x21, "UInt", 2, "UPtr", 0)
    FState := false
}


QpcMs() {
    static freq := 0
    local counter

    if (!freq)
        DllCall("QueryPerformanceFrequency", "Int64*", freq)

    DllCall("QueryPerformanceCounter", "Int64*", counter)
    return (counter * 1000.0 / freq)
}


ReleaseAll() {
    global LState, RState, QState, FState, EState, WState, ShiftState, AState, DState

    DllCall("mouse_event", "UInt", 0x0010, "UInt", 0, "UInt", 0, "UInt", 0, "UPtr", 0)
    DllCall("mouse_event", "UInt", 0x0004, "UInt", 0, "UInt", 0, "UInt", 0, "UPtr", 0)
    DllCall("keybd_event", "UChar", 0x51, "UChar", 0x10, "UInt", 2, "UPtr", 0)
    DllCall("keybd_event", "UChar", 0x46, "UChar", 0x21, "UInt", 2, "UPtr", 0)
    DllCall("keybd_event", "UChar", 0x45, "UChar", 0x12, "UInt", 2, "UPtr", 0)
    DllCall("keybd_event", "UChar", 0x57, "UChar", 0x11, "UInt", 2, "UPtr", 0)
    DllCall("keybd_event", "UChar", 0x10, "UChar", 0x2A, "UInt", 2, "UPtr", 0)
    DllCall("keybd_event", "UChar", 0x41, "UChar", 0x1E, "UInt", 2, "UPtr", 0)
    DllCall("keybd_event", "UChar", 0x44, "UChar", 0x20, "UInt", 2, "UPtr", 0)
    SendInput, {LButton up}{RButton up}{MButton up}{Q up}{E up}{R up}{F up}{W up}{A up}{S up}{D up}{Shift up}{Space up}{1 up}{2 up}{3 up}{4 up}{5 up}
    Sleep, 5
    DllCall("mouse_event", "UInt", 0x0010, "UInt", 0, "UInt", 0, "UInt", 0, "UPtr", 0)
    DllCall("mouse_event", "UInt", 0x0004, "UInt", 0, "UInt", 0, "UInt", 0, "UPtr", 0)
    DllCall("keybd_event", "UChar", 0x51, "UChar", 0x10, "UInt", 2, "UPtr", 0)
    DllCall("keybd_event", "UChar", 0x46, "UChar", 0x21, "UInt", 2, "UPtr", 0)
    DllCall("keybd_event", "UChar", 0x45, "UChar", 0x12, "UInt", 2, "UPtr", 0)
    DllCall("keybd_event", "UChar", 0x57, "UChar", 0x11, "UInt", 2, "UPtr", 0)
    DllCall("keybd_event", "UChar", 0x10, "UChar", 0x2A, "UInt", 2, "UPtr", 0)
    DllCall("keybd_event", "UChar", 0x41, "UChar", 0x1E, "UInt", 2, "UPtr", 0)
    DllCall("keybd_event", "UChar", 0x44, "UChar", 0x20, "UInt", 2, "UPtr", 0)
    SendInput, {LButton up}{RButton up}{MButton up}{Q up}{E up}{R up}{F up}{W up}{A up}{S up}{D up}{Shift up}{Space up}{1 up}{2 up}{3 up}{4 up}{5 up}

    LState := false
    RState := false
    QState := false
    FState := false
    EState := false
    WState := false
    ShiftState := false
    AState := false
    DState := false
}

StartTimerResolution() {
    global TimerResolutionOn, PerformanceModeOn

    if (!TimerResolutionOn) {
        DllCall("winmm\timeBeginPeriod", "UInt", 1)
        TimerResolutionOn := true
    }

    if (!PerformanceModeOn) {
        Process, Priority,, High
        PerformanceModeOn := true
    }
}

StopTimerResolution() {
    global TimerResolutionOn, PerformanceModeOn

    if (TimerResolutionOn) {
        DllCall("winmm\timeEndPeriod", "UInt", 1)
        TimerResolutionOn := false
    }

    if (PerformanceModeOn) {
        Process, Priority,, AboveNormal
        PerformanceModeOn := false
    }
}



ShowModeTooltip(text, duration := 1200) {
    ; Interface, tray-menu, and legacy-GUI changes use toast/state feedback.
    ; Cursor tooltips are reserved for actual keyboard/mouse shortcuts.
    return
}


ShowShortcutTooltip(text, duration := 1200) {
    if (!TooltipsEnabled)
        return
    SetTimer, HideTooltip, Off
    MouseGetPos, mx, my
    tx := mx + 18
    ty := my + 18
    ToolTip, %text%, %tx%, %ty%
    timerMs := -1 * duration
    SetTimer, HideTooltip, %timerMs%
}

HideTooltip:
    ToolTip
return

CleanupOnExit:
    AutoLoot_SetEnabled(false, false)
    MacroPreview_Stop(false)
    StopActiveMacroProcess()
    WebUI_SendMessage("type=engineClosing")
    SaveRuntimeSettings()
    ReleaseAll()
    StopTimerResolution()
ExitApp

; Auto Loot is opt-in for this engine session. No game memory is accessed.
ToggleAutoLoot:
    AutoLoot_SetEnabled(!AutoLootEnabled)
    ShowShortcutTooltip(AutoLootReady ? "Auto Loot: " . (AutoLootEnabled ? "ON" : "OFF") : "Calibrate Auto Loot first", 900)
    lootToggleHeldKey := AutoLootKey
    KeyWait, %lootToggleHeldKey%
return

AutoLoot_SetEnabled(enabled, notify := true) {
    global AutoDialogueEnabled, AutoLootEnabled, AutoLootEpoch
    global AutoLootReady
    desired := enabled ? true : false
    if (desired && !AutoLootReady) {
        ShowModeTooltip("Calibrate Auto Loot first", 1200)
        return
    }
    if (AutoLootEnabled = desired) {
        if (notify)
            WebUI_SendState()
        return
    }
    Critical
    AutoLootEnabled := desired
    AutoLootEpoch += 1
    ; Visual capture and FASTLOOT playback are owned by the C# UI host.
    Critical, Off
    if (notify) {
        PlayFeedbackSound(AutoLootEnabled ? "on" : "off")
        WebUI_SendState()
        ShowModeTooltip("Auto Loot: " . (AutoLootEnabled ? "ON" : "OFF"), 900)
    }
}

; Application exit is enabled by default; never shuts down Windows. Both regional clients count.
AutoShutdownWatchTick:
    AutoShutdown_Check()
return

AutoShutdown_SetEnabled(enabled) {
    global AutoShutdownEnabled, AutoShutdownGameSeen, AutoShutdownMissingSince, ConfigFile
    AutoShutdownEnabled := enabled
    AutoShutdownGameSeen := false
    AutoShutdownMissingSince := 0
    IniWrite, % (enabled ? 1 : 0), %ConfigFile%, Settings, AutoShutdownEnabled
    AutoShutdown_Check()
    WebUI_SendState()
}

AutoShutdown_Check() {
    global AutoShutdownEnabled, AutoShutdownGameSeen, AutoShutdownMissingSince
    if (!AutoShutdownEnabled)
        return
    Process, Exist, GenshinImpact.exe
    gamePid := ErrorLevel
    Process, Exist, YuanShen.exe
    if (gamePid || ErrorLevel) {
        AutoShutdownGameSeen := true
        AutoShutdownMissingSince := 0
        return
    }
    if (!AutoShutdownGameSeen)
        return
    now := DllCall("GetTickCount64", "Int64")
    if (!AutoShutdownMissingSince) {
        AutoShutdownMissingSince := now
        return
    }
    ; Require continuous absence, allowing a brief process restart.
    if (now - AutoShutdownMissingSince >= 3000)
        ExitApp
}

AutoDialogue_SetEnabled(enabled) {
    global AutoDialogueEnabled, AutoDialogueReady
    if (enabled && !AutoDialogueReady) {
        ShowModeTooltip("Calibrate Auto Dialogue first", 1200)
        return
    }
    enabled := enabled ? true : false
    if (AutoDialogueEnabled = enabled)
        return
    AutoDialogueEnabled := enabled
    WebUI_SendState()
    PlayFeedbackSound(enabled ? "on" : "off")
    ShowModeTooltip("Auto Dialogue: " . (enabled ? "ON" : "OFF"), 900)
}

Automation_SetReady(loot, dialogue) {
    global AutoLootReady, AutoDialogueReady, AutoLootEnabled, AutoDialogueEnabled
    AutoLootReady := loot
    AutoDialogueReady := dialogue
    if (!loot && AutoLootEnabled)
        AutoLoot_SetEnabled(false)
    if (!dialogue && AutoDialogueEnabled)
        AutoDialogue_SetEnabled(false)
}
