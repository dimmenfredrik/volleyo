const fs=require('fs');const h=fs.readFileSync(process.argv[2],'utf8');
let js=[...h.matchAll(/<script>([\s\S]*?)<\/script>/g)].map(m=>m[1]).join('\n');
const el={parentElement:{clientWidth:400},style:{},getBoundingClientRect(){},addEventListener(){},classList:{add(){}},children:[]};
global.document={getElementById:()=>el,querySelector:()=>null};global.localStorage={getItem:()=>null,setItem(){}};
global.setInterval=()=>0;global.setTimeout=()=>0;global.clearTimeout=()=>{};
js+=require('./autopens.js')+`;module.exports={Store,Sim,Bench,P,RELICS,fitsSlot,CONFIG};`;const M={exports:{}};new Function('module','require',js)(M,require);
const {Store,Sim,Bench,P,RELICS,CONFIG}=M.exports;const D=Store.dispatch,s=Store.get();
const errs=[];const ok=(c,m)=>{if(!c)errs.push(m)};
const relicLogs={},relicCount={};let swaps=0,/* bench-cover player-weeks */botSwaps=0,maxRel=0,benchDup=0,benchBad=0,respins=0,undo=0,lineupDup=0;
for(let t=0;t<120;t++){
  D('RESET');D('CREATE_GAME',{humans:['A','B'],leagueId:'PL',bots:2,botStyle:t%2?'random':'smart'});D('START_DRAFT');
  let g=0;while(s.phase==='draft'&&g++<3000){if(s.draft.stage==='awaitSpin')D('SPIN_REEL',{});else if(s.draft.stage==='spinning')D('REEL_LANDED',{now:0});else D('AUTO_PICK');}
  D('START_SEASON');
  const all=Bench.allPids(s);ok(all.length===12&&new Set(all).size===12,'bench size/dup');
  ok(all.every(id=>!s.draft.drafted[id]),'bench drafted');
  s.managers.forEach(m=>s.season.bench[m.id].pids.forEach((id,i)=>ok(['CB','MD','ATTK'][i]===({CB:'CB',RB:'DF',LB:'DF',CDM:'MD',CM:'MD',CAM:'MD',RW:'ATTK',LW:'ATTK',ST:'ATTK'})[P(id).positions[0]],'bench group')));
  let g2=0;
  while(s.phase!=='final'&&g2++<300){
    if(s.phase==='season'){
      if(s.season.stage==='ready'){
        for(const m of s.managers.filter(x=>!x.isBot)){const b=s.season.bench[m.id];
          if(m.relics.includes('scope')&&!b.respun&&Math.random()<.5){D('BENCH_RESPIN',{managerId:m.id});respins+=b.respun?1:0;}
        }
        const ab=Bench.allPids(s);if(new Set(ab).size!==ab.length)benchDup++;
        D('START_CHUNK');
      } else if(s.season.stage==='playing'){D('SIM_WEEK');
        for(const m of s.managers){const lu=Sim.lineup(s,m);const ids=lu.map(x=>x.pid).filter(Boolean);if(new Set(ids).size!==ids.length)lineupDup++;
          const b=s.season.bench[m.id];lu.filter(x=>x.fromBench).forEach(x=>{swaps++;if(!b.pids.includes(x.pid))benchBad++;if(m.isBot)botSwaps++;});
          const cov=Object.values(s.season.reserves).filter(r=>r&&b.pids.includes(r));if(new Set(cov).size!==cov.length)benchDup++;}}else D('CONTINUE');}
    else if(s.phase==='dilemmas'){if(!s.dilemma.current)D('DUEL_SEEN'),(Store.get().managers.forEach(m=>D('CUP_PLAN',{mid:m.id,plan:['rest','norm','all'][Math.floor(Math.random()*3)]})),D('CUP_KICKOFF'),D('CUP_SEEN')),D('SHOW_DILEMMA',{now:0});else{const d=s.dilemma.current;D('RESOLVE_DILEMMA',{key:t%3?d.options[Math.floor(Math.random()*d.options.length)].key:'timeout'});}}
  }
  ok(Object.values(s.season.table).every(x=>x.mp===38),'38');
  for(const m of s.managers){maxRel=Math.max(maxRel,m.relics.length);ok(new Set(m.relics).size===m.relics.length,'dup relic');m.relics.forEach(r=>relicCount[r]=(relicCount[r]||0)+1);
  }
  for(const e of s.season.log){if(e.type==='relic'){const k=e.text.split(' ')[1];relicLogs[k]=(relicLogs[k]||0)+1;}if(/undefined|NaN|null/.test(e.text))errs.push('bad text '+e.text);}
}
console.log(JSON.stringify({swaps,undo,botSwaps,respins,maxRel,benchDup,benchBad,lineupDup,relicCount,relicLogs,errors:[...new Set(errs)].slice(0,10)}));
