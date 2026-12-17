// Shared lobby rules ported from the Academy playtest server.
const hex = n => Array.from(crypto.getRandomValues(new Uint8Array(n)), b => b.toString(16).padStart(2,'0')).join('');
function fixtures(round) {
  return [[0, round + 1], ...Array.from({length: 7}, (_, i) =>
    [1 + (round + i + 1) % 15, 1 + (round + 14 - i) % 15])];
}

function match(room, home, away) {
  const h = room.players.get(home)?.score;
  const a = room.players.get(away)?.score;
  let gf = h?.goals, ga = a?.goals;
  if (h && a) {
    // Pressure decides PvP. Adjust only conflicting goals for league points.
    if (h.pressure > a.pressure) gf = Math.max(gf, ga + 1);
    else if (h.pressure < a.pressure) ga = Math.max(ga, gf + 1);
    else gf = ga = Math.max(gf, ga);
  } else if (h || a) {
    // The final club (City) opens with two goals, all others one.
    gf ??= home === 15 ? 2 : 1;
    ga ??= away === 15 ? 2 : 1;
  } else {
    // Deterministic AI matches, independent of the friends' playing order.
    let seed = room.seed ^ Math.imul(room.round * 16 + home + 1, 0x9e3779b9);
    function goals(slot) {
      let total = 0;
      for (let i = 0; i < 6; i++) {
        seed = (Math.imul(seed, 1664525) + 1013904223) >>> 0;
        if (seed / 4294967296 < .15 + slot * .008) total++;
      }
      return total;
    }
    gf = goals(home);
    ga = goals(away);
  }
  return [home, away, gf, ga, h?.pressure ?? null, a?.pressure ?? null];
}

function advance(room, force = false) {
  const active = [...room.players.values()].filter(p => !p.left);
  if (!active.length || room.phase === 'end') return;
  if (room.phase === 'playing') {
    if (!force && active.some(p => !p.score)) return;
    for (const p of active) p.score ??= {pressure: 0, goals: 0};
    room.history.push(fixtures(room.round).map(([h, a]) => match(room, h, a)));
    room.phase = room.round === 14 ? 'end' : 'lobby';
    if (room.phase !== 'end') room.round++;
  } else {
    if (!force && active.some(p => !p.ready)) return;
    room.phase = room.phase === 'lobby' && room.round === 0 ? 'draft' : 'playing';
  }
  for (const p of active) {p.ready = false; p.score = null;}
}

function check(valid, message) {
  if (!valid) throw new Error(message);
}
function readClub(c,id,room) {
  if(!c) return null; // legacy test client
  const clean = value => {
    check(typeof value==='string' && /^[\p{L}\p{N} ._-]{1,20}$/u.test(value) && value.trim(), 'Invalid club name.');
    return value.trim();
  };
  const kit = k => {
    check(k && ['solid','stripes','sash','hoops','sleeves'].includes(k.pattern) &&
      [k.shirt,k.trim,k.shorts].every(v=>typeof v==='string' && /^#[a-f0-9]{6}$/i.test(v)), 'Invalid kit.');
    return {shirt:k.shirt,trim:k.trim,shorts:k.shorts,pattern:k.pattern};
  };
  const base=clean(c.name);
  const reserved=new Set(['academy',...[...room.players.values()].map(p=>p.club?.name.toLowerCase())]);
  let name=base, suffix=2;
  while(reserved.has(name.toLowerCase()))name=base.slice(0,17)+' '+suffix++;
  check(typeof c.short==='string' && /^[A-Z0-9]{1,3}$/.test(c.short),'Invalid short name.');
  return {name,short:c.short,home:kit(c.home),away:kit(c.away),gk:kit(c.gk)};
}
// Index counts mirror studioOptions in Eleven. Legacy clients only send style.
const outfitLimits = Object.entries({
  body:3, height:3, skin:5, face:3, eyes:4, brows:3, expression:3,
  hair:5, hairColor:6, beard:4, hat:5, top:4, coat:4, legs:4, shoes:3,
  glasses:3, watch:2, scarf:2, tie:2, earring:2, pose:5,
  hatColor:12, topColor:12, coatColor:12, legColor:12, shoeColor:12,
  accent:12, scarfColor:12, tieColor:12
});

function readOutfit(value) {
  if (value == null) return;
  const invalid = 'Invalid manager outfit.';
  check(typeof value === 'object' && !Array.isArray(value) &&
    Object.keys(value).length === outfitLimits.length, invalid);
  const outfit = {};
  for (const [key, count] of outfitLimits) {
    const n = value[key];
    check(Object.hasOwn(value, key) && Number.isInteger(n) && n >= 0 && n < count, invalid);
    outfit[key] = n;
  }
  return outfit;
}

function identity(data, id, now) {
  const limits = [6, 9, 8, 6, 4, 4, 4, 3, 6];
  const style = data.style ?? [1,2,1,0,0,0,0,0,0];
  check(Array.isArray(style) && style.length === limits.length &&
    style.every((n, i) => Number.isInteger(n) && n >= 0 && n < limits[i]), 'Invalid manager style.');
  const name = String(data.name ?? '').replace(/[^\p{L}\p{N} ._-]/gu, '').trim().slice(0, 16) || 'Coach';
  return {
    id, token: hex(24), name, style, outfit:readOutfit(data.outfit), last: now,
    x: .5 + [0, -.1, .1, -.2, .2][id % 5], y: .6 + Math.floor(id / 5) * .08,
    ready: false, score: null, left: false
  };
}

function handle(rooms, data, now) {
  const {action, phase, round} = data;
  let code = String(data.code ?? '').trim().toUpperCase();
  let room = rooms.get(code);
  if (action === 'create') {
    check(rooms.size < 500, 'Room limit reached.');
    check(/^[A-F0-9]{8}$/.test(code) && !rooms.has(code), 'Invalid room code.');
    const seed = Number.isSafeInteger(data.seed) ? data.seed >>> 0 : crypto.getRandomValues(new Uint32Array(1))[0];
    room = {code, seed, players:new Map(), host:0, phase:'lobby', round:0, history:[]};
  }
  check(room, 'Room not found.');
  let player;
  const members = [...room.players.values()];
  if (action === 'create' || action === 'join') {
    check(room.phase === 'lobby' && !room.round, 'Season already started.');
    check(room.players.size < 16, 'Room full.');
    let id = 0;
    while (room.players.has(id)) id++;
    player = identity(data, id, now);
    player.club=readClub(data.club,id,room);
    room.players.set(id, player);
    rooms.set(code, room);
  } else {
    player = members.find(p => p.token === data.token && !p.left);
    check(player, 'Invalid session.');
    player.last = now;
    if (now - room.players.get(room.host).last > 90000) room.host = player.id;
    switch (action) {
      case 'state': break;
      case 'move':
        check(Number.isFinite(data.x) && Number.isFinite(data.y), 'Invalid position.');
        player.x = Math.max(0, Math.min(1, data.x));
        player.y = Math.max(0, Math.min(1, data.y));
        break;
      case 'ready':
      case 'force':
        check(room.phase === phase && room.round === round && phase !== 'end', 'Round changed.');
        if (action === 'force') {
          check(player.id === room.host, 'Only the host can advance.');
          check(phase !== 'playing' || player.score, 'Finish your match first.');
        } else {
          check(phase !== 'playing' && typeof data.ready === 'boolean', 'Cannot ready now.');
          player.ready = data.ready;
        }
        advance(room, action === 'force');
        break;
      case 'score':
        check(room.phase === 'playing' && room.round === round, 'Match not active.');
        check(Number.isFinite(data.pressure) && data.pressure >= 0 &&
          Number.isSafeInteger(data.goals) && data.goals >= 0 && data.goals <= 100, 'Invalid result.');
        player.score ??= {goals:data.goals, pressure:data.pressure};
        advance(room);
        break;
      case 'leave': {
        player.left = true;
        if (room.phase === 'lobby' && !room.round) room.players.delete(player.id);
        const next = members.find(p => !p.left);
        if (!next) rooms.delete(code);
        else {
          if (room.host === player.id) room.host = next.id;
          advance(room);
        }
        return {left: true};
      }
      default: throw new Error('Unknown action.');
    }
  }
  room.last = now;
  return {
    code, token:player.token, id:player.id, host:room.host, seed:room.seed,
    phase:room.phase, round:room.round, history:room.history, pairs:fixtures(room.round),
    players:[...room.players.values()].map(p => ({
      id:p.id, name:p.name, club:p.club, style:p.style, outfit:p.outfit, x:p.x, y:p.y, ready:p.ready,
      online:!p.left && now - p.last < 15000, scored:!!p.score, left:p.left
    }))
  };
}


export { handle, hex };
