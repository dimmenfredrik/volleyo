// Cup: 16 teams, rounds after blocks 2–5, prize per manager win, winner boost in the last block. node tests/cup.js index.html [seasons]
const fs=require('fs');const h=fs.readFileSync(process.argv[2],'utf8');
let js=[...h.matchAll(/<script>([\s\S]*?)<\/script>/g)].map(m=>m[1]).join('\n');
const el={parentElement:{clientWidth:400},style:{},getBoundingClientRect(){},addEventListener(){},classList:{add(){}},children:[]};
global.document={getElementById:()=>el,querySelector:()=>null};global.localStorage={getItem:()=>null,setItem(){}};
global.setInterval=()=>0;global.setTimeout=()=>0;global.clearTimeout=()=>{};
js+=`;module.exports={Store,CONFIG,CUP_PRIZES,Cup,Shootout};`;const m={exports:{}};new Function('module','require',js)(m,require);
const {Store,CONFIG,CUP_PRIZES,Cup,Shootout}=m.exports;const D=Store.dispatch,s=Store.get();const playPens=s=>{let sh;while((sh=Shootout.current(s))){const k=Shootout.next(s,sh);if(sh.winner)D('PEN_DONE');else if(Shootout.isHuman(s,k.by)&&!sh.aim)D('PEN_AIM',{zone:'L'});else D('PEN_DIVE',{zone:'R'});}};
const errs=[],ok=(c,msg)=>{if(!c)errs.push(msg)};const N=+process.argv[3]||40;
const st={plan:{},seasons:0,mgrWins:0,bad:0,prizes:{},managerChamp:0,boostOk:0,nights:0};
for(let g=0;g<N;g++){
  D('RESET');D('CREATE_GAME',{humans:['A','B'],leagueId:'PL',bots:g%3,botStyle:'smart'});D('START_DRAFT');
  let k=0;while(s.phase==='draft'&&k++<5000){if(s.draft.stage==='awaitSpin')D('SPIN_REEL');else if(s.draft.stage==='spinning')D('REEL_LANDED',{now:0});else D('AUTO_PICK');}
  D('START_SEASON');ok(s.season.cup.alive.length===16,'16 teams');ok(new Set(s.season.cup.alive).size===16,'dup cup team');
  let q=0;
  while(s.phase!=='final'&&q++<4000){
    if(s.phase==='season'){
      if(s.season.stage==='ready'){ if(s.season.chunkIdx===5&&s.season.cup.winner&&!s.season.cup.winner.startsWith('c:')){ok((s.season.mods[s.season.cup.winner].cup||1)>=CONFIG.cupWinnerBoost*0.98*0.98-1e-9,'winner boost');st.boostOk++;} D('START_CHUNK'); }
      else if(s.season.stage==='playing')D('SIM_WEEK');else D('CONTINUE');
    } else {
      let cn=s.dilemma.cupNight;
      if(cn&&cn.plan){const need=Cup.needsPlan(s);ok(need.length>0,'plan with nobody');D('CUP_KICKOFF');ok(s.dilemma.cupNight.plan,'kickoff before plans');
        const plans={};for(const id of need){const pl=['rest','norm','all'][st.nights%3];plans[id]=pl;const wc=Cup.winChance(s,id,pl);ok(wc>0&&wc<100,'winChance '+wc);ok(Cup.winChance(s,id,'all')>=Cup.winChance(s,id,'rest'),'all < rest');D('CUP_PLAN',{mid:id,plan:pl});}
        D('CUP_KICKOFF');playPens(s);cn=s.dilemma.cupNight;ok(cn&&!cn.plan&&cn.ties,'kickoff failed');
        for(const [id,pl] of Object.entries(plans)){st.plan[pl]=st.plan[pl]||[0,0];st.plan[pl][0]++;if(cn.ties.some(t=>t.winner===id))st.plan[pl][1]++;}}
      if(cn){st.nights++;ok(cn.ties.length===8>>cn.round,'ties '+cn.round);
        for(const [mid,key] of Object.entries(cn.prizes)){st.mgrWins++;st.prizes[key]=(st.prizes[key]||0)+1;if(!CUP_PRIZES[key].good)st.bad++;ok(cn.ties.some(t=>t.winner===mid),'prize without win');}
        ok(D('SHOW_DILEMMA',{now:0})===undefined&&!s.dilemma.current,'card before cup seen');D('DUEL_SEEN'),(Store.get().managers.forEach(m=>D('CUP_PLAN',{mid:m.id,plan:['rest','norm','all'][Math.floor(Math.random()*3)]})),D('CUP_KICKOFF'),playPens(s),D('CUP_SEEN'));continue;}
      if(!s.dilemma.current)D('SHOW_DILEMMA',{now:0});else D('RESOLVE_DILEMMA',{key:s.dilemma.current.safe});
    }
  }
  ok(s.phase==='final','final');ok(Object.values(s.season.table).every(t=>t.mp===38),'38 mp');
  ok(s.season.cup.rounds.length===4&&s.season.cup.winner,'cup finished');
  if(!s.season.cup.winner.startsWith('c:'))st.managerChamp++;st.seasons++;
}
console.log(JSON.stringify({...st,badShare:(st.bad/st.mgrWins).toFixed(2),errors:[...new Set(errs)]}));
