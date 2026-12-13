// Time limit off (default): no clock in the draft or on cards, nothing is auto-picked or auto-chosen.
const puppeteer=require('puppeteer-core');
(async()=>{
const b=await puppeteer.launch({executablePath:'/usr/bin/google-chrome',args:['--no-sandbox']});
const p=await b.newPage(); const errs=[]; p.on('pageerror',e=>errs.push(e.message));
await p.setViewport({width:1280,height:800});
await p.goto('file:///mnt/project-files/venne-liga/index.html');
await p.click('[data-act=toSetup]'); await p.type('input[data-input=name]','Fredrik');
await p.click('[data-act=startGame]'); await p.click('[data-act=startDraft]');
await p.waitForSelector('[data-act=spin]',{timeout:60000}); await p.click('[data-act=spin]');
await p.waitForSelector('.pgroups',{timeout:10000}); await new Promise(r=>setTimeout(r,2500));
const pick0=await p.evaluate(()=>Store.get().draft.pickNo);
await new Promise(r=>setTimeout(r,16500));
const draft=await p.evaluate(()=>({pick:Store.get().draft.pickNo,stage:Store.get().draft.stage,clock:!!document.getElementById('timerText'),ends:Store.get().draft.timerEndsAt}));
if(draft.pick!==pick0||draft.stage!=='picking'||draft.clock||draft.ends) errs.push('draft timer '+JSON.stringify(draft));
await p.evaluate(()=>{const d=Store.dispatch;let n=0;while(Store.get().phase==='draft'&&n++<3000){const s=Store.get();if(s.draft.stage==='awaitSpin')d('SPIN_REEL');else if(s.draft.stage==='spinning')d('REEL_LANDED',{now:Date.now()});else d('AUTO_PICK');}d('START_SEASON');d('START_CHUNK');d('FINISH_CHUNK');d('CONTINUE');});
await new Promise(r=>setTimeout(r,2500));
const card=await p.evaluate(()=>({cur:!!Store.get().dilemma.current,clock:!!document.getElementById('timerText'),ends:Store.get().dilemma.timerEndsAt,note:[...document.querySelectorAll('.timeout-note')].some(e=>e.offsetParent)}));
if(!card.cur||card.clock||card.ends||card.note) errs.push('card timer '+JSON.stringify(card));
console.log(JSON.stringify({draft,card,errs}));await b.close();})();
