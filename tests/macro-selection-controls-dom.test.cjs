const { JSDOM } = require(process.env.GIMM_JSDOM_PATH || 'jsdom');
const fs = require('node:fs'), path = require('node:path'), assert = require('node:assert/strict');
const ui = path.join(__dirname, '../UIHost/ui');
(async () => {
  const dom = new JSDOM(fs.readFileSync(path.join(ui, 'index.html'), 'utf8'), {
    url: 'https://app.umm/index.html', runScripts: 'outside-only', pretendToBeVisual: true
  });
  const w = dom.window, sent = [], errors = [], find = id => w.document.getElementById(id);
  w.addEventListener('error', event => errors.push(event.error));
  w.chrome = { webview: { postMessage: message => sent.push(message), addEventListener() {} } };
  w.matchMedia = () => ({ matches: false, addEventListener() {}, removeEventListener() {} });
  w.fetch = async () => ({ ok: true, json: async () => ({ version: 'v1.7.8' }) });
  w.CSS = { escape: value => value };
  w.Element.prototype.animate = () => ({ finished: Promise.resolve(), cancel() {} });
  w.Element.prototype.scrollIntoView = () => {};
  const draft = { mode: 'create', character: 'Xiao', name: 'Selection test', canSave: true, canEditEvents: true,
    events: [
      { id: 'a', type: 'input', key: 'E', action: 'tap', durationMs: 95 },
      { id: 'b', type: 'delay', durationMs: 164 },
      { id: 'loop', type: 'loop', count: 3, children: [
        { id: 'child', type: 'input', key: 'F', action: 'tap', durationMs: 30 }
      ] },
      { id: 'note', type: 'note', text: 'CA' }
    ] };
  const open = () => w.openMacroEditorDocument(draft);
  const clear = () => { find('macroClearAllButton').click(); find('confirmMacroClearButton').click(); };
  const ids = () => Array.from(w.__selectionDraft().events, event => event.id);
  const shortcut = (key, code, target = find('macroEditorEvents'), shiftKey = false) => {
    const event = new w.KeyboardEvent('keydown', { key, code, ctrlKey: true, shiftKey, bubbles: true, cancelable: true });
    target.dispatchEvent(event); return event;
  };
  try {
    w.eval(fs.readFileSync(path.join(ui, 'app.js'), 'utf8') + '\nwindow.__selectionDraft = () => macroEditorDocument;');
    await new Promise(resolve => setImmediate(resolve));
    open(); const original = w.macroEditorSnapshot();
    assert.equal(find('macroClearAllButton').textContent, 'Clear all');
    w.selectMacroEvent('a');
    assert.equal(find('macroClearAllButton').textContent, 'Clear all');
    w.selectMacroEvent('b', { additive: true });
    assert.equal(find('macroClearAllButton').textContent, 'Clear selected');
    w.selectMacroEvent('b', { additive: true });
    assert.equal(find('macroClearAllButton').textContent, 'Clear all');
    w.selectMacroEvent('b', { additive: true });
    assert.equal(find('macroClearAllButton').textContent, 'Clear selected');
    find('macroClearAllButton').click();
    assert.equal(find('macroClearTitle').textContent, 'Clear selected events?');
    assert.match(find('macroClearDescription').textContent, /selected 2 timeline events/);
    find('cancelMacroClearButton').click(); assert.equal(w.macroEditorSnapshot(), original);
    // Confirmation keeps the exact target set shown, even if selection changes.
    find('macroClearAllButton').click(); w.selectMacroEvent('note');
    find('confirmMacroClearButton').click(); assert.deepEqual(ids(), ['loop', 'note']);
    assert.equal(w.findMacroEvent('loop').item.children[0].id, 'child');
    shortcut('ظ', 'KeyZ'); assert.equal(w.macroEditorSnapshot(), original);
    shortcut('غ', 'KeyY'); assert.deepEqual(ids(), ['loop', 'note']);
    shortcut('ظ', 'KeyZ'); assert.equal(w.macroEditorSnapshot(), original);
    assert.equal(find('macroClearAllButton').textContent, 'Clear all');
    // Parent and child selections must not remove the child twice or remove siblings.
    w.selectMacroEvent('loop'); w.selectMacroEvent('child', { additive: true });
    clear(); assert.deepEqual(ids(), ['a', 'b', 'note']);
    w.undoMacroEditorEvents(); assert.equal(w.macroEditorSnapshot(), original);
    // A single selected event still offers, confirms and performs clear-all.
    w.selectMacroEvent('child');
    assert.equal(find('macroClearAllButton').textContent, 'Clear all');
    find('macroClearAllButton').click();
    assert.equal(find('macroClearTitle').textContent, 'Clear all events?');
    assert.equal(find('confirmMacroClearButton').textContent, 'Clear all events');
    assert.match(find('macroClearDescription').textContent, /all 5 timeline events/);
    find('confirmMacroClearButton').click(); assert.deepEqual(ids(), []);
    w.undoMacroEditorEvents(); assert.equal(w.macroEditorSnapshot(), original);
    // Ctrl-click toggles the label back, with a fully empty selection.
    w.selectMacroEvent('a'); w.selectMacroEvent('a', { additive: true });
    assert.equal(find('macroClearAllButton').textContent, 'Clear all');
    clear(); assert.deepEqual(ids(), []); assert.equal(find('macroClearAllButton').disabled, true);
    shortcut('ظ', 'KeyZ'); assert.equal(w.macroEditorSnapshot(), original);
    // Actual DOM Ctrl+C/V must work in an Arabic layout and retain independent copies.
    w.selectMacroEvent('a'); w.selectMacroEvent('b', { additive: true });
    assert.equal(shortcut('ؤ', 'KeyC').defaultPrevented, true);
    assert.equal(shortcut('ر', 'KeyV').defaultPrevented, true);
    assert.equal(w.__selectionDraft().events.length, 6);
    assert.equal(new Set(w.__selectionDraft().events.map(event => event.id)).size, 6);
    shortcut('ظ', 'KeyZ'); assert.equal(w.macroEditorSnapshot(), original);
    shortcut('ظ', 'KeyZ', find('macroEditorEvents'), true); assert.equal(w.__selectionDraft().events.length, 6);
    shortcut('ظ', 'KeyZ'); assert.equal(w.macroEditorSnapshot(), original);
    for (const [key, code] of [['ؤ', 'KeyC'], ['ر', 'KeyV'], ['ظ', 'KeyZ'], ['غ', 'KeyY']])
      assert.equal(shortcut(key, code, find('macroEditorName')).defaultPrevented, false);
    // Saving locks history and clear without discarding a pending undo entry.
    w.selectMacroEvent('a'); clear(); const removed = w.macroEditorSnapshot();
    w.setMacroEditorSaving(true); assert.equal(find('macroClearAllButton').disabled, true);
    shortcut('ظ', 'KeyZ'); assert.equal(w.macroEditorSnapshot(), removed);
    w.setMacroEditorSaving(false); shortcut('ظ', 'KeyZ'); assert.equal(w.macroEditorSnapshot(), original);
    // Main and editor controls both route once to native actions; labels track native state.
    for (const action of ['minimize', 'maximize']) {
      const controls = Array.from(w.document.querySelectorAll(`[data-window-action="${action}"]`));
      assert.equal(controls.length, 2);
      const native = action === 'minimize' ? 'windowMinimize' : 'windowToggleMaximize';
      const before = sent.filter(message => message.action === native).length;
      controls.forEach(button => button.click());
      assert.equal(sent.filter(message => message.action === native).length, before + 2);
    }
    w.applyMessage({ type: 'windowState', maximized: true });
    for (const button of w.document.querySelectorAll('[data-window-action="maximize"]')) {
      assert.equal(button.title, 'Restore'); assert.equal(button.getAttribute('aria-label'), 'Restore');
    }
    w.applyMessage({ type: 'windowState', maximized: false });
    assert.equal(w.document.querySelector('[data-window-action="maximize"]').title, 'Maximize');
    assert.equal(w.document.documentElement.classList.contains('window-maximized'), false);
    open(); assert.equal(find('macroClearAllButton').textContent, 'Clear all');
    assert.equal(find('macroClearModal').classList.contains('hidden'), true);
    assert.equal(w.macroEditorSnapshot(), original);
    assert.deepEqual(errors, []);
    console.log('PASS: selected/all clear, confirmation targets, nested loops, undo/redo, Arabic clipboard/history, native text editing, save locks and window control routing.');
  } finally {
    await new Promise(resolve => setImmediate(resolve));
    dom.window.close();
  }
})().catch(error => { console.error(error); process.exitCode = 1; });
