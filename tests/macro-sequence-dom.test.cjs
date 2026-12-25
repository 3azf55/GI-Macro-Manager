// Optional full DOM integration test. Requires jsdom (GIMM_JSDOM_PATH can point
// to an existing install); no dependency is added to the shipped application.
const { JSDOM } = require(process.env.GIMM_JSDOM_PATH || 'jsdom');
const fs = require('node:fs');
const path = require('node:path');
const assert = require('node:assert/strict');
const ui = path.join(__dirname, '../UIHost/ui');
(async () => {
  const dom = new JSDOM(fs.readFileSync(path.join(ui,'index.html'),'utf8'), {
    url: 'https://app.umm/index.html', runScripts: 'outside-only', pretendToBeVisual: true
  });
  const w = dom.window;
  w.matchMedia = () => ({matches:false,addEventListener(){},removeEventListener(){}});
  w.fetch = async () => ({ok:true,json:async()=>({version:'v1.7.8'})});
  w.CSS = {escape:x=>x};
  w.Element.prototype.animate = () => ({finished:Promise.resolve(),cancel(){}});
  w.Element.prototype.scrollIntoView = function(options) { w.lastScroll = {id:this.dataset.eventId,...options}; };
  const input = (id,key,action='tap',durationMs=30) => ({id,type:'input',key,action,durationMs});
  try {
    w.eval(fs.readFileSync(path.join(ui,'app.js'),'utf8') + '\nwindow.__sequenceState = () => ({ collapsedLoops: collapsedMacroLoops });');
    await new Promise(resolve=>setImmediate(resolve));
    w.openMacroEditorDocument({mode:'create',character:'Clorinde',name:'Demo',canSave:true,canEditEvents:true,events:[
      input('e','E'),input('q','Q'),input('n1','LButton'),input('n2','LButton'),input('n3','LButton'),
      {id:'outer',type:'loop',count:2,children:[{id:'inner',type:'loop',count:2,children:[
        input('held-down','LButton','down',0),{id:'held-delay',type:'delay',durationMs:450},input('held-up','LButton','up',0)
      ]}]}
    ]});
    const strip = w.document.getElementById('macroSequenceTokens');
    const buttons = () => Array.from(strip.querySelectorAll('button'));
    assert.ok(strip.textContent.startsWith('E→Q→3N→'));
    assert.equal(strip.closest('.macro-editor-header').parentElement.id,'macroEditorForm');
    buttons().find(b=>b.textContent==='3N').click();
    assert.deepEqual(Array.from(w.document.querySelectorAll('.macro-event-card.is-selected'),c=>c.dataset.eventId),['n1','n2','n3']);
    assert.equal(w.lastScroll.id,'n1');
    assert.equal(w.document.activeElement.dataset.eventId,'n1');
    w.__sequenceState().collapsedLoops.add('outer'); w.__sequenceState().collapsedLoops.add('inner'); w.renderMacroEditorEvents();
    assert.ok(w.document.querySelectorAll('.macro-event-card.is-folded').length > 0);
    buttons().find(b=>b.textContent==='C').click();
    assert.equal(w.document.querySelectorAll('.macro-event-card.is-folded').length,0);
    assert.deepEqual(Array.from(w.document.querySelectorAll('.macro-event-card.is-selected'),c=>c.dataset.eventId),['held-down','held-up']);
    assert.equal(w.lastScroll.id,'held-down');
    const key = w.document.querySelector('[data-event-id="q"] [data-event-field="key"]');
    key.value='F'; key.dispatchEvent(new w.Event('change',{bubbles:true}));
    assert.ok(strip.textContent.startsWith('E→F→3N'));
    const hold = w.document.querySelector('[data-event-id="n1"] [data-event-field="durationMs"]');
    hold.value='350'; hold.dispatchEvent(new w.Event('input',{bubbles:true}));
    assert.ok(strip.textContent.startsWith('E→F→C→2N'));
    w.undoMacroEditorEvents();
    assert.ok(strip.textContent.startsWith('E→F→3N'));
    assert.equal(w.document.getElementById('comboDropHint'),null);
    console.log('PASS: complete app initialization, fixed header location, real token clicks, grouped selection, nested unfolding, field edits and undo refresh.');
  } finally {
    await new Promise(resolve=>setImmediate(resolve));
    dom.window.close();
  }
})().catch(error=>{console.error(error);process.exitCode=1});
