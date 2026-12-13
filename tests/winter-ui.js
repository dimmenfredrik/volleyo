const puppeteer=require('puppeteer-core');
(async()=>{const b=await puppeteer.launch({executablePath:'/usr/bin/google-chrome',args:['--no-sandbox']});
const p=await b.newPage();const errs=[];p.on('pageerror',e=>errs.push(e.message));
await p.setViewport({width:390,height:844});await p.goto('file:///mnt/project-files/venne-liga/index.html');
await p.click('[data-act=toSetup]'); await p.type('input[data-input=name]','Fredrik'); await p.click('[data-act=startGame]');
await p.evaluate(()=>{const d=Store.dispatch; d('START_DRAFT');
 while(Store.get().phase==='draft'){const s=Store.get(); if(s.draft.stage==='awaitSpin')d('SPIN_REEL');else if(s.draft.stage==='spinning')d('REEL_LANDED',{now:0});else d('AUTO_PICK');}
 d('START_SEASON');
 for(let i=0;i<500;i++){const s=Store.get(); if(s.phase==='dilemmas'&&s.dilemma.current&&s.dilemma.current.kind==='vinter')break;
  if(s.phase==='season'){ if(s.season.stage==='ready')d('START_CHUNK');else if(s.season.stage==='playing')d('FINISH_CHUNK');else d('CONTINUE');}
  else { if(!s.dilemma.current)(Store.get().managers.forEach(m=>d('CUP_PLAN',{mid:m.id,plan:['rest','norm','all'][Math.floor(Math.random()*3)]})),d('CUP_KICKOFF'),d('CUP_SEEN')),d('SHOW_DILEMMA',{now:Date.now()}); else d('RESOLVE_DILEMMA',{key:'x'}); }}});
await new Promise(r=>setTimeout(r,400));
await p.click('.wrow[data-val="0"]'); await p.click('.wrow[data-val="2"]'); await new Promise(r=>setTimeout(r,300));
await p.screenshot({path:'w1.png'});
const label=await p.$eval('[data-act=winterConfirm]',e=>e.textContent);
await p.click('[data-act=winterConfirm]'); await new Promise(r=>setTimeout(r,500));
const s=await p.evaluate(()=>({phase:Store.get().phase,tr:(Store.get().season.transfers||[]).length,log:Store.get().season.log.filter(e=>e.text.startsWith('Winter')).map(e=>e.text)}));
await p.screenshot({path:'w2.png'});
console.log(JSON.stringify({label,s,errs})); await b.close();})();
