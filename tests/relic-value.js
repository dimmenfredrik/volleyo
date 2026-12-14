// Relic value by lobby size (14 Dec balance audit follow-up). Plays real seasons with one manager holding no relic,
// and for every one of his league matches dry-runs the same match with each relic alone to read its expected-points
// gain (from the Poisson chances the engine draws goals from). Lucky Tape acts through fitness over time, so it
// is not measured here. node tests/relic-value.js index.html [seasons=12] [sizes=2,4,6,8]
const fs=require('fs');const h=fs.readFileSync(process.argv[2],'utf8');
const js=[...h.matchAll(/<script>([\s\S]*?)<\/script>/g)].map(m=>m[1]).join('\n')+require('./autopens.js');
const el={parentElement:{clientWidth:400},style:{},getBoundingClientRect(){},addEventListener(){},classList:{add(){}},children:[]};
global.document={getElementById:()=>el,querySelector:()=>null};global.localStorage={getItem:()=>null,setItem(){}};
global.setInterval=()=>0;global.setTimeout=()=>0;global.clearTimeout=()=>{};
const seasons=+(process.argv[3]||12),sizes=(process.argv[4]||'2,4,6,8').split(',').map(Number);
const {Store,Sim,RELICS}=new Function(js+';return {Store,Sim,RELICS};')();
const D=Store.dispatch,s=Store.get();const R=Object.keys(RELICS).filter(r=>r!=='tape');
const pmf=(l,k)=>{let p=Math.exp(-l);for(let i=1;i<=k;i++)p*=l/i;return p;};
const xpts=(a,b)=>{let w=0,d=0;for(let i=0;i<=12;i++)for(let j=0;j<=12;j++){const p=pmf(a,i)*pmf(b,j);if(i>j)w+=p;else if(i===j)d+=p;}return 3*w+d;};
const realXG=Sim.expectedGoals,realPlay=Sim.playMatch;let cap=null;
Sim.expectedGoals=function(){const v=realXG.apply(this,arguments);if(cap)cap.push(v);return v;};
const out={};
for(const n of sizes){
  const gain={},cnt={games:0,vsMgr:0};R.forEach(r=>gain[r]=0);
  for(let t=0;t<seasons;t++){
    D('RESET');s.rngState=1000+t*7919+n;
    D('CREATE_GAME',{humans:['A','B'],leagueId:'PL',bots:n-2,botStyle:'smart'});D('START_DRAFT');
    let g=0;while(s.phase==='draft'&&g++<5000){if(s.draft.stage==='awaitSpin')D('SPIN_REEL');else if(s.draft.stage==='spinning')D('REEL_LANDED',{now:0});else D('AUTO_PICK');}
    D('START_SEASON');const me=s.managers[0];
    // Dry run: same match, same state, only the relic list differs. Nothing it changes is kept.
    const dry=(home,away,week,rel)=>{const keep={rng:s.rngState,table:s.season.table,results:s.season.results,pstats:s.season.pstats,log:s.season.log,hits:s.season.relicHits,rel:me.relics};
      s.season.table=JSON.parse(JSON.stringify(keep.table));s.season.results=[];s.season.pstats={};s.season.log=[];s.season.relicHits={};me.relics=rel;cap=[];
      realPlay.call(Sim,s,home,away,week);const xg=cap;cap=null;
      Object.assign(s.season,{table:keep.table,results:keep.results,pstats:keep.pstats,log:keep.log,relicHits:keep.hits});s.rngState=keep.rng;me.relics=keep.rel;
      return home===me.id?xpts(xg[0],xg[1]):xpts(xg[1],xg[0]);};
    Sim.playMatch=function(s_,home,away,week){
      if((home===me.id||away===me.id)&&week<38){cnt.games++;const opp=home===me.id?away:home;if(!opp.startsWith('c:'))cnt.vsMgr++;
        const base=dry(home,away,week,[]);for(const r of R)gain[r]+=dry(home,away,week,[r])-base;}
      return realPlay.apply(this,arguments);};
    let q=0;while(s.phase!=='final'&&q++<400){
      if(s.phase==='season'){if(s.season.stage==='ready')D('START_CHUNK');else if(s.season.stage==='playing'){me.relics=[];D('SIM_WEEK');}else D('CONTINUE');}
      else if(s.phase==='dilemmas'){if(!s.dilemma.current){D('DUEL_SEEN');s.managers.forEach(m=>D('CUP_PLAN',{mid:m.id,plan:'norm'}));D('CUP_KICKOFF');D('CUP_SEEN');D('SHOW_DILEMMA',{now:0});}
        else D('RESOLVE_DILEMMA',{key:s.dilemma.current.safe||'timeout'});}
    }
    Sim.playMatch=realPlay;
  }
  const per=v=>Math.round(v/seasons*100)/100;
  out[n]={games:cnt.games/seasons,phase:s.phase,vsManagerShare:Math.round(cnt.vsMgr/cnt.games*100)+'%',...Object.fromEntries(R.map(r=>[r,per(gain[r])]))};
}
console.log(JSON.stringify(out,null,1));
