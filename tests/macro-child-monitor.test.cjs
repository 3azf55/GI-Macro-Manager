// On Windows, use a sleeping child instead of launching the manager or any user macro.
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { spawnSync } = require('node:child_process');

const engine = fs.readFileSync(path.join(__dirname, '../GI Macro Manager.ahk'), 'utf8');
function extract(name) {
  const match = engine.match(new RegExp('^' + name + '\\(.*?\\) \\{[\\s\\S]*?^\\}', 'm'));
  assert.ok(match, name);
  return match[0];
}
for (const runner of ['RunMacroProcessById', 'RunMacroPreviewProcess']) {
  assert.match(extract(runner), /MonitorMacroChild\(childPid, triggerKey\)/);
}
const monitor = extract('MonitorMacroChild')
  .replace('GetKeyState(triggerKey, "P")', 'TestHeld()');
const fallback = monitor.replace('MonitorMacroChild(', 'MonitorFallback(')
  .replace(/handle := DllCall\("OpenProcess".*/, 'handle := 0');
assert.match(fallback, /handle := 0/);
assert.match(monitor, /WaitForSingleObject/);

if (process.platform !== 'win32') {
  console.log('SKIP: Windows is required for the process lifecycle test.');
  process.exit(0);
}
const exe = process.env.AHK_V1_PATH ||
  path.join(process.env.ProgramFiles, 'AutoHotkey', 'AutoHotkeyU64.exe');
const harness = String.raw`#Requires AutoHotkey v1.1.33+
#NoEnv
#NoTrayIcon
#SingleInstance Off
SetBatchLines, -1
if (A_Args.Length()) {
    delay := A_Args[1]
    Sleep, %delay%
    ExitApp
}
global ActiveMacroPid := 0, StopRequested := false, mode := "", calls := 0
for _, mode in ["natural", "release", "focus", "cancel", "external", "fallback", "natural", "focus"] {
    delay := mode = "natural" ? 180 : 3000
    StopRequested := false, calls := 0
    Run, "%A_AhkPath%" "%A_ScriptFullPath%" %delay%, , Hide UseErrorLevel, childPid
    if (ErrorLevel || !childPid)
        ExitApp, 2
    ActiveMacroPid := childPid
    watch := DllCall("OpenProcess", "UInt", 0x100000, "Int", false, "UInt", childPid, "Ptr")
    if (!watch)
        ExitApp, 3
    start := A_TickCount
    if (mode = "external")
        SetTimer, StopFromHotkey, -100
    if (mode = "fallback")
        MonitorFallback(childPid, "dummy")
    else
        MonitorMacroChild(childPid, "dummy")
    elapsed := A_TickCount - start
    result := DllCall("WaitForSingleObject", "Ptr", watch, "UInt", 500, "UInt")
    DllCall("CloseHandle", "Ptr", watch)
    DllCall("GetProcessHandleCount", "Ptr", DllCall("GetCurrentProcess", "Ptr"), "UInt*", handles)
    if (A_Index = 1)
        baseline := handles
    FileAppend, % mode . " wait=" . result . " elapsed=" . elapsed . " handles=" . handles . Chr(10), %A_ScriptDir%\results.txt
    if (ActiveMacroPid || result != 0 || elapsed > 2000 || (mode = "natural" && elapsed < 150) || handles > baseline + 2)
        ExitApp, 4
}
ExitApp
StopFromHotkey:
    StopRequested := true
    StopActiveMacroProcess()
return
TestHeld() {
    calls++
    if (mode = "cancel" && calls >= 5)
        StopRequested := true
    return !(mode = "release" && calls >= 5)
}
IsConfiguredGameWindowActive() {
    return !((mode = "focus" || mode = "fallback") && calls >= 5)
}
` + [monitor, fallback, extract('StopActiveMacroProcess')].join('\n');

const folder = fs.mkdtempSync(path.join(os.tmpdir(), 'gimm-monitor-'));
try {
  const script = path.join(folder, 'test.ahk');
  fs.writeFileSync(script, '\uFEFF' + harness);
  const result = spawnSync(exe, ['/ErrorStdOut', script],
    { encoding: 'utf8', windowsHide: true, timeout: 20000 });
  if (result.error) throw result.error;
  const log = path.join(folder, 'results.txt');
  const report = fs.existsSync(log) ? fs.readFileSync(log, 'utf8') : '';
  assert.equal(result.status, 0, report + result.stderr + result.stdout);
  assert.equal(report.trim().split(/\r?\n/).length, 8);
  console.log('PASS: child exit, release, focus loss, cancellation, fallback and handle cleanup.');
} finally {
  fs.rmSync(folder, { recursive: true, force: true });
}
