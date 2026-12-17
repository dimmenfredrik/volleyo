import assert from 'node:assert/strict';
import { handle } from '../cloudflare/lobbies/core.mjs';

// The public API has a JSON boundary. Rehydrate room storage between requests too.
let rooms = new Map();
const code = 'CAFEFEED';
const call = data => {
  rooms = structuredClone(rooms);
  return JSON.parse(JSON.stringify(handle(rooms, {code, ...data}, Date.now())));
};
const style = [1,2,1,0,0,1,0,1,0];
const max = {
  body:2, height:2, skin:4, face:2, eyes:3, brows:2, expression:2,
  hair:4, hairColor:5, beard:3, hat:4, top:3, coat:3, legs:3, shoes:2,
  glasses:2, watch:1, scarf:1, tie:1, earring:1, pose:4,
  hatColor:11, topColor:11, coatColor:11, legColor:11, shoeColor:11,
  accent:11, scarfColor:11, tieColor:11
};
const min = Object.fromEntries(Object.keys(max).map(k => [k, 0]));
const host = call({action:'create', name:'Fredrik', style, outfit:max});
assert.deepEqual(host.players[0].outfit, max);
assert.deepEqual(host.players[0].style, style);
const legacy = call({action:'join', name:'Johan', style});
assert.equal('outfit' in legacy.players[1], false);
assert.deepEqual(legacy.players[0].outfit, max);
assert.equal('token' in legacy.players[0], false);

// Simulate a persisted pre-Studio record with no outfit field at all.
delete rooms.get(code).players.get(1).outfit;
const invalid = outfit => assert.throws(() => call({action:'join', outfit}), /Invalid manager outfit/);
for (const [key, last] of Object.entries(max)) {
  invalid({...max, [key]: last + 1});
  invalid({...max, [key]: -1});
}
for (const value of [true, '1', 0.5, [], {}, null]) invalid({...max, pose:value});
invalid({...max, extra:0});
const {pose, ...missing} = max;
invalid(missing);
invalid({...missing, unknown:pose});
invalid([]);
invalid('bad');
assert.throws(() => call({action:'join', style:[0], outfit:max}), /Invalid manager style/);
const guest = call({action:'join', name:'Mia', outfit:min});
assert.equal(guest.id, 2);
assert.deepEqual(guest.players[2].outfit, min);
assert.equal('outfit' in guest.players[1], false);
const moved = call({action:'move', token:host.token, x:.45, y:.73, outfit:min});
assert.deepEqual(moved.players[0].outfit, max);
for (const phase of ['lobby', 'draft']) {
  for (const {token} of [host,legacy,guest])
    call({action:'ready', token, phase, round:0, ready:true});
}
const game = call({action:'state', token:legacy.token});
assert.equal(game.phase, 'playing');
assert.deepEqual(game.players.map(p => p.outfit), [max, undefined, min]);
console.log('Studio lobby outfits passed: mixed clients, persistence, validation, movement and match start.');
