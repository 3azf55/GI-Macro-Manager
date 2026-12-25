; Macro Manager generated runner v5
; Original trigger detected automatically: F5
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
__MM_OriginalTrigger_Anastasya_hE_N3Q_2_N3D_N3E_2_N3D_N3E_N1_Swap := "f5"

; Macro Manager export
; UMM Metadata Version: 2
; Character: Nefer
; Macro: hE N3Q 2[N3D] N3E 2[N3D] N3E N1 Swap
; Description: 13.3 sec
; Tooltip: 13.3 sec
; Tags: 60 FPS
; Tag: 60 FPS
; Execution mode: AutoTrigger
; Detected trigger: F5
; Macro trigger: 
; Exported: 20261219115815 UTC

#Requires AutoHotkey v1.1.33+
#NoEnv
#SingleInstance Force
#MaxThreadsPerHotkey 1
SetBatchLines, -1
SendMode Input
ListLines, Off
Process, Priority,, AboveNormal
; Anastasya A2: hE N3Q 2[N3D] N3E 2[N3D] N3E N1
; Tuned on Maguu Kenki (back-dash: S is held through each dash to stay on the target).
; Start in spear-ready state with hold E off cooldown, facing the enemy.
; F5 in game: play.  F8: stop.  Don't touch the mouse/keys while it runs.

DllCall("QueryPerformanceFrequency", "Int64*", freq)
busy := false, abortRun := false, held := {}
ev := []
D := ""
D .= "0,e,down|350,e,up|950,LButton,down|983,LButton,down|990,LButton,up|1016,LButton,down|1023,LButton,up|1049,LButton,down|1056,LButton,up|1082,LButton,down|1089,LButton,up|1115,LButton,down|1122,LButton,up|1148,LButton,down|1155,LButton,up|1181,LButton,down|1188,LButton,up|1214,LButton,down|1221,LButton,up|1247,LButton,down|1254,LButton,up|1280,LButton,down|1287,LButton,up|1313,LButton,down|1320,LButton,up|1346,LButton,down|1353,LButton,up|1379,LButton,down|1386,LButton,up|1412,LButton,down|1419,LButton,up|1445,LButton,down|1452,LButton,up|1478,LButton,down|1485,LButton,up|1511,LButton,down|1518,LButton,up|1544,LButton,down|1551,LButton,up|1577,LButton,down|1584,LButton,up|1610,LButton,down|1617,LButton,up|1643,LButton,down|1650,LButton,up|1676,LButton,down|1683,LButton,up|1709,LButton,down|1716,LButton,up|1742,LButton,down|1749,LButton,up|1775,LButton,down|1782,LButton,up|1808,LButton,down|1815,LButton,up|1841,LButton,down|1848,LButton,up|1874,LButton,down|1881,LButton,up|1907,LButton,down|1914,LButton,up|1940,LButton,down|1947,LButton,up|1973,LButton,down|1980,LButton,up|2013,LButton,up|2050,q,down|2100,q,up|3850,LButton,down|3883,LButton,down|3890,LButton,up|3916,LButton,down|3923,LButton,up|3949,LButton,down|3956,LButton,up|3982,LButton,down|3989,LButton,up|4015,LButton,down|4022,LButton,up|4048,LButton,down|4055,LButton,up|4081,LButton,down|4088,LButton,up|4114,LButton,down|4121,LButton,up|4147,LButton,down|4154,LButton,up|4180,LButton,down|4187,LButton,up|4213,LButton,down|4220,LButton,up|4246,LButton,down|4253,LButton,up|4279,LButton,down|4286,LButton,up|4312,LButton,down|4319,LButton,up|4345,LButton,down|4352,LButton,up|4378,LButton,down|4385,LButton,up|4411,LButton,down|4418,LButton,up|4444,LButton,down|4451,LButton,up|4477,LButton,down|4484,LButton,up|4510,LButton,down|4517,LButton,up|4543,LButton,down|4550,LButton,up|4576,LButton,down|4583,LButton,up|4609,LButton,down|4616,LButton,up|4642,LButton,down|4649,LButton,up|4675,LButton,down|4682,LButton,up|4708,LButton,down|4715,LButton,up|4741,LButton,down|4748,LButton,up|4774,LButton,down|4781,LButton,up|4807,LButton,down|4814,LButton,up|4840,LButton,down|4847,LButton,up|4873,LButton,down|4880,LButton,up|4906,LButton,down|4913,LButton,up|4930,s,down|4939,LButton,down|4946,LButton,up|4950,LShift,down|4972,LButton,down|4979,LButton,up|5000,LShift,up|5012,LButton,up|5030,s,up|5045,w,down|5085,w,up|5225,LButton,down|5258,LButton,down|5265,LButton,up|5291,LButton,down|5298,LButton,up|5324,LButton,down|5331,LButton,up|5357,LButton,down|5364,LButton,up|5390,LButton,down|5397,LButton,up|5423,LButton,down|5430,LButton,up|5456,LButton,down|5463,LButton,up|5489,LButton,down|5496,LButton,up|5522,LButton,down|5529,LButton,up|5555,LButton,down|5562,LButton,up|5588,LButton,down|5595,LButton,up|5621,LButton,down|5628,LButton,up|5654,LButton,down|5661,LButton,up|5687,LButton,down|5694,LButton,up|5720,LButton,down|5727,LButton,up|5753,LButton,down|5760,LButton,up|5786,LButton,down|5793,LButton,up|5819,LButton,down|5826,LButton,up|5852,LButton,down|5859,LButton,up|5885,LButton,down|5892,LButton,up|5918,LButton,down|5925,LButton,up|5951,LButton,down|5958,LButton,up|5984,LButton,down|5991,LButton,up|6017,LButton,down|6024,LButton,up|6050,LButton,down|6057,LButton,up|6083,LButton,down|6090,LButton,up|6116,LButton,down|6123,LButton,up|6149,LButton,down|6156,LButton,up|6182,LButton,down|6189,LButton,up|6215,LButton,down|6222,LButton,up|6248,LButton,down|6255,LButton,up|6281,LButton,down|6288,LButton,up|6305,s,down|6314,LButton,down|6321,LButton,up|6325,LShift,down|6347,LButton,down|6354,LButton,up|6375,LShift,up|6387,LButton,up|6405,s,up|6420,w,down|6460,w,up|6600,LButton,down|6633,LButton,down|6640,LButton,up|6666,LButton,down|6673,LButton,up|6699,LButton,down|6706,LButton,up|6732,LButton,down|6739,LButton,up|6765,LButton,down|6772,LButton,up|6798,LButton,down|6805,LButton,up|6831,LButton,down|6838,LButton,up|6864,LButton,down|6871,LButton,up|6897,LButton,down|6904,LButton,up|6930,LButton,down|6937,LButton,up|6963,LButton,down|6970,LButton,up|6996,LButton,down|7003,LButton,up|7029,LButton,down|7036,LButton,up|7062,LButton,down|7069,LButton,up|7095,LButton,down|7102,LButton,up|7128,LButton,down|7135,LButton,up|7161,LButton,down|7168,LButton,up|7194,LButton,down|7201,LButton,up|7227,LButton,down|7234,LButton,up|7260,LButton,down|7267,LButton,up|7293,LButton,down|7300,LButton,up|7326,LButton,down|7333,LButton,up|7359,LButton,down|7366,LButton,up|7392,LButton,down|7399,LButton,up|7425,LButton,down|7432,LButton,up|7458,LButton,down|7465,LButton,up|7491,LButton,down|7498,LButton,up|7524,LButton,down|7531,LButton,up|7557,LButton,down|7564,LButton,up|7590,LButton,down|7597,LButton,up|7623,LButton,down|7630,LButton,up|7663,LButton,up|7700,e,down|7730,e,up|8500,LButton,down|8533,LButton,down|8540,LButton,up|8566,LButton,down|8573,LButton,up|8599,LButton,down|8606,LButton,up|8632,LButton,down|8639,LButton,up|8665,LButton,down|8672,LButton,up|8698,LButton,down|8705,LButton,up|8731,LButton,down|"
D .= "8738,LButton,up|8764,LButton,down|8771,LButton,up|8797,LButton,down|8804,LButton,up|8830,LButton,down|8837,LButton,up|8863,LButton,down|8870,LButton,up|8896,LButton,down|8903,LButton,up|8929,LButton,down|8936,LButton,up|8962,LButton,down|8969,LButton,up|8995,LButton,down|9002,LButton,up|9028,LButton,down|9035,LButton,up|9061,LButton,down|9068,LButton,up|9094,LButton,down|9101,LButton,up|9127,LButton,down|9134,LButton,up|9160,LButton,down|9167,LButton,up|9193,LButton,down|9200,LButton,up|9226,LButton,down|9233,LButton,up|9259,LButton,down|9266,LButton,up|9292,LButton,down|9299,LButton,up|9325,LButton,down|9332,LButton,up|9358,LButton,down|9365,LButton,up|9391,LButton,down|9398,LButton,up|9424,LButton,down|9431,LButton,up|9457,LButton,down|9464,LButton,up|9490,LButton,down|9497,LButton,up|9523,LButton,down|9530,LButton,up|9556,LButton,down|9563,LButton,up|9580,s,down|9589,LButton,down|9596,LButton,up|9600,LShift,down|9622,LButton,down|9629,LButton,up|9650,LShift,up|9662,LButton,up|9680,s,up|9695,w,down|9735,w,up|9875,LButton,down|9908,LButton,down|9915,LButton,up|9941,LButton,down|9948,LButton,up|9974,LButton,down|9981,LButton,up|10007,LButton,down|10014,LButton,up|10040,LButton,down|10047,LButton,up|10073,LButton,down|10080,LButton,up|10106,LButton,down|10113,LButton,up|10139,LButton,down|10146,LButton,up|10172,LButton,down|10179,LButton,up|10205,LButton,down|10212,LButton,up|10238,LButton,down|10245,LButton,up|10271,LButton,down|10278,LButton,up|10304,LButton,down|10311,LButton,up|10337,LButton,down|10344,LButton,up|10370,LButton,down|10377,LButton,up|10403,LButton,down|10410,LButton,up|10436,LButton,down|10443,LButton,up|10469,LButton,down|10476,LButton,up|10502,LButton,down|10509,LButton,up|10535,LButton,down|10542,LButton,up|10568,LButton,down|10575,LButton,up|10601,LButton,down|10608,LButton,up|10634,LButton,down|10641,LButton,up|10667,LButton,down|10674,LButton,up|10700,LButton,down|10707,LButton,up|10733,LButton,down|10740,LButton,up|10766,LButton,down|10773,LButton,up|10799,LButton,down|10806,LButton,up|10832,LButton,down|10839,LButton,up|10865,LButton,down|10872,LButton,up|10898,LButton,down|10905,LButton,up|10931,LButton,down|10938,LButton,up|10955,s,down|10964,LButton,down|10971,LButton,up|10975,LShift,down|10997,LButton,down|11004,LButton,up|11025,LShift,up|11037,LButton,up|11055,s,up|11070,w,down|11110,w,up|11250,LButton,down|11283,LButton,down|11290,LButton,up|11316,LButton,down|11323,LButton,up|11349,LButton,down|11356,LButton,up|11382,LButton,down|11389,LButton,up|11415,LButton,down|11422,LButton,up|11448,LButton,down|11455,LButton,up|11481,LButton,down|11488,LButton,up|11514,LButton,down|11521,LButton,up|11547,LButton,down|11554,LButton,up|11580,LButton,down|11587,LButton,up|11613,LButton,down|11620,LButton,up|11646,LButton,down|11653,LButton,up|11679,LButton,down|11686,LButton,up|11712,LButton,down|11719,LButton,up|11745,LButton,down|11752,LButton,up|11778,LButton,down|11785,LButton,up|11811,LButton,down|11818,LButton,up|11844,LButton,down|11851,LButton,up|11877,LButton,down|11884,LButton,up|11910,LButton,down|11917,LButton,up|11943,LButton,down|11950,LButton,up|11976,LButton,down|11983,LButton,up|12009,LButton,down|12016,LButton,up|12042,LButton,down|12049,LButton,up|12075,LButton,down|12082,LButton,up|12108,LButton,down|12115,LButton,up|12141,LButton,down|12148,LButton,up|12174,LButton,down|12181,LButton,up|12207,LButton,down|12214,LButton,up|12240,LButton,down|12247,LButton,up|12273,LButton,down|12280,LButton,up|12313,LButton,up|12350,e,down|12380,e,up|13150,LButton,down|13183,LButton,down|13190,LButton,up|13216,LButton,down|13223,LButton,up|13249,LButton,down|13256,LButton,up|13282,LButton,down|13289,LButton,up|13322,LButton,up|"
; Final party swap: slot 2, 300 ms after the last original event, held for 50 ms.
D .= "13622,2,down|13672,2,up|"
for i, s in StrSplit(RTrim(D, "|"), "|")
    ev.Push(StrSplit(s, ","))
OnExit("Cleanup")
SetTimer, __MM_InvokeImported_Anastasya_hE_N3Q_2_N3D_N3E_2_N3D_N3E_N1_Swap, -1
return

#IfWinActive ahk_exe GenshinImpact.exe
__MM_ImportedEntry_Anastasya_hE_N3Q_2_N3D_N3E_2_N3D_N3E_N1_Swap:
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



__MM_CanonicalKey_Anastasya_hE_N3Q_2_N3D_N3E_2_N3D_N3E_N1_Swap(keyName) {
    keyName := Trim(keyName)
    keyName := RegExReplace(keyName, "i)\s+Up$")
    keyName := RegExReplace(keyName, "^[~*$]+")
    keyName := RegExReplace(keyName, "\s+", " ")
    StringLower, keyName, keyName
    return keyName
}

__MM_GetKeyState_Anastasya_hE_N3Q_2_N3D_N3E_2_N3D_N3E_N1_Swap(keyName, mode := "") {
    global __MM_OriginalTrigger_Anastasya_hE_N3Q_2_N3D_N3E_2_N3D_N3E_N1_Swap
    canonicalKey := __MM_CanonicalKey_Anastasya_hE_N3Q_2_N3D_N3E_2_N3D_N3E_N1_Swap(keyName)
    if (canonicalKey = __MM_OriginalTrigger_Anastasya_hE_N3Q_2_N3D_N3E_2_N3D_N3E_N1_Swap && (mode = "" || mode = "P"))
        return true
    return GetKeyState(keyName, mode)
}

__MM_InvokeImported_Anastasya_hE_N3Q_2_N3D_N3E_2_N3D_N3E_N1_Swap:
Gosub, __MM_ImportedEntry_Anastasya_hE_N3Q_2_N3D_N3E_2_N3D_N3E_N1_Swap
return
