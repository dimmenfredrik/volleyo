const puppeteer=require('puppeteer-core');
(async()=>{const b=await puppeteer.launch({executablePath:'/usr/bin/google-chrome',args:['--no-sandbox']});const errs=[];const wait=ms=>new Promise(r=>setTimeout(r,ms));
const [w,h,tag]=process.argv[2]==='m'?[390,844,'m']:[1280,900,'pc'];
const p=await b.newPage(); p.on('pageerror',e=>errs.push(e.message));
await p.setViewport({width:w,height:h});await p.goto('file:///mnt/project-files/venne-liga/index.html');await wait(300);
await p.evaluate(()=>{const d=Store.dispatch;d('CREATE_GAME',{humans:['Fredrik','Sindre'],leagueId:'PL',bots:2,botStyle:'smart'});d('START_DRAFT');let n=0;while(Store.get().phase==='draft'&&n++<3000){const s=Store.get();if(s.draft.stage==='awaitSpin')d('SPIN_REEL');else if(s.draft.stage==='spinning')d('REEL_LANDED',{now:Date.now()});else d('AUTO_PICK');}d('START_SEASON');
 let q=0;while(Store.get().phase!=='dilemmas'&&q++<500){const s=Store.get();if(s.season.stage==='ready')d('START_CHUNK');else if(s.season.stage==='playing')d('FINISH_CHUNK');else d('CONTINUE');}
 q=0;while(!Store.get().dilemma.current&&q++<50){const s=Store.get();if(s.dilemma.cupNight)(Store.get().managers.forEach(m=>d('CUP_PLAN',{mid:m.id,plan:['rest','norm','all'][Math.floor(Math.random()*3)]})),d('CUP_KICKOFF'),d('CUP_SEEN'));else d('SHOW_DILEMMA',{now:Date.now()});}});
for(const id of ['prospect','loan','mindgames','bus','chest','relic']){
  const ok=await p.evaluate(id=>{const s=Store.get(),m=s.managers[0];s.dilemma.current=null;if(id==='relic'){m.relics=['gloves','horn'];}
    const x=DILEMMAS[id].build(s,m);if(!x)return false;
    if(id==='relic'){x.options=[...['sling','drum','oldguard'].map(r=>({key:r,label:RELICS[r].name,desc:RELICS[r].build,fx:RELICS[r].fx}))];x.safe='sling';}
    s.dilemma.current={id,kind:DILEMMAS[id].kind,managerId:m.id,seconds:30,...x,options:x.options.map(o=>({...o,fx:o.fx||EVENT_FX[id+'.'+o.key]||''}))};
    UI.render(s);return true;},id);
  if(id==='relic'){await wait(2600);await p.hover('.rcard:nth-child(3)');await wait(300);console.log('hl',await p.$$eval('.myteam .slot.hl',e=>e.length));}await wait(2600);await p.screenshot({path:`wh/card-${tag}-${id}.png`,fullPage:true});console.log(id,ok);
}
console.log('errors',errs);await b.close();})();
