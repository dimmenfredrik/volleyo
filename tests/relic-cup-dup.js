// Regression (14 Dec): a cup prize ("Trophy shelf") granted a relic that the pending relic pick still offered,
// so the manager could own it twice. Deterministic: fixed seed, every manager wins their cup tie, and the shelf
// prize hands out a relic from the pending offer when one already exists (the old bug), else the Academy Badge.
// Runs the week-14 pause (relic pick + cup round 1) locally and in an online room. node tests/relic-cup-dup.js index.html
const fs=require('fs');const h=fs.readFileSync(process.argv[2],'utf8');
const js=[...h.matchAll(/<script>([\s\S]*?)<\/script>/g)].map(m=>m[1]).join('\n');
const el={parentElement:{clientWidth:400},style:{},getBoundingClientRect(){},addEventListener(){},classList:{add(){}},children:[]};
global.document={getElementById:()=>el,querySelector:()=>null};global.localStorage={getItem:()=>null,setItem(){}};
global.setInterval=()=>0;global.setTimeout=()=>0;global.clearTimeout=()=>{};
const errs=[],ok=(c,m)=>{if(!c)errs.push(m)};const out={};
for(const online of [false,true]){
  const {Store,Cup,RELICS,DILEMMAS,CONFIG,addRelic,isClub,managerById}=new Function(js+';return {Store,Cup,RELICS,DILEMMAS,CONFIG,addRelic,isClub,managerById};')();
  const D=Store.dispatch,s=Store.get(),tag=online?'online':'local';
  D('RESET');s.rngState=20261214;
  D('CREATE_GAME',{humans:online?['A','B']:['A'],leagueId:'PL',bots:1,botStyle:'smart',online});D('START_DRAFT');
  let g=0;while(s.phase==='draft'&&g++<3000){if(s.draft.stage==='awaitSpin')D('SPIN_REEL');else if(s.draft.stage==='spinning')D('REEL_LANDED',{now:0});else D('AUTO_PICK');}
  D('START_SEASON');
  // Managers always win their tie; the shelf prize always lands.
  Cup.match=(s,a,b)=>({a,b,hg:1,ag:0,pens:null,winner:isClub(a)?b:a});
  const pendingRelics=mid=>{const c=online?(s.dilemma.cards||{})[mid]:s.dilemma.next&&s.dilemma.next.managerId===mid&&s.dilemma.next;return c&&c.id==='relic'?c.options.map(o=>o.key).filter(k=>RELICS[k]):[];};
  const granted={};
  Cup.prize=(s,m)=>{const free=Object.keys(RELICS).filter(r=>!m.relics.includes(r));const pend=pendingRelics(m.id);
    const r=pend.find(k=>free.includes(k))||(free.includes('academy')?'academy':free[0]);granted[m.id]=r;addRelic(s,m,r);return 'shelf';};
  let q=0;while(!(s.phase==='dilemmas'&&s.season.chunkIdx===1)&&q++<500){
    if(s.phase==='season'){if(s.season.stage==='ready')D('START_CHUNK');else if(s.season.stage==='playing')D('SIM_WEEK');else D('CONTINUE');}
    else if(s.phase==='dilemmas'){D('DUEL_SEEN');s.managers.forEach(m=>D('CUP_PLAN',{mid:m.id,plan:'norm'}));D('CUP_KICKOFF');D('CUP_SEEN');
      if(online&&s.dilemma.cards)for(const mid of Object.keys(s.dilemma.cards))D('RESOLVE_DILEMMA',{key:s.dilemma.cards[mid].safe,mid});
      else{D('SHOW_DILEMMA',{now:0});if(s.dilemma.current)D('RESOLVE_DILEMMA',{key:s.dilemma.current.safe});}}
  }
  ok(s.phase==='dilemmas'&&s.season.week===14,tag+': not at the week-14 pause');
  const humans=s.managers.filter(m=>!m.isBot);
  const before={};humans.forEach(m=>before[m.id]=pendingRelics(m.id));
  D('DUEL_SEEN');humans.forEach(m=>D('CUP_PLAN',{mid:m.id,plan:'norm'}));D('CUP_KICKOFF');D('CUP_SEEN');
  const winners=humans.filter(m=>granted[m.id]);ok(winners.length>0,tag+': no human won the cup tie');
  const res={};
  for(const m of humans){
    if(!online&&s.dilemma.queue[0]!==m.id)continue;
    const offer=pendingRelics(m.id),prize=granted[m.id];
    ok(offer.length>0,tag+': no relic pick for '+m.id);
    ok(offer.every(k=>!m.relics.includes(k)),tag+': offer holds an owned relic '+offer.join(','));
    if(online)D('RESOLVE_DILEMMA',{key:prize||offer[0],mid:m.id});
    else{D('SHOW_DILEMMA',{now:0});D('RESOLVE_DILEMMA',{key:prize||offer[0]});}
    ok(new Set(m.relics).size===m.relics.length,tag+': dup relic '+m.relics.join(','));
    ok(m.relics.length<=CONFIG.maxRelics,tag+': more than max relics');
    res[m.id]={pendingAtPrize:before[m.id],prize,offerAfter:offer,relics:[...m.relics]};
  }
  for(const m of humans)ok(new Set(m.relics).size===m.relics.length,tag+': dup relic after settle '+m.relics.join(','));
  // addRelic: a duplicate is refused and never pushes out a relic, even with a full shelf.
  const m=humans[0];m.relics=['boot','wall','academy'];const txt=addRelic(s,m,'academy');
  ok(m.relics.join()==='boot,wall,academy',tag+': addRelic changed a full shelf on a duplicate');
  ok(/already/.test(txt),tag+': no duplicate note');
  addRelic(s,m,'tape');ok(m.relics.join()==='wall,academy,tape',tag+': max-3 rule broken');
  out[tag]=res;
}
console.log(JSON.stringify({...out,errors:[...new Set(errs)]}));
process.exitCode=errs.length?1:0;
