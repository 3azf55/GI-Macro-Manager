; Macro Manager generated runner v5
; Original trigger detected automatically: F7
#NoEnv
#NoTrayIcon
#SingleInstance Force
#Persistent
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
SetWorkingDir, %A_ScriptDir%
__MM_OriginalTrigger_Anastasya_hE_Q_2_N3D_2_N3E_2_N3D_Swap_120_FPS := "f7"

; Macro Manager export
; UMM Metadata Version: 2
; Character: Anastasya
; Macro: hE Q 2[N3D] 2[N3E] 2[N3D] Swap (120 FPS)
; Description: 11.885 sec
; Tags: 120 FPS, TESTING
; Execution mode: AutoTrigger
; Detected trigger: F7

#Requires AutoHotkey v1.1.33+
#NoEnv
Process, Priority,, AboveNormal
#SingleInstance Force
#MaxThreadsPerHotkey 1
SetBatchLines, -1
SendMode Input
ListLines, Off

; Standalone: F7 plays once in Genshin Impact, F8 cancels.
; In Macro Manager hold the configured trigger. Start spear-ready, facing the target.
; 120 FPS target only. No FPS setting changes or frame synchronization.
; Use 2-frame taps every 4 frames after the opener. Allow 3 extra frames before D1.
DllCall("QueryPerformanceFrequency", "Int64*", freq)
busy := false, abortRun := false, held := {}
ev := []
D := ""
; hE, Q. Times in ms from hE down, rounded once from the 120 FPS timeline.
D .= "0,e,down|350,e,up|800,q,down|850,q,up|"
; Group 1: N3 -> D1. Attack frame 309, cancel frame 444.
D .= "2575,LButton,down|2617,LButton,up|2642,LButton,down|2658,LButton,up|2675,LButton,down|2692,LButton,up|2708,LButton,down|2725,LButton,up|2742,LButton,down|2758,LButton,up|2775,LButton,down|2792,LButton,up|"
D .= "2808,LButton,down|2825,LButton,up|2842,LButton,down|2858,LButton,up|2875,LButton,down|2892,LButton,up|2908,LButton,down|2925,LButton,up|2942,LButton,down|2958,LButton,up|2975,LButton,down|2992,LButton,up|"
D .= "3008,LButton,down|3025,LButton,up|3042,LButton,down|3058,LButton,up|3075,LButton,down|3092,LButton,up|3108,LButton,down|3125,LButton,up|3142,LButton,down|3158,LButton,up|3175,LButton,down|3192,LButton,up|"
D .= "3208,LButton,down|3225,LButton,up|3242,LButton,down|3258,LButton,up|3275,LButton,down|3292,LButton,up|3308,LButton,down|3325,LButton,up|3342,LButton,down|3358,LButton,up|3375,LButton,down|3392,LButton,up|"
D .= "3408,LButton,down|3425,LButton,up|3442,LButton,down|3458,LButton,up|3475,LButton,down|3492,LButton,up|3508,LButton,down|3525,LButton,up|3542,LButton,down|3558,LButton,up|3575,LButton,down|3592,LButton,up|"
D .= "3608,LButton,down|3625,LButton,up|3642,LButton,down|3658,LButton,up|3680,s,down|3700,LShift,down|3750,LShift,up|3780,s,up|3795,w,down|3835,w,up|"
; Group 2: N3 -> D2. Attack frame 472, cancel frame 604.
D .= "3933,LButton,down|3975,LButton,up|4000,LButton,down|4017,LButton,up|4033,LButton,down|4050,LButton,up|4067,LButton,down|4083,LButton,up|4100,LButton,down|4117,LButton,up|4133,LButton,down|4150,LButton,up|"
D .= "4167,LButton,down|4183,LButton,up|4200,LButton,down|4217,LButton,up|4233,LButton,down|4250,LButton,up|4267,LButton,down|4283,LButton,up|4300,LButton,down|4317,LButton,up|4333,LButton,down|4350,LButton,up|"
D .= "4367,LButton,down|4383,LButton,up|4400,LButton,down|4417,LButton,up|4433,LButton,down|4450,LButton,up|4467,LButton,down|4483,LButton,up|4500,LButton,down|4517,LButton,up|4533,LButton,down|4550,LButton,up|"
D .= "4567,LButton,down|4583,LButton,up|4600,LButton,down|4617,LButton,up|4633,LButton,down|4650,LButton,up|4667,LButton,down|4683,LButton,up|4700,LButton,down|4717,LButton,up|4733,LButton,down|4750,LButton,up|"
D .= "4767,LButton,down|4783,LButton,up|4800,LButton,down|4817,LButton,up|4833,LButton,down|4850,LButton,up|4867,LButton,down|4883,LButton,up|4900,LButton,down|4917,LButton,up|4933,LButton,down|4950,LButton,up|"
D .= "4967,LButton,down|4983,LButton,up|5000,LButton,down|5013,s,down|5017,LButton,up|5033,LShift,down|5083,LShift,up|5113,s,up|5128,w,down|5168,w,up|"
; Group 3: N3 -> E1. Attack frame 632, cancel frame 764.
D .= "5267,LButton,down|5308,LButton,up|5333,LButton,down|5350,LButton,up|5367,LButton,down|5383,LButton,up|5400,LButton,down|5417,LButton,up|5433,LButton,down|5450,LButton,up|5467,LButton,down|5483,LButton,up|"
D .= "5500,LButton,down|5517,LButton,up|5533,LButton,down|5550,LButton,up|5567,LButton,down|5583,LButton,up|5600,LButton,down|5617,LButton,up|5633,LButton,down|5650,LButton,up|5667,LButton,down|5683,LButton,up|"
D .= "5700,LButton,down|5717,LButton,up|5733,LButton,down|5750,LButton,up|5767,LButton,down|5783,LButton,up|5800,LButton,down|5817,LButton,up|5833,LButton,down|5850,LButton,up|5867,LButton,down|5883,LButton,up|"
D .= "5900,LButton,down|5917,LButton,up|5933,LButton,down|5950,LButton,up|5967,LButton,down|5983,LButton,up|6000,LButton,down|6017,LButton,up|6033,LButton,down|6050,LButton,up|6067,LButton,down|6083,LButton,up|"
D .= "6100,LButton,down|6117,LButton,up|6133,LButton,down|6150,LButton,up|6167,LButton,down|6183,LButton,up|6200,LButton,down|6217,LButton,up|6233,LButton,down|6250,LButton,up|6267,LButton,down|6283,LButton,up|"
D .= "6300,LButton,down|6317,LButton,up|6367,e,down|6397,e,up|"
; Group 4: N3 -> E2. Attack frame 854, cancel frame 986.
D .= "7117,LButton,down|7158,LButton,up|7183,LButton,down|7200,LButton,up|7217,LButton,down|7233,LButton,up|7250,LButton,down|7267,LButton,up|7283,LButton,down|7300,LButton,up|7317,LButton,down|7333,LButton,up|"
D .= "7350,LButton,down|7367,LButton,up|7383,LButton,down|7400,LButton,up|7417,LButton,down|7433,LButton,up|7450,LButton,down|7467,LButton,up|7483,LButton,down|7500,LButton,up|7517,LButton,down|7533,LButton,up|"
D .= "7550,LButton,down|7567,LButton,up|7583,LButton,down|7600,LButton,up|7617,LButton,down|7633,LButton,up|7650,LButton,down|7667,LButton,up|7683,LButton,down|7700,LButton,up|7717,LButton,down|7733,LButton,up|"
D .= "7750,LButton,down|7767,LButton,up|7783,LButton,down|7800,LButton,up|7817,LButton,down|7833,LButton,up|7850,LButton,down|7867,LButton,up|7883,LButton,down|7900,LButton,up|7917,LButton,down|7933,LButton,up|"
D .= "7950,LButton,down|7967,LButton,up|7983,LButton,down|8000,LButton,up|8017,LButton,down|8033,LButton,up|8050,LButton,down|8067,LButton,up|8083,LButton,down|8100,LButton,up|8117,LButton,down|8133,LButton,up|"
D .= "8150,LButton,down|8167,LButton,up|8217,e,down|8247,e,up|"
; Group 5: N3 -> D3. Attack frame 1076, cancel frame 1208.
D .= "8967,LButton,down|9008,LButton,up|9033,LButton,down|9050,LButton,up|9067,LButton,down|9083,LButton,up|9100,LButton,down|9117,LButton,up|9133,LButton,down|9150,LButton,up|9167,LButton,down|9183,LButton,up|"
D .= "9200,LButton,down|9217,LButton,up|9233,LButton,down|9250,LButton,up|9267,LButton,down|9283,LButton,up|9300,LButton,down|9317,LButton,up|9333,LButton,down|9350,LButton,up|9367,LButton,down|9383,LButton,up|"
D .= "9400,LButton,down|9417,LButton,up|9433,LButton,down|9450,LButton,up|9467,LButton,down|9483,LButton,up|9500,LButton,down|9517,LButton,up|9533,LButton,down|9550,LButton,up|9567,LButton,down|9583,LButton,up|"
D .= "9600,LButton,down|9617,LButton,up|9633,LButton,down|9650,LButton,up|9667,LButton,down|9683,LButton,up|9700,LButton,down|9717,LButton,up|9733,LButton,down|9750,LButton,up|9767,LButton,down|9783,LButton,up|"
D .= "9800,LButton,down|9817,LButton,up|9833,LButton,down|9850,LButton,up|9867,LButton,down|9883,LButton,up|9900,LButton,down|9917,LButton,up|9933,LButton,down|9950,LButton,up|9967,LButton,down|9983,LButton,up|"
D .= "10000,LButton,down|10017,LButton,up|10033,LButton,down|10047,s,down|10050,LButton,up|10067,LShift,down|10117,LShift,up|10147,s,up|10162,w,down|10202,w,up|"
; Group 6: N3 -> D4. Attack frame 1236, cancel frame 1368.
D .= "10300,LButton,down|10342,LButton,up|10367,LButton,down|10383,LButton,up|10400,LButton,down|10417,LButton,up|10433,LButton,down|10450,LButton,up|10467,LButton,down|10483,LButton,up|10500,LButton,down|10517,LButton,up|"
D .= "10533,LButton,down|10550,LButton,up|10567,LButton,down|10583,LButton,up|10600,LButton,down|10617,LButton,up|10633,LButton,down|10650,LButton,up|10667,LButton,down|10683,LButton,up|10700,LButton,down|10717,LButton,up|"
D .= "10733,LButton,down|10750,LButton,up|10767,LButton,down|10783,LButton,up|10800,LButton,down|10817,LButton,up|10833,LButton,down|10850,LButton,up|10867,LButton,down|10883,LButton,up|10900,LButton,down|10917,LButton,up|"
D .= "10933,LButton,down|10950,LButton,up|10967,LButton,down|10983,LButton,up|11000,LButton,down|11017,LButton,up|11033,LButton,down|11050,LButton,up|11067,LButton,down|11083,LButton,up|11100,LButton,down|11117,LButton,up|"
D .= "11133,LButton,down|11150,LButton,up|11167,LButton,down|11183,LButton,up|11200,LButton,down|11217,LButton,up|11233,LButton,down|11250,LButton,up|11267,LButton,down|11283,LButton,up|11300,LButton,down|11317,LButton,up|"
D .= "11333,LButton,down|11350,LButton,up|11367,LButton,down|11380,s,down|11383,LButton,up|11400,LShift,down|11450,LShift,up|11480,s,up|11495,w,down|11535,w,up|"
; Swap to slot 2 after 300 ms from final W release.
D .= "11835,2,down|11885,2,up|"
for i, s in StrSplit(RTrim(D, "|"), "|")
    ev.Push(StrSplit(s, ","))
OnExit("Cleanup")
SetTimer, __MM_InvokeImported_Anastasya_hE_Q_2_N3D_2_N3E_2_N3D_Swap_120_FPS, -1
return

#IfWinActive ahk_exe GenshinImpact.exe
__MM_ImportedEntry_Anastasya_hE_Q_2_N3D_2_N3E_2_N3D_Swap_120_FPS:
Play()
return
#IfWinActive

#If busy
*F8::abortRun := true
#If

Play() {
    global busy, abortRun, ev, held
    target := WinActive("ahk_exe GenshinImpact.exe")
    if (busy || !target)
        return
    abortRun := false, busy := true
    raised := (DllCall("winmm\timeBeginPeriod", "UInt", 1) = 0)
    ; One high-resolution timer per run. Older Windows builds fall back to Sleep.
    wakeTimer := DllCall("CreateWaitableTimerExW", "Ptr", 0, "Ptr", 0, "UInt", 2, "UInt", 0x100002, "Ptr")
    try {
        start := NowMs()
        for i, event in ev {
            if (!WaitFor(start + event[1], target, wakeTimer))
                break
            k := event[2]
            if (event[3] = "down") {
                held[k] := true
                SendInput, {Blind}{%k% down}
            } else {
                SendInput, {Blind}{%k% up}
                held.Delete(k)
            }
        }
    } finally {
        if (wakeTimer)
            DllCall("CloseHandle", "Ptr", wakeTimer)
        ReleaseHeld()
        if (raised)
            DllCall("winmm\timeEndPeriod", "UInt", 1)
        busy := false
    }
}

WaitFor(deadline, target, wakeTimer) {
    global abortRun
    ; Absolute QPC deadlines keep the event table independent of wake-up jitter.
    while (!abortRun && WinActive("ahk_id " . target)) {
        remaining := deadline - NowMs()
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
        while (NowMs() < deadline) {
            if (abortRun)
                return false
        }
        return !abortRun && WinActive("ahk_id " . target)
    }
    return false
}

NowMs() {
    global freq
    DllCall("QueryPerformanceCounter", "Int64*", counter)
    return counter * 1000.0 / freq
}

ReleaseHeld() {
    global held
    for k in held
        SendInput, {Blind}{%k% up}
    held := {}
}

Cleanup(reason, code) {
    ReleaseHeld()
}


__MM_CanonicalKey_Anastasya_hE_Q_2_N3D_2_N3E_2_N3D_Swap_120_FPS(keyName) {
    keyName := Trim(keyName)
    keyName := RegExReplace(keyName, "i)\s+Up$")
    keyName := RegExReplace(keyName, "^[~*$]+")
    keyName := RegExReplace(keyName, "\s+", " ")
    StringLower, keyName, keyName
    return keyName
}

__MM_GetKeyState_Anastasya_hE_Q_2_N3D_2_N3E_2_N3D_Swap_120_FPS(keyName, mode := "") {
    global __MM_OriginalTrigger_Anastasya_hE_Q_2_N3D_2_N3E_2_N3D_Swap_120_FPS
    canonicalKey := __MM_CanonicalKey_Anastasya_hE_Q_2_N3D_2_N3E_2_N3D_Swap_120_FPS(keyName)
    if (canonicalKey = __MM_OriginalTrigger_Anastasya_hE_Q_2_N3D_2_N3E_2_N3D_Swap_120_FPS && (mode = "" || mode = "P"))
        return true
    return GetKeyState(keyName, mode)
}

__MM_InvokeImported_Anastasya_hE_Q_2_N3D_2_N3E_2_N3D_Swap_120_FPS:
Gosub, __MM_ImportedEntry_Anastasya_hE_Q_2_N3D_2_N3E_2_N3D_Swap_120_FPS
return
