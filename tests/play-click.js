// Real-click playthrough: clicks like a player, logs screens, dead time, errors, overflow, bursts.
const puppeteer=require('puppeteer-core');
const mob=process.argv[2]==='m', tag=process.argv[3]||'a', humansN=+(process.argv[4]||2), bots=+(process.argv[5]||2);
(async()=>{const b=await puppeteer.launch({executablePath:'/usr/bin/google-chrome',args:['--no-sandbox']});const errs=[];const wait=ms=>new Promise(r=>setTimeout(r,ms));
const p=await b.newPage(); p.on('pageerror',e=>errs.push(e.message)); p.on('console',m=>{if(m.type()==='error')errs.push('console:'+m.text())});
await p.setViewport(mob?{width:390,height:844}:{width:1366,height:820});await p.goto('file:///mnt/project-files/venne-liga/index.html');await wait(400);
await p.evaluate(()=>{window.__bursts=0;new MutationObserver(ms=>ms.forEach(m=>m.addedNodes.forEach(n=>{if(n.classList&&n.classList.contains('burst'))window.__bursts++;}))).observe(document.body,{childList:true});});
// set up lobby through state (lobby UI tested before), then play by clicks
await p.evaluate((h,bt)=>{const names=['Fredrik','Sindre','Jonas','Ola'].slice(0,h);Store.dispatch('CREATE_GAME',{humans:names,leagueId:'PL',bots:bt,botStyle:'smart'});},humansN,bots);
const seen={}, log=[]; let last=Date.now(), step=0, lastKey='';
const ORDER=['startDraft','rerollFormation:skip','spin','skipBots','pick','winterConfirm','choose','showDilemma','benchSwap:skip','startSeason','startChunk','finishChunk','cupKickoff','cupPlan','cupSeen','duelSeen','continue'];
while(step++<1500){
  const st=await p.evaluate(()=>{const s=Store.get();const d=s.dilemma&&s.dilemma.current;
    const key=[s.phase,s.draft&&s.draft.stage,s.season&&s.season.stage,d&&d.kind,s.dilemma&&s.dilemma.cupNight?'cup':'',s.dilemma&&s.dilemma.duelNight?'duel':''].join('|');
    const acts=[...document.querySelectorAll('[data-act]')].filter(e=>!e.disabled&&e.offsetParent!==null).map(e=>e.dataset.act);
    const ow=document.documentElement.scrollWidth>innerWidth+1;
    return {key,acts:[...new Set(acts)],ow,phase:s.phase};});
  if(st.phase==='final'){await wait(1500);await p.screenshot({path:`play/${tag}-final.png`,fullPage:true});log.push('FINAL');break;}
  if(st.key!==lastKey){ if(!seen[st.key]){seen[st.key]=1;await wait(mob?900:700);await p.screenshot({path:`play/${tag}-${Object.keys(seen).length}-${st.key.replace(/\|/g,'_')}.png`,fullPage:false});}
    if(st.ow)log.push('OVERFLOW '+st.key); lastKey=st.key;}
  let act=null;
  for(const a of ORDER){if(a.endsWith(':skip'))continue;if(st.acts.includes(a)){act=a;break;}}
  if(!act){await wait(250);continue;}
  const dead=Date.now()-last;
  if(act==='pick'){await p.evaluate(()=>{const c=document.querySelector('[data-act=pick]:not([disabled])');c&&c.click();});}
  else if(act==='cupPlan'){await p.evaluate(()=>{const c=[...document.querySelectorAll('.cc')].find(x=>!x.querySelector('.sel'));if(c){const o=c.querySelectorAll('[data-act=cupPlan]');o[Math.floor(Math.random()*o.length)].click();}});}
  else if(act==='choose'){await p.evaluate(()=>{const c=[...document.querySelectorAll('[data-act=choose]:not([disabled])')];const x=c[Math.floor(Math.random()*c.length)];x&&x.click();});}
  else await p.evaluate(a=>{const e=[...document.querySelectorAll(`[data-act="${a}"]`)].find(e=>!e.disabled&&e.offsetParent!==null);e&&e.click();},act);
  log.push(`${st.key} -> ${act} (+${dead}ms)`); last=Date.now();
  await wait(act==='spin'?2300:act==='startChunk'?400:350);
}
const bursts=await p.evaluate(()=>window.__bursts);
const fs=require('fs');fs.writeFileSync(`play/${tag}.log`,log.join('\n'));
console.log(JSON.stringify({tag,steps:step,bursts,errs:errs.slice(0,5),screens:Object.keys(seen).length,overflow:log.filter(l=>l.startsWith('OVER'))}));await b.close();})();
