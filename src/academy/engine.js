// Volleyo · The Academy — Phase 1 match engine
// Pure, deterministic, data-driven. No DOM. Used by both the playable UI
// and the headless simulation harness (tools/academy-sim/).
//
// Isolated from Classic (src/app.js) and Road to Glory (src/rtg/). Nothing
// here is wired into public/index.html or build.sh.
//
// Everything marked TEST is a placeholder value for Phase 1 only — see
// docs/VOLLEYO_GDD.md and the Phase 1 report for what is confirmed vs. test
// vs. still open.

(function (root) {
  'use strict';

  var ACADEMY = {};

  // ---------------------------------------------------------------------
  // RNG — mulberry32, same family as Classic's gameState.rngState so the
  // pattern is familiar: a single 32-bit integer carried in state, mutated
  // by every draw, so a whole match replays byte-for-byte from a seed.
  // ---------------------------------------------------------------------
  function rand(state) {
    var a = (state.rngA | 0) + 0x6d2b79f5 | 0;
    state.rngA = a;
    var t = Math.imul(a ^ (a >>> 15), 1 | a);
    t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  }
  function randInt(state, n) { return Math.floor(rand(state) * n); }
  function pickOne(state, arr) { return arr[randInt(state, arr.length)]; }
  // Fisher-Yates, deterministic given state.rngA.
  function shuffle(state, arr) {
    var a = arr.slice();
    for (var i = a.length - 1; i > 0; i--) {
      var j = randInt(state, i + 1);
      var tmp = a[i]; a[i] = a[j]; a[j] = tmp;
    }
    return a;
  }
  ACADEMY.RNG = { rand: rand, randInt: randInt, pickOne: pickOne, shuffle: shuffle };

  // ---------------------------------------------------------------------
  // CONFIG — every tunable number in one place. TEST unless noted.
  // ---------------------------------------------------------------------
  var CONFIG = {
    // GDD §3 "Kampens første testoppsett": 4 ordinary attacks per team,
    // 2 per half (confirmed test value, not invented here).
    attacksPerTeamPerHalf: 2,
    halves: 2,
    situationSize: 5,              // "5 when enough are available" (GDD, confirmed test value)
    maxParticipants: 3,             // "choose 1-3" (GDD, confirmed)
    recyclesPerMatch: 3,            // GDD confirmed test value
    manualSubsPerMatch: 3,          // GDD confirmed test value ("3 as a first attempt")
    restSituations: 1,              // how many situations a used player sits out — TEST
    separateRotations: true,        // attack pool and defence pool kept independent — per prompt §3 "may be tested"
    counterDefenderSlots: 2,        // base slots, modified below — from MODEL_COMPARISON §4, adapted
    counterBaseRisk: 0.06,
    counterPerExposure: 0.14,
    counterRiskMin: 0.03,
    counterRiskMax: 0.65,
    counterRushFactor: 0.9,         // a counter attack counts at 90% ("rushed") — MODEL_COMPARISON §4
    defenceComboCounterBoost: 0.40, // +40% counter chance when a defensive combo fired — MODEL_COMPARISON §6
    defenceComboCounterBonus: 25,   // +25 to the counter's defence-side total when it fired
    retriggerHardCap: 2,            // absolute ceiling regardless of any trait's own config — safety, not a design value
    luckyNumberTotal: 23,           // shirt-number "sum seeker" novelty effect — TEST / placeholder for future relics
    // Phase 1.1 §10/§11 calibration finding: with flat (undiminished) base
    // sums, a 3-attacker pick's raw attack total structurally and almost
    // always exceeded even an optimally-chosen 3-defender raw total plus
    // keeper (attack-heavy positions' base values simply run higher than
    // defence-heavy ones' — see docs/VOLLEYO_GDD.md §5 base table, itself
    // unchanged per §3). Measured effect: ALWAYS-THREE beat an otherwise
    // equally-capable EXPERIENCED policy in ~84% of matches (N=300,
    // tools/academy-sim/calibration-1.1.js) — well past the brief's own
    // "no generic always-three should win >60%" target. This is an
    // isolated, reversible lever (not a change to the M1-B remainder
    // formula, not a base-value change, not a keeper change): each
    // participant beyond the first contributes a diminishing share of
    // their OWN base attack value (crowding/coordination realism — "a
    // third attacker often just gets in the way"), ranked by their own
    // base value descending so the strongest attacker is never discounted.
    // Does not touch defence, traits, or combo bonuses. Iterated twice in
    // calibration-1.1.js (see that file's inline log) before settling here:
    // [1,1,1] (flat) -> ~84% ALWAYS-THREE win rate; [1,0.9,0.72] -> ~77-78%
    // (plus a self-inflicted defence-policy issue found along the way —
    // see experienced.defence's comment in calibration-1.1.js); [1,0.8,0.5]
    // with that defence issue fixed -> ~62% at N=600, still a FEW points
    // above the brief's 60% target at this sample size and bounded-budget
    // stopping point — see the Phase 1.1 report for the honest remainder.
    attackSizeDiminish: [1, 0.8, 0.5],
    maxEngagedDefenders: 3,          // Phase 1.1 §5: genuine manual 1-3 defender selection, no auto-fill line
    rotationMode: 'A',               // 'A' weighted+cooldown | 'B' weighted no-repeat-until-refresh | 'C' hybrid+coverage — Phase 1.1 §4. Shipped default is A: in compare-rotation-modes.js (N=800/side) it matched the validation targets best (3.55 goals/match, 29.5% draws, vs. C's 4.32/31.0%) while tying B for the most variety (948 unique fives) — and it's the simplest model to reason about ("recently-used players cool down, no one is ever excluded"). B and C remain fully implemented and selectable for comparison; see the Phase 1.1 report.
    autoReserveEvery: 2,             // draws between automatic (non-manual-sub) reserve call-ups per pool — TEST, makes 5-vs-11-reserve squads actually differ
  };
  ACADEMY.CONFIG = CONFIG;

  // Exposure weights per committed attacker position — MODEL_COMPARISON §4,
  // reused as-is (position-based, doesn't depend on OVR).
  var EXPOSURE = { ST: 0.10, W: 0.20, AM: 0.30, CM: 0.45, FB: 0.70, DM: 0.80, CB: 1.00 };

  // Phase 1.1 §4 starting relative rotation weights (TEST, not final balance
  // numbers) — how likely a position is to be drawn into the five, per
  // context. Higher = more likely. Replaces the Phase 1 "always the five
  // highest-base players" sort.
  var ROTATION_WEIGHTS = {
    ST: { attack: 5, defence: 1 },
    W: { attack: 4, defence: 1 },
    AM: { attack: 4, defence: 2 },
    CM: { attack: 3, defence: 3 },
    DM: { attack: 2, defence: 4 },
    FB: { attack: 2, defence: 4 },
    CB: { attack: 1, defence: 5 },
  };
  ACADEMY.ROTATION_WEIGHTS = ROTATION_WEIGHTS;

  // Broad position buckets for Mode C's "don't offer an all-one-type five"
  // coverage check.
  var POSITION_BUCKET = { ST: 'atk', W: 'atk', AM: 'atk', CM: 'mid', DM: 'def', FB: 'def', CB: 'def' };

  // ---------------------------------------------------------------------
  // Role base values — equal within position, per the prompt's explicit
  // "Test equal starting base values within positions" direction. No OVR
  // anywhere. All TEST values, pending real calibration (see report §5/§7).
  // ---------------------------------------------------------------------
  var BASE_VALUES = {
    GK: { attack: 0, defence: 0, keeper: 20 },
    CB: { attack: 32, defence: 78 },
    FB: { attack: 48, defence: 64 },
    DM: { attack: 48, defence: 70 },
    CM: { attack: 62, defence: 55 },
    AM: { attack: 80, defence: 38 },
    W: { attack: 86, defence: 30 },
    ST: { attack: 94, defence: 22 },
  };
  ACADEMY.BASE_VALUES = BASE_VALUES;
  ACADEMY.POSITIONS = Object.keys(BASE_VALUES);

  // ---------------------------------------------------------------------
  // Traits. Each trait is a small pure descriptor; the resolver decides
  // when it applies. `kind` just documents intent — the resolver is what
  // actually gates eligibility (so Decision 5A's five-player rule can't be
  // bypassed by a trait's own kind tag).
  // ---------------------------------------------------------------------
  var TRAITS = {
    solo_run: { name: 'Solo Run', kind: 'attack-active', fx: 'Big bonus when he is the only outfield attacker in the situation.' },
    playmaker: { name: 'Playmaker', kind: 'attack-active', fx: 'Bonus when he sets up rather than finishes; feeds Through Ball.' },
    finisher_instinct: { name: 'Finisher', kind: 'attack-active', fx: 'Bonus when he is the chosen finisher.' },
    dribbler: { name: 'Dribbler', kind: 'attack-active', fx: 'Extra bonus finishing alone.' },
    aerial_threat: { name: 'Aerial Threat', kind: 'attack-active', fx: 'Bonus finishing a Cross & Header.' },
    engine_support: { name: 'Engine', kind: 'passive', fx: 'Passive bonus when available but not selected this attack (Decision 5A).' },
    flair: { name: 'Flair', kind: 'attack-active', fx: 'Bonus when finishing, with a modest chance to retrigger once more.', retrigger: { chance: 0.35, maxTimes: 1 } },
    stopper: { name: 'Stopper', kind: 'defence-active', fx: 'Bonus when engaged; pairs with another Stopper for Defensive Wall.' },
    tackler: { name: 'Tackler', kind: 'defence-active', fx: 'Bonus when engaged; pairs with an Interceptor for Cover & Recover.' },
    interceptor: { name: 'Interceptor', kind: 'defence-active', fx: 'Bonus when engaged.' },
    aerial_defender: { name: 'Aerial Defender', kind: 'defence-active', fx: 'Bonus when engaged; blunts an opposing Cross & Header.' },
    calm_head: { name: 'Calm Head', kind: 'passive', fx: 'Passive defensive bonus when available but not engaged.' },
    holder: { name: 'Holder', kind: 'counter', fx: 'Improves counter coverage when he stays uncommitted during his own team’s attack.' },
    recovery_pace: { name: 'Recovery Pace', kind: 'counter', fx: 'Can still help defend a counter even after attacking.' },
    safe_hands: { name: 'Safe Hands', kind: 'keeper', fx: 'Keeper bonus to the save threshold.' },
  };
  ACADEMY.TRAITS = TRAITS;

  function has(player, traitId) { return player && player.traits && player.traits.indexOf(traitId) !== -1; }

  // ---------------------------------------------------------------------
  // Shirt-number modifiers. Deliberately generic/data-driven so a future
  // relic catalogue can hang more of these off shirt numbers without a new
  // code path (per prompt §2 "design the data structure to support...").
  // ---------------------------------------------------------------------
  function isMirrorDigits(n) { return n >= 11 && n <= 99 && Math.floor(n / 10) === n % 10; }
  var SHIRT_EFFECTS = [
    { id: 'lucky_seven', test: function (p, finisherId) { return p.shirtNumber === 7 && p.id === finisherId; }, bonus: 6 },
    { id: 'number_ten', test: function (p, finisherId) { return p.shirtNumber === 10 && p.id !== finisherId; }, bonus: 6 },
    { id: 'mirror_digits', test: function (p, finisherId) { return p.id === finisherId && isMirrorDigits(p.shirtNumber); }, bonus: 5 },
  ];
  ACADEMY.SHIRT_EFFECTS = SHIRT_EFFECTS;

  // ---------------------------------------------------------------------
  // Offensive combinations. Checked in priority order; first match wins
  // for Phase 1 (stacking multiple combos is a relic-era concern — out of
  // scope for a relic-free first match). Combinations stay hidden from the
  // UI until this function has actually run post-confirmation — nothing
  // here is ever called before the manager locks in participants+finisher.
  // ---------------------------------------------------------------------
  var COMBINATIONS = [
    {
      id: 'solo_masterclass', name: 'Solo Masterclass', size: 1, bonus: 10,
      test: function (ps, finisherId) { return ps.length === 1 && has(ps[0], 'solo_run') && ps[0].id === finisherId; },
    },
    {
      // Baseline "individual brilliance" fallback — a solo attempt with no
      // Solo Run investment is still a recognised attempt, not a blank:
      // per the brief, solo should have *some* legitimate chance early,
      // not be reduced to zero outside a specialised build.
      id: 'individual_brilliance', name: 'Individual Brilliance', size: 1, bonus: 5,
      test: function (ps) { return ps.length === 1; },
    },
    {
      id: 'through_ball', name: 'Through Ball', size: 2, bonus: 18,
      test: function (ps, finisherId) {
        var finisher = ps.filter(function (p) { return p.id === finisherId; })[0];
        var others = ps.filter(function (p) { return p.id !== finisherId; });
        return ps.length >= 2 && finisher && has(finisher, 'finisher_instinct') && others.some(function (p) { return has(p, 'playmaker'); });
      },
    },
    {
      id: 'cross_header', name: 'Cross & Header', size: 2, bonus: 20,
      test: function (ps, finisherId) {
        var finisher = ps.filter(function (p) { return p.id === finisherId; })[0];
        var others = ps.filter(function (p) { return p.id !== finisherId; });
        return ps.length >= 2 && finisher && has(finisher, 'aerial_threat') &&
          others.some(function (p) { return p.position === 'W' || p.position === 'FB'; });
      },
    },
    {
      id: 'overlap', name: 'Overlap', size: 2, bonus: 16,
      test: function (ps) {
        if (ps.length !== 2) return false;
        var pos = ps.map(function (p) { return p.position; });
        return pos.indexOf('FB') !== -1 && pos.indexOf('W') !== -1;
      },
    },
    {
      id: 'tiki_taka', name: 'Tiki-Taka', size: 3, bonus: 10,
      test: function (ps) { return ps.length === 3; },
    },
    {
      id: 'one_two', name: 'One-Two', size: 2, bonus: 10,
      test: function (ps) { return ps.length === 2; },
    },
  ];
  ACADEMY.COMBINATIONS = COMBINATIONS;

  var DEFENCE_COMBOS = [
    {
      id: 'defensive_wall', name: 'Defensive Wall', bonus: 18,
      test: function (es) { return es.length >= 2 && es.filter(function (p) { return has(p, 'stopper'); }).length >= 2; },
    },
    {
      id: 'cover_recover', name: 'Cover & Recover', bonus: 14,
      test: function (es) {
        return es.some(function (p) { return has(p, 'interceptor'); }) && es.some(function (p) { return has(p, 'tackler'); });
      },
    },
  ];
  ACADEMY.DEFENCE_COMBOS = DEFENCE_COMBOS;

  function detectCombo(list, participants, finisherId) {
    for (var i = 0; i < list.length; i++) {
      if (list[i].test(participants, finisherId)) return list[i];
    }
    return null;
  }

  // ---------------------------------------------------------------------
  // Match state
  // ---------------------------------------------------------------------
  function buildPlayerInstance(def) {
    // playerInstanceId !== playerDefinitionId so a future "duplicate
    // player" system (two copies of the same footballer) has somewhere to
    // live without touching this shape again.
    var base = BASE_VALUES[def.position];
    return {
      id: def.id,                       // instance id (unique even for duplicates)
      defId: def.defId || def.id,       // underlying footballer identity
      name: def.name,
      position: def.position,
      shirtNumber: def.shirtNumber,
      traits: def.traits || [],
      baseAttack: base.attack,
      baseDefence: base.defence,
      keeperBase: def.position === 'GK' ? base.keeper : null,
      isReserve: !!def.isReserve,
    };
  }

  function createTeam(def, side) {
    var players = {};
    var starterIds = [];
    var reserveIds = [];
    def.squad.forEach(function (p) {
      var inst = buildPlayerInstance(p);
      players[inst.id] = inst;
      if (inst.isReserve) reserveIds.push(inst.id); else starterIds.push(inst.id);
    });
    var gk = starterIds.filter(function (id) { return players[id].position === 'GK'; })[0];
    var outfieldStarters = starterIds.filter(function (id) { return id !== gk; });
    return {
      id: def.id,
      name: def.name,
      side: side,
      players: players,
      gkId: gk,
      reserveIds: reserveIds,
      score: 0,
      recyclesLeft: CONFIG.recyclesPerMatch,
      subsLeft: CONFIG.manualSubsPerMatch,
      // Rotation pools: available / resting (id -> situations left) / used (temporarily aside, same thing as resting with 0 recorded separately for clarity)
      attackPool: { available: outfieldStarters.slice(), resting: {} },
      defencePool: CONFIG.separateRotations
        ? { available: outfieldStarters.slice(), resting: {} }
        : null, // null => share attackPool when separateRotations is false
      usedReserves: [],
      combosDiscovered: {},   // display-only memory of names once seen; never gates hiding
      comboLevel: {},         // training placeholder, unused in Phase 1
      log: [],
    };
  }

  ACADEMY.createMatchState = function (teamADef, teamBDef, opts) {
    opts = opts || {};
    var state = {
      seed: opts.seed != null ? opts.seed : 1,
      rngA: opts.seed != null ? opts.seed : 1,
      config: CONFIG,
      half: 1,
      situationIndex: 0,      // index within the current half, across both teams
      attacksTakenThisHalf: { A: 0, B: 0 },
      phase: 'kickoff',       // kickoff -> inSitu -> halftime -> inSitu -> final
      teams: { A: createTeam(teamADef, 'A'), B: createTeam(teamBDef, 'B') },
      order: [],              // sequence of {half, team} ordinary situations, built at start
      cursor: 0,
      current: null,          // the live situation being decided, or null between situations
      pendingCounter: null,
      finished: false,
      log: [],
    };
    buildOrder(state);
    return state;
  };

  function buildOrder(state) {
    var order = [];
    for (var h = 1; h <= CONFIG.halves; h++) {
      for (var i = 0; i < CONFIG.attacksPerTeamPerHalf; i++) {
        order.push({ half: h, team: 'A' });
        order.push({ half: h, team: 'B' });
      }
    }
    state.order = order;
  }

  function otherSide(side) { return side === 'A' ? 'B' : 'A'; }

  // ---------------------------------------------------------------------
  // Rotation
  // ---------------------------------------------------------------------
  function poolFor(team, kind) {
    // kind: 'attack' | 'defence'
    if (kind === 'defence' && team.defencePool) return team.defencePool;
    return team.attackPool;
  }

  function tickRest(pool) {
    Object.keys(pool.resting).forEach(function (id) {
      pool.resting[id] -= 1;
      if (pool.resting[id] <= 0) {
        delete pool.resting[id];
        pool.available.push(id);
      }
    });
  }

  // Weighted sampling without replacement (the "exponential key" method):
  // draw one uniform per candidate, key = -ln(u)/weight, take the n lowest
  // keys. Deterministic given state.rngA; consumes exactly ids.length draws.
  function weightedSampleWithoutReplacement(state, ids, weightFn, n) {
    var keyed = ids.map(function (id) {
      var w = Math.max(0.01, weightFn(id));
      var u = Math.max(1e-9, rand(state));
      return { id: id, key: -Math.log(u) / w };
    });
    keyed.sort(function (a, b) { return a.key - b.key; });
    return keyed.slice(0, n).map(function (k) { return k.id; });
  }

  function weightFnFor(team, kind) {
    return function (id) {
      var pos = team.players[id].position;
      var w = ROTATION_WEIGHTS[pos];
      return w ? (kind === 'defence' ? w.defence : w.attack) : 1;
    };
  }

  function reshuffleIfEmpty(team, pool) {
    if (pool.available.length > 0) return;
    // 1) bring in an unused reserve if one exists and fits an outfield slot
    var reserve = team.reserveIds.filter(function (id) { return team.usedReserves.indexOf(id) === -1; })[0];
    if (reserve) {
      team.usedReserves.push(reserve);
      pool.available.push(reserve);
      return;
    }
    // 2) otherwise bring back whoever is resting soonest (GDD: "re-shuffle
    // with reserves when the pool is empty"; with none left, the match
    // must still be able to continue, so shorten the longest rest).
    var ids = Object.keys(pool.resting);
    if (ids.length === 0) return; // nothing to do (shouldn't happen with an 11-man squad)
    ids.sort(function (a, b) { return pool.resting[a] - pool.resting[b]; });
    delete pool.resting[ids[0]];
    pool.available.push(ids[0]);
  }

  // Mode A: weighted sample, no replacement, from whoever is currently
  // eligible (not resting). Cooldown (resting) is the only anti-repeat
  // mechanism; high-weight positions still turn up often, but any single
  // instance can't appear two situations in a row.
  function drawModeA(state, team, kind, pool, excludeIds, n) {
    var candidates = pool.available.filter(function (id) { return excludeIds.indexOf(id) === -1; });
    return weightedSampleWithoutReplacement(state, candidates, weightFnFor(team, kind), Math.min(n, candidates.length));
  }

  // Mode B: a weighted-shuffled cycle of the WHOLE currently-assigned
  // roster subset (available ∪ resting), consumed without replacement;
  // refreshed (reshuffled) only once exhausted. Guarantees every eligible
  // player appears before anyone repeats, at the cost of ignoring
  // short-term cooldown as a separate concept.
  function drawModeB(state, team, kind, pool, excludeIds, n) {
    var roster = pool.available.concat(Object.keys(pool.resting));
    if (!pool.cycle || pool.cycle.rosterSize !== roster.length || pool.cycle.remaining.length === 0) {
      pool.cycle = {
        rosterSize: roster.length,
        remaining: weightedSampleWithoutReplacement(state, roster, weightFnFor(team, kind), roster.length),
      };
    }
    var chosen = [];
    var skipped = [];
    while (chosen.length < n && pool.cycle.remaining.length > 0) {
      var id = pool.cycle.remaining.shift();
      if (excludeIds.indexOf(id) !== -1 || pool.available.indexOf(id) === -1) { skipped.push(id); continue; }
      chosen.push(id);
    }
    // Put back anyone skipped this draw (excluded, or currently resting) so
    // they keep their place for when the cycle reaches them again fairly —
    // re-queued at the back rather than lost.
    pool.cycle.remaining = pool.cycle.remaining.concat(skipped);
    return chosen;
  }

  // Mode C (hybrid, default): Mode A's weighted cooldown-respecting draw,
  // corrected so the five isn't accidentally all-one-bucket (atk/mid/def) —
  // addresses "choosing defenders feels obvious" by keeping a specialised
  // alternative on offer when the squad has one available.
  function drawModeC(state, team, kind, pool, excludeIds, n) {
    var candidates = pool.available.filter(function (id) { return excludeIds.indexOf(id) === -1; });
    var chosen = weightedSampleWithoutReplacement(state, candidates, weightFnFor(team, kind), Math.min(n, candidates.length));
    if (chosen.length < 2) return chosen; // nothing meaningful to balance
    var buckets = {};
    chosen.forEach(function (id) { var b = POSITION_BUCKET[team.players[id].position] || 'mid'; buckets[b] = (buckets[b] || 0) + 1; });
    var squadBuckets = {};
    candidates.forEach(function (id) { squadBuckets[POSITION_BUCKET[team.players[id].position] || 'mid'] = true; });
    ['atk', 'mid', 'def'].forEach(function (needBucket) {
      if (buckets[needBucket] || !squadBuckets[needBucket]) return; // already covered, or squad has none of this bucket at all
      var replacementPool = candidates.filter(function (id) {
        return chosen.indexOf(id) === -1 && (POSITION_BUCKET[team.players[id].position] || 'mid') === needBucket;
      });
      if (!replacementPool.length) return;
      var pick = weightedSampleWithoutReplacement(state, replacementPool, weightFnFor(team, kind), 1)[0];
      // Replace the chosen member from the most over-represented bucket.
      var worstBucket = Object.keys(buckets).sort(function (a, b) { return buckets[b] - buckets[a]; })[0];
      var dropIdx = -1;
      for (var i = 0; i < chosen.length; i++) {
        if ((POSITION_BUCKET[team.players[chosen[i]].position] || 'mid') === worstBucket) { dropIdx = i; break; }
      }
      if (dropIdx !== -1) {
        buckets[worstBucket] -= 1;
        buckets[needBucket] = (buckets[needBucket] || 0) + 1;
        chosen[dropIdx] = pick;
      }
    });
    return chosen;
  }

  // Automatic reserve involvement (Phase 1.1 §4), distinct from manual
  // subs and not drawn from that budget: every CONFIG.autoReserveEvery
  // draws from THIS pool, one unused reserve (if any) joins the catchment
  // permanently for the rest of the match — purely additive, no starter is
  // removed. This is what actually makes an 11-reserve squad behave
  // differently from a 5-reserve one within one match: a bigger bench
  // keeps expanding the pool of who can be drawn, a small one caps out.
  function maybeAutoRotateReserve(team, pool) {
    pool.drawCount = (pool.drawCount || 0) + 1;
    if (pool.drawCount % CONFIG.autoReserveEvery !== 0) return;
    var reserve = team.reserveIds.filter(function (id) { return team.usedReserves.indexOf(id) === -1; })[0];
    if (!reserve) return;
    team.usedReserves.push(reserve);
    // A reserve who comes on is eligible everywhere, not just the pool
    // whose cadence happened to trigger it — add to every pool that
    // doesn't already have them.
    [team.attackPool, team.defencePool].forEach(function (p) {
      if (p && p.available.indexOf(reserve) === -1) p.available.push(reserve);
    });
  }

  // The mode-dispatched draw itself, with NO side effects on pool
  // bookkeeping (no tick, no reshuffle, no auto-rotate) — used directly by
  // Recycle, which must not advance unrelated rest timers.
  function drawN(state, team, kind, pool, excludeIds, n) {
    excludeIds = excludeIds || [];
    if (CONFIG.rotationMode === 'A') return drawModeA(state, team, kind, pool, excludeIds, n);
    if (CONFIG.rotationMode === 'B') return drawModeB(state, team, kind, pool, excludeIds, n);
    return drawModeC(state, team, kind, pool, excludeIds, n);
  }

  // A full new situation's draw: advances bookkeeping (rest ticks,
  // reserve reshuffle/auto-rotation) once, then draws.
  function drawFive(state, team, kind, excludeIds) {
    var pool = poolFor(team, kind);
    tickRest(pool);
    reshuffleIfEmpty(team, pool);
    maybeAutoRotateReserve(team, pool);
    var ids = drawN(state, team, kind, pool, excludeIds, CONFIG.situationSize);
    return ids.map(function (id) { return team.players[id]; });
  }

  function availableFive(state, team, kind) {
    return drawFive(state, team, kind, []);
  }
  ACADEMY.availableFive = availableFive;

  // Recycle: drop the unselected members of the current five, draw
  // replacements from everyone ELSE currently eligible (dropped ids
  // explicitly excluded from this one redraw so it's a genuinely
  // different set whenever the pool allows it), and keep the selected
  // ids untouched. Dropped players go to the back of `available` — fit to
  // play again later, just not drawn first — without touching rest timers
  // (no tickRest call here beyond the one inside drawFive for THIS draw).
  ACADEMY.recycle = function (state, side, kind, dropIds) {
    var team = state.teams[side];
    if (team.recyclesLeft <= 0) return { ok: false, reason: 'no-recycles-left' };
    if (!state.current) return { ok: false, reason: 'no-open-situation' };
    var currentFive = (kind === 'defence' ? state.current.defFive : state.current.five) || [];
    var keepIds = currentFive.filter(function (id) { return dropIds.indexOf(id) === -1; });
    var pool = poolFor(team, kind);
    dropIds.forEach(function (id) {
      var idx = pool.available.indexOf(id);
      if (idx !== -1) {
        pool.available.splice(idx, 1);
        pool.available.push(id);
      }
    });
    team.recyclesLeft -= 1;
    // Kept players (the five minus whatever was dropped) are guaranteed to
    // stay; only the dropped slots are refilled, excluding both the
    // dropped ids and the already-kept ones from the redraw so a kept
    // player can't also "win" a replacement slot against themselves.
    var replacements = drawN(state, team, kind, pool, dropIds.concat(keepIds), dropIds.length);
    var newFive = keepIds.concat(replacements).slice(0, CONFIG.situationSize);
    if (kind === 'defence') state.current.defFive = newFive; else state.current.five = newFive;
    return { ok: true, five: newFive.map(function (id) { return team.players[id]; }) };
  };

  function markUsed(pool, ids) {
    ids.forEach(function (id) {
      var idx = pool.available.indexOf(id);
      if (idx !== -1) pool.available.splice(idx, 1);
      // +1: a fresh tickRest() call happens at the START of the very next
      // draw from this pool — without the +1 that first tick immediately
      // zeroes a restSituations=1 entry and restores the player before the
      // next selection even happens (the exact "immediate reuse" bug
      // reported in Phase 1.1 §1, item 2). +1 makes restSituations=N mean
      // "unavailable for N real selections", not N-1.
      pool.resting[id] = CONFIG.restSituations + 1;
    });
  }

  // ---------------------------------------------------------------------
  // Attack resolution
  // ---------------------------------------------------------------------
  function attackTraitBonus(p, finisherId, state, team, breakdown, soloAttack) {
    var sum = 0;
    if (has(p, 'finisher_instinct') && p.id === finisherId) { sum += 14; breakdown.push([p.name, 'Finisher', 14]); }
    if (has(p, 'playmaker') && p.id !== finisherId) { sum += 8; breakdown.push([p.name, 'Playmaker', 8]); }
    // Solo Run and Dribbler are explicitly "when he is the only outfield
    // attacker" / "finishing alone" — gated on participants.length === 1,
    // not merely on being the finisher, or they'd pay out in a duo/trio too.
    if (has(p, 'dribbler') && p.id === finisherId && soloAttack) { sum += 10; breakdown.push([p.name, 'Dribbler', 10]); }
    if (has(p, 'solo_run') && p.id === finisherId && soloAttack) { sum += 22; breakdown.push([p.name, 'Solo Run', 22]); }
    if (has(p, 'flair') && p.id === finisherId) {
      var times = 0, total = 6;
      breakdown.push([p.name, 'Flair', 6]);
      while (times < Math.min(TRAITS.flair.retrigger.maxTimes, CONFIG.retriggerHardCap) && rand(state) < TRAITS.flair.retrigger.chance) {
        total += 6; times += 1;
        breakdown.push([p.name, 'Flair (retrigger)', 6]);
      }
      sum += total;
    }
    SHIRT_EFFECTS.forEach(function (eff) {
      if (eff.test(p, finisherId)) { sum += eff.bonus; breakdown.push([p.name, '#' + p.shirtNumber + ' ' + eff.id, eff.bonus]); }
    });
    return sum;
  }

  function passiveAttackBonus(fiveIds, participantIds, team, breakdown) {
    // Decision 5A: only players who are in the five AND NOT selected as
    // participants may contribute passively. Nobody outside the five ever
    // does, however rare their relic/Icon might one day be.
    var sum = 0;
    fiveIds.forEach(function (id) {
      if (participantIds.indexOf(id) !== -1) return;
      var p = team.players[id];
      if (has(p, 'engine_support')) { sum += 6; breakdown.push([p.name, 'Engine (passive)', 6]); }
    });
    return sum;
  }

  var DEFENCE_TRAIT_VALUE = { stopper: 14, tackler: 9, interceptor: 9, aerial_defender: 9 };
  // Phase 1.1: the line is now exactly the engaged picks (no auto-filled,
  // unengaged "rest of the line" — see resolveAttack), so every id passed
  // in here is an explicit manual choice and gets full trait value.
  function lineDefenceTraitBonus(lineIds, engagedIds, def, breakdown) {
    var sum = 0;
    lineIds.forEach(function (id) {
      var p = def.players[id];
      Object.keys(DEFENCE_TRAIT_VALUE).forEach(function (t) {
        if (has(p, t)) {
          var v = DEFENCE_TRAIT_VALUE[t];
          sum += v;
          breakdown.push([p.name, TRAITS[t].name, v]);
        }
      });
    });
    return sum;
  }

  function passiveDefenceBonus(fiveIds, engagedIds, team, breakdown) {
    var sum = 0;
    fiveIds.forEach(function (id) {
      if (engagedIds.indexOf(id) !== -1) return;
      var p = team.players[id];
      if (has(p, 'calm_head')) { sum += 5; breakdown.push([p.name, 'Calm Head (passive)', 5]); }
    });
    return sum;
  }

  function keeperValue(team) {
    var gk = team.players[team.gkId];
    var v = gk.keeperBase;
    if (has(gk, 'safe_hands')) v += 8;
    return v;
  }

  function classify(remainder, keeper) {
    if (remainder <= 0) return 'blocked';
    if (remainder <= keeper) return 'saved';
    return 'goal';
  }

  // Core M1-B resolution: no attacker-count scaling on the keeper (explicit
  // instruction), ties favour the defence, no extra randomness on the goal
  // decision itself — every random draw in this engine is for counters and
  // the Flair retrigger only, never for whether a clear goal is a goal.
  function resolveTotals(attackTotal, defenceTotal, keeper) {
    var remainder = attackTotal - defenceTotal;
    return { remainder: remainder, outcome: classify(remainder, keeper), keeper: keeper };
  }
  ACADEMY.resolveTotals = resolveTotals;

  ACADEMY.beginSituation = function (state) {
    if (state.cursor >= state.order.length) { state.phase = 'halftimeOrFinal'; return null; }
    var slot = state.order[state.cursor];
    if (slot.half !== state.half) {
      state.phase = state.half === 1 ? 'halftime' : 'final';
      return null;
    }
    var attackingSide = slot.team;
    var defendingSide = otherSide(attackingSide);
    var atk = state.teams[attackingSide];
    var def = state.teams[defendingSide];
    var five = availableFive(state, atk, 'attack');
    var defFive = availableFive(state, def, 'defence');
    state.current = {
      half: slot.half,
      attackingSide: attackingSide,
      defendingSide: defendingSide,
      five: five.map(function (p) { return p.id; }),
      defFive: defFive.map(function (p) { return p.id; }),
      locked: false,
    };
    return state.current;
  };

  // participantIds: 1-3 ids drawn from state.current.five
  // finisherId: one of participantIds
  // engagedDefenderIds: 0-3 ids drawn from state.current.defFive — a
  // genuine manual choice (Phase 1.1 §5), not auto-filled. Committing more
  // is immediate safety at the cost of fewer passive-eligible players left
  // over; committing fewer keeps players back (passives, future counter
  // coverage) at the cost of a smaller defending line right now.
  ACADEMY.resolveAttack = function (state, participantIds, finisherId, engagedDefenderIds) {
    var cur = state.current;
    if (!cur || cur.locked) return { ok: false, reason: 'no-open-situation' };
    if (participantIds.length < 1 || participantIds.length > CONFIG.maxParticipants) return { ok: false, reason: 'bad-participant-count' };
    if (participantIds.indexOf(finisherId) === -1) return { ok: false, reason: 'finisher-not-in-participants' };

    var atk = state.teams[cur.attackingSide];
    var def = state.teams[cur.defendingSide];
    var participants = participantIds.map(function (id) { return atk.players[id]; });

    var breakdown = { attack: [], defence: [] };
    // Phase 1.1 §10/§11 calibration lever (see CONFIG.attackSizeDiminish):
    // rank participants by their own base attack descending so the
    // strongest contributor is never discounted, then apply a diminishing
    // share to the 2nd/3rd. The breakdown shows the actual contributed
    // (weighted) value, matching what the total adds up to.
    var rankedByBase = participants.slice().sort(function (a, b) { return b.baseAttack - a.baseAttack; });
    var attackBase = 0;
    rankedByBase.forEach(function (p, i) {
      var share = CONFIG.attackSizeDiminish[i] != null ? CONFIG.attackSizeDiminish[i] : 1;
      var contributed = Math.round(p.baseAttack * share);
      attackBase += contributed;
      breakdown.attack.push([p.name, 'Base (' + p.position + ')' + (share < 1 ? ' ×' + share : ''), contributed]);
    });

    // Reveal order follows the brief's §5 sequence: contributions, trait
    // activations (retriggers inline), combination discovery, then passive
    // contributions — the UI replays breakdown.attack in this exact push
    // order, so calculation order and display order are the same thing.
    var soloAttack = participants.length === 1;
    var traitSum = participants.reduce(function (s, p) { return s + attackTraitBonus(p, finisherId, state, atk, breakdown.attack, soloAttack); }, 0);

    var combo = detectCombo(COMBINATIONS, participants, finisherId);
    var comboBonus = combo ? combo.bonus : 0;
    if (combo) { atk.combosDiscovered[combo.id] = true; breakdown.attack.push(['Combination', combo.name, combo.bonus]); }

    var passiveSum = passiveAttackBonus(cur.five, participantIds, atk, breakdown.attack);

    var attackTotal = attackBase + traitSum + passiveSum + comboBonus;

    // Phase 1.1 §5: the defending line is EXACTLY the manager's engaged
    // picks (1-3 from the five, no auto-fill) — no more invisible filler
    // defender appearing regardless of the manual choice. Whoever from the
    // five is left unengaged is passive-eligible (Decision 5A, applied
    // symmetrically to defence), never part of normal coverage. Engaging 0
    // is a legal (very risky) minimal commitment.
    var engagedIds = (engagedDefenderIds || []).slice(0, CONFIG.maxEngagedDefenders).filter(function (id) { return cur.defFive.indexOf(id) !== -1; });
    var lineIds = engagedIds;
    var passiveIds = cur.defFive.filter(function (id) { return lineIds.indexOf(id) === -1; });

    var defenceFull = lineIds.reduce(function (s, id) { return s + def.players[id].baseDefence; }, 0);
    lineIds.forEach(function (id) { breakdown.defence.push([def.players[id].name, 'Base (' + def.players[id].position + ')', def.players[id].baseDefence]); });
    var engagedBonus = lineDefenceTraitBonus(lineIds, engagedIds, def, breakdown.defence);
    var defPassive = passiveDefenceBonus(passiveIds, [], def, breakdown.defence);
    var engaged = engagedIds.map(function (id) { return def.players[id]; });
    var dCombo = detectCombo(DEFENCE_COMBOS, engaged, null);
    var dComboBonus = dCombo ? dCombo.bonus : 0;
    if (dCombo) breakdown.defence.push(['Combination', dCombo.name, dCombo.bonus]);

    var defenceTotal = defenceFull + engagedBonus + defPassive + dComboBonus;
    var keeper = keeperValue(def);
    var result = resolveTotals(attackTotal, defenceTotal, keeper);

    // Rotation: participants (and the finisher, already included) rest.
    markUsed(poolFor(atk, 'attack'), participantIds);
    if (engagedIds.length) markUsed(poolFor(def, 'defence'), engagedIds);

    var record = {
      half: cur.half, attackingSide: cur.attackingSide, defendingSide: cur.defendingSide,
      participantIds: participantIds, finisherId: finisherId, engagedDefenderIds: engagedIds,
      combo: combo ? combo.id : null, defenceCombo: dCombo ? dCombo.id : null,
      attackTotal: attackTotal, defenceTotal: defenceTotal, keeper: keeper,
      remainder: result.remainder, outcome: result.outcome, breakdown: breakdown,
      counter: null,
    };

    if (result.outcome === 'goal') {
      atk.score += 1;
    } else {
      // Attack failed -> roll for a counter. Cannot itself chain further.
      record.counter = maybeCounter(state, cur.attackingSide, cur.defendingSide, participants, !!dCombo);
      if (record.counter && record.counter.outcome === 'goal') def.score += 1;
    }

    state.log.push(record);
    cur.locked = true;
    state.cursor += 1;
    return { ok: true, record: record };
  };

  // ---------------------------------------------------------------------
  // Counter-attacks. Triggered by a failed ordinary attack. Drawn from the
  // ORIGINAL attacking team's uncommitted back line. Cannot chain: a failed
  // counter never rolls another counter, by construction (this function is
  // never called from inside itself).
  // ---------------------------------------------------------------------
  function maybeCounter(state, failedAttackerSide, counterAttackingSide, committedParticipants, defenceComboFired) {
    var exposure = committedParticipants.reduce(function (s, p) { return s + (EXPOSURE[p.position] || 0.3); }, 0);
    var risk = CONFIG.counterBaseRisk + CONFIG.counterPerExposure * exposure;
    risk = Math.min(CONFIG.counterRiskMax, Math.max(CONFIG.counterRiskMin, risk));
    if (defenceComboFired) risk = Math.min(0.97, risk * (1 + CONFIG.defenceComboCounterBoost));
    var roll = rand(state);
    if (roll >= risk) return { happened: false, risk: risk, roll: roll };

    var originalAttackers = state.teams[failedAttackerSide];
    var counterAttackers = state.teams[counterAttackingSide];
    var committedIds = committedParticipants.map(function (p) { return p.id; });
    var pool = poolFor(originalAttackers, 'defence');
    tickRest(pool); // committed attackers are already pulled from the attack pool only
    var backLine = pool.available.filter(function (id) { return committedIds.indexOf(id) === -1; })
      .map(function (id) { return originalAttackers.players[id]; });
    // Recovery Pace: "can still help defend a counter even after attacking"
    // — the one explicit exception to "committed players are unavailable
    // for an immediate counter" (Phase 1.1 §3). Previously a no-op: the
    // filter above unconditionally excluded every committed participant,
    // trait or not, so Recovery Pace could never do what its own
    // description promised.
    committedParticipants.forEach(function (p) {
      if (has(p, 'recovery_pace')) backLine.push(p);
    });

    var hasCB = committedParticipants.some(function (p) { return p.position === 'CB'; });
    var bothFB = committedParticipants.filter(function (p) { return p.position === 'FB'; }).length >= 2;
    var holderAvailable = backLine.some(function (p) { return has(p, 'holder'); });
    var slots = CONFIG.counterDefenderSlots - (hasCB ? 1 : 0) - (bothFB ? 1 : 0) + (holderAvailable ? 1 : 0);
    slots = Math.max(1, Math.min(2, slots));

    backLine.sort(function (a, b) { return b.baseDefence - a.baseDefence; });
    var defenders = backLine.slice(0, slots);
    var counterDefenceTotal = defenders.reduce(function (s, p) { return s + p.baseDefence; }, 0);
    if (defenceComboFired) counterDefenceTotal += CONFIG.defenceComboCounterBonus;

    var counterAttackBase = Object.keys(counterAttackers.players)
      .map(function (id) { return counterAttackers.players[id]; })
      .filter(function (p) { return p.position !== 'GK'; });
    var avgAttack = counterAttackBase.reduce(function (s, p) { return s + p.baseAttack; }, 0) / counterAttackBase.length;
    var counterAttackTotal = avgAttack * CONFIG.counterRushFactor;

    var keeper = keeperValue(originalAttackers);
    var result = resolveTotals(counterAttackTotal, counterDefenceTotal, keeper);
    return {
      happened: true, risk: risk, roll: roll, defenders: defenders.map(function (p) { return p.id; }),
      attackTotal: counterAttackTotal, defenceTotal: counterDefenceTotal, keeper: keeper,
      remainder: result.remainder, outcome: result.outcome,
    };
  }
  ACADEMY.maybeCounter = maybeCounter;

  // ---------------------------------------------------------------------
  // Halftime / substitutions
  // ---------------------------------------------------------------------
  ACADEMY.applySub = function (state, side, outId, inId) {
    var team = state.teams[side];
    if (team.subsLeft <= 0) return { ok: false, reason: 'no-subs-left' };
    if (!team.players[inId]) return { ok: false, reason: 'unknown-incoming-player' };
    [team.attackPool, team.defencePool].forEach(function (pool) {
      if (!pool) return;
      var ai = pool.available.indexOf(outId);
      if (ai !== -1) pool.available.splice(ai, 1, inId);
      else if (pool.resting[outId] != null) { delete pool.resting[outId]; pool.available.push(inId); }
    });
    if (team.gkId === outId) team.gkId = inId;
    var ri = team.reserveIds.indexOf(inId);
    if (ri !== -1) team.usedReserves.push(inId);
    team.subsLeft -= 1;
    return { ok: true };
  };

  ACADEMY.startSecondHalf = function (state) {
    state.half = 2;
    state.phase = 'kickoff';
    state.current = null;
  };

  ACADEMY.isFinished = function (state) { return state.cursor >= state.order.length; };

  root.ACADEMY = ACADEMY;
  if (typeof module !== 'undefined' && module.exports) module.exports = ACADEMY;
}(typeof window !== 'undefined' ? window : global));
