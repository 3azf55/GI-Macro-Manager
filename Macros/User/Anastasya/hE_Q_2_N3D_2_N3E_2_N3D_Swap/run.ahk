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
__MM_OriginalTrigger_Anastasya_hE_Q_2_N3D_2_N3E_2_N3D_Swap := "f7"

; Macro Manager export
; UMM Metadata Version: 2
; Character: Nefer
; Macro: hE Q 2[N3D] 2[N3E] 2[N3D] Swap
; Description: 12.202 sec
; Tooltip: 12.202 sec
; Tags: 60 FPS
; Tag: 60 FPS
; Execution mode: AutoTrigger
; Detected trigger: F7
; Macro trigger: 
; Exported: 20261219115817 UTC

#Requires AutoHotkey v1.1.33+
#NoEnv
#SingleInstance Force
#MaxThreadsPerHotkey 1
SetBatchLines, -1
SendMode Input
ListLines, Off
Process, Priority,, AboveNormal
; Anastasya A4: hE Q 2[N3D] 2[N3E] 2[N3D]
; Tuned on Maguu Kenki (back-dash: S is held through each dash to stay on the target).
; Start in spear-ready state with hold E off cooldown, facing the enemy.
; F7 in game: play.  F8: stop.  Don't touch the mouse/keys while it runs.

DllCall("QueryPerformanceFrequency", "Int64*", freq)
busy := false, abortRun := false, held := {}
ev := []
D := ""
; 60 FPS: first post-Burst attack taps use 20 ms down / 20 ms up.
; First dash and all later events moved 67 ms together.
D .= "0,e,down|350,e,up|825,q,down|875,q,up|2625,LButton,down|2658,LButton,down|2665,LButton,up|2691,LButton,down|2711,LButton,up|2731,LButton,down|2751,LButton,up|2771,LButton,down|2791,LButton,up|2811,LButton,down|2831,LButton,up|2851,LButton,down|2871,LButton,up|2891,LButton,down|2911,LButton,up|2931,LButton,down|2951,LButton,up|2971,LButton,down|2991,LButton,up|3011,LButton,down|3031,LButton,up|3051,LButton,down|3071,LButton,up|3091,LButton,down|3111,LButton,up|3131,LButton,down|3151,LButton,up|3171,LButton,down|3191,LButton,up|3211,LButton,down|3231,LButton,up|3251,LButton,down|3271,LButton,up|3291,LButton,down|3311,LButton,up|3331,LButton,down|3351,LButton,up|3371,LButton,down|3391,LButton,up|3411,LButton,down|3431,LButton,up|3451,LButton,down|3471,LButton,up|3491,LButton,down|3511,LButton,up|3531,LButton,down|3551,LButton,up|3571,LButton,down|3591,LButton,up|3611,LButton,down|3631,LButton,up|3651,LButton,down|3671,LButton,up|3772,s,down|3781,LButton,down|3788,LButton,up|3792,LShift,down|3814,LButton,down|3821,LButton,up|3842,LShift,up|3854,LButton,up|3872,s,up|3887,w,down|3927,w,up|4067,LButton,down|4100,LButton,down|4107,LButton,up|4133,LButton,down|4140,LButton,up|4166,LButton,down|4173,LButton,up|4199,LButton,down|4206,LButton,up|4232,LButton,down|4239,LButton,up|4265,LButton,down|4272,LButton,up|4298,LButton,down|4305,LButton,up|4331,LButton,down|4338,LButton,up|4364,LButton,down|4371,LButton,up|4397,LButton,down|4404,LButton,up|4430,LButton,down|4437,LButton,up|4463,LButton,down|4470,LButton,up|4496,LButton,down|4503,LButton,up|4529,LButton,down|4536,LButton,up|4562,LButton,down|4569,LButton,up|4595,LButton,down|4602,LButton,up|4628,LButton,down|4635,LButton,up|4661,LButton,down|4668,LButton,up|4694,LButton,down|4701,LButton,up|4727,LButton,down|4734,LButton,up|4760,LButton,down|4767,LButton,up|4793,LButton,down|4800,LButton,up|4826,LButton,down|4833,LButton,up|4859,LButton,down|4866,LButton,up|4892,LButton,down|4899,LButton,up|4925,LButton,down|4932,LButton,up|4958,LButton,down|4965,LButton,up|4991,LButton,down|4998,LButton,up|5024,LButton,down|5031,LButton,up|5057,LButton,down|5064,LButton,up|5090,LButton,down|5097,LButton,up|5123,LButton,down|5130,LButton,up|5147,s,down|5156,LButton,down|5163,LButton,up|5167,LShift,down|5189,LButton,down|5196,LButton,up|5217,LShift,up|5229,LButton,up|5247,s,up|5262,w,down|5302,w,up|5442,LButton,down|5475,LButton,down|5482,LButton,up|5508,LButton,down|5515,LButton,up|5541,LButton,down|5548,LButton,up|5574,LButton,down|5581,LButton,up|5607,LButton,down|5614,LButton,up|5640,LButton,down|5647,LButton,up|5673,LButton,down|5680,LButton,up|5706,LButton,down|5713,LButton,up|5739,LButton,down|5746,LButton,up|5772,LButton,down|5779,LButton,up|5805,LButton,down|5812,LButton,up|5838,LButton,down|5845,LButton,up|5871,LButton,down|5878,LButton,up|5904,LButton,down|5911,LButton,up|5937,LButton,down|5944,LButton,up|5970,LButton,down|5977,LButton,up|6003,LButton,down|6010,LButton,up|6036,LButton,down|6043,LButton,up|6069,LButton,down|6076,LButton,up|6102,LButton,down|6109,LButton,up|6135,LButton,down|6142,LButton,up|6168,LButton,down|6175,LButton,up|6201,LButton,down|6208,LButton,up|6234,LButton,down|6241,LButton,up|6267,LButton,down|6274,LButton,up|6300,LButton,down|6307,LButton,up|6333,LButton,down|6340,LButton,up|6366,LButton,down|6373,LButton,up|6399,LButton,down|6406,LButton,up|6432,LButton,down|6439,LButton,up|6465,LButton,down|6472,LButton,up|6505,LButton,up|6542,e,down|6572,e,up|7342,LButton,down|7375,LButton,down|7382,LButton,up|7408,LButton,down|7415,LButton,up|7441,LButton,down|7448,LButton,up|"
D .= "7474,LButton,down|7481,LButton,up|7507,LButton,down|7514,LButton,up|7540,LButton,down|7547,LButton,up|7573,LButton,down|7580,LButton,up|7606,LButton,down|7613,LButton,up|7639,LButton,down|7646,LButton,up|7672,LButton,down|7679,LButton,up|7705,LButton,down|7712,LButton,up|7738,LButton,down|7745,LButton,up|7771,LButton,down|7778,LButton,up|7804,LButton,down|7811,LButton,up|7837,LButton,down|7844,LButton,up|7870,LButton,down|7877,LButton,up|7903,LButton,down|7910,LButton,up|7936,LButton,down|7943,LButton,up|7969,LButton,down|7976,LButton,up|8002,LButton,down|8009,LButton,up|8035,LButton,down|8042,LButton,up|8068,LButton,down|8075,LButton,up|8101,LButton,down|8108,LButton,up|8134,LButton,down|8141,LButton,up|8167,LButton,down|8174,LButton,up|8200,LButton,down|8207,LButton,up|8233,LButton,down|8240,LButton,up|8266,LButton,down|8273,LButton,up|8299,LButton,down|8306,LButton,up|8332,LButton,down|8339,LButton,up|8365,LButton,down|8372,LButton,up|8405,LButton,up|8442,e,down|8472,e,up|9242,LButton,down|9275,LButton,down|9282,LButton,up|9308,LButton,down|9315,LButton,up|9341,LButton,down|9348,LButton,up|9374,LButton,down|9381,LButton,up|9407,LButton,down|9414,LButton,up|9440,LButton,down|9447,LButton,up|9473,LButton,down|9480,LButton,up|9506,LButton,down|9513,LButton,up|9539,LButton,down|9546,LButton,up|9572,LButton,down|9579,LButton,up|9605,LButton,down|9612,LButton,up|9638,LButton,down|9645,LButton,up|9671,LButton,down|9678,LButton,up|9704,LButton,down|9711,LButton,up|9737,LButton,down|9744,LButton,up|9770,LButton,down|9777,LButton,up|9803,LButton,down|9810,LButton,up|9836,LButton,down|9843,LButton,up|9869,LButton,down|9876,LButton,up|9902,LButton,down|9909,LButton,up|9935,LButton,down|9942,LButton,up|9968,LButton,down|9975,LButton,up|10001,LButton,down|10008,LButton,up|10034,LButton,down|10041,LButton,up|10067,LButton,down|10074,LButton,up|10100,LButton,down|10107,LButton,up|10133,LButton,down|10140,LButton,up|10166,LButton,down|10173,LButton,up|10199,LButton,down|10206,LButton,up|10232,LButton,down|10239,LButton,up|10265,LButton,down|10272,LButton,up|10298,LButton,down|10305,LButton,up|10322,s,down|10331,LButton,down|10338,LButton,up|10342,LShift,down|10364,LButton,down|10371,LButton,up|10392,LShift,up|10404,LButton,up|10422,s,up|10437,w,down|10477,w,up|10617,LButton,down|10650,LButton,down|10657,LButton,up|10683,LButton,down|10690,LButton,up|10716,LButton,down|10723,LButton,up|10749,LButton,down|10756,LButton,up|10782,LButton,down|10789,LButton,up|10815,LButton,down|10822,LButton,up|10848,LButton,down|10855,LButton,up|10881,LButton,down|10888,LButton,up|10914,LButton,down|10921,LButton,up|10947,LButton,down|10954,LButton,up|10980,LButton,down|10987,LButton,up|11013,LButton,down|11020,LButton,up|11046,LButton,down|11053,LButton,up|11079,LButton,down|11086,LButton,up|11112,LButton,down|11119,LButton,up|11145,LButton,down|11152,LButton,up|11178,LButton,down|11185,LButton,up|11211,LButton,down|11218,LButton,up|11244,LButton,down|11251,LButton,up|11277,LButton,down|11284,LButton,up|11310,LButton,down|11317,LButton,up|11343,LButton,down|11350,LButton,up|11376,LButton,down|11383,LButton,up|11409,LButton,down|11416,LButton,up|11442,LButton,down|11449,LButton,up|11475,LButton,down|11482,LButton,up|11508,LButton,down|11515,LButton,up|11541,LButton,down|11548,LButton,up|11574,LButton,down|11581,LButton,up|11607,LButton,down|11614,LButton,up|11640,LButton,down|11647,LButton,up|11673,LButton,down|11680,LButton,up|11697,s,down|11706,LButton,down|11713,LButton,up|11717,LShift,down|11739,LButton,down|11746,LButton,up|11767,LShift,up|11779,LButton,up|"
D .= "11797,s,up|11812,w,down|11852,w,up|12152,2,down|12202,2,up|"
for i, s in StrSplit(RTrim(D, "|"), "|")
    ev.Push(StrSplit(s, ","))
OnExit("Cleanup")
SetTimer, __MM_InvokeImported_Anastasya_hE_Q_2_N3D_2_N3E_2_N3D_Swap, -1
return

#IfWinActive ahk_exe GenshinImpact.exe
__MM_ImportedEntry_Anastasya_hE_Q_2_N3D_2_N3E_2_N3D_Swap:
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



__MM_CanonicalKey_Anastasya_hE_Q_2_N3D_2_N3E_2_N3D_Swap(keyName) {
    keyName := Trim(keyName)
    keyName := RegExReplace(keyName, "i)\s+Up$")
    keyName := RegExReplace(keyName, "^[~*$]+")
    keyName := RegExReplace(keyName, "\s+", " ")
    StringLower, keyName, keyName
    return keyName
}

__MM_GetKeyState_Anastasya_hE_Q_2_N3D_2_N3E_2_N3D_Swap(keyName, mode := "") {
    global __MM_OriginalTrigger_Anastasya_hE_Q_2_N3D_2_N3E_2_N3D_Swap
    canonicalKey := __MM_CanonicalKey_Anastasya_hE_Q_2_N3D_2_N3E_2_N3D_Swap(keyName)
    if (canonicalKey = __MM_OriginalTrigger_Anastasya_hE_Q_2_N3D_2_N3E_2_N3D_Swap && (mode = "" || mode = "P"))
        return true
    return GetKeyState(keyName, mode)
}

__MM_InvokeImported_Anastasya_hE_Q_2_N3D_2_N3E_2_N3D_Swap:
Gosub, __MM_ImportedEntry_Anastasya_hE_Q_2_N3D_2_N3E_2_N3D_Swap
return
