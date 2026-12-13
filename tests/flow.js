const puppeteer=require('puppeteer-core');
(async()=>{
const b=await puppeteer.launch({executablePath:'/usr/bin/google-chrome',args:['--no-sandbox']});
const p=await b.newPage(); const errs=[]; p.on('pageerror',e=>errs.push(e.message)); p.on('console',m=>m.type()==='error'&&errs.push(m.text()));
await p.setViewport({width:390,height:844});
await p.goto('file:///mnt/project-files/venne-liga/index.html');
const seen=[];let shotQ=0,shotC=0,shotH=0;
await p.evaluate(()=>{const d=Store.dispatch;d('CREATE_GAME',{humans:['Anna','Bo','Cato'],leagueId:'PL',bots:0});d('START_DRAFT');let n=0;
 while(Store.get().phase==='draft'&&n++<3000){const s=Store.get();if(s.draft.stage==='awaitSpin')d('SPIN_REEL');else if(s.draft.stage==='spinning')d('REEL_LANDED',{now:Date.now()});else d('AUTO_PICK');}
 d('START_SEASON');});
for(let chunk=0;chunk<5;chunk++){
  await p.evaluate(()=>{const d=Store.dispatch;d('START_CHUNK');d('FINISH_CHUNK');d('CONTINUE');});
  for(let k=0;k<30&&await p.evaluate(()=>Store.get().phase==='dilemmas');k++){
    await new Promise(r=>setTimeout(r,150));
    const st=await p.evaluate(()=>{const s=Store.get();return {cur:s.dilemma.current&&{kind:s.dilemma.current.kind,n:s.dilemma.current.options.length,sec:s.dilemma.current.seconds},hand:!!document.querySelector('[data-act=showDilemma]')};});
    if(!st.cur){ if(st.hand){seen.push('handoff');if(!shotH++)await p.screenshot({path:'h-handoff.png'});await p.click('[data-act=showDilemma]');} continue;}
    seen.push(`${st.cur.kind}/${st.cur.sec}s`);
    if(st.cur.n===1){ if(!shotQ++)await p.screenshot({path:'h-quick.png'}); if(seen.length%2) {await new Promise(r=>setTimeout(r,st.cur.sec*1000+400));} else await p.click('[data-act=choose]'); }
    else { if(!shotC++)await p.screenshot({path:'h-choice.png'}); await p.click('[data-act=choose]'); }
  }
}
console.log(seen.join(' '));console.log('phase',await p.evaluate(()=>Store.get().phase+' '+Store.get().season.chunkIdx));console.log('errors',errs);
await b.close();})();
