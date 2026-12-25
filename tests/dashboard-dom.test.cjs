const { JSDOM } = require(process.env.GIMM_JSDOM_PATH || 'jsdom');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');

const readUi = name => fs.readFileSync(path.join(__dirname, '../UIHost/ui', name), 'utf8');
const dom = new JSDOM(readUi('index.html'), {
  url: 'https://app.umm/index.html', runScripts: 'outside-only', pretendToBeVisual: true
});
const w = dom.window;
const sent = [];
const find = id => w.document.getElementById(id);
w.chrome = { webview: { postMessage: m => sent.push(m), addEventListener() {} } };
w.matchMedia = () => ({ matches: false, addEventListener() {} });
w.fetch = async () => ({ ok: true, json: async () => ({ version: 'v1.7.8' }) });

try {
  w.eval(readUi('app.js'));
  const update = changes => w.applyMessage({ type: 'state', ...changes });
  const catalogJson = JSON.stringify({
    Xiao: { combos: [{ value: 'first', label: 'First' }, { value: 'second', label: 'Second' }] },
    Skirk: { combos: [{ value: 'third', label: 'Third' }] }
  });
  update({ character: 'Xiao', catalogJson, triggerKey: 'XButton1', autoLootKey: 'F4',
    autoDialogueKey: 'F5', autoLaunchPath: '' });
  assert.equal(find('startGameButton').disabled, true);
  assert.equal(find('triggerChip').textContent, 'XButton1');
  assert.equal(find('quickAutoLoot').textContent, 'F4');
  assert.equal(find('autoLootShortcut').textContent, 'F4');
  assert.equal(find('quickAutoDialogue').textContent, 'F5');
  assert.equal(find('autoDialogueShortcut').textContent, 'F5');

  for (const loot of [true, false, true]) {
    w.applyMessage({ type: 'automationReadiness', loot, dialogue: !loot });
    for (const [id, ready] of [['autoLoot', loot], ['autoDialogue', !loot]]) {
      const calibration = find(id + 'Calibration');
      assert.ok(calibration.querySelector('svg'));
      assert.equal(calibration.classList.contains('is-ready'), ready);
      assert.equal(find(id + 'Toggle').disabled, !ready);
      assert.equal(calibration.textContent.trim(), ready ? 'Calibrated' : 'Calibration required');
    }
  }
  w.applyMessage({ type: 'autoLootStatus', message: 'Detected · F sent: 35' });
  assert.equal(find('autoLootStatus').textContent, 'Detected · F: 35');
  find('autoLootToggle').click();
  assert.equal(sent.at(-1).action, 'setAutoLootEnabled');
  find('openDialogueSetupButton').click();
  assert.equal(sent.at(-1).action, 'openDialogueSetup');
  const list = find('comboList');
  const animations = [];
  list.animate = (frames, options) => {
    const animation = { frames, options, cancel() { this.cancelled = true; } };
    animations.push(animation);
    return animation;
  };
  update({ character: 'Skirk', autoLaunchPath: 'demo.exe' });
  assert.equal(animations.length, 0, 'Do not animate the hidden Characters page');
  find('startGameButton').click();
  assert.equal(sent.at(-1).action, 'startGame');
  const selected = w.document.querySelectorAll('.character-card.active[aria-pressed="true"]');
  assert.equal(selected.length, 1);
  assert.equal(selected[0].dataset.character, 'Skirk');
  assert.ok(selected[0].querySelector('.character-check'));
  w.document.querySelector('[data-page="characters"]').click();
  w.document.querySelector('[data-character="Xiao"]').click();
  assert.equal(sent.at(-1).action, 'setCharacter');
  assert.equal(animations.length, 0, 'Wait for the engine to confirm the character');
  update({ character: 'Xiao', combo: 'first' });
  assert.equal(animations.length, 1);
  assert.equal(list.children.length, 2);
  update({ character: 'Xiao', combo: 'second' });
  assert.equal(animations.length, 1, 'Changing combos must not replay the entrance');
  update({ character: 'Skirk', combo: 'third' });
  assert.equal(animations[0].cancelled, true);
  assert.equal(animations.length, 2);
  assert.equal(list.firstElementChild.dataset.comboValue, 'third');
  w.matchMedia = query => ({ matches: query.includes('prefers-reduced-motion') });
  update({ character: 'Xiao', combo: 'first' });
  assert.equal(animations[1].cancelled, true);
  assert.equal(animations.length, 2, 'Reduced motion should swap content immediately');
  assert.equal(list.firstElementChild.dataset.comboValue, 'first');
  console.log('PASS: Dashboard shortcuts, readiness, status, actions and character selection.');
} finally {
  // Let the asynchronous build-info render finish before disposing the document.
  setImmediate(() => w.close());
}
