const puppeteer=require('puppeteer-core');
(async()=>{const b=await puppeteer.launch({executablePath:'/usr/bin/google-chrome',args:['--no-sandbox']});const errs=[];const wait=ms=>new Promise(r=>setTimeout(r,ms));
const mob=process.argv[2]==='m';const p=await b.newPage(); p.on('pageerror',e=>errs.push(e.message));
await p.setViewport(mob?{width:390,height:844}:{width:1280,height:900});await p.goto('file:///mnt/project-files/venne-liga/index.html');await wait(300);
const r=await p.evaluate(()=>{const d=Store.dispatch;d('CREATE_GAME',{humans:['Fredrik','Sindre'],leagueId:'PL',bots:2,botStyle:'smart'});d('START_DRAFT');let n=0;while(Store.get().phase==='draft'&&n++<3000){const s=Store.get();if(s.draft.stage==='awaitSpin')d('SPIN_REEL');else if(s.draft.stage==='spinning')d('REEL_LANDED',{now:Date.now()});else d('AUTO_PICK');}d('START_SEASON');
 const s=Store.get();let q=0;while(s.season.stage!=='summary'&&q++<100){if(s.season.stage==='ready')d('START_CHUNK');else d('FINISH_CHUNK');}
 s.season.duelPrize={[s.managers[0].id]:s.managers[1].id,[s.managers[2].id]:s.managers[3].id};d('CONTINUE');const dn=Store.get().dilemma;const k=Object.keys(dn.duelNight);dn.duelNight={...dn.duelNight,[k[0]]:{...dn.duelNight[k[0]],tier:'icon'}};UI.render(Store.get());return {dn:JSON.stringify(s.dilemma.duelNight),ph:s.phase};});
console.log(r);for(const t of [900,1700,1880,1980,2120,2300,2600]){await wait(t-(globalThis.__l||0));globalThis.__l=t;await p.screenshot({path:'/tmp/t/wh/juice-'+t+'.png'});}await wait(1500);await p.screenshot({path:`/tmp/t/wh/dn-${mob?'m':'pc'}.png`,fullPage:true});
await p.click('[data-act=duelSeen]');await wait(300);console.log(await p.evaluate(()=>({dn:Store.get().dilemma.duelNight,cup:!!Store.get().dilemma.cupNight})),errs);await b.close();})();
