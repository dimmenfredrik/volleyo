// Volleyo · The Academy — Phase 1 representative test data.
// Fictional players and clubs (no real names/likenesses), used only to
// exercise the engine and UI. "Equal base values within position" per the
// confirmed direction — all differentiation is traits + shirt number.
//
// TEST DATA — not balanced, not final. Two squads built so the scenarios
// in the Phase 1 brief are actually reachable:
//   - a Solo Run + Dribbler specialist (mirrors the Messi-style example)
//   - a Flair + shirt-number specialist (mirrors the Antony-style example)
//   - a Playmaker/Finisher pair for Through Ball
//   - a Wing/Fullback pair for Overlap and Cross & Header
//   - two Stoppers for Defensive Wall, an Interceptor+Tackler pair for Cover & Recover
//   - Engine/Calm Head passive specialists who are often left out of the five

(function (root) {
  'use strict';

  function P(id, name, position, shirtNumber, traits, isReserve) {
    return { id: id, name: name, position: position, shirtNumber: shirtNumber, traits: traits || [], isReserve: !!isReserve };
  }

  var TEAM_A = {
    id: 'mill-end', name: 'Mill End',
    squad: [
      P('a-gk1', 'J. Varga', 'GK', 1, ['safe_hands']),
      P('a-cb1', 'D. Okafor', 'CB', 4, ['stopper']),
      P('a-cb2', 'R. Petrov', 'CB', 5, ['stopper']),
      P('a-fb1', 'T. Lindgren', 'FB', 2, ['calm_head']),
      P('a-fb2', 'S. Mbeki', 'FB', 3, ['holder']),
      P('a-dm1', 'K. Novak', 'DM', 6, ['interceptor', 'recovery_pace']),
      P('a-cm1', 'A. Reyes', 'CM', 8, ['playmaker']),
      P('a-cm2', 'L. Haugen', 'CM', 10, ['engine_support']),
      P('a-am1', 'F. Duarte', 'AM', 20, ['solo_run', 'dribbler']),
      P('a-w1', 'M. Kowalski', 'W', 7, ['aerial_threat']),
      P('a-w2', 'B. Alassane', 'W', 11, ['finisher_instinct']),
      // reserves
      P('a-r-cb', 'H. Brennan', 'CB', 15, ['tackler'], true),
      P('a-r-dm', 'Y. Tanaka', 'DM', 16, ['calm_head'], true),
      P('a-r-cm', 'E. Costa', 'CM', 17, ['engine_support'], true),
      P('a-r-w', 'O. Fenwick', 'W', 18, ['flair'], true),
      P('a-r-st', 'P. Adeyemi', 'ST', 19, ['finisher_instinct'], true),
    ],
  };

  var TEAM_B = {
    id: 'parkside', name: 'Parkside',
    squad: [
      P('b-gk1', 'C. Dimitriou', 'GK', 1, []),
      P('b-cb1', 'N. Vasquez', 'CB', 4, ['stopper']),
      P('b-cb2', 'G. Olsen', 'CB', 5, ['tackler']),
      P('b-fb1', 'I. Santos', 'FB', 2, ['holder']),
      P('b-fb2', 'W. Dubois', 'FB', 3, ['calm_head']),
      P('b-dm1', 'Q. Baptiste', 'DM', 6, ['interceptor']),
      P('b-cm1', 'Z. Horvat', 'CM', 10, ['playmaker']),
      P('b-cm2', 'U. Eriksen', 'CM', 14, ['engine_support']),
      P('b-am1', 'X. Moreau', 'AM', 21, ['flair']),
      P('b-w1', 'V. Osei', 'W', 7, ['aerial_threat']),
      P('b-w2', 'J. Almeida', 'ST', 9, ['finisher_instinct']),
      // reserves
      P('b-r-cb', 'R. Keane', 'CB', 15, ['stopper'], true),
      P('b-r-fb', 'D. Costa', 'FB', 16, ['recovery_pace'], true),
      P('b-r-am', 'S. Weber', 'AM', 17, ['solo_run', 'dribbler'], true),
      P('b-r-w', 'L. Petersen', 'W', 22, ['calm_head'], true),
      P('b-r-st', 'K. Yilmaz', 'ST', 23, ['finisher_instinct'], true),
    ],
  };

  var ACADEMY_DATA = { TEAM_A: TEAM_A, TEAM_B: TEAM_B };
  root.ACADEMY_DATA = ACADEMY_DATA;
  if (typeof module !== 'undefined' && module.exports) module.exports = ACADEMY_DATA;
}(typeof window !== 'undefined' ? window : global));
