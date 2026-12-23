// Reproduces the three strategies reported in the Phase 1.1 brief,
// against the UNMODIFIED Phase 1 engine (tag: phase1-baseline), before
// any 1.1 changes. No substitutions, no Recycle use. 1000 matches per
// strategy, mirrored (both sides run the same strategy under test),
// since the brief does not specify an opponent policy and a mirrored
// comparison is the most literal reading of "N matches per strategy".
var path = require('path');
var SIM = require(path.join(__dirname, 'sim.js'));
var ACADEMY = require(path.join(__dirname, '..', '..', 'src', 'academy', 'engine.js'));
var DATA = require(path.join(__dirname, '..', '..', 'src', 'academy', 'data.js'));

function fixedAttackPolicy(n) {
  return function (state, situ) {
    var atk = state.teams[situ.attackingSide];
    var five = situ.five.map(function (id) { return atk.players[id]; });
    five.sort(function (a, b) { return b.baseAttack - a.baseAttack; });
    var chosen = five.slice(0, Math.min(n, five.length));
    return { participantIds: chosen.map(function (p) { return p.id; }), finisherId: chosen[0].id };
  };
}

function strongestDefencePolicy(tally) {
  return function (state, situ) {
    var def = state.teams[situ.defendingSide];
    var five = situ.defFive.map(function (id) { return def.players[id]; });
    five.sort(function (a, b) { return b.baseDefence - a.baseDefence; });
    var ids = five.slice(0, 2).map(function (p) { return p.id; });
    if (tally) {
      ids.forEach(function (id) { tally.appearances[id] = (tally.appearances[id] || 0) + 1; });
      var key = ids.slice().sort().join(',');
      tally.sets[key] = (tally.sets[key] || 0) + 1;
      tally.situations++;
    }
    return ids;
  };
}

function runStrategy(name, attackSize) {
  var N = 1000;
  var wins = 0, draws = 0, losses = 0, totalGoals = 0, goalless = 0;
  var tally = { appearances: {}, sets: {}, situations: 0 };
  for (var i = 0; i < N; i++) {
    var seed = 1000 + i;
    var policies = {
      A: { attack: fixedAttackPolicy(attackSize), defence: strongestDefencePolicy(tally) },
      B: { attack: fixedAttackPolicy(attackSize), defence: strongestDefencePolicy(null) },
    };
    var m = SIM.runMatch(DATA.TEAM_A, DATA.TEAM_B, seed, policies);
    var g = m.scoreA + m.scoreB;
    totalGoals += g;
    if (g === 0) goalless++;
    if (m.scoreA > m.scoreB) wins++;
    else if (m.scoreA === m.scoreB) draws++;
    else losses++;
  }
  console.log('--- ' + name + ' (mirrored, N=' + N + ') ---');
  console.log('A win/draw/loss: ' + wins + '/' + draws + '/' + losses +
    '  (' + (100 * wins / N).toFixed(1) + '% / ' + (100 * draws / N).toFixed(1) + '% / ' + (100 * losses / N).toFixed(1) + '%)');
  console.log('Goals/match: ' + (totalGoals / N).toFixed(2) + '   Goalless: ' + (100 * goalless / N).toFixed(1) + '%');
  console.log('Team A defensive situations: ' + tally.situations +
    '   unique 2-player defender sets used: ' + Object.keys(tally.sets).length +
    '   distinct defenders who ever appeared: ' + Object.keys(tally.appearances).length);
  var topSet = Object.keys(tally.sets).sort(function (a, b) { return tally.sets[b] - tally.sets[a]; })[0];
  console.log('Most-used set: ' + topSet + '  (' + tally.sets[topSet] + '/' + tally.situations + ' situations, ' +
    (100 * tally.sets[topSet] / tally.situations).toFixed(1) + '%)');
  console.log('');
}

runStrategy('3 highest-base attackers (first-finisher) / 2 highest-base defenders', 3);
runStrategy('Always solo / 2 highest-base defenders', 1);
runStrategy('Always duo / 2 highest-base defenders', 2);
