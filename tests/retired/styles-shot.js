const puppeteer=require('puppeteer-core');
(async()=>{const b=await puppeteer.launch({executablePath:'/usr/bin/google-chrome',args:['--no-sandbox']});const wait=ms=>new Promise(r=>setTimeout(r,ms));const errs=[];
for (const [w,h,tag] of [[1366,900,'pc'],[390,844,'m']]) {
const p=await b.newPage();p.on('pageerror',e=>errs.push(e.message));await p.setViewport({width:w,height:h});await p.goto('file:///mnt/project-files/venne-liga/index.html');await wait(300);
await p.evaluate(()=>{const d=Store.dispatch;d('CREATE_GAME',{humans:['Fredrik'],leagueId:'PL',bots:1,botStyle:'smart'});d('START_DRAFT');
 let n=0;while(n++<200){const s=Store.get(),me=s.managers.find(m=>!m.isBot);const mine=me.slots.filter(x=>x.playerId).length;const cur=s.draft.stage;
  if(mine>=5&&cur==='picking'&&Draft.current(s)===me)break;
  if(cur==='awaitSpin')d('SPIN_REEL');else if(cur==='spinning')d('REEL_LANDED',{now:Date.now()});else d('AUTO_PICK');}});
await wait(1800);await p.evaluate(()=>{const e=document.querySelector('.stbar');e&&e.scrollIntoView();window.scrollBy(0,-150);});await wait(200);
await p.screenshot({path:`play/sty-${tag}.png`});
await p.evaluate(()=>{const d=Store.dispatch;let n=0;while(Store.get().phase==='draft'&&n++<3000){const s=Store.get();if(s.draft.stage==='awaitSpin')d('SPIN_REEL');else if(s.draft.stage==='spinning')d('REEL_LANDED',{now:Date.now()});else d('AUTO_PICK');}d('START_SEASON');});
await wait(800);await p.evaluate(()=>{const e=document.querySelector('.rteam .stbar');e&&e.scrollIntoView();window.scrollBy(0,-300);});await wait(200);await p.screenshot({path:`play/sty-ready-${tag}.png`});
const ow=await p.evaluate(()=>document.documentElement.scrollWidth-innerWidth);if(ow>0)errs.push(tag+' overflow '+ow);}
console.log(errs);await b.close();})();
