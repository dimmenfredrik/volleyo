// Penalty shootouts: odds, aims by rating, Spot Stoppers, and full PL cup + CL games with human shootouts.
// node tests/pens.js index.html [games]
const fs=require('fs');const h=fs.readFileSync(process.argv[2],'utf8');
let js=[...h.matchAll(/<script>([\s\S]*?)<\/script>/g)].map(m=>m[1]).join('\n');
const el={parentElement:{clientWidth:400},style:{},getBoundingClientRect(){},addEventListener(){},classList:{add(){}},children:[]};
global.document={getElementById:()=>el,querySelector:()=>null};global.localStorage={getItem:()=>null,setItem(){}};
global.setInterval=()=>0;global.setTimeout=()=>0;global.clearTimeout=()=>{};
js+=`;module.exports={Store,CONFIG,Shootout,SPOT_STOPPERS,PEN_DIVES,P,DB,isClub,clubLineup,Net};`;const m={exports:{}};new Function('module','require',js)(m,require);
const {Store,CONFIG,Shootout,SPOT_STOPPERS,PEN_DIVES,P,DB,isClub,Net}=m.exports;const D=Store.dispatch,S=Store.get;
const errs=[],ok=(c,msg)=>{if(!c)errs.push(msg)};const N=+process.argv[4]||+process.argv[3]||12;
const out={};
// 1. Odds. Every Spot Stopper exists and is a keeper.
for(const id of SPOT_STOPPERS)ok(P(id)&&P(id).positions[0]==='GK','spot stopper '+id);
const avgGoal=(t,g,aims)=>{let n=0,x=0;for(const a of aims)for(const d of PEN_DIVES){x+=Shootout.chance(null,t,g,a,d).goal;n++;}return x/n;};
const gk80={pid:'NEW-nick-pope',r:80},spec80={pid:'HRO-tim-krul',r:80};
out.goalAvg70=+avgGoal({pid:'x',r:70},gk80,['L','C','R']).toFixed(3);
out.goalAvg80=+avgGoal({pid:'x',r:80},gk80,['L','C','R']).toFixed(3);
out.goalAvg88=+avgGoal({pid:'x',r:88},gk80,['L','C','R']).toFixed(3);
out.goalAvg88elite=+avgGoal({pid:'x',r:88},gk80,['L','C','R','TL','chip','TR']).toFixed(3);
out.goalVsSpec=+avgGoal({pid:'x',r:80},spec80,['L','C','R']).toFixed(3);
ok(out.goalAvg70<out.goalAvg80&&out.goalAvg80<out.goalAvg88,'rating helps the taker');
ok(out.goalVsSpec<out.goalAvg80-0.03,'Spot Stopper saves more');
ok(out.goalAvg80>0.6&&out.goalAvg80<0.85,'blind conversion in a sane band '+out.goalAvg80);
ok(Shootout.chance(null,{r:80},gk80,'chip','L').goal>0.9,'chip beats a dive');ok(Shootout.chance(null,{r:80},gk80,'chip','C').goal<0.15,'chip vs a keeper who stays');
ok(Shootout.chance(null,{r:80},gk80,'TL','L').goal>Shootout.chance(null,{r:80},gk80,'L','L').goal,'top corner beats a right guess more often');
ok(Shootout.chance(null,{r:80},gk80,'TL','R').miss>Shootout.chance(null,{r:80},gk80,'L','R').miss,'top corner misses more');
// 2. Full games. Humans pick aims/dives at random; check the rules of every finished shootout.
const st={pl:0,cl:0,human:0,kicks:0,goals:0,sudden:0,eliteKicks:0,aims:{},both:0};
const checkShoot=sh=>{const [x,y]=sh.order;ok(sh.kicks.every((k,i)=>k.by===sh.order[i%2]),'alternating order');
  const n=sh.kicks.length,g=id=>sh.kicks.filter(k=>k.by===id&&k.res==='goal').length;ok(g(sh.winner)>g(sh.winner===x?y:x),'winner scored more');
  if(n>10){ok(n%2===0,'sudden death ends after equal kicks');st.sudden++;}else ok(n>=6,'at least 3 each');
  st.kicks+=n;st.goals+=sh.kicks.filter(k=>k.res==='goal').length;};
function playShoot(s){let sh=Shootout.current(s),guard=0;
  while(sh&&!sh.winner&&guard++<200){const k=Shootout.next(s,sh);const hb=Shootout.isHuman(s,k.by),hv=Shootout.isHuman(s,k.vs);
    if(hb){const a=k.aims[Math.floor(Math.random()*k.aims.length)];st.aims[a]=(st.aims[a]||0)+1;if(k.aims.length===6)st.eliteKicks++;
      ok(k.aims.length===(k.taker.r>=CONFIG.pens.eliteRating||['ICN','HRO'].includes(P(k.taker.pid).club)?6:3),'aims by rating');
      D('PEN_DIVE',{zone:'L'});if(hv)ok(sh.kicks.length===k.n,'dive before aim ignored');
      D('PEN_AIM',{zone:a});if(hv){ok(sh.aim===a&&sh.kicks.length===k.n,'aim waits for the keeper');st.both++;D('PEN_AIM',{zone:'C'});ok(sh.aim===a,'aim locked');}}
    if(hv&&!sh.winner&&sh.kicks.length===k.n)D('PEN_DIVE',{zone:PEN_DIVES[Math.floor(Math.random()*3)]});
    ok(sh.kicks.length===k.n+1,'one kick per input');}
  ok(sh.winner,'shootout finished');D('CONTINUE');D('CUP_SEEN');ok(Shootout.current(s)===sh,'nothing goes on before the shootout is done');
  checkShoot(sh);st.human++;D('PEN_DONE');}
for(let g=0;g<N;g++)for(const lg of ['PL','CL']){
  D('RESET');D('CREATE_GAME',{humans:g%2?['A','B']:['A'],leagueId:lg,bots:g%3,botStyle:'smart'});const s=S();D('START_DRAFT');
  let k=0;while(s.phase==='draft'&&k++<5000){if(s.draft.stage==='awaitSpin')D('SPIN_REEL');else if(s.draft.stage==='spinning')D('REEL_LANDED',{now:0});else D('AUTO_PICK');}
  D('START_SEASON');let q=0;
  while(s.phase!=='final'&&q++<5000){
    if(Shootout.current(s)){playShoot(s);continue;}
    if(s.phase==='season'){if(s.season.stage==='ready')D('START_CHUNK');else if(s.season.stage==='playing')D('SIM_WEEK');else D('CONTINUE');}
    else{const cn=s.dilemma.cupNight;
      if(cn&&cn.plan){for(const mm of s.managers)D('CUP_PLAN',{mid:mm.id,plan:'norm'});D('CUP_KICKOFF');continue;}
      if(cn){D('CUP_SEEN');continue;}
      if(s.dilemma.duelNight){D('DUEL_SEEN');continue;}
      if(!s.dilemma.current)D('SHOW_DILEMMA',{now:0});else D('RESOLVE_DILEMMA',{key:s.dilemma.current.safe});}
  }
  ok(s.phase==='final',lg+' final');
  if(lg==='PL'){ok(s.season.cup.winner&&s.season.cup.rounds.length===4,'cup done');for(const r of s.season.cup.rounds)for(const t of r){ok(t.winner,'cup tie winner');if(t.hg===t.ag){ok(t.pens===t.winner&&/on penalties/.test(t.so),'cup pens line');st.pl++;}}}
  else{ok(s.season.ko.winner&&s.season.ko.rounds.length===5,'CL done');for(const r of s.season.ko.rounds)for(const t of r.ties){ok(t.winner,'CL tie winner');if(t.pens){ok(/on penalties/.test(t.so),'CL pens line');st.cl++;}}}
  ok(!s.season.shoots.length,'no shootout left');
}
// 3. Two humans in one shootout: the aim stays hidden until the keeper picks; online only the right seat may act.
{D('RESET');D('CREATE_GAME',{humans:['A','B'],leagueId:'PL',bots:0,botStyle:'smart'});const s=S();D('START_DRAFT');
 let k=0;while(s.phase==='draft'&&k++<5000){if(s.draft.stage==='awaitSpin')D('SPIN_REEL');else if(s.draft.stage==='spinning')D('REEL_LANDED',{now:0});else D('AUTO_PICK');}
 D('START_SEASON');const sh=Shootout.create(s,'m0','m1',{ctx:'test'});s.season.shoots.push(sh);
 for(let i=0;i<6&&!sh.winner;i++){const n=Shootout.next(s,sh);
   ok(Net.allowed(s,'PEN_AIM',{},n.by)&&!Net.allowed(s,'PEN_AIM',{},n.vs),'online: only the taker aims');
   ok(Net.allowed(s,'PEN_DIVE',{},n.vs)&&!Net.allowed(s,'PEN_DIVE',{},n.by),'online: only the keeper dives');
   ok(!Net.allowed(s,'PEN_DONE',{},n.by),'online: only the host closes');
   D('PEN_AIM',{zone:'L'});ok(sh.aim==='L'&&sh.kicks.length===i,'hidden aim');D('PEN_DIVE',{zone:'R'});ok(sh.kicks.length===i+1&&!sh.aim&&sh.kicks[i].aim==='L'&&sh.kicks[i].dive==='R','kick after the dive');st.both++;}
 s.season.shoots.length=0;}
// 4. Same seed, same inputs = same shootout (seeded RNG).
{const run=()=>{D('RESET');const s=S();s.rngState=12345;D('CREATE_GAME',{humans:['A'],leagueId:'PL',bots:1,botStyle:'smart'});const sh=Shootout.create(s,'c:ARS','c:CHE',{ctx:'t'});Shootout.auto(s,sh);return JSON.stringify(sh.kicks);};ok(run()===run(),'deterministic');}
console.log(JSON.stringify({...out,...st,conv:+(st.goals/st.kicks).toFixed(3),errors:[...new Set(errs)]}));
