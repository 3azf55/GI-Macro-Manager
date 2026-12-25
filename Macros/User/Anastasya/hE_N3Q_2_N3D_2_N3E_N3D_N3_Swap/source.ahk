; Macro Manager export
; UMM Metadata Version: 2
; Character: Nefer
; Macro: hE N3Q 2[N3D] 2[N3E] N3D N3 Swap
; Description: 12.5 sec
; Tooltip: 12.5 sec
; Tags: 90 FPS, TESTING
; Tag: 90 FPS, TESTING
; Execution mode: AutoExecute
; Detected trigger: 
; Macro trigger: 
; Exported: 20261219115810 UTC

; Macro Manager export
; Name: Anastasya 7N3 2E - 12.5 seconds
; Description: hE N3Q N3D N3D N3E N3E N3D N3 Swap
; Tags: 60 FPS, TESTING
; Execution mode: AutoExecute
; Source: x3xNgzYw0mU, 60 FPS DS4 overlay.
; R2 -> LButton, Square -> E, Triangle -> Q, R1 -> Shift, D-pad Right -> party slot 2.
; One cycle. Macro Manager owns the trigger and cancellation.

#Requires AutoHotkey v1.1.33+
#NoEnv
Process, Priority,, AboveNormal

; GI Macro Manager passes the configured Trigger as the first argument.
if (A_Args.Length() && A_Args[1] != "")
    RunAnastasyaCombo()
ExitApp

RunAnastasyaCombo() {
    swapKey := "2" ; Set to "1", "3", or "4" if Odette is in another party slot.
    gameWindow := WinExist("A")
    WinGet, processName, ProcessName, ahk_id %gameWindow%
    if (processName != "GenshinImpact.exe" && processName != "YuanShen.exe")
        return

    schedule := AnastasyaSchedule(swapKey)
    held := {}
    timerRaised := (DllCall("winmm\timeBeginPeriod", "UInt", 1) = 0)
    ; One high-resolution timer per run. Older Windows builds fall back to Sleep.
    wakeTimer := DllCall("CreateWaitableTimerExW", "Ptr", 0, "Ptr", 0, "UInt", 2, "UInt", 0x100002, "Ptr")
    try {
        start := AnastasyaClockMs()
        for _, event in schedule {
            if (!AnastasyaWaitUntil(start + event[1] * 1000 / 60, gameWindow, wakeTimer))
                return
            key := event[2]
            if (event[3]) {
                held[key] := true
                SendInput % "{" . key . " down}"
            } else {
                SendInput % "{" . key . " up}"
                held.Delete(key)
            }
        }
        AnastasyaWaitUntil(start + 12500, gameWindow, wakeTimer)
    } finally {
        if (wakeTimer)
            DllCall("CloseHandle", "Ptr", wakeTimer)
        for key in held
            SendInput % "{" . key . " up}"
        if (timerRaised)
            DllCall("winmm\timeEndPeriod", "UInt", 1)
    }
}

AnastasyaClockMs() {
    static frequency := 0
    if (!frequency)
        DllCall("QueryPerformanceFrequency", "Int64*", frequency)
    DllCall("QueryPerformanceCounter", "Int64*", counter)
    return counter * 1000.0 / frequency
}

AnastasyaWaitUntil(deadline, gameWindow, wakeTimer) {
    ; Absolute QPC deadlines keep the event table independent of wake-up jitter.
    while (WinActive("ahk_id " . gameWindow)) {
        remaining := deadline - AnastasyaClockMs()
        if (remaining <= 0)
            return true
        if (wakeTimer && remaining > 0.95) {
            ; Relative 100 ns units. Check for cancellation at least every 5 ms.
            due := -Round(Min(5, remaining - 0.75) * 10000)
            if (DllCall("SetWaitableTimer", "Ptr", wakeTimer, "Int64*", due, "Int", 0
                , "Ptr", 0, "Ptr", 0, "Int", false)
                && DllCall("WaitForSingleObject", "Ptr", wakeTimer, "UInt", 7, "UInt") = 0)
                continue
            wakeTimer := 0
        }
        if (!wakeTimer && remaining > 1.65) {
            DllCall("Sleep", "UInt", Min(4, Floor(remaining - 0.5)))
            continue
        }
        while (AnastasyaClockMs() < deadline) {
            DllCall("SwitchToThread")
        }
        return WinActive("ahk_id " . gameWindow)
    }
    return false
}

AnastasyaSchedule(swapKey := "2") {
    ; Triplets are start frame, release frame, and PC input. Frame 0 is hE down.
    ; Source frames 339, 445, and 744 each advance the remaining timeline by two frames.
    ; All recorded hold durations and the last N3-to-Swap interval are preserved.
    presses := [[0, 45, "E"] ; hE
        , [48, 49, "LButton"], [51, 52, "LButton"], [53, 55, "LButton"] ; N1.1
        , [67, 68, "LButton"], [69, 72, "LButton"] ; N1.2
        , [88, 89, "LButton"], [90, 92, "LButton"], [93, 95, "LButton"] ; N1.3
        , [115, 119, "Q"] ; Q
        , [224, 225, "LButton"], [228, 229, "LButton"], [230, 232, "LButton"] ; N2.1
        , [242, 243, "LButton"], [244, 245, "LButton"], [247, 248, "LButton"] ; N2.2
        , [268, 269, "LButton"], [270, 272, "LButton"], [273, 274, "LButton"] ; N2.3
        , [290, 292, "Shift"] ; D1
        , [296, 311, "LButton"] ; N3.1
        , [320, 321, "LButton"], [322, 324, "LButton"], [325, 328, "LButton"] ; N3.2
        , [346, 347, "LButton"], [348, 349, "LButton"], [351, 352, "LButton"] ; N3.3
        , [369, 371, "Shift"] ; D2
        , [375, 388, "LButton"] ; N4.1
        , [398, 399, "LButton"], [401, 402, "LButton"], [404, 405, "LButton"] ; N4.2
        , [424, 426, "LButton"], [428, 429, "LButton"] ; N4.3
        , [449, 451, "E"] ; E1
        , [487, 488, "LButton"], [489, 491, "LButton"], [492, 493, "LButton"] ; N5.1
        , [503, 504, "LButton"], [505, 509, "LButton"] ; N5.2
        , [530, 531, "LButton"], [532, 534, "LButton"], [536, 537, "LButton"] ; N5.3
        , [555, 558, "E"] ; E2
        , [601, 603, "LButton"], [607, 608, "LButton"] ; N6.1
        , [619, 620, "LButton"], [621, 622, "LButton"], [623, 625, "LButton"] ; N6.2
        , [645, 646, "LButton"], [647, 648, "LButton"], [649, 651, "LButton"] ; N6.3
        , [665, 668, "Shift"] ; D3
        , [672, 685, "LButton"] ; N7.1
        , [694, 696, "LButton"], [697, 698, "LButton"], [700, 702, "LButton"] ; N7.2
        , [721, 722, "LButton"], [724, 725, "LButton"], [726, 727, "LButton"] ; N7.3
        , [746, 749, swapKey]] ; Swap
    events := []
    for _, press in presses {
        events.Push([press[1], press[3], true])
        events.Push([press[2], press[3], false])
    }
    return events
}

