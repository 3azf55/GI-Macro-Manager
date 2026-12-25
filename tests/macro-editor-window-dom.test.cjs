// Optional DOM regression for the fixed in-app editor; requires jsdom.
const { JSDOM } = require(process.env.GIMM_JSDOM_PATH || 'jsdom');
const fs = require('node:fs'), path = require('node:path'), assert = require('node:assert/strict');
const ui = path.join(__dirname, '../UIHost/ui');
(async () => {
  const dom = new JSDOM(fs.readFileSync(path.join(ui, 'index.html'), 'utf8'), {
    url: 'https://app.umm/index.html', runScripts: 'outside-only', pretendToBeVisual: true
  });
  const w = dom.window, sent = [], find = id => w.document.getElementById(id);
  const count = action => sent.filter(m => m.action === action).length;
  w.chrome = { webview: { postMessage: m => sent.push(m), addEventListener() {} } };
  w.matchMedia = () => ({ matches: false, addEventListener() {}, removeEventListener() {} });
  w.fetch = async () => ({ ok: true, json: async () => ({ version: 'v1.7.8' }) });
  w.CSS = { escape: x => x };
  w.Element.prototype.animate = () => ({ finished: Promise.resolve(), cancel() {} });
  w.Element.prototype.scrollIntoView = function() { w.lastScroll = this.dataset.eventId; };
  const input = (id, key) => ({ id, type: 'input', key, action: 'tap', durationMs: 30 });
  const draft = { mode: 'create', character: 'Xiao', name: 'In-app test', canSave: true, canEditEvents: true,
    events: [input('e', 'E'), input('q', 'Q'), input('n1', 'LButton'), input('n2', 'LButton'), input('n3', 'LButton')] };
  try {
    w.eval(fs.readFileSync(path.join(ui, 'app.js'), 'utf8'));
    await new Promise(resolve => setImmediate(resolve));
    assert.equal(count('closeMacroEditorSession'), 1);
    assert.equal(count('macroEditorReady'), 0);
    w.applyMessage({ type: 'macroEditorDocument', document: draft });
    const modal = find('macroEditorModal'), form = find('macroEditorForm');
    assert.equal(modal.classList.contains('hidden'), false);
    assert.equal(form.parentElement, modal);
    assert.equal(find('maximizeMacroEditorButton'), null);
    assert.equal(find('macroEditorWindowHandle'), null);
    assert.equal(form.querySelectorAll('[data-macro-resize]').length, 0);
    assert.equal(find('macroSequenceTokens').textContent, 'E→Q→3N');
    const baseline = w.macroEditorSnapshot();
    const header = form.querySelector('.macro-editor-header');
    header.dispatchEvent(new w.MouseEvent('mousedown', { bubbles: true, button: 0, detail: 1 }));
    header.dispatchEvent(new w.MouseEvent('mousedown', { bubbles: true, button: 0, detail: 2 }));
    header.dispatchEvent(new w.MouseEvent('dblclick', { bubbles: true }));
    w.dispatchEvent(new w.Event('resize'));
    await new Promise(resolve => w.requestAnimationFrame(resolve));
    for (const action of ['macroEditorWindowDrag', 'macroEditorWindowMaximize', 'windowDrag', 'windowToggleMaximize'])
      assert.equal(count(action), 0);
    for (const property of ['width', 'height', 'left', 'top', 'transform']) assert.equal(form.style[property], '');
    find('toggleMacroDetailsButton').click();
    assert.equal(find('toggleMacroDetailsButton').getAttribute('aria-expanded'), 'false');
    assert.equal(find('macroEditorDetails').inert, true);
    find('toggleMacroDetailsButton').click();
    assert.equal(find('macroEditorDetails').inert, false);
    find('macroSequenceTokens').querySelector('button').click();
    assert.equal(w.lastScroll, 'e');
    assert.ok(form.querySelector('[data-event-id="e"]').classList.contains('is-selected'));
    assert.equal(w.macroEditorSnapshot(), baseline);
    w.setMacroEditorSaving(true);
    find('closeMacroEditorButton').click();
    w.document.dispatchEvent(new w.KeyboardEvent('keydown', { key: 'Escape', bubbles: true }));
    assert.equal(count('closeMacroEditorSession'), 1);
    assert.equal(modal.classList.contains('hidden'), false);
    w.applyMessage({ type: 'macroEditorError', message: 'Test save failure' });
    assert.equal(find('saveMacroEditorButton').disabled, false);
    assert.equal(modal.classList.contains('hidden'), false);
    find('macroEditorName').value = 'Unsaved name';
    find('closeMacroEditorButton').click();
    assert.equal(find('macroUnsavedModal').classList.contains('hidden'), false);
    find('keepEditingMacroButton').click();
    assert.equal(find('macroEditorName').value, 'Unsaved name');
    assert.equal(find('macroUnsavedModal').classList.contains('hidden'), true);
    w.document.dispatchEvent(new w.KeyboardEvent('keydown', { key: 'Escape', bubbles: true }));
    assert.equal(find('macroUnsavedModal').classList.contains('hidden'), false);
    find('discardMacroChangesButton').click();
    assert.equal(form.classList.contains('is-closing'), true);
    assert.equal(modal.classList.contains('hidden'), false);
    await Promise.resolve();
    assert.equal(count('closeMacroEditorSession'), 2);
    assert.equal(modal.classList.contains('hidden'), true);
    w.applyMessage({ type: 'macroEditorDocument', document: draft });
    assert.equal(w.document.querySelectorAll('#macroEditorModal').length, 1);
    w.setMacroEditorSaving(true);
    w.applyMessage({ type: 'macroEditorSaved', message: 'Saved', refreshQueued: true });
    await Promise.resolve();
    assert.equal(count('closeMacroEditorSession'), 3);
    assert.equal(modal.classList.contains('hidden'), true);
    console.log('PASS: editor opens in the main DOM, no move/resize/maximize actions, details rail and sequence work, viewport changes preserve data, save failure retains draft, close guard/discard/save work.');
  } finally {
    await new Promise(resolve => setImmediate(resolve));
    dom.window.close();
  }
})().catch(e => { console.error(e); process.exitCode = 1; });
