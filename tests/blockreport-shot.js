const puppeteer=require('puppeteer-core');
(async()=>{const b=await puppeteer.launch({executablePath:'/usr/bin/google-chrome',args:['--no-sandbox']});const wait=ms=>new Promise(r=>setTimeout(r,ms));const errs=[];
for (const [w,h,tag] of [[1366,900,'pc'],[390,844,'m']]) {
const p=await b.newPage();p.on('pageerror',e=>errs.push(e.message));await p.setViewport({width:w,height:h});await p.goto('file:///mnt/project-files/venne-liga/index.html');await wait(300);
await p.evaluate(()=>{const d=Store.dispatch;d('CREATE_GAME',{humans:['Fredrik','Sindre'],leagueId:'PL',bots:2,botStyle:'smart'});d('START_DRAFT');let n=0;while(Store.get().phase==='draft'&&n++<3000){const s=Store.get();if(s.draft.stage==='awaitSpin')d('SPIN_REEL');else if(s.draft.stage==='spinning')d('REEL_LANDED',{now:Date.now()});else d('AUTO_PICK');}d('START_SEASON');d('START_CHUNK');d('FINISH_CHUNK');});
await wait(600);await p.evaluate(()=>{const e=document.querySelector('.br');e&&e.scrollIntoView();window.scrollBy(0,-80);});await wait(200);
await p.screenshot({path:`play/br-${tag}.png`});const ow=await p.evaluate(()=>document.documentElement.scrollWidth-innerWidth);if(ow>0)errs.push(tag+' overflow '+ow);}
console.log(errs);await b.close();})();
