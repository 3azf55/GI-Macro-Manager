; Macro Manager export
; Character: Xiao
; Macro: N1J
; Tooltip: High Plunge
; Tag:
; Execution mode: AutoExecute
; Source: Xiao N1JHighPlunge.amc
; AMC SHA256: 7ed47ff4851fe123456be75970636f62b689897981ba16e90cfc649ccc080257
; Exact AMC control flow: commands 1-4 once, then commands 5-16 repeat.
; USB HID key 44 (0x2C) = Space, not Windows scan code 44.
; Prelude: 185 ms. Repeating section: 283 ms. First pass: 468 ms.
; Start after Xiao's burst. GI Macro Manager owns trigger/focus cancellation.
; No trigger is reassigned; the manager passes its configured trigger as argv[1].

#NoEnv
#NoTrayIcon
#SingleInstance Force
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
Process, Priority,, High
SetWorkingDir, %A_ScriptDir%

global N1JSpaceHeld := false
global N1JLeftHeld := false
global N1JTimerResolutionOn := false

; This is a manager-launched macro, not an independent global hotkey script.
if !(IsObject(A_Args) && A_Args.Length() >= 1 && A_Args[1] != "")
    ExitApp

OnExit("CleanupN1J")
StartTimerResolution()
try {
    Run_Xiao_N1J()
} finally {
    CleanupN1J()
}
ExitApp

Run_Xiao_N1J() {
    Space_Down()
    if (!PreciseSleep(30))
        return
    Space_Up()
    if (!PreciseSleep(155))
        return

    ; AMC Goto 5 targets the first LeftDown, not the initial Space press.
    while (ShouldContinue()) {
        L_Down()
        if (!PreciseSleep(30))
            return
        L_Up()
        if (!PreciseSleep(30))
            return
        L_Down()
        if (!PreciseSleep(8))
            return
        L_Up()
        if (!PreciseSleep(30))
            return
        Space_Down()
        if (!PreciseSleep(30))
            return
        Space_Up()
        if (!PreciseSleep(155))
            return
    }
}

ShouldContinue() {
    ; The parent engine monitors the physical trigger and foreground game.
    ; Do not test GetKeyState here: the parent's suppressed trigger is not
    ; reliably visible as physical input to a separate child process.
    return true
}

QpcMs() {
    static frequency := 0
    local counter
    if (!frequency)
        DllCall("QueryPerformanceFrequency", "Int64*", frequency)
    DllCall("QueryPerformanceCounter", "Int64*", counter)
    return counter * 1000.0 / frequency
}

PreciseSleep(milliseconds) {
    local target, remaining, sleepMs
    target := QpcMs() + milliseconds
    while (ShouldContinue()) {
        remaining := target - QpcMs()
        if (remaining <= 0)
            return true
        if (remaining > 8) {
            sleepMs := Min(5, Floor(remaining - 3))
            DllCall("Sleep", "UInt", sleepMs)
        } else if (remaining > 1.4) {
            DllCall("Sleep", "UInt", 1)
        } else {
            DllCall("SwitchToThread")
        }
    }
    return false
}

Space_Down() {
    global N1JSpaceHeld
    N1JSpaceHeld := true
    DllCall("keybd_event", "UChar", 0x20, "UChar", 0x39, "UInt", 0, "UPtr", 0)
}

Space_Up() {
    global N1JSpaceHeld
    DllCall("keybd_event", "UChar", 0x20, "UChar", 0x39, "UInt", 2, "UPtr", 0)
    N1JSpaceHeld := false
}

L_Down() {
    global N1JLeftHeld
    N1JLeftHeld := true
    DllCall("mouse_event", "UInt", 0x0002, "UInt", 0, "UInt", 0, "UInt", 0, "UPtr", 0)
}

L_Up() {
    global N1JLeftHeld
    DllCall("mouse_event", "UInt", 0x0004, "UInt", 0, "UInt", 0, "UInt", 0, "UPtr", 0)
    N1JLeftHeld := false
}

StartTimerResolution() {
    global N1JTimerResolutionOn
    if (!N1JTimerResolutionOn)
        N1JTimerResolutionOn := DllCall("winmm\timeBeginPeriod", "UInt", 1) = 0
}

CleanupN1J(exitReason := "", exitCode := 0) {
    global N1JSpaceHeld, N1JLeftHeld, N1JTimerResolutionOn
    ; Release only inputs actually held by this macro; no unrelated RButton-up.
    if (N1JLeftHeld)
        L_Up()
    if (N1JSpaceHeld)
        Space_Up()
    if (N1JTimerResolutionOn) {
        DllCall("winmm\timeEndPeriod", "UInt", 1)
        N1JTimerResolutionOn := false
    }
    return 0
}
