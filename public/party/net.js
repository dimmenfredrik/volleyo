// One authoritative Classic engine in the host tab. Guests only receive their own view.
window.Room = (() => {
  'use strict';
  const idPrefix = 'volleyo-party-v2-', alphabet = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
  const local = new URLSearchParams(location.search).get('local') === '1';
  const clean = n => typeof n === 'string' ? n.normalize().replace(/[^\p{L}\p{N} ._-]/gu,'').trim().replace(/ +/g,' ').slice(0,12) : '';
  const rand = () => crypto.getRandomValues(new Uint32Array(1))[0];
  const token = () => Array.from(crypto.getRandomValues(new Uint8Array(16)), n => n.toString(16).padStart(2,'0')).join('');
  const validReaction = n => Number.isInteger(n) && n>=0 && n<4;
  const indexIn = (n,length) => Number.isInteger(n) && n>=0 && n<length;
  const validLook = look => look && indexIn(look.type,8) && indexIn(look.color,8) && indexIn(look.hat,6);
  // The host reserves colors by seat, including any disconnected players.
  function assignLook(request,occupied,index,previous) {
    const palette = [0,1,2,3,4,5,6,7];
    const free = color => !occupied.some(look=>look.color===color);
    const fallback = previous || {type:index,color:index,hat:0};
    const {type,color,hat} = validLook(request) ? request : fallback;
    return {type,color:free(color)?color:free(fallback.color)?fallback.color:palette.find(free),hat};
  }
  const notify = info => window.onRoom?.(info);
  const showReaction = (i,n) => window.onReact?.(i,n);
  let room;
  function reset() {
    const prev = room;
    room = {mode:'idle',host:false,online:false,busy:false,code:'',index:0,names:[],error:'',view:null,disconnected:[],
      peer:null,seats:[],conn:null,state:null,timer:0,last:[],turn:0,looks:[],enabled:true};
    if (prev) {
      clearTimeout(prev.timer);
      try { prev.peer?.destroy(); } catch {}
    }
    return room;
  }
  reset();
  function publish() {
    const {mode,host,code,names,index,view,error,online,busy,disconnected,looks,enabled} = room;
    notify({mode,host,code,names:names.slice(),index,view,error,online,busy,disconnected:disconnected.slice(),
      looks:looks.map(look=>({...look})),enabled});
  }
  function leave() { reset(); publish(); }
  function fail(msg) { reset().error = msg; publish(); }
  function send(c,msg) {
    if(!c?.open)return;
    try { c.send(msg); } catch { try { c.close(); } catch {} }
  }
  function sync() {
    const r = room;
    r.looks = r.seats.map(s=>s.look);
    r.disconnected = [];
    r.names = r.seats.map((s,i) => {
      if(i && !s.conn)r.disconnected.push(i);
      return s.name;
    });
    if (r.state) {
      for(let i=r.looks.length;i<r.state.managers.length;i++) {
        const type = [i,0,1,2,3,4,5,6,7].find(n=>!r.looks.some(l=>l.type===n));
        r.looks.push(assignLook({type,color:type,hat:0},r.looks,i));
      }
      for(const i of r.disconnected) {
        if(!r.state.managers[i].ready && ['draft','captain','auction','upgrade','trust'].includes(r.state.phase))
          Engine.act(r.state,0,'pass',i);
      }
      r.view = Engine.view(r.state,0);
      r.turn = r.state.turn;
    }
    r.seats.forEach((s,i) => {
      if (s.conn) send(s.conn,{type:'view',index:i,names:r.names,turn:r.turn,game:r.round,looks:r.looks,enabled:r.enabled,
        disconnected:r.disconnected,view:r.state ? Engine.view(r.state,i) : null});
    });
    publish();
  }
  function updateLook(i,look) {
    const r=room;
    if(!r.host || r.mode!=='lobby' || !validLook(look))return;
    const seat=r.seats[i],others=r.seats.filter(s=>s!==seat).map(s=>s.look);
    seat.look=assignLook(look,others,i,seat.look);
    sync();
  }
  function style(look) {
    if(room.mode!=='lobby' || !validLook(look))return;
    if(room.host)updateLook(0,look);
    else send(room.conn,{type:'style',look});
  }
  function toggle(enabled) {
    if(!room.host || room.mode!=='lobby' || typeof enabled!=='boolean')return;
    room.enabled=enabled;
    sync();
  }
  function begin() {
    const r = room;
    r.seats = r.seats.filter((s,i)=>!i || s.conn);
    r.round = rand();
    r.state = Engine.start(r.seats.map(s=>s.name),rand() || 1,r.enabled);
    r.mode = 'game';
    sync();
  }
  function start() { if(room.host && room.mode==='lobby') begin(); }
  function rematch() { if(room.host && room.state?.phase==='final') begin(); }
  function solo(name,look,enabled=true) {
    const r = reset();
    r.host = true;
    r.enabled = enabled!==false;
    r.seats = [{name:clean(name)||'Coach',look:assignLook(look,[],0)}];
    begin();
  }
  function commit(i,action,value) {
    const s = room.state;
    if(!s)return;
    if(action==='pick') {
      if(!Number.isInteger(value)||value<0||value>2||!['captain','draft','upgrade'].includes(s.phase))return;
    } else if(action==='bid') {
      if(!Number.isInteger(value)||value<0||value>13||s.phase!=='auction')return;
    } else if(action==='trust') {
      if(!indexIn(value,2)||s.phase!=='trust')return;
    } else if(i!==0 || !['next','auto'].includes(action))return;
    if(Engine.act(s,i,action,value))sync();
  }
  function act(action,value) {
    const r = room;
    if(r.mode!=='game')return;
    if(r.host)commit(0,action,value);
    else if(action==='pick'||action==='bid'||action==='trust')send(r.conn,{type:'action',action,value,turn:r.turn,game:r.round});
  }
  function broadcastReaction(i,n) {
    if(!validReaction(n))return;
    const now = Date.now();
    if(now-(room.last[i]||0)<500)return;
    room.last[i] = now;
    room.seats.forEach(s=>send(s.conn,{type:'react',index:i,n}));
    showReaction(i,n);
  }
  function react(n) {
    if(!validReaction(n)||room.mode==='idle')return;
    if(room.host)broadcastReaction(0,n);
    else send(room.conn,{type:'react',n});
  }
  function accept(r,c) {
    if(room!==r)return c.close();
    let seat = null, done = false;
    const timeout = setTimeout(()=>{if(!seat && !done)c.close();},12000);
    function disconnect() {
      clearTimeout(timeout);
      done = true;
      if(room!==r||!seat||seat.conn!==c)return;
      seat.conn = null;
      if(!r.state)r.seats = r.seats.filter(s=>s!==seat);
      sync();
    }
    function reject(reason) {
      done = true;
      clearTimeout(timeout);
      send(c,{type:'reject',reason});
      setTimeout(()=>c.close(),500);
    }
    c.on('close',disconnect);
    c.on('error',disconnect);
    c.on('data',m=>{
      if(done||room!==r||!m||typeof m!=='object')return;
      if(!seat) {
        if(m.type!=='hello')return;
        clearTimeout(timeout);
        if(r.state) {
          seat = r.seats.find(s=>!s.conn && s.key && s.key===m.key);
          if(!seat)return reject('started');
          seat.conn = c;
        } else {
          if(r.seats.length>=8)return reject('full');
          const base = clean(m.name)||'Friend';
          let name = base;
          for(let k=2;r.seats.some(s=>s.name.toLowerCase()===name.toLowerCase());k++)
            name = base.slice(0,10)+' '+k;
          seat = {name,conn:c,key:token(),look:assignLook(m.look,r.looks,r.seats.length)};
          r.seats.push(seat);
        }
        send(c,{type:'seat',key:seat.key});
        sync();
        return;
      }
      const i = r.seats.indexOf(seat);
      if(i<=0)return;
      if(m.type==='style')updateLook(i,m.look);
      if(m.type==='react')broadcastReaction(i,m.n);
      if(m.type==='action' && r.round===m.game && r.turn===m.turn)commit(i,m.action,m.value);
    });
  }
  function connect(r,name,look) {
    const c = r.peer.connect(idPrefix+r.code,{reliable:true,serialization:'binary'});
    if(!c)return fail('Could not reach the room.');
    r.conn = c;
    const keyName = idPrefix+r.code;
    c.on('open',()=>{
      if(room!==r)return;
      let key = '';
      try { key = sessionStorage.getItem(keyName); } catch {}
      send(c,{type:'hello',name,key,look});
    });
    c.on('data',m=>{
      if(room!==r||!m)return;
      if(m.type==='reject')return fail(m.reason==='full'?'Room full. Up to eight friends can play.':'Already playing. Rejoin from your original tab.');
      if(m.type==='seat' && typeof m.key==='string' && m.key.length===32) {
        try { sessionStorage.setItem(keyName,m.key); } catch {}
      }
      if(m.type==='view' && Array.isArray(m.names) && m.names.length<=8 && Number.isInteger(m.index) && m.index>0 && m.index<m.names.length) {
        if(m.view && (typeof m.view!=='object'||!Array.isArray(m.view.managers)||m.view.managers.length>8||m.view.me!==m.index))return;
        if(typeof m.enabled!=='boolean' || !Array.isArray(m.looks) || !Array.isArray(m.disconnected) ||
          m.looks.length!==(m.view?m.view.managers.length:m.names.length) || m.looks.length<m.names.length ||
          !m.looks.every(validLook) || new Set(m.looks.map(l=>l.color)).size!==m.looks.length)return fail('Invalid room roster.');
        if(m.view) {
          const safe=x=>typeof x==='string'? !x.includes('<'):!x||typeof x!=='object'||Object.values(x).every(safe);
          if(!safe(m.view))return fail('Invalid room data.');
        }
        clearTimeout(r.timer);
        Object.assign(r,{mode:m.view?'game':'lobby',busy:false,index:m.index,turn:m.turn,round:m.game,
          names:m.names.map(clean),disconnected:m.disconnected,view:m.view,enabled:m.enabled,
          looks:m.looks.map(({type,color,hat})=>({type,color,hat}))});
        publish();
      }
      if(m.type==='react' && Number.isInteger(m.index) && m.index>=0 && m.index<r.names.length && validReaction(m.n))
        showReaction(m.index,m.n);
    });
    const lost = ()=>{if(room===r)fail('Host disconnected. If the room is open, rejoin '+r.code+' in this tab.');};
    c.on('close',lost);
    c.on('error',lost);
  }
  function open(hosting,name,code,look,enabled=true) {
    const r = reset();
    r.enabled=enabled!==false;
    name = clean(name) || (hosting?'Host':'Friend');
    r.code = hosting ? Array.from({length:5},()=>alphabet[rand()%alphabet.length]).join('') :
      String(code||'').trim().toUpperCase();
    if(!/^[A-Z0-9]{5}$/.test(r.code))return fail('Enter a five-character room code.');
    r.busy = true;
    publish();
    r.timer = setTimeout(()=>{if(room===r)fail('Connection timed out. Retry or play solo.');},18000);
    try {
      const id = hosting ? idPrefix+r.code : undefined;
      const peer = r.peer = local ? localPeer(id) : hosting ? new window.Peer(id) : new window.Peer();
      peer.on('open',()=>{
        if(room!==r||!r.busy)return;
        if(hosting) {
          clearTimeout(r.timer);
          Object.assign(r,{mode:'lobby',host:true,online:true,busy:false,seats:[{name,look:assignLook(look,[],0)}]});
          sync();
        } else {
          r.online = true;
          connect(r,name,look);
        }
      });
      peer.on('connection',c=>hosting && room===r && r.host ? accept(r,c) : c.close());
      peer.on('error',e=>{
        if(room!==r)return;
        if(r.busy || peer.destroyed)return fail(e.type==='peer-unavailable'?'Room not found. Check the code.':
          e.type==='unavailable-id'?'Code in use. Please host again.':'Room service unavailable. Try again or play solo.');
      });
      peer.on('disconnected',()=>{
        if(room!==r||peer.destroyed)return;
        if(r.busy)return fail('Could not reach the room service.');
        // Active WebRTC channels survive a signalling outage.
        try { peer.reconnect(); } catch {}
      });
    } catch { fail('Room service unavailable. Try again or play solo.'); }
  }
  // Test transport only. Open two tabs at the same origin with ?local=1.
  function localPeer(id='test-'+token()) {
    const channel = new BroadcastChannel('volleyo-party-test');
    const connections = new Map();
    let dead = false;
    function emitter(props={}) {
      const handlers = new Map();
      return Object.assign(props,{
        on(k,cb){ handlers.set(k,cb); return this; },
        emit(k,v){ if(!dead)handlers.get(k)?.(v); }
      });
    }
    function link(to) {
      const send = (kind,data)=>{if(!dead)channel.postMessage({kind,to,from:id,data});};
      const c = emitter({
        open:false,send(data){send('data',data);},signal:send,
        close(){ if(connections.delete(to)){ c.open=false;send('close');c.emit('close'); } }
      });
      connections.set(to,c);
      return c;
    }
    const p = emitter({
      connect(to){const c=link(to);c.signal('connect');return c;},
      destroy(){for(const c of connections.values())c.close();dead=true;channel.close();}
    });
    channel.onmessage = ({data:m})=>{
      if(m.to!==id||dead)return;
      const c = connections.get(m.from);
      if(m.kind==='connect') {
        const guest = link(m.from);
        guest.open=true;
        p.emit('connection',guest);
        if(guest.open)guest.signal('accept');
      } else if(c && m.kind==='accept') {c.open=true;c.emit('open');}
      else if(c && m.kind==='data')c.emit('data',m.data);
      else if(c && m.kind==='close'){connections.delete(m.from);c.open=false;c.emit('close');}
    };
    setTimeout(()=>p.emit('open',id),0);
    return p;
  }
  window.addEventListener('pagehide',()=>{ reset(); });
  window.addEventListener('pageshow',e=>{ if(e.persisted) publish(); });
  return {host:(name,look,enabled=true)=>open(true,name,null,look,enabled),join:(name,code,look)=>open(false,name,code,look),
    style,toggle,leave,start,act,solo,react,rematch};
})();
