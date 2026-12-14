// Duels + Icon card + rarity tiers. node tests/duel-icon.js index.html [seasons]
const fs=require('fs');
const h=fs.readFileSync(process.argv[2],'utf8');
let js=[...h.matchAll(/<script>([\s\S]*?)<\/script>/g)].map(m=>m[1]).join('\n');
const el={parentElement:{clientWidth:400},style:{},getBoundingClientRect(){},addEventListener(){},classList:{add(){}},children:[]};
global.document={getElementById:()=>el,querySelector:()=>null};global.localStorage={getItem:()=>null,setItem(){}};
global.setInterval=()=>0;global.setTimeout=()=>0;global.clearTimeout=()=>{};
js+=require('./autopens.js')+`;module.exports={Store,Sim,CONFIG,P,DB};`;
const m={exports:{}};new Function('module','require',js)(m,require);
const {Store,Sim,CONFIG,P,DB}=m.exports;
const D=Store.dispatch,S=Store.get,errs=[],ok=(c,msg)=>{if(!c)errs.push(msg)};
const N=+process.argv[3]||40;
const st={duelCards:0,replies:0,started:0,won:0,drawn:0,prizeOk:0,iconCards:0,iconSigned:0,tiers:{},declined:0};
for(let g=0;g<N;g++){
  D('RESET');D('CREATE_GAME',{humans:['A','B'],leagueId:'PL',bots:g%2?2:5,botStyle:'smart'});
  const s=S();D('START_DRAFT');
  let guard=0;while(s.phase==='draft'&&guard++<5000){if(s.draft.stage==='awaitSpin')D('SPIN_REEL',{});else if(s.draft.stage==='spinning')D('REEL_LANDED',{now:0});else D('AUTO_PICK');}
  D('START_SEASON');
  let g2=0, prevWinners=[];
  while(s.phase!=='final'&&g2++<3000){
    if(s.phase==='season'){
      if(s.season.stage==='ready')D('START_CHUNK');
      else if(s.season.stage==='playing')D('SIM_WEEK');
      else {
        const [a,b]=Sim.chunkBounds(s)[s.season.chunkIdx];
        // duels this block: every one must be a real fixture between two managers inside the block
        for(const d of s.season.duels.filter(x=>x.week>=a&&x.week<b)){
          ok(s.season.schedule[d.week].some(([h2,a2])=>h2===d.a&&a2===d.b),'duel not a fixture');
          ok(!d.a.startsWith('c:')&&!d.b.startsWith('c:'),'duel with club');
          ok(d.winner!==undefined,'duel unsettled');
          if(d.winner)st.won++;else st.drawn++;
        }
        prevWinners=s.season.duels.filter(x=>x.week>=a&&x.week<b&&x.winner).map(x=>x.winner);
        const pairs=s.season.chunkIdx+1<5?null:[];
        D('CONTINUE');
        if(s.phase!=='final'){ for(const w of prevWinners){ok(s.season.log.some(e=>e.type==='duel'&&e.mids[0]===w&&e.text.startsWith('Duel prize for')),'prize missing');st.prizeOk++;} }
        // no duels offered for the last block
        if(pairs) ok(!(s.dilemma.duelQ||[]).length,'duel before last block');
      }
    } else if(s.phase==='dilemmas'){
      if(!s.dilemma.current){D('DUEL_SEEN'),(Store.get().managers.forEach(m=>D('CUP_PLAN',{mid:m.id,plan:['rest','norm','all'][Math.floor(Math.random()*3)]})),D('CUP_KICKOFF'),D('CUP_SEEN')),D('SHOW_DILEMMA',{now:0});continue;}
      const d=s.dilemma.current;
      if(d.tier)st.tiers[d.tier]=(st.tiers[d.tier]||0)+1;
      let key=d.options[Math.floor(Math.random()*d.options.length)].key;
      if(d.kind==='duell'){ if(d.ctx.step==='offer'){st.duelCards++;key=Math.random()<.8?'challenge':'pass';} else {st.replies++;key=Math.random()<.7?'accept':'decline';if(key==='decline')st.declined++;} }
      if(d.kind==='ikon'){
        st.iconCards++;key='0';const o=d.ctx.offers[0],mid=d.managerId;
        ok(s.season.bench[mid].pids.length>0,'icon without bench');
        D('RESOLVE_DILEMMA',{key});
        const mm=s.managers.find(x=>x.id===mid);
        ok(mm.slots[o.slotIdx].playerId===o.in,'icon not in XI');ok(s.draft.drafted[o.in]===mid,'icon not owned');ok(!s.draft.drafted[o.out],'out still owned');
        ok(s.season.bench[mid].pids.length===0,'bench not cleared');
        st.iconSigned++;continue;
      }
      D('RESOLVE_DILEMMA',{key});
    }
  }
  ok(s.phase==='final','final');ok(Object.values(s.season.table).every(t=>t.mp===38),'38 mp');
  st.started+=s.season.duels.length;
  for(const mm of s.managers){const ids=mm.slots.map(x=>x.playerId);ok(new Set(ids).size===ids.length,'dup in XI');}
  const all=s.managers.flatMap(x=>x.slots.map(sl=>sl.playerId));ok(new Set(all).size===all.length,'dup across teams');
}
console.log(JSON.stringify({...st,errors:[...new Set(errs)]}));
