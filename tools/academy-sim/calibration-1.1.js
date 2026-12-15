// Phase 1.1 §10/§11 — bounded iterative calibration pass.
//
// Budget per the brief: "a maximum of eight meaningful calibration
// iterations or approximately 60 minutes of calibration work, whichever
// comes first" — this is iteration 1 of that budget. It measures the
// engine as reworked for 1.1 (rotation fix, manual 1-3 defence, Recovery
// Pace fix) against the 8 requested decision policies and the full §11
// measurement set, across several squad matchups (not just Mill End vs
// Parkside), and reports descriptive measurements separately from the
// hard pass/fail targets, per the brief's explicit instruction not to
// falsify or force results to fit.
//
// Run: node tools/academy-sim/calibration-1.1.js

var path = require('path');
var ACADEMY = require(path.join(__dirname, '..', '..', 'src', 'academy', 'engine.js'));
var SIM = require(path.join(__dirname, 'sim.js'));
var DATA = require(path.join(__dirname, '..', '..', 'src', 'academy', 'data.js'));
var SCEN = require(path.join(__dirname, 'scenarios.js'));

// -----------------------------------------------------------------------
// The 8 decision policies required by §10. Each is {attack, defence}.
// -----------------------------------------------------------------------
function hasTrait(p, t) { return (p.traits || []).indexOf(t) !== -1; }

function cloneState(state) { return JSON.parse(JSON.stringify(state)); }

// 1. Random legal — no football knowledge at all.
var randomLegal = {
  attack: SIM.randomAttackPolicy(),
  defence: function (state, situ) {
    var n = ACADEMY.RNG.randInt(state, ACADEMY.CONFIG.maxEngagedDefenders + 1); // 0..3
    var shuffled = ACADEMY.RNG.shuffle(state, situ.defFive);
    return shuffled.slice(0, n);
  },
};

// 2. Highest visible base values — the exact naive strategy the brief's
// external playtest reported ("rewards picking the biggest available
// numbers"), with NO trait awareness at all, always committing the
// maximum legal attackers/defenders.
function rawBaseAttack(p) { return p.baseAttack; }
function rawBaseDefence(p) { return p.baseDefence; }
var highestBase = {
  attack: function (state, situ) {
    var atk = state.teams[situ.attackingSide];
    var five = situ.five.map(function (id) { return atk.players[id]; });
    var ranked = five.slice().sort(function (a, b) { return rawBaseAttack(b) - rawBaseAttack(a); });
    var chosen = ranked.slice(0, 3);
    var finisher = chosen.slice().sort(function (a, b) { return rawBaseAttack(b) - rawBaseAttack(a); })[0];
    return { participantIds: chosen.map(function (p) { return p.id; }), finisherId: finisher.id };
  },
  defence: function (state, situ) {
    var def = state.teams[situ.defendingSide];
    var five = situ.defFive.map(function (id) { return def.players[id]; });
    var ranked = five.slice().sort(function (a, b) { return rawBaseDefence(b) - rawBaseDefence(a); });
    return ranked.slice(0, ACADEMY.CONFIG.maxEngagedDefenders).map(function (p) { return p.id; });
  },
};

// 3. Always-three — fixed attack size 3, base+trait ranked (otherwise
// reasonable play), to isolate "is 3 always correct" per §7.
var alwaysThree = { attack: SIM.smartAttackPolicy(SIM.fixedSize(3)), defence: SIM.smartDefencePolicy() };

// 4. Always-one — fixed attack size 1 (solo), base+trait ranked.
var alwaysOne = { attack: SIM.smartAttackPolicy(SIM.fixedSize(1)), defence: SIM.smartDefencePolicy() };

// 5. Football-informed casual — recognisable football logic (prefers a
// winger+fullback overlap, a nominal striker finishing) but no explicit
// combo-table lookup, weighted toward duos as "the normal choice", and
// occasionally errs (a human-like 15% chance of a visibly worse pick).
var casualSize = SIM.weightedSize({ 1: 0.2, 2: 0.55, 3: 0.25 });
var casual = {
  attack: function (state, situ) {
    var atk = state.teams[situ.attackingSide];
    var five = situ.five.map(function (id) { return atk.players[id]; });
    var err = ACADEMY.RNG.rand(state) < 0.15;
    var roll = ACADEMY.RNG.rand(state);
    var n = Math.min(casualSize(roll), five.length);
    var ranked = five.slice().sort(function (a, b) { return SIM.scoreForAttack(b) - SIM.scoreForAttack(a); });
    var chosen = err ? ACADEMY.RNG.shuffle(state, five).slice(0, n) : ranked.slice(0, n);
    var finisher = chosen.slice().sort(function (a, b) {
      var fa = hasTrait(a, 'finisher_instinct') || a.position === 'ST' ? 10 : 0;
      var fb = hasTrait(b, 'finisher_instinct') || b.position === 'ST' ? 10 : 0;
      return (b.baseAttack + fb) - (a.baseAttack + fa);
    })[0];
    return { participantIds: chosen.map(function (p) { return p.id; }), finisherId: finisher.id };
  },
  defence: function (state, situ) {
    var def = state.teams[situ.defendingSide];
    var five = situ.defFive.map(function (id) { return def.players[id]; });
    var err = ACADEMY.RNG.rand(state) < 0.15;
    var n = err ? ACADEMY.RNG.randInt(state, 4) : 2;
    var ranked = five.slice().sort(function (a, b) { return rawBaseDefence(b) - rawBaseDefence(a); });
    return ranked.slice(0, n).map(function (p) { return p.id; });
  },
};

// 6. Synergy-aware — explicitly looks for the engine's own documented
// combo triggers (through_ball, overlap, defensive_wall, cover_recover)
// before falling back to base+trait ranking.
var synergyAware = {
  attack: function (state, situ) {
    var atk = state.teams[situ.attackingSide];
    var five = situ.five.map(function (id) { return atk.players[id]; });
    var playmaker = five.filter(function (p) { return hasTrait(p, 'playmaker'); })[0];
    var finisherTrait = five.filter(function (p) { return hasTrait(p, 'finisher_instinct'); })[0];
    var fb = five.filter(function (p) { return p.position === 'FB'; })[0];
    var w = five.filter(function (p) { return p.position === 'W'; })[0];
    if (playmaker && finisherTrait && playmaker.id !== finisherTrait.id) {
      return { participantIds: [playmaker.id, finisherTrait.id], finisherId: finisherTrait.id };
    }
    if (fb && w) {
      var fin = (hasTrait(w, 'dribbler') || w.baseAttack >= fb.baseAttack) ? w : fb;
      return { participantIds: [fb.id, w.id], finisherId: fin.id };
    }
    var ranked = five.slice().sort(function (a, b) { return SIM.scoreForAttack(b) - SIM.scoreForAttack(a); });
    var chosen = ranked.slice(0, 2);
    return { participantIds: chosen.map(function (p) { return p.id; }), finisherId: chosen[0].id };
  },
  defence: function (state, situ) {
    var def = state.teams[situ.defendingSide];
    var five = situ.defFive.map(function (id) { return def.players[id]; });
    var stoppers = five.filter(function (p) { return hasTrait(p, 'stopper'); });
    if (stoppers.length >= 2) return stoppers.slice(0, 2).map(function (p) { return p.id; });
    var interceptor = five.filter(function (p) { return hasTrait(p, 'interceptor'); })[0];
    var tackler = five.filter(function (p) { return hasTrait(p, 'tackler'); })[0];
    if (interceptor && tackler) return [interceptor.id, tackler.id];
    var ranked = five.slice().sort(function (a, b) { return rawBaseDefence(b) - rawBaseDefence(a); });
    return ranked.slice(0, 2).map(function (p) { return p.id; });
  },
};

// 7. Experienced strategic — synergy-aware PLUS situational judgement:
// commits a 3rd attacker only when it does not dilute an already-found
// combo pair (a genuine trade-off read, not just combo-table lookup).
//
// An earlier draft of this policy's DEFENCE also deliberately dropped
// engagement by one when the team had Holder/Recovery Pace counter
// assets on the bench, as a "trade safety for counter upside" read.
// Calibration (iteration 1) showed this was net-negative here: this
// harness's defence-policy signature (state, situ) does not expose the
// opponent's actual committed attack size/participants the way the real
// UI does ("show the attackers once locked in" — Phase 1.1 §3), so the
// drop was speculative, not a real response to the visible attack — it
// only cost defenceTotal for no corresponding benefit this harness can
// model, and inflated ALWAYS-THREE's measured win rate as an artifact of
// weakening its own opponent's defence, not of the engine's own balance.
// Removed until sim.js's harness can pass the attacking side's actual
// locked-in pick through to the defence policy.
var experienced = {
  attack: function (state, situ) {
    var base = synergyAware.attack(state, situ);
    var atk = state.teams[situ.attackingSide];
    var five = situ.five.map(function (id) { return atk.players[id]; });
    // If a trio gives an extra solo/duo trait-carrier a seat without
    // diluting the chosen pair, take it — otherwise stay a duo.
    var extra = five.filter(function (p) {
      return base.participantIds.indexOf(p.id) === -1 && (hasTrait(p, 'finisher_instinct') || hasTrait(p, 'playmaker') || hasTrait(p, 'aerial_threat'));
    })[0];
    if (extra && base.participantIds.length === 2) {
      return { participantIds: base.participantIds.concat([extra.id]), finisherId: base.finisherId };
    }
    return base;
  },
  defence: synergyAware.defence,
};

// 8. Perfect-information optimisation — DIAGNOSTIC ONLY, never treated as
// expected human play. Exhaustively tries every legal attack subset
// (size 1-3) and finisher against a CLONE of the real state (discarded
// afterwards), using the engine's own resolveAttack to score each
// candidate by attackTotal, and commits the best. Defence mirrors this
// by trying every legal engagement (0..max) against the known attack.
function perfectAttack(state, situ, opponentDefencePolicy) {
  var atk = state.teams[situ.attackingSide];
  var five = situ.five.map(function (id) { return atk.players[id]; });
  var ids = five.map(function (p) { return p.id; });
  var best = null;
  function subsets(arr) {
    var out = [];
    for (var mask = 1; mask < (1 << arr.length); mask++) {
      var s = [];
      for (var b = 0; b < arr.length; b++) if (mask & (1 << b)) s.push(arr[b]);
      if (s.length <= 3) out.push(s);
    }
    return out;
  }
  subsets(ids).forEach(function (combo) {
    combo.forEach(function (finisherId) {
      var clone = cloneState(state);
      var cSitu = clone.current;
      var defPick = opponentDefencePolicy(clone, { defendingSide: situ.defendingSide, defFive: cSitu.defFive });
      var res = ACADEMY.resolveAttack(clone, combo, finisherId, defPick);
      if (res.ok) {
        var score = res.record.attackTotal + (res.record.outcome === 'goal' ? 1000 : res.record.outcome === 'saved' ? 10 : 0);
        if (!best || score > best.score) best = { score: score, participantIds: combo, finisherId: finisherId };
      }
    });
  });
  return best ? { participantIds: best.participantIds, finisherId: best.finisherId } : SIM.smartAttackPolicy(SIM.fixedSize(2))(state, situ);
}
var perfectInfo = {
  attack: function (state, situ) { return perfectAttack(state, situ, experienced.defence); },
  defence: function (state, situ) {
    var def = state.teams[situ.defendingSide];
    var five = situ.defFive.map(function (id) { return def.players[id]; });
    var ids = five.map(function (p) { return p.id; });
    var best = null;
    for (var mask = 0; mask < (1 << ids.length); mask++) {
      var s = [];
      for (var b = 0; b < ids.length; b++) if (mask & (1 << b)) s.push(ids[b]);
      if (s.length > ACADEMY.CONFIG.maxEngagedDefenders) continue;
      // Can't know the attacker's actual pick here without a second
      // nested exhaustive search; approximate with the base+trait ranked
      // defence total as the proxy score (still diagnostic-only).
      var score = s.reduce(function (sum, id) { return sum + def.players[id].baseDefence; }, 0);
      if (!best || score > best.score) best = { score: score, ids: s };
    }
    return best ? best.ids : [];
  },
};

var POLICIES = {
  '1-random-legal': randomLegal,
  '2-highest-base': highestBase,
  '3-always-three': alwaysThree,
  '4-always-one': alwaysOne,
  '5-casual': casual,
  '6-synergy-aware': synergyAware,
  '7-experienced': experienced,
  '8-perfect-info-DIAGNOSTIC': perfectInfo,
};

module.exports = { POLICIES: POLICIES };

// -----------------------------------------------------------------------
// If run directly: measure.
// -----------------------------------------------------------------------
if (require.main === module) {
  var N = parseInt(process.argv[2] || '2000', 10);
  console.log('=== Phase 1.1 calibration — iteration 1 (N=' + N + '/matchup) ===\n');

  function report(label, teamA, teamB, polAName, polBName) {
    var r = SIM.runBatch(teamA, teamB, function (seed) {
      return { A: POLICIES[polAName], B: POLICIES[polBName] };
    }, N, 90000 + Math.floor(Math.random() * 100000));
    console.log(label + '  [' + polAName + ' vs ' + polBName + ']');
    console.log(
      '  goals/match=' + r.goalsPerMatch.toFixed(2) +
      '  draw%=' + (r.drawRate * 100).toFixed(1) +
      '  goalless%=' + (r.goallessRate * 100).toFixed(1) +
      '  A-win%=' + (r.aWinRate * 100).toFixed(1) +
      '  B-win%=' + (r.bWinRate * 100).toFixed(1));
    console.log(
      '  size1 share=' + (r.attackSize[1].share * 100).toFixed(0) + '% goal%=' + (r.attackSize[1].goalRate == null ? 'n/a' : (r.attackSize[1].goalRate * 100).toFixed(0)) +
      '  size2 share=' + (r.attackSize[2].share * 100).toFixed(0) + '% goal%=' + (r.attackSize[2].goalRate == null ? 'n/a' : (r.attackSize[2].goalRate * 100).toFixed(0)) +
      '  size3 share=' + (r.attackSize[3].share * 100).toFixed(0) + '% goal%=' + (r.attackSize[3].goalRate == null ? 'n/a' : (r.attackSize[3].goalRate * 100).toFixed(0)));
    console.log('  combos=' + JSON.stringify(r.comboCounts) + '  counter-rate=' + (r.counterRatePerAttack * 100).toFixed(1) + '%  counter-goal-share=' + (r.counterGoalShare * 100).toFixed(1) + '%');
    console.log('');
    return r;
  }

  console.log('--- §11 primary targets, mirrored matchups (no systematic side advantage check) ---\n');
  report('Mill End vs Parkside, both EXPERIENCED', DATA.TEAM_A, DATA.TEAM_B, '7-experienced', '7-experienced');
  report('Parkside vs Mill End (swapped sides), both EXPERIENCED', DATA.TEAM_B, DATA.TEAM_A, '7-experienced', '7-experienced');
  report('Balanced mirror (Mill End vs Mill End), both EXPERIENCED', DATA.TEAM_A, SCEN.mirrorOf(DATA.TEAM_A), '7-experienced', '7-experienced');

  console.log('--- §11 "no guaranteed-winning strategy from base values alone" checks ---\n');
  report('Mill End vs Parkside: HIGHEST-BASE vs EXPERIENCED', DATA.TEAM_A, DATA.TEAM_B, '2-highest-base', '7-experienced');
  report('Mill End vs Parkside: HIGHEST-BASE vs HIGHEST-BASE (mirrored)', DATA.TEAM_A, SCEN.mirrorOf(DATA.TEAM_A), '2-highest-base', '2-highest-base');
  report('Mill End vs Parkside: ALWAYS-THREE vs EXPERIENCED', DATA.TEAM_A, DATA.TEAM_B, '3-always-three', '7-experienced');
  report('Mill End vs Parkside: RANDOM-LEGAL vs EXPERIENCED (casual-competitiveness check)', DATA.TEAM_A, DATA.TEAM_B, '1-random-legal', '7-experienced');
  report('Mill End vs Parkside: CASUAL vs EXPERIENCED (casual-competitiveness check)', DATA.TEAM_A, DATA.TEAM_B, '5-casual', '7-experienced');
  report('Mill End vs Parkside: SYNERGY-AWARE vs HIGHEST-BASE', DATA.TEAM_A, DATA.TEAM_B, '6-synergy-aware', '2-highest-base');

  console.log('--- §7 small-attack / specialised-build identities (task 16) ---\n');
  report('Lone Star (solo specialist) vs Parkside: ALWAYS-ONE vs EXPERIENCED', SCEN.SOLO_SQUAD, DATA.TEAM_B, '4-always-one', '7-experienced');
  report('Baseline squad vs Parkside: ALWAYS-ONE vs EXPERIENCED (ordinary solo, no investment)', DATA.TEAM_A, DATA.TEAM_B, '4-always-one', '7-experienced');
  report('Twin Peaks (duo synergy) vs Parkside: SYNERGY-AWARE vs EXPERIENCED', SCEN.DUO_SQUAD, DATA.TEAM_B, '6-synergy-aware', '7-experienced');
  report('Baseline squad vs Parkside: ALWAYS-THREE (uncoordinated trio) vs EXPERIENCED', DATA.TEAM_A, DATA.TEAM_B, '3-always-three', '7-experienced');
  report('Metronome (passing trio identity) vs Parkside: ALWAYS-THREE vs EXPERIENCED (coordinated trio)', SCEN.PASSING_SQUAD, DATA.TEAM_B, '3-always-three', '7-experienced');
  report('Clockwork (lower-base synergy) vs Parkside (high base): SYNERGY-AWARE vs HIGHEST-BASE', SCEN.SYNERGY_SQUAD, DATA.TEAM_B, '6-synergy-aware', '2-highest-base');
  report('Lone Star (solo specialist) vs Fortress (Man-Marking-style defensive specialist): ALWAYS-ONE vs EXPERIENCED', SCEN.SOLO_SQUAD, SCEN.DX_SQUAD, '4-always-one', '7-experienced');

  console.log('--- diagnostic only: perfect-information upper bound (never treated as expected human) ---\n');
  report('Mill End vs Parkside: PERFECT-INFO (diagnostic) vs EXPERIENCED', DATA.TEAM_A, DATA.TEAM_B, '8-perfect-info-DIAGNOSTIC', '7-experienced');
}
