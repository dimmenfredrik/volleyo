'use strict';
const $=id=>document.getElementById(id),c=document.querySelector('canvas'),g=c.getContext('2d'),clamp=(n,l,h)=>Math.min(h,Math.max(l,n)),dist=(a,b)=>Math.hypot(a.x-b.x,a.y-b.y);
const gold='#ffd046',ink='#101932',white='#fff6d8',blue='#5496ff',names=['Vale','West','Finn','Sol','Kit'],roles=['Maker','Wing','Wing','Striker'],keys=new Set(),held=new Set();
let taps={},M=1,kind='cpu',s,order=[],phase='idle',timer=0,link=0,power=0,aim=0,notice='',audio,sound=true,remote={},peer,conn,joiner=false,netTime=0,lastMsg=0,lock=0;
const B=(label,fn,css='')=>{let b=document.createElement('button');b.textContent=label;b.className=css;b.onclick=fn;return b};
function tone(f,d=.09){if(!sound||!audio)return;let o=audio.createOscillator(),v=audio.createGain();o.type='triangle';o.frequency.value=f;o.connect(v);v.connect(audio.destination);v.gain.setValueAtTime(.12,audio.currentTime);v.gain.exponentialRampToValueAtTime(.001,audio.currentTime+d);o.start();o.stop(audio.currentTime+d)}
document.addEventListener('pointerdown',()=>{if(!audio&&window.AudioContext)audio=new AudioContext();audio?.resume()});
$('mute').onclick=()=>{$('mute').textContent=(sound=!sound)?'Sound on':'Sound off'};
$('gallery').onclick=()=>{let a=$('art');a.hidden=!a.hidden;if(!a.hidden)a.scrollIntoView({behavior:'smooth'})};
const base=()=>location.href.split('?')[0].split('#')[0];
async function copy(url,b){try{await navigator.clipboard.writeText(url);let old=b.textContent;b.textContent='Copied!';setTimeout(()=>b.textContent=old,1400)}catch{prompt('Copy this link',url)}}
$('share').onclick=e=>copy(base()+'?mode='+['a','b','c'][M],e.currentTarget);
function menu(t,...btns){$('menu').hidden=false;$('title').textContent=t;$('arc').replaceChildren(...btns);$('network').textContent=''}
function lineUp(side=0){
 let start=M===1?[[448,275],[320,146],[328,397],[194,280],[72,275]]:[[270,275],[498,151],[528,398],[724,268],[74,275]];
 let def=M===1?start:[[338,209],[348,342],[160,155],[144,396],[72,275]];
 s.p=[...start,...def].map(([x,y],i)=>({x:i<5?x:960-x,y,hx:i<5?x:960-x,hy:y,id:i,dir:i<5?1:-1,run:0,cd:0}));
 s.owner=side*5;s.ball={x:s.p[s.owner].x+14*(side?-1:1),y:275,vx:0,vy:0};s.active=[0,5];s.pause=0;s.last=-1;s.release=0;s.next=side;s.msg='';s.age=0
}
function fresh(){s={score:[0,0],clock:90,round:1,over:false};lineUp();keys.clear();taps={};held.clear();remote={};notice='';order=[];timer=0}
function mode(m){
 disconnect();M=m;fresh();phase='idle';kind='cpu';$('menu').hidden=true;$('meter').hidden=true;$('cards').replaceChildren();$('touch').hidden=true;$('reset').disabled=false;
 document.querySelectorAll('nav button').forEach((b,i)=>b.classList.toggle('on',m===i));
 $('rules').hidden=M===1;
 if(M===1){
 $('desc').textContent='Move WASD · J pass / switch · K shoot / tackle · Shift sprint';$('hint').textContent='90 seconds';
 menu('Arcade · 5 vs 5',B('Play CPU',()=>start('cpu'),'gold'),B('Local 1v1',()=>start('local')),B('Host online',()=>online()),B('Join',joinForm))
 }else plan()
}
$('reset').onclick=()=>mode(M);
function start(k){fresh();kind=k;phase='run';$('menu').hidden=true;$('touch').hidden=false;
 $('reset').disabled=k==='net';$('desc').textContent= k==='local'?'DIM · WASD / J / K  •  BAY · Arrows / , / .  •  Pass or switch / Shoot or tackle':(joiner?'BAY · Attack left ←':'DIM · Attack right →')+'  •  WASD / arrows · J pass or switch · K shoot or tackle · Shift sprint';
 $('hint').textContent=k==='net'?'Online 1v1':'90 seconds';lastMsg=performance.now();tone(640)}
function finish(){
 phase='done';s.over=true;let [a,b]=s.score;
 menu((a===b?'Draw':a>b?'Dimmen win':'Bay win')+' · '+a+' – '+b,B('Back to menu',()=>mode(M)));
 if(kind!=='net')$('arc').prepend(B('Play again',()=>M===1?start(kind):mode(M),'gold'))
}
function plan(){
 phase='plan';order=[];$('meter').hidden=true;lineUp();
 const pattern=[[0,1,3],[0,2,3],[1,0,2],[2,0,1],[2,1,3]][s.round-1];
 s.pattern=pattern;$('hint').textContent='Attack '+s.round+' / 5';
 $('desc').textContent='Scout route  ·  '+pattern.map(i=>names[i]).join(' → ')+'  •  Pick 2–3, last shoots';
 refresh()
}
function refresh(){
 let cards=names.slice(0,4).map((n,i)=>{let k=order.indexOf(i),b=B((k>=0?(k+1)+' · ':'')+n,()=>{if(phase!=='plan')return;if(k>=0)order.splice(k,1);else if(order.length<3)order.push(i);tone(320+order.length*88);refresh()},k>=0?'on':'');b.innerHTML+='<span>'+roles[i]+'</span>';return b});
 let b=B('Play attack ▶',()=>{phase='pass';link=0;timer=0;power=0;let p=s.p[order[0]];Object.assign(s.ball,{x:p.x,y:p.y});$('cards').replaceChildren();$('desc').textContent='Building the attack…';tone(480)},'gold');b.disabled=order.length<2;$('cards').replaceChildren(...cards,b)
}
function timeAction(){
 if(phase!=='timing')return;power=1-Math.abs(aim);$('meter').hidden=true;$('cards').replaceChildren();shootPlan()
}
function shootPlan(){
 phase='shot';timer=0;
 let n=order.length,route=order.filter((v,i)=>s.pattern[i]===v).length,fin=order[n-1],chain=(order[0]===0?1:0)+(fin===3?1:0)+(n===3?1:0)+route;
 if(n===2&&order[0]===0&&fin===3)chain+=2;
 let strength=chain+(M===2?power*4:0),target=[4,5,4,5,5][s.round-1]+(M===2?2:0);
 s.goal=strength>=target;s.ai=[false,true,false,true,true][s.round-1] && !(order.includes(0)&&n===2);
 $('desc').textContent='Link '+chain+(M===2?'  ·  Timing +'+(4*power).toFixed(1):'')+'  /  Target '+target;tone(190)
}
function tactics(dt){
 timer+=dt;
 if(phase==='pass'||phase==='shot'){
 let shot=phase==='shot',a=s.p[order[link]],b=shot?{x:s.goal?938:884,y:s.goal?225:275}:s.p[order[link+1]],u=Math.min(1,timer/.52);
 s.ball.x=a.x+(b.x-a.x)*u;s.ball.y=a.y+(b.y-a.y)*u-15*Math.sin(u*Math.PI);
 if(u===1){timer=0;if(shot){
 s.score[0]+= +s.goal;s.score[1]+= +s.ai;phase='result';s.msg=(s.goal?'GOAL!':'SAVED')+(s.ai?'  ·  BAY SCORE':'  ·  BAY MISS');tone(s.goal?850:125,.28);
 $('cards').replaceChildren(B(s.round===5?'Full time':'Next attack →',()=>{if(s.round===5)finish();else{s.round++;plan()}},'gold'))
 }else{link++;tone(420);if(link===order.length-1){if(M===0)shootPlan();else{phase='timing';$('meter').hidden=false;$('desc').textContent='Hit the green zone · Space or tap Shoot';$('cards').replaceChildren(B('Shoot!',timeAction,'gold'))}}}}
 }else if(phase==='timing'){aim=Math.sin(timer*4.2-1.57);$('pin').style.left=(50+aim*49)+'%'}
}
function ctrl(player){
 let k=x=>keys.has(x)||performance.now()<(taps[x]||0),two=player===1,x=+k('ArrowRight')-k('ArrowLeft'),y=+k('ArrowDown')-k('ArrowUp');
 return two?{x,y,j:k('Comma'),k:k('Period'),fast:k('ShiftRight')}:{x:+k('KeyD')-k('KeyA')||(kind!=='local'?x:0),y:+k('KeyS')-k('KeyW')||(kind!=='local'?y:0),j:k('KeyJ'),k:k('KeyK'),fast:k('ShiftLeft')}
}
onkeydown=e=>{if(e.target.tagName==='INPUT')return;if(['ArrowUp','ArrowDown','ArrowLeft','ArrowRight','Space'].includes(e.code))e.preventDefault();keys.add(e.code);if(!e.repeat&&['KeyK','KeyJ','Comma','Period'].includes(e.code))taps[e.code]=performance.now()+90;if(!e.repeat&&e.code==='Space')timeAction()};
onkeyup=e=>keys.delete(e.code);onblur=()=>keys.clear();
for(let [label,key] of Object.entries({'←':'KeyA','↑':'KeyW','↓':'KeyS','→':'KeyD',J:'KeyJ',K:'KeyK'})){let b=B(label,()=>{});b.onpointerdown=e=>{b.setPointerCapture(e.pointerId);keys.add(key)};b.onlostpointercapture=()=>keys.delete(key);$('touch').append(b)}
function team(i){return i<0?-1:i<5?0:1}
function near(t,b,skip=-1){return s.p.slice(t*5,t*5+4).filter(p=>p.id!==skip).sort((a,c)=>dist(a,b)-dist(c,b))[0]}
function walk(p,dx,dy,v,dt){
 let d=Math.hypot(dx,dy);if(d<.01){p.run=0;return}
 let h=Math.min(v*dt,d)/d;p.x=clamp(p.x+h*dx,49,911);p.y=clamp(p.y+h*dy,89,461);
 if(Math.abs(dx)>.5)p.dir=Math.sign(dx);p.run+=v*dt*.09
}
function take(i){s.owner=i;s.active[team(i)]=i;s.age=0;s.release=0;s.last=-1;tone(280,.05)}
function kick(p,tx,ty,v){
 let b=s.ball,d=Math.hypot(tx-p.x,ty-p.y)||1;
 Object.assign(b,{x:p.x,y:p.y,vx:v*(tx-p.x)/d,vy:v*(ty-p.y)/d});
 s.last=p.id;s.owner=-1;s.release=.21;p.cd=.32;tone(v>550?160:380)
}
function arcade(dt){
 if(s.pause>0){s.pause-=dt;if(s.pause<=0)lineUp(s.next);return}
 s.clock-=dt;if(s.clock<=0){s.clock=0;finish();return}
 let b=s.ball,P=s.p;s.age+=dt;s.release-=dt;
 for(let t=0;t<2;t++){
 let ai=t===1&&kind==='cpu',dir=t?-1:1,I=t?(kind==='net'?remote:ctrl(1)):ctrl(0),own=team(s.owner)===t;
 if(ai||own)s.active[t]=own?s.owner:near(t,b).id;
 let j=!!I.j&&!held.has('j'+t),k=!!I.k&&!held.has('k'+t);
 for(let a of ['j','k'])if(I[a])held.add(a+t);else held.delete(a+t);
 if(!own&&j)s.active[t]=near(t,b,s.active[t]).id;
 for(let p of P.slice(5*t,5*t+5)){
 p.cd-=dt;
 if(p.id%5===4){walk(p,0,clamp(b.y,230,320)-p.y,86,dt);continue}
 let active=s.active[t]===p.id;
 if(active&&!ai)walk(p,(I.x||0)*400,(I.y||0)*400,I.fast?246:191,dt);
 else if(active&&own)walk(p,60-p.x,275+52*Math.sin(s.clock*2)-p.y,146,dt);
 else if(active)walk(p,b.x-p.x,b.y-p.y,151,dt);
 else{
 let lane=[0,-123,125,32][p.id%5],tx=clamp(p.hx+(b.x-480)*.59+dir*(own?96:-12),98,862);
 walk(p,tx-p.x,clamp(275+lane+(b.y-275)*.32,96,451)-p.y,133,dt)
 }
 if(!active||p.cd>0)continue;
 if(p.id===s.owner){
 if(k||ai&&p.x<335&&s.age>.37)kick(p,t?24:936,275+(ai?Math.sign(275-P[4].y||1)*44:(I.y||0)*47),670);
 else if(j||ai&&s.age>1.5){
 let target=P.slice(t*5,t*5+4).filter(q=>q!==p).map(q=>({q,w:((q.x-p.x)*(I.x||dir)+(q.y-p.y)*(I.y||0))/Math.max(1,dist(p,q))-.001*dist(p,q)})).sort((a,b)=>b.w-a.w)[0].q;
 kick(p,target.x,target.y,490)
 }
 }else if(s.owner>=0&&team(s.owner)!==t&&(k||ai&&dist(p,b)<29)&&s.age>.25){
 p.cd=.45;if(dist(p,P[s.owner])<52){P[s.owner].cd=.64;take(p.id);tone(110)}
 }
 }
 }
 if(s.owner>=0){let p=P[s.owner];b.x=p.x+(s.owner<5?13:-13);b.y=p.y+2;return}
 b.x+=b.vx*dt;b.y+=b.vy*dt;b.vx*=1-dt*.72;b.vy*=1-dt*.72;
 if(b.y<82||b.y>468){b.vy*=-.75;b.y=clamp(b.y,82,468)}
 if(b.x<40||b.x>920){
 if(Math.abs(b.y-275)<59){let t=b.x<40?1:0;s.score[t]++;s.pause=1.35;s.next=1-t;s.msg=(t?'BAY':'DIM')+'  ·  GOAL!';tone(880,.35);return}
 b.vx*=-.72;b.x=clamp(b.x,40,920)
 }
 for(let p of P){
 if(p.id===s.last&&s.release>0||p.cd>0||dist(p,b)>(p.id%5===4?20:15))continue;
 if(p.id%5===4){let q=near(team(p.id),p);kick(p,q.x,q.y,395)}
 else take(p.id);break
 }
}
let session=0;
function disconnect(){session++;conn?.close();peer?.destroy();peer=null;conn=null;joiner=false}
function joinForm(code=''){
 let i=document.createElement('input');i.maxLength=8;i.placeholder='Room code';i.value=code;
 menu('Join a friend',i,B('Connect',()=>{if(/^[a-f0-9]{8}$/i.test(i.value.trim()))online(i.value.trim().toUpperCase());else $('network').textContent='Enter 8 letters or digits.'},'gold'),B('Back',()=>mode(1)))
}
function netFail(msg){disconnect();phase='idle';$('touch').hidden=true;menu(msg,B('Back to Arcade',()=>mode(1)))}
async function online(code){
 disconnect();let epoch=session;joiner=!!code;kind='net';phase='wait';menu('Connecting…',B('Cancel',()=>mode(1)));
 let timeout=setTimeout(()=>{if(session===epoch&&phase==='wait')netFail('Connection timed out')},20000);
 if(!window.Peer){
 try{await new Promise((yes,no)=>{let script=document.createElement('script');script.onload=yes;script.onerror=no;script.src='peerjs.min.js';document.head.append(script)})}catch{if(epoch===session)netFail('Peer service unavailable');return}
 }
 if(session!==epoch)return;
 let id=code||crypto.getRandomValues(new Uint32Array(1))[0].toString(16).padStart(8,'0').toUpperCase(),prefix='volleyo-north-01-';
 peer=new Peer(joiner?'':prefix+id);
 function wire(ch){
 if(conn){ch.close();return}conn=ch;
 ch.on('open',()=>{if(epoch!==session)return;clearTimeout(timeout);start('net');if(joiner)phase='sync'});
 ch.on('data',data=>{
 if(epoch!==session||!data||typeof data!=='object')return;
 lastMsg=performance.now();
 if(phase==='done')return;
 if(joiner&&Array.isArray(data.p)&&data.p.length===10&&data.ball&&data.score){
 s=data;phase='run';if(s.over)finish()
 }else if(!joiner)remote={x:Math.sign(+data.x)||0,y:Math.sign(+data.y)||0,j:!!data.j,k:!!data.k,fast:!!data.fast}
 });
 ch.on('close',()=>{if(epoch===session&&phase!=='done')netFail('Friend disconnected')})
 }
 peer.on('error',err=>{if(epoch===session&&phase!=='done')netFail(err.type==='peer-unavailable'?'Room not found':'Network unavailable')});
 peer.on('connection',ch=>{if(!joiner&&session===epoch)wire(ch);else ch.close()});
 peer.on('open',()=>{if(epoch!==session)return;if(joiner)wire(peer.connect(prefix+id,{serialization:'json'}));else{
 clearTimeout(timeout);menu('Room · '+id,B('Copy invite',e=>copy(base()+'?room='+id,e.currentTarget),'gold'),B('Cancel',()=>mode(1)));
 $('network').textContent='Waiting for a friend · Match starts on connection'
 }})
}
function network(now){
 if(kind!=='net'||!conn?.open||phase==='done'&&now-lastMsg>2000)return;
 if(now-lastMsg>10000&&phase!=='done'){netFail('Connection lost');return}
 if(now-netTime>33){netTime=now;conn.send(joiner?ctrl(0):s)}
}
function rect(x,y,w,h,col){g.fillStyle=col;g.fillRect(Math.round(x),Math.round(y),w,h)}
function label(str,x,y,n,col=white){g.fillStyle=col;g.font='bold '+n+'px monospace';g.textAlign='center';g.fillText(str,x,y)}
function path(points,col,width=2){
 g.strokeStyle=col;g.lineWidth=width;g.beginPath();points.forEach(([x,y])=>g.lineTo(x,y));g.stroke()
}
function circle(x,y,r,col,fill=true){g.beginPath();g.arc(x,y,r,0,Math.PI*2);if(fill){g.fillStyle=col;g.fill()}else{g.strokeStyle=col;g.stroke()}}
function pitch(){
 rect(0,0,960,510,ink);let seed=422;function rand(){seed=seed*16807%2147483647;return seed/2147483647}
 for(let y=0;y<56;y+=8)for(let x=0;x<960;x+=7){
 rect(x,y,5,4,['#f0b172','#c98b65','#ffd392','#935546'][Math.floor(rand()*4)]);
 rect(x-1,y+4,7,4,[ink,white,x<480?gold:blue,'#17294b','#485383'][Math.floor(rand()*5)])}
 for(let i=0;i<12;i++){rect(i*80,56,79,14,i%2?'#283658':'#edd18a');label('VOLLEYO',i*80+40,67,10,i%2?white:ink)}
 for(let j=0;j<14;j++)rect(j*69,70,69,412,j%2?'#449952':'#4ea554');
 for(let i=0;i<6000;i++)rect(rand()*960,71+rand()*410,rand()*5+1,2,rand()>.5?'#21694825':'#ecf59c24');
 let w='#e2f7bc';g.lineWidth=3;g.strokeStyle=w;g.strokeRect(40,82,880,386);path([[480,82],[480,468]],w,3);circle(480,275,72,w,false);circle(480,275,4,w);
 for(let i of [0,1]){
 g.save();if(i){g.translate(960,0);g.scale(-1,1)}
 g.strokeStyle=w;g.strokeRect(40,154,132,242);g.strokeRect(40,205,52,140);circle(134,275,3,w);
 rect(8,216,32,118,'#13273c88');for(let x=9;x<40;x+=6)rect(x,216,1,118,white);for(let y=216;y<335;y+=6)rect(8,y,32,1,white);g.strokeStyle=white;g.strokeRect(8,216,32,118);
 for(let y of [82,468]){rect(39,y-18,2,19,ink);rect(41,y-18,12,8,i?blue:gold)}g.restore()}
 rect(0,482,960,28,'#243659');label('NORTH STAND    ✦    ULSTEINVIK    ✦    NORTH STAND',480,501,13,'#afc0dc')
}
pitch();const bg=document.createElement('canvas');bg.width=960;bg.height=510;bg.getContext('2d').drawImage(c,0,0);
function drawPlayer(p){
 let i=p.id,t=team(i),keeper=i%5===4,col=keeper?(t?'#ed77ed':'#69f8b6'):t?'#4278fa':gold,
 skin=['#bc724e','#efbb88','#9f583e','#ffc890','#d88958'][i%5],hair=['#402937','#231f36','#312537','#e9a542','#542c25'][i%5],step=Math.round(Math.sin(p.run)*3);
 let selected=M===1?s.active[t]===i:order.includes(i);
 g.save();g.translate(Math.round(p.x),Math.round(p.y));g.scale(p.dir*2,2);
 rect(-8,-2,16,3,'#10383e75');
 if(selected){let a=t?'#abddff':gold;rect(-8,1,16,1,a);rect(-9,-1,2,3,a);rect(7,-1,2,3,a);for(let k=0;k<4;k++)rect(-4+k,-31+k,8-2*k,1,a)}
 for(let h of [-1,1]){let x=h*(3+step);rect(x-2,-7,4,7,ink);rect(x-1,-5,2,3,col);rect(x-1,-2,5,2,ink);rect(x+1,-2,2,1,white)}
 g.translate(0,-Math.abs(step)*.35);
 rect(-5,-15,10,10,ink);rect(-4,-14,8,7,col);rect(-4,-7,8,2,t?white:ink);
 for(let h of [-1,1]){let y=-13+h*step*.6;rect(h*5-2,y,4,6,ink);rect(h*5-1,y+1,2,2,col);rect(h*5-1,y+3,2,2,skin)}
 if(!t&&!keeper)for(let j=0;j<7;j++)rect(2-j,-14+j,2,1,ink);
 rect(-5,-24,11,10,ink);rect(-6,-22,13,6,ink);rect(-4,-22,10,7,skin);rect(-3,-22,8,5,'#ffe2ae45');
 rect(-5,-24,10,4,hair);rect(-3,-25,6,2,hair);rect(-6,-22,4,5,hair);rect(-4,-24,6,1,'#ffffff40');rect(2,-19,1,2,ink);rect(5,-19,1,2,ink);rect(1,-20,2,1,ink);
 if(i%5===3)rect(-8,-24,4,4,hair);if(i%5===0)rect(-3,-16,8,2,hair);
 g.restore();
 if(M!==1&&i<4){let txt=(selected?(order.indexOf(i)+1)+' ':'')+names[i];rect(p.x-34,p.y+6,68,18,selected?gold:ink);label(txt,p.x,p.y+20,14,selected?ink:white)}
}
function draw(){
 g.drawImage(bg,0,0);rect(272,6,416,42,ink);rect(272,47,416,3,gold);
 label('DIM',337,34,24,gold);label(s.score.join(' – '),439,34,24);label('BAY',542,34,24,'#9acbff');label(M===1?Math.ceil(s.clock)+'s':s.round+' / 5',630,33,20);
 if(M!==1&&order.length){g.setLineDash([10,8]);path([...order.map(i=>[s.p[i].x,s.p[i].y-9]),[916,275]],'#ffe4a6',4);g.setLineDash([])}
 for(let p of s.p)drawPlayer(p);
 let b=s.ball;circle(b.x,b.y,9,ink);circle(b.x,b.y,7,white);circle(b.x,b.y,3,ink);rect(b.x+3,b.y-6,3,2,ink);rect(b.x-6,b.y+2,3,3,ink);
 if(s.msg){rect(282,233,396,52,ink);label(s.msg,480,268,25,gold)}
}
c.onclick=e=>{if(phase==='timing'){timeAction();return}if(phase!=='plan')return;let r=c.getBoundingClientRect(),pt={x:e.offsetX*960/r.width,y:e.offsetY*510/r.height+17},q=near(0,pt);if(dist(q,pt)<44)$('cards').children[q.id].click()};
let params=new URLSearchParams(location.search),invite=params.get('room');mode(({a:0,b:1,c:2})[params.get('mode')]??1);if(invite)joinForm(invite);
let last=performance.now();
function frame(now){
 let dt=Math.min(.08,(now-last)/1000);last=now;
 if(phase==='run'&&!joiner){while(dt>0&&phase==='run'){let f=Math.min(dt,1/120);arcade(f);dt-=f}}
 else if(M!==1)tactics(dt);
 network(now);draw();requestAnimationFrame(frame)
}
requestAnimationFrame(frame)
