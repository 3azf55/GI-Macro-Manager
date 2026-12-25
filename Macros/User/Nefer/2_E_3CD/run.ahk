; Macro Manager generated runner v5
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
#Include %A_ScriptDir%\source.ahk
if IsFunc("RunMacro")
    Func("RunMacro").Call()
ExitApp
