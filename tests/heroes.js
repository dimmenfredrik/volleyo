// Cult Heroes: drawn 5-a-side shape, reel landing, drafting and season play. node tests/heroes.js index.html
const fs=require('fs');
let js=[...fs.readFileSync(process.argv[2],'utf8').matchAll(/<script>([\s\S]*?)<\/script>/g)].map(m=>m[1]).join('\n');
const el={parentElement:{clientWidth:400},style:{},getBoundingClientRect(){},addEventListener(){},classList:{add(){}},children:[]};
global.document={getElementById:()=>el,querySelector:()=>null};global.localStorage={getItem:()=>null,setItem(){}};
global.setInterval=()=>0;global.setTimeout=()=>0;global.clearTimeout=()=>{};
js=js.replace('heroChance: 0.05','heroChance: 0.5')+require('./autopens.js')+`;module.exports={Store,DB,P,Draft,primaryGroup,leagueClubIds};`;
const m={exports:{}};new Function('module','require',js)(m,require);
const {Store,DB,P,Draft,primaryGroup,leagueClubIds}=m.exports;const D=Store.dispatch,S=Store.get;
const errs=[];const ok=(c,msg)=>{if(!c)errs.push(msg)};let landed=0,picked=0;const seen=new Set();
for(let g=0;g<40;g++){
  D('RESET');D('CREATE_GAME',{humans:['A','B'],leagueId:'PL',bots:2,botStyle:'smart'});D('START_DRAFT');
  const s=S(),h=s.draft.heroes;ok(h.length===5&&new Set(h).size===5,'5 unique');h.forEach(id=>seen.add(id));
  for(const grp of ['GK','DF','MD','ATTK'])ok(h.some(id=>primaryGroup(P(id))===grp),'needs '+grp);
  ok(!leagueClubIds(s).includes('HRO'),'HRO in league');
  let guard=0;while(s.phase==='draft'&&guard++<5000){
    if(s.draft.stage==='awaitSpin')D('SPIN_REEL',{});
    else if(s.draft.stage==='spinning')D('REEL_LANDED',{now:Date.now()});
    else{if(s.draft.clubId==='HRO')landed++;D('AUTO_PICK');}}
  ok(s.phase==='draftDone','draft done');
  picked+=s.managers.flatMap(x=>x.slots.map(sl=>sl.playerId)).filter(id=>id&&P(id).hero).length;
  ok(Object.keys(s.draft.drafted).filter(id=>P(id).hero).every(id=>h.includes(id)),'only drawn heroes drafted');
}
ok(landed>0&&picked>0,'heroes never used');ok(seen.size>=15,'pool variety '+seen.size);
// one full season with heroes in a team
D('START_SEASON');let s=S(),g2=0;
while(s.phase!=='final'&&g2++<2000){
  if(s.phase==='season'){if(s.season.stage==='ready')D('START_CHUNK');else if(s.season.stage==='playing')D('SIM_WEEK');else D('CONTINUE');}
  else if(s.phase==='dilemmas'){D('CONTINUE');if(!s.dilemma.current)D('DUEL_SEEN'),(Store.get().managers.forEach(m=>D('CUP_PLAN',{mid:m.id,plan:['rest','norm','all'][Math.floor(Math.random()*3)]})),D('CUP_KICKOFF'),D('CUP_SEEN')),D('SHOW_DILEMMA',{now:0});else D('RESOLVE_DILEMMA',{key:s.dilemma.current.options[0].key});}}
ok(s.phase==='final','season final');ok(Object.values(s.season.table).every(t=>t.mp===38),'38 mp');
console.log(JSON.stringify({landed,picked,variety:seen.size,errors:errs.slice(0,5),nerr:errs.length}));
