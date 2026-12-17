import assert from 'node:assert/strict';
import worker, { Room } from '../cloudflare/lobbies/worker.mjs';

const objects = new Map();
const env = {ROOMS:{
  idFromName: code => code,
  get(code) {
    if (!objects.has(code)) {
      const values = new Map();
      const storage = {
        get: async key => structuredClone(values.get(key)),
        put: async (key, value) => values.set(key, structuredClone(value)),
        deleteAll: async () => values.clear(),
        setAlarm: async () => {}
      };
      objects.set(code, new Room({storage}));
    }
    return {fetch: (url, init) => objects.get(code).fetch(new Request(url, init))};
  }
}};
async function call(data) {
  const res = await worker.fetch(new Request('https://lobbies.internal/room', {
    method:'POST', headers:{'Content-Type':'application/json'}, body:JSON.stringify(data)
  }), env);
  return {status:res.status, ...await res.json()};
}
const host = await call({action:'create', name:'Fredrik'});
assert.equal(host.status, 200);
assert.match(host.code, /^[A-F0-9]{8}$/);
const guest = await call({action:'join', code:host.code, name:'Johan'});
assert.equal(guest.players.length, 2);
assert.notEqual(guest.token, host.token);
const h = {code:host.code, token:host.token};
const g = {code:host.code, token:guest.token};
assert.equal((await call({...h, action:'state', token:'wrong'})).status, 400);
assert.equal((await call({...h, action:'ready', phase:'lobby', round:0, ready:true})).phase, 'lobby');
assert.equal((await call({...g, action:'ready', phase:'lobby', round:0, ready:true})).phase, 'draft');
await call({...h, action:'ready', phase:'draft', round:0, ready:true});
assert.equal((await call({...g, action:'ready', phase:'draft', round:0, ready:true})).phase, 'playing');
await call({...h, action:'score', round:0, pressure:1200, goals:2});
const end = await call({...g, action:'score', round:0, pressure:1000, goals:1});
assert.equal(end.round, 1);
assert.equal(end.history[0].length, 8);
assert.equal((await call({...g, action:'leave'})).left, true);
assert.equal((await call({...h, action:'leave'})).left, true);
assert.equal((await call({...h, action:'state'})).status, 400);
console.log('Cloudflare lobby routing, persistence, authentication and round transitions passed.');
