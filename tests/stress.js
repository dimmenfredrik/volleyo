const fs=require('fs');
const h=fs.readFileSync(process.argv[2],'utf8');
let js=[...h.matchAll(/<script>([\s\S]*?)<\/script>/g)].map(m=>m[1]).join('\n');
const el={parentElement:{clientWidth:400},style:{},getBoundingClientRect(){},addEventListener(){},classList:{add(){}},children:[]};
global.document={getElementById:()=>el,querySelector:()=>null};global.localStorage={getItem:()=>null,setItem(){}};
global.setInterval=()=>0;global.setTimeout=()=>0;global.clearTimeout=()=>{};
js+=require('./autopens.js')+`;module.exports={Store,ACTIONS,DB,P,Draft,Sim,POS_GROUPS,FORMATIONS,inGroup,leagueClubIds,PLAYER_DATA};`;
const m={exports:{}};new Function('module','require',js)(m,require);
const {Store,DB,P,Draft,Sim,POS_GROUPS,inGroup,PLAYER_DATA}=m.exports;
const errs=[];const ok=(c,msg)=>{if(!c)errs.push(msg)};
// data checks
const VALID=['GK','CB','RB','LB','CDM','CM','CAM','RW','LW','ST'];const names=new Set();
for(const c of PLAYER_DATA.leagues.PL.clubs){ok(c.squad.length<=25,c.id+' >25');ok(c.squad.filter(x=>x[1].startsWith('GK')).length<=3,c.id+' gk');
 const ids=new Set();for(const [n,pos,age,r] of c.squad){ok(pos.split('/').every(p=>VALID.includes(p)),n+' pos '+pos);ok(r>=50&&r<=95&&age>=15&&age<=42,n+' r/age');
 ok(!names.has(n),'dup '+n);names.add(n);}}
ok(PLAYER_DATA.leagues.PL.clubs.length===20,'20 clubs');
const D=Store.dispatch, S=Store.get;
const cfgs=[[1,0],[1,1],[2,0],[3,2],[1,7],[8,0],[4,4]];
let games=0, reserveDup=0, respins=0, guards=0;
for(let rep=0;rep<12;rep++)for(const [hn,bn] of cfgs){
  D('RESET');D('CREATE_GAME',{humans:Array.from({length:hn},(_,i)=>'H'+i),leagueId:'PL',bots:bn,botStyle:rep%2?'random':'smart'});
  const s=S();ok(s.managers.length===Math.min(8,hn+bn),'mgr count');
  for(const mm of s.managers) if(!mm.isBot&&Math.random()<.5){const f=mm.formation;D('REROLL_FORMATION',{managerId:mm.id});ok(mm.formation!==f&&mm.formationRerolls===0,'freroll');D('REROLL_FORMATION',{managerId:mm.id});ok(mm.formationRerolls===0,'freroll twice')}
  const forms=s.managers.map(x=>x.formation);
  D('START_DRAFT');D('START_DRAFT');ok(s.draft.stage==='awaitSpin','draft start');
  let guard=0;
  while(s.phase==='draft'&&guard++<5000){
    const cur=Draft.current(s);
    if(s.draft.stage==='awaitSpin'){const g=cur.isBot?null:[null,'GK','DF','MD','ATTK'][Math.floor(Math.random()*5)];
      D('SPIN_REEL',{posGroup:g}); if(s.draft.stage==='awaitSpin'){ok(g&&!Draft.clubsWith(s,g).length,'spin refused wrongly');guards++;D('SPIN_REEL',{});}}
    else if(s.draft.stage==='spinning'){const t=s.draft.spinToken;D('REEL_LANDED',{now:Date.now()});if(s.draft.stage==='spinning'){respins++;ok(s.draft.spinToken===t+1,'respin token');}
      else if(s.draft.posGroup) ok(Draft.available(s,s.draft.clubId,s.draft.posGroup).length>0,'landed without group');}
    else if(s.draft.stage==='picking'){
      if(!cur.isBot&&cur.clubRerolls&&Math.random()<.1){const c=s.draft.clubId;D('REROLL_CLUB',{posGroup:'GK'});ok(s.draft.stage==='spinning'&&cur.clubRerolls===0&&s.draft.clubId!==c,'club reroll');continue;}
      if(!cur.isBot&&Math.random()<.5){const av=Draft.available(s,s.draft.clubId).filter(id=>Draft.canPick(s,cur,id));if(av.length){D('DRAFT_PLAYER',{playerId:av[Math.floor(Math.random()*av.length)]});continue;}}
      D('AUTO_PICK');}
  }
  ok(s.phase==='draftDone','draft done '+s.phase);
  ok(s.managers.every((x,i)=>x.formation===forms[i]),'formation changed after lock');
  ok(s.managers.every(x=>x.slots.every(sl=>sl.playerId)),'unfilled');
  const all=s.managers.flatMap(x=>x.slots.map(sl=>sl.playerId));ok(new Set(all).size===all.length,'dup drafted');
  D('START_SEASON');const sea=s.season;D('START_SEASON');ok(s.season===sea,'season regenerated');
  ok(Object.keys(s.season.table).length===20,'20 teams');
  let g2=0;
  while(s.phase!=='final'&&g2++<2000){
    if(s.phase==='season'){if(s.season.stage==='ready')D('START_CHUNK');else if(s.season.stage==='playing'){D('SIM_WEEK');
        for(const mm of s.managers){const lu=Sim.lineup(s,mm).map(x=>x.pid).filter(Boolean);if(new Set(lu).size!==lu.length)reserveDup++;}}
      else {D('CONTINUE');}}
    else if(s.phase==='dilemmas'){D('CONTINUE');if(!s.dilemma.current)D('DUEL_SEEN'),(Store.get().managers.forEach(m=>D('CUP_PLAN',{mid:m.id,plan:['rest','norm','all'][Math.floor(Math.random()*3)]})),D('CUP_KICKOFF'),D('CUP_SEEN')),D('SHOW_DILEMMA',{now:0});else D('RESOLVE_DILEMMA',{key:Math.random()<.5?s.dilemma.current.options[0].key:'bogus'});}
  }
  ok(s.phase==='final','final');ok(Object.values(s.season.table).every(t=>t.mp===38),'38 mp');
  ok(Object.values(s.season.reserves).every(id=>id===null||!s.draft.drafted[id]),'reserve drafted');
  games++;
}
// determinism of reserves: same state → same cover
console.log(JSON.stringify({games,respins,guards,reserveDup,errors:[...new Set(errs)].slice(0,20),nerr:errs.length}));
