const fs = require('node:fs');
const vm = require('node:vm');
const assert = require('node:assert/strict');
const source = fs.readFileSync(require('node:path').join(__dirname, '../UIHost/ui/app.js'), 'utf8');
const names = ['cloneMacroEvents','findMacroEvent','flattenMacroEvents','duplicateMacroEventTree',
  'selectedMacroEventRoots','macroEventLoopLevels','macroEventTreeIds','copyMacroEditorEvents',
  'insertMacroEventCopies','pasteMacroEditorEvents','duplicateMacroEditorEvent','addMacroEditorEvent','createMacroEvent','countMacroEvents'];
const functions = names.map(name => {
  const start = source.indexOf(`function ${name}(`);
  assert(start >= 0, name);
  const end = source.indexOf('\nfunction ', start + 1);
  return source.slice(start, end < 0 ? undefined : end);
}).join('\n');
const context = vm.createContext({ assert });
vm.runInContext(`
let serial = 0, history = [], notifications = [];
let macroEditorDocument, macroEventSelection, macroEventSelectionAnchor, macroEventClipboard = [];
let macroEventDragId = '', macroRecordingState = { recording: false }, macroEditorSaving = false;
const newMacroEventId = () => 'new-' + (++serial);
const captureMacroEventLayout = () => ({});
const renderMacroEditorEvents = () => {};
const recordMacroEventHistory = () => history.push(JSON.stringify(macroEditorDocument.events));
const showToast = text => notifications.push(text);
const t = (key, params = {}) => String(key).replace(/\{(\w+)\}/g, (_, name) => params[name] ?? "");
${functions}
const event = (id, children = []) => ({ id, type: children.length ? 'loop' : 'delay', durationMs: 10, children });
function setup(events, ids) {
 macroEditorDocument = { canSave: true, canEditEvents: true, events }; macroEventSelection = new Set(ids); history = [];
}
setup([event('a'),event('b'),event('c')], ['a','c']);
copyMacroEditorEvents(); pasteMacroEditorEvents();
assert.equal(macroEditorDocument.events.length,5);
assert.deepEqual(macroEditorDocument.events.slice(0,3).map(x=>x.id),['a','b','c']);
assert.equal(history.length,1);
assert.equal(macroEventSelection.size,2);
assert.equal(new Set(flattenMacroEvents().map(x=>x.id)).size,5);
// Repeated paste creates fresh IDs and preserves clipboard contents.
pasteMacroEditorEvents();
assert.equal(new Set(flattenMacroEvents().map(x=>x.id)).size,7);
assert.equal(macroEventClipboard[0].id,'a');
// Selecting a parent and its child must not copy the child twice.
setup([event('loop',[event('child')]),event('end')], ['loop','child']);
duplicateMacroEditorEvent('child');
assert.equal(macroEditorDocument.events.length,3);
assert.equal(macroEditorDocument.events[1].children.length,1);
assert.notEqual(macroEditorDocument.events[1].children[0].id,'child');
// Copy is a snapshot, not a reference to subsequent edits.
setup([event('a'),event('b')],['a']); copyMacroEditorEvents();
macroEditorDocument.events[0].durationMs=999;
macroEventSelection=new Set(['b']); pasteMacroEditorEvents();
assert.equal(macroEditorDocument.events[2].durationMs,10);
// Recording and read-only documents reject mutations.
macroRecordingState.recording=true; pasteMacroEditorEvents();
assert.equal(macroEditorDocument.events.length,3);
macroRecordingState.recording=false; macroEditorDocument.canEditEvents=false;
pasteMacroEditorEvents(); assert.equal(macroEditorDocument.events.length,3);
// Nested insertion preserves the target container.
setup([event('outer',[event('x'),event('y')])],['x','y']);
copyMacroEditorEvents(); pasteMacroEditorEvents();
assert.equal(macroEditorDocument.events[0].children.length,4);
assert.equal(history.length,1);
// Empty selection appends the clipboard to the root.
macroEventSelection.clear(); pasteMacroEditorEvents();
assert.equal(macroEditorDocument.events.length,3);
// Undo snapshot restores the entire batch in one operation.
macroEditorDocument.events=JSON.parse(history.pop());
assert.equal(macroEditorDocument.events.length,1);
// Four nested loop levels cannot accept an extra nested loop sibling at depth 4.
setup([event('l1',[event('l2',[event('l3',[event('l4',[event('leaf')])])])])],['leaf']);
insertMacroEventCopies([event('newloop',[event('n')])],'leaf');
assert.equal(flattenMacroEvents().length,5);
assert.equal(history.length,0);
// Insertion follows the selected event, including nested events.
setup([event('a'),event('b'),event('c')], ['b']);
addMacroEditorEvent('delay');
assert.equal(macroEditorDocument.events[1].id,'b');
assert.equal(macroEditorDocument.events[2].id,[...macroEventSelection][0]); assert.equal(history.length,1);
setup([event('outer',[event('a'),event('b')]),event('end')],['b']);
addMacroEditorEvent('delay');
assert.equal(macroEditorDocument.events[0].children[1].id,'b');
assert.equal(macroEditorDocument.events[0].children[2].id,[...macroEventSelection][0]);
assert.equal(macroEditorDocument.events.length,2);
// Multiple selections need an unambiguous insertion target; no selection appends.
setup([event('a'),event('b')],['a','b']); addMacroEditorEvent('delay');
assert.equal(macroEditorDocument.events.length,2); assert.equal(history.length,0);
macroEventSelection.clear(); addMacroEditorEvent('delay');
assert.equal(macroEditorDocument.events.length,3); assert.equal(history.length,1);
macroRecordingState.recording=true; addMacroEditorEvent('delay'); assert.equal(history.length,1);
macroRecordingState.recording=false; macroEditorDocument.canSave=false;
addMacroEditorEvent('delay'); assert.equal(history.length,1);
setup([event('outer',[event('a')])],['a']);
addMacroEditorEvent('delay','outer');
assert.equal(macroEditorDocument.events[0].children[0].id,'a');
assert.equal(macroEditorDocument.events[0].children[1].id,[...macroEventSelection][0]);
setup([event('l1',[event('l2',[event('l3',[event('l4',[event('leaf')])])])])],['leaf']);
addMacroEditorEvent('loop'); assert.equal(history.length,0);
addMacroEditorEvent('delay'); assert.equal(flattenMacroEvents().length,6);
// A new loop starts empty and takes only one slot in the event limit.
setup([],[]); addMacroEditorEvent('loop');
assert.equal(macroEditorDocument.events[0].children.length,0);
setup(Array.from({length:4999},(_,i)=>event('e'+i)),[]);
addMacroEditorEvent('loop'); assert.equal(macroEditorDocument.events.length,5000);
addMacroEditorEvent('delay'); assert.equal(macroEditorDocument.events.length,5000);
addMacroEditorEvent('delay'); assert.equal(history.length,1);
`, context);
console.log('PASS: multi-selection copy/paste, duplicate, nested loops, fresh IDs, snapshot isolation, guards, batch undo, insertion after selection, empty loops and depth limit.');
