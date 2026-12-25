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
__MM_OriginalTrigger_Anastasya_Anastasya_8N1_5N3_3E_Swap_60fps := "f7"

#Requires AutoHotkey v1.1.33+
#NoEnv
#SingleInstance Force
#MaxThreadsPerHotkey 1
SetBatchLines, -1
SendMode Input
ListLines, Off
Process, Priority,, AboveNormal
; Anastasya 8N1 5N3 3E: hE N3Q N1D N1D N3W 3[N1D N1D N3E]
; New build (talents 1/8/8), 60 fps, tuned on Ruin Guard. No back-dash, mouse never moves.
; Start with hold E and burst off cooldown, facing the enemy.
; F7 in game: play.  F8: stop.  Don't touch the mouse/keys while it runs.

DllCall("QueryPerformanceFrequency", "Int64*", freq)
busy := false, abortRun := false, held := {}
ev := []
D := ""
D .= "0,e,down|350,e,up|850,LButton,down|883,LButton,down|890,LButton,up|916,LButton,down|923,LButton,up|949,LButton,down|956,LButton,up|982,LButton,down|989,LButton,up|1015,LButton,down|1022,LButton,up|1048,LButton,down|1055,LButton,up|1081,LButton,down|1088,LButton,up|1114,LButton,down|1121,LButton,up|1147,LButton,down|1154,LButton,up|1180,LButton,down|1187,LButton,up|1213,LButton,down|1220,LButton,up|1246,LButton,down|1253,LButton,up|1279,LButton,down|1286,LButton,up|1312,LButton,down|1319,LButton,up|1345,LButton,down|1352,LButton,up|1378,LButton,down|1385,LButton,up|1411,LButton,down|1418,LButton,up|1444,LButton,down|1451,LButton,up|1477,LButton,down|1484,LButton,up|1510,LButton,down|1517,LButton,up|1543,LButton,down|1550,LButton,up|1576,LButton,down|1583,LButton,up|1609,LButton,down|1616,LButton,up|1642,LButton,down|1649,LButton,up|1675,LButton,down|1682,LButton,up|1708,LButton,down|1715,LButton,up|1741,LButton,down|1748,LButton,up|1774,LButton,down|1781,LButton,up|1807,LButton,down|1814,LButton,up|1840,LButton,down|1847,LButton,up|1873,LButton,down|1880,LButton,up|1913,LButton,up|1950,q,down|2000,q,up|3750,LButton,down|3783,LButton,down|3790,LButton,up|3816,LButton,down|3823,LButton,up|3849,LButton,down|3856,LButton,up|3882,LButton,down|3889,LButton,up|3900,LShift,down|3922,LButton,up|3950,LShift,up|3960,w,down|4000,w,up|4175,LButton,down|4208,LButton,down|4215,LButton,up|4241,LButton,down|4248,LButton,up|4274,LButton,down|4281,LButton,up|4307,LButton,down|4314,LButton,up|4325,LShift,down|4347,LButton,up|4375,LShift,up|4385,w,down|4425,w,up|4600,LButton,down|4633,LButton,down|4640,LButton,up|4666,LButton,down|4673,LButton,up|4699,LButton,down|4706,LButton,up|4732,LButton,down|4739,LButton,up|4765,LButton,down|4772,LButton,up|4798,LButton,down|4805,LButton,up|4831,LButton,down|4838,LButton,up|4864,LButton,down|4871,LButton,up|4897,LButton,down|4904,LButton,up|4930,LButton,down|4937,LButton,up|4963,LButton,down|4970,LButton,up|4996,LButton,down|5003,LButton,up|5029,LButton,down|5036,LButton,up|5062,LButton,down|5069,LButton,up|5095,LButton,down|5102,LButton,up|5128,LButton,down|5135,LButton,up|5161,LButton,down|5168,LButton,up|5194,LButton,down|5201,LButton,up|5227,LButton,down|5234,LButton,up|5260,LButton,down|5267,LButton,up|5293,LButton,down|5300,LButton,up|5326,LButton,down|5333,LButton,up|5366,LButton,up|5650,w,down|6050,w,up|6100,LButton,down|6133,LButton,down|6140,LButton,up|6166,LButton,down|6173,LButton,up|6199,LButton,down|6206,LButton,up|6232,LButton,down|6239,LButton,up|6250,LShift,down|6272,LButton,up|6300,LShift,up|6310,w,down|6350,w,up|6525,LButton,down|6558,LButton,down|6565,LButton,up|6591,LButton,down|6598,LButton,up|6624,LButton,down|6631,LButton,up|6657,LButton,down|6664,LButton,up|6675,LShift,down|6697,LButton,up|6725,LShift,up|6735,w,down|6775,w,up|6950,LButton,down|6983,LButton,down|6990,LButton,up|7016,LButton,down|7023,LButton,up|7049,LButton,down|7056,LButton,up|7082,LButton,down|7089,LButton,up|7115,LButton,down|7122,LButton,up|7148,LButton,down|7155,LButton,up|7181,LButton,down|7188,LButton,up|7214,LButton,down|7221,LButton,up|7247,LButton,down|7254,LButton,up|7280,LButton,down|7287,LButton,up|7313,LButton,down|7320,LButton,up|7346,LButton,down|7353,LButton,up|7379,LButton,down|7386,LButton,up|7412,LButton,down|7419,LButton,up|7445,LButton,down|7452,LButton,up|7478,LButton,down|7485,LButton,up|7511,LButton,down|7518,LButton,up|7544,LButton,down|7551,LButton,up|7577,LButton,down|7584,LButton,up|7610,LButton,down|7617,LButton,up|7643,LButton,down|7650,LButton,up|7676,LButton,down|7683,LButton,up|7709,LButton,down|7716,LButton,up|7742,LButton,down|7749,LButton,up|7775,LButton,down|7782,LButton,up|7808,LButton,down|7815,LButton,up|7841,LButton,down|7848,LButton,up|7874,LButton,down|7881,LButton,up|7907,LButton,down|7914,LButton,up|7940,LButton,down|7947,LButton,up|7973,LButton,down|7980,LButton,up|8013,LButton,up|8050,e,down|8080,e,up|8850,LButton,down|8883,LButton,down|8890,LButton,up|8916,LButton,down|8923,LButton,up|8949,LButton,down|8956,LButton,up|8982,LButton,down|8989,LButton,up|9000,LShift,down|9022,LButton,up|9050,LShift,up|9060,w,down|9100,w,up|9275,LButton,down|9308,LButton,down|9315,LButton,up|9341,LButton,down|9348,LButton,up|9374,LButton,down|9381,LButton,up|9407,LButton,down|9414,LButton,up|9425,LShift,down|9447,LButton,up|9475,LShift,up|9485,w,down|9525,w,up|9700,LButton,down|9733,LButton,down|9740,LButton,up|9766,LButton,down|9773,LButton,up|9799,LButton,down|9806,LButton,up|9832,LButton,down|9839,LButton,up|9865,LButton,down|9872,LButton,up|9898,LButton,down|9905,LButton,up|9931,LButton,down|9938,LButton,up|9964,LButton,down|9971,LButton,up|9997,LButton,down|10004,LButton,up|10030,LButton,down|10037,LButton,up|10063,LButton,down|10070,LButton,up|10096,LButton,down|10103,LButton,up|10129,LButton,down|10136,LButton,up|10162,LButton,down|10169,LButton,up|10195,LButton,down|10202,LButton,up|10228,LButton,down|10235,LButton,up|10261,LButton,down|"
D .= "10268,LButton,up|10294,LButton,down|10301,LButton,up|10327,LButton,down|10334,LButton,up|10360,LButton,down|10367,LButton,up|10393,LButton,down|10400,LButton,up|10426,LButton,down|10433,LButton,up|10459,LButton,down|10466,LButton,up|10492,LButton,down|10499,LButton,up|10525,LButton,down|10532,LButton,up|10558,LButton,down|10565,LButton,up|10591,LButton,down|10598,LButton,up|10624,LButton,down|10631,LButton,up|10657,LButton,down|10664,LButton,up|10690,LButton,down|10697,LButton,up|10723,LButton,down|10730,LButton,up|10763,LButton,up|10800,e,down|10830,e,up|11600,LButton,down|11633,LButton,down|11640,LButton,up|11666,LButton,down|11673,LButton,up|11699,LButton,down|11706,LButton,up|11732,LButton,down|11739,LButton,up|11750,LShift,down|11772,LButton,up|11800,LShift,up|11810,w,down|11850,w,up|12025,LButton,down|12058,LButton,down|12065,LButton,up|12091,LButton,down|12098,LButton,up|12124,LButton,down|12131,LButton,up|12157,LButton,down|12164,LButton,up|12175,LShift,down|12197,LButton,up|12225,LShift,up|12235,w,down|12275,w,up|12450,LButton,down|12483,LButton,down|12490,LButton,up|12516,LButton,down|12523,LButton,up|12549,LButton,down|12556,LButton,up|12582,LButton,down|12589,LButton,up|12615,LButton,down|12622,LButton,up|12648,LButton,down|12655,LButton,up|12681,LButton,down|12688,LButton,up|12714,LButton,down|12721,LButton,up|12747,LButton,down|12754,LButton,up|12780,LButton,down|12787,LButton,up|12813,LButton,down|12820,LButton,up|12846,LButton,down|12853,LButton,up|12879,LButton,down|12886,LButton,up|12912,LButton,down|12919,LButton,up|12945,LButton,down|12952,LButton,up|12978,LButton,down|12985,LButton,up|13011,LButton,down|13018,LButton,up|13044,LButton,down|13051,LButton,up|13077,LButton,down|13084,LButton,up|13110,LButton,down|13117,LButton,up|13143,LButton,down|13150,LButton,up|13176,LButton,down|13183,LButton,up|13209,LButton,down|13216,LButton,up|13242,LButton,down|13249,LButton,up|13275,LButton,down|13282,LButton,up|13308,LButton,down|13315,LButton,up|13341,LButton,down|13348,LButton,up|13374,LButton,down|13381,LButton,up|13407,LButton,down|13414,LButton,up|13440,LButton,down|13447,LButton,up|13473,LButton,down|13480,LButton,up|13513,LButton,up|13550,e,down|13580,e,up|"
; Slot 2 after E3. Seven taps at 250 ms intervals, ending at 15.850 s.
D .= "14300,2,down|14350,2,up|14550,2,down|14600,2,up|14800,2,down|14850,2,up|15050,2,down|15100,2,up|15300,2,down|15350,2,up|15550,2,down|15600,2,up|15800,2,down|15850,2,up|"
for i, s in StrSplit(RTrim(D, "|"), "|")
    ev.Push(StrSplit(s, ","))
OnExit("Cleanup")
SetTimer, __MM_InvokeImported_Anastasya_Anastasya_8N1_5N3_3E_Swap_60fps, -1
return

#IfWinActive ahk_exe GenshinImpact.exe
__MM_ImportedEntry_Anastasya_Anastasya_8N1_5N3_3E_Swap_60fps:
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
    if (!target)
        return
    busy := true, abortRun := false
    SwapTrace("start", 0, true)
    DllCall("winmm\timeBeginPeriod", "UInt", 1)
    ; One high-resolution timer per run. Older Windows builds fall back to Sleep.
    wakeTimer := DllCall("CreateWaitableTimerExW", "Ptr", 0, "Ptr", 0, "UInt", 2, "UInt", 0x100002, "Ptr")
    try {
        start := NowMs()
        for i, e in ev {
            if (!WaitFor(e[1], wakeTimer) || abortRun || !WinActive("ahk_id " target)) {
                SwapTrace("cancelled", NowMs() - start)
                break
            }
            k := e[2]
            if (e[3] = "down") {
                SendInput, {Blind}{%k% down}
                held[k] := 1
            } else {
                SendInput, {Blind}{%k% up}
                held.Delete(k)
                if (e[1] = 13580 && k = "e")
                    SwapTrace("E3-up", NowMs() - start)
                if (k = "2")
                    SwapTrace("slot2-up", NowMs() - start)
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

SwapTrace(stage, elapsed := 0, reset := false) {
    ; Only this macro's current run, no physical input or game data.
    try {
        logFile := FileOpen(A_Temp . "\Anastasya-8N1-Swap.txt", reset ? "w" : "a", "UTF-8-RAW")
        if IsObject(logFile) {
            logFile.WriteLine(stage . " " . Round(elapsed) . " ms")
            logFile.Close()
        }
    } catch err {
        return
    }
}

Cleanup(reason, code) {
    ReleaseHeld()
}


__MM_CanonicalKey_Anastasya_Anastasya_8N1_5N3_3E_Swap_60fps(keyName) {
    keyName := Trim(keyName)
    keyName := RegExReplace(keyName, "i)\s+Up$")
    keyName := RegExReplace(keyName, "^[~*$]+")
    keyName := RegExReplace(keyName, "\s+", " ")
    StringLower, keyName, keyName
    return keyName
}

__MM_GetKeyState_Anastasya_Anastasya_8N1_5N3_3E_Swap_60fps(keyName, mode := "") {
    global __MM_OriginalTrigger_Anastasya_Anastasya_8N1_5N3_3E_Swap_60fps
    canonicalKey := __MM_CanonicalKey_Anastasya_Anastasya_8N1_5N3_3E_Swap_60fps(keyName)
    if (canonicalKey = __MM_OriginalTrigger_Anastasya_Anastasya_8N1_5N3_3E_Swap_60fps && (mode = "" || mode = "P"))
        return true
    return GetKeyState(keyName, mode)
}

__MM_InvokeImported_Anastasya_Anastasya_8N1_5N3_3E_Swap_60fps:
Gosub, __MM_ImportedEntry_Anastasya_Anastasya_8N1_5N3_3E_Swap_60fps
return
