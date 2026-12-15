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
console.log('');
if (failures) {
  console.log(failures + ' FAILURE(S)');
  process.exit(1);
} else {
  console.log('All Academy engine invariants passed.');
}
