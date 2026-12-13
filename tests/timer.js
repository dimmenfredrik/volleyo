const puppeteer=require('puppeteer-core');
(async()=>{
const b=await puppeteer.launch({executablePath:'/usr/bin/google-chrome',args:['--no-sandbox']});
const p=await b.newPage();await p.setViewport({width:390,height:844});
await p.goto('file:///mnt/project-files/venne-liga/index.html');
for(const [hum,bots] of [[1,0],[1,3],[4,0],[8,0]]){
const r=await p.evaluate(async(hum,bots)=>{const d=Store.dispatch;d('RESET');d('CREATE_GAME',{humans:Array.from({length:hum},(_,i)=>'H'+i),leagueId:'PL',bots});d('START_DRAFT');let n=0;
 while(Store.get().phase==='draft'&&n++<3000){const s=Store.get();if(s.draft.stage==='awaitSpin')d('SPIN_REEL');else if(s.draft.stage==='spinning')d('REEL_LANDED',{now:Date.now()});else d('AUTO_PICK');}
 d('START_SEASON');const out=[];
 for(let c=0;c<5;c++){d('START_CHUNK');d('FINISH_CHUNK');d('CONTINUE');
   for(let k=0;k<20&&Store.get().phase==='dilemmas';k++){await new Promise(r=>setTimeout(r,1300));const s=Store.get();
     if(!s.dilemma.current){(Store.get().managers.forEach(m=>d('CUP_PLAN',{mid:m.id,plan:['rest','norm','all'][Math.floor(Math.random()*3)]})),d('CUP_KICKOFF'),d('CUP_SEEN')),d('SHOW_DILEMMA',{now:Date.now()});continue;}
     out.push(`${s.dilemma.current.kind}:${document.getElementById('timerText')?.textContent}/${s.dilemma.current.seconds}`);d('RESOLVE_DILEMMA',{key:s.dilemma.current.safe});}}
 return out.slice(0,6).join(' ');},hum,bots);
console.log(hum,'humans',bots,'bots →',r);}
await b.close();})();
