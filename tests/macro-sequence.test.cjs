const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');
const assert = require('node:assert/strict');
const source = fs.readFileSync(path.join(__dirname, '../UIHost/ui/app.js'), 'utf8');
const functions = ['macroSequenceKey', 'buildMacroSequence'].map(name => {
  const start = source.indexOf(`function ${name}(`);
  return source.slice(start, source.indexOf('\nfunction ', start + 1));
}).join('\n');
const context = {
  macroSequenceChargeThresholdMs: 300,
  t: (key, params = {}) => String(key).replace(/\{(\w+)\}/g, (_, name) => params[name] ?? "")
};
vm.createContext(context);
vm.runInContext(functions, context);
const input = (id, key, action = 'tap', durationMs = 30) => ({ id, type: 'input', key, action, durationMs });
const delay = (id, durationMs) => ({ id, type: 'delay', durationMs });
const sequence = events => context.buildMacroSequence(events);
const labels = result => Array.from(result.steps, step => step.count > 1 ? step.count + step.symbol : step.symbol).join(' → ');
const ids = step => Array.from(step.eventIds);
assert.equal(labels(sequence([input('e','e'), input('q','q'), input('a1','LButton'), delay('wait',100), input('a2','LButton'), input('a3','LButton')])), 'E → Q → 3N');
assert.equal(labels(sequence([input('normal','LButton','tap',299), input('charged','LButton','tap',300)])), 'N → C');
let result = sequence([input('down','LButton','down',0), delay('hold',350), input('up','LButton','up',0), input('dash','RButton'), input('shift','LShift'), input('right-shift','RShift')]);
assert.equal(labels(result), 'C → D → D → D');
assert.deepEqual(ids(result.steps[0]), ['down','up']);
result = sequence([input('down','LButton','down',0), input('repeat','LButton','down',0), delay('hold',299), input('up','LButton','up',0)]);
assert.equal(labels(result), 'N');
assert.deepEqual(ids(result.steps[0]), ['down','repeat','up']);
assert.equal(labels(sequence([input('release','E','up',0), input('press','E','down',0), input('release2','E','up',0)])), 'E');
result = sequence([input('a','LButton'), input('b','LButton'), input('c','LButton')]);
assert.equal(labels(result),'3N');
assert.deepEqual(ids(result.steps[0]), ['a','b','c']);
assert.equal(labels(sequence([input('typed-n','n'), input('normal','LButton')])), 'N → N');
result = sequence([{id:'outer',type:'loop',count:2,children:[{id:'inner',type:'loop',count:0,children:[input('nested','Q')]}]},input('after','E')]);
assert.equal(labels(result), '×2 → E');
assert.equal(result.steps[0].children[0].symbol, '×∞');
assert.deepEqual(Array.from(result.steps[0].children[0].children[0].ancestorIds), ['outer','inner']);
assert.equal(labels(sequence([input('a','LButton'),{id:'raw',type:'raw',summary:'Unknown input'},input('b','LButton')])), 'N → ? → N');
assert.equal(labels(sequence([{id:'note',type:'note'},delay('delay',500)])), '');
result = sequence([input('down','LButton','down',0),{id:'loop',type:'loop',count:2,children:[delay('d',180)]},input('up','LButton','up',0)]);
assert.equal(result.steps[0].symbol, 'C');
assert.equal(result.durationMs, 360);
const original = [input('a','LButton'),input('b','LButton')];
const snapshot = JSON.stringify(original); sequence(original);
assert.equal(JSON.stringify(original),snapshot);
const navStart = source.indexOf('function navigateMacroSequenceStep(');
vm.runInContext(source.slice(navStart, source.indexOf('\nfunction ',navStart + 1)), context);
let renders = 0, scrolled = false, focused = false;
context.macroEditorDocument = { canEditEvents: true };
context.macroSequenceTokenMap = new Map([['group', {eventIds:['down','up'],ancestorIds:['outer','inner']}]]);
context.collapsedMacroLoops = new Set(['outer','inner']);
context.findMacroEvent = id => ['down','up'].includes(id) ? {item:{id}} : null;
context.renderMacroEditorEvents = () => { renders++; };
context.syncMacroEventSelectionClasses = () => {};
context.CSS = {escape:id=>id};
context.window = {matchMedia:()=>({matches:false})};
context.$ = () => ({querySelectorAll:()=>[],querySelector:()=>({
  scrollIntoView(options) { scrolled = options.block === 'center' && options.behavior === 'smooth'; },
  focus(options) { focused = options.preventScroll === true; }
})});
context.navigateMacroSequenceStep('group');
assert.equal(context.collapsedMacroLoops.size,0);
assert.equal(renders,1);
assert.deepEqual(Array.from(context.macroEventSelection),['down','up']);
assert.equal(context.macroEventSelectionAnchor,'down');
assert.ok(scrolled && focused);
context.navigateMacroSequenceStep('missing');
assert.equal(renders,1);
console.log('PASS: input notation, counted attacks, charged holds, dash, loop grouping, unknown steps, immutable input, nested expansion, scrolling and selection.');
