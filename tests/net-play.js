// Two browser pages play one online room over the BroadcastChannel test transport (?net=local).
const puppeteer=require('puppeteer-core'),http=require('http'),fs=require('fs');
const bots=+(process.argv[2]||1);
const srv=http.createServer((q,r)=>{r.setHeader('content-type','text/html');r.end(fs.readFileSync('/tmp/vl/index.html'));}).listen(8765);
(async()=>{const b=await puppeteer.launch({protocolTimeout:20000,executablePath:'/usr/bin/google-chrome',args:['--no-sandbox','--disable-background-timer-throttling','--disable-renderer-backgrounding','--disable-backgrounding-occluded-windows']});const errs=[];const wait=ms=>new Promise(r=>setTimeout(r,ms));
const mk=async(nm)=>{const p=await b.newPage();p.on('pageerror',e=>errs.push(nm+': '+e.message));p.on('console',m=>{if(m.type()==='error')errs.push(nm+' console:'+m.text())});await p.setViewport({width:1366,height:820});return p;};
const A=await mk('host');console.log('A');const B=await mk('guest');console.log('B');
await A.evaluateOnNewDocument(()=>localStorage.setItem('venneLiga.names','["Fredrik"]'));await A.goto('http://localhost:8765/?net=local');await wait(300);
console.log('goto ok');await A.bringToFront();await A.click('[data-act=netHost]');await wait(500);
console.log('hosted');const code=await A.evaluate(()=>document.querySelector('.room-code').textContent);
await A.screenshot({path:'/tmp/vl/play/net-1-host.png'});
await B.goto('http://localhost:8765/?net=local#join='+code);await wait(300);
await B.bringToFront();await B.type('[data-input=joinName]','Sindre');await B.click('[data-act=netGo]');await wait(600);
await B.bringToFront();await B.screenshot({path:'/tmp/vl/play/net-2-guest-wait.png'});await A.bringToFront();await A.screenshot({path:'/tmp/vl/play/net-3-host-room.png'});
console.log('joined');const names=await A.evaluate(()=>Net.names());
for(let i=0;i<bots;i++){await A.evaluate(()=>{const e=document.querySelector('[data-act=bots][data-val="1"]');e&&e.click();});await wait(100);}
await A.bringToFront();await A.click('[data-act=startGame]');await wait(800);
console.log('started');const ORDER=['startDraft','spin','pick','winterConfirm','choose','showDilemma','startSeason','startChunk','finishChunk','cupKickoff','cupPlan','cupSeen','duelSeen','continue'];
const shots={};let step=0;const log=[];
async function tick(p,who){await p.bringToFront();
  const st=await p.evaluate(()=>{const s=Store.get();const acts=[...document.querySelectorAll('[data-act]')].filter(e=>!e.disabled&&!e.classList.contains('net-lock')&&e.offsetParent!==null).map(e=>e.dataset.act);
    const locked=document.querySelectorAll('.net-lock').length;return {phase:s.phase,acts:[...new Set(acts)],locked,key:[s.phase,s.season&&s.season.stage,s.dilemma&&s.dilemma.current&&s.dilemma.current.kind].join('|')};});
  if(!shots[who+st.key]&&Object.keys(shots).length<40){shots[who+st.key]=1;await p.screenshot({path:`/tmp/vl/play/net-${who}-${Object.keys(shots).length}-${st.key.replace(/\|/g,'_')}.png`});}
  if(st.phase==='final')return 'final';
  const act=ORDER.find(a=>st.acts.includes(a));if(!act)return null;
  await p.evaluate(a=>{const c=[...document.querySelectorAll(`[data-act="${a}"]`)].filter(e=>!e.disabled&&!e.classList.contains('net-lock')&&e.offsetParent!==null&&!(a==='cupPlan'&&e.closest('.cc')&&e.closest('.cc').querySelector('.sel')));const x=c[Math.floor(Math.random()*c.length)];x&&x.click();},act);
  log.push(`${who} ${st.key} ${act}`);return act;
}
let done=0;
while(step++<2000){const a=await tick(A,'host');const g=await tick(B,'guest');if(a==='final'&&g==='final')break;await wait(a==='spin'||g==='spin'?2300:300);}
const sync=await Promise.all([A,B].map(p=>p.evaluate(()=>{const s=Store.get();return JSON.stringify({rng:s.rngState,phase:s.phase,table:s.season&&s.season.table});})));
// Guest tries a host-only action directly: must be ignored by the host
console.log(JSON.stringify({code,names,steps:step,synced:sync[0]===sync[1],phase:JSON.parse(sync[0]).phase,errs:errs.slice(0,8),guestActs:log.filter(l=>l.startsWith('guest')).length}));
fs.writeFileSync('/tmp/vl/play/net.log',log.join('\n'));
await b.close();srv.close();})();
