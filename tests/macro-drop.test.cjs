const fs = require('node:fs');
const vm = require('node:vm');
const assert = require('node:assert/strict');
const source = fs.readFileSync(require('node:path').join(__dirname, '../UIHost/ui/app.js'), 'utf8');
const functions = ['importDroppedMacroFiles','comboPresentation'].map(name => {
  const start = source.indexOf(`function ${name}(`);
  assert(start >= 0);
  return source.slice(start, source.indexOf('\nfunction ', start + 1));
}).join('\n');
vm.runInNewContext(`
let state = { character: 'Amber', macroRunning: false };
let characterCatalog = { Amber: {} }, macroRecordingState = { recording: false };
let macroEditorDocument = null, importConflictRequest = null;
let posted = [], notifications = [];
const window = { chrome: { webview: { postMessageWithAdditionalObjects(message, files) { posted.push({message,files}); } } } };
const showToast = (text, error) => notifications.push({text,error});
const t = (key, params = {}) => ({
  testingBadge: 'Test',
  comboTrigger: 'Trigger: {key}'
}[key] ?? key).replace(/\{(\w+)\}/g, (_, name) => params[name] ?? "");
const characterDisplayName = name => String(name ?? "");
${functions}
const first = { name: 'First.ahk' }, second = { name: 'Second.AHK' };
assert.equal(importDroppedMacroFiles([first,second]),true);
assert.equal(posted.length,1);
assert.equal(posted[0].message.action,'importDroppedMacros');
assert.equal(posted[0].message.character,'Amber');
assert.equal(posted[0].files[0],first);
assert.equal(posted[0].files[1],second);
assert.equal(importDroppedMacroFiles([first,{name:'picture.png'}]),false);
assert.equal(importDroppedMacroFiles([]),false);
assert.equal(importDroppedMacroFiles(Array(21).fill(first)),false);
state.macroRunning=true; assert.equal(importDroppedMacroFiles([first]),false);
state.macroRunning=false; macroRecordingState.recording=true;
assert.equal(importDroppedMacroFiles([first]),false); macroRecordingState.recording=false;
macroEditorDocument={}; assert.equal(importDroppedMacroFiles([first]),false); macroEditorDocument=null;
importConflictRequest={}; assert.equal(importDroppedMacroFiles([first]),false); importConflictRequest=null;
state.character='Missing'; assert.equal(importDroppedMacroFiles([first]),false); state.character='Amber';
assert.equal(posted.length,1);
window.chrome.webview.postMessageWithAdditionalObjects=null;
assert.equal(importDroppedMacroFiles([first]),false);
window.chrome.webview.postMessageWithAdditionalObjects=()=>{throw Error('failed');};
assert.equal(importDroppedMacroFiles([first]),false);
assert.equal(comboPresentation({label:'Example',tags:'Fast, عربية, 165 FPS, TESTING',testing:true}).badges.map(x=>x.text).join('|'),'Fast|عربية|165 FPS|Test');
assert.equal(comboPresentation({label:'Legacy',fps:'60 FPS'}).badges[0].text,'60 FPS');
assert.equal(comboPresentation({label:'Empty',tags:''}).badges.length,0);
`, {assert});
console.log('PASS: file objects and character selection, batch guards, unsupported runtimes, custom tag badges and legacy FPS badges.');
