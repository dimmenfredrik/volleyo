// Relic balance (14 Dec audit): deterministic checks that every relic applies its CONFIG.relic value, only when
// it should, and that Scout's Spyglass / Lucky Tape / replacement / duplicates behave. node tests/relic-balance.js index.html
const fs=require('fs');const h=fs.readFileSync(process.argv[2],'utf8');
let js=[...h.matchAll(/<script>([\s\S]*?)<\/script>/g)].map(m=>m[1]).join('\n');
// Test hook: a queue of forced rand() values (empty queue = the normal seeded RNG).
js=js.replace('function rand(s) {','function rand(s) { if (globalThis.__rq && globalThis.__rq.length) return globalThis.__rq.shift();');
const el={parentElement:{clientWidth:400},style:{},getBoundingClientRect(){},addEventListener(){},classList:{add(){}},children:[]};
global.document={getElementById:()=>el,querySelector:()=>null};global.localStorage={getItem:()=>null,setItem(){}};
global.setInterval=()=>0;global.setTimeout=()=>0;global.clearTimeout=()=>{};
const {Store,Sim,Bench,P,RELICS,CONFIG,addRelic,posFactor,tireRandom,POS_GROUPS}=new Function(js+';return {Store,Sim,Bench,P,RELICS,CONFIG,addRelic,posFactor,tireRandom,POS_GROUPS};')();
const errs=[],ok=(c,m)=>{if(!c)errs.push(m)};let checks=0;const eq=(a,b,m)=>{checks++;ok(Math.abs(a-b)<1e-9,`${m}: ${a} vs ${b}`)};
const D=Store.dispatch,s=Store.get();
D('RESET');s.rngState=20261214;
D('CREATE_GAME',{humans:['A','B'],leagueId:'PL',bots:2,botStyle:'smart'});D('START_DRAFT');
let g=0;while(s.phase==='draft'&&g++<3000){if(s.draft.stage==='awaitSpin')D('SPIN_REEL');else if(s.draft.stage==='spinning')D('REEL_LANDED',{now:0});else D('AUTO_PICK');}
D('START_SEASON');
const [m,o]=s.managers;s.season.bands={};
const clean=()=>{s.managers.forEach(x=>{x.relics=[];s.season.mods[x.id]={};});s.season.fitness={};s.season.reserves={};s.season.pending=[];s.season.relicHits={};};

// 1. The numbers asked for.
const WANT={boot:.05,baton:.02,knife:.25,wall:.05,wallAtk:.02,tape:.5,magnet:.11,scope:5,gloves:.09,sling:.16,academy:.06,oldguard:.035,chalk:.02,scarf:.11,horn:.2,drum:.12};
for(const k in WANT)eq(CONFIG.relic[k],WANT[k],'CONFIG.relic.'+k);
const FX={boot:'+5 %',baton:'+2 %',knife:'+25 %',wall:'+5 % defence, −2 % attack',tape:'injury and fatigue',magnet:'+11 %',scope:'+5',gloves:'+9 %',sling:'+16 %',academy:'+6 %',oldguard:'+3.5 %',chalk:'+2 %',scarf:'+11 %',horn:'+20 %',drum:'+12 %'};
for(const k in FX){checks++;ok(RELICS[k].fx.includes(FX[k]),`fx text ${k}: ${RELICS[k].fx}`);}
checks++;ok(Object.keys(RELICS).length===15,'15 relics');

// 2. Lineup relics: each player gets exactly the product of the relics that apply to him.
const WIDE=['RB','LB','RWB','LWB','RM','LM','RW','LW'];
const lineupCheck=rel=>{
  clean();const base=Sim.lineup(s,m);m.relics=rel;const lu=Sim.lineup(s,m);
  const star=base.filter(x=>x.pid&&POS_GROUPS.ATTK.positions.includes(P(x.pid).positions[0])).sort((a,b)=>b.eff-a.eff)[0];
  lu.forEach((x,i)=>{const p=P(x.pid);let f=1;
    if(rel.includes('boot')&&star&&x.idx===star.idx)f*=1.05;
    if(rel.includes('gloves')&&x.type==='GK')f*=1.09;
    if(rel.includes('academy')&&p.age<=23)f*=1.06;
    if(rel.includes('oldguard')&&p.age>=30)f*=1.035;
    if(rel.includes('chalk')&&WIDE.includes(x.type))f*=1.02;
    eq(x.eff,base[i].eff*f,`lineup ${rel.join('+')} slot ${x.type} ${p.name}`);});
  return {lu,base};
};
for(const r of ['boot','gloves','academy','oldguard','chalk'])lineupCheck([r]);
lineupCheck(['boot','academy','chalk']);lineupCheck(['gloves','oldguard','academy']);
// Non-lineup relics leave the XI untouched (Spyglass included, while nobody is injured).
for(const r of ['baton','knife','wall','tape','magnet','scope','sling','scarf','horn','drum'])lineupCheck([r]);

// 3. Match relics: capture the power and chance boost playMatch hands to expectedGoals.
const realXG=Sim.expectedGoals;let cap=[];Sim.expectedGoals=function(me,opp,home,b){cap.push({me:{...me},opp:{...opp},home,b});return realXG.apply(this,arguments);};
const play=(home,away,rel,setup)=>{clean();m.relics=rel;if(setup)setup();const t=JSON.parse(JSON.stringify(s.season.table)),r=s.season.results.length,ps=JSON.parse(JSON.stringify(s.season.pstats)),rs=s.rngState;
  cap=[];Sim.playMatch(s,home,away,0);s.season.table=t;s.season.results.length=r;s.season.pstats=ps;s.rngState=rs;return {h:cap[0],a:cap[1]};};
const club=Object.keys(s.season.table).filter(id=>id.startsWith('c:'));
// Mine is home vs a club, then away vs a club, then vs a manager.
const c0=club[0];
const ratio=(rel,home,away,side,setup)=>{const a=play(home,away,[],setup),b=play(home,away,rel,setup);return {a,b,r:b[side].b/a[side].b};};
eq(ratio(['magnet'],m.id,c0,'h').r,1.11,'Cauldron at home');eq(ratio(['magnet'],c0,m.id,'a').r,1,'Cauldron away = off');
eq(ratio(['scarf'],c0,m.id,'a').r,1.11,'Scarf away');eq(ratio(['scarf'],m.id,c0,'h').r,1,'Scarf at home = off');
eq(ratio(['horn'],m.id,o.id,'h').r,1.2,'Horn vs manager');eq(ratio(['horn'],m.id,c0,'h').r,1,'Horn vs club = off');
// Knife: on only when the opponent attacks better.
{const better=club.filter(c=>{const x=play(m.id,c,[]);return x.a.me.atk>x.h.me.atk;}),worse=club.filter(c=>{const x=play(m.id,c,[]);return x.a.me.atk<x.h.me.atk;});
 checks++;ok(better.length&&worse.length,'knife: need clubs both sides');
 if(better.length)eq(ratio(['knife'],m.id,better[0],'h').r,1.25,'Knife vs better attack');
 if(worse.length)eq(ratio(['knife'],m.id,worse[0],'h').r,1,'Knife vs worse attack = off');}
// Sling: on only vs a team above in the table.
eq(ratio(['sling'],m.id,c0,'h',()=>{s.season.table[c0].pts=50;s.season.table[m.id].pts=10;}).r,1.16,'Sling vs team above');
eq(ratio(['sling'],m.id,c0,'h',()=>{s.season.table[c0].pts=10;s.season.table[m.id].pts=50;}).r,1,'Sling vs team below = off');
s.season.table[c0].pts=0;s.season.table[m.id].pts=0;
// Drum: on only after a win.
eq(ratio(['drum'],m.id,c0,'h',()=>{s.season.table[m.id].form=['L','W'];}).r,1.12,'Drum after win');
eq(ratio(['drum'],m.id,c0,'h',()=>{s.season.table[m.id].form=['W','D'];}).r,1,'Drum after draw = off');
eq(ratio(['drum'],m.id,c0,'h',()=>{s.season.table[m.id].form=[];}).r,1,'Drum first match = off');
s.season.table[m.id].form=[];
// Wall and Baton change the phases, not the chance boost.
{const x=ratio(['wall'],m.id,c0,'h');eq(x.b.h.me.dfn/x.a.h.me.dfn,1.05,'Wall defence');eq(x.b.h.me.atk/x.a.h.me.atk,0.98,'Wall attack');eq(x.r,1,'Wall chance boost');}
{const x=ratio(['baton'],m.id,c0,'h');eq(x.b.h.me.ctl/x.a.h.me.ctl,1.02,'Baton control');eq(x.b.h.me.atk/x.a.h.me.atk,1,'Baton attack');}
// Multiple chance relics multiply: Cauldron + Horn + Drum at home vs a manager after a win.
eq(ratio(['magnet','horn','drum'],m.id,o.id,'h',()=>{s.season.table[m.id].form=['W'];}).r,1.11*1.2*1.12,'Cauldron+Horn+Drum stack');
s.season.table[m.id].form=[];
// Club sides never get relic effects (a club holds no relics): the opponent's boost is untouched.
eq(ratio(['magnet','horn'],m.id,c0,'a').r,1,'opponent unaffected');
Sim.expectedGoals=realXG;

// 4. Lucky Tape: same half of ordinary injuries AND ordinary fatigue. Forced fatigue and scripted injuries still happen.
const slot0=m.slots[0].playerId,p0=P(slot0),age=Math.max(0,p0.age-29),injC=0.011+age*0.0015,tirC=0.03+age*0.005;
const fit=(rel,q,mods={})=>{clean();m.relics=rel;s.season.mods[m.id]=mods;globalThis.__rq=[...q,...Array(4000).fill(0.99)];Sim.updateFitness(s,1);globalThis.__rq=null;return Sim.fitness(s,slot0).status;};
const T=(a,b,msg)=>{checks++;ok(a===b,`${msg}: ${a} (want ${b})`);};
T(fit([],[injC*0.75]),'injured','no tape: injury in the upper half');T(fit(['tape'],[injC*0.75]),'fit','tape: upper-half injury prevented');
T(fit(['tape'],[injC*0.25]),'injured','tape: lower-half injury still happens');
T(fit([],[0.99,tirC*0.75]),'tired','no tape: fatigue in the upper half');T(fit(['tape'],[0.99,tirC*0.75]),'fit','tape: upper-half fatigue prevented');
T(fit(['tape'],[0.99,tirC*0.25]),'tired','tape: lower-half fatigue still happens');T(fit(['tape'],[0.99,tirC*1.01]),'fit','tape: no fatigue roll = fit');
// Same half as the soft pitch / science lab, so they still do not stack.
T(fit(['tape'],[injC*0.25],{lowInjury:true}),'injured','tape + soft pitch: still only half');
// Hits are logged for both kinds.
fit(['tape'],[injC*0.75]);{const hh=s.season.relicHits[m.id+'|tape'];checks++;ok(hh&&hh.n===1&&hh.tired===0,'tape hit injury '+JSON.stringify(hh));}
fit(['tape'],[0.99,tirC*0.75]);{const hh=s.season.relicHits[m.id+'|tape'];checks++;ok(hh&&hh.n===0&&hh.tired===1,'tape hit fatigue '+JSON.stringify(hh));
 s.season.log=[];Sim.logRelics(s,1);checks++;ok(s.season.log.some(e=>/Lucky Tape prevented 1 spell of fatigue at/.test(e.text)),'tape log text '+JSON.stringify(s.season.log.map(e=>e.text)));}
// Scripted injury (pushed player) and forced fatigue (tireRandom: cards, camp, cup "all in") ignore the tape.
clean();m.relics=['tape'];s.season.pending=[{pid:slot0,week:1}];Sim.updateFitness(s,1);T(Sim.fitness(s,slot0).status,'injured','tape: scripted injury still happens');
clean();m.relics=['tape'];{const hit=tireRandom(s,m,3);checks++;ok(hit.length===3&&hit.every(p=>Sim.fitness(s,p.id).status==='tired'),'tape: forced fatigue still happens');}

// 5. Scout's Spyglass: +5 for bench cover AND emergency reserves; healthy starters unchanged; passive, never stacks.
const b=s.season.bench[m.id];
clean();const benchSlot=m.slots.findIndex(sl=>sl.type!=='GK'&&Bench.coverFor(s,m,sl.type));
const gkSlot=m.slots.findIndex(sl=>sl.type==='GK');
const injure=idx=>{s.season.fitness[m.slots[idx].playerId]={status:'injured',weeks:3};};
const lu=(rel,plus=0)=>{clean();b.plus=plus;m.relics=rel;injure(gkSlot);if(benchSlot>=0)injure(benchSlot);return Sim.lineup(s,m);};
checks++;ok(benchSlot>=0,'a bench player covers some slot');
for(const plus of [0,2]){
  const a=lu([],plus),c=lu(['scope'],plus);
  const gk0=a[gkSlot],gk1=c[gkSlot];checks++;ok(!gk0.fromBench&&gk0.reserveFor,'GK covered by an emergency reserve');
  eq(gk1.eff,gk0.eff+5,`Spyglass: emergency reserve +5 (card plus ${plus})`);
  eq(gk0.eff,Sim.reserveRating(P(m.slots[gkSlot].playerId),P(gk0.pid)),'reserve without Spyglass = base reserve rating (card plus never applies to reserves)');
  if(benchSlot>=0){const x0=a[benchSlot],x1=c[benchSlot],q=P(x0.pid);checks++;ok(x0.fromBench&&x1.fromBench,'bench cover');
    eq(x0.eff,(q.rating+plus)*posFactor(q,x0.type),`bench cover without Spyglass = rating + card plus ${plus}`);
    eq(x1.eff,(q.rating+plus+5)*posFactor(q,x1.type),`bench cover with Spyglass = rating + card plus + 5`);}
  a.forEach((x,i)=>{if(i!==gkSlot&&i!==benchSlot)eq(c[i].eff,x.eff,'Spyglass: healthy starter unchanged '+i);});
}
// Removing / replacing / re-acquiring: the bonus follows the relic list, bench.plus (card/cup prizes) is never touched.
clean();b.plus=2;m.relics=[];
addRelic(s,m,'scope');checks++;ok(b.plus===2,'acquiring Spyglass leaves bench.plus alone');
addRelic(s,m,'knife');addRelic(s,m,'wall');addRelic(s,m,'scope');checks++;ok(m.relics.length===3&&new Set(m.relics).size===3,'duplicate Spyglass ignored');
addRelic(s,m,'horn');checks++;ok(!m.relics.includes('scope')&&m.relics.length===3,'4th relic puts the oldest (Spyglass) away');
injure(gkSlot);{const gk=Sim.lineup(s,m)[gkSlot];eq(gk.eff,Sim.reserveRating(P(m.slots[gkSlot].playerId),P(gk.pid)),'Spyglass removed: reserve back to base');}
addRelic(s,m,'scope');addRelic(s,m,'drum');addRelic(s,m,'scope');checks++;ok(b.plus===2,'re-acquiring Spyglass never stacks bench.plus: '+b.plus);
{m.relics=['scope'];const gk=Sim.lineup(s,m)[gkSlot];eq(gk.eff,Sim.reserveRating(P(m.slots[gkSlot].playerId),P(gk.pid))+5,'re-acquired Spyglass = +5 once');}
// Bench re-spin still needs the Spyglass.
clean();m.relics=[];s.season.stage='ready';b.respun=false;const before=b.pids.join();D('BENCH_RESPIN',{managerId:m.id});checks++;ok(!b.respun&&b.pids.join()===before,'no re-spin without Spyglass');
m.relics=['scope'];m.isBot=false;D('BENCH_RESPIN',{managerId:m.id});checks++;ok(b.respun,'re-spin with Spyglass');

// 6. Replacing a lineup relic removes its effect; max 3 holds; duplicates never put a relic away.
clean();addRelic(s,m,'gloves');addRelic(s,m,'academy');addRelic(s,m,'chalk');
const gkEff=()=>Sim.lineup(s,m)[gkSlot].eff;const withG=gkEff();addRelic(s,m,'gloves');checks++;ok(m.relics.join()==='gloves,academy,chalk','duplicate Gloves changes nothing');
addRelic(s,m,'horn');checks++;ok(m.relics.join()==='academy,chalk,horn','Gloves put away');
m.relics=['academy','chalk','horn'];const without=gkEff();m.relics=[];const none=gkEff();m.relics=['academy','chalk','horn'];
eq(withG/without,1.09,'Gloves gone after replacement');eq(without/none,P(m.slots[gkSlot].playerId).age<=23?1.06:1,'Academy still applies to keeper');

console.log(JSON.stringify({checks,errors:errs.slice(0,20),nerr:errs.length}));
process.exit(errs.length?1:0);
