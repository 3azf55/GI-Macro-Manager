// Run on Windows with AutoHotkey v1.1: AHK_V1_PATH can select the interpreter.
// Extract the real engine functions; never launch the full manager in a test.
const fs = require('node:fs');
const path = require('node:path');
const os = require('node:os');
const { spawnSync } = require('node:child_process');
const engine = fs.readFileSync(path.join(__dirname, '../GI Macro Manager.ahk'), 'utf8');
function extract(name) {
  const start = engine.indexOf(`\n${name}(`);
  if (start < 0) throw Error(`Missing engine function: ${name}`);
  const next = engine.slice(start + 1).search(/\n[A-Za-z_]\w*\([^\n]*\) \{/);
  if (next < 0) throw Error(`Missing end of engine function: ${name}`);
  return engine.slice(start + 1, start + 1 + next);
}
const functions = ['MacroCatalog_WriteAtomicText', 'MacroCatalog_DeleteTemporaryFile',
  'MacroCatalog_ProcessImportQueue'].map(extract).join('\n\n');
const harness = String.raw`#NoEnv
#SingleInstance Off
SetBatchLines, -1
FileEncoding, UTF-8
SetWorkingDir, %A_ScriptDir%
report := A_ScriptDir . "\result.txt"
target := A_ScriptDir . "\manifest.ini"
global lockHandle := 0
global MacroImportQueue := []
global MacroImportProcessing := false
global MacroRunning := false
global PendingMacroImport := ""
global errors := []
global imported := 0

try {
    ; Reproduce the original caller context, with a brand-new temp path.
    Assert(MacroCatalog_DeleteTemporaryFile(A_ScriptDir . "\absent.tmp"), "missing temp cleanup")
    Assert(MacroCatalog_WriteAtomicText(target, "[Macro]" . Chr(13) . Chr(10) . "Name=تجربة"), "first write under try")
    FileRead, text, %target%
    Assert(InStr(text, "Name=تجربة"), "UTF-8 round trip")
    Assert(MacroCatalog_WriteAtomicText(target, "replacement"), "replace existing file")
    FileRead, text, %target%
    Assert(text = "replacement", "replacement content")

    Assert(!MacroCatalog_WriteAtomicText(A_ScriptDir . "\missing-parent\manifest.ini", "x"), "failed append returns false")

    ; A Windows sharing violation must exhaust retries, preserve the target,
    ; and remove its temporary file without escaping into the outer try.
    lockHandle := DllCall("CreateFileW", "WStr", target, "UInt", 0x80000000, "UInt", 0
        , "Ptr", 0, "UInt", 3, "UInt", 0, "Ptr", 0, "Ptr")
    Assert(lockHandle != -1, "lock target")
    Assert(!MacroCatalog_WriteAtomicText(target, "must not replace"), "locked move returns false")
    DllCall("CloseHandle", "Ptr", lockHandle)
    lockHandle := 0
    FileRead, text, %target%
    Assert(text = "replacement", "failed replacement preserves original")
    Assert(!FileExist(target . ".tmp.*"), "failed move cleans temp")

    ; Release a transient lock between attempts to exercise the retry path.
    lockHandle := DllCall("CreateFileW", "WStr", target, "UInt", 0x80000000, "UInt", 0
        , "Ptr", 0, "UInt", 3, "UInt", 0, "Ptr", 0, "Ptr")
    Assert(lockHandle != -1, "transient lock target")
    SetTimer, ReleaseTestLock, -60
    Assert(MacroCatalog_WriteAtomicText(target, "retried"), "transient move retries successfully")

    MacroImportQueue.Push({characterName: "fail", sourcePath: A_ScriptDir . "\bad.ahk"})
    MacroImportQueue.Push({characterName: "pass", sourcePath: target})
    MacroCatalog_ProcessImportQueue()
    Assert(errors.Length() = 1 && InStr(errors[1], "bad.ahk"), "failed file reported to UI")
    Assert(!MacroImportProcessing && MacroImportQueue.Length() = 1, "queue resets after failure")
    MacroCatalog_ProcessImportQueue()
    Assert(imported = 1 && !MacroImportProcessing, "next file imports after failure")
    Assert(!FileExist(target . ".tmp.*"), "successful writes leave no temp files")
    MacroCatalog_ProcessImportQueue()
    FileAppend, PASS: atomic writes and batch recovery, %report%, UTF-8-RAW
    ExitApp, 0
} catch e {
    if (lockHandle && lockHandle != -1)
        DllCall("CloseHandle", "Ptr", lockHandle)
    message := "FAIL: " . e.Message . " at " . e.Line
    FileAppend, %message%, %report%, UTF-8-RAW
    ExitApp, 1
}

ReleaseTestLock:
    DllCall("CloseHandle", "Ptr", lockHandle)
    lockHandle := 0
return
MacroCatalogImportQueueTick:
return

Assert(condition, message) {
    if (!condition)
        throw Exception(message)
}
WebUI_SendError(message) {
    global errors
    errors.Push(message)
}
MacroCatalog_Import(characterName, sourcePath) {
    global imported
    if (characterName = "fail")
        throw Exception("Simulated unexpected import failure")
    Assert(MacroCatalog_WriteAtomicText(sourcePath, "queued"), "queued import write")
    imported += 1
}
` + '\n' + functions + '\n';

if (process.argv[2] === '--emit') {
  fs.writeFileSync(process.argv[3], '\uFEFF' + harness, 'utf8');
  console.log('Windows regression harness generated from actual engine functions.');
  process.exit(0);
}
if (process.platform !== 'win32') {
  console.log('SKIP: actual AutoHotkey v1 regression requires Windows.');
  process.exit(0);
}
const exe = [process.env.AHK_V1_PATH,
  path.join(process.env.ProgramFiles || 'C:\\Program Files', 'AutoHotkey', 'AutoHotkeyU64.exe'),
  path.join(process.env.ProgramFiles || 'C:\\Program Files', 'AutoHotkey', 'AutoHotkey.exe')]
  .find(candidate => candidate && fs.existsSync(candidate));
if (!exe) throw Error('Set AHK_V1_PATH to an AutoHotkey v1.1 interpreter.');
const temporary = fs.mkdtempSync(path.join(os.tmpdir(), 'gimm-atomic-test-'));
try {
  const script = path.join(temporary, 'test.ahk');
  fs.writeFileSync(script, '\uFEFF' + harness, 'utf8');
  const result = spawnSync(exe, ['/ErrorStdOut', script], { encoding: 'utf8', timeout: 15000 });
  const reportPath = path.join(temporary, 'result.txt');
  const report = fs.existsSync(reportPath) ? fs.readFileSync(reportPath, 'utf8') : '';
  if (result.error || result.status !== 0 || !report.startsWith('PASS:')) {
    throw Error(report || result.stderr || result.stdout || String(result.error || result.status));
  }
  console.log(report);
} finally {
  fs.rmSync(temporary, { recursive: true, force: true });
}
