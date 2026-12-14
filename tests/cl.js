// Champions League mode: full games headless. node tests/cl.js $PWD/index.html [games]
const fs=require('fs');
const h=fs.readFileSync(process.argv[2],'utf8');
let js=[...h.matchAll(/<script>([\s\S]*?)<\/script>/g)].map(m=>m[1]).join('\n');
const el={parentElement:{clientWidth:400},style:{},getBoundingClientRect(){},addEventListener(){},classList:{add(){}},children:[]};
global.document={getElementById:()=>el,querySelector:()=>null};global.localStorage={getItem:()=>null,setItem(){}};
global.setInterval=()=>0;global.setTimeout=()=>0;global.clearTimeout=()=>{};
js+=`;module.exports={Store,DB,P,Sim,CL,PLAYER_DATA,isClub,Shootout};`;
const m={exports:{}};new Function('module','require',js)(m,require);
const {Store,DB,P,Sim,CL,PLAYER_DATA,isClub,Shootout}=m.exports;
const errs=[];const ok=(c,msg)=>{if(!c)errs.push(msg)};
const VALID=['GK','CB','RB','LB','CDM','CM','CAM','RW','LW','ST'];
const lg=DB.leagues.CL;ok(lg&&lg.clubIds.length===36,'36 CL clubs');
for(const c of PLAYER_DATA.leagues.CL.clubs){ok(c.squad.length<=25,c.id+' >25');for(const [n,pos,age,r] of c.squad)ok(pos.split('/').every(p=>VALID.includes(p))&&r>=50&&r<=95,n+' '+pos+' '+r);}
const allIds=Object.keys(DB.players);ok(new Set(allIds).size===allIds.length,'dup ids');
const D=Store.dispatch,S=Store.get;const playPens=s=>{let sh;while((sh=Shootout.current(s))){const k=Shootout.next(s,sh);if(sh.winner)D('PEN_DONE');else if(Shootout.isHuman(s,k.by)&&!sh.aim)D('PEN_AIM',{zone:'L'});else D('PEN_DIVE',{zone:'R'});}};const N=+process.argv[3]||24;
const cfgs=[[1,0],[1,1],[2,0],[3,2],[1,7],[8,0],[4,4]];
let games=0;const stat={wins:0,ko:0,winners:{}};
for(let g=0;g<N;g++){const [hn,bn]=cfgs[g%cfgs.length];
  D('RESET');D('CREATE_GAME',{humans:Array.from({length:hn},(_,i)=>'H'+i),leagueId:'CL',bots:bn,botStyle:'smart'});
  const s=S();D('START_DRAFT');let gd=0;
  while(s.phase==='draft'&&gd++<5000){if(s.draft.stage==='awaitSpin')D('SPIN_REEL',{});else if(s.draft.stage==='spinning')D('REEL_LANDED',{now:Date.now()});else D('AUTO_PICK');}
  ok(s.phase==='draftDone','draft '+s.phase);
  D('START_SEASON');const se=s.season;
  ok(Object.keys(se.table).length===36,'36 teams');ok(se.schedule.length===8,'8 matchdays');ok(!se.cup,'no FA cup');
  for(const id of Object.keys(se.table)){const gm=se.schedule.flat().filter(x=>x.includes(id));ok(gm.length===8,'8 games '+id);ok(gm.filter(x=>x[0]===id).length===4,'4 home');
    const pots=[0,0,0,0];gm.forEach(x=>pots[se.ko.pots[x[0]===id?x[1]:x[0]]]++);ok(pots.every(n=>n===2),'2 per pot');}
  se.schedule.forEach(d=>{const t=d.flat();ok(new Set(t).size===36,'one game per team per day');});
  let g2=0;
  while(s.phase!=='final'&&g2++<3000){
    playPens(s);if(s.phase==='season'){if(s.season.stage==='ready')D('START_CHUNK');else if(s.season.stage==='playing')D('SIM_WEEK');else D('CONTINUE');}
    else if(s.phase==='dilemmas'){if(!s.dilemma.current)D('DUEL_SEEN'),D('CUP_SEEN'),D('SHOW_DILEMMA',{now:0});else D('RESOLVE_DILEMMA',{key:s.dilemma.current.options[0].key});}
  }
  ok(s.phase==='final','final '+s.phase);
  const ko=s.season.ko;ok(ko.rounds.length===5,'5 KO rounds');ok(ko.winner,'winner');
  ok(ko.rounds.map(r=>r.ties.length).join()==='8,8,4,2,1','tie counts '+ko.rounds.map(r=>r.ties.length));
  ok(Object.values(s.season.table).every(t=>t.mp===8),'8 mp');
  ok(s.season.week===17,'17 weeks');
  // every tie played exactly its legs
  for(const r of ko.rounds)for(const t of r.ties){const n=s.season.results.filter(x=>r.weeks.includes(x.week)&&[x.home,x.away].includes(t.a)&&[x.home,x.away].includes(t.b)).length;ok(n===r.weeks.length,'legs '+r.name);}
  // R16 contains all top-8 seeds
  const T8=Object.entries(ko.seeds).filter(([,p])=>p<=8).map(([id])=>id);ok(T8.every(id=>ko.rounds[1].ties.some(t=>t.a===id)),'top8 in R16');
  if(!isClub(ko.winner))stat.wins++;stat.winners[isClub(ko.winner)?ko.winner:'MGR']=(stat.winners[isClub(ko.winner)?ko.winner:'MGR']||0)+1;
  games++;
}
console.log(JSON.stringify({games,stat,errors:[...new Set(errs)].slice(0,20),nerr:errs.length}));
// all humans out → CONTINUE jumps to the final result
{let done=0,tries=0;while(!done&&tries++<30){D('RESET');D('CREATE_GAME',{humans:['H0'],leagueId:'CL',bots:0,botStyle:'smart'});const s=S();D('START_DRAFT');let gd=0;
 while(s.phase==='draft'&&gd++<5000){if(s.draft.stage==='awaitSpin')D('SPIN_REEL',{});else if(s.draft.stage==='spinning')D('REEL_LANDED',{now:0});else D('AUTO_PICK');}
 D('START_SEASON');let g=0;while(s.phase!=='final'&&g++<3000){playPens(s);if(s.phase==='season'){if(s.season.stage==='ready')D('START_CHUNK');else if(s.season.stage==='playing')D('SIM_WEEK');else{const out=s.season.ko.out.m0,wk=s.season.week;D('CONTINUE');if(out&&wk<17){ok(s.phase==='final'&&s.season.week===17&&s.season.ko.winner,'skip to final');done=1;}}}
  else if(s.phase==='dilemmas'){if(!s.dilemma.current)D('DUEL_SEEN'),D('CUP_SEEN'),D('SHOW_DILEMMA',{now:0});else D('RESOLVE_DILEMMA',{key:s.dilemma.current.options[0].key});}}}
 console.log('skip tested',done);}
console.log(JSON.stringify({errors:[...new Set(errs)]}));
