(()=>{
'use strict';
const $=s=>document.querySelector(s), shell=$('#shell'),panel=$('#panel'),query=new URLSearchParams(location.search);
const esc=window.esc=x=>String(x??'').replace(/[<>"'&]/g,k=>({'<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;','&':'&amp;'}[k]));
const color=window.color=i=>['#ffbf17','#429aff','#ff5366','#b97aff','#30e7a7','#fa761f','#fc70b3','#04b8bb'][i%8];
let st={mode:'idle',names:[],index:0},name='',code=query.get('room')||'',sound=true,ac,fx,timeout,tick,deadline,toastTimer,model='',lastReaction=0;
const reduced=matchMedia('(prefers-reduced-motion: reduce)').matches;
const mood=['laugh','shock','sad','happy'],emoji=['😂','😮','😭','👏'];
const btn=(a,t,c='btn')=>'<button class="'+c+'" data-act="'+a+'">'+t+'</button>';
const msg=t=>{clearTimeout(toastTimer);$('#pop').textContent=t;toastTimer=setTimeout(()=>$('#pop').textContent='',2500)};
function beep(f=360,len=.11,delay=0){
 if(!ac||!sound)return;
 let o=ac.createOscillator(),g=ac.createGain(),t=ac.currentTime+delay;
 o.connect(g);g.connect(ac.destination);o.type='triangle';o.frequency.value=f;
 g.gain.setValueAtTime(.055,t);g.gain.exponentialRampToValueAtTime(.0001,t+len);o.start(t);o.stop(t+len);
}
function home(){
 return '<main class="home"><div class="kicker">Classic &nbsp; / &nbsp; Party edition</div><h1 class="hero big">Volley<b>o</b></h1><div class="cast">'+[4,2,0,1,3,6,5].map((i,n)=>'<span style="--n:'+n+'">'+avatar(i,['happy','idle','shock','laugh','idle','happy','idle'][n])+'</span>').join('')+'</div><section class="sheet"><h2 class="big">Get the gang together</h2><label class="lineup">Club name <input id="name" maxlength="12" placeholder="Your club" value="'+esc(name)+'" autocomplete="off"></label><div class="entry">'+(st.busy?'Connecting… '+btn('leave','Cancel'):btn('host','Host room','action')+btn('solo','Play solo')+'<div class="joiner"><input aria-label="Room code" id="code" maxlength="5" placeholder="Code" value="'+esc(code)+'">'+btn('join','Join')+'</div>')+'</div><p>'+(st.error?'<strong class="badge">'+esc(st.error)+'</strong>':'1–8 friends &nbsp; · &nbsp; Draft together &nbsp; · &nbsp; 38 matchweeks')+'</p></section></main>'
}
function lobby(){
 return '<main class="home"><div class="kicker">ROOM CODE</div><h1 class="hero big">'+esc(st.code)+'</h1><div class="cast">'+st.names.map((n,i)=>'<span style="--n:'+i+'">'+avatar(i)+'</span>').join('')+'</div><section class="sheet"><h2 class="big">'+st.names.length+' / 8 clubs</h2><p>'+st.names.map(esc).join(' · ')+'</p><p>'+btn('copy','Copy invite link')+' '+(st.host?btn('start','Start draft','action'):'Waiting for host…')+'</p><p class="helper">Keep this tab open. Bots fill empty seats up to four clubs.</p></section></main>'
}
function rail(v){
 return '<footer class="bottom"><div class="rail">'+v.managers.map((m,i)=>'<button data-act="team" data-value="'+i+'" style="--seat:'+color(i)+'" class="seat '+(i===v.me?'you':'')+'" id="seat'+i+'">'+avatar(i,m.ready?'happy':'idle')+'<span>'+esc(m.name)+'<small>'+(i===v.me?'YOU ':m.bot?'CPU ':'')+(st.disconnected?.includes(i)?'AWAY':m.ready?'READY':m.rank&&v.week?'#'+m.rank:m.team.length+'/11')+'</small></span></button>').join('')+'</div><div class="emotes">'+emoji.map((e,i)=>'<button data-act="react" data-value="'+i+'" title="React '+(i+1)+'">'+e+'</button>').join('')+'</div></footer>'
}
function render(){
 let v=st.view,phase=v?.phase, key=[st.mode,v?.turn,phase].join('/'), fresh=key!==model;
 if(v)v.host=st.host;
 if(fresh){
  model=key;clearTimeout(timeout);clearInterval(tick);panel.close();window.scrollTo(0,0);
  let live=phase==='live',timed=st.online&&['draft','captain','auction','upgrade'].includes(phase);
  let secs=live?5:phase==='draft'?19:28;
  if(live||timed){
   deadline=Date.now()+secs*1000;
   if(st.host)timeout=setTimeout(()=>Room.act(live?'next':'auto'),secs*1000);
   tick=setInterval(clock,200)
  }else deadline=0;
  if(phase==='reveal'||phase==='final'||(live&&v.matches.some(g=>g.week===v.week&&g.goals.length))){
   let delay=live?1150:260;
   setTimeout(()=>{if(model!==key)return;fx?.burst();beep(540,.17);beep(810,.24,.1)},delay)
  }
 }
 const top='<header class="top"><div class="mark">Volley<b>o</b> <small>CLASSIC</small></div>'+
 (st.code&&st.mode!=='idle'?'<button class="btn" data-act="copy">Room '+esc(st.code)+'</button>':'')+
 (v?'<span class="badge">'+(['captain','draft'].includes(phase)?'Draft '+v.round+'/11':'Block '+v.block+'/6')+'</span><span id="clock"></span>':'')+
 '<span class="grow"></span>'+(v?.table.length?btn('table','League'):'')+btn('rules','Rules')+btn('sound',sound?'Sound on':'Muted')+
 (st.mode!=='idle'?btn('leave','Leave'):'')+'</header>';
 shell.innerHTML=top+(st.mode==='idle'?home():st.mode==='lobby'?lobby():'<main class="board '+(fresh?'fresh':'')+'">'+(({live:showLive,report:showReport,final:showFinal})[phase]||showCards)(v)+'</main>'+rail(v));
 clock()
}
function clock(){let e=$('#clock');if(e&&deadline)e.textContent=Math.max(0,Math.ceil((deadline-Date.now())/1000))+'s'}
window.onRoom=x=>{window.sessionState=st=x;render()};
window.onReact=(i,n)=>{
 const el=$('#seat'+Number(i));if(!el||!emoji[n])return;
 el.querySelector('svg').outerHTML=avatar(i,mood[n]);el.querySelector('em')?.remove();
 let e=document.createElement('em');e.textContent=emoji[n];el.append(e);beep(290+n*90);
 setTimeout(()=>{if(e.isConnected){e.remove();el.querySelector('svg').outerHTML=avatar(i)}},1800)
};
function modal(h){
 panel.innerHTML=btn('close','×','btn close')+h;if(!panel.open)panel.showModal()
}
function react(i){if(Date.now()-lastReaction>500){Room.react(i);lastReaction=Date.now()}}
document.addEventListener('input',e=>{if(e.target.id==='name')name=e.target.value;if(e.target.id==='code')code=e.target.value});
document.addEventListener('keydown',e=>{if(st.view&&!panel.open&&/^[1-4]$/.test(e.key))react(+e.key-1)});
document.addEventListener('click',async e=>{
 const b=e.target.closest('button');if(!b)return;
 const a=b.dataset.act,x=Number(b.dataset.value),v=st.view;
 try{if(!ac&&window.AudioContext)ac=new AudioContext();if(ac?.state==='suspended')ac.resume()}catch{}
 if(a!=='sound')beep(400,.06);
 switch(a){
 case 'solo':Room.solo(name);break;
 case 'host':Room.host(name||'Coach');break;
 case 'join':Room.join(name||'Guest',code);break;
 case 'start':Room.start();break;
 case 'leave':if(st.mode==='game')modal('<h2>Leave the table?</h2><p>'+(st.host?'This ends the season for everyone.':'Rejoin in this tab with the room code.')+'</p>'+btn('exit','Leave game','action'));else Room.leave();break;
 case 'exit':panel.close();Room.leave();break;
 case 'sound':sound=!sound;b.textContent=sound?'Sound on':'Muted';if(sound)beep();break;
 case 'rematch':Room.rematch();break;
 case 'pick':case 'bid':case 'next':Room.act(a,x);break;
 case 'react':react(x);break;
 case 'copy':{const link=new URL(location.href);link.searchParams.set('room',st.code);try{await navigator.clipboard.writeText(link.href);msg('Invite link copied')}catch{msg('Room '+st.code)}break}
 case 'team':{let m=v.managers[x];modal('<h2>'+esc(m.name)+'</h2><p>'+m.coins+' coins · '+esc(m.relics.join(' + ')||'No relics')+'</p>'+m.team.map(p=>'<div class="stat"><i>'+esc(p.pos)+'</i> '+esc(p.name)+' · '+esc(p.club)+' <b>'+(p.status==='fit'?'':esc(p.status)+' ')+Number(p.rating)+'</b></div>').join(''));break}
 case 'table':modal('<h2>League · '+v.week+'/38</h2>'+v.table.map(r=>'<div class="stat"><span>'+Number(r.rank)+' &nbsp; '+esc(r.name)+'</span><b>'+Number(r.pts)+' pts</b></div>').join(''));break;
 case 'rules':modal('<h2>Win the league</h2><p>Pick a captain and ten starters. Everyone drafts together. Three teammates from one club unlock a link. Click a mascot to scout any squad.</p><p>Pick a boost before each block. Follow the featured game and the live table. Press 1–4 to react.</p><p>Week 20 brings a sealed auction. Highest bid wins, ties favour the lower club. Each unspent coin boosts your team by 0.3% after the auction.</p><p>Most points after 38 games wins. In rooms, missed choices are automatic. The host advances reports and must keep the tab open.</p>');break;
 case 'close':panel.close()
 }
});
onRoom(st);
if(window.Phaser){
 class Table extends Phaser.Scene{
  create(){
   fx=this;const draw=()=>{
    this.bg?.destroy();const w=this.scale.width,h=this.scale.height;
    const g=this.bg=this.add.graphics().setDepth(-1);g.fillStyle(0x1d1539);g.fillRect(0,0,w,h);
    for(let i=-1;i<13;i++){g.fillStyle(0x372859,.3);g.fillTriangle(i*w/12,h,(i+1.6)*w/12,0,(i+2.25)*w/12,0)}
    g.lineStyle(3,0x9272e0,.13);g.strokeRect(w*.028,h*.14,w*.944,h*.72);g.strokeCircle(w/2,h/2,Math.min(w,h)*.18);g.lineBetween(w/2,h*.14,w/2,h*.86)
   };draw();this.scale.on('resize',draw);
   if(!reduced)for(let i=0;i<22;i++){
    const p=this.add.rectangle(Math.random()*this.scale.width,Math.random()*this.scale.height,4,4,0xc0adff,.4);
    this.tweens.add({targets:p,y:'-=85',alpha:0,duration:2800+Math.random()*4000,repeat:-1,yoyo:true})
   }
  }
  burst(){if(reduced)return;
   for(let i=0;i<55;i++){
    const w=this.scale.width,h=this.scale.height,dir=i%2?1:-1;
    let p=this.add.rectangle(w/2+dir*w*.24,h*.5,6,14,[0xffd24a,0xff6677,0x6ceacf][i%3]);
    this.tweens.add({targets:p,x:p.x+dir*Math.random()*w*.36,y:Math.random()*h,angle:450,alpha:0,duration:1000+Math.random()*750,ease:'Cubic.easeOut',onComplete:()=>p.destroy()})
   }
  }
 }
 new Phaser.Game({type:Phaser.CANVAS,parent:'stage',banner:false,scale:{mode:Phaser.Scale.RESIZE},fps:{target:30,forceSetTimeOut:true},scene:[Table]})
}
})();
