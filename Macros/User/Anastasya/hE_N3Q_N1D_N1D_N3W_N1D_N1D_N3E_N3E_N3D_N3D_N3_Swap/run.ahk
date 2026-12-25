; Macro Manager generated runner v5
; Original trigger detected automatically: F6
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
__MM_OriginalTrigger_Anastasya_hE_N3Q_N1D_N1D_N3W_N1D_N1D_N3E_N3E_N3D_N3D_N3_Swap := "f6"

; Macro Manager export
; UMM Metadata Version: 2
; Character: Nefer
; Macro: hE N3Q N1D N1D N3W N1D N1D N3E N3E N3D N3D N3 Swap
; Description: 14.6 sec
; Tooltip: 14.6 sec
; Tags: 60 FPS
; Tag: 60 FPS
; Execution mode: AutoTrigger
; Detected trigger: F6
; Macro trigger: 
; Exported: 20261219115820 UTC

#Requires AutoHotkey v1.1.33+
#NoEnv
#SingleInstance Force
#MaxThreadsPerHotkey 1
SetBatchLines, -1
SendMode Input
ListLines, Off
Process, Priority,, AboveNormal
; Anastasya X: hE N3Q N1D N1D N3W N1D N1D N3E N3E N3D N3D N3
; Tuned on Maguu Kenki (back-dash: S is held through each dash to stay on the target).
; Start in spear-ready state with hold E off cooldown, facing the enemy.
; F6 in game: play.  F8: stop.  Don't touch the mouse/keys while it runs.

DllCall("QueryPerformanceFrequency", "Int64*", freq)
busy := false, abortRun := false, held := {}
ev := []
D := ""
D .= "0,e,down|350,e,up|950,LButton,down|983,LButton,down|990,LButton,up|1016,LButton,down|1023,LButton,up|1049,LButton,down|1056,LButton,up|1082,LButton,down|1089,LButton,up|1115,LButton,down|1122,LButton,up|1148,LButton,down|1155,LButton,up|1181,LButton,down|1188,LButton,up|1214,LButton,down|1221,LButton,up|1247,LButton,down|1254,LButton,up|1280,LButton,down|1287,LButton,up|1313,LButton,down|1320,LButton,up|1346,LButton,down|1353,LButton,up|1379,LButton,down|1386,LButton,up|1412,LButton,down|1419,LButton,up|1445,LButton,down|1452,LButton,up|1478,LButton,down|1485,LButton,up|1511,LButton,down|1518,LButton,up|1544,LButton,down|1551,LButton,up|1577,LButton,down|1584,LButton,up|1610,LButton,down|1617,LButton,up|1643,LButton,down|1650,LButton,up|1676,LButton,down|1683,LButton,up|1709,LButton,down|1716,LButton,up|1742,LButton,down|1749,LButton,up|1775,LButton,down|1782,LButton,up|1808,LButton,down|1815,LButton,up|1841,LButton,down|1848,LButton,up|1874,LButton,down|1881,LButton,up|1907,LButton,down|1914,LButton,up|1940,LButton,down|1947,LButton,up|1973,LButton,down|1980,LButton,up|2013,LButton,up|2050,q,down|2100,q,up|3850,LButton,down|3883,LButton,down|3890,LButton,up|3916,LButton,down|3923,LButton,up|3949,LButton,down|3956,LButton,up|3980,s,down|3982,LButton,down|3989,LButton,up|4000,LShift,down|4022,LButton,up|4050,LShift,up|4080,s,up|4095,w,down|4135,w,up|4275,LButton,down|4308,LButton,down|4315,LButton,up|4341,LButton,down|4348,LButton,up|4374,LButton,down|4381,LButton,up|4405,s,down|4407,LButton,down|4414,LButton,up|4425,LShift,down|4447,LButton,up|4475,LShift,up|4505,s,up|4520,w,down|4560,w,up|4700,LButton,down|4733,LButton,down|4740,LButton,up|4766,LButton,down|4773,LButton,up|4799,LButton,down|4806,LButton,up|4832,LButton,down|4839,LButton,up|4865,LButton,down|4872,LButton,up|4898,LButton,down|4905,LButton,up|4931,LButton,down|4938,LButton,up|4964,LButton,down|4971,LButton,up|4997,LButton,down|5004,LButton,up|5030,LButton,down|5037,LButton,up|5063,LButton,down|5070,LButton,up|5096,LButton,down|5103,LButton,up|5129,LButton,down|5136,LButton,up|5162,LButton,down|5169,LButton,up|5195,LButton,down|5202,LButton,up|5228,LButton,down|5235,LButton,up|5261,LButton,down|5268,LButton,up|5294,LButton,down|5301,LButton,up|5327,LButton,down|5334,LButton,up|5360,LButton,down|5367,LButton,up|5393,LButton,down|5400,LButton,up|5426,LButton,down|5433,LButton,up|5459,LButton,down|5466,LButton,up|5492,LButton,down|5499,LButton,up|5525,LButton,down|5532,LButton,up|5558,LButton,down|5565,LButton,up|5591,LButton,down|5598,LButton,up|5624,LButton,down|5631,LButton,up|5657,LButton,down|5664,LButton,up|5690,LButton,down|5697,LButton,up|5700,w,down|5723,LButton,down|5730,LButton,up|5763,LButton,up|5820,w,up|6000,LButton,down|6033,LButton,down|6040,LButton,up|6066,LButton,down|6073,LButton,up|6099,LButton,down|6106,LButton,up|6130,s,down|6132,LButton,down|6139,LButton,up|6150,LShift,down|6172,LButton,up|6200,LShift,up|6230,s,up|6245,w,down|6285,w,up|6425,LButton,down|6458,LButton,down|6465,LButton,up|6491,LButton,down|6498,LButton,up|6524,LButton,down|6531,LButton,up|6555,s,down|6557,LButton,down|6564,LButton,up|6575,LShift,down|6597,LButton,up|6625,LShift,up|6655,s,up|6670,w,down|6710,w,up|6850,LButton,down|6883,LButton,down|6890,LButton,up|6916,LButton,down|6923,LButton,up|6949,LButton,down|6956,LButton,up|6982,LButton,down|6989,LButton,up|7015,LButton,down|7022,LButton,up|7048,LButton,down|7055,LButton,up|7081,LButton,down|7088,LButton,up|7114,LButton,down|7121,LButton,up|7147,LButton,down|7154,LButton,up|7180,LButton,down|7187,LButton,up|7213,LButton,down|7220,LButton,up|7246,LButton,down|7253,LButton,up|7279,LButton,down|7286,LButton,up|7312,LButton,down|7319,LButton,up|7345,LButton,down|7352,LButton,up|7378,LButton,down|7385,LButton,up|7411,LButton,down|7418,LButton,up|7444,LButton,down|7451,LButton,up|7477,LButton,down|7484,LButton,up|7510,LButton,down|7517,LButton,up|7543,LButton,down|7550,LButton,up|7576,LButton,down|7583,LButton,up|7609,LButton,down|7616,LButton,up|7642,LButton,down|7649,LButton,up|7675,LButton,down|7682,LButton,up|7708,LButton,down|7715,LButton,up|7741,LButton,down|7748,LButton,up|7774,LButton,down|7781,LButton,up|7807,LButton,down|7814,LButton,up|7840,LButton,down|7847,LButton,up|7873,LButton,down|7880,LButton,up|7913,LButton,up|7950,e,down|7980,e,up|8750,LButton,down|8783,LButton,down|8790,LButton,up|8816,LButton,down|8823,LButton,up|8849,LButton,down|8856,LButton,up|8882,LButton,down|8889,LButton,up|8915,LButton,down|8922,LButton,up|8948,LButton,down|8955,LButton,up|8981,LButton,down|8988,LButton,up|9014,LButton,down|9021,LButton,up|9047,LButton,down|9054,LButton,up|9080,LButton,down|9087,LButton,up|9113,LButton,down|9120,LButton,up|9146,LButton,down|9153,LButton,up|9179,LButton,down|9186,LButton,up|9212,LButton,down|9219,LButton,up|9245,LButton,down|9252,LButton,up|9278,LButton,down|9285,LButton,up|9311,LButton,down|9318,LButton,up|9344,LButton,down|"
D .= "9351,LButton,up|9377,LButton,down|9384,LButton,up|9410,LButton,down|9417,LButton,up|9443,LButton,down|9450,LButton,up|9476,LButton,down|9483,LButton,up|9509,LButton,down|9516,LButton,up|9542,LButton,down|9549,LButton,up|9575,LButton,down|9582,LButton,up|9608,LButton,down|9615,LButton,up|9641,LButton,down|9648,LButton,up|9674,LButton,down|9681,LButton,up|9707,LButton,down|9714,LButton,up|9740,LButton,down|9747,LButton,up|9773,LButton,down|9780,LButton,up|9813,LButton,up|9850,e,down|9880,e,up|10650,LButton,down|10683,LButton,down|10690,LButton,up|10716,LButton,down|10723,LButton,up|10749,LButton,down|10756,LButton,up|10782,LButton,down|10789,LButton,up|10815,LButton,down|10822,LButton,up|10848,LButton,down|10855,LButton,up|10881,LButton,down|10888,LButton,up|10914,LButton,down|10921,LButton,up|10947,LButton,down|10954,LButton,up|10980,LButton,down|10987,LButton,up|11013,LButton,down|11020,LButton,up|11046,LButton,down|11053,LButton,up|11079,LButton,down|11086,LButton,up|11112,LButton,down|11119,LButton,up|11145,LButton,down|11152,LButton,up|11178,LButton,down|11185,LButton,up|11211,LButton,down|11218,LButton,up|11244,LButton,down|11251,LButton,up|11277,LButton,down|11284,LButton,up|11310,LButton,down|11317,LButton,up|11343,LButton,down|11350,LButton,up|11376,LButton,down|11383,LButton,up|11409,LButton,down|11416,LButton,up|11442,LButton,down|11449,LButton,up|11475,LButton,down|11482,LButton,up|11508,LButton,down|11515,LButton,up|11541,LButton,down|11548,LButton,up|11574,LButton,down|11581,LButton,up|11607,LButton,down|11614,LButton,up|11640,LButton,down|11647,LButton,up|11673,LButton,down|11680,LButton,up|11706,LButton,down|11713,LButton,up|11730,s,down|11739,LButton,down|11746,LButton,up|11750,LShift,down|11772,LButton,down|11779,LButton,up|11800,LShift,up|11812,LButton,up|11830,s,up|11845,w,down|11885,w,up|12025,LButton,down|12058,LButton,down|12065,LButton,up|12091,LButton,down|12098,LButton,up|12124,LButton,down|12131,LButton,up|12157,LButton,down|12164,LButton,up|12190,LButton,down|12197,LButton,up|12223,LButton,down|12230,LButton,up|12256,LButton,down|12263,LButton,up|12289,LButton,down|12296,LButton,up|12322,LButton,down|12329,LButton,up|12355,LButton,down|12362,LButton,up|12388,LButton,down|12395,LButton,up|12421,LButton,down|12428,LButton,up|12454,LButton,down|12461,LButton,up|12487,LButton,down|12494,LButton,up|12520,LButton,down|12527,LButton,up|12553,LButton,down|12560,LButton,up|12586,LButton,down|12593,LButton,up|12619,LButton,down|12626,LButton,up|12652,LButton,down|12659,LButton,up|12685,LButton,down|12692,LButton,up|12718,LButton,down|12725,LButton,up|12751,LButton,down|12758,LButton,up|12784,LButton,down|12791,LButton,up|12817,LButton,down|12824,LButton,up|12850,LButton,down|12857,LButton,up|12883,LButton,down|12890,LButton,up|12916,LButton,down|12923,LButton,up|12949,LButton,down|12956,LButton,up|12982,LButton,down|12989,LButton,up|13015,LButton,down|13022,LButton,up|13048,LButton,down|13055,LButton,up|13081,LButton,down|13088,LButton,up|13105,s,down|13114,LButton,down|13121,LButton,up|13125,LShift,down|13147,LButton,down|13154,LButton,up|13175,LShift,up|13187,LButton,up|13205,s,up|13220,w,down|13260,w,up|13400,LButton,down|13433,LButton,down|13440,LButton,up|13466,LButton,down|13473,LButton,up|13499,LButton,down|13506,LButton,up|13532,LButton,down|13539,LButton,up|13565,LButton,down|13572,LButton,up|13598,LButton,down|13605,LButton,up|13631,LButton,down|13638,LButton,up|13664,LButton,down|13671,LButton,up|13697,LButton,down|13704,LButton,up|13730,LButton,down|13737,LButton,up|13763,LButton,down|13770,LButton,up|13796,LButton,down|13803,LButton,up|13829,LButton,down|13836,LButton,up|13862,LButton,down|13869,LButton,up|13895,LButton,down|13902,LButton,up|13928,LButton,down|13935,LButton,up|13961,LButton,down|13968,LButton,up|13994,LButton,down|14001,LButton,up|14027,LButton,down|14034,LButton,up|14060,LButton,down|14067,LButton,up|14093,LButton,down|14100,LButton,up|14126,LButton,down|14133,LButton,up|14159,LButton,down|14166,LButton,up|14192,LButton,down|14199,LButton,up|14225,LButton,down|14232,LButton,up|14258,LButton,down|14265,LButton,up|14291,LButton,down|14298,LButton,up|14324,LButton,down|14331,LButton,up|14357,LButton,down|14364,LButton,up|14390,LButton,down|14397,LButton,up|14423,LButton,down|14430,LButton,up|14456,LButton,down|14463,LButton,up|14489,LButton,down|14496,LButton,up|14522,LButton,down|14529,LButton,up|14562,LButton,up|"
; Final party swap: slot 2, 300 ms after the last original event, held for 50 ms.
D .= "14862,2,down|14912,2,up|"
for i, s in StrSplit(RTrim(D, "|"), "|")
    ev.Push(StrSplit(s, ","))
OnExit("Cleanup")
SetTimer, __MM_InvokeImported_Anastasya_hE_N3Q_N1D_N1D_N3W_N1D_N1D_N3E_N3E_N3D_N3D_N3_Swap, -1
return

#IfWinActive ahk_exe GenshinImpact.exe
__MM_ImportedEntry_Anastasya_hE_N3Q_N1D_N1D_N3W_N1D_N1D_N3E_N3E_N3D_N3D_N3_Swap:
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



__MM_CanonicalKey_Anastasya_hE_N3Q_N1D_N1D_N3W_N1D_N1D_N3E_N3E_N3D_N3D_N3_Swap(keyName) {
    keyName := Trim(keyName)
    keyName := RegExReplace(keyName, "i)\s+Up$")
    keyName := RegExReplace(keyName, "^[~*$]+")
    keyName := RegExReplace(keyName, "\s+", " ")
    StringLower, keyName, keyName
    return keyName
}

__MM_GetKeyState_Anastasya_hE_N3Q_N1D_N1D_N3W_N1D_N1D_N3E_N3E_N3D_N3D_N3_Swap(keyName, mode := "") {
    global __MM_OriginalTrigger_Anastasya_hE_N3Q_N1D_N1D_N3W_N1D_N1D_N3E_N3E_N3D_N3D_N3_Swap
    canonicalKey := __MM_CanonicalKey_Anastasya_hE_N3Q_N1D_N1D_N3W_N1D_N1D_N3E_N3E_N3D_N3D_N3_Swap(keyName)
    if (canonicalKey = __MM_OriginalTrigger_Anastasya_hE_N3Q_N1D_N1D_N3W_N1D_N1D_N3E_N3E_N3D_N3D_N3_Swap && (mode = "" || mode = "P"))
        return true
    return GetKeyState(keyName, mode)
}

__MM_InvokeImported_Anastasya_hE_N3Q_N1D_N1D_N3W_N1D_N1D_N3E_N3E_N3D_N3D_N3_Swap:
Gosub, __MM_ImportedEntry_Anastasya_hE_N3Q_N1D_N1D_N3W_N1D_N1D_N3E_N3E_N3D_N3D_N3_Swap
return
