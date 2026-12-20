// The host replays arcade inputs. Only the reveal contains other clubs' choices.
window.Mini=(()=>{
const names={trust:'Trust or Betray',draw:'Draw the Badge',sheep:'Sheep Game',ice:'Frozen Pitch',pot:'Split the Pot',pump:'Overinflated',quote:'Who Said That?',run:'Pitch Invader',last:'Last Man Standing'};
const schedule=[['trust','draw'],['sheep','ice'],['pot','pump'],['quote','run'],['last']];
const sheep=[
 ['One penalty to win it. Who takes it?','Haaland','Saka','Palmer','The keeper'],
 ['You lost 5–0. Blame…','The ref','The pitch','VAR','The bus'],
 ['Most annoying opponent?','Time waster','Diver','Showboat','Trash talker'],
 ['Pick a derby celebration','Knee slide','Shush','Backflip','Badge kiss']
];
const quotes=['We won the warm-up.','The sun was in both eyes.','Nobody told me it was today.','We peaked on the bus.','I was marking the ref.','It went in during training.','Our keeper needed a rest.','We had more throw-ins.'];
const lanes=['Left','Centre','Right'];
const roll=(s,n)=>randInt(s.partyRandom,0,n-1);
const int=(x,n)=>Number.isInteger(x)&&x>=0&&x<n;
const line=x=>Array.isArray(x)&&x.length>1&&x.length<=161&&x.length%2===1&&int(x[0],5)&&x.slice(1).every(a=>int(a,241));
const trim=x=>typeof x==='string'?x.replace(/[<>\x00-\x1f]/g,'').trim().slice(0,72):'';
const events=(seed,t)=>[(seed+Math.floor(t/2)+t*t+Math.floor(seed/(t+1)))%3,(seed+t*2+1)%3];
// 12 obstacles. The player can change lanes between gates.
function run(seed,moves){
 let flags=0,count=0;
 for(let j=0;j<moves.length;j++){
  const [block,coin]=events(seed,j);
  if(moves[j]===block)break;
  if(moves[j]===coin)flags++;
  count++;
 }
 return count*10+flags*3
}
function ice([x,y],seed){
 const dx=(x-160)*1.25,dy=(225-y)*1.25;
 const tx=95+seed%131,ty=44+seed%42;
 const d=Math.hypot(160+dx-tx,225-dy-ty);
 return {tx,ty,x:160+dx,y:225-dy,score:Math.max(0,100-Math.round(d*1.6))}
}
const gauge=(seed,t)=>Math.round(100-Math.abs(100-(t*(.105+seed%6*.009)+seed%140)%200));
function points(id,x,seed){
 if(id==='run')return run(seed,x);
 if(id==='ice')return ice(x,seed).score;
 return x.reduce((n,t)=>n+(t===null||gauge(seed,t)>90?0:gauge(seed,t)),0)
}
function valid(s,i,x){
 const g=s.mini,n=s.managers.length;
 switch(g.id){
 case 'draw':return g.vote?int(x,n)&&g.order[x]!==i&&g.art[g.order[x]]?.length:
  Array.isArray(x)&&x.length>0&&x.length<=32&&x.every(line)&&x.reduce((n,l)=>n+l.length,0)<=1200;
 case 'quote':return g.vote?int(x,n)&&x!==i:!!trim(x)&&trim(x)===x;
 case 'last':return int(x,3);
 case 'sheep':return int(x,4);
 case 'pot':return int(x,4);
 case 'ice':return Array.isArray(x)&&x.length===2&&int(x[0],321)&&int(x[1],226);
 case 'pump':return Array.isArray(x)&&x.length===3&&x.every((t,j)=>t===null||(int(t,12001)&&(!j||(x[j-1]!==null&&t-x[j-1]>=160))));
 case 'run':return Array.isArray(x)&&x.length<=12&&x.every(a=>int(a,3));
 }
}
function cpu(s,i){
 const g=s.mini,n=s.managers.length,r=k=>roll(s,k);
 switch(g.id){
 case 'draw':{
  if(g.vote){
   const options=g.order.map((a,j)=>j).filter(j=>valid(s,i,j));
   return options[r(options.length)]
  }
  const symbols=[
   [89,140,96,81,120,51,144,81,151,140,120,126,89,140,118,123,120,166,130,130],
   [120,56,141,72,172,73,159,99,167,122,120,163,73,122,81,99,68,73,99,72,120,56],
   [73,85,101,110,120,68,139,110,167,85,151,137,89,137,73,85],
   [88,63,128,63,122,104,161,118,165,141,81,141,88,63],
   [119,61,156,61,124,99,146,99,92,163,109,115,85,115,119,61]
  ];
  const borders=[[40,44,120,23,200,44,184,155,120,213,56,155,40,44],[120,17,192,50,218,122,182,193,120,215,48,175,26,94,59,39,120,17],[35,28,205,28,205,175,120,210,35,175,35,28]];
  return [[1+i%4,...borders[i%3]],[r(5),...symbols[g.seed%5].map(a=>a+r(11)-5)],[0,102,178,138,178]]
 }
 case 'quote':return g.vote?(i+1+r(n-1))%n:quotes[(g.seed+i)%8];
 case 'last':return r(3);
 case 'sheep':return r(4);
 case 'pot':return 1+r(3);
 case 'ice':{let {tx,ty}=ice([0,0],g.seed);return [Math.round(160+(tx-160)*.8)+r(63)-31,Math.round(225+(ty-225)*.8)+r(63)-31]}
 case 'pump':return [r(900),1300+r(900),2600+r(900)];
 case 'run':return Array.from({length:12},(_,j)=>r(5)?(events(g.seed,j)[0]+1+r(2))%3:r(3));
 }
}
function begin(s,id){
 const order=s.managers.map((_,i)=>i);
 s.mini={id,seed:roll(s,10000),round:1,alive:order,order:shuffle(s.partyRandom,order.slice()),dive:roll(s,3),log:[]};
}
function settle(s){
 const g=s.mini,{id,seed}=g,x=s.managers.map(m=>m.choice),all=x.map((_,i)=>i);
 const count=a=>x.filter(b=>b===a).length;
 let rows=[],pay=[],headline='';
 if((id==='draw'||id==='quote')&&!g.vote){
  g.art=x;g.vote=true;
  g.authors=all.map(i=>g.order[(g.order.indexOf(i)+1)%x.length]);
  return false
 }
 const winners=values=>Math.max(...values);
 if(id==='draw'){
  rows=all.map(i=>count(g.order.indexOf(i)));
  pay=rows.map(n=>n&&n===winners(rows)?2:n?1:0);
  rows=rows.map(n=>n+' vote'+(n===1?'':'s'));
  headline='The badge vote is in';
 }else if(id==='quote'){
  pay=x.map((a,i)=>a===g.authors[i]?2:0);
  rows=x.map((a,i)=>a===null?'No guess':'Picked '+s.managers[a].name);
  headline=pay.filter(Boolean).length+' clubs read the room';
 }else if(id==='last'){
  const survivors=g.alive.filter(i=>x[i]!==null&&x[i]!==g.dive);
  g.log.push('Keeper went '+lanes[g.dive]+' · '+survivors.length+' scored');
  if(survivors.length>1&&g.round<5){
   g.round++;g.alive=survivors;g.dive=roll(s,3);return false
  }
  pay=all.map(i=>survivors.includes(i)?2:0);
  rows=x.map((a,i)=>!g.alive.includes(i)?'Out':a===null?'Missed':lanes[a]+(pay[i]?' · Goal':' · Saved'));
  headline=survivors.length?'Still standing after '+g.round+' kicks':'Keeper steals the show';
 }else if(id==='sheep'){
  const best=winners(x.map(a=>a===null?0:count(a)));
  pay=x.map(a=>a!==null&&best>1&&count(a)===best?2:0);
  rows=x.map(a=>a===null?'Passed':sheep[seed%sheep.length][a+1]);
  headline=best>1?best+' clubs think alike':'A room full of lone wolves';
 }else if(id==='pot'){
  const demand=x.reduce((a,b)=>a+b,0),cap=x.length*2;
  pay=x.map(a=>demand>cap?0:a||0);rows=x.map(a=>'Asked for '+(a||0));
  headline=demand+' / '+cap+' coins claimed · '+(demand>cap?'Everyone goes broke':'Deal done');
 }else{
  const scores=x.map(a=>a===null?0:points(id,a,seed));
  pay=scores.map(n=>n&&n===winners(scores)?2:n?1:0);
  rows=scores.map(n=>n+' pts');
  headline=({run:'Security caught',ice:'Ice cold finish',pump:'Pressure test'})[id]+' · Best score '+winners(scores);
 }
 g.result={rows,pay,headline};
 if(id==='quote'){g.result.quotes=g.art;g.result.authors=g.authors}
 if(id==='draw')g.result.badges=g.art;
 pay.forEach((n,i)=>s.managers[i].coins+=n);
 const leaders=all.filter(i=>pay[i]&&pay[i]===winners(pay)).map(i=>s.managers[i].name);
 s.partyLog.push(names[id]+' · '+headline+(leaders.length?' · '+leaders.join(' & ')+' +'+winners(pay):''));
 return true
}
function view(s,i){
 const {id,seed,round,log,alive,vote,art,authors,order,result}=s.mini;
 const g={id,seed:id==='quote'?0:seed,round,log,alive,vote,result};
 if(id==='draw'&&vote&&!result)g.gallery=order.map(j=>j===i?null:art[j]);
 if(id==='quote'&&vote&&!result)g.quote=art[authors[i]];
 return g
}
return {names,schedule,sheep,lanes,events,gauge,ice,points,valid,cpu,begin,settle,view,trim};
})();
