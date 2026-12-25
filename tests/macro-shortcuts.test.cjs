const fs = require('node:fs');
const vm = require('node:vm');
const assert = require('node:assert/strict');
const source = fs.readFileSync(require('node:path').join(__dirname, '../UIHost/ui/app.js'), 'utf8');
const start = source.indexOf('  const macroEditorOpen =');
const end = source.indexOf("  if (event.key === 'Escape' && !$('#macroEditorModal')", start);
assert(start >= 0 && end > start);
const block = source.slice(start, end);
const hits = [];
const context = vm.createContext({ hits, assert });
vm.runInContext(`
class HTMLElement {
  constructor(type = '') { this.type = type; this.isContentEditable = false; }
  matches(selector) { return this.type === 'text' && selector.includes('input[type="text"]'); }
}
const $ = () => ({ classList: { contains: () => false } });
const copyMacroEditorEvents = () => hits.push('copy');
const pasteMacroEditorEvents = () => hits.push('paste');
const selectedMacroEventRoots = () => [{ id: 'event' }];
const insertMacroEventCopies = () => hits.push('duplicate');
const undoMacroEditorEvents = () => hits.push('undo');
const redoMacroEditorEvents = () => hits.push('redo');
function dispatch(key, type = '', shiftKey = false, code = '') {
  const event = { key, code, target: new HTMLElement(type), ctrlKey: true, metaKey: false,
    altKey: false, shiftKey, preventDefault() { hits.push('prevent'); } };
  (function shortcut() { ${block} }).call(null);
}
dispatch('c'); dispatch('v'); dispatch('d'); dispatch('z'); dispatch('y'); dispatch('z', '', true);
assert.equal(hits.filter(x => x !== 'prevent').join(','), 'copy,paste,duplicate,undo,redo,redo');
const before = hits.length;
dispatch('c','text'); dispatch('v','text'); dispatch('z','text');
assert.equal(hits.length, before);
dispatch('c','number'); dispatch('z','number');
assert.equal(hits.slice(before).filter(x => x !== 'prevent').join(','), 'copy,undo');
const beforeArabic = hits.length;
dispatch('ؤ', '', false, 'KeyC'); dispatch('ر', '', false, 'KeyV');
dispatch('ظ', '', false, 'KeyZ'); dispatch('غ', '', false, 'KeyY');
dispatch('ظ', '', true, 'KeyZ');
assert.equal(hits.slice(beforeArabic).filter(x => x !== 'prevent').join(','), 'copy,paste,undo,redo,redo');
const beforeNative = hits.length;
dispatch('ؤ', 'text', false, 'KeyC'); dispatch('ظ', 'text', false, 'KeyZ');
assert.equal(hits.length, beforeNative);
`, context);
console.log('PASS: event shortcuts work from selected cards and numeric fields; text fields keep native editing shortcuts.');
