// Execute the production stop function's control flow with native effects
// stubbed. This checks input ownership, not Windows message dispatch.
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');
const source = fs.readFileSync(path.join(__dirname, '../GI Macro Manager.ahk'), 'utf8');
const match = source.match(/^MacroPreview_Stop\(notify := true\) \{[\s\S]*?^\}/m);
assert.ok(match, 'production stop function exists');
// This small function uses only assignments, if, calls and FileDelete. Reject
// unsupported syntax instead of quietly replacing behavior with a test copy.
const statements = match[0].split('\n').map(line => line.trim())
  .filter(line => line && !line.startsWith(';') && !line.startsWith('global '));
for (const line of statements) {
  assert.match(line, /^(MacroPreview_Stop\(notify := true\) \{|\}|if \(.+\)|\w+ := .+|\w+\(.*\)|FileDelete, %MacroPreviewPath%)$/,
    `unsupported AHK statement: ${line}`);
}
const executable = statements.join('\n')
  .replace('MacroPreview_Stop(notify := true)', 'function MacroPreview_Stop(notify = true)')
  .replaceAll(' := ', ' = ')
  .replace('FileDelete, %MacroPreviewPath%', 'DeletePreviewFile(MacroPreviewPath)')
  .replaceAll('`n', '\\n');
function fixture({ preview = '', executing = false, pid = 0 } = {}) {
  const effects = [];
  const state = { MacroPreviewPath: preview, MacroPreviewExecuting: executing, activePid: pid,
    ReleaseAll() { effects.push('release'); },
    StopActiveMacroProcess() { effects.push('stop'); state.activePid = 0; },
    DeletePreviewFile(file) { effects.push(['delete', file]); },
    WebUI_SendMessage(message) { effects.push(['notify', message]); } };
  vm.createContext(state); vm.runInContext(executable, state);
  return { state, effects, stop: notify => state.MacroPreview_Stop(notify) };
}
const notice = ['notify', 'type=macroPreviewState\nrunning=0'];
// Startup, close, duplicate close: no synthetic key/mouse releases.
const idle = fixture(); idle.stop(); idle.stop();
assert.deepEqual(idle.effects, [notice, notice]);
// A preview can be ready without ever having run; remove it without inputs.
const armed = fixture({ preview: 'draft.ahk' }); armed.stop();
assert.deepEqual(armed.effects, [['delete', 'draft.ahk'], notice]);
assert.equal(armed.state.MacroPreviewPath, '');
// Real execution retains process cancellation and release of held inputs.
const running = fixture({ preview: 'draft.ahk', executing: true, pid: 123 });
running.stop(); running.stop();
assert.deepEqual(running.effects, ['stop', ['delete', 'draft.ahk'], 'release', notice, notice]);
assert.equal(running.state.activePid, 0);
assert.equal(running.state.MacroPreviewExecuting, false);
// Quiet replacement/engine shutdown and unrelated active macros.
const quiet = fixture({ preview: 'old.ahk', executing: true, pid: 456 }); quiet.stop(false);
assert.deepEqual(quiet.effects, ['stop', ['delete', 'old.ahk'], 'release']);
const unrelated = fixture({ pid: 789 }); unrelated.stop(false);
assert.deepEqual(unrelated.effects, []); assert.equal(unrelated.state.activePid, 789);
console.log('PASS: preview startup/idle/armed/duplicate stops send no input; execution cancels and releases once; quiet cleanup preserves unrelated processes.');
