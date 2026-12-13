const fs=require('fs');const h=fs.readFileSync(process.argv[2],'utf8');
let js=[...h.matchAll(/<script>([\s\S]*?)<\/script>/g)].map(m=>m[1]).join('\n');
const el={parentElement:{clientWidth:400},style:{},getBoundingClientRect(){},addEventListener(){},classList:{add(){}},children:[]};
global.document={getElementById:()=>el,querySelector:()=>null};global.localStorage={getItem:()=>null,setItem(){}};
global.setInterval=()=>0;global.setTimeout=()=>0;global.clearTimeout=()=>{};
js+=`;module.exports={Store,Sim,styleCounts,styleOf,DB,fitsSlot};`;const m={exports:{}};new Function('module','require',js)(m,require);
const {Store,Sim,styleCounts,styleOf,DB,fitsSlot}=m.exports;const D=Store.dispatch,s=Store.get();
const STRATS=['best','talent','veteran','mentor','flair','rock','engine','mates'];
const pool=Object.values(DB.players).filter(p=>!p.icon&&!p.hero);
// budget: average rating of XI capped ~ like an auto draft: take random players ranked 40-160 per slot -> emulate draft quality
const res={};STRATS.forEach(k=>res[k]=[]);
for(let g=0;g<int(process.argv[3]||24);g++){
 D('RESET');D('CREATE_GAME',{humans:['A','B','C','D'],leagueId:'PL',bots:4,botStyle:'smart'});D('START_DRAFT');
 let k=0;while(s.phase==='draft'&&k++<5000){if(s.draft.stage==='awaitSpin')D('SPIN_REEL');else if(s.draft.stage==='spinning')D('REEL_LANDED',{now:0});else D('AUTO_PICK');}
 // assign strategies to the 8 managers (rotating)
 const strat=s.managers.map((mg,i)=>STRATS[(i+g)%STRATS.length]);
 s.managers.forEach((mg,i)=>{const st=strat[i];if(st==='best')return;
   // keep draft quality: replace each slot by a candidate within -6 rating of the drafted player that matches the strategy
   const club=st==='mates'?mg.slots.map(x=>DB.players[x.playerId].club).sort((a,b,arr)=>0)[0]:null;
   const used=new Set();
   mg.slots.forEach(sl=>{const cur=DB.players[sl.playerId];
     const want=p=>st==='mentor'?['talent','veteran'].includes(styleOf(p)):st==='mates'?p.club===club:styleOf(p)===st;
     if(want(cur)){used.add(cur.id);return;}
     const c=pool.filter(p=>!used.has(p.id)&&fitsSlot(p,sl.type)&&want(p)&&p.rating<=cur.rating&&p.rating>=cur.rating-6).sort((a,b)=>b.rating-a.rating)[0];
     if(c){sl.playerId=c.id;used.add(c.id);}else used.add(cur.id);});});
 D('START_SEASON');let q=0;
 while(s.phase!=='final'&&q++<4000){if(s.phase==='season'){if(s.season.stage==='ready')D('START_CHUNK');else if(s.season.stage==='playing')D('SIM_WEEK');else D('CONTINUE');}else{const cn=s.dilemma.cupNight;if(cn&&cn.plan){s.managers.forEach(m=>D('CUP_PLAN',{mid:m.id,plan:'norm'}));D('CUP_KICKOFF');}D('DUEL_SEEN');D('CUP_SEEN');if(!s.dilemma.current)D('SHOW_DILEMMA',{now:0});else D('RESOLVE_DILEMMA',{key:s.dilemma.current.safe});}}
 s.managers.forEach((mg,i)=>{const sc=styleCounts(mg.slots.map(x=>x.playerId));const avg=mg.slots.reduce((a,x)=>a+DB.players[x.playerId].rating,0)/11;res[strat[i]].push([s.season.table[mg.id].pts,avg,JSON.stringify(sc.lv)+(sc.mentor?'M':'')+sc.mates.map(x=>'C'+x.n).join('')]);});
}
function int(x){return parseInt(x)}
for(const k of STRATS){const a=res[k];console.log(k.padEnd(8),'pts',(a.reduce((x,y)=>x+y[0],0)/a.length).toFixed(1),'avgRt',(a.reduce((x,y)=>x+y[1],0)/a.length).toFixed(1),'ex',a[0]&&a[0][2]);}
