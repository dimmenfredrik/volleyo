/*
v=Engine.view(s,i) => {phase: captain/draft/upgrade/live/report/auction/reveal/final,turn:number,round (1..11),slot (string),week (0..38),block (1..6),me:index,waiting:bool,managers:[{name,id,bot,ready,coins,team:[Player],relics:[string],pts,rank}],cards:[Card],table:[{id,name,rank,pts,mp,idx (-1 for real clubs)}],matches:[{home,away (names),hi,ai (indices or -1),hg,ag,week,goals:[{name,min,idx,player:Player}]}] current block so far incl latest week, auction:{player:Player,winner:index or -1,bids:number[]} or null,awards:[{title,name,detail}],title,subtitle}. Player={id,name,club (abbr),rating,pos,age}. Card={title,detail,tag,player:Player or null}.
Engine.act(s,i,'pick',index0to2), 'bid' integer 0..coins, 'trust' share=0/betray=1, 'next' host advances live 1 week or leaves report/reveal/trustReveal. 'auto' host fills pending human choices. 'pass' host specifies single missing index. Actions return boolean. Engine.start(names,seed,trustEnabled=true); s.phase, s.managers[i].ready, s.turn numeric increments each phase/week.
v.trust contains pairs {a,b,an,bn,week,ca,cb,ga,gb,result} from phase trust. Indices a,b use -1 for a guest league club. Names an,bn, choices ca,cb and gains ga,gb (null before reveal), result {ag,bg} in pair order, never home/away order.
*/
const Store={get:()=>({settings:{leagueId:'PL'}})};
window.Engine=(()=>{
  const order=[1,0,2,3,4,5,6,7,8,9,10];
  const relics=['academy','oldguard','boot','gloves','chalk','baton','knife','wall','tape','magnet','scarf','drum','sling','horn'];
  const signing=s=>s.phase==='captain'||s.phase==='draft';
  const choosing=s=>signing(s)||s.phase==='upgrade'||s.phase==='auction'||s.phase==='trust'||s.phase==='mini';
  const squad=m=>m.slots.map(x=>x.playerId).filter(Boolean);
  const desc=(a,b)=>P(b).rating-P(a).rating;
  const profile=(id,pos)=>{const p=P(id);return p?{id,name:p.name,club:p.club,rating:p.rating,pos:pos||p.positions[0],age:p.age}:null};
  const rank=(s,i)=>Sim.sortedTable(s).findIndex(r=>r.id===s.managers[i].id)+1;
  const out=(s,m)=>m.slots[s.saleSlot];
  function start(names,seed=Date.now(),trustEnabled=true,practice=null){
    const s=createInitialState();
    s.turn=0;s.round=1;s.rngState=Number(seed)|0;
    s.practice=practice;s.partyRandom={rngState:s.rngState^372921};s.queue=[];s.partyLog=[];s.trustEnabled=!!trustEnabled;s.trust=[];
    s.trustRandom={rngState:s.rngState^0x56a7b912};
    if(!Array.isArray(names)||!names.length||names.length>8)throw Error('1 to 8 names required');
    for(let i=0;i<Math.max(4,names.length);i++){
      const pool=['Dimmen','Fjord','Vika','Storm','North','Vale','Harbour','Athletic'];
      const name=names[i]||pool.slice(i).find(n=>!s.managers.some(m=>m.name.toLowerCase()===n.toLowerCase()));
      s.managers.push({id:'m'+i,name,teamName:name,bot:i>=names.length,isBot:i>=names.length,slots:buildSlots('4-3-3'),formation:'4-3-3',relics:[],coins:6,training:{}});
    }
    // Keep a star out of the draft and bench pools for the one winter sale.
    s.saleSlot=pickOne(s,[2,3,7,10]);
    s.sale=allLeaguePlayerIds(s).filter(id=>fitsSlot(P(id),out(s,s.managers[0]).type)).sort(desc)[0];
    s.draft.drafted[s.sale]='held';
    if(practice){
      if(practice==='trust'){
        s.trust=[0,2].map(a=>({a,b:a+1,an:s.managers[a].name,bn:s.managers[a+1].name,week:0,ca:null,cb:null}));
        phase(s,'trust');bots(s)
      }else startMini(s,practice);
    }else deal(s);
    return s;
  }
  function phase(s,p){
    s.phase=p;s.turn++;
    for(const m of s.managers){m.ready=false;m.choice=null;m.cards=[]}
  }
  function autoChoice(s,m){
    if(s.phase==='mini'){
      if(!m.bot&&!(s.mini.id==='quote'&&!s.mini.vote))return null;
      return Mini.cpu(s,s.managers.indexOf(m))
    }
    if(s.phase==='trust')return m.bot?randInt(s.trustRandom,0,1):0;
    if(s.phase==='auction')return randInt(s,2,m.coins);
    if(s.phase==='upgrade')return randInt(s,0,2);
    if(s.phase==='captain')return pickOne(s,[0,0,1,2]);
    const scores=m.cards.map(id=>P(id).rating+(squad(m).filter(pid=>P(pid).club===P(id).club).length>=2?3:0)+rand(s)*3);
    return scores.indexOf(Math.max(...scores));
  }
  function auto(s,m){if(!m.ready){m.choice=autoChoice(s,m);m.ready=true}}
  function bots(s){for(const m of s.managers)if(m.bot)auto(s,m)}
  function deal(s){
    phase(s,s.round===1?'captain':'draft');
    s.slot=s.managers[0].slots[order[s.round-1]].type;
    const pool=allLeaguePlayerIds(s).filter(id=>!s.draft.drafted[id]&&fitsSlot(P(id),s.slot)).sort(desc);
    // Give everyone a distinct offer from each of three strength bands.
    const n=s.managers.length;
    for(let j=0;j<3;j++){
      const band=shuffle(s,pool.splice(0,s.round===1?n:n+2));
      s.managers.forEach((m,i)=>m.cards.push(band[i]));
    }
    for(const m of s.managers){
      m.bargain=m.cards[2];
      if(s.round>1)m.cards=shuffle(s,m.cards);
    }
    bots(s);
  }
  function sign(s){
    for(const m of s.managers){
      const id=m.cards[m.choice];
      s.draft.drafted[id]=m.id;m.slots[order[s.round-1]].playerId=id;
      if(s.round===1){
        m.captain=id;
        if(m.choice===1)m.coins+=2;
        if(m.choice===2)addRelic(s,m,pickOne(s,['boot','tape','academy','gloves']));
      }else if(m.bargain===id)m.coins=Math.min(m.coins+1,10);
    }
    if(s.round<11){s.round++;return deal(s)}
    const ss=s.season=newSeasonState(s);
    for(const m of s.managers){
      ss.bench[m.id]={pids:Bench.roll(s),plus:0,token:0,respun:false};
      ss.bands[m.id]={captain:m.captain,star:squad(m).filter(id=>id!==m.captain).sort(desc)[0]};
    }
    upgrade(s);
  }
  function upgrade(s){
    phase(s,'upgrade');
    for(const m of s.managers){
      m.cards=shuffle(s,relics.filter(k=>!m.relics.includes(k))).slice(0,3);
      m.weak=squad(m).sort((a,b)=>P(a).rating*(m.training[a]||1)-P(b).rating*(m.training[b]||1))[0];
      if(s.season.week)m.cards[2]='train';
    }
    bots(s);
  }
  function kickoff(s){
    const ss=s.season;
    for(const m of s.managers){
      const k=m.cards[m.choice];
      if(k==='train')m.training[m.weak]=(m.training[m.weak]||1)*1.09;
      else addRelic(s,m,k);
      ss.mods[m.id]={all:1+(ss.week>=20?m.coins*0.003:0),playerMult:{...m.training}};
    }
    ss.relicHits={};s.from=ss.week;
    Sim.startChunk(s);phase(s,'live');Sim.simulateWeek(s);
  }
  // Match friends first, then use a bot. With five or seven humans there is
  // no bot seat, so the odd player faces a real CPU opponent in the league.
  // Find the arrangement with the earliest last meeting, then lowest sum.
  function trustPairs(s){
    const fixtures=s.season.schedule.slice(s.season.week);
    const seats=s.managers.map((m,i)=>i);
    if(seats.length%2)seats.push(-1);
    function pair(a,b){
      const aid=s.managers[a].id;
      const bid=s.managers[b]?.id??fixtures.flat().find(p=>p.includes(aid)&&p.some(isClub)).find(isClub);
      const week=s.season.week+1+fixtures.findIndex(r=>r.some(p=>p.includes(aid)&&p.includes(bid)));
      return {a,b,an:teamName(s,aid),bn:teamName(s,bid),week,ca:null,cb:null,ga:null,gb:null};
    }
    let best,cost=Infinity;
    function select([a,...rest],pairs){
      if(a===undefined){
        const weeks=pairs.map(p=>p.week);
        const score=Math.max(...weeks)*200+weeks.reduce((n,w)=>n+w,0);
        if(score<cost){best=pairs;cost=score}
        return;
      }
      const humans=rest.filter(i=>i>=0&&!s.managers[i].bot);
      for(const b of humans.length?humans:rest){
        select(rest.filter(i=>i!==b),[...pairs,pair(a,b)]);
      }
    }
    select(seats,[]);
    return best;
  }
  function settleTrust(s){
    for(const p of s.trust){
      p.ca=s.managers[p.a].choice;
      p.cb=p.b===-1?randInt(s.trustRandom,0,1):s.managers[p.b].choice;
      p.ga=p.cb?0:p.ca?3:2;
      p.gb=p.ca?0:p.cb?3:2;
      s.managers[p.a].coins+=p.ga;
      if(p.b!==-1)s.managers[p.b].coins+=p.gb;
    }
    phase(s,'trustReveal');
  }
  function trustView(s){
    return s.trust.map(p=>{
      // Exactly one league fixture per club per week. Keep the actual score
      // available after this block's matches have rolled out of the live feed.
      const id=s.managers[p.a].id;
      const g=s.season?.results.find(g=>g.week===p.week-1&&(g.home===id||g.away===id));
      const result=!g?null:g.home===id?{ag:g.hg,bg:g.ag}:{ag:g.ag,bg:g.hg};
      return {...p,result};
    });
  }
  function sale(s){
    const bids=s.managers.map(m=>m.choice);
    const max=Math.max(...bids);
    const winner=max===0?-1:bids.reduce((a,n,i)=>n===max&&(a<0||rank(s,i)>rank(s,a))?i:a,-1);
    s.auction={winner,bids};
    if(winner>=0){
      const m=s.managers[winner],ss=s.season,slot=out(s,m),was=slot.playerId;
      s.auction.old=was;
      m.coins-=max;slot.playerId=s.sale;
      delete ss.fitness[was];delete ss.reserves[was];delete s.draft.drafted[was];s.draft.drafted[s.sale]=m.id;
      for(const k of ['star','captain'])if(ss.bands[m.id][k]===was)ss.bands[m.id][k]=s.sale;
    }
    phase(s,'reveal');
  }
  function startMini(s,id){
    Mini.begin(s,id);miniRound(s)
  }
  function miniRound(s){
    phase(s,'mini');
    s.managers.forEach((m,i)=>{
      if(!s.mini.alive.includes(i))m.ready=true;
      else if(s.mini.id==='draw'&&s.mini.vote&&!s.mini.art.some((a,j)=>a&&j!==i))m.ready=true
    });
    bots(s);
    if(s.managers.every(m=>m.ready))finishMini(s)
  }
  function finishMini(s){
    if(Mini.settle(s))phase(s,'miniReveal');
    else miniRound(s)
  }
  function next(s){
    if(s.practice)return false;
    if(s.phase==='live'){
      if(s.season.stage!=='summary'){Sim.simulateWeek(s);s.turn++}
      else phase(s,s.season.week===38?'final':'report');
    }else if(['report','reveal','trustReveal','miniReveal'].includes(s.phase)){
      if(s.phase==='report'&&s.trustEnabled)s.queue=Mini.schedule[s.season.chunkIdx].slice();
      const id=s.queue.shift();
      if(id==='trust'){s.trust=trustPairs(s);phase(s,'trust');bots(s)}
      else if(id)startMini(s,id);
      else if(s.phase!=='reveal'&&s.season.week===20){phase(s,'auction');bots(s)}
      else{s.season.chunkIdx++;upgrade(s)}
    }else return false;
    return true;
  }
  function act(s,i,action,value){
    if(!Number.isInteger(i)||!s.managers[i])return false;
    if(action==='next')return i===0&&next(s);
    if(!choosing(s))return false;
    const m=s.managers[i];
    if(action==='auto'&&i===0)s.managers.forEach(x=>auto(s,x));
    else if(action==='pass'&&i===0&&Number.isInteger(value)&&s.managers[value]&&!s.managers[value].ready)auto(s,s.managers[value]);
    else if(s.phase==='mini'){
      if(action!=='mini'||m.ready||!Mini.valid(s,i,value))return false;
      m.choice=value;m.ready=true
    }else{
      const bid=s.phase==='auction',trust=s.phase==='trust';
      if(m.ready||action!==(bid?'bid':trust?'trust':'pick')||!Number.isInteger(value)||value<0||value>(bid?m.coins:trust?1:2))return false;
      m.choice=value;m.ready=true;
    }
    if(s.managers.every(x=>x.ready)){
      if(s.phase==='mini')finishMini(s);
      else if(signing(s))sign(s);
      else if(s.phase==='trust')settleTrust(s);
      else if(s.phase==='auction')sale(s);
      else kickoff(s);
    }
    return true;
  }
  function card(s,m,id,j){
    if(s.phase==='upgrade'){
      if(id==='train')return {title:'Breakthrough',tag:'Training',detail:P(m.weak).name+' +9% until season end',player:null};
      return {title:RELICS[id].name,tag:'Relic',detail:RELICS[id].fx,player:null};
    }
    const p=P(id),links=squad(m).filter(pid=>P(pid).club===p.club).length+1;
    const gain=links>=6?3:links>=4?2:links>=3?1:0;
    const tag=s.phase==='captain'?['Captain','Banker','Wildcard'][j]:
      [m.coins<10&&m.bargain===id?'+1 coin':'',gain?'Link +'+gain:links===2?'Link 2/3':''].filter(Boolean).join(' · ')||'Starter';
    const detail=s.phase==='captain'?['Highest rating','+2 auction coins','+1 random relic'][j]:DB.clubs[p.club].name+' · age '+p.age;
    return {title:p.name,tag,detail,player:profile(id,s.slot)};
  }
  function awards(s,table){
    const top=Sim.topScorers(s,1,true)[0],best=table.find(t=>t.idx>=0);
    const out=[{title:'Room winner',name:best.name,detail:'#'+best.rank+' · '+best.pts+' pts'}];
    if(top)out.push({title:'Golden boot',name:P(top.pid).name,detail:top.goals+' goals · '+teamName(s,top.mid)});
    const def=Sim.sortedTable(s).filter(t=>!isClub(t.id)).sort((a,b)=>a.ga-b.ga)[0];
    out.push({title:'Iron curtain',name:teamName(s,def.id),detail:def.ga+' conceded'});
    if(s.auction?.winner>=0){
      const m=s.managers[s.auction.winner];
      const goals=s.season.results.filter(g=>g.week>=20).reduce((n,g)=>n+g.goals.filter(x=>x.mid===m.id&&x.pid===s.sale).length,0);
      out.push({title:'Winter deal',name:P(s.sale).name,detail:s.auction.bids[s.auction.winner]+' coins · '+goals+' goals'});
    }
    return out;
  }
  function view(s,i){
    const m=s.managers[i],ss=s.season,week=ss?.week||0,block=(ss?.chunkIdx||0)+1;
    const idx=id=>s.managers.findIndex(x=>x.id===id);
    const table=ss?Sim.sortedTable(s).map((r,j)=>({id:r.id,idx:idx(r.id),rank:j+1,name:teamName(s,r.id),pts:r.pts,mp:r.mp,gd:r.gd})):[];
    const managers=s.managers.map(x=>{
      const r=table.find(t=>t.id===x.id);
      return {id:x.id,name:x.name,bot:x.bot,ready:x.ready,coins:x.coins,rank:r?.rank||0,pts:r?.pts||0,
        team:x.slots.filter(z=>z.playerId).map(z=>({...profile(z.playerId,z.type),status:ss?Sim.fitness(s,z.playerId).status:'fit'})),
        relics:x.relics.map(k=>RELICS[k].name)};
    });
    const matches=ss?ss.results.filter(g=>g.week>=s.from&&(!isClub(g.home)||!isClub(g.away))).map(g=>({
      week:g.week+1,home:teamName(s,g.home),away:teamName(s,g.away),hi:idx(g.home),ai:idx(g.away),hg:g.hg,ag:g.ag,
      goals:g.goals.map(x=>({name:P(x.pid)?.name||'Reserve',min:x.min,idx:idx(x.mid),player:profile(x.pid)}))
    })):[];
    const auction=s.phase==='auction'||s.auction?{player:profile(s.sale,out(s,m).type),winner:s.auction?.winner??-1,
      out:profile(i===s.auction?.winner?s.auction.old:out(s,m).playerId,out(s,m).type),bids:s.auction?.bids.slice()||[]}:null;
    const [title,subtitle]=({
      captain:['Pick your captain','Lead the line · 4-3-3'],
      draft:['Sign a '+s.slot,'Three teammates unlock a link · 10 coin limit'],
      upgrade:['Choose a boost',m.relics.length>=3?'A new relic replaces '+RELICS[m.relics[0]].name:'Keep up to three relics'],
      mini:['Party break',''],miniReveal:['Party results',''],
      trust:['Trust or Betray','Choose in secret · Share or betray'],
      trustReveal:['The verdict','All choices revealed'],
      auction:['Winter auction','Replaces '+P(out(s,m).playerId)?.name+' · Ties favour lower rank · +0.3% per coin kept'],
      reveal:['Bids revealed',s.auction?.winner>=0?s.managers[s.auction.winner].name+' signs '+P(s.sale).name+' for '+s.auction.bids[s.auction.winner]+' coins':'Everyone passed · no deal'],
      live:['Matchweek '+week,'Season live'],report:['Block report','Week '+week],final:['Season complete','Final standings']
    })[s.phase];
    return {phase:s.phase,turn:s.turn,round:s.round,slot:s.slot,week,block,me:i,waiting:m.ready,selected:m.choice,managers,
      cards:m.cards.map((id,j)=>card(s,m,id,j)),table,matches,auction,title,subtitle,
      practice:s.practice,mini:s.phase.startsWith('mini')?Mini.view(s,i):null,
      partyLog:s.partyLog,upcoming:s.phase==='report'&&s.trustEnabled?Mini.schedule[ss.chunkIdx][0]:s.queue[0],
      trustEnabled:s.trustEnabled,trust:trustView(s),
      notes:ss?ss.log.filter(l=>l.week>=s.from&&l.mids?.includes(m.id)).map(l=>l.text):[],
      awards:s.phase==='final'?awards(s,table):[]};
  }
  return {start,act,view};
})();
