const fs=require('fs');const h=fs.readFileSync(process.argv[2],'utf8');
let js=[...h.matchAll(/<script>([\s\S]*?)<\/script>/g)].map(m=>m[1]).join('\n');
const el={parentElement:{clientWidth:400},style:{},getBoundingClientRect(){},addEventListener(){},classList:{add(){}},children:[]};
global.document={getElementById:()=>el,querySelector:()=>null};global.localStorage={getItem:()=>null,setItem(){}};
global.setInterval=()=>0;global.setTimeout=()=>0;global.clearTimeout=()=>{};
js+=require('./autopens.js')+`;module.exports={Store,Draft,leagueClubIds};`;const m={exports:{}};new Function('module','require',js)(m,require);
const {Store,Draft,leagueClubIds}=m.exports;const D=Store.dispatch,s=Store.get();let bad=0,land=0,stuck=0,pos=0;
for(let g=0;g<60;g++){D('RESET');D('CREATE_GAME',{humans:['A','B','C'],leagueId:'PL',bots:5,botStyle:'random'});D('START_DRAFT');let k=0;
 while(s.phase==='draft'&&k++<5000){if(s.draft.stage==='awaitSpin'){const grp=Math.random()<.3?['GK','DF','MD','ATTK'][g%4]:null;D('SPIN_REEL',{posGroup:grp});if(s.draft.stage==='awaitSpin')D('SPIN_REEL');}
  else if(s.draft.stage==='spinning')D('REEL_LANDED',{now:0});
  else{land++;const m=Draft.current(s);if(!Draft.fittingAvailable(s,m,s.draft.clubId).length){const other=leagueClubIds(s).concat('HRO').some(c=>Draft.fittingAvailable(s,m,c).length);if(other)bad++;else stuck++;}
   if(Math.random()<.1&&!m.isBot&&m.clubRerolls>0)D('REROLL_CLUB');else D('AUTO_PICK');}}}
console.log({landings:land,noFitWhileOthersFit:bad,nobodyFits:stuck});
