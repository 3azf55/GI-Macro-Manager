// Exercise transition completion/cancellation independently of a Windows renderer.
const { JSDOM } = require(process.env.GIMM_JSDOM_PATH || 'jsdom');
const fs = require('node:fs'), path = require('node:path'), assert = require('node:assert/strict');
const ui = path.join(__dirname, '../UIHost/ui');
(async () => {
  const dom = new JSDOM(fs.readFileSync(path.join(ui, 'index.html'), 'utf8'), {
    url: 'https://app.umm/index.html', runScripts: 'outside-only', pretendToBeVisual: true
  });
  const w = dom.window, sent = [], animations = [], errors = [];
  let reduced = false;
  const find = id => w.document.getElementById(id);
    const closed = () => sent.filter(m => m.action === 'closeMacroEditorSession').length;
    const previewStops = () => sent.filter(m => m.action === 'stopMacroPreview').length;
  const flush = async () => { await Promise.resolve(); await Promise.resolve(); };
  w.addEventListener('error', e => errors.push(e.error));
  w.chrome = { webview: { postMessage: message => sent.push(message), addEventListener() {} } };
  w.matchMedia = query => ({ matches: reduced && query.includes('prefers-reduced-motion'), addEventListener() {}, removeEventListener() {} });
  w.fetch = async () => ({ ok: true, json: async () => ({ version: 'v1.7.8' }) });
  w.CSS = { escape: value => value };
  w.Element.prototype.scrollIntoView = () => {};
  w.Element.prototype.animate = function(frames, options) {
    let resolve, reject;
    const animation = { element: this, frames, options, cancelled: false,
      finished: new Promise((yes, no) => { resolve = yes; reject = no; }),
      resolve: () => resolve(), reject: () => reject(new Error('cancelled')),
      cancel() { this.cancelled = true; } };
    animations.push(animation);
    return animation;
  };
  const draft = name => ({ mode: 'create', character: 'Xiao', name, canSave: true, canEditEvents: true,
    events: [{ id: 'e', type: 'input', key: 'E', action: 'tap', durationMs: 30 }] });
  const open = name => w.openMacroEditorDocument(draft(name));
  try {
    w.eval(fs.readFileSync(path.join(ui, 'app.js'), 'utf8'));
    await new Promise(resolve => setImmediate(resolve));
    const title = find('titlebar'), form = find('macroEditorForm'), modal = find('macroEditorModal');
    const mouse = (button, buttons, detail = 1) => title.dispatchEvent(new w.MouseEvent('mousedown', { button, buttons, detail, bubbles: true }));
    mouse(2, 2); mouse(0, 0);
    assert.equal(sent.filter(m => m.action === 'windowDrag').length, 0);
    mouse(0, 1); mouse(0, 1, 2);
    assert.equal(sent.filter(m => m.action === 'windowDrag').length, 1);
    assert.equal(sent.filter(m => m.action === 'windowToggleMaximize').length, 1);
    const context = new w.MouseEvent('contextmenu', { bubbles: true, cancelable: true });
    title.dispatchEvent(context); assert.ok(context.defaultPrevented);
    open('First');
    const baseline = w.macroEditorSnapshot();
    assert.ok(form.classList.contains('is-opening')); assert.equal(form.inert, false);
    assert.equal(animations.at(-1).options.duration, 180);
    assert.deepEqual(Array.from(animations.at(-1).frames, frame => Object.keys(frame)), [['opacity'], ['opacity']]);
    animations.at(-1).resolve(); await flush();
    assert.equal(form.classList.contains('is-opening'), false);
    assert.equal(w.macroEditorSnapshot(), baseline);
    // Unsaved-warning cancellation must not start the closing transition.
    find('macroEditorName').value = 'Unsaved';
    find('closeMacroEditorButton').click();
    assert.equal(find('macroUnsavedModal').classList.contains('hidden'), false);
    assert.equal(form.classList.contains('is-closing'), false);
    find('keepEditingMacroButton').click(); find('macroEditorName').value = 'First';
    w.closeMacroEditor(true);
    assert.ok(form.classList.contains('is-closing')); assert.equal(form.inert, true);
    assert.equal(modal.classList.contains('hidden'), false); assert.equal(closed(), 1);
    assert.equal(animations.at(-1).options.duration, 130);
    w.closeMacroEditor(true); assert.equal(closed(), 1);
    assert.equal(previewStops(), 0, 'close cleanup is owned by the native session handler');
    animations.at(-1).resolve(); await flush();
    assert.equal(modal.classList.contains('hidden'), true); assert.equal(closed(), 2);
    assert.equal(previewStops(), 0, 'no duplicate preview stop after animation');
    // A late completion from an old close must never hide a newer editor.
    open('Old'); w.closeMacroEditor(true);
    const staleClose = animations.at(-1);
    open('New');
    assert.ok(staleClose.cancelled); staleClose.resolve(); await flush();
    assert.equal(modal.classList.contains('hidden'), false); assert.equal(closed(), 2);
    assert.equal(find('macroEditorName').value, 'New'); assert.equal(form.inert, false);
    animations.at(-1).resolve(); await flush();
    // Reduced motion completes synchronously and creates no new animation.
    reduced = true;
    const before = animations.length;
    w.closeMacroEditor(true);
    assert.equal(animations.length, before); assert.equal(closed(), 3);
    assert.equal(modal.classList.contains('hidden'), true);
    open('Reduced'); assert.equal(animations.length, before);
    assert.equal(form.classList.contains('is-opening'), false);
    assert.equal(modal.classList.contains('hidden'), false);
    w.closeMacroEditor(true); assert.equal(closed(), 4);
    // If the animation never resolves, the bounded fallback still restores the host once.
    reduced = false; open('Fallback');
    w.closeMacroEditor(true);
    const fallbackClose = animations.at(-1);
    await new Promise(resolve => w.setTimeout(resolve, 260));
    assert.equal(modal.classList.contains('hidden'), true); assert.equal(closed(), 5);
    assert.ok(fallbackClose.cancelled);
    fallbackClose.resolve(); await flush(); assert.equal(closed(), 5);
    assert.deepEqual(errors, []);
    console.log('PASS: left-button-only title gestures, context suppression, open/close animations, unsaved guard, duplicate close, stale cancellation, reduced motion and bounded close fallback.');
  } finally { dom.window.close(); }
})().catch(error => { console.error(error); process.exitCode = 1; });
