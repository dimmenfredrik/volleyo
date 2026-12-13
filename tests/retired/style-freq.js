const fs=require('fs');const h=fs.readFileSync(process.argv[2],'utf8');
let js=[...h.matchAll(/<script>([\s\S]*?)<\/script>/g)].map(m=>m[1]).join('\n');
const el={parentElement:{clientWidth:400},style:{},getBoundingClientRect(){},addEventListener(){},classList:{add(){}},children:[]};
global.document={getElementById:()=>el,querySelector:()=>null};global.localStorage={getItem:()=>null,setItem(){}};
global.setInterval=()=>0;global.setTimeout=()=>0;global.clearTimeout=()=>{};
js+=`;module.exports={Store,Sim,styleCounts,xiPids};`;const m={exports:{}};new Function('module','require',js)(m,require);
const {Store,Sim,styleCounts,xiPids}=m.exports;const D=Store.dispatch,s=Store.get();
const agg={};let n=0;const add=(k)=>agg[k]=(agg[k]||0)+1;
for(let g=0;g<30;g++){D('RESET');D('CREATE_GAME',{humans:['A','B'],leagueId:'PL',bots:2,botStyle:'smart'});D('START_DRAFT');
 let k=0;while(s.phase==='draft'&&k++<5000){if(s.draft.stage==='awaitSpin')D('SPIN_REEL');else if(s.draft.stage==='spinning')D('REEL_LANDED',{now:0});else D('AUTO_PICK');}
 D('START_SEASON');
 for(const mg of s.managers){const sc=styleCounts(mg.slots.map(x=>x.playerId));n++;for(const [st,l] of Object.entries(sc.lv))if(l)add(st+l);if(sc.mentor)add('mentor');sc.mates.forEach(x=>add('mates'+x.bonus));}}
console.log(n,Object.fromEntries(Object.entries(agg).map(([k,v])=>[k,(v/n*100).toFixed(0)+'%'])));
