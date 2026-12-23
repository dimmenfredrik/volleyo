// Phase 1.1 §4: compare rotation modes A/B/C on variety, for both a
// 5-reserve and an 11-reserve squad. Uses a "smart" AI on both sides (from
// sim.js) so the comparison reflects how the game is actually played, not
// just a synthetic probe.
var path = require('path');
var ACADEMY = require(path.join(__dirname, '..', '..', 'src', 'academy', 'engine.js'));
var SIM = require(path.join(__dirname, 'sim.js'));
var DATA = require(path.join(__dirname, '..', '..', 'src', 'academy', 'data.js'));
var SCEN = require(path.join(__dirname, 'scenarios.js'));

function run(mode, teamA, teamB, n, label) {
  ACADEMY.CONFIG.rotationMode = mode;
  var appearances = {}; // id -> times offered (attack OR defence five)
  var sets = {};
  var totalOffers = 0;
  var policyA = { attack: SIM.smartAttackPolicy(SIM.weightedSize({ 1: 0.2, 2: 0.45, 3: 0.35 })), defence: SIM.smartDefencePolicy() };
  var policyB = { attack: SIM.smartAttackPolicy(SIM.weightedSize({ 1: 0.2, 2: 0.45, 3: 0.35 })), defence: SIM.smartDefencePolicy() };
  var draws = 0, goals = 0;
  for (var i = 0; i < n; i++) {
    var state = ACADEMY.createMatchState(teamA, teamB, { seed: 5000 + i });
    var guard = 0;
    while (!ACADEMY.isFinished(state) && guard < 200) {
      var situ = ACADEMY.beginSituation(state);
      if (!situ) { if (state.phase === 'halftime') { ACADEMY.startSecondHalf(state); continue; } break; }
      var cur = state.current;
      if (cur.attackingSide === 'A') {
        cur.five.forEach(function (id) { appearances[id] = (appearances[id] || 0) + 1; totalOffers++; });
        var key = cur.five.slice().sort().join(',');
        sets[key] = (sets[key] || 0) + 1;
      }
      var atkPick = (cur.attackingSide === 'A' ? policyA : policyB).attack(state, situ);
      var defPick = (cur.defendingSide === 'A' ? policyA : policyB).defence(state, situ);
      var res = ACADEMY.resolveAttack(state, atkPick.participantIds, atkPick.finisherId, defPick);
      if (res.ok && res.record.outcome === 'goal') goals++;
      guard++;
    }
    if (state.teams.A.score === state.teams.B.score) draws++;
  }
  var uniqueSets = Object.keys(sets).length;
  var topSetShare = Math.max.apply(null, Object.values(sets)) / Object.values(sets).reduce(function (a, b) { return a + b; }, 0);
  console.log('[' + label + '] mode ' + mode + ': distinct players offered=' + Object.keys(appearances).length +
    ', unique fives=' + uniqueSets + ', top-five share=' + (100 * topSetShare).toFixed(1) + '%, ' +
    'goals/match=' + (goals / n).toFixed(2) + ', draw%=' + (100 * draws / n).toFixed(1));
}

var N = 800;
['A', 'B', 'C'].forEach(function (mode) { run(mode, DATA.TEAM_A, DATA.TEAM_B, N, '5-reserve'); });
console.log('');
var A11 = SCEN.with11Reserves(DATA.TEAM_A);
var B11 = SCEN.with11Reserves(DATA.TEAM_B);
['A', 'B', 'C'].forEach(function (mode) { run(mode, A11, B11, N, '11-reserve'); });
