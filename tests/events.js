const fs=require('fs');
const h=fs.readFileSync(process.argv[2],'utf8');
let js=[...h.matchAll(/<script>([\s\S]*?)<\/script>/g)].map(m=>m[1]).join('\n');
const el={parentElement:{clientWidth:400},style:{},getBoundingClientRect(){},addEventListener(){},classList:{add(){}},children:[]};
global.document={getElementById:()=>el,querySelector:()=>null};global.localStorage={getItem:()=>null,setItem(){}};
global.setInterval=()=>0;global.setTimeout=()=>0;global.clearTimeout=()=>{};
js+=require('./autopens.js')+`;module.exports={Store,DILEMMAS,Sim};`;
const m={exports:{}};new Function('module','require',js)(m,require);
const {Store,DILEMMAS,Sim}=m.exports;const D=Store.dispatch,s=Store.get();
const kindCount={},idCount={};let repeats=0,seasons=0,events=0,sameKindInRow=0,badText=0,quickTimer=0,choiceTimer=0,optCount={};
for(let t=0;t<150;t++){
  D('RESET');D('CREATE_GAME',{humans:['A','B'],leagueId:'PL',bots:2,botStyle:'smart'});D('START_DRAFT');
  let g=0;while(s.phase==='draft'&&g++<3000){if(s.draft.stage==='awaitSpin')D('SPIN_REEL',{});else if(s.draft.stage==='spinning')D('REEL_LANDED',{now:0});else D('AUTO_PICK');}
  D('START_SEASON');
  let g2=0;while(s.phase!=='final'&&g2++<300){
    if(s.phase==='season'){if(s.season.stage==='ready')D('START_CHUNK');else if(s.season.stage==='playing')D('FINISH_CHUNK');else D('CONTINUE');}
    else if(s.phase==='dilemmas'){if(!s.dilemma.current)D('DUEL_SEEN'),(Store.get().managers.forEach(m=>D('CUP_PLAN',{mid:m.id,plan:['rest','norm','all'][Math.floor(Math.random()*3)]})),D('CUP_KICKOFF'),D('CUP_SEEN')),D('SHOW_DILEMMA',{now:0});else{const d=s.dilemma.current;
      if(['gave','uflaks'].includes(d.kind)){quickTimer+=s.dilemma.timerEndsAt===7000;}else choiceTimer+=s.dilemma.timerEndsAt===26000;
      if(!d.options.every(o=>o.fx))console.log('missing fx',d.id);
      if(s.dilemma.next)console.log('next not cleared');
      const o=t%3===0?d.safe:d.options[Math.floor(Math.random()*d.options.length)].key;D('RESOLVE_DILEMMA',{key:o});}}
  }
  const errs=Object.values(s.season.table).some(x=>x.mp!==38);if(errs)console.log('mp error');
  for(const mm of s.managers){const u=mm.usedDilemmas;events+=u.length;const nr=u.filter(x=>x!=='relic');if(new Set(nr).size!==nr.length)repeats++;
    u.forEach((id,i)=>{const k=DILEMMAS[id].kind;kindCount[k]=(kindCount[k]||0)+1;idCount[id]=(idCount[id]||0)+1;if(i&&DILEMMAS[u[i-1]].kind===k)sameKindInRow++;});}
  for(const e of s.season.log.filter(e=>e.type==='dilemma'))if(!e.text||/undefined|NaN|null/.test(e.text))badText++;
  if(Object.values(s.season.lostWeeks).some(w=>w<0))console.log('negative lostWeeks');
  seasons++;
}
console.log({seasons,events,perMgrSeason:events/seasons/4,repeats,sameKindInRow,badText,quickTimer,choiceTimer,kindCount,idCount});
