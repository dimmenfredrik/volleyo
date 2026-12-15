// Phase 1 simulation scenarios. Squad variants built on top of the same
// engine/data shape as src/academy/data.js, purely for calibration runs —
// none of this is shipped in the playable prototype.

(function (root) {
'use strict';
var BASE = (typeof module !== 'undefined' && module.exports)
  ? require(require('path').join(__dirname, '..', '..', 'src', 'academy', 'data.js'))
  : root.ACADEMY_DATA;

function P(id, name, position, shirtNumber, traits, isReserve) {
  return { id: id, name: name, position: position, shirtNumber: shirtNumber, traits: traits || [], isReserve: !!isReserve };
}

function genericReserves(prefix, startNum, count) {
  var pool = ['CB', 'FB', 'DM', 'CM', 'W', 'ST'];
  var out = [];
  for (var i = 0; i < count; i++) {
    out.push(P(prefix + '-gen' + i, 'Reserve ' + (startNum + i), pool[i % pool.length], startNum + i, [], true));
  }
  return out;
}

// Baseline squads, unmodified.
var BASELINE_A = BASE.TEAM_A;
var BASELINE_B = BASE.TEAM_B;

// Baseline squads extended to 11 reserves (for the "5 vs 11 reserves"
// rotation comparison asked for in the GDD).
function with11Reserves(team) {
  var clone = { id: team.id + '-11r', name: team.name + ' (11 reserves)', squad: team.squad.slice() };
  clone.squad = clone.squad.concat(genericReserves(team.id, 50, 6));
  return clone;
}

// Extreme-defensive squad ("DX" in MODEL_COMPARISON's terms): every
// outfield player carries a defensive trait, nobody carries an attacking
// one, to test the goalless/draw-rate concern (GDD §4/§6, MODEL_COMPARISON §6).
var DX_SQUAD = {
  id: 'fortress', name: 'Fortress',
  squad: [
    P('dx-gk', 'W. Krantz', 'GK', 1, ['safe_hands']),
    P('dx-cb1', 'E. Dahlberg', 'CB', 4, ['stopper']),
    P('dx-cb2', 'M. Solheim', 'CB', 5, ['stopper']),
    P('dx-fb1', 'A. Vikander', 'FB', 2, ['calm_head']),
    P('dx-fb2', 'J. Brekke', 'FB', 3, ['calm_head']),
    P('dx-dm1', 'R. Haaland', 'DM', 6, ['interceptor']),
    P('dx-dm2', 'C. Fossum', 'DM', 16, ['tackler']),
    P('dx-cm1', 'P. Lunde', 'CM', 8, ['tackler']),
    P('dx-cm2', 'D. Aas', 'CM', 14, ['calm_head']),
    P('dx-am1', 'S. Moe', 'AM', 20, ['aerial_defender']),
    P('dx-w1', 'T. Berge', 'W', 7, ['calm_head']),
    P('dx-r1', 'Reserve 30', 'CB', 30, ['stopper'], true),
    P('dx-r2', 'Reserve 31', 'DM', 31, ['interceptor'], true),
    P('dx-r3', 'Reserve 32', 'CM', 32, [], true),
    P('dx-r4', 'Reserve 33', 'W', 33, [], true),
    P('dx-r5', 'Reserve 34', 'ST', 34, [], true),
  ],
};

// Specialised solo-build squad: one attacker is deliberately stacked with
// every solo-friendly trait and a "lucky" shirt number, to test whether a
// solo build can scale up with investment (GDD/prompt: "a specialised solo
// build should remain capable of succeeding at higher difficulties").
var SOLO_SQUAD = {
  id: 'lone-star', name: 'Lone Star',
  squad: [
    P('solo-gk', 'H. Mork', 'GK', 1, []),
    P('solo-cb1', 'B. Strand', 'CB', 4, []),
    P('solo-cb2', 'G. Thune', 'CB', 5, []),
    P('solo-fb1', 'K. Eide', 'FB', 2, []),
    P('solo-fb2', 'N. Rossi', 'FB', 3, []),
    P('solo-dm1', 'F. Garcia', 'DM', 6, []),
    P('solo-cm1', 'I. Nilsen', 'CM', 8, []),
    P('solo-cm2', 'Y. Aksoy', 'CM', 14, []),
    P('solo-am1', 'O. Berg', 'AM', 20, []),
    P('solo-w1', 'Q. Larsson', 'W', 11, []),
    P('solo-st1', 'The Specialist', 'ST', 7, ['solo_run', 'dribbler', 'flair']),
    P('solo-r1', 'Reserve 40', 'CB', 40, [], true),
    P('solo-r2', 'Reserve 41', 'DM', 41, [], true),
    P('solo-r3', 'Reserve 42', 'CM', 42, [], true),
    P('solo-r4', 'Reserve 43', 'W', 43, [], true),
    P('solo-r5', 'Reserve 44', 'ST', 44, [], true),
  ],
};

// Passive-support squad: several Engine/Calm Head carriers so the
// "passive contributions among unused teammates" direction is actually
// exercised at scale, not just in one unit test.
var PASSIVE_SQUAD = {
  id: 'understudy', name: 'Understudy',
  squad: [
    P('pas-gk', 'L. Fagerli', 'GK', 1, []),
    P('pas-cb1', 'R. Dahl', 'CB', 4, ['calm_head']),
    P('pas-cb2', 'S. Pedersen', 'CB', 5, ['calm_head']),
    P('pas-fb1', 'T. Nystrom', 'FB', 2, ['calm_head']),
    P('pas-fb2', 'U. Solberg', 'FB', 3, []),
    P('pas-dm1', 'V. Haave', 'DM', 6, []),
    P('pas-cm1', 'W. Lid', 'CM', 8, ['engine_support']),
    P('pas-cm2', 'X. Roed', 'CM', 14, ['engine_support']),
    P('pas-am1', 'Y. Saether', 'AM', 20, ['engine_support']),
    P('pas-w1', 'Z. Bakke', 'W', 11, ['finisher_instinct']),
    P('pas-st1', 'A. Gran', 'ST', 9, ['finisher_instinct']),
    P('pas-r1', 'Reserve 50', 'CB', 50, [], true),
    P('pas-r2', 'Reserve 51', 'DM', 51, [], true),
    P('pas-r3', 'Reserve 52', 'CM', 52, ['engine_support'], true),
    P('pas-r4', 'Reserve 53', 'W', 53, [], true),
    P('pas-r5', 'Reserve 54', 'ST', 54, [], true),
  ],
};

var SCENARIOS = {
  BASELINE_A: BASELINE_A, BASELINE_B: BASELINE_B,
  with11Reserves: with11Reserves,
  DX_SQUAD: DX_SQUAD, SOLO_SQUAD: SOLO_SQUAD, PASSIVE_SQUAD: PASSIVE_SQUAD,
};
root.ACADEMY_SCENARIOS = SCENARIOS;
if (typeof module !== 'undefined' && module.exports) module.exports = SCENARIOS;
}(typeof window !== 'undefined' ? window : global));
