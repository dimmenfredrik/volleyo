const puppeteer=require('puppeteer-core');
(async()=>{const b=await puppeteer.launch({executablePath:'/usr/bin/google-chrome',args:['--no-sandbox']});const wait=ms=>new Promise(r=>setTimeout(r,ms));const errs=[];
const p=await b.newPage();p.on('pageerror',e=>errs.push(e.message));await p.setViewport({width:1366,height:900});await p.goto('file:///mnt/project-files/venne-liga/index.html');await wait(300);
await p.evaluate(()=>{const d=Store.dispatch;d('CREATE_GAME',{humans:['Fredrik'],leagueId:'PL',bots:1,botStyle:'smart'});d('START_DRAFT');let n=0;while(Store.get().phase==='draft'&&n++<3000){const s=Store.get();if(s.draft.stage==='awaitSpin')d('SPIN_REEL');else if(s.draft.stage==='spinning')d('REEL_LANDED',{now:Date.now()});else d('AUTO_PICK');}d('START_SEASON');
 // play until a duel prize is pending, accepting every duel
 let q=0;while(q++<400){const s=Store.get();if(s.phase==='season'){if(s.season.stage==='ready')d('START_CHUNK');else if(s.season.stage==='playing')d('FINISH_CHUNK');else{ if(Object.keys(s.season.duelPrize||{}).length) break; d('CONTINUE');}}
  else if(s.phase==='dilemmas'){if(s.dilemma.duelNight)d('DUEL_SEEN');else if(s.dilemma.cupNight){if(s.dilemma.cupNight.plan){s.managers.forEach(m=>d('CUP_PLAN',{mid:m.id,plan:'norm'}));d('CUP_KICKOFF');}d('CUP_SEEN');}else if(!s.dilemma.current)d('SHOW_DILEMMA',{now:Date.now()});else{const c=s.dilemma.current;d('RESOLVE_DILEMMA',{key:c.kind==='duell'?(c.options.find(o=>/accept|challenge/i.test(o.key+o.label))||c.options[0]).key:c.safe});}} else break;}
 return {phase:Store.get().phase,stage:Store.get().season&&Store.get().season.stage,dp:Store.get().season.duelPrize};});
console.log(await p.evaluate(()=>({ph:Store.get().phase,dp:JSON.stringify(Store.get().season.duelPrize)})));
await p.click('[data-act=continue]').catch(e=>errs.push('no continue btn'));
const t0=Date.now();for(const t of [2300,2700,3300]){await wait(t-(Date.now()-t0));await p.screenshot({path:'play/rv-'+t+'.png'});}
console.log(await p.evaluate(()=>document.querySelector('.rv-ov')?document.querySelector('.rv-ov').className:'no overlay'));
console.log(errs);await b.close();})();
