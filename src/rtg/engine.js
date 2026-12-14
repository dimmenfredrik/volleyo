/* Road to Glory: combat engine (milestone 1, Academy Nights v0.2 rules).
   Pure logic, no DOM. One state object holds run, match, RNG and card zones.
   Nothing here touches Classic globals: everything lives under the RTG namespace.
   Rules reference: tools/rtg-reference/Volleyo-Academy-v0.2.html (ChatGPT/Fredrik prototype). */
const RTG = (() => {
  'use strict';

  // ---------- tunables (prototype test values, keep fixed for the first comparison) ----------
  const CONFIG = {
    startHp: 60,
    releaseHpCost: 18,        // Release Clause: 60 -> 42
    energy: 3,
    handSize: 5,
    turns: 6,
    halfTimeAfter: 3,
    ourLine: 16,
    theirLine: [14, 16, 18],  // per fixture
    regroup: 4,
    concedeHp: 6,
    resultHp: { win: 0, draw: 4, loss: 10 },
    mercyLead: 4,
    mercyBonus: 3,
    seedPerTrial: 571,
    defaultTrial: 3,
    // Hull's script per fixture; 0 = Regroup
    plans: [[5, 8, 0, 9, 6, 12], [7, 4, 10, 6, 0, 13], [8, 9, 4, 0, 12, 10]],
  };

  // ---------- card data ----------
  const ACTIONS = {
    shoot: { label: 'Shoot', cost: 1, base: 6, up: 3 },
    tackle: { label: 'Tackle', cost: 1, base: 5, up: 3 },
    pass: { label: 'Pass', cost: 0, base: 1, up: 1 },
    split: { label: 'Split Pass', cost: 1, base: 3, up: 3 },
  };
  // Stable IDs 0..10. ID 10 is the captain (Split Pass); captain off turns it into a sixth Shoot.
  const SQUAD = [
    { id: 0, name: 'J. Coley', role: 'ST', action: 'shoot' },
    { id: 1, name: 'M. Vale', role: 'RW', action: 'shoot' },
    { id: 2, name: 'N. Holt', role: 'LW', action: 'shoot' },
    { id: 3, name: 'T. Okafor', role: 'ST', action: 'shoot' },
    { id: 4, name: 'A. Mori', role: 'CM', action: 'shoot' },
    { id: 5, name: 'E. Dahl', role: 'CB', action: 'tackle' },
    { id: 6, name: 'K. Costa', role: 'LB', action: 'tackle' },
    { id: 7, name: 'M. Diallo', role: 'CB', action: 'tackle' },
    { id: 8, name: 'H. Fox', role: 'RB', action: 'tackle' },
    { id: 9, name: 'L. Kim', role: 'CM', action: 'pass' },
    { id: 10, name: 'F. Berg', role: 'AM', action: 'split', captain: true },
  ];
  const ALL_IDS = SQUAD.map(c => c.id);

  // ---------- RNG: v0.2's 32-bit LCG + Fisher–Yates, state kept in s.rng ----------
  function rand(s) {
    s.rng = (Math.imul(s.rng, 1664525) + 1013904223) >>> 0;
    return s.rng / 4294967296;
  }
  function shuffle(s, a) {
    for (let i = a.length - 1; i > 0; i--) {
      const j = Math.floor(rand(s) * (i + 1));
      [a[i], a[j]] = [a[j], a[i]];
    }
    return a;
  }

  // ---------- selectors ----------
  const actionOf = (s, id) => (SQUAD[id].captain && !s.run.captain ? 'shoot' : SQUAD[id].action);
  const costOf = (s, id) => ACTIONS[actionOf(s, id)].cost;
  const valueOf = (s, id) => {
    const a = ACTIONS[actionOf(s, id)];
    return a.base + (s.run.upgrade === id ? a.up : 0);
  };
  // Value as it would resolve right now (Shoot is doubled by a pending Split Pass).
  const effectiveValue = (s, id) =>
    valueOf(s, id) * (actionOf(s, id) === 'shoot' && s.match.double ? 2 : 1);
  const threat = s => CONFIG.plans[s.run.fixture][s.match.turn] || 0;
  const theirMax = s => CONFIG.theirLine[s.run.fixture];
  const inputLocked = s => s.match.done || s.match.mercy === 'offer' || s.run.over;
  const canPlay = (s, id) =>
    !inputLocked(s) && s.zones.hand.includes(id) && s.match.energy >= costOf(s, id);
  const runOver = s => s.run.hp <= 0 || s.run.fixture >= CONFIG.theirLine.length - 1;

  // What happens if the player ends the turn now (shown before input).
  function forecast(s) {
    const m = s.match;
    if (m.done) return { kind: 'over' };
    const n = threat(s);
    if (!n) return { kind: 'regroup', heal: Math.min(CONFIG.regroup, theirMax(s) - m.theirLine) };
    const dmg = Math.max(0, n - m.block);
    if (dmg >= m.ourLine) return { kind: 'goal', attack: n, damage: dmg };
    return { kind: dmg ? 'damage' : 'blocked', attack: n, damage: dmg };
  }

  // ---------- state ----------
  // opts: { trial, captain, upgrade (id or -1), cut ([] or two distinct ids) }
  function createRun(opts = {}) {
    const trial = opts.trial ?? CONFIG.defaultTrial;
    const cut = (opts.cut || []).slice();
    const s = {
      v: 1,
      rng: (trial * CONFIG.seedPerTrial) >>> 0,
      run: {
        trial,
        captain: opts.captain ?? true,
        upgrade: opts.upgrade ?? -1,
        cut,
        hp: CONFIG.startHp - (cut.length ? CONFIG.releaseHpCost : 0),
        fixture: 0,
        wins: 0,
        history: [],   // [{fixture, us, them, outcome: win|draw|loss|sacked, mercy, bonus}]
        over: false,
        sacked: false,
      },
      zones: { draw: [], hand: [], discard: [], removed: cut.slice() },
      match: null,
      events: [],      // what the last accepted action did, for the UI (goal pops etc.)
    };
    kickOff(s);
    return s;
  }

  function kickOff(s) {
    s.match = {
      turn: 0, us: 0, them: 0,
      ourLine: CONFIG.ourLine, theirLine: theirMax(s),
      block: 0, energy: CONFIG.energy, double: false,
      mercy: '',        // '' | 'offer' | 'push' | 'secure'
      mercyTarget: 0, bonus: 0,
      done: false, result: null,
    };
    s.zones.hand = [];
    s.zones.discard = [];
    s.zones.draw = shuffle(s, ALL_IDS.filter(i => !s.run.cut.includes(i)));
    draw(s, CONFIG.handSize);
  }

  // Draw from the end of the draw pile; refill from discards only when empty.
  function draw(s, n) {
    const z = s.zones;
    for (let i = 0; i < n; i++) {
      if (!z.draw.length) z.draw = shuffle(s, z.discard.splice(0));
      if (!z.draw.length) break;
      z.hand.push(z.draw.pop());
    }
  }

  function damageHull(s, n) {
    const m = s.match;
    m.theirLine -= n;
    if (m.theirLine > 0) return false;
    m.us++;
    m.theirLine = theirMax(s); // overflow discarded
    s.events.push({ t: 'goal', side: 'us', score: [m.us, m.them] });
    return true;
  }

  function finishMatch(s, outcome) {
    const m = s.match, r = s.run;
    m.done = true;
    m.result = outcome;
    if (outcome === 'win') r.wins++;
    r.history.push({ fixture: r.fixture, us: m.us, them: m.them, outcome, mercy: m.mercy, bonus: m.bonus });
    r.sacked = r.hp <= 0; // a sacking takes priority over progression
    r.over = r.sacked || runOver(s);
    s.events.push({ t: 'fulltime', outcome });
  }

  // ---------- actions (each returns true if accepted; rejected inputs change nothing) ----------
  function play(s, id) {
    if (!canPlay(s, id)) return false;
    const m = s.match, z = s.zones, act = actionOf(s, id), v = valueOf(s, id);
    m.energy -= costOf(s, id);
    z.hand.splice(z.hand.indexOf(id), 1);
    let goal = false;
    if (act === 'shoot') {
      const dmg = v * (m.double ? 2 : 1);
      m.double = false;
      s.events.push({ t: 'attack', id, amount: dmg });
      goal = damageHull(s, dmg);
    } else if (act === 'tackle') {
      m.block += v;
      s.events.push({ t: 'block', id, amount: v });
    } else if (act === 'pass') {
      draw(s, v); // before discarding, so the resolving Pass is never redrawn
      s.events.push({ t: 'draw', id, amount: v });
    } else if (act === 'split') {
      m.double = true; // never stacks, its own attack never consumes it
      s.events.push({ t: 'attack', id, amount: v, double: true });
      goal = damageHull(s, v);
    }
    z.discard.push(id);
    if (goal && m.mercy === 'push' && m.us >= m.mercyTarget && !m.bonus) {
      m.bonus = CONFIG.mercyBonus;
      s.run.hp += CONFIG.mercyBonus; // may exceed the starting 60
      s.events.push({ t: 'bonus', hp: CONFIG.mercyBonus });
    }
    if (goal && !m.mercy && m.us - m.them >= CONFIG.mercyLead) {
      m.mercy = 'offer';
      m.mercyTarget = m.us + 1;
      s.events.push({ t: 'mercy' });
    }
    return true;
  }

  function endTurn(s) {
    if (inputLocked(s)) return false;
    const m = s.match, z = s.zones, r = s.run, n = threat(s);
    if (n) {
      const dmg = Math.max(0, n - m.block);
      m.ourLine -= dmg;
      s.events.push({ t: 'hull', amount: n, damage: dmg });
    } else {
      const before = m.theirLine;
      m.theirLine = Math.min(theirMax(s), m.theirLine + CONFIG.regroup);
      s.events.push({ t: 'regroup', heal: m.theirLine - before });
    }
    if (m.ourLine <= 0) {
      m.them++;
      r.hp -= CONFIG.concedeHp;
      m.ourLine = CONFIG.ourLine;
      s.events.push({ t: 'goal', side: 'them', score: [m.us, m.them], hp: -CONFIG.concedeHp });
    }
    m.turn++;
    z.discard.push(...z.hand);
    z.hand = [];
    m.block = 0;
    m.energy = CONFIG.energy;
    if (r.hp <= 0) {
      // GDD edge correction to v0.2: sacked by a conceded goal, the match is never credited, even when ahead.
      r.hp = 0;
      finishMatch(s, 'sacked');
      return true;
    }
    if (m.turn === CONFIG.turns) {
      const outcome = m.us > m.them ? 'win' : m.us === m.them ? 'draw' : 'loss';
      r.hp = Math.max(0, r.hp - CONFIG.resultHp[outcome]);
      finishMatch(s, outcome);
      return true;
    }
    if (m.turn === CONFIG.halfTimeAfter) s.events.push({ t: 'halftime' });
    draw(s, CONFIG.handSize);
    return true;
  }

  // secure = true: Secure Victory. false: Show No Mercy.
  function resolveMercy(s, secure) {
    const m = s.match;
    if (m.done || m.mercy !== 'offer') return false;
    if (!secure) {
      m.mercy = 'push';
      return true;
    }
    m.mercy = 'secure';
    finishMatch(s, 'win');
    return true;
  }

  function nextMatch(s) {
    if (!s.match.done || s.run.over) return false;
    s.run.fixture++;
    kickOff(s);
    return true;
  }

  // ---------- store-style entry point (mirrors Classic's dispatch convention, separate namespace) ----------
  const HANDLERS = {
    PLAY: (s, p) => play(s, p.id),
    END_TURN: s => endTurn(s),
    MERCY: (s, p) => resolveMercy(s, !!p.secure),
    NEXT_MATCH: s => nextMatch(s),
  };
  function dispatch(s, type, payload = {}) {
    const h = HANDLERS[type];
    if (!h) return false;
    s.events = [];
    return h(s, payload);
  }
  // Replay the same run from its seed, or a new shuffle (next trial).
  const replay = s => createRun({ trial: s.run.trial, captain: s.run.captain, upgrade: s.run.upgrade, cut: s.run.cut });
  const newShuffle = s => createRun({ trial: s.run.trial + 1, captain: s.run.captain, upgrade: s.run.upgrade, cut: s.run.cut });

  return {
    CONFIG, ACTIONS, SQUAD, ALL_IDS,
    createRun, dispatch, replay, newShuffle,
    actionOf, costOf, valueOf, effectiveValue, threat, theirMax, forecast, canPlay, inputLocked,
  };
})();
if (typeof module !== 'undefined') module.exports = RTG;
