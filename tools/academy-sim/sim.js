// Volleyo · The Academy — Phase 1 simulation harness.
// Headless, reuses the exact same engine the playable UI calls
// (src/academy/engine.js) — "the same resolution engine should be usable
// by both gameplay and automated simulations" (Phase 1 brief, §9).
//
// This is NEW code written for Phase 1. The v0.1/v0.2 sim scripts referred
// to in docs/MODEL_COMPARISON_v0.2.md (venne-liga/gdd/sim/) are NOT
// available in this session (outside the repo, in project files) and were
// not recovered — see the Phase 1 report. Nothing here reuses their code;
// only the resolution shape (M1-B) and a couple of reference targets are
// carried over, both already present in the engine/docs.

var path = require('path');
var ACADEMY = require(path.join(__dirname, '..', '..', 'src', 'academy', 'engine.js'));

// ---------------------------------------------------------------------
// AI policies. A "policy" picks participants/finisher for an attack and
// engaged defenders for a defence. Keeping these as swappable functions is
// what lets the same harness answer "solo vs duo vs trio", "smart vs
// random AI", etc. without touching the engine.
// ---------------------------------------------------------------------
function scoreForAttack(p) {
  var bonus = 0;
  ['solo_run', 'dribbler', 'finisher_instinct', 'playmaker', 'aerial_threat', 'flair'].forEach(function (t) {
    if (p.traits.indexOf(t) !== -1) bonus += 6;
  });
  return p.baseAttack + bonus;
}
function scoreForDefence(p) {
  var bonus = 0;
  ['stopper', 'tackler', 'interceptor', 'aerial_defender'].forEach(function (t) {
    if (p.traits.indexOf(t) !== -1) bonus += 6;
  });
  return p.baseDefence + bonus;
}

function smartFinisher(players) {
  var sorted = players.slice().sort(function (a, b) {
    var fa = a.traits.indexOf('finisher_instinct') !== -1 || a.traits.indexOf('dribbler') !== -1 || a.traits.indexOf('solo_run') !== -1 ? 20 : 0;
    var fb = b.traits.indexOf('finisher_instinct') !== -1 || b.traits.indexOf('dribbler') !== -1 || b.traits.indexOf('solo_run') !== -1 ? 20 : 0;
    return (b.baseAttack + fb) - (a.baseAttack + fa);
  });
  return sorted[0];
}

// sizePolicy(n, rng) -> 1|2|3. `rng` is a 0..1 draw supplied by the harness
// so attack-size choice stays reproducible under the match's own seed.
function fixedSize(n) { return function () { return n; }; }
function weightedSize(weights) { // e.g. {1:0.2,2:0.5,3:0.3}
  return function (roll) {
    var acc = 0;
    var sizes = [1, 2, 3];
    for (var i = 0; i < sizes.length; i++) {
      acc += weights[sizes[i]] || 0;
      if (roll < acc) return sizes[i];
    }
    return 3;
  };
}

function smartAttackPolicy(sizePolicy) {
  return function (state, situ) {
    var atk = state.teams[situ.attackingSide];
    var five = situ.five.map(function (id) { return atk.players[id]; });
    var roll = ACADEMY.RNG.rand(state); // consumes from the match's own deterministic stream
    var n = Math.min(sizePolicy(roll), five.length);
    var ranked = five.slice().sort(function (a, b) { return scoreForAttack(b) - scoreForAttack(a); });
    var chosen = ranked.slice(0, n);
    var finisher = smartFinisher(chosen);
    return { participantIds: chosen.map(function (p) { return p.id; }), finisherId: finisher.id };
  };
}

function randomAttackPolicy() {
  return function (state, situ) {
    var n = 1 + Math.floor(ACADEMY.RNG.rand(state) * 3);
    var shuffled = ACADEMY.RNG.shuffle(state, situ.five);
    var chosen = shuffled.slice(0, Math.min(n, shuffled.length));
    var finisher = chosen[ACADEMY.RNG.randInt(state, chosen.length)];
    return { participantIds: chosen, finisherId: finisher };
  };
}

function smartDefencePolicy() {
  return function (state, situ) {
    var def = state.teams[situ.defendingSide];
    var five = situ.defFive.map(function (id) { return def.players[id]; });
    var ranked = five.slice().sort(function (a, b) { return scoreForDefence(b) - scoreForDefence(a); });
    // prefer a matching pair for a defence combo if one exists among the five
    var stoppers = five.filter(function (p) { return p.traits.indexOf('stopper') !== -1; });
    if (stoppers.length >= 2) return stoppers.slice(0, 2).map(function (p) { return p.id; });
    return ranked.slice(0, 2).map(function (p) { return p.id; });
  };
}

// ---------------------------------------------------------------------
// One full match, given two team defs and attack/defence policies for
// each side (so AI-vs-AI, forced-size-vs-AI, etc. are all the same call).
// ---------------------------------------------------------------------
function runMatch(teamADef, teamBDef, seed, policies) {
  var state = ACADEMY.createMatchState(teamADef, teamBDef, { seed: seed });
  var pol = {
    A: policies.A, B: policies.B,
  };
  var attackSizeCounts = { 1: 0, 2: 0, 3: 0 };
  var attackSizeGoals = { 1: 0, 2: 0, 3: 0 };
  var comboCounts = {};
  var counterCount = 0, counterGoals = 0;
  var guard = 0;
  while (!ACADEMY.isFinished(state) && guard < 500) {
    var situ = ACADEMY.beginSituation(state);
    if (!situ) {
      if (state.phase === 'halftime') { ACADEMY.startSecondHalf(state); continue; }
      break;
    }
    var attackPick = pol[situ.attackingSide].attack(state, situ);
    var defPick = pol[situ.defendingSide].defence(state, situ);
    var res = ACADEMY.resolveAttack(state, attackPick.participantIds, attackPick.finisherId, defPick);
    if (!res.ok) { guard++; continue; }
    var n = res.record.participantIds.length;
    attackSizeCounts[n] = (attackSizeCounts[n] || 0) + 1;
    if (res.record.outcome === 'goal') attackSizeGoals[n] = (attackSizeGoals[n] || 0) + 1;
    if (res.record.combo) comboCounts[res.record.combo] = (comboCounts[res.record.combo] || 0) + 1;
    if (res.record.counter) {
      if (res.record.counter.happened) {
        counterCount++;
        if (res.record.counter.outcome === 'goal') counterGoals++;
      }
    }
    guard++;
  }
  return {
    scoreA: state.teams.A.score, scoreB: state.teams.B.score,
    attackSizeCounts: attackSizeCounts, attackSizeGoals: attackSizeGoals,
    comboCounts: comboCounts, counterCount: counterCount, counterGoals: counterGoals,
  };
}

// ---------------------------------------------------------------------
// Batch runner + aggregate stats.
// ---------------------------------------------------------------------
function runBatch(teamADef, teamBDef, policiesFactory, n, seedStart) {
  var totalGoals = 0, draws = 0, goalless = 0;
  var aWins = 0, bWins = 0;
  var sizeCounts = { 1: 0, 2: 0, 3: 0 };
  var sizeGoals = { 1: 0, 2: 0, 3: 0 };
  var comboCounts = {};
  var counterCount = 0, counterGoals = 0;
  var goalsDist = {};
  for (var i = 0; i < n; i++) {
    var seed = seedStart + i;
    var policies = policiesFactory(seed);
    var m = runMatch(teamADef, teamBDef, seed, policies);
    var g = m.scoreA + m.scoreB;
    totalGoals += g;
    goalsDist[g] = (goalsDist[g] || 0) + 1;
    if (g === 0) goalless++;
    if (m.scoreA === m.scoreB) draws++;
    else if (m.scoreA > m.scoreB) aWins++; else bWins++;
    [1, 2, 3].forEach(function (k) { sizeCounts[k] += m.attackSizeCounts[k]; sizeGoals[k] += m.attackSizeGoals[k]; });
    Object.keys(m.comboCounts).forEach(function (k) { comboCounts[k] = (comboCounts[k] || 0) + m.comboCounts[k]; });
    counterCount += m.counterCount; counterGoals += m.counterGoals;
  }
  var out = {
    n: n,
    goalsPerMatch: totalGoals / n,
    drawRate: draws / n,
    goallessRate: goalless / n,
    aWinRate: aWins / n, bWinRate: bWins / n,
    attackSize: {},
    comboCounts: comboCounts,
    counterRatePerAttack: counterCount / (sizeCounts[1] + sizeCounts[2] + sizeCounts[3]),
    counterGoalShare: counterCount ? counterGoals / counterCount : 0,
  };
  [1, 2, 3].forEach(function (k) {
    out.attackSize[k] = {
      attempts: sizeCounts[k],
      share: sizeCounts[k] / (sizeCounts[1] + sizeCounts[2] + sizeCounts[3] || 1),
      goalRate: sizeCounts[k] ? sizeGoals[k] / sizeCounts[k] : null,
    };
  });
  return out;
}

module.exports = {
  runMatch: runMatch, runBatch: runBatch,
  fixedSize: fixedSize, weightedSize: weightedSize,
  smartAttackPolicy: smartAttackPolicy, randomAttackPolicy: randomAttackPolicy,
  smartDefencePolicy: smartDefencePolicy,
  scoreForAttack: scoreForAttack, scoreForDefence: scoreForDefence,
};
