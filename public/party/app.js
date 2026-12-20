(()=>{
'use strict';
const $=s=>document.querySelector(s), shell=$('#shell'),panel=$('#panel'),query=new URLSearchParams(location.search);
const esc=window.esc=x=>String(x??'').replace(/[<>"'&]/g,k=>({'<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;','&':'&amp;'}[k]));
const color=window.color=i=>['#ffbf17','#429aff','#ff5366','#b97aff','#30e7a7','#fa761f','#fc70b3','#04b8bb'][(window.looks?.[i]?.color??i)%8];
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
let look=ULTRA.preset(0),candidate,enabled=true,tab='hair',locks=[],preview='idle',page=0;
const fields={face:['skin','eyes','brows','paint'],hair:['hair','dye'],kit:['kit','color','scarf'],extras:['hat','glasses','beard'],mood:['mood']};
try{
 const pref=JSON.parse(localStorage.getItem('volleyo.party.look'));
 if(ULTRA.valid(pref))look=ULTRA.copy(pref);
 else if(pref&&Number.isInteger(pref.type)){
  look=ULTRA.preset(pref.type);
  if(ULTRA.valid({...look,color:pref.color,hat:pref.hat}))Object.assign(look,{color:pref.color,hat:pref.hat});
 }
}catch{}
const taken=()=> (st.looks||[]).filter((_,i)=>i!==st.index).map(x=>x.color);
function editLook(){
 const focus=document.activeElement,scroll=panel.scrollTop;
 panel.innerHTML='<div id="dressing">'+dress(candidate,taken(),tab,locks,preview,st.names[st.index]||name,page)+'</div>';
 if(!panel.open){panel.showModal();panel.scrollTop=0}
 else {
  let prev=[...panel.querySelectorAll('button')].find(x=>x.dataset.act===focus?.dataset?.act&&x.dataset.value===focus.dataset.value&&x.dataset.key===focus.dataset.key);
  prev?.focus({preventScroll:true});panel.scrollTop=scroll
 }
}
function randomLook(){
 for(const key of Object.keys(fields))if(!locks.includes(key))for(const field of fields[key]){
  const choices=ULTRA.list[field].map((_,i)=>i).filter(i=>field!=='color'||!taken().includes(i));
  candidate[field]=choices[Math.floor(Math.random()*choices.length)];
 }
 page=Math.floor(candidate.hair/6);editLook()
}
function outcome(v,i){
 if(v.phase==='live'){
  const g=v.matches.find(g=>g.week===v.week&&(g.hi===i||g.ai===i));
  if(g&&g.hg!==g.ag)return (g.hg>g.ag)===(g.hi===i)?'win':'lose'
 }
 return v.phase==='final'?(v.managers[i].rank===1?'win':'lose'):v.managers[i].ready?'happy':'idle'
}
function controls(){
 let active=st.mode==='idle'?enabled:st.enabled;
 return '<div class="options">'+btn('closet','<span>'+avatar(st.index||0,'happy')+'</span> Locker room','btn locker')+
 (st.mode==='idle'||st.host?'<button class="btn switch" data-act="toggle" aria-pressed="'+active+'">9 minigames &nbsp; <b>'+(active?'ON':'OFF')+'</b></button>':'9 minigames '+(active?'on':'off'))+'</div>'
}
function home(){
 return '<main class="home"><div class="kicker">Classic &nbsp; / &nbsp; Party edition</div><h1 class="hero big">Volley<b>o</b></h1><div class="cast">'+[4,2,0,1,3,6,5].map((i,n)=>'<span style="--n:'+n+'">'+avatar(i,['happy','lose','win','win','laugh','happy','idle'][n])+'</span>').join('')+'</div><section class="sheet"><h2 class="big">Get the gang together</h2>'+controls()+btn('practice','Quick play','btn mgQuick')+'<label class="lineup">Club name <input id="name" maxlength="12" placeholder="Your club" value="'+esc(name)+'" autocomplete="off"></label><div class="entry">'+(st.busy?'Connecting… '+btn('leave','Cancel'):btn('host','Host room','action')+btn('solo','Play solo')+'<div class="joiner"><input aria-label="Room code" id="code" maxlength="5" placeholder="Code" value="'+esc(code)+'">'+btn('join','Join')+'</div>')+'</div><p>'+(st.error?'<strong class="badge">'+esc(st.error)+'</strong>':'1–8 friends &nbsp; · &nbsp; Draft together &nbsp; · &nbsp; 38 matchweeks')+'</p></section></main>'
}
function lobby(){
 return '<main class="home"><div class="kicker">ROOM CODE</div><h1 class="hero big">'+esc(st.code)+'</h1><div class="cast roomCast">'+st.names.map((n,i)=>'<span style="--n:'+i+'">'+avatar(i,'idle',true)+'</span>').join('')+'</div><section class="sheet"><h2 class="big">'+st.names.length+' / 8 clubs</h2>'+controls()+'<p>'+st.names.map((n,i)=>'<span style="color:'+color(i)+'">'+esc(n)+(st.index===i?' (you)':'')+'</span>').join(' · ')+'</p><p>'+btn('copy','Copy invite link')+' '+(st.host?btn('start','Start draft','action'):'Waiting for host…')+'</p><p class="helper">Keep this tab open. Bots fill empty seats up to four clubs.</p></section></main>'
}
function rail(v){
 return '<footer class="bottom"><div class="rail">'+v.managers.map((m,i)=>'<button data-act="team" data-value="'+i+'" style="--seat:'+color(i)+'" class="seat '+(i===v.me?'you':'')+'" id="seat'+i+'">'+avatar(i,outcome(v,i))+'<span>'+esc(m.name)+'<small>'+(i===v.me?'YOU ':m.bot?'CPU ':'')+(st.disconnected?.includes(i)?'AWAY':m.ready?'READY':m.rank&&v.week?'#'+m.rank:m.team.length+'/11')+'</small></span></button>').join('')+'</div><div class="emotes">'+emoji.map((e,i)=>'<button data-act="react" data-value="'+i+'" title="React '+(i+1)+'">'+e+'</button>').join('')+'</div></footer>'
}
function render(){
 let v=st.view,phase=v?.phase, key=[st.mode,v?.turn,phase].join('/'), fresh=key!==model;
 window.looks=st.mode==='idle'?[look]:st.looks||[];
 if(v)v.host=st.host;
 if(fresh){
  model=key;clearTimeout(timeout);clearInterval(tick);panel.close();window.scrollTo(0,0);
  let live=phase==='live',timed=st.online&&['draft','captain','auction','upgrade','trust','mini'].includes(phase);
  let secs=phase==='mini'?Games.seconds(v.mini):live?(v.trust?.some(p=>p.week===v.week)?8:5):phase==='draft'?19:phase==='trust'?20:28;
  if(live||timed){
   deadline=Date.now()+secs*1000;
   if(st.host)timeout=setTimeout(()=>Room.act(live?'next':'auto'),secs*1000);
   tick=setInterval(clock,200)
  }else deadline=0;
  if(phase==='trustReveal'){
   const betrayal=v.trust.some(p=>p.ca||p.cb);
   (betrayal?[330,262,196]:[392,494,588]).forEach((note,i)=>beep(note,.22,i*.16))
  }
  if(phase==='miniReveal'||phase==='reveal'||phase==='final'||(live&&v.matches.some(g=>g.week===v.week&&g.goals.length))){
   let delay=live?1150:260;
   setTimeout(()=>{if(model!==key)return;fx?.burst();beep(540,.17);beep(810,.24,.1)},delay)
  }
 }
 const top='<header class="top"><div class="mark">Volley<b>o</b> <small>CLASSIC</small></div>'+
 (st.code&&st.mode!=='idle'?'<button class="btn" data-act="copy">Room '+esc(st.code)+'</button>':'')+
 (v?'<span class="badge">'+(['captain','draft'].includes(phase)?'Draft '+v.round+'/11':'Block '+v.block+'/6')+'</span><span id="clock"></span>':'')+
 '<span class="grow"></span>'+(v?.table.length?btn('table','League'):'')+btn('rules','Rules')+btn('sound',sound?'Sound on':'Muted')+
 (st.mode!=='idle'?btn('leave','Leave'):'')+'</header>';
 if(!fresh&&phase==='mini'&&!v.waiting&&$('.mg')){
  $('.bottom').outerHTML=rail(v);clock();return
 }
 shell.innerHTML=top+(st.mode==='idle'?home():st.mode==='lobby'?lobby():'<main class="board '+(fresh?'fresh':'')+'">'+(['live','report','final'].includes(phase)?trustNews(v):'')+(({mini:Games.show,miniReveal:Games.show,trust:showTrust,trustReveal:showTrust,live:showLive,report:showReport,final:showFinal})[phase]||showCards)(v)+(phase==='final'||phase==='report'?Games.news(v):'')+'</main>'+rail(v));
 if(phase==='mini'&&!v.waiting)Games.mount(v);
 
 clock()
}
function clock(){let e=$('#clock');if(e&&deadline)e.textContent=Math.max(0,Math.ceil((deadline-Date.now())/1000))+'s'}
window.onRoom=x=>{
 const prev=st.mode;
 window.sessionState=st=x;render();
 if(st.mode==='lobby'&&prev!=='lobby'&&st.looks?.[st.index]?.color!==look.color)msg('Colour taken · a free colour was assigned');
 if(st.mode==='lobby'&&panel.open&&$('#dressing')){
  if(taken().includes(candidate.color))candidate.color=st.looks[st.index].color;
  editLook()
 }
};
window.onReact=(i,n)=>{
 const el=$('#seat'+Number(i));if(!el||!emoji[n])return;
 el.querySelector('svg').outerHTML=avatar(i,mood[n]);el.querySelector('em')?.remove();
 let e=document.createElement('em');e.textContent=emoji[n];el.append(e);beep(290+n*90);
 setTimeout(()=>{if(e.isConnected){e.remove();el.querySelector('svg').outerHTML=avatar(i,outcome(st.view,i))}},1800)
};
function modal(h){
 panel.innerHTML=btn('close','×','btn close')+h;if(!panel.open)panel.showModal()
}
function react(i){if(Date.now()-lastReaction>500){Room.react(i);lastReaction=Date.now()}}
document.addEventListener('input',e=>{if(e.target.id==='name')name=e.target.value;if(e.target.id==='code')code=e.target.value});
document.addEventListener('keydown',e=>{if(st.view&&!panel.open&&e.target.tagName!=='INPUT'&&/^[1-4]$/.test(e.key))react(+e.key-1)});
document.addEventListener('click',async e=>{
 const b=e.target.closest('button');if(!b)return;
 const a=b.dataset.act,x=Number(b.dataset.value),v=st.view;
 try{if(!ac&&window.AudioContext)ac=new AudioContext();if(ac?.state==='suspended')ac.resume()}catch{}
 if(a!=='sound')beep(400,.06);
 switch(a){
 case 'closet':
  candidate={...(st.mode==='idle'?look:st.looks[st.index])};preview='idle';tab='hair';page=Math.floor(candidate.hair/6);locks=[];editLook();break;
 case 'tab':tab=b.dataset.value;page=Math.floor(candidate.hair/6);preview=tab==='mood'?'win':'idle';editLook();break;
 case 'stylePage':page=x;editLook();break;
 case 'option':candidate[b.dataset.key]=x;if(tab==='mood'&&preview==='idle')preview='win';editLook();break;
 case 'preview':preview=b.dataset.value;editLook();break;
 case 'lock':locks=locks.includes(tab)?locks.filter(i=>i!==tab):[...locks,tab];editLook();break;
 case 'random':randomLook();break;
 case 'saveLook':
  if(st.mode==='lobby'&&st.looks.some((l,i)=>i!==st.index&&l.color===candidate.color)){msg('Pick a free colour');editLook();break}
  look={...candidate};try{localStorage.setItem('volleyo.party.look',JSON.stringify(look))}catch{}
  panel.close();if(st.mode==='lobby')Room.style(look);else render();break;
 case 'toggle':if(st.mode==='idle'){enabled=!enabled;render()}else if(st.host)Room.toggle(!st.enabled);break;
 case 'solo':Room.solo(name,look,enabled);break;
 case 'host':Room.host(name||'Coach',look,enabled);break;
 case 'join':Room.join(name||'Guest',code,look);break;
 case 'practice':modal(Games.menu());break;
 case 'try':panel.close();Room.solo(name,look,true,b.dataset.id);break;
 case 'start':Room.start();break;
 case 'leave':if(st.mode==='game')modal('<h2>Leave the table?</h2><p>'+(st.host?'This ends the season for everyone.':'Rejoin in this tab with the room code.')+'</p>'+btn('exit','Leave game','action'));else Room.leave();break;
 case 'exit':panel.close();Room.leave();break;
 case 'sound':sound=!sound;b.textContent=sound?'Sound on':'Muted';if(sound)beep();break;
 case 'rematch':Room.rematch();break;
 case 'pick':case 'trust':case 'bid':case 'next':Room.act(a,x);break;
 case 'react':react(x);break;
 case 'copy':{const link=new URL(location.href);link.searchParams.set('room',st.code);try{await navigator.clipboard.writeText(link.href);msg('Invite link copied')}catch{msg('Room '+st.code)}break}
 case 'team':{let m=v.managers[x];modal('<div class="managerCard">'+avatar(x,'win')+'<b>'+ULTRA.list.mood[window.looks[x].mood]+'</b></div><h2>'+esc(m.name)+'</h2><p>'+m.coins+' coins · '+esc(m.relics.join(' + ')||'No relics')+'</p>'+m.team.map(p=>'<div class="stat"><i>'+esc(p.pos)+'</i> '+esc(p.name)+' · '+esc(p.club)+' <b>'+(p.status==='fit'?'':esc(p.status)+' ')+Number(p.rating)+'</b></div>').join(''));break}
 case 'table':modal('<h2>League · '+v.week+'/38</h2>'+v.table.map(r=>'<div class="stat"><span>'+Number(r.rank)+' &nbsp; '+esc(r.name)+'</span><b>'+Number(r.pts)+' pts</b></div>').join(''));break;
 case 'rules':modal('<h2>Win the league</h2><p>Pick a captain and ten starters. Everyone drafts together. Three teammates from one club unlock a link. Click a manager to scout any squad.</p><p>Pick a boost before each block. Follow the featured game and the live table. Press 1–4 to react.</p><p>With minigames on, play nine games across five breaks. All prizes go into your auction budget. First, make a secret deal after week 7. Both share for 2 coins each. Betray a partner who shares to take 3 while they get 0. Two betrayals pay nothing. Follow your next meeting in The Volleyo Post.</p><p>Week 20 brings a sealed auction. Highest bid wins, ties favour the lower club. Each unspent coin boosts your team by 0.3% after the auction.</p><p>Most points after 38 games wins. In rooms, missed choices are automatic. The host advances reports and must keep the tab open.</p>');break;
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
