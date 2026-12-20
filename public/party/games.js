window.Games=(()=>{
const icons={trust:'🤝',draw:'🎨',sheep:'🐑',ice:'🧊',pot:'💰',pump:'🎈',quote:'🎭',run:'🏃',last:'👑'};
const ink=['#251638','#ef4762','#1085ea','#ffa516','#08b888'];
const seconds=g=>g.vote?22:({draw:50,quote:35,last:12,run:32,pump:30,ice:25})[g.id]||20;
const menu=()=>'<h2>Quick play</h2><p>Practise against bots. Coins stay in practice.</p><div class="mgMenu">'+Object.entries(Mini.names).map(([id,n])=>`<button class="btn" data-act="try" data-id="${id}">${icons[id]} ${n}</button>`).join('')+'</div>';
const news=v=>v.partyLog?.length?`<details class="mgNews"><summary>Party highlights · ${esc(v.partyLog.at(-1))}</summary>${v.partyLog.slice(0,-1).reverse().map(n=>'<p>'+esc(n)+'</p>').join('')}</details>`:'';
const choices=arr=>'<div class="mgGrid">'+arr.map((x,j)=>x?`<button class="btn" data-move="${j}">${x}</button>`:'').join('')+'</div>';
function badge(lines){
 if(!lines)return '';
 return '<svg viewBox="0 0 240 240" class="mgBadge">'+lines.map(l=>'<polyline stroke="'+ink[l[0]]+'" fill="none" stroke-width="8" stroke-linecap="round" stroke-linejoin="round" points="'+l.slice(1).map(Number).join(' ')+'"/>').join('')+'</svg>'
}
const pitch=inside=>`<svg viewBox="0 0 320 250" class="mgPitch"><path d="M0 10H320M0 75H320M0 140H320M0 205H320" stroke="#fff" opacity=".09" stroke-width="32"/><g stroke="white" opacity=".65" stroke-width="2" fill="none"><path d="M10 250V10H310V250M10 125H310M82 10V65H238V10"/><circle cx="160" cy="125" r="32"/></g>${inside}</svg>`;
const ball='<circle r="13" fill="white" stroke="#181329" stroke-width="2"/><path d="M0 -7L7 -2L4 6H-4L-7 -2Z M-4 -12H4L0 -9Z M-12 0L-8 4L-10 7Z M12 0L8 4L10 7Z"/>';
function task(v){
 const g=v.mini,{id,seed,vote}=g;
 if(v.waiting)return avatar(v.me,'happy')+'<p>'+(g.alive.includes(v.me)?'Locked in':'You’re out · Watch the shootout')+' · '+v.managers.filter(m=>m.ready).length+' / '+v.managers.length+' ready</p>';
 switch(id){
 case 'sheep':{
 const [q,...a]=Mini.sheep[seed%Mini.sheep.length];return '<p>Match the largest group for 2 coins. You need at least one match.</p><h3>'+q+'</h3>'+choices(a)}
 case 'pot':return '<p>Secretly claim up to 3 coins. If the total goes over the pot, everyone gets zero.</p><h3>💰 '+v.managers.length*2+' coins in the pot</h3>'+choices(['Pass','1 coin','2 coins','3 coins']);
 case 'last':return '<p>Pick a corner the keeper won’t cover. A save knocks you out. Last club or survivors after five kicks get 2 coins.</p><h3>Kick '+g.round+' / 5 · '+g.alive.length+' left</h3><div class="mgGoal">🧤</div>'+choices(Mini.lanes)+g.log.map(esc).join(' &nbsp; ');
 case 'quote':return vote?'<p>Who gave this excuse? Guess right for 2 coins.</p><h3>“'+esc(g.quote)+'”</h3>'+choices(v.managers.map((m,i)=>i===v.me?null:avatar(i)+esc(m.name))):
 '<p>You lost 5–0. What do you tell the press? Your friends will guess who said it.</p><form><input maxlength="72" placeholder="The grass was too green…" aria-label="Your excuse" required><button class="action">Send anonymously</button></form>';
 case 'draw':return vote?'<p>Pick your favourite badge. Top vote earns 2 coins, other badges with votes earn 1.</p>'+choices(g.gallery.map((a,i)=>a?badge(a)+' #'+(i+1):null)):
 '<p>Design a club badge featuring '+['a rocket','a lion','a crown','a boot','a lightning bolt'][seed%5]+'. The room votes anonymously.</p><canvas width="240" height="240"></canvas><div class="mgTools">'+ink.map((c,i)=>'<button aria-label="Ink '+(i+1)+'" style="background:'+c+'" data-ink="'+i+'"></button>').join('')+'<button class="btn" id="undo">Undo</button></div><button class="action" disabled id="send">Enter badge</button>';
 case 'ice':{
 const {tx,ty}=Mini.ice([0,0],seed);
 return '<p>Tap the ice to aim. The ball slides 25% past your mark. Land on the bullseye.</p>'+pitch(`<g transform="translate(${tx} ${ty})"><circle r="39" fill="#ed406a"/><circle r="26" fill="white"/><circle r="13" fill="#ed406a"/></g><path id="aim" stroke="#241744" stroke-dasharray="4 4" stroke-width="3"/><g id="ball" transform="translate(160 225)">${ball}</g>`)+ '<button class="action" id="send" disabled>Shoot</button>'}
 case 'pump':return '<p>Stop at 90 for maximum pressure. Above 90 pops the ball for zero. Three attempts in 12 seconds.</p><div class="mgBall">'+pitch('<g id="ball" transform="translate(160 125) scale(5)">'+ball+'</g>')+'</div><meter min="0" max="100" high="90" optimum="85"></meter><output>0 / 3</output><button class="action" id="send">Start</button>';
 case 'run':return '<p>Dodge the red stewards. Use ← → or tap a lane. Each gate earns 10 points, gold adds 3.</p><div class="mgTrack">'+pitch('<path d="M110 10V250M210 10V250" stroke="white" stroke-dasharray="6 5"/><g id="gate"></g>')+'<div id="runner">'+avatar(v.me,'win',true)+'</div></div><output>12 gates</output><button class="action" id="send">Start</button><div id="lanes" hidden>'+choices(Mini.lanes)+'</div>'
 }
}
function results(v){
 const {result:r}=v.mini;
 return '<h3>'+esc(r.headline)+'</h3>'+(r.quotes?'<p>Your mystery quote came from '+esc(v.managers[r.authors[v.me]].name)+'</p>':'')+'<div class="mgResults">'+v.managers.map((m,i)=>`<div style="border-color:${color(i)}">${avatar(i,r.pay[i]?'win':'lose')}<b>${esc(m.name)}</b>${r.badges?badge(r.badges[i]):''}${r.quotes?'<small>“'+esc(r.quotes[i])+'”</small>':''}<span>${esc(r.rows[i])}</span><strong>+${Number(r.pay[i])} 🪙</strong></div>`).join('')+'</div>'+
 (v.practice?'<button class="action" data-act="exit">Finish practice</button>':v.host?'<button class="action" data-act="next">'+(Mini.names[v.upcoming]|| (v.week===20?'Winter auction':'Next block'))+' ›</button>':'Waiting for host…')
}
function show(v){
 const g=v.mini;
 return `<section class="mg mg-${esc(g.id)}"><div class="kicker">${v.practice?'Quick play':'Party break · Week '+v.week} &nbsp; / &nbsp; ${v.managers[v.me].coins} coins</div><h2 class="big">${icons[g.id]} ${Mini.names[g.id]}</h2>${g.result?results(v):task(v)}${!g.result&&!v.waiting&&['pump','ice','run'].includes(g.id)?'<small>Score to earn 1 coin · Top positive score earns 2</small>':''}</section>`
}
function mount(v){
 const root=document.querySelector('.mg'),$=s=>root.querySelector(s),g=v.mini,{seed,id}=g;
 const submit=x=>{if(root.isConnected)Room.act('mini',x)};
 const send=$('#send'),out=$('output');
 let lane=1;
 root.onclick=e=>{
  const b=e.target.closest('[data-move]');if(!b)return;
  if(id==='run')lane=+b.dataset.move;else submit(+b.dataset.move)
 };
 if($('form'))$('form').onsubmit=e=>{e.preventDefault();const x=Mini.trim($('input').value);if(x)submit(x);else $('input').value=''};
 if($('canvas')){
  const c=$('canvas'),ctx=c.getContext('2d'),lines=[];
  let col=0,pen=null;
  const draw=()=>{
   ctx.clearRect(0,0,240,240);ctx.lineWidth=8;ctx.lineCap=ctx.lineJoin='round';
   for(const l of lines){ctx.strokeStyle=ink[l[0]];ctx.beginPath();for(let j=1;j<l.length;j+=2)ctx.lineTo(l[j],l[j+1]);ctx.stroke()}
   send.disabled=!lines.length
  };
  const pens=root.querySelectorAll('[data-ink]');
  pens.forEach((b,i)=>b.onclick=()=>{pens[col].classList.remove('chosen');col=i;b.classList.add('chosen')});pens[0].click();
  c.onpointerdown=e=>{
   if(pen!==null||lines.length>=32||lines.flat().length>1194)return;
   c.setPointerCapture(e.pointerId);pen=e.pointerId;lines.push([col]);c.onpointermove(e)
  };
  c.onpointermove=e=>{
   if(pen!==e.pointerId)return;
   const l=lines.at(-1),r=c.getBoundingClientRect(),clamp=n=>Math.min(240,Math.max(0,Math.round(n*240/r.width))),x=clamp(e.clientX-r.left),y=clamp(e.clientY-r.top);
   if(l.length===1)l.push(x,y);
   if(l.length>3&&Math.hypot(x-l.at(-2),y-l.at(-1))<3)return;
   if(l.length>=161||lines.flat().length>1198)l.splice(-2);
   l.push(x,y);draw()
  };
  c.onlostpointercapture=()=>pen=null;$('#undo').onclick=()=>{pen=null;lines.pop();draw()};send.onclick=()=>submit(lines)
 }
 if(id==='ice'){
  let aim;
  $('.mgPitch').onclick=e=>{
   if(send.hidden)return;
   const r=$('.mgPitch').getBoundingClientRect();
   aim=[Math.round((e.clientX-r.left)*320/r.width),Math.min(225,Math.round((e.clientY-r.top)*250/r.height))];
   $('#aim').setAttribute('d','M160 225L'+aim.join(' '));send.disabled=false
  };
  send.onclick=()=>{
   send.hidden=true;
   const {x,y}=Mini.ice(aim,seed);
   $('#ball').animate([{transform:'translate(160px,225px)'},{transform:'translate('+x+'px,'+y+'px)'}],{duration:850,easing:'ease-out',fill:'forwards'});
   setTimeout(()=>submit(aim),1050)
  }
 }
 if(id!=='pump'&&id!=='run')return;
 send.onclick=()=>{
  const start=performance.now(),moves=[];
  let elapsed=0,ended=false;
  function end(){
   ended=true;send.hidden=true;out.textContent=Mini.points(id,moves,seed)+' pts';
   setTimeout(()=>submit(moves),550)
  }
  if(id==='pump'){
   send.textContent='Lock pressure';
   send.onclick=()=>{
    if(ended||elapsed-(moves.at(-1)??-200)<160)return;
    moves.push(elapsed);
    out.textContent=moves.map(t=>Mini.gauge(seed,t)>90?'POP!':Mini.gauge(seed,t)).join('  ·  ');
    if(moves.length===3)end()
   }
  }else{
   send.hidden=true;$('#lanes').hidden=false;
   root.tabIndex=-1;root.focus({preventScroll:true});
   root.onkeydown=e=>{
    if(e.key==='ArrowLeft'||e.key==='ArrowRight'){e.preventDefault();lane=Math.max(0,Math.min(2,lane+(e.key==='ArrowLeft'?-1:1)))}
   }
  }
  function frame(){
   if(!root.isConnected||ended)return;
   elapsed=Math.max(0,Math.floor(performance.now()-start));
   if(id==='pump'){
    if(elapsed>=12000){while(moves.length<3)moves.push(null);return end()}
    const a=Mini.gauge(seed,elapsed);
    $('meter').value=a;$('#ball').setAttribute('transform','translate(160 125) scale('+(2+a*.07)+')');
    send.textContent='Lock · '+a+' / 90'
   }else{
    const t=elapsed/920,j=Math.floor(t);
    while(moves.length<j){
     moves.push(lane);
     if(moves.length===12||lane===Mini.events(seed,moves.length-1)[0])return end()
    }
    const [red,gold]=Mini.events(seed,j),gate=$('#gate');
    if(gate.dataset.g!==String(j)){
     gate.dataset.g=j;
     gate.innerHTML='<rect x="'+(red*100+25)+'" y="-17" width="70" height="34" rx="6" fill="#f54257" stroke="#21142f" stroke-width="3"/><text x="'+(red*100+60)+'" y="6" text-anchor="middle" fill="white">STOP</text>'+(gold!==red?'<circle cx="'+(gold*100+60)+'" r="12" fill="#ffcc25" stroke="#fff5aa" stroke-width="4"/>':'')
    }
    gate.setAttribute('transform','translate(0 '+(200*(t-j))+')');
    $('#runner').style.left=(60+lane*100)/3.2+'%';out.textContent='Gate '+(j+1)+' / 12'
   }
   requestAnimationFrame(frame)
  }
  frame()
 }
}
return {menu,news,seconds,show,mount}
})();
