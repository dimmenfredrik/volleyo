// Armbands: injury rate per player-week for captain / star / others, SET_BAND rules, winter hand-over.
const fs=require('fs');
const h=fs.readFileSync(process.argv[2],'utf8'); const N=+process.argv[3]||60;
const js=[...h.matchAll(/<script>([\s\S]*?)<\/script>/g)].map(m=>m[1]).join('\n');
const el={parentElement:{clientWidth:400},style:{},getBoundingClientRect(){},addEventListener(){}};
global.document={getElementById:()=>el,querySelector:()=>null};global.localStorage={getItem:()=>null,setItem(){}};
global.setInterval=()=>0;global.setTimeout=()=>0;global.clearTimeout=()=>{};
const st={cap:[0,0],star:[0,0],other:[0,0]}, out={swapOk:0,swapBad:0,botBlocked:0,bandLost:0,errors:[]};
for(let k=0;k<N;k++){ try{
 const {Store}=new Function(js+require('./autopens.js')+';return {Store};')();
 const d=Store.dispatch;
 d('CREATE_GAME',{humans:['A','B'],leagueId:'PL',bots:2}); d('START_DRAFT');
 while(Store.get().phase==='draft'){const s=Store.get(); if(s.draft.stage==='awaitSpin')d('SPIN_REEL');else if(s.draft.stage==='spinning')d('REEL_LANDED',{now:0});else d('AUTO_PICK');}
 d('START_SEASON');
 { const s=Store.get(), m=s.managers.find(x=>!x.isBot), b=s.season.bands[m.id], oldC=b.captain, oldS=b.star;
   d('SET_BAND',{managerId:m.id,band:'captain',pid:oldS}); const b2=Store.get().season.bands[m.id];
   if(b2.captain===oldS&&b2.star===oldC) out.swapOk++; else out.swapBad++;
   const bot=s.managers.find(x=>x.isBot), bb=JSON.stringify(s.season.bands[bot.id]); d('SET_BAND',{managerId:bot.id,band:'star',pid:bot.slots[0].playerId});
   if(JSON.stringify(Store.get().season.bands[bot.id])===bb) out.botBlocked++; }
 let prevInj={};
 while(Store.get().phase!=='final'){const s=Store.get();
  if(s.phase==='season'){ if(s.season.stage==='ready')d('START_CHUNK');else if(s.season.stage==='playing'){
      // count player-weeks and new injuries week by week
      const before=Store.get(); const fitBefore={}; for(const m of before.managers) for(const sl of m.slots) fitBefore[sl.playerId]=before.season.fitness[sl.playerId]?.status||'fit';
      d('SIM_WEEK'); const t=Store.get();
      for(const m of t.managers){ const b=t.season.bands[m.id]; for(const sl of m.slots){ const pid=sl.playerId; if(fitBefore[pid]!=='fit') continue;
        const g=pid===b.captain?'cap':pid===b.star?'star':'other'; st[g][0]++; if(t.season.fitness[pid]?.status==='injured') st[g][1]++; } }
    } else d('CONTINUE');}
  else { if(!s.dilemma.current)(Store.get().managers.forEach(m=>d('CUP_PLAN',{mid:m.id,plan:['rest','norm','all'][Math.floor(Math.random()*3)]})),d('CUP_KICKOFF'),d('CUP_SEEN')),d('SHOW_DILEMMA',{now:0}); else { const c=s.dilemma.current; d('RESOLVE_DILEMMA',c.kind==='vinter'?{key:'done',picks:[0,1,2]}:{key:c.safe}); } }
  const t=Store.get(); if(t.season) for(const m of t.managers){ const b=t.season.bands[m.id]; if(b&&(!m.slots.some(sl=>sl.playerId===b.captain)||!m.slots.some(sl=>sl.playerId===b.star))) out.bandLost++; }
 }
}catch(e){out.errors.push(e.stack.split('\n').slice(0,3).join(' | '));}}
const rate=g=>(100*st[g][1]/st[g][0]).toFixed(2)+'% of '+st[g][0];
console.log(JSON.stringify({captain:rate('cap'),star:rate('star'),other:rate('other'),...out}));
