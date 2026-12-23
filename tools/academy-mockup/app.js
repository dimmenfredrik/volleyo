// The Academy — Phase 1 playable prototype controller.
// Vanilla JS, full re-render on every state change (same spirit as
// Classic's render(state) pattern, kept intentionally simple for a
// first playable slice). Talks to the engine ONLY through src/academy/
// engine.js's public functions — no game logic lives in this file beyond
// a small local AI heuristic (deliberately separate from the one in
// tools/academy-sim/sim.js — see the Phase 1 report on that duplication).

(function () {
  'use strict';

  var HUMAN_SIDE = 'A';
  var root = document.getElementById('app');

  var TEST_MODE = /[?&]test=1\b/.test(location.search);

  var FIXTURES = {
    standard: { label: 'Standard first match (relic-free): Mill End vs Parkside', A: ACADEMY_DATA.TEAM_A, B: ACADEMY_DATA.TEAM_B },
  };
  if (TEST_MODE) {
    FIXTURES.standard5r = { label: '[TEST] Mill End (5 reserves, explicit) vs Parkside', A: ACADEMY_DATA.TEAM_A, B: ACADEMY_DATA.TEAM_B };
    FIXTURES.balanced = { label: '[TEST] Mill End vs Mill End (balanced mirrored squads)', A: ACADEMY_DATA.TEAM_A, B: ACADEMY_SCENARIOS.mirrorOf(ACADEMY_DATA.TEAM_A, 'Mill End (mirror)') };
    FIXTURES.fortress = { label: '[TEST] Fortress (defensive specialist) vs Parkside', A: ACADEMY_SCENARIOS.DX_SQUAD, B: ACADEMY_DATA.TEAM_B };
    FIXTURES.lonestar = { label: '[TEST] Lone Star (solo investment) vs Parkside', A: ACADEMY_SCENARIOS.SOLO_SQUAD, B: ACADEMY_DATA.TEAM_B };
    FIXTURES.duo = { label: '[TEST] Twin Peaks (duo synergy) vs Parkside', A: ACADEMY_SCENARIOS.DUO_SQUAD, B: ACADEMY_DATA.TEAM_B };
    FIXTURES.passing = { label: '[TEST] Metronome (passing/possession) vs Parkside', A: ACADEMY_SCENARIOS.PASSING_SQUAD, B: ACADEMY_DATA.TEAM_B };
    FIXTURES.counter = { label: '[TEST] Breakaway (counter-attacking) vs Parkside', A: ACADEMY_SCENARIOS.COUNTER_SQUAD, B: ACADEMY_DATA.TEAM_B };
    FIXTURES.understudy = { label: '[TEST] Understudy (passive-support squad) vs Parkside', A: ACADEMY_SCENARIOS.PASSIVE_SQUAD, B: ACADEMY_DATA.TEAM_B };
    FIXTURES.synergy = { label: '[TEST] Clockwork (lower-base synergy) vs Parkside (high base)', A: ACADEMY_SCENARIOS.SYNERGY_SQUAD, B: ACADEMY_DATA.TEAM_B };
    FIXTURES.eleven = { label: '[TEST] Mill End (11 reserves) vs Parkside', A: ACADEMY_SCENARIOS.with11Reserves(ACADEMY_DATA.TEAM_A), B: ACADEMY_DATA.TEAM_B };
  }

  var local = {
    screen: 'start',
    fixture: 'standard',
    state: null,
    situ: null,
    pick: null,     // { participants:[], finisher:null }
    aiAttack: null, // when human defends: the AI's locked-in attack
    defPick: null,  // { engaged:[] }
    reveal: null,   // built after confirm
    halftimeSubs: { out: '', in: '' },
    lastSeed: null,     // for the dev-mode "replay same seed" control
    seedInput: '',      // dev-mode: a specific seed typed before kickoff
    muted: false,       // reveal sound effects (Phase 1.1 §9)
    revealSkip: false,  // reveal animation skip (Phase 1.1 §9)
  };

  // ---------------------------------------------------------------------
  // Tiny local AI — deliberately simple, separate from the simulation
  // harness's own heuristic (tools/academy-sim/sim.js). Good enough to
  // play against; not meant to be the final "functional AI decisions".
  // ---------------------------------------------------------------------
  function aiScoreAttack(p) {
    var bonus = 0;
    ['solo_run', 'dribbler', 'finisher_instinct', 'playmaker', 'aerial_threat', 'flair'].forEach(function (t) {
      if (p.traits.indexOf(t) !== -1) bonus += 6;
    });
    return p.baseAttack + bonus;
  }
  function aiScoreDefence(p) {
    var bonus = 0;
    ['stopper', 'tackler', 'interceptor', 'aerial_defender'].forEach(function (t) {
      if (p.traits.indexOf(t) !== -1) bonus += 6;
    });
    return p.baseDefence + bonus;
  }
  function aiPickAttack(state, situ) {
    var atk = state.teams[situ.attackingSide];
    var five = situ.five.map(function (id) { return atk.players[id]; });
    var n = 1 + Math.floor(Math.random() * 3); // 1-3, uniform — AI doesn't yet reason about which size is best (documented limitation)
    n = Math.min(n, five.length);
    var ranked = five.slice().sort(function (a, b) { return aiScoreAttack(b) - aiScoreAttack(a); });
    var chosen = ranked.slice(0, n);
    var finisher = chosen.slice().sort(function (a, b) {
      var fa = (a.traits.indexOf('finisher_instinct') !== -1 || a.traits.indexOf('dribbler') !== -1 || a.traits.indexOf('solo_run') !== -1) ? 20 : 0;
      var fb = (b.traits.indexOf('finisher_instinct') !== -1 || b.traits.indexOf('dribbler') !== -1 || b.traits.indexOf('solo_run') !== -1) ? 20 : 0;
      return (b.baseAttack + fb) - (a.baseAttack + fa);
    })[0];
    return { participantIds: chosen.map(function (p) { return p.id; }), finisherId: finisher.id };
  }
  function aiPickDefence(state, situ) {
    var def = state.teams[situ.defendingSide];
    var five = situ.defFive.map(function (id) { return def.players[id]; });
    var stoppers = five.filter(function (p) { return p.traits.indexOf('stopper') !== -1; });
    if (stoppers.length >= 2) return stoppers.slice(0, 2).map(function (p) { return p.id; });
    var ranked = five.slice().sort(function (a, b) { return aiScoreDefence(b) - aiScoreDefence(a); });
    return ranked.slice(0, 2).map(function (p) { return p.id; });
  }

  // ---------------------------------------------------------------------
  // Match flow
  // ---------------------------------------------------------------------
  function startMatch(fixtureKey, seed) {
    var fx = FIXTURES[fixtureKey] || FIXTURES.standard;
    local.fixture = fixtureKey;
    var useSeed = seed != null ? seed : Math.floor(Math.random() * 1e9);
    local.state = ACADEMY.createMatchState(fx.A, fx.B, { seed: useSeed });
    local.lastSeed = useSeed;
    local.revealSkip = false;
    local.screen = 'match';
    advance();
  }

  function advance() {
    local.reveal = null;
    local.pick = { participants: [], finisher: null };
    local.defPick = { engaged: [] };
    local.aiAttack = null;
    if (ACADEMY.isFinished(local.state)) { local.screen = 'final'; render(); return; }
    var situ = ACADEMY.beginSituation(local.state);
    if (!situ) {
      if (local.state.phase === 'halftime') { local.screen = 'halftime'; render(); return; }
      local.screen = 'final'; render(); return;
    }
    local.screen = 'match';
    local.situ = situ;
    if (situ.defendingSide === HUMAN_SIDE) {
      // AI attacks first, then we show it locked-in before the human
      // chooses defence — mirrors the GDD's "show the attackers once
      // their choice is locked, final sum still hidden".
      local.aiAttack = aiPickAttack(local.state, situ);
    }
    render();
  }

  function confirmAttack() {
    var engaged = aiPickDefence(local.state, local.situ);
    var res = ACADEMY.resolveAttack(local.state, local.pick.participants, local.pick.finisher, engaged);
    if (!res.ok) return;
    local.reveal = buildReveal(res.record);
    render();
  }

  function confirmDefence() {
    var res = ACADEMY.resolveAttack(local.state, local.aiAttack.participantIds, local.aiAttack.finisherId, local.defPick.engaged);
    if (!res.ok) return;
    local.reveal = buildReveal(res.record);
    render();
  }

  function buildReveal(record) {
    return { record: record, soundPlayed: false };
  }

  // ---------------------------------------------------------------------
  // Tiny WebAudio cue — "short escalating sound effects if practical"
  // (Phase 1.1 §9). No asset files: three plain oscillator beeps, pitch
  // rising for a goal, flat/falling for a save or block. Muted via
  // local.muted; never throws if WebAudio isn't available.
  // ---------------------------------------------------------------------
  var audioCtx = null;
  function beep(freq, startAt, duration) {
    try {
      if (!audioCtx) audioCtx = new (window.AudioContext || window.webkitAudioContext)();
      var osc = audioCtx.createOscillator();
      var gain = audioCtx.createGain();
      osc.frequency.value = freq;
      osc.type = 'sine';
      gain.gain.setValueAtTime(0.0001, audioCtx.currentTime + startAt);
      gain.gain.exponentialRampToValueAtTime(0.18, audioCtx.currentTime + startAt + 0.02);
      gain.gain.exponentialRampToValueAtTime(0.0001, audioCtx.currentTime + startAt + duration);
      osc.connect(gain); gain.connect(audioCtx.destination);
      osc.start(audioCtx.currentTime + startAt);
      osc.stop(audioCtx.currentTime + startAt + duration + 0.02);
    } catch (e) { /* no WebAudio available — silently skip, never block the game */ }
  }
  function playOutcomeSound(outcome) {
    if (local.muted) return;
    if (outcome === 'goal') { beep(440, 0, 0.12); beep(554, 0.1, 0.12); beep(659, 0.2, 0.2); }
    else if (outcome === 'saved') { beep(330, 0, 0.15); beep(262, 0.12, 0.2); }
    else { beep(220, 0, 0.18); }
  }

  // ---------------------------------------------------------------------
  // Plain-football-language commentary (Phase 1.1 §9) — e.g. "Varga saves
  // it! Only 3 got through the defence, and his keeper value was 28."
  // ---------------------------------------------------------------------
  function commentaryFor(rec) {
    var atk = local.state.teams[rec.attackingSide];
    var finisher = atk.players[rec.finisherId];
    var through = rec.attackTotal - rec.defenceTotal;
    if (rec.outcome === 'goal') {
      return finisher.name + ' scores! ' + through + ' got through the defence against a keeper value of ' + rec.keeper + '.';
    }
    if (rec.outcome === 'saved') {
      var def = local.state.teams[rec.defendingSide];
      var gk = def.players[def.gkId];
      return (gk ? gk.name : 'The keeper') + ' saves it! Only ' + Math.max(0, through) + ' got through the defence, and the keeper value was ' + rec.keeper + '.';
    }
    return 'Blocked — the defence covered everything ' + finisher.name + "'s attack created.";
  }

  function recycle() {
    var team = local.state.teams[local.situ.attackingSide];
    if (team.recyclesLeft <= 0) return;
    var drop = local.situ.five.filter(function (id) { return local.pick.participants.indexOf(id) === -1; });
    var res = ACADEMY.recycle(local.state, local.situ.attackingSide, 'attack', drop);
    if (res.ok) local.situ.five = res.five.map(function (p) { return p.id; });
    render();
  }

  function toggleParticipant(id) {
    var i = local.pick.participants.indexOf(id);
    if (i !== -1) {
      local.pick.participants.splice(i, 1);
      if (local.pick.finisher === id) local.pick.finisher = local.pick.participants[0] || null;
    } else {
      if (local.pick.participants.length >= ACADEMY.CONFIG.maxParticipants) return;
      local.pick.participants.push(id);
      if (!local.pick.finisher) local.pick.finisher = id;
    }
    render();
  }
  function setFinisher(id) {
    if (local.pick.participants.indexOf(id) === -1) return;
    local.pick.finisher = id;
    render();
  }
  function toggleEngaged(id) {
    var i = local.defPick.engaged.indexOf(id);
    if (i !== -1) local.defPick.engaged.splice(i, 1);
    else { if (local.defPick.engaged.length >= ACADEMY.CONFIG.maxEngagedDefenders) return; local.defPick.engaged.push(id); }
    render();
  }

  function applyHalftimeSub() {
    var out = local.halftimeSubs.out, inn = local.halftimeSubs.in;
    if (!out || !inn) return;
    ACADEMY.applySub(local.state, HUMAN_SIDE, out, inn);
    local.halftimeSubs = { out: '', in: '' };
    render();
  }
  function startSecondHalf() {
    ACADEMY.startSecondHalf(local.state);
    advance();
  }

  // ---------------------------------------------------------------------
  // Rendering
  // ---------------------------------------------------------------------
  // Phase 1.1 §8: every card shows BOTH values (never hidden behind
  // showing only the relevant one), with the relevant one visually
  // emphasised — and trait effects are written out as short lines, not
  // hidden behind a hover title, so this works on touch too.
  function traitList(p) {
    return (p.traits || []).map(function (t) {
      var def = ACADEMY.TRAITS[t];
      return '<div class="trait-line"><span class="trait-name">' + (def ? def.name : t) + '</span>'
        + '<span class="trait-fx">' + (def ? def.fx : '') + '</span></div>';
    }).join('');
  }

  function playerRow(p, opts) {
    opts = opts || {};
    var cls = 'player-row';
    if (opts.disabled) cls += ' disabled';
    if (opts.selected) cls += ' selected';
    if (opts.finisher) cls += ' finisher';
    var emphasiseDefence = !!opts.showDefence;
    var values = '<div class="values">'
      + '<div class="val' + (emphasiseDefence ? '' : ' emphasis') + '"><span class="val-label">ATT</span><span class="val-num">' + p.baseAttack + '</span></div>'
      + '<div class="val' + (emphasiseDefence ? ' emphasis' : '') + '"><span class="val-label">DEF</span><span class="val-num">' + p.baseDefence + '</span></div>'
      + '</div>';
    return '<div class="' + cls + '" ' + (opts.act && !opts.disabled ? 'data-act="' + opts.act + '" data-id="' + p.id + '"' : '') + '>'
      + '<div class="num">' + p.shirtNumber + '</div>'
      + '<div class="meta"><div class="name">' + p.name + (opts.finisher ? ' ★' : '') + '</div>'
      + '<div class="sub">' + p.position + '</div>'
      + '<div class="traits">' + traitList(p) + '</div></div>'
      + values
      + (opts.finisherBtn ? '<button data-act="setFinisher" data-id="' + p.id + '" class="ghost small">Finish</button>' : '')
      + '</div>';
  }

  function scoreboard() {
    var s = local.state;
    var half = s.half;
    return '<div class="panel scoreboard">'
      + '<div class="side home"><div>' + s.teams.A.name + '</div><div class="score">' + s.teams.A.score + '</div></div>'
      + '<div class="mid"><div class="clock">Half ' + half + '</div><div class="muted small">Attack ' + (s.cursor) + ' / ' + s.order.length + '</div></div>'
      + '<div class="side away"><div>' + s.teams.B.name + '</div><div class="score">' + s.teams.B.score + '</div></div>'
      + '</div>';
  }

  function pitchView(five, selectedIds, finisherId, engagedIds) {
    // Rough position-based layout, purely illustrative — not a formation engine.
    var lane = { CB: 80, FB: 65, DM: 55, CM: 40, AM: 25, W: 20, ST: 10, GK: 92 };
    var html = '<div class="pitch">';
    five.forEach(function (p, i) {
      var top = (lane[p.position] != null ? lane[p.position] : 50);
      var left = 20 + (i * 15) + (i % 2 === 0 ? 0 : 6);
      var cls = 'chip';
      if (selectedIds && selectedIds.indexOf(p.id) !== -1) cls += ' selected';
      if (finisherId === p.id) cls += ' finisher';
      if (engagedIds && engagedIds.indexOf(p.id) !== -1) cls += ' engaged';
      html += '<div class="' + cls + '" style="top:' + top + '%; left:' + left + '%;">' + p.name.split(' ').pop() + '</div>';
    });
    html += '</div>';
    return html;
  }

  function renderStart() {
    var opts = Object.keys(FIXTURES).map(function (k) {
      return '<option value="' + k + '"' + (k === local.fixture ? ' selected' : '') + '>' + FIXTURES[k].label + '</option>';
    }).join('');
    var lastSeedNote = local.lastSeed != null
      ? '<p class="muted small">Last match seed: <code>' + local.lastSeed + '</code> '
        + '<button class="ghost small" data-act="replaySeed">Replay this seed</button></p>'
      : '';
    root.innerHTML =
      '<div class="panel">'
      + '<h1>The Academy</h1>'
      + '<p class="muted">Phase 1 playable prototype &mdash; one isolated match, no relics.</p>'
      + (TEST_MODE ? '<p><span class="tag test">TEST MODE</span> dev fixtures enabled (?test=1)</p>' : '')
      + (TEST_MODE ? '<p><label>Fixture: <select data-act="pickFixture">' + opts + '</select></label></p>' : '')
      + (TEST_MODE ? '<p><label>Seed (optional): <input type="text" inputmode="numeric" data-act="setSeedInput" value="' + local.seedInput + '" placeholder="random" style="width:120px"></label></p>' : '')
      + (TEST_MODE ? lastSeedNote : '')
      + '<div class="actions"><button class="primary" data-act="start" data-id="' + local.fixture + '">Kick off</button></div>'
      + '</div>'
      + '<p class="footer-note">All values and squads are TEST data for Phase 1 &mdash; see docs/VOLLEYO_GDD.md.</p>';
  }

  function renderMatch() {
    var s = local.state;
    var html = scoreboard();
    var humanAttacks = local.situ.attackingSide === HUMAN_SIDE;
    var atkTeam = s.teams[local.situ.attackingSide];
    var defTeam = s.teams[local.situ.defendingSide];

    if (local.reveal) {
      html += renderReveal(local.reveal.record);
      root.innerHTML = html;
      return;
    }

    if (humanAttacks) {
      var five = local.situ.five.map(function (id) { return atkTeam.players[id]; });
      html += pitchView(five, local.pick.participants, local.pick.finisher, null);
      html += '<div class="panel"><h3>Your attack &mdash; choose 1 to 3 players, then a finisher</h3>';
      html += '<div class="players">' + five.map(function (p) {
        return playerRow(p, {
          act: 'toggleParticipant', showDefence: false,
          selected: local.pick.participants.indexOf(p.id) !== -1,
          finisher: local.pick.finisher === p.id,
          finisherBtn: local.pick.participants.indexOf(p.id) !== -1,
        });
      }).join('') + '</div>';
      html += '<div class="actions">'
        + '<button data-act="recycle" ' + (atkTeam.recyclesLeft > 0 ? '' : 'disabled') + '>Recycle unselected (' + atkTeam.recyclesLeft + ' left)</button>'
        + '<button class="primary" data-act="confirmAttack" ' + (local.pick.participants.length >= 1 && local.pick.finisher ? '' : 'disabled') + '>Confirm attack</button>'
        + '</div></div>';
    } else {
      var aiFive = local.aiAttack.participantIds.map(function (id) { return atkTeam.players[id]; });
      var defFive = local.situ.defFive.map(function (id) { return defTeam.players[id]; });
      html += pitchView(aiFive, local.aiAttack.participantIds, local.aiAttack.finisherId, null);
      html += '<div class="panel"><h3>' + atkTeam.name + ' is attacking</h3>'
        + '<div class="players">' + aiFive.map(function (p) {
          return playerRow(p, { finisher: local.aiAttack.finisherId === p.id, selected: true, disabled: true });
        }).join('') + '</div>'
        + '<p class="muted small">Final totals stay hidden until you confirm your defence.</p></div>';
      html += '<div class="panel"><h3>Your defence &mdash; engage up to ' + ACADEMY.CONFIG.maxEngagedDefenders + ' players</h3>';
      html += '<div class="players">' + defFive.map(function (p) {
        return playerRow(p, { act: 'toggleEngaged', showDefence: true, selected: local.defPick.engaged.indexOf(p.id) !== -1 });
      }).join('') + '</div>';
      html += '<div class="actions"><button class="primary" data-act="confirmDefence">Confirm defence</button></div></div>';
    }
    root.innerHTML = html;
  }

  function line(label, value, cls) {
    return '<div class="reveal-line' + (cls ? ' ' + cls : '') + '"><span>' + label + '</span><span class="bonus">' + (value >= 0 ? '+' : '') + value + '</span></div>';
  }

  function renderReveal(rec) {
    var skip = local.revealSkip;
    var delay = 0;
    function rowCls(isCombo) { return 'reveal-line' + (isCombo ? ' combo' : '') + (skip ? ' skip-all' : ''); }
    function rowStyle() { return skip ? '' : ' style="animation-delay:' + (delay++ * 60) + 'ms"'; }
    var atkRows = rec.breakdown.attack.map(function (row) {
      var isCombo = row[0] === 'Combination';
      return '<div class="' + rowCls(isCombo) + '"' + rowStyle() + '>'
        + '<span>' + (isCombo ? row[1] : row[0] + ' — ' + row[1]) + '</span><span class="bonus">+' + row[2] + '</span></div>';
    }).join('');
    var defRows = rec.breakdown.defence.map(function (row) {
      var isCombo = row[0] === 'Combination';
      return '<div class="' + rowCls(isCombo) + '"' + rowStyle() + '>'
        + '<span>' + (isCombo ? row[1] : row[0] + ' — ' + row[1]) + '</span><span class="bonus">+' + row[2] + '</span></div>';
    }).join('');

    var outcomeLabel = { goal: 'GOAL!', saved: 'Saved by the keeper', blocked: 'Blocked' }[rec.outcome];
    var outcomeCls = rec.outcome;

    if (!local.reveal.soundPlayed) { playOutcomeSound(rec.outcome); local.reveal.soundPlayed = true; }

    var html = '<div class="reveal-controls">'
      + '<button class="ghost small" data-act="toggleMute">' + (local.muted ? 'Unmute' : 'Mute') + '</button>'
      + (skip ? '' : '<button class="ghost small" data-act="skipReveal">Skip</button>')
      + '</div>';
    html += '<p class="commentary">' + commentaryFor(rec) + '</p>';
    html += '<div class="panel"><h3>Attack</h3>' + atkRows
      + '<div class="reveal-total"><span>Attack total</span><span>' + rec.attackTotal + '</span></div></div>';
    html += '<div class="panel"><h3>Defence</h3>' + defRows
      + '<div class="reveal-total"><span>Defence total</span><span>' + rec.defenceTotal + '</span></div>'
      + '<div class="reveal-total"><span>Keeper</span><span>' + rec.keeper + '</span></div></div>';
    html += '<div class="outcome-banner ' + outcomeCls + '">' + outcomeLabel + ' (remainder ' + rec.remainder + ')</div>';

    if (rec.counter) {
      if (rec.counter.happened) {
        var cOutcome = rec.counter.outcome;
        html += '<div class="panel"><h3>Counter-attack!</h3>'
          + '<div class="reveal-total"><span>Counter attack total</span><span>' + Math.round(rec.counter.attackTotal) + '</span></div>'
          + '<div class="reveal-total"><span>Counter defence total</span><span>' + Math.round(rec.counter.defenceTotal) + '</span></div>'
          + '<div class="reveal-total"><span>Keeper</span><span>' + rec.counter.keeper + '</span></div>'
          + '</div>';
        html += '<div class="outcome-banner ' + (cOutcome === 'goal' ? 'counter-goal' : cOutcome) + '">'
          + (cOutcome === 'goal' ? 'Conceded on the counter!' : 'Counter ' + cOutcome) + '</div>';
      } else {
        html += '<p class="muted small">No counter this time (risk was ' + Math.round(rec.counter.risk * 100) + '%).</p>';
      }
    }

    html += '<div class="actions"><button class="primary" data-act="continue">Continue</button></div>';
    return html;
  }

  // Phase 1.1 §8: the halftime screen shows both candidates as full
  // player cards (base values + traits), side by side once both are
  // picked — "show why a substitution might be interesting without
  // explicitly recommending the optimal choice" — so no verdict text,
  // just the raw comparison.
  function renderHalftime() {
    var team = local.state.teams[HUMAN_SIDE];
    var outIds = team.attackPool.available.concat(Object.keys(team.attackPool.resting));
    var inIds = team.reserveIds.filter(function (id) { return team.usedReserves.indexOf(id) === -1; });

    var html = scoreboard() + '<div class="panel"><h2>Half-time</h2>'
      + '<p class="muted">Substitutions left: ' + team.subsLeft + '</p>';

    if (team.subsLeft > 0) {
      html += '<div class="grid-2">'
        + '<div><h3>Off</h3><div class="players">' + outIds.map(function (id) {
          var p = team.players[id];
          return playerRow(p, { act: 'pickSubOut', selected: local.halftimeSubs.out === id });
        }).join('') + '</div></div>'
        + '<div><h3>On (reserves)</h3><div class="players">' + (inIds.length ? inIds.map(function (id) {
          var p = team.players[id];
          return playerRow(p, { act: 'pickSubIn', selected: local.halftimeSubs.in === id });
        }).join('') : '<p class="muted small">No unused reserves left.</p>') + '</div></div>'
        + '</div>';

      if (local.halftimeSubs.out && local.halftimeSubs.in) {
        var outP = team.players[local.halftimeSubs.out];
        var inP = team.players[local.halftimeSubs.in];
        html += '<div class="panel compare"><h3>Comparing this substitution</h3>'
          + '<div class="grid-2">'
          + '<div>' + playerRow(outP, { disabled: true }) + '</div>'
          + '<div>' + playerRow(inP, { disabled: true }) + '</div>'
          + '</div>'
          + '<p class="muted small">ATT ' + (outP.baseAttack > inP.baseAttack ? '↓' : outP.baseAttack < inP.baseAttack ? '↑' : '=') + ' '
          + (inP.baseAttack - outP.baseAttack >= 0 ? '+' : '') + (inP.baseAttack - outP.baseAttack)
          + ' &middot; DEF ' + (outP.baseDefence > inP.baseDefence ? '↓' : outP.baseDefence < inP.baseDefence ? '↑' : '=') + ' '
          + (inP.baseDefence - outP.baseDefence >= 0 ? '+' : '') + (inP.baseDefence - outP.baseDefence)
          + ' coming on, same position (' + inP.position + ' for ' + outP.position + (inP.position === outP.position ? '' : ', different position') + ').</p>'
          + '<div class="actions"><button class="primary" data-act="applySub">Make this substitution</button></div>'
          + '</div>';
      }
    } else {
      html += '<p class="muted">No substitutions left.</p>';
    }

    html += '<div class="actions"><button class="primary" data-act="startSecondHalf">Start second half</button></div>'
      + '</div>';
    root.innerHTML = html;
  }

  function comboName(id) {
    var all = ACADEMY.COMBINATIONS.concat(ACADEMY.DEFENCE_COMBOS);
    var match = all.filter(function (c) { return c.id === id; })[0];
    return match ? match.name : id;
  }

  function renderFinal() {
    var s = local.state;
    var sizeStats = { 1: { a: 0, g: 0 }, 2: { a: 0, g: 0 }, 3: { a: 0, g: 0 } };
    var combos = {};
    var counters = { n: 0, goals: 0 };
    s.log.forEach(function (rec) {
      var n = rec.participantIds.length;
      sizeStats[n].a++;
      if (rec.outcome === 'goal') sizeStats[n].g++;
      if (rec.combo) combos[rec.combo] = (combos[rec.combo] || 0) + 1;
      if (rec.counter && rec.counter.happened) { counters.n++; if (rec.counter.outcome === 'goal') counters.goals++; }
    });
    var winner = s.teams.A.score === s.teams.B.score ? 'Draw' : (s.teams.A.score > s.teams.B.score ? s.teams.A.name + ' win' : s.teams.B.name + ' win');
    root.innerHTML = '<div class="panel"><h2>Full time</h2>'
      + '<div class="scoreboard"><div class="side home"><div>' + s.teams.A.name + '</div><div class="score">' + s.teams.A.score + '</div></div>'
      + '<div class="mid"><div class="clock">' + winner + '</div></div>'
      + '<div class="side away"><div>' + s.teams.B.name + '</div><div class="score">' + s.teams.B.score + '</div></div></div>'
      + '<h3>Attack sizes</h3>'
      + '<div class="players">' + [1, 2, 3].map(function (n) {
        var st = sizeStats[n];
        return '<div class="player-row disabled"><div class="meta"><div class="name">' + n + '-player attacks</div>'
          + '<div class="sub">' + st.a + ' attempts, ' + st.g + ' goals</div></div></div>';
      }).join('') + '</div>'
      + '<h3>Combinations triggered</h3><p>' + (Object.keys(combos).length ? Object.keys(combos).map(function (k) { return comboName(k) + ' ×' + combos[k]; }).join(', ') : 'None') + '</p>'
      + '<h3>Counter-attacks</h3><p>' + counters.n + ' occurred, ' + counters.goals + ' scored</p>'
      + '<div class="actions"><button class="primary" data-act="restart">Play again</button></div>'
      + '</div>';
  }

  function render() {
    if (local.screen === 'start') return renderStart();
    if (local.screen === 'halftime') return renderHalftime();
    if (local.screen === 'final') return renderFinal();
    return renderMatch();
  }

  // ---------------------------------------------------------------------
  // Event delegation
  // ---------------------------------------------------------------------
  root.addEventListener('click', function (e) {
    var el = e.target.closest('[data-act]');
    if (!el) return;
    var act = el.getAttribute('data-act');
    var id = el.getAttribute('data-id');
    if (act === 'start') {
      var seed = local.seedInput && /^\d+$/.test(local.seedInput) ? parseInt(local.seedInput, 10) : null;
      startMatch(local.fixture, seed);
    }
    else if (act === 'replaySeed') startMatch(local.fixture, local.lastSeed);
    else if (act === 'toggleParticipant') toggleParticipant(id);
    else if (act === 'setFinisher') setFinisher(id);
    else if (act === 'toggleEngaged') toggleEngaged(id);
    else if (act === 'recycle') recycle();
    else if (act === 'confirmAttack') confirmAttack();
    else if (act === 'confirmDefence') confirmDefence();
    else if (act === 'continue') advance();
    else if (act === 'applySub') applyHalftimeSub();
    else if (act === 'startSecondHalf') startSecondHalf();
    else if (act === 'restart') { local.screen = 'start'; render(); }
    else if (act === 'toggleMute') { local.muted = !local.muted; render(); }
    else if (act === 'skipReveal') { local.revealSkip = true; render(); }
    else if (act === 'pickSubOut') { local.halftimeSubs.out = (local.halftimeSubs.out === id ? '' : id); render(); }
    else if (act === 'pickSubIn') { local.halftimeSubs.in = (local.halftimeSubs.in === id ? '' : id); render(); }
  });
  root.addEventListener('change', function (e) {
    var el = e.target.closest('[data-act]');
    if (!el) return;
    var act = el.getAttribute('data-act');
    if (act === 'pickFixture') local.fixture = el.value;
    else if (act === 'setSeedInput') local.seedInput = el.value;
  });

  render();
}());
