const fs=require('fs');
const h=fs.readFileSync(process.argv[2],'utf8'); const N=+process.argv[3]||30; const sizes=(process.argv[4]||'1,2,4,6,8').split(',').map(Number);
const js=[...h.matchAll(/<script>([\s\S]*?)<\/script>/g)].map(m=>m[1]).join('\n');
const el={parentElement:{clientWidth:400},style:{},getBoundingClientRect(){},addEventListener(){}};
global.document={getElementById:()=>el,querySelector:()=>null};global.localStorage={getItem:()=>null,setItem(){}};
global.setInterval=()=>0;global.setTimeout=()=>0;global.clearTimeout=()=>{};
const TOP6=['ARS','MCI','LIV','CHE','MUN','TOT','NEW','AVL'];
for(const H of sizes){
 const mgr=[],best=[],bestRank=[],top6=[],champMgr=[],champPts=[],top4mgr=[];
 for(let k=0;k<N;k++){
  const {Store,Sim}=new Function(js+';return {Store,Sim};')();
  const d=Store.dispatch; d('CREATE_GAME',{humans:Array.from({length:H},(_,i)=>'H'+i),leagueId:'PL',bots:0}); d('START_DRAFT');
  while(Store.get().phase==='draft'){const s=Store.get(); if(s.draft.stage==='awaitSpin')d('SPIN_REEL');else if(s.draft.stage==='spinning')d('REEL_LANDED',{now:0});else d('AUTO_PICK');}
  d('START_SEASON');
  while(Store.get().phase!=='final'){const s=Store.get(); if(s.phase==='season'){ if(s.season.stage==='ready')d('START_CHUNK');else if(s.season.stage==='playing')d('FINISH_CHUNK');else d('CONTINUE');} else { if(!s.dilemma.current)(Store.get().managers.forEach(m=>d('CUP_PLAN',{mid:m.id,plan:['rest','norm','all'][Math.floor(Math.random()*3)]})),d('CUP_KICKOFF'),d('CUP_SEEN')),d('SHOW_DILEMMA',{now:0}); else d('RESOLVE_DILEMMA',{key:'x'});}}
  const t=Sim.sortedTable(Store.get());
  const ms=t.map((r,i)=>({...r,rank:i+1})).filter(r=>!r.id.startsWith('c:'));
  ms.forEach(r=>mgr.push(r.pts)); best.push(ms[0].pts); bestRank.push(ms[0].rank);
  top4mgr.push(ms.filter(r=>r.rank<=4).length);
  champMgr.push(t[0].id.startsWith('c:')?0:1); champPts.push(t[0].pts);
  const sixth=t.filter(r=>r.id.startsWith('c:')).slice(0,6); top6.push(sixth.reduce((a,r)=>a+r.pts,0)/6);
 }
 const avg=a=>(a.reduce((x,y)=>x+y,0)/a.length);
 console.log(`H=${H}: mgr avg ${avg(mgr).toFixed(1)} | best mgr ${avg(best).toFixed(1)} pts, rank ${avg(bestRank).toFixed(1)} | mgr titles ${(100*avg(champMgr)).toFixed(0)}% | mgrs in top4 ${avg(top4mgr).toFixed(2)} | top6 clubs avg ${avg(top6).toFixed(1)} | champ ${avg(champPts).toFixed(0)}`);
}
