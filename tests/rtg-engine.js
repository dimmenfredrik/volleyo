// Road to Glory engine: the v0.2 reference cases ported to src/rtg/engine.js, plus the GDD §3 edge cases.
// State invariants are checked after every action. node tests/rtg-engine.js
const assert = require('node:assert/strict');
const RTG = require('../src/rtg/engine.js');
const { CONFIG } = RTG;
const eq = assert.equal;
let checks = 0;
const D = (s, type, p) => { const ok = RTG.dispatch(s, type, p); invariants(s); return ok; };
const play = (s, id) => D(s, 'PLAY', { id });
const end = s => D(s, 'END_TURN');
const mercy = (s, secure) => D(s, 'MERCY', { secure });

function invariants(s) {
  const z = s.zones, m = s.match;
  const ids = [...z.hand, ...z.draw, ...z.discard, ...z.removed].sort((a, b) => a - b);
  eq(ids.join(), RTG.ALL_IDS.join(), 'every card in exactly one zone');
  assert(m.energy >= 0 && m.energy <= CONFIG.energy, 'energy in range');
  assert(m.ourLine > 0 && m.ourLine <= CONFIG.ourLine, 'our line in range');
  assert(m.theirLine > 0 && m.theirLine <= RTG.theirMax(s), 'their line in range');
  assert(m.turn >= 0 && m.turn <= CONFIG.turns, 'turn in range');
  assert(s.run.hp >= 0, 'hp never negative');
  assert(!s.run.sacked || s.run.over, 'sacked ends the run');
  if (m.done) assert(m.result, 'finished match has a result');
  checks++;
}
// Test helper: move the given ids into the hand (from any zone), rest of the old hand to discard.
function setHand(s, ids) {
  const z = s.zones;
  for (const k of ['hand', 'draw', 'discard']) z[k] = z[k].filter(i => !ids.includes(i));
  z.discard.push(...z.hand); z.hand = ids.slice(); invariants(s);
}
const fresh = o => { const s = RTG.createRun(o); invariants(s); return s; };

// --- reference cases (reference-test.cjs), one to one ---
let s = fresh();
eq(s.zones.hand.join(), '9,6,10,0,7', 'opening hand, trial 3');
play(s, 10); play(s, 0); play(s, 6); end(s);
eq(s.match.us, 1); eq(s.match.ourLine, 16); eq(s.match.energy, 3); eq(s.match.block, 0); eq(s.run.hp, 60);

s = fresh({ captain: false }); eq(RTG.actionOf(s, 10), 'shoot');
s = fresh({ upgrade: 0 }); eq(RTG.valueOf(s, 0), 9);
s = fresh({ cut: [0, 7] }); eq(s.run.hp, 42);
s = fresh(); play(s, 10); end(s); eq(s.match.double, true); eq(s.match.ourLine, 11);
s = fresh(); s.match.energy = 0; play(s, 9); eq(s.zones.hand.length, 5); eq(s.match.energy, 0);
s = fresh(); s.match.turn = 2; s.match.theirLine = 12; end(s); eq(s.match.theirLine, 14, 'regroup caps at max');
s = fresh(); s.match.ourLine = 5; end(s); eq(s.match.them, 1); eq(s.run.hp, 54); eq(s.match.ourLine, 16);
s = fresh(); s.match.us = 3; s.match.them = 1; s.match.theirLine = 1; play(s, 0); eq(s.match.mercy, '', '4-1 is no Mercy');

// The scripted opening replay (GDD §3 acceptance table), with checkpoints per turn.
function firstOffer() {
  const s = fresh();
  const turns = [[10, 0, 9, 2], [3, 1, 4], [10, 4, 9, 8], [3, 0, 1]];
  const score = [1, 2, 3, 4];
  turns.forEach((ids, t) => {
    for (const id of ids) { assert(s.zones.hand.includes(id), `turn ${t + 1}: ${id} in hand`); assert(play(s, id)); }
    eq(s.match.us, score[t], `turn ${t + 1} score`);
    if (t < 3) assert(end(s));
  });
  eq(s.match.mercy, 'offer'); eq(s.match.turn, 3); eq(s.match.us, 4); eq(s.match.them, 0);
  return s;
}
s = firstOffer();
const held = JSON.stringify({ ...s, events: [] });
assert(!end(s), 'End Turn frozen behind Mercy');
assert(!play(s, s.zones.hand[0]), 'cards frozen behind Mercy');
eq(JSON.stringify({ ...s, events: [] }), held, 'nothing changed while frozen');
mercy(s, true); assert(!mercy(s, true), 'double tap ignored');
eq(s.run.history.length, 1); eq(s.run.wins, 1); eq(s.match.done, true); eq(s.run.hp, 60);
eq(s.match.us, 4); eq(s.match.them, 0, 'no Hull reply after Secure');

s = firstOffer(); mercy(s, false); end(s);
s.match.theirLine = 1; setHand(s, [0, 1]);
s.match.energy = 2; const old = s.run.hp;
play(s, 0); eq(s.run.hp, old + 3, 'No Mercy bonus');
s.match.theirLine = 1; play(s, 1); eq(s.run.hp, old + 3, 'bonus only once');
end(s); end(s); eq(s.match.done, true);
assert(D(s, 'NEXT_MATCH'));
const saved = s.run.hp;
eq(s.run.hp, saved); eq(s.match.bonus, 0); eq(s.match.theirLine, 16, 'fixture 2 line');

s = fresh(); s.run.hp = 6; s.match.ourLine = 1; end(s); eq(s.run.hp, 0); eq(s.match.done, true); eq(s.run.sacked, true);
s = fresh(); s.match.turn = 5; s.match.block = 12; end(s); eq(s.run.hp, 56, 'draw -4');
s = fresh(); s.match.turn = 5; s.match.block = 12; s.match.them = 1; end(s); eq(s.run.hp, 50, 'defeat -10');

// --- GDD §3 extra cases ---
// Alternative first turn: 10, 0, 6 leads 1-0 without damage.
s = fresh(); play(s, 10); play(s, 0); play(s, 6);
eq(RTG.forecast(s).kind, 'blocked'); end(s); eq(s.match.us, 1); eq(s.match.ourLine, 16);

// Second goal after the bonus still counts, bonus stays at +3.
s = firstOffer(); mercy(s, false);
let hp0 = s.run.hp; s.match.theirLine = 1; s.match.energy = 3;
setHand(s, [0, 1, 2]);
const shooters = [0, 1];
play(s, shooters[0]); eq(s.run.hp, hp0 + 3); eq(s.match.us, 5);
s.match.theirLine = 1; play(s, shooters[1]); eq(s.match.us, 6); eq(s.run.hp, hp0 + 3);
eq(s.match.mercy, 'push', 'a second four-goal lead never reopens the offer');

// Final-turn Mercy with no energy: offer on the last turn, push, then only End Turn remains.
s = fresh(); s.match.turn = 5; s.match.us = 3; s.match.theirLine = 1; s.match.energy = 1; setHand(s, [0, 1, 5]);
play(s, 0); eq(s.match.mercy, 'offer'); eq(s.match.energy, 0);
mercy(s, false); assert(!play(s, 1), 'no energy: unaffordable ignored');
end(s); eq(s.match.done, true); eq(s.match.result, 'win');

// Empty draw pile: Pass reshuffles discards only, never redraws itself.
s = fresh(); s.zones.discard.push(...s.zones.draw.splice(0)); invariants(s);
play(s, 9); assert(!s.zones.hand.includes(9), 'resolving Pass not redrawn'); eq(s.zones.hand.length, 5);
s = fresh(); s.zones.hand = [9]; s.zones.discard = RTG.ALL_IDS.filter(i => i !== 9); s.zones.draw = [];
play(s, 9); eq(s.zones.hand.length, 1); assert(!s.zones.hand.includes(9));
s = fresh(); s.zones.hand = [9]; s.zones.discard = []; s.zones.removed = RTG.ALL_IDS.filter(i => i !== 9); s.zones.draw = [];
play(s, 9); eq(s.zones.hand.length, 0, 'nothing to draw: Pass still resolves'); eq(s.zones.discard.join(), '9');

// Removal: two distinct cards gone for every fixture.
s = fresh({ cut: [3, 7] });
for (let k = 0; k < 3 && !s.run.over; k++) {
  if (k) D(s, 'NEXT_MATCH');
  while (!s.match.done) {
    assert(![3, 7].some(i => s.zones.hand.includes(i) || s.zones.draw.includes(i) || s.zones.discard.includes(i)));
    end(s);
  }
}

// Upgrade: Shoot 9, Tackle 8, Pass draws 2, Split 6 and still doubles an upgraded Shoot.
eq(RTG.valueOf(fresh({ upgrade: 5 }), 5), 8);
s = fresh({ upgrade: 9 }); play(s, 9); eq(s.zones.hand.length, 6);
eq(RTG.valueOf(fresh({ upgrade: 10 }), 10), 6);
s = fresh({ upgrade: 0 }); play(s, 10); eq(RTG.effectiveValue(s, 0), 18); play(s, 0); eq(s.match.double, false);
eq(RTG.valueOf(fresh({ captain: false, upgrade: 10 }), 10), 9, 'captain off + upgrade = Shoot 9');

// Split Pass: survives End Turn, cannot stack, its own attack does not consume it.
s = fresh(); play(s, 10); eq(s.match.double, true); eq(s.match.theirLine, 11);
setHand(s, [10, 0]); play(s, 10);
eq(RTG.effectiveValue(s, 0), 12, 'no stacking');

// Invalid, duplicate and unaffordable inputs change nothing and spend nothing.
s = fresh(); const before = JSON.stringify(s.zones) + s.match.energy;
assert(!play(s, 42)); assert(!play(s, 1)); assert(!D(s, 'NOPE')); assert(!D(s, 'NEXT_MATCH'));
eq(JSON.stringify(s.zones) + s.match.energy, before);
play(s, 0); assert(!play(s, 0), 'duplicate tap ignored'); eq(s.match.energy, 2);

// Overflow is discarded and several goals in one turn are possible.
s = fresh({ upgrade: 0 }); s.match.theirLine = 2; play(s, 10); eq(s.match.us, 1); eq(s.match.theirLine, 14, 'overflow lost');

// Turn transitions: half-time event, 6 turns, unused cards discarded, block cleared.
s = fresh(); for (let t = 0; t < 3; t++) end(s);
assert(s.events.some(e => e.t === 'halftime')); eq(s.match.turn, 3);
eq(s.zones.hand.length, 5); eq(s.match.block, 0);

// Full time applies once; reopening or double tapping never adds a second result.
s = fresh(); for (let t = 0; t < 6; t++) end(s);
eq(s.match.done, true); const h = s.run.history.length, hp = s.run.hp;
assert(!end(s)); assert(!mercy(s, true)); eq(s.run.history.length, h); eq(s.run.hp, hp);

// Edge correction: sacked by a conceded goal while ahead, the match is not credited.
s = fresh(); s.match.us = 2; s.run.hp = 6; s.match.ourLine = 1; end(s);
eq(s.run.sacked, true); eq(s.run.wins, 0); eq(s.match.result, 'sacked'); assert(!D(s, 'NEXT_MATCH'));
s = fresh(); s.match.turn = 5; s.match.us = 3; s.run.hp = 6; s.match.ourLine = 1; end(s);
eq(s.run.wins, 0, 'last-turn sacking while ahead not credited'); eq(s.run.over, true);
// Sacked by a result penalty keeps the real result.
s = fresh(); s.match.turn = 5; s.run.hp = 8; s.match.them = 1; s.match.block = 99; end(s);
eq(s.run.hp, 0); eq(s.match.result, 'loss'); eq(s.run.sacked, true);

// RNG is preserved across fixtures; replay resets the seed; new shuffle differs.
s = fresh(); while (!s.match.done) end(s); D(s, 'NEXT_MATCH');
const second = s.zones.hand.join();
const r = RTG.replay(s); eq(r.zones.hand.join(), '9,6,10,0,7'); eq(r.run.fixture, 0); eq(r.run.hp, 60);
const n = RTG.newShuffle(s); eq(n.run.trial, 4); assert(n.zones.hand.join() !== '9,6,10,0,7');
const s2 = fresh(); while (!s2.match.done) end(s2); D(s2, 'NEXT_MATCH'); eq(s2.zones.hand.join(), second, 'deterministic');

// Run end: after fixture 3, no next match.
s = fresh(); for (let k = 0; k < 3; k++) { if (k) assert(D(s, 'NEXT_MATCH')); while (!s.match.done) end(s); if (s.run.over) break; }
eq(s.run.over, true); assert(!D(s, 'NEXT_MATCH'));

// Forecast matches what End Turn does.
for (let trial = 1; trial <= 40; trial++) {
  const t = fresh({ trial });
  while (!t.match.done) {
    for (const id of t.zones.hand.slice()) if (Math.random() < 0.5) { play(t, id); if (t.match.mercy === 'offer') mercy(t, false); }
    const f = RTG.forecast(t), them = t.match.them, line = t.match.ourLine;
    end(t);
    if (f.kind === 'goal') eq(t.match.them, them + 1);
    else if (f.kind === 'damage' && !t.match.done) eq(t.match.ourLine, line - f.damage);
    else if (f.kind === 'blocked') eq(t.match.them, them);
  }
}

// 100 seeded runs, every option mix, invariants after every action.
for (let trial = 1; trial <= 100; trial++) {
  const t = fresh({ trial, captain: trial % 2 === 0, upgrade: trial % 3 === 0 ? trial % 11 : -1, cut: trial % 3 === 1 ? [3, 7] : [] });
  for (let k = 0; k < 3; k++) {
    if (k) assert(D(t, 'NEXT_MATCH'));
    while (!t.match.done) {
      for (const id of t.zones.hand.slice()) { play(t, id); if (t.match.mercy === 'offer') mercy(t, trial % 4 === 0); }
      end(t); assert(t.match.turn <= 6);
    }
    if (t.run.over) break;
  }
  eq(t.run.over, true);
}
console.log(`PASS rtg-engine: ${checks} state checks, reference cases + GDD edge cases + 100 seeded runs.`);
