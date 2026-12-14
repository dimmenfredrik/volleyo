const puppeteer=require('/tmp/t/node_modules/puppeteer-core');
const [file,out,w,h]=[process.argv[2],process.argv[3],+(process.argv[4]||1366),+(process.argv[5]||900)];
(async()=>{const b=await puppeteer.launch({executablePath:'/usr/bin/google-chrome',args:['--no-sandbox']});const errs=[];const wait=ms=>new Promise(r=>setTimeout(r,ms));
const p=await b.newPage(); p.on('pageerror',e=>errs.push(e.message));
await p.setViewport({width:w,height:h,deviceScaleFactor:1});await p.goto('file://'+file);await wait(400);
await p.evaluate(()=>{const d=Store.dispatch;d('CREATE_GAME',{humans:['Fredrik','Sindre'],leagueId:'PL',bots:0,botStyle:'smart',seed:7});d('START_DRAFT');let n=0;while(Store.get().phase==='draft'&&n++<3000){const s=Store.get();if(s.draft.stage==='awaitSpin')d('SPIN_REEL');else if(s.draft.stage==='spinning')d('REEL_LANDED',{now:Date.now()});else d('AUTO_PICK');}d('START_SEASON');
 let blocks=0,q=0;while(q++<500){const s=Store.get();if(s.phase==='season'&&s.season.stage==='summary'){if(blocks++>=0)break;d('CONTINUE');}
 else if(s.phase==='season'&&s.season.stage==='ready')d('START_CHUNK');else if(s.phase==='season'&&s.season.stage==='playing')d('FINISH_CHUNK');
 else if(s.phase==='dilemmas'){if(s.dilemma.cupNight){s.managers.forEach(m=>d('CUP_PLAN',{mid:m.id,plan:'norm'}));d('CUP_KICKOFF');d('CUP_SEEN');if(Store.get().dilemma.shootout)break;}else if(s.dilemma.current)d('RESOLVE_DILEMMA',{key:s.dilemma.current.safe||s.dilemma.current.options[0].key});else d('CONTINUE');}
 else d('CONTINUE');}
 UI.render(Store.get());});
await wait(600);
const st=await p.evaluate(()=>{const s=Store.get();return s.phase+'/'+(s.season&&s.season.stage)+' block '+(s.season&&s.season.chunkIdx)+' h='+document.documentElement.scrollHeight});console.log(st);
await p.screenshot({path:out,fullPage:true});console.log('errors',errs);await b.close();})();
