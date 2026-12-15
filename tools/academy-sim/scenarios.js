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

// Mirrored-balance squad: an exact copy of a baseline squad under a
// different name/id, so a "balanced mirrored squads" fixture is
// literally symmetric (Phase 1.1 §12/§11 "no systematic starting-side
// advantage").
function mirrorOf(team, label) {
  return { id: team.id + '-mirror', name: label || (team.name + ' (mirror)'), squad: team.squad.slice() };
}

// Duo-synergy squad: a through_ball pair (playmaker CM feeding a
// finisher_instinct ST) and a natural FB+W overlap pair, so a 2-player
// attack has a genuine, discoverable combo without needing 3 attackers
// or a solo specialist (Phase 1.1 §7/§12 "duo synergy squad").
var DUO_SQUAD = {
  id: 'duo-synergy', name: 'Twin Peaks',
  squad: [
    P('duo-gk', 'E. Hovland', 'GK', 1, []),
    P('duo-cb1', 'F. Aune', 'CB', 4, []),
    P('duo-cb2', 'G. Lie', 'CB', 5, []),
    P('duo-fb1', 'H. Vatne', 'FB', 2, []),
    P('duo-fb2', 'I. Skog', 'FB', 3, []),
    P('duo-dm1', 'J. Wold', 'DM', 6, []),
    P('duo-cm1', 'K. Teigen', 'CM', 8, ['playmaker']),
    P('duo-cm2', 'L. Rydland', 'CM', 14, []),
    P('duo-am1', 'M. Hoff', 'AM', 20, []),
    P('duo-w1', 'N. Kleven', 'W', 11, []),
    P('duo-st1', 'O. Myhre', 'ST', 9, ['finisher_instinct']),
    P('duo-r1', 'Reserve 60', 'CB', 60, [], true),
    P('duo-r2', 'Reserve 61', 'DM', 61, [], true),
    P('duo-r3', 'Reserve 62', 'CM', 62, [], true),
    P('duo-r4', 'Reserve 63', 'W', 63, [], true),
    P('duo-r5', 'Reserve 64', 'ST', 64, [], true),
  ],
};

// Passing/possession squad: engine_support concentrated in midfield so
// trio build-up (Tiki-Taka) is the squad's natural identity, rather than
// a direct-to-finisher approach (Phase 1.1 §12 "passing/possession squad").
var PASSING_SQUAD = {
  id: 'passing', name: 'Metronome',
  squad: [
    P('pass-gk', 'P. Lunde', 'GK', 1, []),
    P('pass-cb1', 'Q. Stav', 'CB', 4, []),
    P('pass-cb2', 'R. Hagen', 'CB', 5, []),
    P('pass-fb1', 'S. Dale', 'FB', 2, ['engine_support']),
    P('pass-fb2', 'T. Lima', 'FB', 3, []),
    P('pass-dm1', 'U. Berge', 'DM', 6, ['playmaker']),
    P('pass-cm1', 'V. Osei', 'CM', 8, ['engine_support']),
    P('pass-cm2', 'W. Tangen', 'CM', 14, ['engine_support']),
    P('pass-am1', 'X. Fjeld', 'AM', 20, ['playmaker']),
    P('pass-w1', 'Y. Ruud', 'W', 11, []),
    P('pass-st1', 'Z. Hatlem', 'ST', 9, []),
    P('pass-r1', 'Reserve 70', 'CB', 70, [], true),
    P('pass-r2', 'Reserve 71', 'DM', 71, [], true),
    P('pass-r3', 'Reserve 72', 'CM', 72, ['engine_support'], true),
    P('pass-r4', 'Reserve 73', 'W', 73, [], true),
    P('pass-r5', 'Reserve 74', 'ST', 74, [], true),
  ],
};

// Counter-attacking squad: Recovery Pace + Holder concentrated on the
// back line so committing players forward still leaves genuine counter
// coverage, paired with pacey no-trait forwards for fast transitions
// (Phase 1.1 §12 "counter-attacking squad").
var COUNTER_SQUAD = {
  id: 'counter', name: 'Breakaway',
  squad: [
    P('ctr-gk', 'A. Sundby', 'GK', 1, ['safe_hands']),
    P('ctr-cb1', 'B. Kolstad', 'CB', 4, ['recovery_pace']),
    P('ctr-cb2', 'C. Haave', 'CB', 5, []),
    P('ctr-fb1', 'D. Nesse', 'FB', 2, ['recovery_pace']),
    P('ctr-fb2', 'E. Opsahl', 'FB', 3, ['holder']),
    P('ctr-dm1', 'F. Skaar', 'DM', 6, ['holder']),
    P('ctr-cm1', 'G. Brenna', 'CM', 8, []),
    P('ctr-cm2', 'H. Lillevik', 'CM', 14, []),
    P('ctr-am1', 'I. Soltvedt', 'AM', 20, []),
    P('ctr-w1', 'J. Ekre', 'W', 11, []),
    P('ctr-st1', 'K. Hoel', 'ST', 9, []),
    P('ctr-r1', 'Reserve 80', 'CB', 80, ['recovery_pace'], true),
    P('ctr-r2', 'Reserve 81', 'DM', 81, [], true),
    P('ctr-r3', 'Reserve 82', 'CM', 82, [], true),
    P('ctr-r4', 'Reserve 83', 'W', 83, [], true),
    P('ctr-r5', 'Reserve 84', 'ST', 84, [], true),
  ],
};

// Lower-base-synergy squad: the combo-enabling traits sit on lower-
// baseAttack positions (CM 62 / DM 48) rather than on the headline
// ST/W slots (94/86), and the ST/W themselves carry NO traits — so the
// "obviously biggest numbers" pick is a legitimate baseline, and the
// synergy pick is a genuinely different, lower-raw-sum alternative
// (Phase 1.1 §11/§12: "some situations reward a lower-base defender [or
// attacker choice] over a higher-base one", tested against an
// unmodified high-base opponent).
var SYNERGY_SQUAD = {
  id: 'synergy', name: 'Clockwork',
  squad: [
    P('syn-gk', 'L. Fjellstad', 'GK', 1, []),
    P('syn-cb1', 'M. Hustad', 'CB', 4, []),
    P('syn-cb2', 'N. Eikeland', 'CB', 5, []),
    P('syn-fb1', 'O. Trana', 'FB', 2, []),
    P('syn-fb2', 'P. Vangen', 'FB', 3, []),
    P('syn-dm1', 'Q. Hoiby', 'DM', 6, ['playmaker']),
    P('syn-cm1', 'R. Austad', 'CM', 8, ['finisher_instinct']),
    P('syn-cm2', 'S. Wiik', 'CM', 14, []),
    P('syn-am1', 'T. Nordal', 'AM', 20, []),
    P('syn-w1', 'U. Presthus', 'W', 11, []),
    P('syn-st1', 'V. Lekven', 'ST', 9, []),
    P('syn-r1', 'Reserve 90', 'CB', 90, [], true),
    P('syn-r2', 'Reserve 91', 'DM', 91, ['playmaker'], true),
    P('syn-r3', 'Reserve 92', 'CM', 92, [], true),
    P('syn-r4', 'Reserve 93', 'W', 93, [], true),
    P('syn-r5', 'Reserve 94', 'ST', 94, [], true),
  ],
};

var SCENARIOS = {
  BASELINE_A: BASELINE_A, BASELINE_B: BASELINE_B,
  with11Reserves: with11Reserves, mirrorOf: mirrorOf,
  DX_SQUAD: DX_SQUAD, SOLO_SQUAD: SOLO_SQUAD, PASSIVE_SQUAD: PASSIVE_SQUAD,
  DUO_SQUAD: DUO_SQUAD, PASSING_SQUAD: PASSING_SQUAD, COUNTER_SQUAD: COUNTER_SQUAD,
  SYNERGY_SQUAD: SYNERGY_SQUAD,
};
root.ACADEMY_SCENARIOS = SCENARIOS;
if (typeof module !== 'undefined' && module.exports) module.exports = SCENARIOS;
}(typeof window !== 'undefined' ? window : global));
