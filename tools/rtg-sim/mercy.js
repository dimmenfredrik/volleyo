// Is "Show No Mercy" ever worth it? Greedy bot plays to each Mercy offer, then a turn-by-turn best-play search
// finishes the match after No Mercy. Prints how confidence compares with Secure Victory (always +0).
// node tools/rtg-sim/mercy.js   (about a minute)
const RTG=require('../../src/rtg/engine.js');
const clone=s=>JSON.parse(JSON.stringify(s));
// all play sequences this turn (DFS), then end turn; pick best by hp, then our line, then their line damage
function seqs(s,out){out.push(s);if(out.length>4000)return;for(const id of new Set(s.zones.hand)){if(!RTG.canPlay(s,id))continue;const c=clone(s);RTG.dispatch(c,'PLAY',{id});seqs(c,out);}}
const score=c=>c.run.hp*100+c.match.ourLine*2-c.match.theirLine;
function bestTurn(s){const out=[];seqs(s,out);let best=null,bs=-1e9;for(const o of out){const c=clone(o);RTG.dispatch(c,'END_TURN');const v=score(c);if(v>bs){bs=v;best=c}}return best}
function greedy(s){for(let g=0;g<20;g++){const h=s.zones.hand;const f=RTG.forecast(s);let id=h.find(i=>RTG.actionOf(s,i)==='pass');if(id===undefined&&f.kind==='goal')id=h.find(i=>RTG.actionOf(s,i)==='tackle');if(id===undefined)id=h.find(i=>['shoot','split'].includes(RTG.actionOf(s,i)));if(id===undefined||!RTG.dispatch(s,'PLAY',{id}))break;}RTG.dispatch(s,'END_TURN');}
let n=0,sum=0,pos=0,neg=0,zero=0;
for(let trial=1;trial<=600;trial++){const s=RTG.createRun({trial});
 for(let k=0;k<3&&!s.run.over;k++){if(k)RTG.dispatch(s,'NEXT_MATCH');
  while(!s.match.done){greedy(s);if(s.match.mercy==='offer'){let c=clone(s);const hp=c.run.hp;RTG.dispatch(c,'MERCY',{secure:false});
   // finish current hand optimally too
   while(!c.match.done)c=bestTurn(c);const d=c.run.hp-hp;n++;sum+=d;d>0?pos++:d<0?neg++:zero++;
   RTG.dispatch(s,'MERCY',{secure:true});}}}}
console.log({offers:n,avgDelta:(sum/n).toFixed(2),better:pos,same:zero,worse:neg});
