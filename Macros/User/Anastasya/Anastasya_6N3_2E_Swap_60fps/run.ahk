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
__MM_OriginalTrigger_Anastasya_Anastasya_6N3_2E_Swap_60fps := "f7"

#Requires AutoHotkey v1.1.33+
#NoEnv
#SingleInstance Force
#MaxThreadsPerHotkey 1
SetBatchLines, -1
SendMode Input
ListLines, Off
Process, Priority,, AboveNormal
; Anastasya 6N3 2E: hE Q 2[N3D] 2[N3E] N3D N3
; New build (talents 1/8/8), 60 fps, tuned on Ruin Guard. No back-dash, mouse never moves.
; Start with hold E and burst off cooldown, facing the enemy.
; F7 in game: play.  F8: stop.  Don't touch the mouse/keys while it runs.

DllCall("QueryPerformanceFrequency", "Int64*", freq)
busy := false, abortRun := false, held := {}
ev := []
D := ""
D .= "0,e,down|350,e,up|825,q,down|875,q,up|2675,LButton,down|2708,LButton,down|2715,LButton,up|2741,LButton,down|2748,LButton,up|2774,LButton,down|2781,LButton,up|2807,LButton,down|2814,LButton,up|2840,LButton,down|2847,LButton,up|2873,LButton,down|2880,LButton,up|2906,LButton,down|2913,LButton,up|2939,LButton,down|2946,LButton,up|2972,LButton,down|2979,LButton,up|3005,LButton,down|3012,LButton,up|3038,LButton,down|3045,LButton,up|3071,LButton,down|3078,LButton,up|3104,LButton,down|3111,LButton,up|3137,LButton,down|3144,LButton,up|3170,LButton,down|3177,LButton,up|3203,LButton,down|3210,LButton,up|3236,LButton,down|3243,LButton,up|3269,LButton,down|3276,LButton,up|3302,LButton,down|3309,LButton,up|3335,LButton,down|3342,LButton,up|3368,LButton,down|3375,LButton,up|3401,LButton,down|3408,LButton,up|3434,LButton,down|3441,LButton,up|3467,LButton,down|3474,LButton,up|3500,LButton,down|3507,LButton,up|3533,LButton,down|3540,LButton,up|3566,LButton,down|3573,LButton,up|3599,LButton,down|3606,LButton,up|3632,LButton,down|3639,LButton,up|3665,LButton,down|3672,LButton,up|3698,LButton,down|3705,LButton,up|3731,LButton,down|3738,LButton,up|3764,LButton,down|3771,LButton,up|3775,LShift,down|3797,LButton,down|3804,LButton,up|3825,LShift,up|3835,w,down|3837,LButton,up|3875,w,up|4050,LButton,down|4083,LButton,down|4090,LButton,up|4116,LButton,down|4123,LButton,up|4149,LButton,down|4156,LButton,up|4182,LButton,down|4189,LButton,up|4215,LButton,down|4222,LButton,up|4248,LButton,down|4255,LButton,up|4281,LButton,down|4288,LButton,up|4314,LButton,down|4321,LButton,up|4347,LButton,down|4354,LButton,up|4380,LButton,down|4387,LButton,up|4413,LButton,down|4420,LButton,up|4446,LButton,down|4453,LButton,up|4479,LButton,down|4486,LButton,up|4512,LButton,down|4519,LButton,up|4545,LButton,down|4552,LButton,up|4578,LButton,down|4585,LButton,up|4611,LButton,down|4618,LButton,up|4644,LButton,down|4651,LButton,up|4677,LButton,down|4684,LButton,up|4710,LButton,down|4717,LButton,up|4743,LButton,down|4750,LButton,up|4776,LButton,down|4783,LButton,up|4809,LButton,down|4816,LButton,up|4842,LButton,down|4849,LButton,up|4875,LButton,down|4882,LButton,up|4908,LButton,down|4915,LButton,up|4941,LButton,down|4948,LButton,up|4974,LButton,down|4981,LButton,up|5007,LButton,down|5014,LButton,up|5040,LButton,down|5047,LButton,up|5073,LButton,down|5080,LButton,up|5106,LButton,down|5113,LButton,up|5139,LButton,down|5146,LButton,up|5150,LShift,down|5172,LButton,down|5179,LButton,up|5200,LShift,up|5210,w,down|5212,LButton,up|5250,w,up|5425,LButton,down|5458,LButton,down|5465,LButton,up|5491,LButton,down|5498,LButton,up|5524,LButton,down|5531,LButton,up|5557,LButton,down|5564,LButton,up|5590,LButton,down|5597,LButton,up|5623,LButton,down|5630,LButton,up|5656,LButton,down|5663,LButton,up|5689,LButton,down|5696,LButton,up|5722,LButton,down|5729,LButton,up|5755,LButton,down|5762,LButton,up|5788,LButton,down|5795,LButton,up|5821,LButton,down|5828,LButton,up|5854,LButton,down|5861,LButton,up|5887,LButton,down|5894,LButton,up|5920,LButton,down|5927,LButton,up|5953,LButton,down|5960,LButton,up|5986,LButton,down|5993,LButton,up|6019,LButton,down|6026,LButton,up|6052,LButton,down|6059,LButton,up|6085,LButton,down|6092,LButton,up|6118,LButton,down|6125,LButton,up|6151,LButton,down|6158,LButton,up|6184,LButton,down|6191,LButton,up|6217,LButton,down|6224,LButton,up|6250,LButton,down|6257,LButton,up|6283,LButton,down|6290,LButton,up|6316,LButton,down|6323,LButton,up|6349,LButton,down|6356,LButton,up|6382,LButton,down|6389,LButton,up|6415,LButton,down|6422,LButton,up|6448,LButton,down|6455,LButton,up|6488,LButton,up|6525,e,down|6555,e,up|7325,LButton,down|7358,LButton,down|7365,LButton,up|7391,LButton,down|7398,LButton,up|7424,LButton,down|7431,LButton,up|7457,LButton,down|7464,LButton,up|7490,LButton,down|7497,LButton,up|7523,LButton,down|7530,LButton,up|7556,LButton,down|7563,LButton,up|7589,LButton,down|7596,LButton,up|7622,LButton,down|7629,LButton,up|7655,LButton,down|7662,LButton,up|7688,LButton,down|7695,LButton,up|7721,LButton,down|7728,LButton,up|7754,LButton,down|7761,LButton,up|7787,LButton,down|7794,LButton,up|7820,LButton,down|7827,LButton,up|7853,LButton,down|7860,LButton,up|7886,LButton,down|7893,LButton,up|7919,LButton,down|7926,LButton,up|7952,LButton,down|7959,LButton,up|7985,LButton,down|7992,LButton,up|8018,LButton,down|8025,LButton,up|8051,LButton,down|8058,LButton,up|8084,LButton,down|8091,LButton,up|8117,LButton,down|8124,LButton,up|8150,LButton,down|8157,LButton,up|8183,LButton,down|8190,LButton,up|8216,LButton,down|8223,LButton,up|8249,LButton,down|8256,LButton,up|8282,LButton,down|8289,LButton,up|8315,LButton,down|8322,LButton,up|8348,LButton,down|8355,LButton,up|8388,LButton,up|8425,e,down|8455,e,up|9225,LButton,down|9258,LButton,down|9265,LButton,up|9291,LButton,down|9298,LButton,up|9324,LButton,down|9331,LButton,up|9357,LButton,down|9364,LButton,up|9390,LButton,down|9397,LButton,up|9423,LButton,down|9430,LButton,up|9456,LButton,down|9463,LButton,up|9489,LButton,down|"
D .= "9496,LButton,up|9522,LButton,down|9529,LButton,up|9555,LButton,down|9562,LButton,up|9588,LButton,down|9595,LButton,up|9621,LButton,down|9628,LButton,up|9654,LButton,down|9661,LButton,up|9687,LButton,down|9694,LButton,up|9720,LButton,down|9727,LButton,up|9753,LButton,down|9760,LButton,up|9786,LButton,down|9793,LButton,up|9819,LButton,down|9826,LButton,up|9852,LButton,down|9859,LButton,up|9885,LButton,down|9892,LButton,up|9918,LButton,down|9925,LButton,up|9951,LButton,down|9958,LButton,up|9984,LButton,down|9991,LButton,up|10017,LButton,down|10024,LButton,up|10050,LButton,down|10057,LButton,up|10083,LButton,down|10090,LButton,up|10116,LButton,down|10123,LButton,up|10149,LButton,down|10156,LButton,up|10182,LButton,down|10189,LButton,up|10215,LButton,down|10222,LButton,up|10248,LButton,down|10255,LButton,up|10281,LButton,down|10288,LButton,up|10314,LButton,down|10321,LButton,up|10325,LShift,down|10347,LButton,down|10354,LButton,up|10375,LShift,up|10385,w,down|10387,LButton,up|10425,w,up|10600,LButton,down|10633,LButton,down|10640,LButton,up|10666,LButton,down|10673,LButton,up|10699,LButton,down|10706,LButton,up|10732,LButton,down|10739,LButton,up|10765,LButton,down|10772,LButton,up|10798,LButton,down|10805,LButton,up|10831,LButton,down|10838,LButton,up|10864,LButton,down|10871,LButton,up|10897,LButton,down|10904,LButton,up|10930,LButton,down|10937,LButton,up|10963,LButton,down|10970,LButton,up|10996,LButton,down|11003,LButton,up|11029,LButton,down|11036,LButton,up|11062,LButton,down|11069,LButton,up|11095,LButton,down|11102,LButton,up|11128,LButton,down|11135,LButton,up|11161,LButton,down|11168,LButton,up|11194,LButton,down|11201,LButton,up|11227,LButton,down|11234,LButton,up|11260,LButton,down|11267,LButton,up|11293,LButton,down|11300,LButton,up|11326,LButton,down|11333,LButton,up|11359,LButton,down|11366,LButton,up|11392,LButton,down|11399,LButton,up|11425,LButton,down|11432,LButton,up|11458,LButton,down|11465,LButton,up|11491,LButton,down|11498,LButton,up|11524,LButton,down|11531,LButton,up|11557,LButton,down|11564,LButton,up|11590,LButton,down|11597,LButton,up|11623,LButton,down|11630,LButton,up|11656,LButton,down|11663,LButton,up|11689,LButton,down|11696,LButton,up|11722,LButton,down|11729,LButton,up|11762,LButton,up|"
D .= "11896,2,down|11946,2,up|"
for i, s in StrSplit(RTrim(D, "|"), "|")
    ev.Push(StrSplit(s, ","))
OnExit("Cleanup")
SetTimer, __MM_InvokeImported_Anastasya_Anastasya_6N3_2E_Swap_60fps, -1
return

#IfWinActive ahk_exe GenshinImpact.exe
__MM_ImportedEntry_Anastasya_Anastasya_6N3_2E_Swap_60fps:
Play()
return
#IfWinActive

#If busy
*F8::abortRun := true
#If

Play() {
    global busy, abortRun, ev, held, start, target
    if (busy)
        return
    target := WinActive("ahk_exe GenshinImpact.exe")
    busy := true, abortRun := false
    DllCall("winmm\timeBeginPeriod", "UInt", 1)
    ; One high-resolution timer per run. Older Windows builds fall back to Sleep.
    wakeTimer := DllCall("CreateWaitableTimerExW", "Ptr", 0, "Ptr", 0, "UInt", 2, "UInt", 0x100002, "Ptr")
    try {
        start := NowMs()
        for i, e in ev {
            if !WaitFor(e[1], wakeTimer)
                break
            k := e[2]
            if (e[3] = "down") {
                SendInput, {Blind}{%k% down}
                held[k] := 1
            } else {
                SendInput, {Blind}{%k% up}
                held.Delete(k)
            }
        }
    } finally {
        if (wakeTimer)
            DllCall("CloseHandle", "Ptr", wakeTimer)
        ReleaseHeld()
        DllCall("winmm\timeEndPeriod", "UInt", 1)
        busy := false
    }
}

WaitFor(ms, wakeTimer) {
    global start, abortRun, target
    deadline := start + ms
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
    DllCall("QueryPerformanceCounter", "Int64*", t)
    return t * 1000 / freq
}

ReleaseHeld() {
    global held
    for k, v in held
        SendInput, {Blind}{%k% up}
    held := {}
}

Cleanup(reason, code) {
    ReleaseHeld()
}


__MM_CanonicalKey_Anastasya_Anastasya_6N3_2E_Swap_60fps(keyName) {
    keyName := Trim(keyName)
    keyName := RegExReplace(keyName, "i)\s+Up$")
    keyName := RegExReplace(keyName, "^[~*$]+")
    keyName := RegExReplace(keyName, "\s+", " ")
    StringLower, keyName, keyName
    return keyName
}

__MM_GetKeyState_Anastasya_Anastasya_6N3_2E_Swap_60fps(keyName, mode := "") {
    global __MM_OriginalTrigger_Anastasya_Anastasya_6N3_2E_Swap_60fps
    canonicalKey := __MM_CanonicalKey_Anastasya_Anastasya_6N3_2E_Swap_60fps(keyName)
    if (canonicalKey = __MM_OriginalTrigger_Anastasya_Anastasya_6N3_2E_Swap_60fps && (mode = "" || mode = "P"))
        return true
    return GetKeyState(keyName, mode)
}

__MM_InvokeImported_Anastasya_Anastasya_6N3_2E_Swap_60fps:
Gosub, __MM_ImportedEntry_Anastasya_Anastasya_6N3_2E_Swap_60fps
return
