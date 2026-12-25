; Macro Manager generated runner v5
; Original trigger detected automatically: $*XButton2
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
Process, Priority,, High
SetWorkingDir, %A_ScriptDir%
__MM_OriginalTrigger_Skirk_9N2_2N5_N3_2 := "xbutton2"

; Macro Manager export
; UMM Metadata Version: 2
; Character: Skirk
; Macro: 9N2 2N5 N3
; Description: With Burst
; Tooltip: With Burst
; Tags: 60 FPS, TESTING
; Tag: 60 FPS, TESTING
; Execution mode: AutoTrigger
; Detected trigger: $*XButton2
; Exported: 20260808154839 UTC


#NoEnv
#SingleInstance Force
#Persistent
#InstallMouseHook
#UseHook On
#MaxThreads 20
#MaxThreadsPerHotkey 1
SendMode Input
SetBatchLines, -1
ListLines, Off
SetKeyDelay, -1, -1
SetMouseDelay, -1
SetWinDelay, -1
SetControlDelay, -1
SetDefaultMouseSpeed, 0
Process, Priority,, High
Thread, Interrupt, 0

global gRunning := false
global gAbort := false
global gQpcFreq := 0
global gActions := []
global gQDown := false
global gEDown := false
global gShiftDown := false
global gLButtonDown := false

DllCall("Kernel32\QueryPerformanceFrequency", "Int64*", gQpcFreq)
DllCall("Kernel32\SetThreadPriority", "Ptr", DllCall("Kernel32\GetCurrentThread", "Ptr"), "Int", 2)
DllCall("winmm\timeBeginPeriod", "UInt", 1)
OnExit, ScriptCleanup
BuildActions()
SetTimer, __MM_InvokeImported_Skirk_9N2_2N5_N3_2, -1
return

; Hold Forward/XButton2 to run and continuously repeat the complete 14.780 s cycle.
__MM_ImportedEntry_Skirk_9N2_2N5_N3_2:
if (gRunning)
    return
gRunning := true
gAbort := false
while (!gAbort && __MM_GetKeyState_Skirk_9N2_2N5_N3_2("XButton2", "P"))
{
    if (!PlayOneCycle())
        break
}
ReleaseSyntheticInputs()
gRunning := false
return

; This separate release hotkey reduces abort latency further.
__MM_ImportedEntryUp_Skirk_9N2_2N5_N3_2:
gAbort := true
return

; Optional emergency exit.
^!F12::ExitApp

ScriptCleanup:
gAbort := true
ReleaseSyntheticInputs()
DllCall("winmm\timeEndPeriod", "UInt", 1)
return

PlayOneCycle() {
    global gActions, gAbort
    DllCall("Kernel32\QueryPerformanceCounter", "Int64*", startCounter)

    for index, action in gActions
    {
        if (!WaitUntilTarget(startCounter, action[1]))
            return false
        if (gAbort || !__MM_GetKeyState_Skirk_9N2_2N5_N3_2("XButton2", "P"))
            return false
        if (!DispatchAction(action))
            return false
    }
    return true
}

; Uses absolute QPC targets, not chained Sleep delays, so scheduler delays do not accumulate.
; Long waits are checked in <=2 ms chunks; the final ~1.2 ms is a QPC spin for accuracy.
WaitUntilTarget(startCounter, targetMs) {
    global gQpcFreq, gAbort
    targetCounter := startCounter + (targetMs * gQpcFreq / 1000.0)

    loop
    {
        if (gAbort || !__MM_GetKeyState_Skirk_9N2_2N5_N3_2("XButton2", "P"))
            return false

        DllCall("Kernel32\QueryPerformanceCounter", "Int64*", nowCounter)
        remainingMs := (targetCounter - nowCounter) * 1000.0 / gQpcFreq
        if (remainingMs <= 0)
            return true

        if (remainingMs > 3.2)
        {
            napMs := Floor(remainingMs - 1.2)
            if (napMs > 2)
                napMs := 2
            DllCall("Kernel32\Sleep", "UInt", napMs)
        }
        else if (remainingMs > 1.2)
        {
            DllCall("Kernel32\Sleep", "UInt", 0)
        }
        ; At <=1.2 ms, intentionally spin until the exact QPC target.
    }
}

DispatchAction(action) {
    global gQDown, gEDown, gShiftDown, gLButtonDown
    kind := action[2]
    code := action[3]
    isDown := action[4]

    if (kind = "K")
    {
        if (!SendKeyboardInput(code, isDown))
            return false
        if (code = 0x51)
            gQDown := isDown
        else if (code = 0x45)
            gEDown := isDown
        else if (code = 0x10)
            gShiftDown := isDown
        return true
    }

    if (kind = "M")
    {
        if (code != 0)
            return false
        if (!SendLeftMouseInput(isDown))
            return false
        gLButtonDown := isDown
        return true
    }
    return false
}

; Direct Win32 SendInput avoids AHK command-level key/mouse delays.
SendKeyboardInput(vk, isDown) {
    static INPUT_KEYBOARD := 1, KEYEVENTF_KEYUP := 0x0002
    inputSize := (A_PtrSize = 8) ? 40 : 28
    dataOffset := (A_PtrSize = 8) ? 8 : 4
    VarSetCapacity(input, inputSize, 0)
    NumPut(INPUT_KEYBOARD, input, 0, "UInt")
    NumPut(vk, input, dataOffset, "UShort")
    NumPut(0, input, dataOffset + 2, "UShort")
    NumPut(isDown ? 0 : KEYEVENTF_KEYUP, input, dataOffset + 4, "UInt")
    return DllCall("User32\SendInput", "UInt", 1, "Ptr", &input, "Int", inputSize) = 1
}

SendLeftMouseInput(isDown) {
    static INPUT_MOUSE := 0, MOUSEEVENTF_LEFTDOWN := 0x0002, MOUSEEVENTF_LEFTUP := 0x0004
    inputSize := (A_PtrSize = 8) ? 40 : 28
    dataOffset := (A_PtrSize = 8) ? 8 : 4
    VarSetCapacity(input, inputSize, 0)
    NumPut(INPUT_MOUSE, input, 0, "UInt")
    NumPut(isDown ? MOUSEEVENTF_LEFTDOWN : MOUSEEVENTF_LEFTUP, input, dataOffset + 12, "UInt")
    return DllCall("User32\SendInput", "UInt", 1, "Ptr", &input, "Int", inputSize) = 1
}

ReleaseSyntheticInputs() {
    global gQDown, gEDown, gShiftDown, gLButtonDown
    if (gQDown)
        SendKeyboardInput(0x51, false)
    if (gEDown)
        SendKeyboardInput(0x45, false)
    if (gShiftDown)
        SendKeyboardInput(0x10, false)
    if (gLButtonDown)
        SendLeftMouseInput(false)
    gQDown := false
    gEDown := false
    gShiftDown := false
    gLButtonDown := false
}

BuildActions() {
    global gActions
    ; [absolute_time_ms, kind(K/M), VK_or_button_code, isDown]
    gActions.Push([0, "K", 0x51, true]) ; 001 Q down
    gActions.Push([20, "K", 0x51, false]) ; 002 Q up
    gActions.Push([2100, "K", 0x45, true]) ; 003 E down
    gActions.Push([2120, "K", 0x45, false]) ; 004 E up
    gActions.Push([2420, "M", 0, true]) ; 005 LButton down
    gActions.Push([2460, "M", 0, false]) ; 006 LButton up
    gActions.Push([2500, "M", 0, true]) ; 007 LButton down
    gActions.Push([2540, "M", 0, false]) ; 008 LButton up
    gActions.Push([2580, "M", 0, true]) ; 009 LButton down
    gActions.Push([2620, "M", 0, false]) ; 010 LButton up
    gActions.Push([2660, "M", 0, true]) ; 011 LButton down
    gActions.Push([2700, "M", 0, false]) ; 012 LButton up
    gActions.Push([2740, "M", 0, true]) ; 013 LButton down
    gActions.Push([2780, "M", 0, false]) ; 014 LButton up
    gActions.Push([2830, "K", 0x10, true]) ; 015 Shift down
    gActions.Push([2850, "K", 0x10, false]) ; 016 Shift up
    gActions.Push([3060, "M", 0, true]) ; 017 LButton down
    gActions.Push([3100, "M", 0, false]) ; 018 LButton up
    gActions.Push([3140, "M", 0, true]) ; 019 LButton down
    gActions.Push([3180, "M", 0, false]) ; 020 LButton up
    gActions.Push([3220, "M", 0, true]) ; 021 LButton down
    gActions.Push([3260, "M", 0, false]) ; 022 LButton up
    gActions.Push([3300, "M", 0, true]) ; 023 LButton down
    gActions.Push([3340, "M", 0, false]) ; 024 LButton up
    gActions.Push([3380, "M", 0, true]) ; 025 LButton down
    gActions.Push([3420, "M", 0, false]) ; 026 LButton up
    gActions.Push([3470, "K", 0x10, true]) ; 027 Shift down
    gActions.Push([3490, "K", 0x10, false]) ; 028 Shift up
    gActions.Push([3700, "M", 0, true]) ; 029 LButton down
    gActions.Push([3740, "M", 0, false]) ; 030 LButton up
    gActions.Push([3780, "M", 0, true]) ; 031 LButton down
    gActions.Push([3820, "M", 0, false]) ; 032 LButton up
    gActions.Push([3860, "M", 0, true]) ; 033 LButton down
    gActions.Push([3900, "M", 0, false]) ; 034 LButton up
    gActions.Push([3940, "M", 0, true]) ; 035 LButton down
    gActions.Push([3980, "M", 0, false]) ; 036 LButton up
    gActions.Push([4020, "M", 0, true]) ; 037 LButton down
    gActions.Push([4320, "M", 0, false]) ; 038 LButton up
    gActions.Push([4920, "M", 0, true]) ; 039 LButton down
    gActions.Push([4960, "M", 0, false]) ; 040 LButton up
    gActions.Push([5000, "M", 0, true]) ; 041 LButton down
    gActions.Push([5040, "M", 0, false]) ; 042 LButton up
    gActions.Push([5080, "M", 0, true]) ; 043 LButton down
    gActions.Push([5120, "M", 0, false]) ; 044 LButton up
    gActions.Push([5160, "M", 0, true]) ; 045 LButton down
    gActions.Push([5200, "M", 0, false]) ; 046 LButton up
    gActions.Push([5240, "M", 0, true]) ; 047 LButton down
    gActions.Push([5280, "M", 0, false]) ; 048 LButton up
    gActions.Push([5330, "K", 0x10, true]) ; 049 Shift down
    gActions.Push([5350, "K", 0x10, false]) ; 050 Shift up
    gActions.Push([5560, "M", 0, true]) ; 051 LButton down
    gActions.Push([5600, "M", 0, false]) ; 052 LButton up
    gActions.Push([5640, "M", 0, true]) ; 053 LButton down
    gActions.Push([5680, "M", 0, false]) ; 054 LButton up
    gActions.Push([5720, "M", 0, true]) ; 055 LButton down
    gActions.Push([5760, "M", 0, false]) ; 056 LButton up
    gActions.Push([5800, "M", 0, true]) ; 057 LButton down
    gActions.Push([5840, "M", 0, false]) ; 058 LButton up
    gActions.Push([5880, "M", 0, true]) ; 059 LButton down
    gActions.Push([5920, "M", 0, false]) ; 060 LButton up
    gActions.Push([5970, "K", 0x10, true]) ; 061 Shift down
    gActions.Push([5990, "K", 0x10, false]) ; 062 Shift up
    gActions.Push([6200, "M", 0, true]) ; 063 LButton down
    gActions.Push([6240, "M", 0, false]) ; 064 LButton up
    gActions.Push([6280, "M", 0, true]) ; 065 LButton down
    gActions.Push([6320, "M", 0, false]) ; 066 LButton up
    gActions.Push([6360, "M", 0, true]) ; 067 LButton down
    gActions.Push([6400, "M", 0, false]) ; 068 LButton up
    gActions.Push([6440, "M", 0, true]) ; 069 LButton down
    gActions.Push([6480, "M", 0, false]) ; 070 LButton up
    gActions.Push([6520, "M", 0, true]) ; 071 LButton down
    gActions.Push([6560, "M", 0, false]) ; 072 LButton up
    gActions.Push([6600, "M", 0, true]) ; 073 LButton down
    gActions.Push([6640, "M", 0, false]) ; 074 LButton up
    gActions.Push([6680, "M", 0, true]) ; 075 LButton down
    gActions.Push([6720, "M", 0, false]) ; 076 LButton up
    gActions.Push([6760, "M", 0, true]) ; 077 LButton down
    gActions.Push([6800, "M", 0, false]) ; 078 LButton up
    gActions.Push([6840, "M", 0, true]) ; 079 LButton down
    gActions.Push([6880, "M", 0, false]) ; 080 LButton up
    gActions.Push([6920, "M", 0, true]) ; 081 LButton down
    gActions.Push([6960, "M", 0, false]) ; 082 LButton up
    gActions.Push([7000, "M", 0, true]) ; 083 LButton down
    gActions.Push([7040, "M", 0, false]) ; 084 LButton up
    gActions.Push([7080, "M", 0, true]) ; 085 LButton down
    gActions.Push([7120, "M", 0, false]) ; 086 LButton up
    gActions.Push([7160, "M", 0, true]) ; 087 LButton down
    gActions.Push([7200, "M", 0, false]) ; 088 LButton up
    gActions.Push([7240, "M", 0, true]) ; 089 LButton down
    gActions.Push([7280, "M", 0, false]) ; 090 LButton up
    gActions.Push([7320, "M", 0, true]) ; 091 LButton down
    gActions.Push([7360, "M", 0, false]) ; 092 LButton up
    gActions.Push([7400, "M", 0, true]) ; 093 LButton down
    gActions.Push([7440, "M", 0, false]) ; 094 LButton up
    gActions.Push([7480, "M", 0, true]) ; 095 LButton down
    gActions.Push([7520, "M", 0, false]) ; 096 LButton up
    gActions.Push([7560, "M", 0, true]) ; 097 LButton down
    gActions.Push([7600, "M", 0, false]) ; 098 LButton up
    gActions.Push([7640, "M", 0, true]) ; 099 LButton down
    gActions.Push([7680, "M", 0, false]) ; 100 LButton up
    gActions.Push([7720, "M", 0, true]) ; 101 LButton down
    gActions.Push([7760, "M", 0, false]) ; 102 LButton up
    gActions.Push([7800, "M", 0, true]) ; 103 LButton down
    gActions.Push([7840, "M", 0, false]) ; 104 LButton up
    gActions.Push([7880, "M", 0, true]) ; 105 LButton down
    gActions.Push([7920, "M", 0, false]) ; 106 LButton up
    gActions.Push([7960, "M", 0, true]) ; 107 LButton down
    gActions.Push([8000, "M", 0, false]) ; 108 LButton up
    gActions.Push([8040, "M", 0, true]) ; 109 LButton down
    gActions.Push([8080, "M", 0, false]) ; 110 LButton up
    gActions.Push([8530, "K", 0x10, true]) ; 111 Shift down
    gActions.Push([8550, "K", 0x10, false]) ; 112 Shift up
    gActions.Push([8760, "M", 0, true]) ; 113 LButton down
    gActions.Push([8800, "M", 0, false]) ; 114 LButton up
    gActions.Push([8840, "M", 0, true]) ; 115 LButton down
    gActions.Push([8880, "M", 0, false]) ; 116 LButton up
    gActions.Push([8920, "M", 0, true]) ; 117 LButton down
    gActions.Push([8960, "M", 0, false]) ; 118 LButton up
    gActions.Push([9000, "M", 0, true]) ; 119 LButton down
    gActions.Push([9040, "M", 0, false]) ; 120 LButton up
    gActions.Push([9080, "M", 0, true]) ; 121 LButton down
    gActions.Push([9120, "M", 0, false]) ; 122 LButton up
    gActions.Push([9170, "K", 0x10, true]) ; 123 Shift down
    gActions.Push([9190, "K", 0x10, false]) ; 124 Shift up
    gActions.Push([9400, "M", 0, true]) ; 125 LButton down
    gActions.Push([9440, "M", 0, false]) ; 126 LButton up
    gActions.Push([9480, "M", 0, true]) ; 127 LButton down
    gActions.Push([9520, "M", 0, false]) ; 128 LButton up
    gActions.Push([9560, "M", 0, true]) ; 129 LButton down
    gActions.Push([9600, "M", 0, false]) ; 130 LButton up
    gActions.Push([9640, "M", 0, true]) ; 131 LButton down
    gActions.Push([9680, "M", 0, false]) ; 132 LButton up
    gActions.Push([9720, "M", 0, true]) ; 133 LButton down
    gActions.Push([10020, "M", 0, false]) ; 134 LButton up
    gActions.Push([10620, "M", 0, true]) ; 135 LButton down
    gActions.Push([10660, "M", 0, false]) ; 136 LButton up
    gActions.Push([10700, "M", 0, true]) ; 137 LButton down
    gActions.Push([10740, "M", 0, false]) ; 138 LButton up
    gActions.Push([10780, "M", 0, true]) ; 139 LButton down
    gActions.Push([10820, "M", 0, false]) ; 140 LButton up
    gActions.Push([10860, "M", 0, true]) ; 141 LButton down
    gActions.Push([10900, "M", 0, false]) ; 142 LButton up
    gActions.Push([10940, "M", 0, true]) ; 143 LButton down
    gActions.Push([10980, "M", 0, false]) ; 144 LButton up
    gActions.Push([11030, "K", 0x10, true]) ; 145 Shift down
    gActions.Push([11050, "K", 0x10, false]) ; 146 Shift up
    gActions.Push([11260, "M", 0, true]) ; 147 LButton down
    gActions.Push([11300, "M", 0, false]) ; 148 LButton up
    gActions.Push([11340, "M", 0, true]) ; 149 LButton down
    gActions.Push([11380, "M", 0, false]) ; 150 LButton up
    gActions.Push([11420, "M", 0, true]) ; 151 LButton down
    gActions.Push([11460, "M", 0, false]) ; 152 LButton up
    gActions.Push([11500, "M", 0, true]) ; 153 LButton down
    gActions.Push([11540, "M", 0, false]) ; 154 LButton up
    gActions.Push([11580, "M", 0, true]) ; 155 LButton down
    gActions.Push([11620, "M", 0, false]) ; 156 LButton up
    gActions.Push([11670, "K", 0x10, true]) ; 157 Shift down
    gActions.Push([11690, "K", 0x10, false]) ; 158 Shift up
    gActions.Push([11900, "M", 0, true]) ; 159 LButton down
    gActions.Push([11940, "M", 0, false]) ; 160 LButton up
    gActions.Push([11980, "M", 0, true]) ; 161 LButton down
    gActions.Push([12020, "M", 0, false]) ; 162 LButton up
    gActions.Push([12060, "M", 0, true]) ; 163 LButton down
    gActions.Push([12100, "M", 0, false]) ; 164 LButton up
    gActions.Push([12140, "M", 0, true]) ; 165 LButton down
    gActions.Push([12180, "M", 0, false]) ; 166 LButton up
    gActions.Push([12220, "M", 0, true]) ; 167 LButton down
    gActions.Push([12260, "M", 0, false]) ; 168 LButton up
    gActions.Push([12300, "M", 0, true]) ; 169 LButton down
    gActions.Push([12340, "M", 0, false]) ; 170 LButton up
    gActions.Push([12380, "M", 0, true]) ; 171 LButton down
    gActions.Push([12420, "M", 0, false]) ; 172 LButton up
    gActions.Push([12460, "M", 0, true]) ; 173 LButton down
    gActions.Push([12500, "M", 0, false]) ; 174 LButton up
    gActions.Push([12540, "M", 0, true]) ; 175 LButton down
    gActions.Push([12580, "M", 0, false]) ; 176 LButton up
    gActions.Push([12620, "M", 0, true]) ; 177 LButton down
    gActions.Push([12660, "M", 0, false]) ; 178 LButton up
    gActions.Push([12700, "M", 0, true]) ; 179 LButton down
    gActions.Push([12740, "M", 0, false]) ; 180 LButton up
    gActions.Push([12780, "M", 0, true]) ; 181 LButton down
    gActions.Push([12820, "M", 0, false]) ; 182 LButton up
    gActions.Push([12860, "M", 0, true]) ; 183 LButton down
    gActions.Push([12900, "M", 0, false]) ; 184 LButton up
    gActions.Push([12940, "M", 0, true]) ; 185 LButton down
    gActions.Push([12980, "M", 0, false]) ; 186 LButton up
    gActions.Push([13020, "M", 0, true]) ; 187 LButton down
    gActions.Push([13060, "M", 0, false]) ; 188 LButton up
    gActions.Push([13100, "M", 0, true]) ; 189 LButton down
    gActions.Push([13140, "M", 0, false]) ; 190 LButton up
    gActions.Push([13180, "M", 0, true]) ; 191 LButton down
    gActions.Push([13220, "M", 0, false]) ; 192 LButton up
    gActions.Push([13260, "M", 0, true]) ; 193 LButton down
    gActions.Push([13300, "M", 0, false]) ; 194 LButton up
    gActions.Push([13340, "M", 0, true]) ; 195 LButton down
    gActions.Push([13380, "M", 0, false]) ; 196 LButton up
    gActions.Push([13420, "M", 0, true]) ; 197 LButton down
    gActions.Push([13460, "M", 0, false]) ; 198 LButton up
    gActions.Push([13500, "M", 0, true]) ; 199 LButton down
    gActions.Push([13540, "M", 0, false]) ; 200 LButton up
    gActions.Push([13580, "M", 0, true]) ; 201 LButton down
    gActions.Push([13620, "M", 0, false]) ; 202 LButton up
    gActions.Push([13660, "M", 0, true]) ; 203 LButton down
    gActions.Push([13700, "M", 0, false]) ; 204 LButton up
    gActions.Push([13740, "M", 0, true]) ; 205 LButton down
    gActions.Push([13780, "M", 0, false]) ; 206 LButton up
    gActions.Push([14230, "K", 0x10, true]) ; 207 Shift down
    gActions.Push([14250, "K", 0x10, false]) ; 208 Shift up
    gActions.Push([14460, "M", 0, true]) ; 209 LButton down
    gActions.Push([14500, "M", 0, false]) ; 210 LButton up
    gActions.Push([14540, "M", 0, true]) ; 211 LButton down
    gActions.Push([14580, "M", 0, false]) ; 212 LButton up
    gActions.Push([14620, "M", 0, true]) ; 213 LButton down
    gActions.Push([14660, "M", 0, false]) ; 214 LButton up
}







__MM_CanonicalKey_Skirk_9N2_2N5_N3_2(keyName) {
    keyName := Trim(keyName)
    keyName := RegExReplace(keyName, "i)\s+Up$")
    keyName := RegExReplace(keyName, "^[~*$]+")
    keyName := RegExReplace(keyName, "\s+", " ")
    StringLower, keyName, keyName
    return keyName
}

__MM_GetKeyState_Skirk_9N2_2N5_N3_2(keyName, mode := "") {
    global __MM_OriginalTrigger_Skirk_9N2_2N5_N3_2
    canonicalKey := __MM_CanonicalKey_Skirk_9N2_2N5_N3_2(keyName)
    if (canonicalKey = __MM_OriginalTrigger_Skirk_9N2_2N5_N3_2 && (mode = "" || mode = "P"))
        return true
    return GetKeyState(keyName, mode)
}

__MM_InvokeImported_Skirk_9N2_2N5_N3_2:
Gosub, __MM_ImportedEntry_Skirk_9N2_2N5_N3_2
return
