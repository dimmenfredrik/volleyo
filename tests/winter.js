const fs=require('fs');
const h=fs.readFileSync(process.argv[2],'utf8'); const N=+process.argv[3]||40;
const js=[...h.matchAll(/<script>([\s\S]*?)<\/script>/g)].map(m=>m[1]).join('\n');
const el={parentElement:{clientWidth:400},style:{},getBoundingClientRect(){},addEventListener(){}};
global.document={getElementById:()=>el,querySelector:()=>null};global.localStorage={getItem:()=>null,setItem(){}};
global.setInterval=()=>0;global.setTimeout=()=>0;global.clearTimeout=()=>{};
const out={seasons:0,windows:0,signed:0,botSigned:0,dupPlayer:0,badDrafted:0,benchClash:0,reserveClash:0,offerBad:0,errors:[]};
for(let k=0;k<N;k++){ try{
 const {Store,Sim,P,fitsSlot,Bench}=new Function(js+require('./autopens.js')+';return {Store,Sim,P,fitsSlot,Bench};')();
 const d=Store.dispatch; const H=1+k%4, B=k%3;
 d('CREATE_GAME',{humans:Array.from({length:H},(_,i)=>'H'+i),leagueId:'PL',bots:B}); d('START_DRAFT');
 while(Store.get().phase==='draft'){const s=Store.get(); if(s.draft.stage==='awaitSpin')d('SPIN_REEL');else if(s.draft.stage==='spinning')d('REEL_LANDED',{now:0});else d('AUTO_PICK');}
 d('START_SEASON');
 while(Store.get().phase!=='final'){const s=Store.get();
  if(s.phase==='season'){ if(s.season.stage==='ready')d('START_CHUNK');else if(s.season.stage==='playing')d('FINISH_CHUNK');else d('CONTINUE');}
  else { if(!s.dilemma.current)(Store.get().managers.forEach(m=>d('CUP_PLAN',{mid:m.id,plan:['rest','norm','all'][Math.floor(Math.random()*3)]})),d('CUP_KICKOFF'),d('CUP_SEEN')),d('SHOW_DILEMMA',{now:0}); else { const c=s.dilemma.current;
    if(c.kind==='vinter'){ out.windows++;
      c.ctx.offers.forEach(o=>{ if(s.draft.drafted[o.in]||!fitsSlot(P(o.in),o.type)||Bench.allPids(s).includes(o.in)) out.offerBad++; });
      if(new Set(c.ctx.offers.map(o=>o.slotIdx)).size!==c.ctx.offers.length) out.offerBad++;
      const picks=[0,2,2,7].filter((x,i)=>k%2||i<1); d('RESOLVE_DILEMMA',{key:'done',picks});
    } else d('RESOLVE_DILEMMA',{key:'x'}); } }
  // invariants every step
  const t=Store.get(); const seen=new Set();
  for(const m of t.managers) for(const sl of m.slots){ if(seen.has(sl.playerId)) out.dupPlayer++; seen.add(sl.playerId); if(t.draft.drafted[sl.playerId]!==m.id) out.badDrafted++; }
  if(t.season){ const bp=new Set(Bench.allPids(t)); seen.forEach(p=>{ if(bp.has(p)) out.benchClash++; });
    Object.values(t.season.reserves).forEach(r=>{ if(r&&seen.has(r)) out.reserveClash++; }); }
 }
 const s=Store.get(); out.seasons++; (s.season.transfers||[]).forEach(tr=>{ out.signed++; if(s.managers.find(m=>m.id===tr.mid).isBot) out.botSigned++; });
 if(k===1) console.log(s.season.log.filter(e=>e.text.startsWith('Winter')).map(e=>e.text).join('\n'));
}catch(e){out.errors.push(e.stack.split('\n').slice(0,3).join(' | '));}}
console.log(JSON.stringify(out));
