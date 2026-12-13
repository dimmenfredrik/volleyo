const puppeteer=require('puppeteer-core');
(async()=>{
const b=await puppeteer.launch({executablePath:'/usr/bin/google-chrome',args:['--no-sandbox']});
const p=await b.newPage(); const errs=[]; p.on('pageerror',e=>errs.push(e.message)); p.on('console',m=>m.type()==='error'&&errs.push(m.text()));
await p.setViewport({width:390,height:844});
await p.goto('file:///mnt/project-files/venne-liga/index.html');
await p.evaluate(()=>{const d=Store.dispatch;d('CREATE_GAME',{humans:['Fredrik'],leagueId:'PL',bots:1});d('START_DRAFT');let n=0;
 while(Store.get().phase==='draft'&&n++<3000){const s=Store.get();if(s.draft.stage==='awaitSpin')d('SPIN_REEL');else if(s.draft.stage==='spinning')d('REEL_LANDED',{now:Date.now()});else d('AUTO_PICK');}});
await p.click('[data-act=startSeason]');await new Promise(r=>setTimeout(r,400));
await p.screenshot({path:'b1-spinning.png',fullPage:true});
await new Promise(r=>setTimeout(r,2400));
await p.screenshot({path:'b2-bench.png',fullPage:true});
const btn=await p.$('[data-act=benchSwap]'); if(btn){await btn.click();}
await p.screenshot({path:'b3-swapped.png',fullPage:true});
const shots={};let quickSec=null,decSec=null;
for(let c=0;c<5;c++){
  await p.evaluate(()=>{const d=Store.dispatch;d('START_CHUNK');d('FINISH_CHUNK');d('CONTINUE');});
  for(let k=0;k<14&&await p.evaluate(()=>Store.get().phase==='dilemmas');k++){
    await new Promise(r=>setTimeout(r,1200));
    const st=await p.evaluate(()=>{const d=Store.get().dilemma.current;return d&&{kind:d.kind,t:document.getElementById('timerText')?.textContent,sec:d.seconds};});
    if(!st){const cs=await p.$('[data-act=cupSeen]');if(cs){shots.cup=1;await cs.click();}continue;}
    if(!shots[st.kind]){shots[st.kind]=1;await p.screenshot({path:`b-${st.kind}.png`,fullPage:true});}
    if(['gave','uflaks'].includes(st.kind))quickSec=st.sec;else decSec=st.sec;
    await p.click(st.kind==='vinter'?'[data-act=winterConfirm]':'[data-act=choose]');
  }
}
console.log('shots',Object.keys(shots),'quick',quickSec,'decision',decSec);
await p.screenshot({path:'b4-ready.png',fullPage:true});
console.log('errors',errs);await b.close();})();
