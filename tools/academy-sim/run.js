// Phase 1 calibration run. Node, no dependencies.
//   node tools/academy-sim/run.js
// Writes a JSON snapshot of every batch to tools/academy-sim/out/ and
// prints a readable summary to stdout. Every batch is seeded and the seed
// range is printed, so any number here can be reproduced exactly.

var fs = require('fs');
var path = require('path');
var sim = require('./sim.js');
var scenarios = require('./scenarios.js');

var OUT_DIR = path.join(__dirname, 'out');
if (!fs.existsSync(OUT_DIR)) fs.mkdirSync(OUT_DIR);

var report = {};
function pct(x) { return (x * 100).toFixed(1) + '%'; }
function round(x, d) { return Math.round(x * Math.pow(10, d)) / Math.pow(10, d); }

function section(title) { console.log('\n== ' + title + ' =='); }

// ---------------------------------------------------------------------
// 1. Baseline calibration: smart AI both sides, weighted attack size.
// ---------------------------------------------------------------------
(function baseline() {
  var N = 4000;
  var policiesFactory = function () {
    return {
      A: { attack: sim.smartAttackPolicy(sim.weightedSize({ 1: 0.25, 2: 0.45, 3: 0.30 })), defence: sim.smartDefencePolicy() },
      B: { attack: sim.smartAttackPolicy(sim.weightedSize({ 1: 0.25, 2: 0.45, 3: 0.30 })), defence: sim.smartDefencePolicy() },
    };
  };
  var out = sim.runBatch(scenarios.BASELINE_A, scenarios.BASELINE_B, policiesFactory, N, 1000);
  report.baseline = out;
  section('1. Baseline (Mill End vs Parkside, smart AI, weighted attack size, N=' + N + ', seeds 1000-' + (1000 + N - 1) + ')');
  console.log('goals/match: ' + round(out.goalsPerMatch, 2) + '  draws: ' + pct(out.drawRate) + '  goalless: ' + pct(out.goallessRate));
  console.log('attack size shares (attempt share / goal rate): '
    + '1=' + pct(out.attackSize[1].share) + '/' + pct(out.attackSize[1].goalRate || 0) + '  '
    + '2=' + pct(out.attackSize[2].share) + '/' + pct(out.attackSize[2].goalRate || 0) + '  '
    + '3=' + pct(out.attackSize[3].share) + '/' + pct(out.attackSize[3].goalRate || 0));
  console.log('counter rate per failed/ordinary attack: ' + pct(out.counterRatePerAttack) + '  counter goal share: ' + pct(out.counterGoalShare));
  console.log('combo counts: ' + JSON.stringify(out.comboCounts));
})();

// ---------------------------------------------------------------------
// 2. Attack-size viability: force 1 / 2 / 3 against the same smart
//    defence, baseline squads both sides. Tests the central "small attack"
//    question honestly (no keeper scaling — per the explicit instruction).
// ---------------------------------------------------------------------
(function attackSizeViability() {
  var N = 2500;
  var results = {};
  [1, 2, 3].forEach(function (size) {
    var policiesFactory = function () {
      return {
        A: { attack: sim.smartAttackPolicy(sim.fixedSize(size)), defence: sim.smartDefencePolicy() },
        B: { attack: sim.smartAttackPolicy(sim.weightedSize({ 1: 0.25, 2: 0.45, 3: 0.30 })), defence: sim.smartDefencePolicy() },
      };
    };
    var out = sim.runBatch(scenarios.BASELINE_A, scenarios.BASELINE_B, policiesFactory, N, 2000 + size * 10000);
    results[size] = out;
  });
  report.attackSizeViability = results;
  section('2. Attack-size viability (Mill End forced to size N, N=' + N + ' each, vs a mixed-size Parkside)');
  [1, 2, 3].forEach(function (size) {
    var out = results[size];
    console.log('size ' + size + ': attempts/match=' + round(out.attackSize[size].attempts / out.n, 2)
      + '  goal rate=' + pct(out.attackSize[size].goalRate || 0)
      + '  A win rate=' + pct(out.aWinRate) + '  draw rate=' + pct(out.drawRate));
  });
})();

// ---------------------------------------------------------------------
// 3. Specialised solo build: does investment make a solo build viable,
//    and is it distinguishable from an uninvested solo attacker?
// ---------------------------------------------------------------------
(function soloInvestment() {
  var N = 2500;
  function policiesFactory() {
    return {
      A: { attack: sim.smartAttackPolicy(sim.fixedSize(1)), defence: sim.smartDefencePolicy() },
      B: { attack: sim.smartAttackPolicy(sim.weightedSize({ 1: 0.25, 2: 0.45, 3: 0.30 })), defence: sim.smartDefencePolicy() },
    };
  }
  var specialist = sim.runBatch(scenarios.SOLO_SQUAD, scenarios.BASELINE_B, policiesFactory, N, 3000);
  var plain = sim.runBatch(scenarios.BASELINE_A, scenarios.BASELINE_B, policiesFactory, N, 3500); // Mill End has no solo-specialist trait stack
  report.soloInvestment = { specialist: specialist, plain: plain };
  section('3. Solo investment (always size 1): specialised build vs an uninvested squad forced the same way (N=' + N + ' each)');
  console.log('specialist (Lone Star, The Specialist #7): goal rate ' + pct(specialist.attackSize[1].goalRate || 0) + '  win rate ' + pct(specialist.aWinRate));
  console.log('plain (Mill End, best-available solo each time): goal rate ' + pct(plain.attackSize[1].goalRate || 0) + '  win rate ' + pct(plain.aWinRate));
})();

// ---------------------------------------------------------------------
// 4. Defensive specialists: mirror and vs baseline.
// ---------------------------------------------------------------------
(function defensiveSpecialists() {
  var N = 2500;
  function policiesFactory() {
    return {
      A: { attack: sim.smartAttackPolicy(sim.weightedSize({ 1: 0.25, 2: 0.45, 3: 0.30 })), defence: sim.smartDefencePolicy() },
      B: { attack: sim.smartAttackPolicy(sim.weightedSize({ 1: 0.25, 2: 0.45, 3: 0.30 })), defence: sim.smartDefencePolicy() },
    };
  }
  var mirror = sim.runBatch(scenarios.DX_SQUAD, scenarios.DX_SQUAD, policiesFactory, N, 4000);
  var vsBaseline = sim.runBatch(scenarios.DX_SQUAD, scenarios.BASELINE_B, policiesFactory, N, 4500);
  report.defensiveSpecialists = { mirror: mirror, vsBaseline: vsBaseline };
  section('4. Defensive specialists (Fortress, N=' + N + ' each)');
  console.log('mirror (Fortress vs Fortress): goals/match ' + round(mirror.goalsPerMatch, 2) + '  draws ' + pct(mirror.drawRate) + '  goalless ' + pct(mirror.goallessRate));
  console.log('vs baseline (Fortress vs Parkside): Fortress win rate ' + pct(vsBaseline.aWinRate) + '  draw ' + pct(vsBaseline.drawRate) + '  Parkside win rate ' + pct(vsBaseline.bWinRate));
})();

// ---------------------------------------------------------------------
// 5. Passive-support squad effect: force size 3 (fewer passive slots
//    left in the five) vs size 2 (more of the five sit out and can
//    contribute passively), same squad, same opponent.
// ---------------------------------------------------------------------
(function passiveSupport() {
  var N = 2500;
  function policiesFactory(size) {
    return function () {
      return {
        A: { attack: sim.smartAttackPolicy(sim.fixedSize(size)), defence: sim.smartDefencePolicy() },
        B: { attack: sim.smartAttackPolicy(sim.weightedSize({ 1: 0.25, 2: 0.45, 3: 0.30 })), defence: sim.smartDefencePolicy() },
      };
    };
  }
  var size2 = sim.runBatch(scenarios.PASSIVE_SQUAD, scenarios.BASELINE_B, policiesFactory(2), N, 5000);
  var size3 = sim.runBatch(scenarios.PASSIVE_SQUAD, scenarios.BASELINE_B, policiesFactory(3), N, 5500);
  report.passiveSupport = { size2: size2, size3: size3 };
  section('5. Passive-support squad (Understudy), attacking with 2 vs 3 (more passive-eligible bystanders at size 2) (N=' + N + ' each)');
  console.log('size 2: A goal rate ' + pct(size2.attackSize[2].goalRate || 0) + '  A win rate ' + pct(size2.aWinRate));
  console.log('size 3: A goal rate ' + pct(size3.attackSize[3].goalRate || 0) + '  A win rate ' + pct(size3.aWinRate));
})();

// ---------------------------------------------------------------------
// 6. Rotation comparison: 5 vs 11 reserves.
// ---------------------------------------------------------------------
(function rotationComparison() {
  var N = 2500;
  function policiesFactory() {
    return {
      A: { attack: sim.smartAttackPolicy(sim.weightedSize({ 1: 0.25, 2: 0.45, 3: 0.30 })), defence: sim.smartDefencePolicy() },
      B: { attack: sim.smartAttackPolicy(sim.weightedSize({ 1: 0.25, 2: 0.45, 3: 0.30 })), defence: sim.smartDefencePolicy() },
    };
  }
  var five = sim.runBatch(scenarios.BASELINE_A, scenarios.BASELINE_B, policiesFactory, N, 6000);
  var eleven = sim.runBatch(scenarios.with11Reserves(scenarios.BASELINE_A), scenarios.BASELINE_B, policiesFactory, N, 6500);
  report.rotationComparison = { fiveReserves: five, elevenReserves: eleven };
  section('6. Rotation: 5 vs 11 reserves on Mill End (N=' + N + ' each)');
  console.log('5 reserves:  goals/match ' + round(five.goalsPerMatch, 2) + '  A win rate ' + pct(five.aWinRate));
  console.log('11 reserves: goals/match ' + round(eleven.goalsPerMatch, 2) + '  A win rate ' + pct(eleven.aWinRate));
  console.log('(a single 2x45-situation match barely touches the bench either way — see report for why this comparison is inconclusive at Phase-1 match length.)');
})();

// ---------------------------------------------------------------------
// 7. Keeper influence: Safe Hands on vs off.
// ---------------------------------------------------------------------
(function keeperInfluence() {
  var N = 2500;
  function withKeeperTrait(team, on) {
    var clone = { id: team.id + (on ? '-sh' : '-nosh'), name: team.name, squad: team.squad.map(function (p) {
      if (p.position !== 'GK') return p;
      var np = Object.assign({}, p, { traits: on ? ['safe_hands'] : [] });
      return np;
    }) };
    return clone;
  }
  function policiesFactory() {
    return {
      A: { attack: sim.smartAttackPolicy(sim.weightedSize({ 1: 0.25, 2: 0.45, 3: 0.30 })), defence: sim.smartDefencePolicy() },
      B: { attack: sim.smartAttackPolicy(sim.weightedSize({ 1: 0.25, 2: 0.45, 3: 0.30 })), defence: sim.smartDefencePolicy() },
    };
  }
  var off = sim.runBatch(scenarios.BASELINE_A, withKeeperTrait(scenarios.BASELINE_B, false), policiesFactory, N, 7000);
  var on = sim.runBatch(scenarios.BASELINE_A, withKeeperTrait(scenarios.BASELINE_B, true), policiesFactory, N, 7500);
  report.keeperInfluence = { safeHandsOff: off, safeHandsOn: on };
  section('7. Keeper influence: Parkside keeper with/without Safe Hands (+8) (N=' + N + ' each)');
  console.log('without Safe Hands: A goal rate vs B ~ A win rate ' + pct(off.aWinRate) + '  goals/match ' + round(off.goalsPerMatch, 2));
  console.log('with Safe Hands:    A win rate ' + pct(on.aWinRate) + '  goals/match ' + round(on.goalsPerMatch, 2));
})();

// ---------------------------------------------------------------------
// 8. AI decision quality: smart vs random.
// ---------------------------------------------------------------------
(function aiQuality() {
  var N = 2500;
  function policiesFactory() {
    return {
      A: { attack: sim.smartAttackPolicy(sim.weightedSize({ 1: 0.25, 2: 0.45, 3: 0.30 })), defence: sim.smartDefencePolicy() },
      B: { attack: sim.randomAttackPolicy(), defence: sim.smartDefencePolicy() },
    };
  }
  var out = sim.runBatch(scenarios.BASELINE_A, scenarios.BASELINE_B, policiesFactory, N, 8000);
  report.aiQuality = out;
  section('8. AI quality: smart Mill End vs random-choice Parkside (same squads, N=' + N + ')');
  console.log('smart-side win rate ' + pct(out.aWinRate) + '  random-side win rate ' + pct(out.bWinRate) + '  draws ' + pct(out.drawRate));
})();

fs.writeFileSync(path.join(OUT_DIR, 'phase1-calibration.json'), JSON.stringify(report, null, 2));
console.log('\nFull JSON written to tools/academy-sim/out/phase1-calibration.json');
