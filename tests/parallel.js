// Online rooms: every human resolves their "?" card at the same time (Fredrik, 14 Dec). Checks: seasons finish,
// no two open cards offer the same free player, no player ends up twice in XIs, everyone gets a card each pause.
const fs=require('fs');
const h=fs.readFileSync(process.argv[2],'utf8'); const N=+process.argv[3]||30;
const js=[...h.matchAll(/<script>([\s\S]*?)<\/script>/g)].map(m=>m[1]).join('\n');
const el={parentElement:{clientWidth:400},style:{},getBoundingClientRect(){},addEventListener(){}};
global.document={getElementById:()=>el,querySelector:()=>null};global.localStorage={getItem:()=>null,setItem(){}};
global.setInterval=()=>0;global.setTimeout=()=>0;global.clearTimeout=()=>{};
const out={seasons:0,rps:0,rpsTies:0,pauses:0,cards:0,overlap:0,dupPlayer:0,badDrafted:0,missing:0,errors:[]};
const ids=(v,P,acc)=>{ if(v&&typeof v==='object') Object.values(v).forEach(x=>ids(x,P,acc)); else if((typeof v==='string'||typeof v==='number')&&P(v)) acc.add(v); return acc; };
for(let k=0;k<N;k++){ try{
 const {Store,P}=new Function(js+require('./autopens.js')+';return {Store,P};')();
 const d=Store.dispatch; const H=2+k%3, B=k%2;
 d('CREATE_GAME',{humans:Array.from({length:H},(_,i)=>'H'+i),leagueId:'PL',bots:B,online:true}); d('START_DRAFT');
 while(Store.get().phase==='draft'){const s=Store.get(); if(s.draft.stage==='awaitSpin')d('SPIN_REEL');else if(s.draft.stage==='spinning')d('REEL_LANDED',{now:0});else d('AUTO_PICK');}
 d('START_SEASON'); let guard=0, lastChunk=-1;
 while(Store.get().phase!=='final'&&guard++<5000){const s=Store.get();
  if(s.phase==='season'){ if(s.season.stage==='ready')d('START_CHUNK');else if(s.season.stage==='playing')d('FINISH_CHUNK');else d('CONTINUE');}
  else if(s.dilemma.cupNight||s.dilemma.duelNight){ s.managers.forEach(m=>d('CUP_PLAN',{mid:m.id,plan:'norm'})); d('CUP_KICKOFF'); d('CUP_SEEN'); d('DUEL_SEEN'); }
  else if(s.dilemma.rps){ const r=s.dilemma.rps; if(r.result){ out.rps++; d('RPS_DONE'); } else { const mv=['rock','paper','scissors']; const before=r.round; d('RPS_MOVE',{mid:r.a,move:mv[Math.floor(Math.random()*3)]}); d('RPS_MOVE',{mid:r.b,move:mv[Math.floor(Math.random()*3)]}); if(Store.get().dilemma.rps&&Store.get().dilemma.rps.round>before) out.rpsTies++; } }
  else if(s.dilemma.cards){
    if(s.season.chunkIdx!==lastChunk){ lastChunk=s.season.chunkIdx; out.pauses++;
      const open=Object.values(s.dilemma.cards); if(open.length!==s.managers.filter(m=>!m.isBot).length) out.missing++;
      const seen=new Map(); open.filter(c=>!['icon','winter','loan'].includes(c.id)).forEach(c=>ids({ctx:c.ctx,swap:c.swap,options:c.options},P,new Set()).forEach(id=>{ if(!s.draft.drafted[id]){ if(seen.has(id)&&seen.get(id)!==c.managerId) out.overlap++; seen.set(id,c.managerId);} })); }
    const mids=Object.keys(s.dilemma.cards).filter(id=>!s.dilemma.chosen[id]); mids.forEach(mid=>d('PULL_SLOT',{mid}));
    const mid=mids[Math.floor(Math.random()*mids.length)], c=s.dilemma.cards[mid]; out.cards++;
    if(c.kind==='vinter') d('RESOLVE_DILEMMA',{key:'done',picks:[0,1,2],mid}); else { const o=c.id==='icon'?c.options[0]:c.options[Math.floor(Math.random()*c.options.length)]; d('RESOLVE_DILEMMA',{key:o.key,picks:[0],mid}); }
  } else { d('SHOW_DILEMMA',{now:0}); const t=Store.get(); if(t.dilemma.current){ const c=t.dilemma.current; d('RESOLVE_DILEMMA',{key:c.safe}); } else if(!t.dilemma.cards&&t.phase==='dilemmas') { out.errors.push('stuck'); break; } }
  const t=Store.get(), seen=new Set();
  for(const m of t.managers) for(const sl of m.slots){ if(seen.has(sl.playerId)) out.dupPlayer++; seen.add(sl.playerId); if(t.draft.drafted[sl.playerId]!==m.id) out.badDrafted++; }
 }
 if(Store.get().phase==='final') out.seasons++; else out.errors.push('no final '+Store.get().phase);
}catch(e){out.errors.push(e.stack.split('\n').slice(0,3).join(' | '));}}
console.log(JSON.stringify(out));
