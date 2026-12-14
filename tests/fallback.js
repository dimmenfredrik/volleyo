const fs=require('fs');
const h=fs.readFileSync(process.argv[2],'utf8');
let js=[...h.matchAll(/<script>([\s\S]*?)<\/script>/g)].map(m=>m[1]).join('\n');
const el={parentElement:{clientWidth:400},style:{},getBoundingClientRect(){},addEventListener(){},classList:{add(){}},children:[]};
global.document={getElementById:()=>el,querySelector:()=>null};global.localStorage={getItem:()=>null,setItem(){}};
global.setInterval=()=>0;global.setTimeout=()=>0;global.clearTimeout=()=>{};
js+=require('./autopens.js')+`;module.exports={Store,DB,P,Draft,Sim,inGroup};`;
const m={exports:{}};new Function('module','require',js)(m,require);
const {Store,DB,P,Draft,inGroup}=m.exports;const D=Store.dispatch,s=Store.get();
let respins=0,bad=0;
for(let t=0;t<200;t++){
D('RESET');D('CREATE_GAME',{humans:['A'],leagueId:'PL',bots:0});D('START_DRAFT');
// mark all GKs drafted except at 2 clubs
const keep=Object.keys(DB.clubs).slice(0,2);
for(const id in DB.players){const p=P(id);if(inGroup(p,'GK')&&!keep.includes(p.club))s.draft.drafted[id]='m0';}
D('SPIN_REEL',{posGroup:'GK'});
let n=0;while(s.draft.stage==='spinning'&&n++<50){const c=s.draft.clubId;D('REEL_LANDED',{now:0});if(s.draft.stage==='spinning'){respins++;if(!s.draft.notice)bad++;}}
if(!keep.includes(s.draft.clubId)||s.draft.stage!=='picking')bad++;
}
// exhausted guard
D('RESET');D('CREATE_GAME',{humans:['A'],leagueId:'PL',bots:0});D('START_DRAFT');
for(const id in DB.players)if(inGroup(P(id),'GK'))s.draft.drafted[id]='m0';
D('SPIN_REEL',{posGroup:'GK'});const g1=s.draft.stage==='awaitSpin'&&/no goalkeepers left/.test(s.draft.notice);
D('SPIN_REEL',{});const g2=s.draft.stage==='spinning'&&!s.draft.notice;
// club reroll with exhausted filter falls back to ALL
D('REEL_LANDED',{now:0});const c=s.draft.clubId;D('REROLL_CLUB',{posGroup:'GK'});const g3=s.draft.posGroup===null&&s.draft.clubId!==c&&s.managers[0].clubRerolls===0;
D('REEL_LANDED',{now:0});D('REROLL_CLUB',{});const g4=s.draft.stage==='picking';
console.log({respins,bad,exhaustedGuard:g1,spinAllAfter:g2,rerollFallback:g3,secondRerollBlocked:g4});
