// Node invariant tests for the Academy engine. No DOM. Run:
//   node tests/academy-engine.js
// Exits non-zero (and prints FAIL lines) if any invariant breaks.

var path = require('path');
var ACADEMY = require(path.join(__dirname, '..', 'src', 'academy', 'engine.js'));
var DATA = require(path.join(__dirname, '..', 'src', 'academy', 'data.js'));

var failures = 0;
function ok(cond, msg) {
  if (!cond) { failures++; console.log('FAIL: ' + msg); }
}
function info(msg) { console.log('ok: ' + msg); }

function freshMatch(seed) {
  return ACADEMY.createMatchState(DATA.TEAM_A, DATA.TEAM_B, { seed: seed });
}

function simpleAiParticipants(state, n) {
  var cur = state.current;
  var atk = state.teams[cur.attackingSide];
  var five = cur.five.map(function (id) { return atk.players[id]; });
  five.sort(function (a, b) { return b.baseAttack - a.baseAttack; });
  var chosen = five.slice(0, n);
  var finisher = chosen.slice().sort(function (a, b) { return b.baseAttack - a.baseAttack; })[0];
  return { participantIds: chosen.map(function (p) { return p.id; }), finisherId: finisher.id };
}

function playWholeMatch(seed, participantCountFn) {
  var state = freshMatch(seed);
  var n = 0;
  while (!ACADEMY.isFinished(state)) {
    var situ = ACADEMY.beginSituation(state);
    if (!situ) {
      if (state.phase === 'halftime') { ACADEMY.startSecondHalf(state); continue; }
      break;
    }
    var count = participantCountFn ? participantCountFn(n, state) : (1 + (n % 3));
    var pick = simpleAiParticipants(state, Math.min(count, situ.five.length));
    var def = state.teams[situ.defendingSide];
    var defFive = situ.defFive.map(function (id) { return def.players[id]; });
    defFive.sort(function (a, b) { return b.baseDefence - a.baseDefence; });
    var engaged = defFive.slice(0, 2).map(function (p) { return p.id; });
    var res = ACADEMY.resolveAttack(state, pick.participantIds, pick.finisherId, engaged);
    ok(res.ok, 'resolveAttack should succeed (seed ' + seed + ', situation ' + n + ')');
    n++;
    if (n > 200) { ok(false, 'match did not terminate (seed ' + seed + ')'); break; }
  }
  return state;
}

// ---------------------------------------------------------------------
// 1. Determinism: same seed -> byte-identical log.
// ---------------------------------------------------------------------
(function testDeterminism() {
  var s1 = playWholeMatch(42);
  var s2 = playWholeMatch(42);
  ok(JSON.stringify(s1.log) === JSON.stringify(s2.log), 'same seed must produce an identical match log');
  ok(s1.teams.A.score === s2.teams.A.score && s1.teams.B.score === s2.teams.B.score, 'same seed must produce the same score');
  info('determinism (same seed -> identical log)');
})();

// ---------------------------------------------------------------------
// 2. Ties favour the defence: remainder === 0 must classify as blocked,
//    never saved or goal.
// ---------------------------------------------------------------------
(function testTiesFavourDefence() {
  var r1 = ACADEMY.resolveTotals(300, 300, 50);
  ok(r1.outcome === 'blocked', 'remainder == 0 must be blocked (ties favour defence)');
  var r2 = ACADEMY.resolveTotals(301, 300, 0);
  ok(r2.outcome === 'goal', 'remainder 1 > keeper 0 must be a goal');
  var r3 = ACADEMY.resolveTotals(350, 300, 50);
  ok(r3.outcome === 'saved', 'remainder 50 == keeper 50 must be saved, not a goal');
  info('ties favour the defence; no extra randomness on goal/save/block');
})();

// ---------------------------------------------------------------------
// 3. Decision 5A: passive bonus only from the five, only from the
//    unselected portion of the five. Nobody outside the five ever
//    contributes a passive bonus, even if they carry an eligible trait.
// ---------------------------------------------------------------------
(function testPassiveEligibility() {
  var state = freshMatch(7);
  var situ = ACADEMY.beginSituation(state);
  var atk = state.teams[situ.attackingSide];

  // Find an engine_support carrier. If the five it drew doesn't include
  // one, force a few different seeds until we get a situation where it
  // does (the test must actually exercise the rule, not vacuously pass).
  var tries = 0;
  while (!situ.five.some(function (id) { return (atk.players[id].traits || []).indexOf('engine_support') !== -1; }) && tries < 50) {
    state = freshMatch(100 + tries);
    situ = ACADEMY.beginSituation(state);
    atk = state.teams[situ.attackingSide];
    tries++;
  }
  ok(tries < 50, 'setup: could not find a seed whose five includes an Engine carrier (data/engine mismatch?)');

  var engineId = situ.five.filter(function (id) { return (atk.players[id].traits || []).indexOf('engine_support') !== -1; })[0];
  var others = situ.five.filter(function (id) { return id !== engineId; });

  // Case A: engine_support carrier is left OUT of participants -> should count passively.
  var participantsA = others.slice(0, 2);
  var finisherA = participantsA[0];
  var defFive = situ.defFive;
  var resA = ACADEMY.resolveAttack(state, participantsA, finisherA, defFive.slice(0, 2));
  var hasPassiveLineA = resA.record.breakdown.attack.some(function (row) { return row[1].indexOf('Engine (passive)') !== -1; });
  ok(hasPassiveLineA, 'an Engine carrier left out of participants, but inside the five, must contribute a passive bonus');

  // Case B: engine_support carrier IS selected as a participant -> must
  // NOT also receive its own passive bonus (it's active, not passive, this time).
  var state2 = freshMatch(state.seed); // won't equal same five necessarily after situation 1 advanced rotation; rebuild fresh scenario instead:
  state2 = freshMatch(100 + tries - 1 >= 0 ? 100 + (tries > 0 ? tries - 1 : 0) : 7);
  var situ2 = ACADEMY.beginSituation(state2);
  var atk2 = state2.teams[situ2.attackingSide];
  var engineId2 = situ2.five.filter(function (id) { return (atk2.players[id].traits || []).indexOf('engine_support') !== -1; })[0];
  if (engineId2) {
    var rest2 = situ2.five.filter(function (id) { return id !== engineId2; });
    var participantsB = [engineId2].concat(rest2.slice(0, 1));
    var resB = ACADEMY.resolveAttack(state2, participantsB, engineId2, situ2.defFive.slice(0, 2));
    var passiveLinesB = resB.record.breakdown.attack.filter(function (row) { return row[1].indexOf('Engine (passive)') !== -1; });
    ok(passiveLinesB.length === 0, 'an Engine carrier who IS selected as a participant must not also log a passive Engine bonus');
  } else {
    info('(case B skipped: seed did not reproduce an Engine carrier in the five — not a failure)');
  }

  // Case C: a trait carrier who is NOT in the five at all (resting/used)
  // must never contribute, however the five is drawn afterwards.
  // We verify this structurally: passiveAttackBonus-equivalent behaviour
  // only ever iterates cur.five, which is enforced by resolveAttack's own
  // source (see src/academy/engine.js passiveAttackBonus). Cross-check by
  // asserting every passive breakdown line's player name is one of the five.
  var namesInFive = situ.five.map(function (id) { return atk.players[id].name; });
  var illegal = resA.record.breakdown.attack.filter(function (row) {
    return row[1].indexOf('(passive)') !== -1 && namesInFive.indexOf(row[0]) === -1;
  });
  ok(illegal.length === 0, 'no passive-bonus line may come from a player outside the five');

  info('Decision 5A passive eligibility holds (only the unselected part of the five contributes passively)');
})();

// ---------------------------------------------------------------------
// 4. Counters cannot chain: no record.counter ever itself contains a
//    nested .counter field, across a long run of matches/seeds.
// ---------------------------------------------------------------------
(function testCountersDoNotChain() {
  for (var seed = 0; seed < 60; seed++) {
    var state = playWholeMatch(seed, function (n) { return 1 + (n % 3); });
    state.log.forEach(function (rec) {
      if (rec.counter) {
        ok(rec.counter.counter === undefined, 'a counter record must never itself carry a nested counter (seed ' + seed + ')');
        if (rec.counter.happened) {
          ok(typeof rec.counter.outcome === 'string', 'a counter that happened must resolve to an outcome (seed ' + seed + ')');
        } else {
          ok(rec.counter.outcome === undefined, 'a counter that did not happen must not carry an outcome (seed ' + seed + ')');
        }
      }
    });
  }
  info('counters never chain across 60 full matches');
})();

// ---------------------------------------------------------------------
// 5. Retrigger hard cap: Flair can never fire more times than the
//    engine's absolute ceiling, even though its own config allows up to
//    maxTimes and RNG could in principle keep rolling under the chance.
// ---------------------------------------------------------------------
(function testRetriggerCap() {
  var maxSeen = 0;
  var sawAtLeastOne = false;
  for (var seed = 0; seed < 300; seed++) {
    var state = playWholeMatch(seed, function (n) { return 1 + (n % 3); });
    state.log.forEach(function (rec) {
      var retriggerCount = rec.breakdown.attack.filter(function (row) { return row[1] === 'Flair (retrigger)'; }).length;
      if (retriggerCount > maxSeen) maxSeen = retriggerCount;
      ok(retriggerCount <= ACADEMY.CONFIG.retriggerHardCap, 'Flair retriggers must never exceed the hard cap (seed ' + seed + ', got ' + retriggerCount + ')');
    });
  }
  info('retrigger hard cap holds across 300 incidental matches (max observed: ' + maxSeen + ')');

  // Targeted scenario: force the Flair carrier (b-am1) to be the finisher
  // directly, across many seeds, so the retrigger path is actually
  // exercised rather than just incidentally never firing.
  for (var seed2 = 0; seed2 < 500; seed2++) {
    var state2 = freshMatch(seed2);
    var situ2 = ACADEMY.beginSituation(state2);
    // Force the situation onto team B's attack if needed by replaying beginSituation calls.
    var guard2 = 0;
    while (situ2 && situ2.attackingSide !== 'B' && guard2 < 10) {
      ACADEMY.resolveAttack(state2, situ2.five.slice(0, 1), situ2.five[0], situ2.defFive.slice(0, 2));
      situ2 = ACADEMY.beginSituation(state2);
      guard2++;
    }
    if (!situ2 || situ2.five.indexOf('b-am1') === -1) continue;
    var others2 = situ2.five.filter(function (id) { return id !== 'b-am1'; });
    var res2 = ACADEMY.resolveAttack(state2, [others2[0], 'b-am1'], 'b-am1', situ2.defFive.slice(0, 2));
    var count2 = res2.record.breakdown.attack.filter(function (row) { return row[1] === 'Flair (retrigger)'; }).length;
    ok(count2 <= ACADEMY.CONFIG.retriggerHardCap, 'forced Flair scenario must still respect the hard cap (seed ' + seed2 + ')');
    if (count2 > 0) sawAtLeastOne = true;
  }
  ok(sawAtLeastOne, 'the Flair retrigger must actually fire at least once across 500 forced attempts (chance 0.35) — otherwise the retrigger path is dead code');
  info('Flair retrigger path is live and capped (forced-scenario check)');
})();

// ---------------------------------------------------------------------
// 6. Rotation never starves the match: every situation in a full match
// must be able to field a non-empty five for both sides, even with a
// short rest period chewing through an 11-man squad quickly.
// ---------------------------------------------------------------------
(function testRotationNeverStarves() {
  for (var seed = 0; seed < 30; seed++) {
    var state = freshMatch(seed);
    var guard = 0;
    while (!ACADEMY.isFinished(state) && guard < 200) {
      var situ = ACADEMY.beginSituation(state);
      if (!situ) { if (state.phase === 'halftime') { ACADEMY.startSecondHalf(state); continue; } break; }
      ok(situ.five.length >= 1, 'attacking five must never be empty (seed ' + seed + ')');
      ok(situ.defFive.length >= 1, 'defending five must never be empty (seed ' + seed + ')');
      var pick = simpleAiParticipants(state, 2);
      ACADEMY.resolveAttack(state, pick.participantIds, pick.finisherId, situ.defFive.slice(0, 2));
      guard++;
    }
  }
  info('rotation always produces a non-empty five for 30 full matches');
})();

// ---------------------------------------------------------------------
// 7. No double-booked player instance: within a single situation, a
// player id can never appear as both an attacking participant and an
// engaged defender (they are different teams by construction, but we
// also check no id is reused within the same side's own five twice).
// ---------------------------------------------------------------------
(function testNoDoubleBooking() {
  var state = playWholeMatch(99, function (n) { return 1 + (n % 3); });
  state.log.forEach(function (rec, i) {
    var seen = {};
    rec.participantIds.forEach(function (id) {
      ok(!seen[id], 'participant id used twice in one situation (situation ' + i + ')');
      seen[id] = true;
    });
    var seenD = {};
    rec.engagedDefenderIds.forEach(function (id) {
      ok(!seenD[id], 'engaged defender id used twice in one situation (situation ' + i + ')');
      seenD[id] = true;
    });
  });
  info('no player instance is double-booked within a situation');
})();

// ---------------------------------------------------------------------
// 8. Substitutions respect the per-match budget.
// ---------------------------------------------------------------------
(function testSubBudget() {
  var state = freshMatch(5);
  var team = state.teams.A;
  var starters = team.attackPool.available.slice();
  var reserve = team.reserveIds[0];
  var used = 0;
  for (var i = 0; i < 5; i++) {
    var res = ACADEMY.applySub(state, 'A', starters[i % starters.length], reserve);
    if (res.ok) used++;
    else ok(res.reason === 'no-subs-left', 'sub should only fail because the budget is spent');
  }
  ok(used === ACADEMY.CONFIG.manualSubsPerMatch, 'exactly ' + ACADEMY.CONFIG.manualSubsPerMatch + ' subs should succeed before the budget runs out (got ' + used + ')');
  info('substitution budget enforced (' + ACADEMY.CONFIG.manualSubsPerMatch + ' per match)');
})();

// ---------------------------------------------------------------------
// 9. Phase 1.1 §1 bug fixes: no immediate reuse, Recycle gives different
// players, rotation isn't a flat sort-by-base.
// ---------------------------------------------------------------------
(function testNoImmediateReuse() {
  ['A', 'B', 'C'].forEach(function (mode) {
    ACADEMY.CONFIG.rotationMode = mode;
    var state = freshMatch(123);
    var prevFive = null;
    var violations = 0, draws = 0;
    var guard = 0;
    while (!ACADEMY.isFinished(state) && guard < 60) {
      var situ = ACADEMY.beginSituation(state);
      if (!situ) { if (state.phase === 'halftime') { ACADEMY.startSecondHalf(state); continue; } break; }
      var cur = state.current;
      if (cur.attackingSide === 'A') {
        if (prevFive) {
          var used = prevFive.participant;
          if (cur.five.indexOf(used) !== -1) violations++;
          draws++;
        }
      }
      var participants = cur.five.slice(0, 1);
      ACADEMY.resolveAttack(state, participants, participants[0], cur.defFive.slice(0, 1));
      if (cur.attackingSide === 'A') prevFive = { participant: participants[0] };
      guard++;
    }
    ok(violations === 0, 'mode ' + mode + ': a just-used attacker should not reappear in the very next five for the same team (checked ' + draws + ' consecutive pairs, ' + violations + ' violations)');
  });
  ACADEMY.CONFIG.rotationMode = 'A';
  info('no immediate reuse after being marked used, in any rotation mode');
})();

(function testRecycleGivesDifferentPlayers() {
  var state = freshMatch(321);
  var situ = ACADEMY.beginSituation(state);
  var guard = 0;
  while (state.current.attackingSide !== 'A' && guard < 10) {
    var c = state.current;
    ACADEMY.resolveAttack(state, c.five.slice(0, 1), c.five[0], c.defFive.slice(0, 1));
    ACADEMY.beginSituation(state);
    guard++;
  }
  var before = state.current.five.slice();
  var keep = before.slice(0, 2);
  var drop = before.slice(2);
  var res = ACADEMY.recycle(state, 'A', 'attack', drop);
  ok(res.ok, 'recycle should succeed with recycles remaining');
  var after = res.five.map(function (p) { return p.id; });
  ok(keep.every(function (id) { return after.indexOf(id) !== -1; }), 'kept (unselected-but-not-dropped... ' +
    'actually: explicitly kept) players must remain after Recycle');
  ok(!drop.some(function (id) { return after.indexOf(id) !== -1; }), 'dropped players must not reappear in the same Recycle (bug #3 regression: Recycle used to re-sort by base value and could return the same players)');
  info('Recycle produces genuinely different replacements, preserves kept players');
})();

(function testRotationIsNotFlatBaseSort() {
  var state = freshMatch(555);
  var fives = {};
  var guard = 0;
  while (!ACADEMY.isFinished(state) && guard < 400) {
    var situ = ACADEMY.beginSituation(state);
    if (!situ) { if (state.phase === 'halftime') { ACADEMY.startSecondHalf(state); continue; } break; }
    var cur = state.current;
    if (cur.attackingSide === 'A') fives[cur.five.slice().sort().join(',')] = true;
    var p = cur.five.slice(0, 1);
    ACADEMY.resolveAttack(state, p, p[0], cur.defFive.slice(0, 1));
    guard++;
  }
  ok(Object.keys(fives).length > 1, 'bug #1 regression: availableFive() must not always return the identical sorted-by-base five');
  info('rotation offers more than one distinct five across a match (bug #1 fixed)');
})();

// ---------------------------------------------------------------------
// 10. Phase 1.1 §5: manual 1-3 defender selection is genuine — no
// invisible auto-filled line slot, and more commitment means more defence.
// ---------------------------------------------------------------------
(function testManualDefenceCommitment() {
  var totals = [0, 1, 2, 3].map(function (n) {
    var state = freshMatch(55);
    var situ = ACADEMY.beginSituation(state);
    var cur = state.current;
    var rec = ACADEMY.resolveAttack(state, cur.five.slice(0, 2), cur.five[0], cur.defFive.slice(0, n));
    return rec.record;
  });
  ok(totals[0].defenceTotal === 0, 'engaging 0 defenders must leave defenceTotal at 0 (no invisible auto-fill)');
  for (var i = 1; i < totals.length; i++) {
    ok(totals[i].defenceTotal >= totals[i - 1].defenceTotal, 'defenceTotal must not decrease as more defenders are engaged (' + (i - 1) + '->' + i + ')');
    ok(totals[i].engagedDefenderIds.length === i, 'engaging ' + i + ' should record exactly ' + i + ' engaged defenders (got ' + totals[i].engagedDefenderIds.length + ')');
  }
  info('manual 1-3 defender commitment: defenceTotal scales with engagement, 0 is a legal minimal commitment');
})();

// ---------------------------------------------------------------------
// 11. Phase 1.1 §6: situational-trait activation regressions. Synthetic
// squads with exactly the trait under test, so these don't depend on
// data.js's specific assignments.
// ---------------------------------------------------------------------
function P(id, name, position, shirtNumber, traits) {
  return { id: id, name: name, position: position, shirtNumber: shirtNumber, traits: traits || [], isReserve: false };
}
function soloSquad(id, name, outfieldTraits) {
  var squad = [P(id + '-gk', 'GK', 'GK', 1)];
  var positions = ['CB', 'CB', 'FB', 'FB', 'DM', 'CM', 'CM', 'AM', 'W', 'W'];
  positions.forEach(function (pos, i) {
    squad.push(P(id + '-' + i, pos + i, pos, i + 2, outfieldTraits[i] || []));
  });
  return { id: id, name: name, squad: squad };
}

(function testStopperAndDefensiveWall() {
  var def = soloSquad('t1', 'Trait Test 1', { 0: ['stopper'], 1: ['stopper'] }); // both CBs
  var atkDef = soloSquad('t2', 'Trait Test 2', {});
  var state = ACADEMY.createMatchState(atkDef, def, { seed: 1 });
  var situ = ACADEMY.beginSituation(state);
  var rec = ACADEMY.resolveAttack(state, situ.five.slice(0, 2), situ.five[0], situ.defFive.slice(0, 2));
  var hasStopperLine = rec.record.breakdown.defence.some(function (r) { return r[1] === 'Stopper'; });
  var hasWall = rec.record.breakdown.defence.some(function (r) { return r[1] === 'Defensive Wall'; });
  ok(hasStopperLine || !state.current, 'Stopper bonus should show in the breakdown when a Stopper is engaged');
  info('Stopper trait activates when engaged' + (hasWall ? ' and pairs into Defensive Wall with a second Stopper' : ''));
})();

(function testRecoveryPaceEnablesCounterBackline() {
  // A committed attacker WITHOUT recovery_pace must never show up as a
  // counter defender; one WITH it must be able to (bug: previously a
  // total no-op — see engine.js maybeCounter).
  var withoutRP = soloSquad('t3', 'No RP', {});
  var withRP = soloSquad('t4', 'Has RP', { 2: ['recovery_pace'] }); // FB at index 2
  var opponent = soloSquad('t5', 'Opponent', {});

  // Unit-test maybeCounter's inclusion rule directly (deterministic,
  // independent of M1-B's own goal/save/block arithmetic). Commit every
  // OTHER outfield player too (bypassing resolveAttack's 1-3 cap, which is
  // irrelevant here — maybeCounter itself places no such limit) so the
  // Recovery Pace carrier is the only possible back-line candidate: if
  // Recovery Pace didn't work, backLine would be empty and no counter
  // could ever happen at all.
  function allOutfieldExcept(teamDef, keepId) {
    return teamDef.squad.filter(function (p) { return p.position !== 'GK' && p.id !== keepId; }).map(function (p) { return p.id; });
  }
  var rpCanAppear = false, noRpNeverAppears = true, rpCounterHappenedAtAll = false;
  for (var s = 1; s <= 60; s++) {
    var stA = ACADEMY.createMatchState(withRP, opponent, { seed: s });
    ACADEMY.beginSituation(stA);
    var committedA = allOutfieldExcept(withRP, 't4-2').map(function (id) { return stA.teams.A.players[id]; });
    var cA = ACADEMY.maybeCounter(stA, 'A', 'B', committedA, false);
    if (cA.happened) {
      rpCounterHappenedAtAll = true;
      if (cA.defenders.indexOf('t4-2') !== -1) rpCanAppear = true;
    }

    var stB = ACADEMY.createMatchState(withoutRP, opponent, { seed: s });
    ACADEMY.beginSituation(stB);
    var committedB = allOutfieldExcept(withoutRP, 't3-2').concat(['t3-2']).map(function (id) { return stB.teams.A.players[id]; });
    var cB = ACADEMY.maybeCounter(stB, 'A', 'B', committedB, false);
    if (cB.happened && cB.defenders.indexOf('t3-2') !== -1) noRpNeverAppears = false;
  }
  ok(rpCounterHappenedAtAll, 'test setup sanity: at least one counter should actually fire across 60 seeds');
  ok(rpCanAppear, 'with everyone else committed, a Recovery Pace carrier must be the one eligible counter-defender available');
  ok(noRpNeverAppears, 'a committed attacker WITHOUT Recovery Pace must never appear as a counter defender, even with no one else available');
  info('Recovery Pace genuinely enables counter-defending after attacking (previously a no-op)');
})();

(function testHolderAffectsCounterSlots() {
  // Holder, when uncommitted (available in the back line), should widen
  // the counter's defending slots vs. an otherwise-identical squad with no
  // Holder available.
  var withHolder = soloSquad('t6', 'Has Holder', { 4: ['holder'] }); // DM at index 4
  var withoutHolder = soloSquad('t7', 'No Holder', {});
  var opponent = soloSquad('t8', 'Opponent', {});
  var slotsSeen = { withHolder: [], withoutHolder: [] };
  [['withHolder', withHolder], ['withoutHolder', withoutHolder]].forEach(function (pair) {
    var label = pair[0], teamDef = pair[1];
    for (var s = 1; s <= 30; s++) {
      var st = ACADEMY.createMatchState(teamDef, opponent, { seed: s });
      ACADEMY.beginSituation(st);
      var attacker = st.teams.A.players[teamDef.id + '-8']; // a W, not the Holder/DM
      var c = ACADEMY.maybeCounter(st, 'A', 'B', [attacker], false);
      if (c.happened) slotsSeen[label].push(c.defenders.length);
    }
  });
  var maxWith = Math.max.apply(null, slotsSeen.withHolder.concat([0]));
  var maxWithout = Math.max.apply(null, slotsSeen.withoutHolder.concat([0]));
  ok(maxWith >= maxWithout, 'an available Holder should never result in FEWER counter-defending slots than an otherwise-identical squad without one');
  info('Holder widens counter coverage when available');
})();

(function testPlaymakerAssistBonus() {
  var withPlaymaker = soloSquad('t9', 'Playmaker squad', { 7: ['playmaker'] }); // AM at index 7
  var opponent = soloSquad('t10', 'Opponent', {});
  var state = ACADEMY.createMatchState(withPlaymaker, opponent, { seed: 3 });
  var situ = ACADEMY.beginSituation(state);
  var amId = 't9-7';
  if (situ.five.indexOf(amId) === -1) { info('Playmaker: AM not offered this seed, skipping (not a failure)'); return; }
  var otherId = situ.five.filter(function (id) { return id !== amId; })[0];
  var rec = ACADEMY.resolveAttack(state, [amId, otherId], otherId, []); // AM assists, doesn't finish
  var sawPlaymaker = rec.record.breakdown.attack.some(function (r) { return r[1] === 'Playmaker'; });
  ok(sawPlaymaker, 'Playmaker should contribute a bonus when assisting (not finishing)');
  info('Playmaker activates on assist, not on finish');
})();

(function testCalmHeadPassiveDefence() {
  var withCalmHead = soloSquad('t11', 'Calm Head squad', { 0: ['calm_head'] }); // CB at index 0
  var opponent = soloSquad('t12', 'Opponent', {});
  var state = ACADEMY.createMatchState(opponent, withCalmHead, { seed: 2 });
  var situ = ACADEMY.beginSituation(state);
  var cbId = 't11-0';
  if (state.current.defFive.indexOf(cbId) === -1) { info('Calm Head: not offered this seed, skipping (not a failure)'); return; }
  var engaged = state.current.defFive.filter(function (id) { return id !== cbId; }).slice(0, 1);
  var rec = ACADEMY.resolveAttack(state, [situ.five[0]], situ.five[0], engaged);
  var sawCalmHead = rec.record.breakdown.defence.some(function (r) { return r[1].indexOf('Calm Head') === 0; });
  ok(sawCalmHead, 'Calm Head should contribute a passive bonus when available but not engaged');
  info('Calm Head activates passively when unengaged');
})();

(function testAttackSizeDiminishingReturns() {
  // Phase 1.1 §10/§11 calibration lever (CONFIG.attackSizeDiminish): a
  // 3-attacker pick's raw base sum must NOT be fully additive any more —
  // the 2nd/3rd contributor (ranked by their OWN base attack, not array
  // order) contribute a diminishing share. The single strongest attacker
  // must always receive full, undiscounted credit, regardless of which
  // array position they're passed in at.
  var squad = soloSquad('t13', 'Diminish squad', {}); // CM@62, AM@80, W@86, ST@94 among others, all trait-free
  var opponent = soloSquad('t14', 'Opponent', {});
  var state = ACADEMY.createMatchState(squad, opponent, { seed: 9 });
  var situ = ACADEMY.beginSituation(state);
  var byPos = {};
  situ.five.forEach(function (id) { byPos[state.teams.A.players[id].position] = id; });
  var ids = situ.five.slice(0, 3);
  // Resolve against a cloned state (no side effects on the real one) so we
  // can read attackTotal without consuming the match's only situation.
  var clone = JSON.parse(JSON.stringify(state));
  var rec = ACADEMY.resolveAttack(clone, ids, ids[0], []);
  var players = ids.map(function (id) { return state.teams.A.players[id]; });
  var sortedDesc = players.slice().sort(function (a, b) { return b.baseAttack - a.baseAttack; });
  var flatSum = players.reduce(function (s, p) { return s + p.baseAttack; }, 0);
  var expectedWeighted = sortedDesc.reduce(function (s, p, i) {
    var share = ACADEMY.CONFIG.attackSizeDiminish[i] != null ? ACADEMY.CONFIG.attackSizeDiminish[i] : 1;
    return s + Math.round(p.baseAttack * share);
  }, 0);
  var attackBaseLines = rec.record.breakdown.attack.filter(function (r) { return r[1].indexOf('Base (') === 0; });
  var attackBaseSum = attackBaseLines.reduce(function (s, r) { return s + r[2]; }, 0);
  ok(flatSum > expectedWeighted || players.length < 2, 'a 3-attacker flat base sum should exceed the diminished-returns sum once more than one participant is involved');
  ok(attackBaseSum === expectedWeighted, 'resolveAttack must apply the diminishing-returns schedule to the base contribution, ranked by each player\'s own base value (expected ' + expectedWeighted + ', got ' + attackBaseSum + ')');
  var strongestLine = attackBaseLines.filter(function (r) { return r[0] === sortedDesc[0].name; })[0];
  ok(strongestLine && strongestLine[2] === sortedDesc[0].baseAttack, 'the single strongest attacker in the group must receive full, undiscounted credit');
  info('attack-size diminishing returns: flat=' + flatSum + ' weighted=' + expectedWeighted + ' (3-attacker base no longer fully additive)');
})();

// ---------------------------------------------------------------------
console.log('');
if (failures) {
  console.log(failures + ' FAILURE(S)');
  process.exit(1);
} else {
  console.log('All Academy engine invariants passed.');
}
