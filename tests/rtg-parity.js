// Road to Glory parity: replays the same seeded inputs on the v0.2 reference (tools/rtg-reference) and on
// src/rtg/engine.js, comparing every zone and number after every action.
// node tests/rtg-parity.js [runs]
const fs = require('node:fs'), vm = require('node:vm'), path = require('node:path'), assert = require('node:assert/strict');
const RTG = require('../src/rtg/engine.js');
const html = fs.readFileSync(path.join(__dirname, '../tools/rtg-reference/Volleyo-Academy-v0.2.html'), 'utf8');
const stub = { getElementById: () => ({ showModal() {}, close() {}, addEventListener() {} }) };
const ref = vm.createContext({ document: stub });
vm.runInContext(html.split('<script>')[1].split('</script>')[0] + ';globalThis.R=()=>S;globalThis.setTrial=t=>{trial=t}', ref);
const R = () => ref.R();
const call = code => vm.runInContext(code, ref);

// Policy RNG, separate from both game RNGs.
let p = 12345;
const pr = () => ((p = (Math.imul(p, 1103515245) + 12345) >>> 0) / 4294967296);

function snap(s) { // engine state in the reference's field names
  const m = s.match, z = s.zones, r = s.run;
  return { hand: z.hand.join(), pile: z.draw.join(), bin: z.discard.join(), us: m.us, them: m.them, home: m.ourLine,
    away: m.theirLine, hp: r.hp, block: m.block, energy: m.energy, double: m.double, mercy: m.mercy, bonus: m.bonus,
    done: m.done, turn: m.turn, match: r.fixture, wins: r.wins };
}
function refSnap() {
  const S = R();
  return { hand: S.hand.join(), pile: S.pile.join(), bin: S.bin.join(), us: S.us, them: S.them, home: S.home, away: S.away,
    hp: S.hp, block: S.block, energy: S.energy, double: S.double, mercy: S.mercy, bonus: S.bonus, done: S.done,
    turn: S.turn, match: S.match, wins: S.wins };
}

const runs = +process.argv[2] || 400;
let bonuses = 0, actions = 0, deviations = 0, mercyOffers = 0, goals = 0;
for (let k = 0; k < runs; k++) {
  const trial = 1 + (k % 50), captain = k % 2 === 0;
  const upgrade = k % 3 === 0 ? k % 11 : -1;
  const cut = k % 5 === 1 ? [k % 11, (k + 4) % 11] : [];
  call(`setTrial(${trial});start(${captain},${upgrade},${JSON.stringify(cut)})`);
  const s = RTG.createRun({ trial, captain, upgrade, cut });
  assert.deepEqual(snap(s), refSnap(), `run ${k} start`);
  let deviated = false;
  for (let guard = 0; guard < 500; guard++) {
    const S = R();
    let label;
    if (S.mercy === 'offer') {
      const secure = pr() < 0.5; label = 'mercy ' + secure; mercyOffers++;
      call(`resolveMercy(${secure})`); RTG.dispatch(s, 'MERCY', { secure });
    } else if (S.done) {
      if (!S.hp || S.match === 2) break;
      label = 'next'; call('S.match++;kick()'); RTG.dispatch(s, 'NEXT_MATCH');
    } else {
      // Mostly legal plays, some junk input (invalid id, card not in hand, repeat), then End Turn.
      const r = pr();
      // Every other run is aggressive (attacks first, never ends early) to reach Mercy and the No Mercy bonus often.
      const attacks = S.hand.filter(i => RTG.actionOf(s, i) === 'shoot' || RTG.actionOf(s, i) === 'split');
      const aggressive = k % 2 && attacks.length && S.energy;
      const id = aggressive ? attacks[0] : r < 0.1 ? Math.floor(pr() * 13) - 1 : S.hand[Math.floor(pr() * S.hand.length)];
      if ((aggressive || r < 0.78) && id !== undefined) { label = 'play ' + id; call(`play(${id})`); RTG.dispatch(s, 'PLAY', { id }); }
      else { label = 'end'; call('end()'); RTG.dispatch(s, 'END_TURN'); }
    }
    actions++;
    if (s.events.some(e => e.t === 'goal')) goals++;
    if (s.events.some(e => e.t === 'bonus')) bonuses++;
    const a = snap(s), b = refSnap();
    if (s.match.result === 'sacked' && b.wins === a.wins + 1 && b.us > b.them) {
      // GDD edge correction: v0.2 credits a win when sacked while ahead. Everything else must still match.
      assert.deepEqual({ ...a, wins: 0 }, { ...b, wins: 0 }, `run ${k} deviation after ${label}`);
      deviated = true; deviations++; break;
    }
    assert.deepEqual(a, b, `run ${k} (trial ${trial}) after ${label}`);
  }
  if (!deviated) assert(s.run.over || s.match.done, `run ${k} finished`);
}
console.log(`PASS rtg-parity: ${runs} runs, ${actions} actions identical to v0.2 (${goals} goal actions, ${mercyOffers} Mercy offers, ${bonuses} No Mercy bonuses). ` +
  `Known deviation "sacked while ahead" hit ${deviations}x, handled per GDD.`);
