'use strict';
/* =====================================================================
   DRAFT & SIM: VENNE-LIGA — app core
   Layers (top → bottom):
     1. CONFIG / rules        static constants
     2. DB                    normalized player index built from PLAYER_DATA
     3. RNG                   seeded, stored inside gameState (deterministic → syncable)
     4. Engines               Draft, Sim, Dilemmas — mutate gameState only, never touch the DOM
     5. Store                 the single gameState + dispatch(type, payload) + subscribe()
     6. Controller            timers, bot turns, reel landing (side effects only)
     7. UI                    render(gameState) → HTML, event delegation
   For room-code multiplayer (v2): send actions to the backend instead of
   calling ACTIONS directly, and call Store.replaceState() with the synced state.
   ===================================================================== */

/* ---------------- 1. CONFIG ---------------- */
const CONFIG = {
  maxManagers: 8,
  draftRounds: 11,
  pickSeconds: 15,
  heroChance: 0.10,  // chance a draft spin lands on the Cult Heroes 5-a-side (Fredrik, 13 Dec: 1 in 10, raised from 1 in 20)
  // "?" event timers scale with the number of human managers: [1 human, 8 humans], linear in between.
  dilemmaSeconds: [28, 14],   // decisions (Valg, Sjansespill)
  quickEventSeconds: [8, 4],  // gifts and setbacks: quick two-way choices, no hand-over screen
  maxRelics: 3,        // Fredrik, 13 Dec: 3 slots (was 2)
  // Relic strengths (Fredrik, 14 Dec balance audit). The engine and every relic text read these.
  // Multipliers are fractions (0.05 = +5 %); tape is the share of ordinary injury/fatigue risk removed; scope is rating points.
  relic: { boot: 0.05, baton: 0.02, knife: 0.25, wall: 0.05, wallAtk: 0.02, tape: 0.5, magnet: 0.11, scope: 5,
           gloves: 0.09, sling: 0.16, academy: 0.06, oldguard: 0.035, chalk: 0.02, scarf: 0.11, horn: 0.20, drum: 0.12 },
  benchPlus: 2,               // rating a 'bench boost' prize adds to bench players when they come in
  reelMs: 2000,          // human spin: decelerates under the marker in ~2s
  formationReelMs: 1800,
  captainInjuryMult: 0.6, // armbands (Fredrik, 13 Dec): captain −40 % injury risk
  starTeamAtk: 0.03,       // star (Fredrik, 13 Dec, option A): team attack +3 % when he plays, −3 % when he is out or tired …
  starInjuryMult: 1.3,     // … and +30 % injury risk (≈1.1 → 1.4 % a week)
  botReelMs: 2000,       // bots spin as long as humans so you can follow them (Fredrik, 13 Dec)
  botPickMs: 900,        // bot "looks at" the squad before picking
  botRevealMs: 1500,     // the bot's pick stays on screen before the next spin
  fastBotMs: [300, 100], // "Skip" mode until the next human turn: land, pick
  weekRevealMs: 420,
  pushInjuryChance: 0.35,
  counterPerGap: 0.03,   // opponent's extra chances per defensive gap (see Sim.power exposure)
  reserveStep: [5, 12],  // an injured starter's cover plays 5–12 rating points below him
  strengthSpread: 22,    // higher = smaller gap between strong and weak teams
  // Lobby scaling: more drafted teams split the talent pool, so the top clubs are trimmed a little.
  // No change with 1–2 human managers, then linear up to topClubTrim at 8. Applies to attack, control and defence.
  topClubCount: 6,
  topClubTrim: 0.03,
  // Winter window: after block MODES[..].winterAfter each manager gets 3 random XI slots,
  // each with one transfer target, and may sign 0–3 of them for the rest of the season.
  winterSlots: 3,
  winterPool: 12,             // target is drawn from the N free players (natural fit) closest in rating to the current player
  // "?" rarity wheel (Fredrik, 13 Dec): before each random card a reel lands on a tier. Odds are in TIERS.
  tierSpinMs: 1600,
  // Duels: managers who meet in the next block can play for a prize (max one per manager per block). Not offered before the last block (no block after it for the prize).
  duelPrize: 1.05,          // (old flat prize, kept for reference) winners now spin DUEL_PRIZES (13 Dec)
  duels: false, // Fredrik, 13 Dec: duels folded into the cup (code kept behind this switch until a playtest confirms)
  duelTiers: { common: 45, uncommon: 30, rare: 18, icon: 7 }, // duel prize wheel odds (Fredrik, 13 Dec: + Uncommon)
  duelDeclineBonus: 1.02,   // a human who turns a duel down hands the challenger +2 % for the coming block
  botDuelChance: 0.5,
  iconMorale: 0.02,
  wbWingerPenalty: 4, // auto/bot picks: a pure winger for a wing-back slot counts 4 rating lower than a full-back
  heroLine: { ATTK: ['atk', 0.02], MD: ['ctl', 0.02], DF: ['dfn', 0.02], GK: ['all', 0.01] }, // fit Hero in the XI lifts his own line (Fredrik, 13 Dec)
  iconLinkNeed: 3,          // Icon gets +iconLinkBonus rating with at least this many teammates in the XI from his old clubs (Fredrik, 13 Dec)
  iconLinkBonus: 1,
  // Cup (Fredrik, 13 Dec): 16 teams, one knockout round in the pauses after blocks 2–5, so the final is just before the last block.
  cupAfter: [1, 2, 3, 4],   // chunkIdx just finished
  cupTiers: { common: 50, uncommon: 32, rare: 15, icon: 3 }, // cup prizes by rarity (13 Dec: Rare/Icon prizes taken over from the duels)
  // Cup plan before every round with a manager in it (Fredrik, 13 Dec): risk is chosen, never random (no Setbacks).
  clubmates: [3, 4, 6],      // same real club on the pitch: +1 rating at 3, +2 at 4, +3 at 6
  nationmates: [3, 5, 7],    // Champions League mode: same nationality instead of same club (Fredrik, 14 Dec); nations are more common, so higher steps
  cupPlans: {
    rest: { cup: 0.95, league: 1.02 },                       // weaker in the cup, fresher for the league next block
    norm: { cup: 1 },
    all: { cup: 1.05, tired: 2, tiers: { common: 25, uncommon: 37, rare: 30, icon: 8 } }, // stronger + better wheel, 2 starters tired win or lose
  },
  // Penalty shootouts (Fredrik, 14 Dec): a level knockout tie with a human in it is played kick by kick.
  pens: {
    eliteRating: 84,        // takers rated 84+ (and every Icon / Cult Hero) unlock the top corners and the chip
    // Per aim: miss = off target, save = keeper went the right way. Rating and keeper scale both below.
    aim: { L: { miss: 0.05, save: 0.6 }, C: { miss: 0.03, save: 0.7 }, R: { miss: 0.05, save: 0.6 },
      TL: { miss: 0.13, save: 0.28 }, TR: { miss: 0.13, save: 0.28 }, chip: { miss: 0.06, save: 0.92 } },
    reach: 0.08,            // keeper stays in the middle, low shot to a side: he can still get a hand to it
    legs: 0.06,             // keeper dives, shot down the middle: a trailing leg
    spec: { save: 1.2, reach: 0.12, pressure: 0.04 }, // Spot Stopper keepers: more saves, longer reach, takers miss more
  },
  cupWinnerBoost: 1.06,     // cup winner: +6 % team for the whole last block         // an Icon on the pitch and fully fit lifts the whole team (attack, control, defence) by 2 % (Fredrik, 13 Dec)       // two bots that meet start a duel this often; bots always accept a human's challenge
};

const BOT_NAMES = ['Robo-Rob', 'Algo-Annie', 'Bot-Barry', 'Calculator Carl', 'Pixel Pete', 'Data Dave', 'Turbo Tina', 'Chip Charlie'];
const MANAGER_COLORS = ['oklch(0.72 0.19 45)', 'oklch(0.8 0.13 310)', 'oklch(0.88 0.2 130)', 'oklch(0.82 0.12 210)', 'oklch(0.65 0.22 27)', 'oklch(0.97 0 0)', 'oklch(0.85 0.15 95)', 'oklch(0.75 0.14 170)']; // Volleyo: orange, lilac, green, cyan, red, white, gold, teal

// Slot types used by formations. `accepts` = player positions that fit without penalty.
const SLOT_TYPES = {
  GK:  { label: 'GK',  accepts: ['GK'], line: 'gk' },
  RB:  { label: 'RB',  accepts: ['RB'], line: 'def' },
  CB:  { label: 'CB',  accepts: ['CB'], line: 'def' },
  LB:  { label: 'LB',  accepts: ['LB'], line: 'def' },
  RWB: { label: 'RWB', accepts: ['RB', 'RW'], line: 'def' },
  LWB: { label: 'LWB', accepts: ['LB', 'LW'], line: 'def' },
  CDM: { label: 'DM',  accepts: ['CDM', 'CM'], line: 'mid' },
  CM:  { label: 'CM',  accepts: ['CM', 'CDM', 'CAM'], line: 'mid' },
  CAM: { label: 'AM',  accepts: ['CAM', 'CM'], line: 'mid' },
  RM:  { label: 'RM',  accepts: ['RW'], line: 'mid' },
  LM:  { label: 'LM',  accepts: ['LW'], line: 'mid' },
  RW:  { label: 'RW',  accepts: ['RW'], line: 'att' },
  LW:  { label: 'LW',  accepts: ['LW'], line: 'att' },
  ST:  { label: 'ST',  accepts: ['ST'], line: 'att' },
};
const POS_LABEL = { GK: 'GK', RB: 'RB', CB: 'CB', LB: 'LB', CDM: 'DM', CM: 'CM', CAM: 'AM', RW: 'RW', LW: 'LW', ST: 'ST' };

// Rows listed front (attack) to back (keeper); slot index = flattened order.
const FORMATIONS = {
  '4-3-3':   [['LW', 'ST', 'RW'], ['CM', 'CDM', 'CM'], ['LB', 'CB', 'CB', 'RB'], ['GK']],
  '4-4-2':   [['ST', 'ST'], ['LM', 'CM', 'CM', 'RM'], ['LB', 'CB', 'CB', 'RB'], ['GK']],
  '4-2-3-1': [['ST'], ['LW', 'CAM', 'RW'], ['CDM', 'CDM'], ['LB', 'CB', 'CB', 'RB'], ['GK']],
  '3-5-2':   [['ST', 'ST'], ['LWB', 'CM', 'CDM', 'CM', 'RWB'], ['CB', 'CB', 'CB'], ['GK']],
  '3-4-3':   [['LW', 'ST', 'RW'], ['LWB', 'CM', 'CM', 'RWB'], ['CB', 'CB', 'CB'], ['GK']],
  '5-3-2':   [['ST', 'ST'], ['CM', 'CDM', 'CM'], ['LWB', 'CB', 'CB', 'CB', 'RWB'], ['GK']],
};

// Goal-scoring weight per slot type.
const SCORE_WEIGHT = { ST: 6, RW: 3.2, LW: 3.2, CAM: 2.6, RM: 2.2, LM: 2.2, CM: 1.2, CDM: 0.5, RWB: 0.7, LWB: 0.7, RB: 0.45, LB: 0.45, CB: 0.4, GK: 0 };

// Quick-filter groups for the pick list (match any of a player's positions).
const POS_GROUPS = {
  GK: { positions: ['GK'], plural: 'goalkeepers' },
  DF: { positions: ['CB', 'RB', 'LB'], plural: 'defenders' },
  MD: { positions: ['CDM', 'CM', 'CAM'], plural: 'midfielders' },
  ATTK: { positions: ['RW', 'LW', 'ST'], plural: 'attackers' },
};
const primaryGroup = p => Object.keys(POS_GROUPS).find(g => POS_GROUPS[g].positions.includes(p.positions[0]));
const inGroup = (p, g) => !g || POS_GROUPS[g].positions.some(x => p.positions.includes(x));

const INJURY_TYPES = ['a hamstring injury', 'an ankle injury', 'a groin strain', 'a knee injury', 'a calf strain', 'a thigh muscle injury', 'a back problem', 'a concussion', 'a broken toe'];

/* ---------------- 2. DB ---------------- */
const slug = s => s.normalize('NFD').replace(/[̀-ͯ]/g, '').toLowerCase().replace(/[^a-z0-9]+/g, '-').replace(/^-|-$/g, '');

function buildDatabase(data) {
  const db = { leagues: {}, clubs: {}, players: {} };
  for (const [leagueId, league] of Object.entries(data.leagues)) {
    // include: clubs from an earlier league that also play here (CL reuses the English PL squads, same ids).
    db.leagues[leagueId] = { id: leagueId, name: league.name, season: league.season, clubIds: [...(league.include || []), ...league.clubs.map(c => c.id)] };
    for (const club of league.clubs) {
      const c = { id: club.id, name: club.name, short: club.short, colors: club.colors, confidence: club.confidence || 'middels', playerIds: [] };
      for (const [name, pos, age, rating] of club.squad) {
        const id = `${club.id}-${slug(name)}`;
        db.players[id] = { id, name, club: club.id, positions: pos.split('/'), age, rating };
        c.playerIds.push(id);
      }
      db.clubs[club.id] = c;
    }
  }
  return db;
}
const DB = buildDatabase(PLAYER_DATA);
const P = id => DB.players[id];
// Nationality per player (CL squads only): DB.nations[code] = country name, p.nat = code.
DB.nations = {};
{ const byName = {};
  for (const [code, [country, names]] of Object.entries(PLAYER_DATA.nations || {})) { DB.nations[code] = country; names.split('|').forEach(n => (byName[n] = code)); }
  for (const p of Object.values(DB.players)) if (byName[p.name]) p.nat = byName[p.name]; }
// Icons: historic Premier League greats at their peak. Only reachable through the Icon card ("?" wheel),
// so they live in their own club 'ICN' that is never part of a league pool. [name, positions, peak age, rating 88–93 by stature (Fredrik, 13 Dec), his old clubs in this league]
const ICON_DATA = [
  ['Thierry Henry', 'ST/LW', 28, 93, 'ARS'], ['Alan Shearer', 'ST', 27, 92, 'NEW'], ['Dennis Bergkamp', 'CAM/ST', 29, 91, 'ARS'], ['Eric Cantona', 'CAM/ST', 29, 91, 'MUN/LEE'],
  ['Wayne Rooney', 'ST/CAM', 26, 90, 'EVE/MUN'], ['Didier Drogba', 'ST', 30, 91, 'CHE'], ['Sergio Agüero', 'ST', 28, 91, 'MCI'],
  ['Ryan Giggs', 'LW/CM', 27, 90, 'MUN'], ['Yaya Touré', 'CM/CDM', 30, 90, 'MCI'], ['Arjen Robben', 'RW/LW', 24, 89, 'CHE'], ['Steven Gerrard', 'CM/CAM', 28, 92, 'LIV'], ['Frank Lampard', 'CM/CAM', 29, 91, 'CHE/MCI'],
  ['Paul Scholes', 'CM/CAM', 28, 90, 'MUN'], ['David Silva', 'CAM/CM', 29, 90, 'MCI'], ['Patrick Vieira', 'CDM/CM', 27, 92, 'ARS/MCI'], ['Roy Keane', 'CDM/CM', 28, 91, 'NFO/MUN'],
  ['John Terry', 'CB', 28, 91, 'CHE/AVL'], ['Rio Ferdinand', 'CB', 28, 90, 'LEE/MUN'], ['Nemanja Vidić', 'CB', 28, 90, 'MUN'], ['Vincent Kompany', 'CB', 29, 90, 'MCI'],
  ['Ashley Cole', 'LB', 27, 89, 'ARS/CHE'], ['Gary Neville', 'RB', 28, 88, 'MUN'], ['Peter Schmeichel', 'GK', 30, 92, 'MUN/AVL/MCI'], ['Petr Čech', 'GK', 27, 91, 'CHE/ARS'],
];
DB.clubs.ICN = { id: 'ICN', name: 'Icons', short: 'ICN', colors: ['oklch(0.85 0.16 90)', 'oklch(0.15 0 0)'], confidence: 'høy', playerIds: [] };
for (const [name, pos, age, rating, clubs] of ICON_DATA) {
  const id = `ICN-${slug(name)}`;
  DB.players[id] = { id, name, club: 'ICN', positions: pos.split('/'), age, rating, icon: true, clubs: clubs.split('/') };
  DB.clubs.ICN.playerIds.push(id);
}
// Cult Heroes (13 Dec, Fredrik): Premier League players remembered for one special season. Each game draws a
// random 5-a-side from this pool (1 GK, 1 DF, 1 MD, 1 ATTK + 1 any) into club 'HRO', a rare reel result
// (CONFIG.heroChance). Rated 82–87, below the Icons. [name, positions, age that season, rating, club + season]
// Ordered by status (Fredrik's list, 13 Dec). Yaya Touré moved up to the Icons; Eden Hazard moved down from them.
const HERO_DATA = [
  ['Jay-Jay Okocha', 'CAM/CM', 30, 85, 'BOL 03/04'], ['Dimitri Payet', 'CAM/LW', 28, 86, 'WHU 15/16'], ['Michu', 'CAM/ST', 26, 85, 'SWA 12/13'],
  ['Hatem Ben Arfa', 'RW/CAM', 24, 85, 'NEW 11/12'], ['Adel Taarabt', 'CAM/LW', 22, 83, 'QPR 11/12'], ['Morten Gamst Pedersen', 'LW', 24, 83, 'BLB 05/06'],
  ['Eden Hazard', 'LW/CAM', 24, 87, 'CHE 14/15'], ['Yannick Bolasie', 'LW/RW', 25, 82, 'CRY 14/15'],
  ['Kevin Phillips', 'ST', 26, 87, 'SUN 99/00'], ['Riyad Mahrez', 'RW', 24, 86, 'LEI 15/16'], ['Kasper Schmeichel', 'GK', 29, 85, 'LEI 15/16'],
  ['Juninho', 'CAM', 19, 84, 'MID 96/97'], ['Papiss Cissé', 'ST', 26, 84, 'NEW 11/12'], ['Roque Santa Cruz', 'ST', 26, 84, 'BLB 07/08'],
  ['Fabricio Coloccini', 'CB', 29, 84, 'NEW 11/12'], ['Wes Morgan', 'CB', 31, 84, 'LEI 15/16'], ['Robert Huth', 'CB', 31, 83, 'LEI 15/16'], ['Tim Krul', 'GK', 25, 83, 'NEW 13/14'],
];
DB.clubs.HRO = { id: 'HRO', name: 'Cult Heroes', short: 'HRO', colors: ['#ff2bd6', '#18e0ff'], confidence: 'høy', playerIds: [] };
for (const [name, pos, age, rating, era] of HERO_DATA) {
  const id = `HRO-${slug(name)}`;
  DB.players[id] = { id, name, club: 'HRO', positions: pos.split('/'), age, rating, hero: true, era };
  DB.clubs.HRO.playerIds.push(id);
}
// Champions League mode has its own pools in the same clubs ICN/HRO (Fredrik, 14 Dec), flagged cl: true.
// Legends: [name, positions, peak age, rating, old clubs in the CL pool, nation]. Heroes: [..., club + season, nation].
const CL_ICON_DATA = [
  ['Lionel Messi', 'RW/ST', 24, 93, 'BAR/PSG', 'ARG'], ['Cristiano Ronaldo', 'LW/ST', 28, 93, 'RMA/MUN', 'POR'], ['Ronaldo Nazário', 'ST', 21, 93, 'PSV/BAR/INT/RMA', 'BRA'],
  ['Ronaldinho', 'LW/CAM', 25, 91, 'PSG/BAR', 'BRA'], ['Andriy Shevchenko', 'ST', 27, 91, '', 'UKR'], ['Raúl', 'ST', 26, 90, 'RMA', 'ESP'], ['Zlatan Ibrahimović', 'ST', 31, 90, 'INT/BAR/PSG/MUN', 'SWE'],
  ['Zinédine Zidane', 'CAM/CM', 29, 92, 'RMA', 'FRA'], ['Xavi', 'CM', 29, 91, 'BAR', 'ESP'], ['Andrés Iniesta', 'CM/CAM', 28, 91, 'BAR', 'ESP'], ['Andrea Pirlo', 'CM/CDM', 28, 90, 'INT', 'ITA'],
  ['Kaká', 'CAM', 25, 90, 'RMA', 'BRA'], ['Clarence Seedorf', 'CM', 27, 89, 'RMA/INT', 'NED'],
  ['Paolo Maldini', 'CB/LB', 26, 92, '', 'ITA'], ['Carles Puyol', 'CB/RB', 30, 90, 'BAR', 'ESP'], ['Cafu', 'RB', 30, 90, 'ROM', 'BRA'], ['Roberto Carlos', 'LB', 29, 90, 'RMA/INT/FEN', 'BRA'], ['Philipp Lahm', 'RB/LB', 29, 90, 'BAY', 'GER'],
  ['Iker Casillas', 'GK', 27, 91, 'RMA/POR', 'ESP'], ['Oliver Kahn', 'GK', 32, 90, 'BAY', 'GER'],
];
const CL_HERO_DATA = [
  ['Wesley Sneijder', 'CAM', 26, 88, 'INT 09/10', 'NED'], ['Deco', 'CAM/CM', 26, 86, 'POR 03/04', 'POR'], ['Michael Ballack', 'CM/CAM', 25, 88, 'B04 01/02', 'GER'], ['Jari Litmanen', 'CAM/ST', 24, 86, 'AJA 94/95', 'FIN'],
  ['Diego Milito', 'ST', 30, 86, 'INT 09/10', 'ARG'], ['Fernando Morientes', 'ST', 28, 85, 'MON 03/04', 'ESP'], ['Ludovic Giuly', 'RW', 27, 84, 'MON 03/04', 'FRA'],
  ['Ole Gunnar Solskjær', 'ST', 26, 84, 'MUN 98/99', 'NOR'], ['Ivica Olić', 'ST', 30, 83, 'BAY 09/10', 'CRO'], ['Dimitar Berbatov', 'ST', 21, 83, 'B04 01/02', 'BUL'],
  ['Maicon', 'RB', 28, 86, 'INT 09/10', 'BRA'], ['Lúcio', 'CB', 31, 86, 'INT 09/10', 'BRA'], ['Ricardo Carvalho', 'CB', 25, 85, 'POR 03/04', 'POR'],
  ['Vítor Baía', 'GK', 34, 85, 'POR 03/04', 'POR'], ['Jerzy Dudek', 'GK', 31, 84, 'LIV 04/05', 'POL'],
];
for (const [name, pos, age, rating, clubs, nat] of CL_ICON_DATA) {
  const id = `ICN-${slug(name)}`;
  DB.players[id] = { id, name, club: 'ICN', positions: pos.split('/'), age, rating, icon: true, clubs: clubs ? clubs.split('/') : [], nat, cl: true };
  DB.clubs.ICN.playerIds.push(id);
}
for (const [name, pos, age, rating, era, nat] of CL_HERO_DATA) {
  const id = `HRO-${slug(name)}`;
  DB.players[id] = { id, name, club: 'HRO', positions: pos.split('/'), age, rating, hero: true, era, nat, cl: true };
  DB.clubs.HRO.playerIds.push(id);
}
// Icons/Heroes for this game's mode: CL pools in CL mode, the Premier League pools otherwise.
const modePids = (s, cid) => DB.clubs[cid].playerIds.filter(id => !!P(id).cl === (s.settings.leagueId === 'CL'));

// Icon reunion: count XI teammates who play for one of the Icon's old clubs (skipSlot = the slot he would take over).
const iconLinks = (m, p, skipSlot = -1) => m.slots.filter((sl, i) => i !== skipSlot && sl.playerId && sl.playerId !== p.id && p.clubs.includes(P(sl.playerId).club)).length;
const iconBonus = (m, p) => (p.icon && iconLinks(m, p) >= CONFIG.iconLinkNeed ? CONFIG.iconLinkBonus : 0);

/* Team bonus (Fredrik, 13 Dec, kept simple after playtests): players from the same real club on the pitch
   lift each other. CONFIG.clubmates thresholds give +1 / +2 / +3 rating to each of them.
   Champions League mode groups by nationality instead (CONFIG.nationmates). Groups carry key = club id or nation code. */
const byNation = () => Store.get().settings.leagueId === 'CL';
const mateKey = p => (byNation() ? p.nat : p.club);
const mateSteps = () => (byNation() ? CONFIG.nationmates : CONFIG.clubmates);
function clubmates(pids) {
  const groups = {}, steps = mateSteps();
  for (const id of pids) { const k = mateKey(P(id)); if (k) groups[k] = (groups[k] || 0) + 1; }
  return Object.entries(groups).map(([key, n]) => ({ key, n, bonus: steps.filter(t => n >= t).length })).sort((a, b) => b.n - a.n);
}
const xiPids = lu => lu.filter(x => x.pid && !x.reserveFor).map(x => x.pid);

/* ---------------- 3. RNG (state-held mulberry32) ---------------- */
function rand(s) {
  let t = (s.rngState = (s.rngState + 0x6D2B79F5) | 0);
  t = Math.imul(t ^ (t >>> 15), t | 1);
  t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
  return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
}
const ordinal = n => n + (n % 100 >= 11 && n % 100 <= 13 ? 'th' : ['th', 'st', 'nd', 'rd'][n % 10] || 'th');
const randInt = (s, a, b) => a + Math.floor(rand(s) * (b - a + 1));
const pickOne = (s, arr) => arr[Math.floor(rand(s) * arr.length)];
function shuffle(s, arr) {
  const a = arr.slice();
  for (let i = a.length - 1; i > 0; i--) { const j = Math.floor(rand(s) * (i + 1)); [a[i], a[j]] = [a[j], a[i]]; }
  return a;
}
function poisson(s, lambda) {
  const L = Math.exp(-lambda); let k = 0, p = 1;
  do { k++; p *= rand(s); } while (p > L);
  return k - 1;
}
function weightedPick(s, items, weightFn) {
  const total = items.reduce((sum, it) => sum + weightFn(it), 0);
  let r = rand(s) * total;
  for (const it of items) { r -= weightFn(it); if (r <= 0) return it; }
  return items[items.length - 1];
}

/* ---------------- shared helpers ---------------- */
const managerById = (s, id) => s.managers.find(m => m.id === id);
const fitsSlot = (p, type) => SLOT_TYPES[type].accepts.some(a => p.positions.includes(a));
const openSlots = m => m.slots.filter(sl => !sl.playerId);
const fitsAnyOpen = (m, p) => openSlots(m).some(sl => fitsSlot(p, sl.type));
// Wing-back slots are defenders first (Fredrik, 14 Dec): a winger who is not also a full-back only fills one as a fallback.
const wingerAtWB = (p, type) => (type === 'LWB' || type === 'RWB') && !p.positions.includes(SLOT_TYPES[type].accepts[0]);
const onlyWBWinger = (m, p) => { const f = openSlots(m).filter(sl => fitsSlot(p, sl.type)); return f.length > 0 && f.every(sl => wingerAtWB(p, sl.type)); };
const shortName = name => { const parts = name.split(' '); return parts.length > 1 ? parts.slice(1).join(' ') : name; };
// Nearby roles (Fredrik, 14 Dec): a player one role away can fill a slot a little below his rating.
const NEAR_PAIRS = [['LW', 'RW', 1], ['CAM', 'CDM', 2], ['CAM', 'ST', 2], ['LW', 'ST', 2], ['RW', 'ST', 2], ['CB', 'CDM', 2], ['CB', 'RB', 2], ['CB', 'LB', 2], ['LB', 'RB', 2]];
const NEAR = {}; for (const [a, b, n] of NEAR_PAIRS) { (NEAR[a] = NEAR[a] || {})[b] = n; (NEAR[b] = NEAR[b] || {})[a] = n; }
// Rating loss in a slot: 0 = fits, 1–2 = nearby role, null = out of position.
const nearPen = (p, type) => {
  if (fitsSlot(p, type)) return 0;
  const pens = p.positions.flatMap(x => SLOT_TYPES[type].accepts.map(a => (NEAR[x] || {})[a])).filter(n => n);
  return pens.length ? Math.min(...pens) : null;
};
const posFactor = (p, type) => { const n = nearPen(p, type); return n !== null ? (p.rating - n) / p.rating : type === 'GK' || p.positions.includes('GK') ? 0.45 : 0.8; };
// Best nearby open slot for a player who fits none: { slot, pen } or null.
const nearOpen = (m, p) => openSlots(m).map(sl => ({ slot: sl, pen: nearPen(p, sl.type) })).filter(x => x.pen).sort((a, b) => a.pen - b.pen)[0] || null;
const leagueClubIds = s => DB.leagues[s.settings.leagueId].clubIds;
const allLeaguePlayerIds = s => leagueClubIds(s).flatMap(cid => DB.clubs[cid].playerIds);

function buildSlots(formation) {
  return FORMATIONS[formation].flat().map(type => ({ type, playerId: null, oop: false }));
}

// Pick the best open slot for a player: primary-position match, then any fit, then out of position.
function chooseSlot(m, p) {
  const open = openSlots(m);
  const fit = open.find(sl => SLOT_TYPES[sl.type].accepts[0] === p.positions[0]) || open.find(sl => fitsSlot(p, sl.type) && !wingerAtWB(p, sl.type)) || open.find(sl => fitsSlot(p, sl.type));
  if (fit) return { slot: fit, oop: false };
  const near = nearOpen(m, p);
  if (near) return { slot: near.slot, oop: false };
  const isGK = p.positions.includes('GK');
  return { slot: open.find(sl => (sl.type === 'GK') === isGK) || open[0], oop: true };
}

/* League teams are manager ids ('m0'…) or real clubs ('c:ARS'). Clubs play with
   their own baseline best XI from the full squad, untouched by the draft. */
// Season shape per competition. PL: 20 teams, 38 weeks in 6 blocks. CL (Fredrik, 13 Dec: the real format):
// 36-team league phase of 8 matchdays (2 blocks), then two-leg knockouts, one block per round, and a one-match final.
const MODES = {
  PL: { size: 20, chunks: [7, 7, 6, 6, 6, 6], leagueWeeks: 38, winterAfter: 2, relicPauses: [1, 3], cup: true },
  CL: { size: 36, chunks: [4, 4, 2, 2, 2, 2, 1], leagueWeeks: 8, winterAfter: 1, relicPauses: [0, 3], cup: false,
    blocks: ['League phase 1–4', 'League phase 5–8', 'Play-off', 'Round of 16', 'Quarter-finals', 'Semi-finals', 'Final'] },
};
const modeOf = s => MODES[s.settings.leagueId] || MODES.PL;
const totalWeeks = s => modeOf(s).chunks.reduce((a, b) => a + b, 0);
const isClub = id => id.startsWith('c:');
const teamName = (s, id) => (isClub(id) ? DB.clubs[id.slice(2)].name : managerById(s, id).teamName);
const teamColor = (s, id) => (isClub(id) ? DB.clubs[id.slice(2)].colors[0] : managerById(s, id).color);
const clubLineupCache = {};
function clubLineup(cid) {
  if (clubLineupCache[cid]) return clubLineupCache[cid];
  const m = { slots: buildSlots('4-3-3') };
  const byRating = DB.clubs[cid].playerIds.map(P).sort((a, b) => b.rating - a.rating);
  for (const p of byRating) if (openSlots(m).length && fitsAnyOpen(m, p)) chooseSlot(m, p).slot.playerId = p.id;
  for (const p of byRating) if (openSlots(m).length && !m.slots.some(sl => sl.playerId === p.id)) chooseSlot(m, p).slot.playerId = p.id;
  return (clubLineupCache[cid] = m.slots.map(sl => {
    const p = P(sl.playerId);
    return { type: sl.type, line: SLOT_TYPES[sl.type].line, pid: p.id, name: p.name, eff: p.rating * posFactor(p, sl.type) };
  }));
}
// Lobby scaling: the strength factor a top club plays with, given how many HUMAN managers are in the lobby.
const topClubFactor = n => 1 - CONFIG.topClubTrim * Math.max(0, Math.min(6, n - 2)) / 6;
const topClubsCache = {};
const isTopClub = (s, cid) => (topClubsCache[s.settings.leagueId] ||= leagueClubIds(s).slice().sort((a, b) => clubStrength(b) - clubStrength(a)).slice(0, CONFIG.topClubCount)).includes(cid);
// Paper strength = the same attack/control/defence the match engine uses, so the weakest clubs on paper are the ones replaced.
const clubStrength = cid => { const p = Sim.power(clubLineup(cid)); return (p.atk + p.ctl + p.dfn) / 3; };

/* ---------------- 4a. Draft engine ---------------- */
// Players at a club this game: the Cult Heroes club only holds this game's drawn 5-a-side.
const clubPids = (s, cid) => (cid === 'HRO' ? s.draft.heroes || [] : DB.clubs[cid].playerIds);
// 1 GK, 1 DF, 1 MD, 1 ATTK, then 1 more from any position (seeded rng).
function drawHeroes(s) {
  const pool = shuffle(s, modePids(s, 'HRO'));
  const team = Object.keys(POS_GROUPS).map(g => pool.find(id => primaryGroup(P(id)) === g));
  return team.concat(pool.find(id => !team.includes(id)));
}
const Draft = {
  totalPicks: s => s.managers.length * CONFIG.draftRounds,
  round: s => Math.floor(s.draft.pickNo / s.managers.length) + 1,
  managerIdForPick(s, pickNo) {
    const n = s.managers.length, r = Math.floor(pickNo / n), pos = pickNo % n;
    return s.draft.baseOrder[r % 2 === 0 ? pos : n - 1 - pos]; // snake
  },
  current: s => managerById(s, Draft.managerIdForPick(s, s.draft.pickNo)),
  available: (s, clubId, group = null) => clubPids(s, clubId).filter(id => !s.draft.drafted[id] && inGroup(P(id), group)),
  clubsWith: (s, group = null, exclude = null) => leagueClubIds(s).filter(cid => cid !== exclude && Draft.available(s, cid, group).length),
  fittingAvailable: (s, m, clubId) => Draft.available(s, clubId).filter(id => fitsAnyOpen(m, P(id))),
  // Clubs the reel may land on for m: a free player in the filter group who also fits an open spot
  // (Fredrik, 13 Dec: landed on Chelsea with no left-back left and could not spin again). Falls back to any club with players.
  spinClubs(s, m, group = null, exclude = null) {
    const fits = g => Draft.clubsWith(s, g, exclude).filter(cid => Draft.available(s, cid, g).some(id => fitsAnyOpen(m, P(id))));
    const a = fits(group); if (a.length) return a;
    const b = fits(null); return b.length ? b : Draft.clubsWith(s, group, exclude); // the filter has nobody who fits: ignore it
  },
  canPick(s, m, pid) {
    const p = P(pid);
    if (!p || p.club !== s.draft.clubId || s.draft.drafted[pid]) return false;
    return fitsAnyOpen(m, p) || !!nearOpen(m, p) || Draft.fittingAvailable(s, m, s.draft.clubId).length === 0;
  },
  // Timeout rule: best available fitting player, else best available overall.
  // Timeout/bot value of a pick: a winger who would only fill a wing-back slot counts CONFIG.wbWingerPenalty lower.
  pickValue: (m, id) => P(id).rating - (onlyWBWinger(m, P(id)) ? CONFIG.wbWingerPenalty : 0),
  autoChoice(s, m) {
    const byRating = (a, b) => Draft.pickValue(m, b) - Draft.pickValue(m, a);
    const fit = Draft.fittingAvailable(s, m, s.draft.clubId).sort(byRating);
    // No full fit: best by what he would play at (nearby role −1/−2, else out of position).
    const worth = id => { const p = P(id), n = nearOpen(m, p); return n ? p.rating - n.pen : p.rating * 0.8; };
    return fit[0] || Draft.available(s, s.draft.clubId).sort((a, b) => worth(b) - worth(a))[0];
  },
  botChoice(s, m) {
    const fit = Draft.fittingAvailable(s, m, s.draft.clubId);
    if (s.settings.botStyle === 'random') return pickOne(s, fit.length ? fit : Draft.available(s, s.draft.clubId));
    if (!fit.length) return Draft.autoChoice(s, m);
    let best = null, bestScore = -1;
    for (const id of fit) { const sc = Draft.pickValue(m, id) + rand(s) * 5; if (sc > bestScore) { bestScore = sc; best = id; } }
    return best;
  },
  assign(s, m, pid, auto) {
    const p = P(pid);
    const { slot, oop } = chooseSlot(m, p);
    slot.playerId = pid; slot.oop = oop;
    s.draft.drafted[pid] = m.id;
    s.draft.picks.push({ pickNo: s.draft.pickNo, round: Draft.round(s), managerId: m.id, playerId: pid, auto: !!auto });
    s.draft.pickNo++;
    s.draft.clubId = null; s.draft.timerEndsAt = null; s.draft.notice = null; s.draft.posGroup = null;
    if (s.draft.pickNo >= Draft.totalPicks(s)) { s.phase = 'draftDone'; s.draft.stage = 'done'; }
    else s.draft.stage = 'awaitSpin';
  },
};

/* ---------------- 4b. Bench (3-reel blind spin: one DF, one MD, one ATTK) ---------------- */
const BENCH_GROUPS = ['DF', 'MD', 'ATTK'];
const Bench = {
  allPids: s => Object.values(s.season.bench || {}).flatMap(b => b.pids),
  // Undrafted players whose main position is in the group, not on a bench, covering an injury or on loan. Top 40 by rating.
  pool(s, g, exclude = []) {
    const busy = new Set([...Bench.allPids(s), ...exclude, ...Object.values(s.season.reserves), ...Object.values(s.season.mods).map(x => x.prospect && x.prospect.pid)]);
    const pos = g === 'DF' ? ['CB'] : POS_GROUPS[g].positions; // the bench defender is a centre-back
    return allLeaguePlayerIds(s).filter(id => !s.draft.drafted[id] && !busy.has(id) && pos.includes(P(id).positions[0]))
      .sort((a, b) => P(b).rating - P(a).rating).slice(0, 40);
  },
  roll: (s, exclude = []) => BENCH_GROUPS.map(g => pickOne(s, Bench.pool(s, g, exclude))),
  // Bench (Fredrik, 13 Dec, simplified): a CB, a midfielder and an attacker who come in by themselves when a
  // starter they fit is injured, at their own rating (+ benchPlusOf: card/cup b.plus + Scout's Spyglass). No manual swaps. Returns the free bench player or null.
  coverFor(s, m, type) {
    const b = s.season.bench && s.season.bench[m.id]; if (!b) return null;
    const busy = new Set(Object.values(s.season.reserves));
    const natural = q => (q.positions[0] === SLOT_TYPES[type].accepts[0] ? 1 : 0);
    return b.pids.map(P).filter(q => !busy.has(q.id) && fitsSlot(q, type)).sort((x, y) => natural(y) - natural(x) || y.rating - x.rating)[0] || null;
  },
  isBench: (s, m, pid) => !!(s.season.bench && s.season.bench[m.id] && s.season.bench[m.id].pids.includes(pid)),
};

/* ---------------- 4c. Season simulation engine ---------------- */
const Sim = {
  // Double round robin. Home/away is set greedily so every team alternates (the one with fewer home games
  // so far plays at home), and the best of 30 seeded tries is kept: each team gets a fair home/away mix in
  // every block (QoL, 13 Dec: the fixtures view showed 1 home / 6 away blocks before).
  buildSchedule(s, ids) {
    const arr = ids.slice(), n = arr.length, base = [];
    for (let r = 0; r < n - 1; r++) {
      const pairs = [];
      for (let i = 0; i < n / 2; i++) pairs.push([arr[i], arr[n - 1 - i]]);
      base.push(pairs);
      arr.splice(1, 0, arr.pop());
    }
    const sizes = modeOf(s).chunks;
    const spread = sch => { // worst |home − away| of any team in any block
      let worst = 0;
      for (const id of ids) {
        let w = 0;
        for (const sz of sizes) { let h = 0; for (let k = w; k < w + sz; k++) if (sch[k].some(p => p[0] === id)) h++; worst = Math.max(worst, Math.abs(2 * h - sz)); w += sz; }
      }
      return worst;
    };
    let best = null, bestV = Infinity;
    for (let t = 0; t < 30 && bestV > 1; t++) {
      const diff = {}, last = {};
      ids.forEach(id => { diff[id] = 0; last[id] = 0; });
      const half = shuffle(s, base).map(rnd => rnd.map(([a, b]) => {
        const home = diff[a] !== diff[b] ? (diff[a] < diff[b] ? a : b) : last[a] !== last[b] ? (last[a] < last[b] ? a : b) : (rand(s) < 0.5 ? a : b);
        const away = home === a ? b : a;
        diff[home]++; diff[away]--; last[home] = 1; last[away] = -1;
        return [home, away];
      }));
      const sch = [...half, ...half.map(rnd => rnd.map(([h, a]) => [a, h]))], v = spread(sch);
      if (v < bestV) { bestV = v; best = sch; }
    }
    return best;
  },
  chunkBounds(s) {
    let start = 0;
    return modeOf(s).chunks.map(size => { const b = [start, start + size]; start += size; return b; });
  },
  fitness: (s, pid) => s.season.fitness[pid] || { status: 'fit', weeks: 0 },

  // Cover for an injured starter: the best undrafted player who fits the slot (natural position first)
  // and sits at least reserveStep[0] below him. No randomness, so the same injury always gets the same cover.
  reserveFor(s, pid, type) {
    if (s.season.reserves[pid] !== undefined) return s.season.reserves[pid] && P(s.season.reserves[pid]);
    const owner = s.managers.find(m => m.slots.some(sl => sl.playerId === pid));
    const bp = owner && Bench.coverFor(s, owner, type);
    if (bp) { s.season.reserves[pid] = bp.id; return bp; }
    const cap = P(pid).rating - CONFIG.reserveStep[0];
    const natural = q => (q.positions[0] === SLOT_TYPES[type].accepts[0] ? 1 : 0);
    // One stand-in can't cover two starters (or also be a loaned prospect).
    const busy = new Set([...Object.values(s.season.reserves), ...Object.values(s.season.mods).map(m => m.prospect && m.prospect.pid), ...Bench.allPids(s)]);
    const r = allLeaguePlayerIds(s).map(P)
      .filter(q => !s.draft.drafted[q.id] && !busy.has(q.id) && fitsSlot(q, type) && q.rating <= cap)
      .sort((a, b) => natural(b) - natural(a) || b.rating - a.rating || a.id.localeCompare(b.id))[0] || null;
    s.season.reserves[pid] = r ? r.id : null;
    return r;
  },
  // Clear step-down: between reserveStep[0] and reserveStep[1] below the injured player.
  reserveRating: (p, r) => Math.max(p.rating - CONFIG.reserveStep[1], Math.min(r ? r.rating : 0, p.rating - CONFIG.reserveStep[0])),

  lineup(s, m) {
    const mods = s.season.mods[m.id] || {};
    const lu = m.slots.map((sl, idx) => {
      const p = P(sl.playerId);
      const base = { idx, type: sl.type, line: SLOT_TYPES[sl.type].line };
      if (mods.prospect && mods.prospect.slotIdx === idx) {
        const q = P(mods.prospect.pid);
        return { ...base, pid: q.id, name: q.name, eff: mods.prospect.rating, benched: p.id };
      }
      const f = Sim.fitness(s, p.id);
      if (f.status === 'injured') {
        const r = Sim.reserveFor(s, p.id, sl.type);
        if (r && Bench.isBench(s, m, r.id)) return { ...base, pid: r.id, name: r.name, eff: (r.rating + benchPlusOf(s, m)) * posFactor(r, sl.type), reserveFor: p.id, fromBench: true };
        return { ...base, pid: r ? r.id : null, name: r ? r.name : 'Reserve', eff: Sim.reserveRating(p, r) + scopePlus(m), reserveFor: p.id };
      }
      let eff = (p.rating + iconBonus(m, p)) * posFactor(p, sl.type);
      if (f.status === 'tired') eff *= 0.85;
      if (mods.rest === p.id) eff *= 0.75;
      if (mods.playerMult && mods.playerMult[p.id]) eff *= mods.playerMult[p.id];
      return { ...base, pid: p.id, name: p.name, eff, starter: true };
    });
    const mates = clubmates(xiPids(lu)); // team bonus: clubmates on the pitch
    for (const x of lu) {
      if (!x.pid || x.reserveFor) continue;
      const q = P(x.pid), g = mates.find(z => z.key === mateKey(q));
      if (g && g.bonus) x.eff += g.bonus * x.eff / Math.max(1, q.rating);
    }
    const RV = CONFIG.relic;
    if (m.relics.includes('boot')) { // Golden Boot: the best attacker on the pitch
      const star = lu.filter(x => x.pid && POS_GROUPS.ATTK.positions.includes(P(x.pid).positions[0])).sort((a, b) => b.eff - a.eff)[0];
      if (star) { star.eff *= 1 + RV.boot; star.boot = true; }
    }
    const has = r => m.relics.includes(r), WIDE = ['RB', 'LB', 'RWB', 'LWB', 'RM', 'LM', 'RW', 'LW'];
    for (const x of lu) {
      if (!x.pid) continue;
      const age = P(x.pid).age;
      if (has('gloves') && x.type === 'GK') x.eff *= 1 + RV.gloves;
      if (has('academy') && age <= 23) x.eff *= 1 + RV.academy;
      if (has('oldguard') && age >= 30) x.eff *= 1 + RV.oldguard;
      if (has('chalk') && WIDE.includes(x.type)) x.eff *= 1 + RV.chalk;
    }
    return lu;
  },

  // Team strength split by role. Each slot feeds the three phases with its own weights and
  // the results are weighted averages, so stacking forwards does not raise strength by itself:
  // attackers drive chance creation, midfielders drive control, defenders + keeper drive solidity.
  power(lineup, mods = {}) {
    const W = { att: [1, 0.3, 0.1], mid: [0.35, 1, 0.4], def: [0.1, 0.3, 1], gk: [0, 0.1, 1.4] }; // slot → [attack, control, defence]
    // A player's own type limits what he gives in each phase (a winger at wing-back defends worse than a full-back).
    const APT = { ATTK: [1, 0.95, 0.85], MD: [0.95, 1, 0.95], DF: [0.85, 0.95, 1], GK: [0.5, 0.6, 1] };
    const primary = x => (x.pid ? P(x.pid).positions[0] : SLOT_TYPES[x.type].accepts[0]);
    const group = x => Object.keys(POS_GROUPS).find(g => inGroup({ positions: [primary(x)] }, g));
    const phase = i => lineup.reduce((a, x) => a + x.eff * APT[group(x)][i] * W[x.line][i], 0) / lineup.reduce((a, x) => a + W[x.line][i], 0);
    const all = (mods.all || 1) * (mods.duel || 1) * (mods.cup || 1) * (mods.golden || 1); // duel prize / declined-duel bonus stacks on top of card effects
    // Counter-attack exposure: count players by their own primary position, not the slot they fill.
    const attackers = lineup.filter(x => group(x) === 'ATTK').length;
    const defenders = lineup.filter(x => group(x) === 'DF').length;
    const exposure = Math.max(0, attackers - 3) + Math.max(0, 4 - defenders);
    return {
      atk: phase(0) * (mods.att || 1) * all,
      ctl: phase(1) * all,
      dfn: phase(2) * (mods.def || 1) * all,
      attackers, exposure,
      ovr: lineup.reduce((a, x) => a + x.eff, 0) / lineup.length,
    };
  },

  // Expected goals for one side: chance quality vs the opponent's defence, scaled by midfield
  // control, with a small bonus for extra attackers and a larger penalty for being exposed on the counter.
  expectedGoals(me, opp, home, boost = 1) {
    const possession = Math.max(0.35, Math.min(0.65, 0.5 + (me.ctl - opp.ctl) / 40));
    const extraForwards = 1 + 0.025 * Math.max(0, me.attackers - 3);
    const counter = 1 + CONFIG.counterPerGap * opp.exposure; // the opponent left gaps behind
    const lambda = 1.3 * Math.exp((me.atk - opp.dfn) / CONFIG.strengthSpread) * Math.pow(possession / 0.5, 0.6) * extraForwards * counter * boost * (home ? 1.08 : 0.92);
    return Math.max(0.15, Math.min(4.5, lambda));
  },

  teamRating: (s, m) => Sim.power(Sim.lineup(s, m)).ovr,

  // null = no star (club or no band); true = the star starts fit; false = he is out, tired or rested.
  starPlays(s, id, lu) {
    const b = !isClub(id) && s.season.bands && s.season.bands[id];
    if (!b || !b.star) return null;
    return lu.some(x => x.pid === b.star && x.starter) && Sim.fitness(s, b.star).status === 'fit' && (s.season.mods[id] || {}).rest !== b.star;
  },
  playMatch(s, homeId, awayId, week) {
    const lineupOf = id => (isClub(id) ? clubLineup(id.slice(2)) : Sim.lineup(s, managerById(s, id)));
    const luH = lineupOf(homeId), luA = lineupOf(awayId);
    const pH = Sim.power(luH, s.season.mods[homeId]), pA = Sim.power(luA, s.season.mods[awayId]);
    for (const [id, me] of [[homeId, pH], [awayId, pA]]) {
      if (isClub(id) && isTopClub(s, id.slice(2))) { const f = topClubFactor(s.managers.filter(x => !x.isBot).length); me.atk *= f; me.ctl *= f; me.dfn *= f; }
    }
    const involvesManager = !isClub(homeId) || !isClub(awayId);
    // Relics: stat changes first (both sides), then chance boosts.
    for (const [id, me] of [[homeId, pH], [awayId, pA]]) {
      if (hasRelic(s, id, 'wall')) { me.dfn *= 1 + CONFIG.relic.wall; me.atk *= 1 - CONFIG.relic.wallAtk; }
    }
    // Star armband: the team plays for him. Fit and on the pitch: +3 % attack. Injured, tired, rested or benched: −3 %.
    for (const [id, me, lu] of [[homeId, pH, luH], [awayId, pA, luA]]) {
      if (Sim.starPlays(s, id, lu) !== null) me.atk *= 1 + (Sim.starPlays(s, id, lu) ? 1 : -1) * CONFIG.starTeamAtk;
    }
    // Icon morale: a fit Icon in the XI lifts everyone a little.
    for (const [id, me, lu] of [[homeId, pH, luH], [awayId, pA, luA]]) {
      if (!isClub(id) && lu.some(x => x.pid && P(x.pid).icon && !x.reserveFor && Sim.fitness(s, x.pid).status === 'fit')) { const f = 1 + CONFIG.iconMorale; me.atk *= f; me.ctl *= f; me.dfn *= f; }
    }
    // Hero boost: each fit Cult Hero in the XI lifts his own line (keepers: the whole team, a little).
    for (const [id, me, lu] of [[homeId, pH, luH], [awayId, pA, luA]]) {
      if (isClub(id)) continue;
      for (const x of lu) {
        if (!x.pid || x.reserveFor || !P(x.pid).hero || Sim.fitness(s, x.pid).status !== 'fit') continue;
        const [ph, v] = CONFIG.heroLine[primaryGroup(P(x.pid))];
        for (const k of ph === 'all' ? ['atk', 'ctl', 'dfn'] : [ph]) me[k] *= 1 + v;
      }
    }
    for (const [id, me, opp] of [[homeId, pH, pA], [awayId, pA, pH]]) {
      if (hasRelic(s, id, 'baton')) { const ahead = me.ctl > opp.ctl; me.ctl *= 1 + CONFIG.relic.baton; if (!ahead && me.ctl > opp.ctl) relicHit(s, id, 'baton'); }
    }
    const boost = (id, me, opp, home) => {
      let b = 1;
      const RV = CONFIG.relic;
      if (hasRelic(s, id, 'knife') && opp.atk > me.atk) { b *= 1 + RV.knife; relicHit(s, id, 'knife'); }
      if (home && hasRelic(s, id, 'magnet')) b *= 1 + RV.magnet;
      if (!home && hasRelic(s, id, 'scarf')) b *= 1 + RV.scarf;
      const oppId = home ? awayId : homeId;
      if (hasRelic(s, id, 'horn') && !isClub(oppId)) { b *= 1 + RV.horn; relicHit(s, id, 'horn'); }
      if (hasRelic(s, id, 'sling')) { const t = Sim.sortedTable(s); if (t.findIndex(r => r.id === oppId) < t.findIndex(r => r.id === id)) { b *= 1 + RV.sling; relicHit(s, id, 'sling'); } }
      if (hasRelic(s, id, 'drum') && s.season.table[id].form.slice(-1)[0] === 'W') { b *= 1 + RV.drum; relicHit(s, id, 'drum'); }
      const md = !isClub(id) && s.season.mods[id];
      if (md) { // one-block card effects on chances
        if (home && md.home) b *= md.home;
        if (!home && md.away) b *= md.away;
        if (md.vsMgr && !isClub(oppId)) b *= md.vsMgr;
      }
      return b;
    };
    const xh = Sim.expectedGoals(pH, pA, true, boost(homeId, pH, pA, true)), xa = Sim.expectedGoals(pA, pH, false, boost(awayId, pA, pH, false));
    const hg = poisson(s, xh), ag = poisson(s, xa);
    const goals = [];
    const addGoals = (n, lu, mid) => {
      for (let i = 0; i < n; i++) {
        const sc = weightedPick(s, lu.filter(x => x.pid), x => SCORE_WEIGHT[x.type] * Math.pow(x.eff / 80, 4) + 0.01);
        goals.push({ pid: sc.pid, mid, min: randInt(s, 1, 90) });
      }
    };
    addGoals(hg, luH, homeId); addGoals(ag, luA, awayId);
    goals.sort((a, b) => a.min - b.min);

    // Season stats (apps, goals, match ratings for MVP)
    const rate = (lu, mid, gf, ga) => lu.forEach(x => {
      if (!x.pid) return;
      const k = `${mid}|${x.pid}`; // same player can appear for his real club and a fantasy team
      const st = s.season.pstats[k] || (s.season.pstats[k] = { pid: x.pid, mid, apps: 0, goals: 0, rsum: 0 });
      const myGoals = goals.filter(g => g.pid === x.pid).length;
      st.apps++; st.goals += myGoals;
      let r = 6.4 + (x.eff - 75) * 0.05 + myGoals * 0.8 + (gf > ga ? 0.3 : gf < ga ? -0.3 : 0) + (rand(s) - 0.5) * 0.8;
      if (x.line === 'def' || x.line === 'gk') r += ga === 0 ? 0.6 : -0.15 * ga;
      st.rsum += r;
    });
    rate(luH, homeId, hg, ag); rate(luA, awayId, ag, hg);
    for (const [id, lu, gf, ga, home] of [[homeId, luH, hg, ag, true], [awayId, luA, ag, hg, false]]) {
      if (hasRelic(s, id, 'wall') && ga === 0) relicHit(s, id, 'wall');
      if (home && hasRelic(s, id, 'magnet') && gf > ga) relicHit(s, id, 'magnet');
      if (!home && hasRelic(s, id, 'scarf') && gf > ga) relicHit(s, id, 'scarf');
      if (hasRelic(s, id, 'gloves') && ga === 0) relicHit(s, id, 'gloves');
      const star = lu.find(x => x.boot), n = star ? goals.filter(g => g.pid === star.pid && g.mid === id).length : 0;
      if (n) relicHit(s, id, 'boot', n, star.name);
    }

    // Table
    const upd = (id, gf, ga) => {
      const t = s.season.table[id];
      t.mp++; t.gf += gf; t.ga += ga;
      if (gf > ga) { t.w++; t.pts += 3; t.form.push('W'); } else if (gf === ga) { t.d++; t.pts += 1; t.form.push('D'); } else { t.l++; t.form.push('L'); }
    };
    if (week < modeOf(s).leagueWeeks) { upd(homeId, hg, ag); upd(awayId, ag, hg); } // CL knockouts do not count in the table

    // Notable events
    const diff = Math.abs(hg - ag);
    if (diff >= 4 && involvesManager) {
      const [w, l] = hg > ag ? [homeId, awayId] : [awayId, homeId];
      s.season.log.push({ week, type: 'big', mids: [w, l], text: `${teamName(s, w)} thrashed ${teamName(s, l)} ${Math.max(hg, ag)}–${Math.min(hg, ag)}.` });
    }
    const perPlayer = {};
    goals.forEach(g => (perPlayer[g.pid] = (perPlayer[g.pid] || 0) + 1));
    for (const [pid, n] of Object.entries(perPlayer)) {
      const mid = goals.find(g => g.pid === pid).mid;
      if (n >= 3 && !isClub(mid)) s.season.log.push({ week, type: 'hattrick', mids: [homeId, awayId], text: `Hat-trick! ${P(pid).name} scored ${n} for ${teamName(s, mid)}.` });
    }
    const r1 = v => Math.round(v * 10) / 10, ph = p => [r1(p.atk), r1(p.ctl), r1(p.dfn)];
    // xg + phases kept for the block report (managers' matches only, to keep saves small)
    s.season.results.push({ week, home: homeId, away: awayId, hg, ag, goals, ...(involvesManager ? { xg: [Math.round(xh * 100) / 100, Math.round(xa * 100) / 100], ph: [ph(pH), ph(pA)] } : {}) });
  },

  injure(s, m, pid, weeks, kind, week, extra = '') {
    s.season.fitness[pid] = { status: 'injured', weeks };
    s.season.lostWeeks[pid] = (s.season.lostWeeks[pid] || 0) + weeks;
    delete s.season.reserves[pid];
    const r = Sim.reserveFor(s, pid, m.slots.find(sl => sl.playerId === pid).type);
    const fromBench = r && Bench.isBench(s, m, r.id);
    const cover = fromBench ? ` ${r.name} (${r.rating + benchPlusOf(s, m)}) comes in from the bench.` : ` ${r ? r.name : 'A reserve'} (${Sim.reserveRating(P(pid), r) + scopePlus(m)}) comes in instead.`;
    s.season.log.push({ week, type: 'injury', mids: [m.id], text: `${extra}${P(pid).name} (${m.teamName}) has ${kind} and is out for ${weeks} ${weeks === 1 ? 'round' : 'rounds'}.${cover}` });
  },

  updateFitness(s, week) {
    for (const m of s.managers) {
      const mods = s.season.mods[m.id] || {};
      m.slots.forEach((sl, idx) => {
        const pid = sl.playerId, p = P(pid), f = Sim.fitness(s, pid);
        if (f.status !== 'fit') {
          f.weeks--;
          if (f.weeks <= 0) {
            if (f.status === 'injured') s.season.log.push({ week, type: 'return', mids: [m.id], text: `${p.name} is back in the ${m.teamName} squad.` });
            delete s.season.fitness[pid]; delete s.season.reserves[pid];
          } else s.season.fitness[pid] = f;
          return;
        }
        if (mods.rest === pid || (mods.prospect && mods.prospect.slotIdx === idx)) return;
        const pending = s.season.pending.find(e => e.pid === pid && e.week === week);
        if (pending) { Sim.injure(s, m, pid, randInt(s, 3, 6), 'a muscle injury', week, 'Pushing him backfired: '); return; }
        const band = s.season.bands && s.season.bands[m.id];
        const bandMult = band && band.captain === pid ? CONFIG.captainInjuryMult : band && band.star === pid ? CONFIG.starInjuryMult : 1;
        let roll2;
        const age = Math.max(0, p.age - 29), roll = rand(s), chance = (0.011 + age * 0.0015) * bandMult;
        if (roll < chance && mods.noInjury) return; // physio prevention
        const tape = m.relics.includes('tape'), tapeKeep = 1 - CONFIG.relic.tape;
        if (roll < chance && tape && roll >= chance * tapeKeep) { relicHit(s, m.id, 'tape'); return; } // Lucky Tape removes part of the ordinary risk
        if (roll < chance && (mods.lowInjury || (s.season.lab || {})[m.id]) && roll >= chance / 2) return; // soft pitch / science lab: half the risk (same half as the tape, so they do not stack)
        if (roll < chance) {
          Sim.injure(s, m, pid, pickOne(s, [1, 1, 2, 2, 3, 3, 4, 5, 6, 8]), pickOne(s, INJURY_TYPES), week);
        } else if (mods.push !== pid && (roll2 = rand(s)) < 0.03 + age * 0.005) {
          if (tape && roll2 >= (0.03 + age * 0.005) * tapeKeep) { { const h = relicHit(s, m.id, 'tape', 0); h.tired = (h.tired || 0) + 1; } return; } // Lucky Tape: same share of ordinary fatigue
          s.season.fitness[pid] = { status: 'tired', weeks: randInt(s, 1, 2) };
          s.season.log.push({ week, type: 'tired', mids: [m.id], text: `${p.name} (${m.teamName}) is tired and plays at 85 %.` });
        }
      });
    }
  },

  startChunk(s) {
    const [a, b] = Sim.chunkBounds(s)[s.season.chunkIdx];
    if (s.season.week > 0) s.season.prevPos = Object.fromEntries(Sim.sortedTable(s).map((t, i) => [t.id, i + 1])); // table arrows (QoL, 13 Dec)
    for (const m of s.managers) {
      const mods = s.season.mods[m.id] || {};
      if (mods.push) {
        delete s.season.fitness[mods.push];
        if (rand(s) < CONFIG.pushInjuryChance) s.season.pending.push({ pid: mods.push, week: randInt(s, a, b - 1) });
      }
      if (mods.rest) delete s.season.fitness[mods.rest];
      if (mods.camp) {
        m.slots.forEach(sl => {
          if (Sim.fitness(s, sl.playerId).status === 'fit' && rand(s) < 0.2) s.season.fitness[sl.playerId] = { status: 'tired', weeks: randInt(s, 1, 2) };
        });
      }
    }
    s.season.stage = 'playing';
  },

  simulateWeek(s) {
    const week = s.season.week;
    for (const [h, a] of s.season.schedule[week]) Sim.playMatch(s, h, a, week);
    Sim.updateFitness(s, week);
    Duel.settle(s, week);
    s.season.week++;
    if (s.season.week >= Sim.chunkBounds(s)[s.season.chunkIdx][1]) { s.season.stage = 'summary'; Sim.logRelics(s, week); if (s.season.ko) CL.afterBlock(s); }
  },
  // One line per relic that fired during the block.
  logRelics(s, week) {
    const TXT = {
      boot: (h, t) => `Golden Boot: ${h.extra} scored ${h.n} ${h.n === 1 ? 'goal' : 'goals'} for ${t} this block.`,
      baton: (h, t) => `Conductor's Baton tipped the midfield battle in ${h.n} ${h.n === 1 ? 'match' : 'matches'} for ${t}.`,
      knife: (h, t) => `Counter Knife gave ${t} extra chances in ${h.n} ${h.n === 1 ? 'match' : 'matches'} against teams with a better attack.`,
      wall: (h, t) => `Concrete Wall: ${t} kept ${h.n} clean ${h.n === 1 ? 'sheet' : 'sheets'}.`,
      tape: (h, t) => `Lucky Tape prevented ${[h.n ? `${h.n} ${h.n === 1 ? 'injury' : 'injuries'}` : '', h.tired ? `${h.tired} ${h.tired === 1 ? 'spell' : 'spells'} of fatigue` : ''].filter(Boolean).join(' and ')} at ${t}.`,
      magnet: (h, t) => `The Cauldron: ${t} won ${h.n} home ${h.n === 1 ? 'match' : 'matches'}.`,
      scarf: (h, t) => `Away Day Scarf: ${t} won ${h.n} away ${h.n === 1 ? 'match' : 'matches'}.`,
      gloves: (h, t) => `Iron Gloves: the ${t} keeper kept ${h.n} clean ${h.n === 1 ? 'sheet' : 'sheets'}.`,
      horn: (h, t) => `Derby Horn: ${t} were fired up in ${h.n} ${h.n === 1 ? 'match' : 'matches'} against friends.`,
      sling: (h, t) => `Giant's Sling: ${t} got extra chances in ${h.n} ${h.n === 1 ? 'match' : 'matches'} against teams above them.`,
      drum: (h, t) => `Momentum Drum: ${t} rode a win into ${h.n} ${h.n === 1 ? 'match' : 'matches'}.`,
    };
    for (const [k, h] of Object.entries(s.season.relicHits)) {
      const [mid, rel] = k.split('|');
      if (TXT[rel]) s.season.log.push({ week, type: 'relic', mids: [mid], text: TXT[rel](h, teamName(s, mid)) });
    }
    s.season.relicHits = {};
  },

  sortedTable(s) {
    return Object.entries(s.season.table).map(([id, t]) => ({ id, ...t, gd: t.gf - t.ga }))
      .sort((x, y) => y.pts - x.pts || y.gd - x.gd || y.gf - x.gf || teamName(s, x.id).localeCompare(teamName(s, y.id)));
  },
  topScorers(s, n = 10, managersOnly = false) {
    return Object.values(s.season.pstats).filter(st => st.goals > 0 && (!managersOnly || !isClub(st.mid)))
      .sort((a, b) => b.goals - a.goals || a.apps - b.apps).slice(0, n);
  },
};

/* ---------------- 4c. Manager dilemmas ---------------- */
// build(s, m) → dilemma object or null (not applicable). apply(s, m, choice, ctx) → sets next-chunk mods.
function bestStarter(s, m, exclude = []) {
  return m.slots.map(sl => P(sl.playerId))
    .filter(p => Sim.fitness(s, p.id).status !== 'injured' && !exclude.includes(p.id))
    .sort((a, b) => b.rating - a.rating)[0];
}
// Make up to n fit starters tired for 1–2 weeks (seeded). Returns the players hit.
function tireRandom(s, m, n, exclude = []) {
  const fit = m.slots.map(sl => P(sl.playerId)).filter(p => Sim.fitness(s, p.id).status === 'fit' && !exclude.includes(p.id));
  return shuffle(s, fit).slice(0, n).map(p => { s.season.fitness[p.id] = { status: 'tired', weeks: randInt(s, 1, 2) }; return p; });
}
/* Relics: build-defining items, max CONFIG.maxRelics per manager. Each one is checked where it acts
   (lineup, playMatch, updateFitness, bench) and counts its triggers in season.relicHits, logged once per block. */
const relicPct = k => `${+(CONFIG.relic[k] * 100).toFixed(1)} %`; // 0.035 → "3.5 %"
const RELICS = {
  boot:   { emoji: '⚽', name: 'Golden Boot', build: 'Star striker', fx: `Best attacker +${relicPct('boot')}` },
  baton:  { emoji: '🎼', name: "Conductor's Baton", build: 'Midfield control', fx: `+${relicPct('baton')} midfield control` },
  knife:  { emoji: '🗡️', name: 'Counter Knife', build: 'Counter-attack', fx: `+${relicPct('knife')} chances vs teams with a better attack` },
  wall:   { emoji: '🧱', name: 'Concrete Wall', build: 'Low block', fx: `+${relicPct('wall')} defence, −${relicPct('wallAtk')} attack` },
  tape:   { emoji: '🩹', name: 'Lucky Tape', build: 'Iron fitness', fx: CONFIG.relic.tape === 0.5 ? 'Half the injury and fatigue risk' : `−${relicPct('tape')} injury and fatigue risk` },
  magnet: { emoji: '🏟️', name: 'The Cauldron', build: 'Home fortress', fx: `+${relicPct('magnet')} chances at home` },
  scope:  { emoji: '🔭', name: "Scout's Spyglass", build: 'Bench scout', fx: `Bench players and reserves +${CONFIG.relic.scope} when they cover an injury, and one bench re-spin` },
  // 13 Dec (Fredrik approved the list): eight more builds.
  gloves:   { name: 'Iron Gloves', build: 'Safe hands', fx: `Keeper +${relicPct('gloves')}` },
  sling:    { name: "Giant's Sling", build: 'Giant killer', fx: `+${relicPct('sling')} chances vs teams above you in the table` },
  academy:  { name: 'Academy Badge', build: 'Youth project', fx: `Players aged 23 or under +${relicPct('academy')}` },
  oldguard: { name: 'Old Guard Medal', build: 'Experience', fx: `Players aged 30 or over +${relicPct('oldguard')}` },
  chalk:    { name: 'Wing Chalk', build: 'Wing play', fx: `Wingers and full-backs +${relicPct('chalk')}` },
  scarf:    { name: 'Away Day Scarf', build: 'Road warriors', fx: `+${relicPct('scarf')} chances away from home` },
  horn:     { name: 'Derby Horn', build: 'Friend hunter', fx: `+${relicPct('horn')} chances vs other managers` },
  drum:     { name: 'Momentum Drum', build: 'Momentum', fx: `+${relicPct('drum')} chances in the match after a win` },
};
const RELIC_ICON = { boot: 'ball', baton: 'pulse', knife: 'bolt', wall: 'shield', tape: 'cross', magnet: 'home', scope: 'eye', gloves: 'shield', sling: 'down', academy: 'star', oldguard: 'trophy', chalk: 'arrow', scarf: 'home', horn: 'bolt', drum: 'pulse' }; // UI line icons
function addRelic(s, m, id) {
  // A relic is owned once: a duplicate changes nothing and never puts another relic away.
  if (m.relics.includes(id)) return `${m.teamName} already have ${RELICS[id].name}.`;
  let note = '';
  if (m.relics.length >= CONFIG.maxRelics) note = ` ${RELICS[m.relics[0]].name} was put away.`;
  if (note) m.relics.shift();
  m.relics.push(id);
  return `${RELICS[id].name} (${RELICS[id].build}) for ${m.teamName}: ${RELICS[id].fx}.${note}`;
}
const hasRelic = (s, id, r) => !isClub(id) && managerById(s, id).relics.includes(r);
// Scout's Spyglass is passive: read from the relic list every time, so it ends the moment the relic is put away
// and can never stack. bench.plus holds only the card/cup bench boosts.
const scopePlus = m => (m.relics.includes('scope') ? CONFIG.relic.scope : 0);
const benchPlusOf = (s, m) => ((s.season.bench[m.id] || {}).plus || 0) + scopePlus(m);
const relicHit = (s, mid, r, n = 1, extra) => {
  const k = `${mid}|${r}`, h = s.season.relicHits[k] || (s.season.relicHits[k] = { n: 0, tired: 0 });
  h.n += n; if (extra) h.extra = extra;
  return h;
};
// "?" events between blocks. kind: valg (trade-off), sjanse (gamble), gave (windfall), uflaks (setback/quirk).
// Events with a single option are gifts or setbacks: they resolve with one click or by themselves after a few seconds.
const EVENT_KINDS = {
  valg: { label: 'Choice', weight: 4 },
  sjanse: { label: 'Gamble', weight: 2 },
  gave: { label: 'Gift', weight: 2, quick: true },
  uflaks: { label: 'Setback', weight: 2, quick: true },
  relikvie: { label: 'Relic', weight: 0 },
  vinter: { label: 'Winter window', weight: 0 },
  sjelden: { label: 'Rare', weight: 1 },
  ikon: { label: 'Icon', weight: 1 },
  duell: { label: 'Duel', weight: 0 },
};
// Rarity wheel: every random "?" card first lands on a tier, then a card of that tier is dealt.
// Icon falls back to Rare when the manager has no bench left (or no icon would improve the XI).
const TIERS = {
  common: { label: 'Common', weight: 35, kinds: ['valg', 'uflaks'] },
  uncommon: { label: 'Uncommon', weight: 35, kinds: ['gave', 'sjanse'] }, // 13 Dec: one ladder everywhere, gambles are a card type here
  rare: { label: 'Rare', weight: 20, kinds: ['sjelden'] },
  icon: { label: 'Icon', weight: 10, kinds: ['ikon'] },
};
const tierOfKind = kind => Object.keys(TIERS).find(t => TIERS[t].kinds.includes(kind));
const isQuick = d => !!EVENT_KINDS[d.kind].quick; // gifts and setbacks: short timer, no hand-over screen
const DILEMMAS = {
  congested: {
    kind: 'valg',
    build(s, m) {
      const tired = m.slots.map(sl => P(sl.playerId)).filter(p => Sim.fitness(s, p.id).status === 'tired').sort((a, b) => b.rating - a.rating)[0];
      const star = tired || bestStarter(s, m);
      if (!star) return null;
      const n = shortName(star.name);
      return {
        emoji: '🗓️', title: 'Fixture pile-up',
        text: `Three games in eight days. ${star.name} felt his thigh after the last match, and the medical team wants to ease the load.`,
        options: [
          { key: 'rest', label: `Rest ${n}`, desc: `${n} is rotated in and out and plays at about 75 % next block, with zero injury risk.` },
          { key: 'push', label: 'Play him anyway', desc: `Full strength all block, but a 35 % chance that ${n} picks up a muscle injury lasting several weeks.` },
        ],
        safe: 'rest', ctx: { pid: star.id },
      };
    },
    apply(s, m, key, ctx) {
      const mods = s.season.mods[m.id];
      if (key === 'rest') mods.rest = ctx.pid; else mods.push = ctx.pid;
      return key === 'rest' ? `${m.teamName} rest ${P(ctx.pid).name} through the busy spell.` : `${m.teamName} push ${P(ctx.pid).name} through the pain.`;
    },
  },
  mentality: {
    kind: 'valg',
    build(s, m) {
      return {
        emoji: '🧠', title: 'Tactical crossroads',
        text: `The TV pundits call ${m.teamName} "toothless and predictable". The dressing room wants an answer. Which mentality do you take into the next block?`,
        options: [
          { key: 'attack', label: 'All-out attack', desc: 'Full-backs push high: more goals going forward, but more open at the back.' },
          { key: 'balanced', label: 'Stay the course', desc: 'No change. Safe, but the pundits will feel proven right.' },
          { key: 'bus', label: 'Park the bus', desc: 'Compact and cynical: tighter at the back, but fewer chances.' },
        ],
        safe: 'balanced', ctx: {},
      };
    },
    apply(s, m, key) {
      const mods = s.season.mods[m.id];
      if (key === 'attack') { mods.att = 1.035; mods.def = 0.965; return `${m.teamName} go all-out attack.`; }
      if (key === 'bus') { mods.att = 0.965; mods.def = 1.035; return `${m.teamName} park the bus.`; }
      return `${m.teamName} stay the course.`;
    },
  },
  prospect: {
    kind: 'sjanse',
    build(s, m) {
      if ((s.season.mods[m.id] || {}).prospect) return null; // a loan or a legend already plays in a slot this block
      const starters = m.slots.map((sl, idx) => ({ idx, type: sl.type, p: P(sl.playerId) })).filter(x => x.type !== 'GK').sort((a, b) => a.p.rating - b.p.rating);
      for (const weak of starters.slice(0, 4)) {
        const kids = allLeaguePlayerIds(s).map(P).filter(q => !s.draft.drafted[q.id] && !Object.values(s.season.reserves).includes(q.id) && !Bench.allPids(s).includes(q.id) && q.age <= 21 && fitsSlot(q, weak.type)).sort((a, b) => b.rating - a.rating).slice(0, 3);
        if (!kids.length) continue;
        const kid = pickOne(s, kids);
        return {
          emoji: '🌱', title: 'The kid knocks on the door',
          text: `${kid.name} (${kid.age}, ${DB.clubs[kid.club].name}) has been tearing up training and is with you on loan. He could go straight in for ${weak.p.name} next block. Nobody knows if he is ready.`,
          options: [
            { key: 'gamble', label: 'Give him a chance', desc: `Could explode (up to +12) or fall flat (–4) compared with his usual rating of ${kid.rating}.`, fx: `Replaces ${weak.p.name} (${weak.p.rating}) for one block. Plays at ${kid.rating - 4}–${kid.rating + 12}` },
            { key: 'keep', label: `Keep ${shortName(weak.p.name)}`, desc: `${weak.p.name} keeps his place. No change.` },
          ],
          safe: 'keep', swap: { in: kid.id, out: weak.p.id }, ctx: { slotIdx: weak.idx, pid: kid.id },
        };
      }
      return null;
    },
    apply(s, m, key, ctx) {
      if (key !== 'gamble') return `${m.teamName} trust the regulars.`;
      s.season.mods[m.id].prospect = { slotIdx: ctx.slotIdx, pid: ctx.pid, rating: P(ctx.pid).rating + randInt(s, -4, 12) };
      return `${m.teamName} throw young ${P(ctx.pid).name} in at the deep end.`;
    },
  },
  camp: {
    kind: 'valg',
    build() {
      return {
        emoji: '🏝️', title: 'Mid-season training camp',
        text: 'The club has been offered a brutal training camp in Marbella over the international break. The players are, to put it mildly, not thrilled.',
        options: [
          { key: 'hard', label: 'Work them hard', desc: 'A slightly stronger team all next block, but each player has a 20 % chance of starting it tired.' },
          { key: 'off', label: 'Give them time off', desc: 'No effect. The players love you.' },
        ],
        safe: 'off', ctx: {},
      };
    },
    apply(s, m, key) {
      if (key === 'hard') { s.season.mods[m.id].all = 1.02; s.season.mods[m.id].camp = true; return `${m.teamName} head to a tough camp in Marbella.`; }
      return `${m.teamName} give the players time off.`;
    },
  },
  contract: {
    kind: 'valg',
    build(s, m) {
      const star = bestStarter(s, m);
      const other = star && bestStarter(s, m, [star.id]);
      if (!star || !other) return null;
      const n = shortName(star.name);
      return {
        emoji: '✍️', title: 'Contract drama',
        text: `${star.name}'s agent has called five times today. He wants the armband and a new contract, or he is "considering his future".`,
        options: [
          { key: 'armband', label: 'Give him the armband', desc: `${n} lifts his game (+8 %), but ${other.name} sulks and plays worse (–8 %).` },
          { key: 'ignore', label: 'Ignore the agent', desc: `50 % chance that ${n} sulks (–12 %) all next block.` },
        ],
        safe: 'armband', ctx: { pid: star.id, other: other.id },
      };
    },
    apply(s, m, key, ctx) {
      const mods = s.season.mods[m.id];
      mods.playerMult = mods.playerMult || {};
      if (key === 'armband') {
        mods.playerMult[ctx.pid] = 1.08; mods.playerMult[ctx.other] = 0.92;
        return `©️ ${P(ctx.pid).name} is the new captain of ${m.teamName}. ${P(ctx.other).name} is not impressed.`;
      }
      if (rand(s) < 0.5) { mods.playerMult[ctx.pid] = 0.88; return `${P(ctx.pid).name} sulks after ${m.teamName} ignored his agent.`; }
      return `${P(ctx.pid).name} shrugged it off when ${m.teamName} ignored his agent.`;
    },
  },
  // --- New "?" events: lab/scout/sponsor are trade-offs, gifts and setbacks resolve with one click. ---
  lab: {
    kind: 'sjanse',
    build() {
      return {
        emoji: '🧪', title: 'Mystery training method',
        text: 'A sports scientist with far too many cables turns up at training. He promises "marginal gains". Nobody quite understands what the machine does.',
        options: [
          { key: 'skip', label: 'No, thanks', desc: 'No effect. Safe.' },
          { key: 'try', label: 'Try it carefully', desc: '60 % chance of a slightly stronger team (+3 %) next block, otherwise nothing happens.' },
          { key: 'allin', label: 'Whole squad in the machine', desc: '40 % chance of a much stronger team (+7 %). Otherwise the team gets weaker (–4 %) and one player gets tired.' },
        ],
        safe: 'skip', ctx: {},
      };
    },
    apply(s, m, key) {
      const mods = s.season.mods[m.id];
      if (key === 'try') {
        if (rand(s) < 0.6) { mods.all = 1.03; return `The careful test worked: ${m.teamName} are a bit sharper next block (+3 %).`; }
        return `${m.teamName} tested the machine. It beeped a bit and did nothing.`;
      }
      if (key === 'allin') {
        if (rand(s) < 0.4) { mods.all = 1.07; return `Jackpot! The machine made ${m.teamName} much stronger next block (+7 %).`; }
        mods.all = 0.96;
        const p = tireRandom(s, m, 1)[0];
        return `The machine broke mid-session. ${m.teamName} are weaker next block (–4 %)${p ? `, and ${p.name} is tired` : ''}.`;
      }
      return `${m.teamName} sent the sports scientist home.`;
    },
  },
  scout: {
    kind: 'valg',
    build() {
      return {
        emoji: '🕵️', title: 'Misplaced scouting report',
        text: 'An envelope marked "MANAGER ONLY" ended up in the wrong pigeonhole. Inside are detailed notes on next block\'s opponents.',
        options: [
          { key: 'file', label: 'Put it in a drawer', desc: 'No change.' },
          { key: 'counter', label: 'Play on the counter', desc: 'Tighter at the back (+4 %), slightly fewer chances going forward (–2 %).' },
          { key: 'dice', label: 'Let the assistant pick a note', desc: 'Completely unpredictable: could boost your attack or defence, or mess things up.' },
        ],
        safe: 'file', ctx: {},
      };
    },
    apply(s, m, key) {
      const mods = s.season.mods[m.id];
      if (key === 'counter') { mods.def = 1.04; mods.att = 0.98; return `${m.teamName} switch to counter-attacking football (+4 % at the back, –2 % going forward).`; }
      if (key === 'dice') {
        const roll = pickOne(s, [
          [() => (mods.att = 1.05), 'drew "attack down the left". It worked: +5 % going forward'],
          [() => (mods.def = 1.05), 'drew "double up on their striker". It worked: +5 % at the back'],
          [() => (mods.all = 1.03), 'drew "just go for it". The whole team lifts 3 %'],
          [() => (mods.all = 0.97), 'drew a shopping list. The team is confused: –3 %'],
        ]);
        roll[0]();
        return `The ${m.teamName} assistant ${roll[1]}.`;
      }
      return `${m.teamName} put the scouting report in a drawer.`;
    },
  },
  sponsor: {
    kind: 'valg',
    build(s, m) {
      const star = bestStarter(s, m);
      if (!star) return null;
      const n = shortName(star.name);
      return {
        emoji: '📸', title: 'The sponsor wants an advert',
        text: `The shirt sponsor wants to film ${star.name} in bubble wrap on a bouncy castle. The money is good, but filming takes a whole training day.`,
        options: [
          { key: 'decline', label: 'Say no', desc: 'No change.' },
          { key: 'film', label: `Send ${n}`, desc: `${n} gets a confidence boost (+6 %), but another player is tired after the extra session.` },
          { key: 'mascot', label: 'Send the mascot instead', desc: 'If it goes viral, the team gets a lift. If it flops, the whole league laughs at you.' },
        ],
        safe: 'decline', ctx: { pid: star.id },
      };
    },
    apply(s, m, key, ctx) {
      const mods = s.season.mods[m.id];
      if (key === 'film') {
        mods.playerMult = mods.playerMult || {};
        mods.playerMult[ctx.pid] = 1.06;
        const p = tireRandom(s, m, 1, [ctx.pid])[0];
        return `${P(ctx.pid).name} loved the camera (+6 %)${p ? `, but ${p.name} is tired after the extra session` : ''}.`;
      }
      if (key === 'mascot') {
        if (rand(s) < 0.5) { mods.all = 1.02; return `The ${m.teamName} mascot video went viral. The dressing room is in a great mood (+2 %).`; }
        mods.all = 0.98; return `The ${m.teamName} mascot video flopped. The whole league is laughing (–2 %).`;
      }
      return `${m.teamName} turned the sponsor down.`;
    },
  },
  physio: {
    kind: 'gave',
    build(s, m) {
      const hurt = m.slots.filter(sl => Sim.fitness(s, sl.playerId).status === 'injured').length;
      return { emoji: '🩺', title: 'The miracle physio', text: `A retired physio with magic hands spends a week with you.${hurt ? ` ${hurt} ${hurt === 1 ? 'player is' : 'players are'} injured.` : ''}`,
        options: [{ key: 'heal', label: 'Treat the injuries', desc: '' }, { key: 'prevent', label: 'Prevention', desc: '' }], safe: 'heal', ctx: {} };
    },
    apply(s, m, key) {
      if (key === 'prevent') { s.season.mods[m.id].noInjury = true; return `The ${m.teamName} physio works on prevention: no new injuries next block.`; }
      const healed = [];
      for (const sl of m.slots) {
        const f = s.season.fitness[sl.playerId];
        if (f) { if (f.status === 'injured') s.season.lostWeeks[sl.playerId] -= f.weeks; healed.push(P(sl.playerId).name); delete s.season.fitness[sl.playerId]; delete s.season.reserves[sl.playerId]; }
      }
      return healed.length ? `The miracle physio got ${healed.join(' and ')} at ${m.teamName} fully fit.` : `Everyone at ${m.teamName} was fit. The physio drank coffee.`;
    },
  },
  hotstreak: {
    kind: 'gave',
    build(s, m) {
      const fit = shuffle(s, m.slots.map(sl => P(sl.playerId)).filter(p => Sim.fitness(s, p.id).status === 'fit')).slice(0, 2);
      if (fit.length < 2) return null;
      return { emoji: '🔥', title: 'Purple patch', text: 'Two players are hitting everything in training. Who gets to ride the wave?',
        options: fit.map((p, i) => ({ key: 'p' + i, label: shortName(p.name), desc: '', fx: `${shortName(p.name)} +10 %` })), safe: 'p0', ctx: { pids: fit.map(p => p.id) } };
    },
    apply(s, m, key, ctx) {
      const pid = ctx.pids[key === 'p1' ? 1 : 0], mods = s.season.mods[m.id];
      mods.playerMult = mods.playerMult || {};
      mods.playerMult[pid] = 1.1;
      return `${P(pid).name} is in red-hot form for ${m.teamName} (+10 %).`;
    },
  },
  fanfund: {
    kind: 'gave',
    build() {
      return { emoji: '🎉', title: 'The fans chip in', text: 'The supporters club has raised some money. What should it go on?',
        options: [{ key: 'flight', label: 'Charter flights', desc: '' }, { key: 'scout', label: 'Bench training', desc: '', fx: 'Bench players +2 when they come in' }], safe: 'flight', ctx: {} };
    },
    apply(s, m, key) {
      if (key === 'scout') { if (s.season.bench[m.id]) s.season.bench[m.id].plus = (s.season.bench[m.id].plus || 0) + CONFIG.benchPlus; return `The ${m.teamName} fans paid for bench training (+2 for bench players).`; }
      s.season.mods[m.id].all = 1.02; return `The ${m.teamName} fans chipped in for charter flights (+2 %).`;
    },
  },
  mystery: {
    kind: 'gave',
    build(s, m) {
      const full = m.relics.length >= CONFIG.maxRelics;
      return { emoji: '📦', title: 'Mystery parcel in the dressing room', text: 'No sender, just a sticker: "For the manager".',
        options: [{ key: 'open', label: 'Open it', desc: '', fx: `Random relic${full ? `, replaces ${RELICS[m.relics[0]].name}` : ''}` }, { key: 'sell', label: 'Sell it online', desc: '' }],
        safe: full ? 'sell' : 'open', ctx: {} };
    },
    apply(s, m, key) {
      if (key === 'sell') { s.season.mods[m.id].all = 1.02; return `${m.teamName} sold the parcel and bought new balls (+2 %).`; }
      const id = pickOne(s, Object.keys(RELICS).filter(r => !m.relics.includes(r)));
      return `The parcel contained ${addRelic(s, m, id)}`;
    },
  },
  flu: {
    kind: 'uflaks',
    build() {
      return { emoji: '🤢', title: 'Stomach bug in the camp', text: 'Someone ate a petrol station prawn sandwich on the bus.',
        options: [{ key: 'shield', label: 'Protect the star', desc: '' }, { key: 'isolate', label: 'Isolate the squad', desc: '' }], safe: 'shield', ctx: {} };
    },
    apply(s, m, key) {
      if (key === 'isolate') { s.season.mods[m.id].all = 0.98; return `${m.teamName} isolated the squad. Nobody got ill, but training suffered (–2 %).`; }
      const star = bestStarter(s, m);
      const ps = tireRandom(s, m, 2, star ? [star.id] : []);
      return ps.length ? `Stomach bug at ${m.teamName}: ${ps.map(p => p.name).join(' and ')} ${ps.length === 1 ? 'is' : 'are'} tired${star ? `, but ${star.name} escaped` : ''}.` : `The bug passed ${m.teamName} by.`;
    },
  },
  boots: {
    kind: 'uflaks',
    build() {
      return { emoji: '👟', title: 'Wrong boots delivered', text: 'The supplier sent indoor trainers. For grass. In November.',
        options: [{ key: 'wear', label: 'Play in them', desc: '' }, { key: 'borrow', label: 'Borrow from the youth team', desc: '' }], safe: 'wear', ctx: {} };
    },
    apply(s, m, key) {
      if (key === 'borrow') {
        if (rand(s) < 0.5) return `The youth team had the right boots. ${m.teamName} got away with it.`;
        s.season.mods[m.id].att = 0.95; return `The youth boots were two sizes too small. ${m.teamName} get –5 % going forward.`;
      }
      s.season.mods[m.id].att = 0.97; return `${m.teamName} slide around in the wrong boots (–3 % going forward).`;
    },
  },
  haircut: {
    kind: 'uflaks',
    build(s, m) {
      const gk = m.slots.find(sl => sl.type === 'GK');
      return { emoji: '💇', title: 'The keeper has a new haircut', text: `${P(gk.playerId).name} has a bold new hairdo. Will it help, or ruin his focus?`,
        options: [{ key: 'praise', label: 'Praise the haircut', desc: '' }, { key: 'barber', label: 'Send him to the barber', desc: '' }], safe: 'barber', ctx: { pid: gk.playerId } };
    },
    apply(s, m, key, ctx) {
      const mods = s.season.mods[m.id];
      mods.playerMult = mods.playerMult || {};
      if (key === 'barber') { mods.playerMult[ctx.pid] = 0.98; return `${P(ctx.pid).name} has his old haircut back, but is a bit grumpy (–2 %).`; }
      const up = rand(s) < 0.5;
      mods.playerMult[ctx.pid] = up ? 1.06 : 0.94;
      return up ? `The new haircut gave ${P(ctx.pid).name} superpowers (+6 %).` : `${P(ctx.pid).name} keeps checking himself in the mirror (–6 %).`;
    },
  },
  // ---- 13 Dec (Fredrik approved): ten more cards ----
  mindgames: {
    kind: 'valg',
    build(s, m) {
      const rivals = s.managers.filter(x => x.id !== m.id);
      if (!rivals.length) return null;
      const r = pickOne(s, rivals);
      return { title: 'Mind games', text: `${r.name} told the papers that ${m.teamName} "would struggle in a pub league". The cameras are waiting for your answer.`,
        options: [{ key: 'fire', label: 'Fire back', desc: 'Your players are fired up for the friends, but lose their shape a little.' },
          { key: 'calm', label: 'Stay calm', desc: '"No comment." Nothing changes.' }], safe: 'calm', ctx: {} };
    },
    apply(s, m, key) {
      if (key !== 'fire') return `${m.teamName} kept quiet in the press.`;
      const mods = s.season.mods[m.id];
      mods.vsMgr = (mods.vsMgr || 1) * 1.06; mods.def = (mods.def || 1) * 0.98;
      return `${m.teamName} fired back in the press. The friends had better watch out.`;
    },
  },
  party: {
    kind: 'valg',
    build(s, m) {
      const cap = (s.season.bands && s.season.bands[m.id] && s.season.bands[m.id].captain && P(s.season.bands[m.id].captain)) || bestStarter(s, m);
      if (!cap) return null;
      return { title: "The captain's birthday", text: `${cap.name} turns ${cap.age + 1} and has booked a karaoke room for the whole squad. On a Tuesday.`,
        options: [{ key: 'allow', label: 'Let them party', desc: 'Great for team spirit, but someone might not be fresh on Saturday.' },
          { key: 'cancel', label: 'Cancel it', desc: 'Cake in the canteen instead. No change.' }], safe: 'cancel', ctx: {} };
    },
    apply(s, m, key) {
      if (key !== 'allow') return `${m.teamName} had cake in the canteen.`;
      const mods = s.season.mods[m.id];
      mods.all = (mods.all || 1) * 1.02;
      const hit = rand(s) < 0.15 ? tireRandom(s, m, 1) : [];
      return `${m.teamName} partied (+2 %).${hit.length ? ` ${hit[0].name} is still tired.` : ' Everyone made it to training.'}`;
    },
  },
  penalties: {
    kind: 'sjanse',
    build(s, m) {
      const st = m.slots.map(sl => P(sl.playerId)).filter(p => POS_GROUPS.ATTK.positions.includes(p.positions[0])).sort((a, b) => b.rating - a.rating)[0] || bestStarter(s, m);
      if (!st) return null;
      return { title: 'Penalty row', text: `${st.name} grabbed the ball from the regular taker in training and scored ten in a row. Now he wants the job.`,
        options: [{ key: 'striker', label: `Give ${shortName(st.name)} the job`, desc: 'He could be ice cold, or he could freeze.' },
          { key: 'keep', label: 'Keep the old taker', desc: 'No change.' }], safe: 'keep', ctx: {} };
    },
    apply(s, m, key) {
      if (key !== 'striker') return `${m.teamName} kept their penalty taker.`;
      const mods = s.season.mods[m.id], up = rand(s) < 0.5;
      mods.att = (mods.att || 1) * (up ? 1.06 : 0.97);
      return up ? `The new penalty taker at ${m.teamName} is ice cold (+6 % attack).` : `The new penalty taker at ${m.teamName} froze (−3 % attack).`;
    },
  },
  storm: {
    kind: 'sjanse',
    build() {
      return { title: 'Storm warning', text: 'Gale-force winds are forecast for the whole block. The assistant wants to go long and play for second balls.',
        options: [{ key: 'long', label: 'Go long', desc: 'Works well in the wind, unless it does not.' },
          { key: 'pass', label: 'Keep passing', desc: 'No change.' }], safe: 'pass', ctx: {} };
    },
    apply(s, m, key) {
      if (key !== 'long') return `${m.teamName} kept passing through the storm.`;
      const mods = s.season.mods[m.id], up = rand(s) < 0.6;
      mods.all = (mods.all || 1) * (up ? 1.04 : 0.97);
      return up ? `${m.teamName} went long and the wind was on their side (+4 %).` : `${m.teamName} went long and the ball kept blowing out (−3 %).`;
    },
  },
  viral: {
    kind: 'gave',
    build(s, m) {
      const st = m.slots.map(sl => P(sl.playerId)).filter(p => POS_GROUPS.ATTK.positions.includes(p.positions[0]) && Sim.fitness(s, p.id).status !== 'injured').sort((a, b) => b.rating - a.rating)[0];
      if (!st) return null;
      return { title: 'Viral celebration', text: `${st.name}'s goal celebration has 40 million views. The whole country is copying it.`,
        options: [{ key: 'star', label: `Let ${shortName(st.name)} enjoy it`, desc: '', fx: `${shortName(st.name)} +6 %` }, { key: 'team', label: 'Make it a team dance', desc: '', fx: '+2 % team' }], safe: 'team', ctx: { pid: st.id } };
    },
    apply(s, m, key, ctx) {
      const mods = s.season.mods[m.id];
      if (key === 'star') { mods.playerMult = mods.playerMult || {}; mods.playerMult[ctx.pid] = (mods.playerMult[ctx.pid] || 1) * 1.06; return `${P(ctx.pid).name} is on top of the world (+6 %).`; }
      mods.all = (mods.all || 1) * 1.02; return `The whole ${m.teamName} squad does the dance (+2 %).`;
    },
  },
  pitch: {
    kind: 'gave',
    build() {
      return { title: 'The perfect pitch', text: 'The groundsman has had the best month of his life. What should he do with the grass?',
        options: [{ key: 'fast', label: 'Short and fast', desc: '', fx: '+5 % chances at home' }, { key: 'soft', label: 'Soft and deep', desc: '', fx: 'Half the injury risk' }], safe: 'fast', ctx: {} };
    },
    apply(s, m, key) {
      const mods = s.season.mods[m.id];
      if (key === 'soft') { mods.lowInjury = true; return `${m.teamName} play on a soft pitch: half the injury risk next block.`; }
      mods.home = (mods.home || 1) * 1.05; return `${m.teamName} play on a fast pitch at home (+5 % chances).`;
    },
  },
  bus: {
    kind: 'uflaks',
    build() {
      return { title: 'The team bus broke down', text: 'Smoke from the engine, two hours from the next away ground. The driver says "probably the gearbox".',
        options: [{ key: 'walk', label: 'Walk the last bit', desc: '', fx: '1–2 players tired' }, { key: 'taxi', label: 'Order taxis', desc: '', fx: '−2 % chances away' }], safe: 'taxi', ctx: {} };
    },
    apply(s, m, key) {
      if (key === 'walk') { const ps = tireRandom(s, m, randInt(s, 1, 2)); return `${m.teamName} walked in. ${ps.length ? `${ps.map(p => p.name).join(' and ')} ${ps.length === 1 ? 'is' : 'are'} tired.` : 'Nobody minded.'}`; }
      const mods = s.season.mods[m.id];
      mods.away = (mods.away || 1) * 0.98; return `${m.teamName} spent the block in taxis (−2 % away).`;
    },
  },
  referee: {
    kind: 'uflaks',
    build() {
      return { title: 'The referee has it in for you', text: 'Three penalties against you in two games. The same referee has your next block.',
        options: [{ key: 'accept', label: 'Accept it', desc: '', fx: '−3 % team' }, { key: 'complain', label: 'Complain to the league', desc: '', fx: '50 %: nothing. 50 %: −5 % team' }], safe: 'accept', ctx: {} };
    },
    apply(s, m, key) {
      const mods = s.season.mods[m.id];
      if (key === 'complain' && rand(s) < 0.5) return `The league agreed with ${m.teamName}. A new referee takes over.`;
      const f = key === 'complain' ? 0.95 : 0.97;
      mods.all = (mods.all || 1) * f;
      return key === 'complain' ? `The league ignored ${m.teamName}, and the referee heard about it (−5 %).` : `${m.teamName} bite their tongue (−3 %).`;
    },
  },
  relic: {
    kind: 'relikvie', special: true, // only dealt at RELIC_PAUSES, never drawn at random
    build(s, m) {
      const offer = shuffle(s, Object.keys(RELICS).filter(r => !m.relics.includes(r))).slice(0, 3);
      if (!offer.length) return null;
      const full = m.relics.length >= CONFIG.maxRelics;
      return { emoji: '🏺', title: 'Choose a relic', text: `Relics give your team a clear identity for the rest of the season. You can hold ${CONFIG.maxRelics}.${full ? ` A new pick replaces ${RELICS[m.relics[0]].name}.` : ''}`,
        options: [...offer.map(r => ({ key: r, label: RELICS[r].name, icon: RELIC_ICON[r], desc: RELICS[r].build, fx: RELICS[r].fx })), ...(full ? [{ key: 'skip', label: 'Keep what I have', desc: '', fx: 'No change' }] : [])],
        safe: full ? 'skip' : offer[0], ctx: {} };
    },
    apply(s, m, key) { return key === 'skip' || !RELICS[key] ? `${m.teamName} kept their relics.` : `${addRelic(s, m, key)}`; },
  },
  winter: {
    kind: 'vinter', special: true, // only dealt after block CONFIG.winterAfter
    build(s, m) {
      const offers = Winter.offers(s, m);
      if (!offers.length) return null;
      return { title: 'Winter window', text: `Three spots in your XI are up for review. Sign any of the ${offers.length} targets, or none. Signings stay for the rest of the season; the player you let go returns to the pool.`,
        options: [{ key: 'done', label: 'Confirm', desc: '', fx: '' }], safe: 'done', ctx: { offers } };
    },
    apply(s, m, key, ctx, picks = []) {
      const done = Winter.execute(s, m, ctx.offers, picks);
      return done.length ? `Winter window: ${m.teamName} signed ${done.map(t => `${P(t.in).name} (${P(t.in).rating}) for ${P(t.out).name} (${P(t.out).rating})`).join(', ')}.` : `Winter window: ${m.teamName} kept their squad.`;
    },
  },
  // ---- Rare tier: bigger effects than common cards, still a choice between two good things ----
  masterclass: {
    kind: 'sjelden',
    build(s, m) {
      const hurt = m.slots.filter(sl => Sim.fitness(s, sl.playerId).status !== 'fit').length;
      return { title: 'A legend runs training', text: `${s.settings.leagueId === 'CL' ? 'A Champions League' : 'A Premier League'} great spends a week at ${m.teamName}. ${hurt ? `${hurt} of your starters ${hurt === 1 ? 'is' : 'are'} injured or tired.` : 'The whole squad is fit.'} What should he work on?`,
        options: [{ key: 'drills', label: 'Finishing drills', desc: 'Sharper in front of goal and in every duel.' }, { key: 'recovery', label: 'Recovery week', desc: 'Ice baths, sleep coaching and his old physio.' }], safe: 'drills', ctx: {} };
    },
    apply(s, m, key) {
      const mods = s.season.mods[m.id];
      if (key === 'drills') { mods.all = (mods.all || 1) * 1.05; return `A legend ran finishing drills at ${m.teamName}: +5 % next block.`; }
      for (const sl of m.slots) {
        const f = s.season.fitness[sl.playerId];
        if (f) { if (f.status === 'injured') s.season.lostWeeks[sl.playerId] -= f.weeks; delete s.season.fitness[sl.playerId]; delete s.season.reserves[sl.playerId]; }
      }
      mods.noInjury = true;
      return `A legend ran a recovery week at ${m.teamName}: everyone fit, and no new injuries next block.`;
    },
  },
  superagent: {
    kind: 'sjelden',
    build(s, m) {
      const busy = new Set([...Bench.allPids(s), ...Object.values(s.season.reserves).filter(Boolean)]);
      const weak = m.slots.map((sl, idx) => ({ idx, type: sl.type, p: P(sl.playerId) })).sort((a, b) => a.p.rating - b.p.rating);
      for (const w of weak.slice(0, 4)) {
        const t = allLeaguePlayerIds(s).map(P).filter(q => !s.draft.drafted[q.id] && !busy.has(q.id) && q.positions[0] === SLOT_TYPES[w.type].accepts[0] && q.rating > w.p.rating).sort((a, b) => b.rating - a.rating || a.id.localeCompare(b.id))[0];
        if (!t) continue;
        return { title: 'The super-agent calls', text: `"I can get you ${t.name} (${t.rating}, ${DB.clubs[t.club].name}) for ${w.p.name}. Today only. Or I owe you a favour."`,
          options: [{ key: 'sign', label: `Sign ${shortName(t.name)}`, desc: `${t.name} replaces ${w.p.name} (${w.p.rating}) for the rest of the season.`, fx: `+${t.rating - w.p.rating} rating in that spot, for good` },
            { key: 'favour', label: 'Take the favour', desc: 'He gets your bench players in shape.', fx: 'Bench players +2 when they come in' }],
          safe: 'favour', ctx: { offers: [{ slotIdx: w.idx, type: w.type, out: w.p.id, in: t.id }] } };
      }
      return null;
    },
    apply(s, m, key, ctx) {
      if (key === 'sign') {
        const done = Winter.execute(s, m, ctx.offers, [0]);
        if (done.length) return `Super-agent: ${m.teamName} signed ${P(done[0].in).name} (${P(done[0].in).rating}) for ${P(done[0].out).name}.`;
      }
      if (s.season.bench[m.id]) s.season.bench[m.id].plus = (s.season.bench[m.id].plus || 0) + CONFIG.benchPlus;
      return `Super-agent: ${m.teamName} took the favour, bench players +2.`;
    },
  },
  genius: {
    kind: 'sjelden',
    build(s, m) {
      return { title: 'Tactical masterplan', text: `Your analyst has found the same weakness in every team you face next block. ${m.teamName} know exactly where to hurt them.`,
        options: [{ key: 'total', label: 'Total football', desc: 'Press high and pass through them.' }, { key: 'jugular', label: 'Go for the jugular', desc: 'Everything into attack.' }], safe: 'total', ctx: {} };
    },
    apply(s, m, key) {
      const mods = s.season.mods[m.id];
      if (key === 'total') { mods.att = (mods.att || 1) * 1.04; mods.def = (mods.def || 1) * 1.04; return `${m.teamName} play total football next block.`; }
      mods.att = (mods.att || 1) * 1.08;
      return `${m.teamName} go for the jugular next block.`;
    },
  },
  science: {
    kind: 'sjelden',
    build(s, m) {
      if ((s.season.lab || {})[m.id]) return null;
      return { title: 'Sports science lab', text: `A university offers ${m.teamName} a full sports science lab: sleep trackers, cryo chambers, the lot. Or they can lend you their analyst for a block.`,
        options: [{ key: 'lab', label: 'Build the lab', desc: 'Lasts for the rest of the season.', fx: 'Half the injury risk all season' },
          { key: 'analyst', label: 'Borrow the analyst', desc: 'Short-term, but sharp.', fx: '+4 % team next block' }], safe: 'lab', ctx: {} };
    },
    apply(s, m, key) {
      if (key === 'analyst') { const mods = s.season.mods[m.id]; mods.all = (mods.all || 1) * 1.04; return `${m.teamName} borrowed a top analyst (+4 % next block).`; }
      (s.season.lab || (s.season.lab = {}))[m.id] = true;
      return `${m.teamName} built a sports science lab: half the injury risk for the rest of the season.`;
    },
  },
  loan: {
    kind: 'sjelden',
    build(s, m) {
      const busy = new Set([...Bench.allPids(s), ...Object.values(s.season.reserves).filter(Boolean), ...Object.values(s.season.mods).map(x => x.prospect && x.prospect.pid)]);
      const weak = m.slots.map((sl, idx) => ({ idx, type: sl.type, p: P(sl.playerId) })).filter(x => Sim.fitness(s, x.p.id).status !== 'injured').sort((a, b) => a.p.rating - b.p.rating);
      for (const w of weak.slice(0, 4)) {
        const t = leagueClubIds(s).filter(cid => isTopClub(s, cid)).flatMap(cid => DB.clubs[cid].playerIds).map(P)
          .filter(q => !s.draft.drafted[q.id] && !busy.has(q.id) && q.positions[0] === SLOT_TYPES[w.type].accepts[0] && q.rating > w.p.rating)
          .sort((a, b) => b.rating - a.rating || a.id.localeCompare(b.id))[0];
        if (!t) continue;
        return { title: 'Loan from a giant', text: `${DB.clubs[t.club].name} want ${t.name} to get some games. He can play one block for ${m.teamName}.`,
          options: [{ key: 'loan', label: `Take ${shortName(t.name)} on loan`, desc: `${t.name} (${t.rating}) plays instead of ${w.p.name} (${w.p.rating}) next block.`, fx: `+${t.rating - w.p.rating} rating in that spot for one block` },
            { key: 'favour', label: 'Ask for a favour instead', desc: 'Their coaches lend you a set piece routine.', fx: '+3 % attack next block' }],
          safe: 'loan', swap: { in: t.id, out: w.p.id }, ctx: { slotIdx: w.idx, pid: t.id } };
      }
      return null;
    },
    apply(s, m, key, ctx) {
      const mods = s.season.mods[m.id];
      if (key === 'loan' && !s.draft.drafted[ctx.pid] && !mods.prospect) {
        mods.prospect = { slotIdx: ctx.slotIdx, pid: ctx.pid, rating: P(ctx.pid).rating, loan: true };
        return `${P(ctx.pid).name} joins ${m.teamName} on loan for one block, instead of ${P(m.slots[ctx.slotIdx].playerId).name}.`;
      }
      mods.att = (mods.att || 1) * 1.03; return `${m.teamName} learned a new set piece routine (+3 % attack).`;
    },
  },
  chest: {
    kind: 'sjelden',
    build(s, m) {
      const offer = shuffle(s, Object.keys(RELICS).filter(r => !m.relics.includes(r))).slice(0, 2);
      if (offer.length < 2) return null;
      const full = m.relics.length >= CONFIG.maxRelics;
      return { title: 'The old kit room', text: `Clearing out the kit room at ${m.teamName}, the staff found two old relics behind the washing machine.${full ? ` Taking one puts ${RELICS[m.relics[0]].name} away.` : ''}`,
        options: offer.map(r => ({ key: r, label: RELICS[r].name, desc: RELICS[r].build, fx: RELICS[r].fx })), safe: offer[0], ctx: {} };
    },
    apply(s, m, key) { return RELICS[key] ? `In the kit room: ${addRelic(s, m, key)}` : `${m.teamName} left the kit room as it was.`; },
  },
  // ---- Icon tier: give up the whole bench for a historic great who stays for the rest of the season ----
  icon: {
    kind: 'ikon',
    build(s, m) {
      const b = s.season.bench[m.id];
      if (!b || !b.pids.length) return null;
      const offers = [];
      for (const id of shuffle(s, modePids(s, 'ICN'))) {
        if (s.draft.drafted[id]) continue;
        const fits = m.slots.map((sl, idx) => ({ sl, idx })).filter(x => fitsSlot(P(id), x.sl.type) && P(x.sl.playerId).rating < P(id).rating && !offers.some(o => o.slotIdx === x.idx));
        if (!fits.length) continue;
        const t = fits.sort((a, c) => P(a.sl.playerId).rating - P(c.sl.playerId).rating)[0]; // the weakest starter he can replace
        offers.push({ slotIdx: t.idx, type: t.sl.type, out: t.sl.playerId, in: id });
        if (offers.length === 2) break;
      }
      if (!offers.length) return null;
      return { title: s.settings.leagueId === 'CL' ? 'A Champions League Icon is available' : 'An Icon is available', text: `A legend wants one last season, at ${m.teamName}. The price: your whole bench. The Icon stays for the rest of the season, lifts the whole team ${Math.round(CONFIG.iconMorale * 100)} % while he plays fit, and the player he replaces goes back to the pool.`,
        options: [...offers.map((o, i) => ({ key: String(i), label: `Sign ${P(o.in).name}`, desc: `Replaces ${P(o.out).name} (${P(o.out).rating}).`, fx: `${P(o.in).rating} rating. Team +${Math.round(CONFIG.iconMorale * 100)} % while he plays. Bench gone`, pid: o.in })),
          { key: 'keep', label: 'Keep my bench', desc: 'Your three bench players stay.', fx: 'No change' }],
        safe: 'keep', ctx: { offers } };
    },
    apply(s, m, key, ctx) {
      if (key === 'keep' || !ctx.offers[+key]) return `${m.teamName} kept their bench and let the Icon go.`;
      const done = Winter.execute(s, m, ctx.offers, [+key]);
      if (!done.length) return `${m.teamName} kept their bench.`;
      const reunion = iconBonus(m, P(done[0].in)) ? ` Reunited with his old clubs: +${CONFIG.iconLinkBonus} rating.` : '';
      const b = s.season.bench[m.id];
      b.pids = []; b.icon = done[0].in;
      return `${m.teamName} gave up their bench for ${P(done[0].in).name} (${P(done[0].in).rating}). ${P(done[0].out).name} leaves.${reunion}`;
    },
  },
  // ---- Duel: dealt by Duel.card, never at random ----
  duel: {
    kind: 'duell', special: true,
    build: () => null,
    apply(s, m, key, ctx) {
      const opp = managerById(s, ctx.opp);
      if (ctx.step === 'offer') {
        if (key !== 'challenge') return `${m.teamName} play ${opp.teamName} as a normal match.`;
        if (opp.isBot) return Duel.start(s, ctx.pair);
        s.dilemma.duelQ.unshift({ ...ctx.pair, reply: true, from: m.id, to: opp.id });
        return `${m.teamName} challenged ${opp.teamName} to a duel.`;
      }
      if (key === 'accept') return Duel.start(s, ctx.pair);
      const mods = s.season.mods[opp.id] || (s.season.mods[opp.id] = {});
      mods.duel = (mods.duel || 1) * CONFIG.duelDeclineBonus;
      return `${m.teamName} turned the duel down. ${opp.teamName} get +${Math.round((CONFIG.duelDeclineBonus - 1) * 100)} % next block.`;
    },
  },
};

/* Duels: manager pairs that meet in the next block get a duel card (humans) or decide by chance (two bots).
   The match is played as normal; the winner gets CONFIG.duelPrize for the block after. A draw gives nothing. */
const Duel = {
  pairs(s) {
    const next = s.season.chunkIdx + 1;
    if (next >= modeOf(s).chunks.length - 1) return [];
    const [a, b] = Sim.chunkBounds(s)[next], out = [];
    for (let w = a; w < b; w++) for (const [h, aw] of s.season.schedule[w]) {
      if (!isClub(h) && !isClub(aw) && !out.some(p => [p.a, p.b].includes(h) || [p.a, p.b].includes(aw))) out.push({ a: h, b: aw, week: w }); // max one duel per manager per block
    }
    return out;
  },
  label: (s, p) => `${teamName(s, p.a)} v ${teamName(s, p.b)} in week ${p.week + 1}`,
  start(s, p) {
    if (!s.season.duels.some(d => d.week === p.week && d.a === p.a)) s.season.duels.push({ a: p.a, b: p.b, week: p.week, winner: undefined });
    return `Duel on: ${Duel.label(s, p)}. The winner spins the prize wheel.`;
  },
  // Turn one queue entry into a card for a human, or settle it right away for bots. Returns null when no card is needed.
  card(s, e) {
    const A = managerById(s, e.a), B = managerById(s, e.b), prize = 'a spin on the prize wheel';
    const base = { id: 'duel', kind: 'duell', seconds: eventSeconds(s, false) };
    if (e.reply) {
      const me = managerById(s, e.to), from = managerById(s, e.from), pair = { a: e.a, b: e.b, week: e.week };
      return { ...base, managerId: me.id, title: `${from.teamName} want a duel`, text: `${from.name} has challenged you for week ${e.week + 1}. The winner gets ${prize} (Common to Icon). A draw: nothing.`,
        options: [{ key: 'accept', label: 'Accept the duel', desc: 'Win the match, win the prize.', fx: 'Win: prize spin, Common to Icon' },
          { key: 'decline', label: 'Chicken out', desc: `${from.name} gets a small boost for free.`, fx: `${from.teamName} +${Math.round((CONFIG.duelDeclineBonus - 1) * 100)} % next block` }],
        safe: 'accept', ctx: { step: 'reply', pair, opp: from.id } };
    }
    const hs = [A, B].filter(m => !m.isBot);
    if (!hs.length) {
      if (rand(s) < CONFIG.botDuelChance) s.season.log.push({ week: s.season.week, type: 'duel', mids: [A.id, B.id], text: Duel.start(s, e) });
      return null;
    }
    const me = hs[0], opp = me === A ? B : A;
    return { ...base, managerId: me.id, title: `Duel ${opp.teamName}?`, text: `You meet ${opp.teamName} in week ${e.week + 1}. Challenge ${opp.name} to a duel: the winner gets ${prize} (Common to Icon). A draw: nothing.`,
      options: [{ key: 'challenge', label: 'Challenge', desc: opp.isBot ? `${opp.name} always accepts.` : `${opp.name} can accept or chicken out.`, fx: 'Win: prize spin, Common to Icon' },
        { key: 'pass', label: 'Not this time', desc: 'Just a normal match.', fx: 'No change' }],
      safe: 'pass', ctx: { step: 'offer', pair: { a: e.a, b: e.b, week: e.week }, opp: opp.id } };
  },
  // After each week: decide duels played that week and bank the prize for the next CONTINUE.
  settle(s, week) {
    for (const d of s.season.duels.filter(x => x.week === week && x.winner === undefined)) {
      const r = s.season.results.find(x => x.week === week && x.home === d.a && x.away === d.b);
      if (!r) continue;
      d.winner = r.hg > r.ag ? d.a : r.ag > r.hg ? d.b : null;
      if (d.winner) s.season.duelPrize[d.winner] = d.winner === d.a ? d.b : d.a; // winner → loser
      s.season.log.push({ week, type: 'duel', mids: [d.a, d.b], text: d.winner ? `Duel won: ${teamName(s, d.winner)} beat ${teamName(s, d.winner === d.a ? d.b : d.a)} ${Math.max(r.hg, r.ag)}–${Math.min(r.hg, r.ag)} and spin the prize wheel.` : `Duel drawn: ${teamName(s, d.a)} ${r.hg}–${r.ag} ${teamName(s, d.b)}. No prize.` });
    }
  },
};

/* Duel prizes (Fredrik, 13 Dec): the winner spins a rarity wheel (Common, Uncommon, Rare, Icon) and gets a
   prize from that tier. Applied when the next block's mods are set up (CONTINUE). */
const DUEL_PRIZES = {
  buzz:     { tier: 'common', label: 'Duel buzz', fx: '+3 % team next block', apply: (s, m) => { s.season.mods[m.id].duel = 1.03; } },
  icebath:  { tier: 'common', label: 'Ice bath', fx: 'Injured and tired players fit now', apply: (s, m) => healAll(s, m) },
  extrasub: { tier: 'uncommon', label: 'Sharp bench', fx: 'Bench players +2 when they come in', apply: (s, m) => { if (s.season.bench[m.id]) s.season.bench[m.id].plus = (s.season.bench[m.id].plus || 0) + CONFIG.benchPlus; } },
  fired:    { tier: 'uncommon', label: 'Fired up', fx: '+5 % team next block', apply: (s, m) => { s.season.mods[m.id].duel = 1.05; } },
  bragging: { tier: 'rare', label: 'Bragging rights', fx: '+7 % team next block', apply: (s, m) => { s.season.mods[m.id].duel = 1.07; } },
  shelf:    { tier: 'rare', label: 'Trophy shelf', fx: 'A random relic', ok: (s, m) => Object.keys(RELICS).some(r => !m.relics.includes(r)),
              apply: (s, m) => addRelic(s, m, pickOne(s, Object.keys(RELICS).filter(r => !m.relics.includes(r)))) },
  sore:     { tier: 'rare', label: 'Sore loser', fx: 'Your rival −4 % next block', apply: (s, m, loser) => { const md = s.season.mods[loser]; if (md) md.duel = (md.duel || 1) * 0.96; } },
  legend:   { tier: 'icon', label: "Legend's visit", fx: 'An Icon plays one block in your weakest spot', ok: (s, m) => !!legendFor(s, m),
              apply: (s, m) => { const l = legendFor(s, m); if (l) s.season.mods[m.id].prospect = { slotIdx: l.slotIdx, pid: l.pid, rating: P(l.pid).rating, legend: true }; } },
  golden:   { tier: 'icon', label: 'Golden duel', fx: '+3 % team for the rest of the season', apply: (s, m) => { (s.season.golden || (s.season.golden = {}))[m.id] = true; s.season.mods[m.id].golden = 1.03; } },
};
const DUEL_TIER_LABEL = { common: 'Common', uncommon: 'Uncommon', rare: 'Rare', icon: 'Icon' };
function healAll(s, m) {
  for (const sl of m.slots) {
    const f = s.season.fitness[sl.playerId];
    if (f) { if (f.status === 'injured') s.season.lostWeeks[sl.playerId] -= f.weeks; delete s.season.fitness[sl.playerId]; delete s.season.reserves[sl.playerId]; }
  }
}
// Best free Icon who naturally fits the manager's weakest fitting slot, for one block.
function legendFor(s, m) {
  const busy = new Set(Object.values(s.season.mods).map(x => x.prospect && x.prospect.pid));
  const weak = m.slots.map((sl, idx) => ({ idx, type: sl.type, p: P(sl.playerId) })).sort((a, b) => a.p.rating - b.p.rating);
  for (const w of weak) {
    const ic = modePids(s, 'ICN').filter(id => !s.draft.drafted[id] && !busy.has(id) && P(id).positions[0] === SLOT_TYPES[w.type].accepts[0]).sort((a, b) => P(b).rating - P(a).rating)[0];
    if (ic) return { slotIdx: w.idx, pid: ic };
  }
  return null;
}
function drawDuelPrize(s, m) {
  const tier = weightedPick(s, Object.keys(CONFIG.duelTiers), t => CONFIG.duelTiers[t]);
  const keys = Object.keys(DUEL_PRIZES).filter(k => DUEL_PRIZES[k].tier === tier && (!DUEL_PRIZES[k].ok || DUEL_PRIZES[k].ok(s, m)));
  return { tier, key: keys.length ? pickOne(s, keys) : 'buzz' };
}

/* Penalty shootout (Fredrik, 14 Dec). Five kicks each, then sudden death. A human side aims its own kicks and
   picks the keeper's dive on the other side's kicks; bots and clubs choose with the seeded RNG. Shootouts with no
   human are played the same way in one go. Every taker gets Left / Centre / Right; takers rated
   CONFIG.pens.eliteRating+ (or Icons / Cult Heroes) also get the top corners and the chip. */
const PEN_AIMS = ['L', 'C', 'R'], PEN_ELITE = ['TL', 'chip', 'TR'], PEN_DIVES = ['L', 'C', 'R'];
const PEN_COL = { L: 'L', C: 'C', R: 'R', TL: 'L', TR: 'R', chip: 'C' };
// Keepers with a real-world name for stopping penalties: shootout heroics for club or country.
const SPOT_STOPPERS = new Set(['HRO-tim-krul', 'CHE-emiliano-martinez', 'POR-diogo-costa', 'EVE-jordan-pickford', 'BAR-dominik-livakovic',
  'CLB-yann-sommer', 'MCI-gianluigi-donnarumma', 'RMA-andriy-lunin', 'HRO-kasper-schmeichel', 'HRO-jerzy-dudek', 'ICN-iker-casillas', 'ARS-kepa-arrizabalaga']);
const Shootout = {
  isHuman: (s, id) => !isClub(id) && !managerById(s, id).isBot,
  lineup: (s, id) => (isClub(id) ? clubLineup(id.slice(2)) : Sim.lineup(s, managerById(s, id))).filter(x => x.pid),
  // Penalty rating: own rating, or what a stand-in plays at; keepers taking a kick count 15 lower.
  rating: x => Math.round(x.reserveFor ? x.eff : P(x.pid).rating) - (x.type === 'GK' ? 15 : 0),
  elite: (s, pid, r) => r >= CONFIG.pens.eliteRating || ['ICN', 'HRO'].includes(P(pid).club),
  create(s, a, b, ctx) {
    const side = id => { const lu = Shootout.lineup(s, id), gk = lu.find(x => x.type === 'GK') || lu[0];
      return { takers: [...lu.filter(x => x !== gk).sort((x, y) => Shootout.rating(y) - Shootout.rating(x)), gk].map(x => ({ pid: x.pid, r: Shootout.rating(x) })), gk: { pid: gk.pid, r: Shootout.rating({ ...gk, type: '' }) } }; };
    const first = rand(s) < 0.5 ? a : b;
    return { ...ctx, a, b, order: [first, first === a ? b : a], sides: { [a]: side(a), [b]: side(b) }, kicks: [], aim: null, winner: null };
  },
  // Who kicks next, who keeps, and which aims the taker has.
  next(s, sh) {
    const n = sh.kicks.length, by = sh.order[n % 2], vs = sh.order[1 - n % 2], T = sh.sides[by].takers, t = T[Math.floor(n / 2) % T.length];
    return { n, by, vs, taker: t, gk: sh.sides[vs].gk, aims: Shootout.elite(s, t.pid, t.r) ? [...PEN_AIMS, ...PEN_ELITE] : PEN_AIMS };
  },
  goals: (sh, id) => sh.kicks.filter(k => k.by === id && k.res === 'goal').length,
  // Chance the kick goes in for an aim and a dive.
  chance(s, taker, gk, aim, dive) {
    const C = CONFIG.pens, base = C.aim[aim], spec = SPOT_STOPPERS.has(gk.pid), clamp = (v, lo, hi) => Math.max(lo, Math.min(hi, v));
    const miss = clamp(base.miss * clamp(1 + (82 - taker.r) / 12, 0.5, 2.2) + (spec ? C.spec.pressure : 0), 0, 0.5);
    const col = PEN_COL[aim], high = aim === 'TL' || aim === 'TR';
    let save = dive === col ? base.save : aim === 'chip' ? 0 : col === 'C' ? C.legs : dive === 'C' && !high ? C.reach : 0;
    if (spec) save = dive === col ? save * C.spec.save + (high ? C.spec.reach : 0) : save + (save ? C.spec.reach / 2 : 0);
    save *= clamp(1 + (gk.r - 80) / 40, 0.75, 1.25) * clamp(1 - (taker.r - 80) / 80, 0.85, 1.1);
    return { miss, save: clamp(save, 0, 0.95), goal: (1 - miss) * (1 - clamp(save, 0, 0.95)) };
  },
  aiAim: (s, aims) => weightedPick(s, aims, a => ({ L: 3, C: 1.2, R: 3, TL: 1.2, TR: 1.2, chip: 0.3 })[a]),
  aiDive: s => weightedPick(s, PEN_DIVES, d => (d === 'C' ? 1.5 : 4)),
  kick(s, sh, aim, dive) {
    const k = Shootout.next(s, sh), c = Shootout.chance(s, k.taker, k.gk, aim, dive), u = rand(s);
    const res = u < c.miss ? 'miss' : u < c.miss + (1 - c.miss) * c.save ? 'save' : 'goal';
    sh.kicks.push({ by: k.by, pid: k.taker.pid, gk: k.gk.pid, aim, dive, res });
    sh.aim = null;
    const [x, y] = sh.order, tx = sh.kicks.filter(q => q.by === x).length, ty = sh.kicks.filter(q => q.by === y).length, gx = Shootout.goals(sh, x), gy = Shootout.goals(sh, y);
    const over = tx <= 5 && ty <= 5 ? gx + 5 - tx < gy || gy + 5 - ty < gx || (tx === 5 && ty === 5 && gx !== gy) : tx === ty && gx !== gy;
    if (over) sh.winner = gx > gy ? x : y;
  },
  // Whole shootout with no human in it.
  auto(s, sh) { while (!sh.winner) { const k = Shootout.next(s, sh); Shootout.kick(s, sh, Shootout.aiAim(s, k.aims), Shootout.aiDive(s)); } return sh; },
  score: (sh, id) => `${Shootout.goals(sh, id)}–${Shootout.goals(sh, id === sh.a ? sh.b : sh.a)}`,
  current: s => (s.season && s.season.shoots && s.season.shoots[0]) || null,
  // A human side's input for the coming kick: the taker's aim, or the keeper's dive. The other side is the RNG.
  aim(s, zone) {
    const sh = Shootout.current(s); if (!sh || sh.winner || sh.aim) return;
    const k = Shootout.next(s, sh); if (!Shootout.isHuman(s, k.by) || !k.aims.includes(zone)) return;
    if (Shootout.isHuman(s, k.vs)) sh.aim = zone; // both human: the aim stays hidden until the keeper has dived
    else Shootout.kick(s, sh, zone, Shootout.aiDive(s));
  },
  dive(s, zone) {
    const sh = Shootout.current(s); if (!sh || sh.winner || !PEN_DIVES.includes(zone)) return;
    const k = Shootout.next(s, sh); if (!Shootout.isHuman(s, k.vs)) return;
    if (Shootout.isHuman(s, k.by)) { if (sh.aim) Shootout.kick(s, sh, sh.aim, zone); }
    else Shootout.kick(s, sh, Shootout.aiAim(s, k.aims), zone);
  },
  // Done: the winner goes into the tie, and the cup round / CL round goes on once the last shootout is over.
  finish(s) {
    const sh = Shootout.current(s); if (!sh || !sh.winner) return;
    s.season.shoots.shift();
    const so = Shootout.line(s, sh), out = sh.kicks.filter(k => k.res !== 'goal').map(k => `${shortName(P(k.pid).name)} (${k.res === 'save' ? `saved by ${shortName(P(k.gk).name)}` : 'missed'})`);
    s.season.log.push({ week: s.season.week, type: 'cup', mids: [sh.a, sh.b].filter(id => !isClub(id)), text: `Shootout, ${teamName(s, sh.a)} v ${teamName(s, sh.b)}: ${teamName(s, sh.winner)} win ${Shootout.score(sh, sh.winner)}.${out.length ? ` Not scored: ${out.join(', ')}.` : ''}` });
    if (sh.ctx === 'cup') {
      const cn = s.dilemma.cupNight, t = cn.ties[sh.tie];
      t.winner = t.pens = sh.winner; t.so = so;
      if (!s.season.shoots.length) s.dilemma.cupNight = Cup.settle(s, cn);
    } else {
      const t = s.season.ko.rounds[sh.round].ties[sh.tie];
      t.winner = sh.winner; t.so = so;
      if (!s.season.shoots.length) CL.advance(s);
    }
  },
  // A short line for logs: "4–3 on penalties (Krul saved 2)".
  line(s, sh) {
    const saves = {}; sh.kicks.filter(k => k.res === 'save').forEach(k => (saves[k.gk] = (saves[k.gk] || 0) + 1));
    const hero = Object.entries(saves).sort((x, y) => y[1] - x[1])[0];
    return `${Shootout.score(sh, sh.winner)} on penalties${hero && hero[1] >= 2 ? ` (${shortName(P(hero[0]).name)} saved ${hero[1]})` : ''}`;
  },
};

/* Cup: 16-team knockout played in the pauses. Matches use the match engine strength but never touch the table.
   Before each round a manager is in, every human picks a plan (CONFIG.cupPlans); bots play Normal.
   Every cup win by a manager spins a prize that lasts the next block. */
const CUP_ROUNDS = ['Round of 16', 'Quarter-final', 'Semi-final', 'Final'];
const CUP_PRIZES = {
  // tier: same rarity ladder as the other wheels (Fredrik, 13 Dec); bad prizes show as Setback.
  boost: { good: true, tier: 'common', label: 'Cup buzz', fx: '+3 % team next block' },
  swap: { good: true, tier: 'uncommon', label: 'Sharp bench', fx: 'Bench players +2 when they come in' },
  heal: { good: true, tier: 'uncommon', label: 'Ice bath', fx: 'Injured and tired players fit now' },
  magic: { good: true, tier: 'rare', label: 'Cup magic', fx: '+6 % team next block' },
  shelf: { good: true, tier: 'rare', label: 'Trophy shelf', fx: 'A random relic' },
  legend: { good: true, tier: 'icon', label: "Legend's visit", fx: 'An Icon plays one block in your weakest spot' },
};
const Cup = {
  create(s) {
    const clubs = Object.keys(s.season.table).filter(isClub).sort((a, b) => clubStrength(b.slice(2)) - clubStrength(a.slice(2)) || a.localeCompare(b));
    const teams = [...s.managers.map(m => m.id), ...clubs].slice(0, 16);
    return { alive: shuffle(s, teams), rounds: [], winner: null };
  },
  roundIdx: s => CONFIG.cupAfter.indexOf(s.season.chunkIdx),
  strength(s, id, plans = {}) {
    const lu = isClub(id) ? clubLineup(id.slice(2)) : Sim.lineup(s, managerById(s, id));
    const p = Sim.power(lu, s.season.mods[id]);
    let f = (CONFIG.cupPlans[plans[id]] || CONFIG.cupPlans.norm).cup;
    if (isClub(id) && isTopClub(s, id.slice(2))) f *= topClubFactor(s.managers.filter(x => !x.isBot).length);
    p.atk *= f; p.ctl *= f; p.dfn *= f;
    return p;
  },
  // This round's ties (a = home), known before kick-off.
  pairs: s => { const al = s.season.cup.alive, out = []; for (let i = 0; i + 1 < al.length; i += 2) out.push([al[i], al[i + 1]]); return out; },
  // Chance that id goes through with a given plan (draw = penalties, 50/50). Opponent plays Normal.
  winChance(s, id, plan) {
    const pr = Cup.pairs(s).find(x => x.includes(id)); if (!pr) return 0;
    const home = pr[0] === id, opp = home ? pr[1] : pr[0];
    const me = Cup.strength(s, id, { [id]: plan }), them = Cup.strength(s, opp);
    const lm = Sim.expectedGoals(me, them, home), lo = Sim.expectedGoals(them, me, !home);
    const pmf = l => { const a = [Math.exp(-l)]; for (let k = 1; k <= 10; k++) a.push(a[k - 1] * l / k); return a; };
    const A = pmf(lm), B = pmf(lo); let w = 0, d = 0;
    for (let i = 0; i <= 10; i++) for (let j = 0; j <= 10; j++) { if (i > j) w += A[i] * B[j]; else if (i === j) d += A[i] * B[j]; }
    return Math.round((w + d / 2) * 100);
  },
  // Humans who play a tie this round and still owe a plan.
  needsPlan: s => { const r = Cup.roundIdx(s), cup = s.season.cup; if (!cup || r < 0 || cup.rounds.length !== r || cup.alive.length < 2) return [];
    const inTie = new Set(Cup.pairs(s).flat()); return s.managers.filter(m => !m.isBot && inTie.has(m.id)).map(m => m.id); },
  match(s, a, b, plans = {}) {
    const pa = Cup.strength(s, a, plans), pb = Cup.strength(s, b, plans);
    const hg = poisson(s, Sim.expectedGoals(pa, pb, true)), ag = poisson(s, Sim.expectedGoals(pb, pa, false));
    if (hg !== ag) return { a, b, hg, ag, pens: null, winner: hg > ag ? a : b };
    // Level: penalties. A human side plays them on the shootout screen, otherwise they are kicked here.
    const sh = Shootout.create(s, a, b, { ctx: 'cup' });
    if (Shootout.isHuman(s, a) || Shootout.isHuman(s, b)) return { a, b, hg, ag, pens: null, winner: null, sh };
    Shootout.auto(s, sh);
    return { a, b, hg, ag, pens: sh.winner, winner: sh.winner, so: Shootout.line(s, sh) };
  },
  // One prize spin for a manager who won a tie. Swap/heal fall back to a buzz when they would do nothing.
  prize(s, m, plan) {
    const odds = (CONFIG.cupPlans[plan] || {}).tiers || CONFIG.cupTiers;
    const tier = weightedPick(s, Object.keys(odds), t => odds[t]);
    let key = pickOne(s, Object.keys(CUP_PRIZES).filter(k => CUP_PRIZES[k].tier === tier));
    const hurt = m.slots.some(sl => Sim.fitness(s, sl.playerId).status !== 'fit');
    if ((key === 'swap' && !s.season.bench[m.id].pids.length) || (key === 'heal' && !hurt)) key = 'boost';
    const freeRelics = Object.keys(RELICS).filter(r => !m.relics.includes(r));
    if (key === 'shelf' && !freeRelics.length) key = 'magic';
    const mods = s.season.mods[m.id], leg = key === 'legend' && !mods.prospect && legendFor(s, m);
    if (key === 'legend' && !leg) key = 'magic';
    if (key === 'shelf') addRelic(s, m, pickOne(s, freeRelics));
    if (leg) mods.prospect = { slotIdx: leg.slotIdx, pid: leg.pid, rating: P(leg.pid).rating, legend: true };
    if (key === 'boost') mods.cup = (mods.cup || 1) * 1.03;
    if (key === 'magic') mods.cup = (mods.cup || 1) * 1.06;
    if (key === 'swap') s.season.bench[m.id].plus = (s.season.bench[m.id].plus || 0) + CONFIG.benchPlus;
    if (key === 'heal') for (const sl of m.slots) { const f = s.season.fitness[sl.playerId]; if (f) { if (f.status === 'injured') s.season.lostWeeks[sl.playerId] -= f.weeks; delete s.season.fitness[sl.playerId]; delete s.season.reserves[sl.playerId]; } }
    return key;
  },
  // No human left in the cup (Fredrik, 14 Dec): the round is played and logged, but no cup night screen.
  quietRound(s) {
    const cn = Cup.playRound(s), hum = new Set(s.managers.filter(m => !m.isBot).map(m => m.id));
    return cn && cn.ties.some(t => hum.has(t.a) || hum.has(t.b)) ? cn : null;
  },
  // Called from CONTINUE after the block's mods are reset, so prizes land on the coming block.
  playRound(s, plans = {}) {
    const cup = s.season.cup, r = Cup.roundIdx(s);
    if (!cup || r < 0 || cup.rounds.length !== r || cup.alive.length < 2) return null;
    const ties = [], prizes = {};
    // Plan costs land whatever the result: rest = fresher league block, all in = 2 tired starters.
    for (const [mid, pl] of Object.entries(plans)) {
      const c = CONFIG.cupPlans[pl] || {}, m = managerById(s, mid);
      if (c.league) s.season.mods[mid].cup = (s.season.mods[mid].cup || 1) * c.league;
      if (c.tired) tireRandom(s, m, c.tired);
      if (pl !== 'norm') s.season.log.push({ week: s.season.week, type: 'cup', mids: [mid], text: `${CUP_ROUNDS[r]}: ${teamName(s, mid)} ${pl === 'all' ? 'go all in (2 starters tired next block)' : 'rest the stars (+2 % in the league next block)'}.` });
    }
    for (const [a, b] of Cup.pairs(s)) ties.push(Cup.match(s, a, b, plans));
    // Human shootouts are played first; Cup.settle runs when the last one is done (Shootout.finish).
    ties.forEach((t, i) => { if (t.sh) { (s.season.shoots ||= []).push({ ...t.sh, tie: i, week: s.season.week }); delete t.sh; } });
    const cn = { round: r, ties, prizes, plans };
    return (s.season.shoots || []).length ? { ...cn, wait: true } : Cup.settle(s, cn);
  },
  settle(s, cn) {
    const cup = s.season.cup, r = cn.round, { ties, prizes, plans } = cn;
    cup.alive = ties.map(t => t.winner);
    cup.rounds.push(ties);
    const week = s.season.week;
    for (const t of ties) {
      const loser = t.winner === t.a ? t.b : t.a, score = `${t.hg}–${t.ag}${t.pens ? `, ${t.so}` : ''}`;
      if (!isClub(t.winner)) { const k = Cup.prize(s, managerById(s, t.winner), plans[t.winner]); prizes[t.winner] = k;
        s.season.log.push({ week, type: 'cup', mids: [t.winner], text: `${CUP_ROUNDS[r]}: ${teamName(s, t.winner)} beat ${teamName(s, loser)} ${score}. Prize: ${CUP_PRIZES[k].label} (${CUP_PRIZES[k].fx}).` }); }
      else if (!isClub(loser)) s.season.log.push({ week, type: 'cup', mids: [loser], text: `${CUP_ROUNDS[r]}: ${teamName(s, loser)} knocked out by ${teamName(s, t.winner)} ${score}.` });
    }
    if (cup.alive.length === 1) {
      cup.winner = cup.alive[0];
      if (!isClub(cup.winner)) { const md = s.season.mods[cup.winner]; md.cup = (md.cup || 1) * CONFIG.cupWinnerBoost; }
      s.season.log.push({ week, type: 'cup', mids: isClub(cup.winner) ? [] : [cup.winner], text: `${teamName(s, cup.winner)} win the cup!${isClub(cup.winner) ? '' : ` +${Math.round((CONFIG.cupWinnerBoost - 1) * 100)} % for the last block.`}` });
    }
    return { round: r, ties, prizes, plans: cn.plans };
  },
};

/* Champions League (Fredrik, 13 Dec: the real format). League phase: 36 teams in 4 pots of 9 by strength,
   2 opponents from every pot (1 home, 1 away). Knockouts seeded by league position: 9–24 play-off, 1–8 meet
   the play-off winners in the Round of 16, then a fixed bracket. Two legs, the better seed at home in the 2nd;
   level on aggregate = penalties. The final is one match. */
const CL = {
  KO: ['Play-off', 'Round of 16', 'Quarter-finals', 'Semi-finals', 'Final'],
  // Paper strength for the pots, taken before the season exists (drafted XI as picked, everyone fit).
  power(s, id) {
    const xi = id => managerById(s, id).slots.map(sl => { const p = P(sl.playerId); return { type: sl.type, line: SLOT_TYPES[sl.type].line, pid: p.id, name: p.name, eff: p.rating * posFactor(p, sl.type) }; });
    const p = Sim.power(isClub(id) ? clubLineup(id.slice(2)) : xi(id)); return (p.atk + p.ctl + p.dfn) / 3;
  },
  draw(s, teams) {
    const ranked = teams.slice().sort((a, b) => CL.power(s, b) - CL.power(s, a) || a.localeCompare(b));
    for (let t = 0; t < 200; t++) { const r = CL.tryDraw(s, ranked); if (r) return r; }
    throw new Error('CL draw failed');
  },
  tryDraw(s, ranked) {
    const pots = [0, 1, 2, 3].map(i => shuffle(s, ranked.slice(i * 9, i * 9 + 9))), games = [];
    for (let i = 0; i < 4; i++) for (let j = i; j < 4; j++) {
      const A = pots[i], B = pots[j];
      if (i === j) for (let k = 0; k < 9; k++) games.push([A[k], A[(k + 1) % 9]]); // a ring: one home, one away inside the pot
      else { const o = randInt(s, 1, 8); for (let k = 0; k < 9; k++) games.push([A[k], B[k]], [B[(k + o) % 9], A[k]]); }
    }
    // 8 matchdays = 8 rounds where everyone plays once. Ejection chain: give a game a day that is free for one
    // team; if the other team already plays that day, that game is bumped and placed next.
    const at = {}, day = new Map(), queue = shuffle(s, games);
    ranked.forEach(id => (at[id] = {}));
    for (let step = 0; queue.length && step < 20000; step++) {
      const g = queue.pop(), [u, v] = rand(s) < 0.5 ? g : [g[1], g[0]];
      const freeU = [0, 1, 2, 3, 4, 5, 6, 7].filter(d => !at[u][d]), both = freeU.filter(d => !at[v][d]);
      const d = pickOne(s, both.length ? both : freeU), clash = at[v][d];
      if (clash) { delete at[clash[0]][d]; delete at[clash[1]][d]; day.delete(clash); queue.push(clash); }
      at[u][d] = g; at[v][d] = g; day.set(g, d);
    }
    if (queue.length) return null;
    return { pots: Object.fromEntries(pots.flatMap((p, i) => p.map(id => [id, i]))), schedule: [0, 1, 2, 3, 4, 5, 6, 7].map(d => games.filter(g => day.get(g) === d)) };
  },
  // When a block ends: settle the knockout round just played, then put the next round in the schedule.
  afterBlock(s) {
    const se = s.season, ko = se.ko, r = se.chunkIdx - 2; // knockout round just played (−1 = league phase done)
    if (r < -1) return; // first half of the league phase
    if (r >= 0) {
      const round = ko.rounds[r];
      round.ties.forEach((t, i) => {
        const gl = id => se.results.filter(x => round.weeks.includes(x.week) && [x.home, x.away].includes(t.a) && [x.home, x.away].includes(t.b)).reduce((n, x) => n + (x.home === id ? x.hg : x.ag), 0);
        t.agg = [gl(t.a), gl(t.b)];
        t.pens = t.agg[0] === t.agg[1];
        if (!t.pens) { t.winner = t.agg[0] > t.agg[1] ? t.a : t.b; return; }
        // Level on aggregate: penalties. With a human in the tie they wait for the shootout screen (Shootout.finish).
        const sh = Shootout.create(s, t.a, t.b, { ctx: 'cl', round: r, tie: i, week: round.weeks[round.weeks.length - 1] });
        if (Shootout.isHuman(s, t.a) || Shootout.isHuman(s, t.b)) { t.winner = null; (se.shoots ||= []).push(sh); }
        else { Shootout.auto(s, sh); t.winner = sh.winner; t.so = Shootout.line(s, sh); }
      });
      if ((se.shoots || []).length) return;
    }
    CL.advance(s);
  },
  // Log the round just settled and put the next round in the schedule (after any human shootouts).
  advance(s) {
    const se = s.season, ko = se.ko, r = se.chunkIdx - 2;
    const week = se.week - 1, log = (mids, text) => s.season.log.push({ week, type: 'cup', mids, text });
    if (r >= 0) {
      const round = ko.rounds[r];
      for (const t of round.ties) {
        const loser = t.winner === t.a ? t.b : t.a, sc = `${Math.max(...t.agg)}–${Math.min(...t.agg)}${round.weeks.length > 1 ? ' on aggregate' : ''}${t.pens ? `, ${t.so}` : ''}`;
        if (!isClub(loser)) ko.out[loser] = round.name;
        if (!isClub(t.winner) || !isClub(loser)) log([t.winner, loser].filter(id => !isClub(id)), `${round.name}: ${teamName(s, t.winner)} beat ${teamName(s, loser)} ${sc}.`);
      }
      if (r === CL.KO.length - 1) { ko.winner = round.ties[0].winner; log(isClub(ko.winner) ? [] : [ko.winner], `${teamName(s, ko.winner)} win the Champions League!`); return; }
    }
    const next = r + 1, T = Sim.sortedTable(s).map(t => t.id), prev = ko.rounds[r];
    let ties;
    if (next === 0) {
      ko.seeds = Object.fromEntries(T.map((id, i) => [id, i + 1]));
      T.forEach((id, i) => { if (isClub(id)) return; const msg = i < 8 ? 'go straight to the Round of 16' : i < 24 ? 'go into the play-off' : 'are out'; if (i >= 24) ko.out[id] = 'League phase'; log([id], `League phase: ${teamName(s, id)} finish ${ordinal(i + 1)} and ${msg}.`); });
      ties = Array.from({ length: 8 }, (_, i) => ({ a: T[8 + i], b: T[23 - i] }));
    } else if (next === 1) ties = [0, 7, 3, 4, 1, 6, 2, 5].map(i => ({ a: T[i], b: prev.ties[7 - i].winner })); // bracket order
    else ties = Array.from({ length: prev.ties.length / 2 }, (_, i) => { const x = prev.ties[2 * i].winner, y = prev.ties[2 * i + 1].winner; return ko.seeds[x] < ko.seeds[y] ? { a: x, b: y } : { a: y, b: x }; });
    const [w0] = Sim.chunkBounds(s)[se.chunkIdx + 1], final = next === CL.KO.length - 1;
    if (final) se.schedule[w0] = ties.map(t => [t.a, t.b]);
    else { se.schedule[w0] = ties.map(t => [t.b, t.a]); se.schedule[w0 + 1] = ties.map(t => [t.a, t.b]); }
    ko.rounds.push({ name: CL.KO[next], ties, weeks: final ? [w0] : [w0, w0 + 1] });
  },
  allOut: s => !!s.season.ko && s.managers.filter(m => !m.isBot).every(m => s.season.ko.out[m.id]),
  // How far a team got: 'Winners', the round it went out in, or the round it is still in.
  stage(s, id) { const ko = s.season.ko, d = CL.depth(s, id); if (d === 10) return 'Winners'; if (ko.out[id]) return `Out in the ${ko.out[id] === 'League phase' ? 'league phase' : ko.out[id]}`; return d ? (d === 5 && ko.winner ? 'Runners-up' : CL.KO[d - 1]) : 'League phase'; },
  // Short form for tight spots (final screen): how far the team got.
  short(s, id) { const d = CL.depth(s, id); return d === 10 ? 'Won' : ['Out', 'PO', 'R16', 'QF', 'SF', s.season.ko.winner ? '2nd' : 'Final'][d]; },
  // Sort key for 'how far': winners first, then the last round reached, then league position.
  depth(s, id) { const ko = s.season.ko; if (ko.winner === id) return 10; let d = 0; ko.rounds.forEach((r, i) => { if (r.ties.some(t => t.a === id || t.b === id)) d = i + 1; }); return ko.seeds[id] <= 8 ? Math.max(d, 2) : d; }, // top 8 skip the play-off
};

/* Winter window: offers are built from seeded RNG; free = undrafted, not on a bench, not covering an injury, not offered to this manager already. */
const Winter = {
  offers(s, m) {
    const busy = new Set([...Bench.allPids(s), ...Object.values(s.season.reserves).filter(Boolean)]);
    const slots = shuffle(s, m.slots.map((sl, i) => i)).slice(0, CONFIG.winterSlots).sort((a, b) => a - b);
    const offers = [];
    for (const idx of slots) {
      const sl = m.slots[idx];
      const cur = P(sl.playerId).rating;
      // Targets close to the current player (nearest N by rating), so a signing is a real trade-off, not a free upgrade.
      const pool = allLeaguePlayerIds(s).filter(id => !s.draft.drafted[id] && !busy.has(id) && !offers.some(o => o.in === id) && fitsSlot(P(id), sl.type))
        .sort((a, b) => Math.abs(P(a).rating - cur - 1) - Math.abs(P(b).rating - cur - 1) || a.localeCompare(b)).slice(0, CONFIG.winterPool);
      // Team bonus (Fredrik, 13 Dec): if a close target plays for a club you already have 2+ of, offer him.
      const rest = m.slots.filter((x, i) => i !== idx).map(x => P(x.playerId).club), mate = pool.filter(id => rest.filter(c => c === P(id).club).length >= 2);
      if (pool.length) offers.push({ slotIdx: idx, type: sl.type, out: sl.playerId, in: pickOne(s, mate.length ? mate : pool) });
    }
    return offers;
  },
  // Re-checks every pick against the current state, so a stale or duplicate pick is skipped instead of breaking the squad.
  execute(s, m, offers, picks) {
    const done = [];
    for (const i of [...new Set(picks)].filter(i => offers[i])) {
      const o = offers[i], sl = m.slots[o.slotIdx];
      if (!sl || sl.playerId !== o.out || s.draft.drafted[o.in] || Bench.allPids(s).includes(o.in)) continue;
      const f = s.season.fitness[o.out];
      if (f && f.status === 'injured') s.season.lostWeeks[o.out] -= f.weeks; // only count rounds he actually missed for you
      delete s.draft.drafted[o.out];           // back to the pool
      delete s.season.fitness[o.out]; delete s.season.reserves[o.out];
      delete s.season.fitness[o.in];
      s.draft.drafted[o.in] = m.id;
      sl.playerId = o.in; sl.oop = false;
      const band = s.season.bands && s.season.bands[m.id];
      if (band) ['captain', 'star'].forEach(k => { if (band[k] === o.out) band[k] = o.in; }); // the armband passes to the signing
      const t = { mid: m.id, week: s.season.week, out: o.out, in: o.in, slotIdx: o.slotIdx };
      (s.season.transfers || (s.season.transfers = [])).push(t);
      done.push(t);
    }
    return done;
  },
  // Bots sign a target only if he is better than the player in the slot right now (injured counts as 0).
  botPicks(s, m, offers) {
    return offers.map((o, i) => {
      const cur = P(o.out), f = Sim.fitness(s, o.out);
      const now = f.status === 'injured' ? 0 : cur.rating * posFactor(cur, o.type);
      return P(o.in).rating > now ? i : -1;
    }).filter(i => i >= 0);
  },
};

// Seconds on the clock for an event card: more reading time for solo and small groups.
function eventSeconds(s, quick) {
  const [one, eight] = quick ? CONFIG.quickEventSeconds : CONFIG.dilemmaSeconds;
  const n = Math.min(8, Math.max(1, s.managers.filter(m => !m.isBot).length));
  return Math.round(one + (eight - one) * (n - 1) / 7);
}
// One-line mechanical effect per option, shown in bold on the card so the trade-off reads at a glance.
const EVENT_FX = {
  'congested.rest': 'Player at 75 %, no injury risk', 'congested.push': 'Full strength. 35 %: injured 3–6 rounds',
  'mentality.attack': '+3.5 % attack, −3.5 % defence', 'mentality.balanced': 'No change', 'mentality.bus': '+3.5 % defence, −3.5 % attack',
  'prospect.gamble': 'The kid plays at −4 to +12 rating', 'prospect.keep': 'No change',
  'camp.hard': '+2 % team. 20 % per player: tired', 'camp.off': 'No change',
  'contract.armband': 'Star +8 %, another player −8 %', 'contract.ignore': '50 %: star −12 %. 50 %: nothing',
  'lab.skip': 'No change', 'lab.try': '60 %: +3 % team. 40 %: nothing', 'lab.allin': '40 %: +7 % team. 60 %: −4 % team and 1 tired',
  'scout.file': 'No change', 'scout.counter': '+4 % defence, −2 % attack', 'scout.dice': '+5 % attack, +5 % defence, +3 % team or −3 % team',
  'sponsor.decline': 'No change', 'sponsor.film': 'Star +6 %, 1 other tired', 'sponsor.mascot': '50 %: +2 % team. 50 %: −2 % team',
  'physio.heal': 'Injured and tired players fit now', 'physio.prevent': 'No new injuries next block',
  'fanfund.flight': '+2 % team', 'fanfund.scout': '+1 bench swap', 'mystery.sell': '+2 % team',
  'flu.shield': 'Star is spared, 2 others tired', 'flu.isolate': 'Nobody ill, −2 % team',
  'boots.wear': '−3 % attack', 'boots.borrow': '50 %: nothing. 50 %: −5 % attack',
  'haircut.praise': 'Keeper +6 % or −6 %', 'haircut.barber': 'Keeper −2 %, no risk',
  'masterclass.drills': '+5 % team next block', 'masterclass.recovery': 'Everyone fit now. No new injuries next block',
  'genius.total': '+4 % attack, +4 % defence', 'genius.jugular': '+8 % attack',
  'mindgames.fire': '+6 % chances vs managers, −2 % defence', 'mindgames.calm': 'No change',
  'party.allow': '+2 % team. 15 %: 1 player tired', 'party.cancel': 'No change',
  'penalties.striker': '50 %: +6 % attack. 50 %: −3 % attack', 'penalties.keep': 'No change',
  'storm.long': '60 %: +4 % team. 40 %: −3 % team', 'storm.pass': 'No change',
};
// Draw a kind by weight (not the same kind as last time when possible), then an unused event of that kind.
// Falls back to any unused event, and only repeats an event once the whole pool is used up.
function buildDilemmaFor(s, m) {
  const build = id => {
    const d = DILEMMAS[id].build(s, m), kind = DILEMMAS[id].kind;
    return d && { id, kind, managerId: m.id, seconds: eventSeconds(s, !!EVENT_KINDS[kind].quick), ...d, options: d.options.map(o => ({ ...o, fx: o.fx || EVENT_FX[`${id}.${o.key}`] || '' })) };
  };
  // Relic picks replace the random card at fixed pauses (after block 2 and 4).
  if (modeOf(s).relicPauses.includes(s.season.chunkIdx)) { const d = build('relic'); if (d) return d; }
  if (s.season.chunkIdx === modeOf(s).winterAfter) { const d = build('winter'); if (d) return d; } // replaces the "?" card this pause
  // Rarity wheel: draw a tier, then a kind inside it (not the same kind as last time when possible), then an unused event.
  // Icon falls back to Rare, anything else empty falls back to Common. Events repeat only once every common/uncommon card is used.
  const pool = Object.keys(DILEMMAS).filter(k => !DILEMMAS[k].special);
  const unused = pool.filter(k => !m.usedDilemmas.includes(k));
  const lastKind = m.usedDilemmas.map(id => DILEMMAS[id].kind).filter(k => tierOfKind(k)).pop() || null;
  const tryIds = ids => { for (const id of ids) { const d = build(id); if (d) return d; } return null; };
  const tier = weightedPick(s, Object.keys(TIERS), t => TIERS[t].weight);
  for (const t of [...new Set([tier, ...(tier === 'icon' ? ['rare'] : []), 'common', 'uncommon'])]) {
    const ids = unused.filter(id => tierOfKind(DILEMMAS[id].kind) === t);
    if (!ids.length) continue;
    let kinds = [...new Set(ids.map(id => DILEMMAS[id].kind))];
    if (kinds.length > 1) kinds = kinds.filter(k => k !== lastKind);
    const kind = weightedPick(s, kinds, k => EVENT_KINDS[k].weight || 1);
    const d = tryIds([...shuffle(s, ids.filter(id => DILEMMAS[id].kind === kind)), ...shuffle(s, ids.filter(id => DILEMMAS[id].kind !== kind))]);
    if (d) return { ...d, tier: t };
  }
  const d = tryIds(shuffle(s, pool.filter(id => ['common', 'uncommon'].includes(tierOfKind(DILEMMAS[id].kind)))));
  return d && { ...d, tier: tierOfKind(d.kind) };
}
function applyDilemma(s, d, key, picks) {
  const m = managerById(s, d.managerId);
  if (d.id !== 'duel') m.usedDilemmas.push(d.id);
  const cur = s.season.mods[m.id] || {}, before = { ...cur, playerMult: { ...(cur.playerMult || {}) } };
  const text = DILEMMAS[d.id].apply(s, m, key, d.ctx, picks);
  s.dilemma.fx = { token: ((s.dilemma.fx || {}).token || 0) + 1, mid: m.id, items: dilemmaFx(before, s.season.mods[m.id] || {}, d.options.find(o => o.key === key)) };
  const tag = { rare: 'Rare card: ', icon: 'Icon card: ' }[d.tier] || '';
  s.season.log.push({ week: s.season.week, type: d.id === 'duel' ? 'duel' : 'dilemma', mids: [m.id], text: tag + text });
}

// What a choice actually did, for the floating text (Fredrik, 14 Dec): the real change in the team's modifiers,
// so a gamble shows the outcome that happened. Green = better, red = worse; no number → the option's own effect line.
const FX_LABEL = { att: 'attack', def: 'defence', all: 'team', duel: 'team', golden: 'team', cup: 'cup', home: 'at home', away: 'away' };
function dilemmaFx(before, after, opt) {
  const items = Object.keys(FX_LABEL).filter(k => typeof after[k] === 'number' && Math.abs(after[k] - (before[k] ?? 1)) > 1e-6).map(k => {
    const pct = Math.round((after[k] / (before[k] ?? 1) - 1) * 1000) / 10;
    return { t: `${pct > 0 ? '+' : '−'}${Math.abs(pct)} % ${FX_LABEL[k]}`, up: pct > 0 };
  });
  for (const [pid, v] of Object.entries(after.playerMult || {})) {
    const was = before.playerMult[pid] ?? 1, pct = Math.round((v / was - 1) * 1000) / 10;
    if (pct) items.push({ t: `${shortName(P(pid).name)} ${pct > 0 ? '+' : '−'}${Math.abs(pct)} %`, up: pct > 0 });
  }
  if (!items.length && opt && opt.fx && opt.fx !== 'No change') { const up = /\+\d/.test(opt.fx), down = /[−-]\d/.test(opt.fx); items.push({ t: opt.fx, up: up === down ? null : up }); }
  return items;
}

/* ---------------- 5. Store ---------------- */
function createInitialState() {
  return {
    phase: 'lobby', // lobby → formations → draft → draftDone → season ⇄ dilemmas → final
    rngState: (Date.now() ^ Math.floor(Math.random() * 1e9)) | 0,
    settings: { leagueId: 'PL', botStyle: 'smart' },
    managers: [],
    draft: { baseOrder: [], pickNo: 0, stage: 'idle', clubId: null, spinToken: 0, spinMs: 0, timerEndsAt: null, drafted: {}, picks: [], heroes: [] },
    season: null,
    dilemma: { queue: [], next: null, current: null, timerEndsAt: null },
  };
}

/* Armbands: defaults pick the best defender/midfielder/keeper as captain and the best attacker as star. Bots keep these. */
const Bands = {
  defaults(m) {
    const xi = m.slots.map(sl => P(sl.playerId)).sort((a, b) => b.rating - a.rating);
    const star = xi.find(p => primaryGroup(p) === 'ATTK') || xi[0];
    const captain = xi.find(p => p !== star && primaryGroup(p) !== 'ATTK') || xi.find(p => p !== star);
    return { captain: captain ? captain.id : null, star: star ? star.id : null };
  },
};

function newSeasonState(s) {
  const byStrength = leagueClubIds(s).slice().sort((a, b) => clubStrength(a) - clubStrength(b));
  const replaced = byStrength.slice(0, s.managers.length);
  const teams = [...s.managers.map(m => m.id), ...byStrength.slice(s.managers.length, modeOf(s).size).map(cid => 'c:' + cid)];
  const table = {};
  teams.forEach(id => (table[id] = { mp: 0, w: 0, d: 0, l: 0, gf: 0, ga: 0, pts: 0, form: [] }));
  const cl = s.settings.leagueId === 'CL' && CL.draw(s, teams);
  return {
    replaced,
    schedule: cl ? cl.schedule : Sim.buildSchedule(s, shuffle(s, teams)),
    ko: cl ? { pots: cl.pots, rounds: [], out: {}, seeds: {}, winner: null } : null,
    week: 0, chunkIdx: 0, stage: 'ready', table, results: [], log: [],
    pstats: {}, fitness: {}, lostWeeks: {}, reserves: {}, pending: [], mods: {}, relicHits: {}, bench: {}, bands: {}, duels: [], duelPrize: {}, cup: null, shoots: [],
  };
}

// Build the next human's card in advance (s.dilemma.next) so the UI knows whether it needs a hand-over screen.
// Online rooms (Fredrik, 14 Dec): all humans get their "?" card at once. Cards are built one after another and
// every free player a card offers is held while the next card is built, so two friends are never offered the same player.
function buildParallel(s) {
  const cards = {}, held = [];
  const hold = v => { if (v && typeof v === 'object') Object.values(v).forEach(hold); else if ((typeof v === 'string' || typeof v === 'number') && P(v) && !s.draft.drafted[v]) { s.draft.drafted[v] = 'held'; held.push(v); } };
  for (const mid of s.dilemma.queue) { const d = buildDilemmaFor(s, managerById(s, mid)); if (d) { cards[mid] = d; if (!RPS_CARDS.includes(d.id)) hold(d); } }
  held.forEach(v => delete s.draft.drafted[v]);
  s.dilemma.cards = cards; s.dilemma.pulled = {}; s.dilemma.chosen = {}; s.dilemma.rps = null; s.dilemma.next = null;
}
// Icons, winter targets and loans may be offered to two friends at once (Fredrik, 14 Dec). Choices are locked in
// and applied together once everyone has picked; two picks of the same player go to rock paper scissors and the
// loser gets what is left on their own card.
const RPS_CARDS = ['icon', 'winter', 'loan'];
const RPS_BEATS = { rock: 'scissors', paper: 'rock', scissors: 'paper' };
function wantedPids(d, ch) {
  if (d.id === 'icon') return ch.key !== 'keep' && d.ctx.offers[+ch.key] ? [d.ctx.offers[+ch.key].in] : [];
  if (d.id === 'winter') return (ch.picks || []).map(i => d.ctx.offers[i]).filter(Boolean).map(o => o.in);
  if (d.id === 'loan') return ch.key === 'loan' ? [d.ctx.pid] : [];
  return [];
}
function settleParallel(s) {
  const dl = s.dilemma, mids = dl.queue.filter(id => dl.cards[id]);
  if (dl.rps || mids.some(id => !dl.chosen[id])) return;
  const want = {};
  for (const mid of mids) for (const pid of wantedPids(dl.cards[mid], dl.chosen[mid])) (want[pid] = want[pid] || []).push(mid);
  const clash = Object.keys(want).find(pid => want[pid].length > 1);
  if (clash) { dl.rps = { pid: clash, a: want[clash][0], b: want[clash][1], moves: {}, round: 1, tie: null, result: null }; return; }
  for (const mid of mids) { const ch = dl.chosen[mid], d = dl.cards[mid]; applyDilemma(s, d, d.options.some(o => o.key === ch.key) ? ch.key : d.safe, (ch.picks || []).map(Number)); delete dl.cards[mid]; }
  nextDilemmaOrChunk(s);
}
// The loser of a clash takes what is left: the other Icon on their card, the rest of their winter picks, or the favour.
function rpsLoser(s, mid, pid) {
  const d = s.dilemma.cards[mid], ch = s.dilemma.chosen[mid];
  if (d.id === 'icon') { const k = d.ctx.offers.findIndex(o => o.in !== pid && !s.draft.drafted[o.in]); ch.key = k >= 0 ? String(k) : 'keep'; }
  else if (d.id === 'winter') ch.picks = (ch.picks || []).filter(i => d.ctx.offers[i] && d.ctx.offers[i].in !== pid);
  else if (d.id === 'loan') ch.key = 'favour';
}
function nextDilemmaOrChunk(s) {
  // Cards are built only once duel and cup prizes are resolved, so an offer never holds what a prize just gave.
  const night = s.dilemma.cupNight || s.dilemma.duelNight;
  if (s.settings.online && !night && !s.dilemma.cards && !s.dilemma.parDone && s.dilemma.queue.length) buildParallel(s);
  if (s.dilemma.cards) {
    if (Object.keys(s.dilemma.cards).length) return;
    s.dilemma.cards = null; s.dilemma.parDone = true; s.dilemma.queue = [];
    if (s.dilemma.cupNight || s.dilemma.duelNight) return;
  }
  while (!night && s.dilemma.queue.length && !s.dilemma.next) {
    s.dilemma.next = buildDilemmaFor(s, managerById(s, s.dilemma.queue[0]));
    if (!s.dilemma.next) s.dilemma.queue.shift();
  }
  if (s.dilemma.queue.length || s.dilemma.cupNight || s.dilemma.duelNight) return; // duel prizes and cup night are shown first
  // Duel cards come after everyone's "?" card; bot-only pairs are settled inside Duel.card.
  while (s.dilemma.duelQ && s.dilemma.duelQ.length) {
    const card = Duel.card(s, s.dilemma.duelQ.shift());
    if (card) { s.dilemma.queue.push(card.managerId); s.dilemma.next = card; return; }
  }
  s.season.chunkIdx++;
  s.season.stage = 'ready';
  s.phase = 'season';
}

const ACTIONS = {
  CREATE_GAME(s, { humans, leagueId, bots: botCount, botStyle, timers, online }) {
    const names = humans.map(n => n.trim()).filter(Boolean).slice(0, CONFIG.maxManagers);
    const bots = shuffle(s, BOT_NAMES).slice(0, Math.max(0, Math.min(botCount || 0, CONFIG.maxManagers - names.length)));
    s.settings.botStyle = botStyle === 'random' ? 'random' : 'smart';
    s.settings.online = !!online; // online room: every human rolls and picks their card at the same time (Fredrik, 14 Dec)
    s.settings.timers = !!timers; // time limit on picks and cards: off by default (Fredrik, 13 Dec: local play needs time to read)
    const all = [...names.map(n => ({ name: n, isBot: false })), ...bots.map(n => ({ name: n, isBot: true }))];
    s.settings.leagueId = leagueId;
    s.managers = all.map((x, i) => {
      const formation = pickOne(s, Object.keys(FORMATIONS));
      return { id: 'm' + i, name: x.name, isBot: x.isBot, teamName: x.isBot ? x.name : `${x.name} FC`, color: MANAGER_COLORS[i], formation, slots: buildSlots(formation), usedDilemmas: [], relics: [], formationSpin: 0, formationRerolls: 1, clubRerolls: 1 };
    });
    s.draft = { baseOrder: shuffle(s, s.managers.map(m => m.id)), pickNo: 0, stage: 'idle', clubId: null, spinToken: 0, spinMs: 0, timerEndsAt: null, drafted: {}, picks: [] };
    s.draft.heroes = drawHeroes(s);
    s.season = null;
    s.phase = 'formations';
  },
  REROLL_FORMATION(s, { managerId }) {
    const m = managerById(s, managerId);
    if (s.phase !== 'formations' || !m || m.isBot || m.formationRerolls < 1) return;
    m.formationRerolls--;
    m.formation = pickOne(s, Object.keys(FORMATIONS).filter(f => f !== m.formation));
    m.slots = buildSlots(m.formation);
    m.formationSpin++;
  },
  START_DRAFT(s) { if (s.phase !== 'formations') return; s.phase = 'draft'; s.draft.stage = 'awaitSpin'; }, // formations are locked from here
  // posGroup: the spinner's active position filter. If the reel lands on a club without
  // available players in that group, REEL_LANDED spins again to one that has them.
  SPIN_REEL(s, { posGroup = null } = {}) {
    if (s.phase !== 'draft' || s.draft.stage !== 'awaitSpin') return;
    if (posGroup && !Draft.clubsWith(s, posGroup).length) {
      s.draft.notice = `There are no ${POS_GROUPS[posGroup].plural} left in the whole league. Pick ALL or another position and spin again.`;
      return;
    }
    s.draft.posGroup = posGroup;
    s.draft.notice = null;
    const m = Draft.current(s), clubs = Draft.spinClubs(s, m, posGroup);
    if (posGroup && !clubs.every(c => Draft.available(s, c, posGroup).length)) s.draft.posGroup = null; // filter dropped: nobody in it fits
    s.draft.clubId = pickOne(s, clubs);
    // Rare Cult Heroes landing (only while they still have a free player in the active filter who fits).
    const heroOk = Draft.available(s, 'HRO', posGroup).some(id => fitsAnyOpen(m, P(id))) || (Draft.available(s, 'HRO', posGroup).length && !Draft.fittingAvailable(s, m, s.draft.clubId).length);
    if (rand(s) < CONFIG.heroChance && heroOk) s.draft.clubId = 'HRO';
    s.draft.spinToken++;
    s.draft.spinMs = Draft.current(s).isBot ? CONFIG.botReelMs : CONFIG.reelMs;
    s.draft.stage = 'spinning';
  },
  REROLL_CLUB(s, { posGroup = null } = {}) {
    const m = Draft.current(s);
    if (s.phase !== 'draft' || s.draft.stage !== 'picking' || m.isBot || m.clubRerolls < 1) return;
    const g = posGroup && Draft.clubsWith(s, posGroup, s.draft.clubId).length ? posGroup : null;
    const clubs = Draft.spinClubs(s, m, g, s.draft.clubId);
    if (!clubs.length) return;
    m.clubRerolls--;
    s.draft.posGroup = g;
    s.draft.notice = null;
    s.draft.clubId = pickOne(s, clubs);
    s.draft.spinToken++;
    s.draft.spinMs = CONFIG.reelMs;
    s.draft.timerEndsAt = null;
    s.draft.stage = 'spinning';
  },
  REEL_LANDED(s, { now }) {
    if (s.draft.stage !== 'spinning') return;
    const g = s.draft.posGroup;
    if (g && !Draft.available(s, s.draft.clubId, g).length) {
      const valid = Draft.spinClubs(s, Draft.current(s), g, s.draft.clubId).filter(c => Draft.available(s, c, g).length);
      if (valid.length) {
        s.draft.notice = `${DB.clubs[s.draft.clubId].name} have no ${POS_GROUPS[g].plural} left. Spinning again …`;
        s.draft.clubId = pickOne(s, valid);
        s.draft.spinToken++;
        return;
      }
    }
    s.draft.stage = 'picking';
    s.draft.timerEndsAt = s.settings.timers ? now + CONFIG.pickSeconds * 1000 : null;
  },
  DRAFT_PLAYER(s, { playerId }) {
    const m = Draft.current(s);
    if (s.draft.stage !== 'picking' || !Draft.canPick(s, m, playerId)) return;
    Draft.assign(s, m, playerId, false);
  },
  AUTO_PICK(s) {
    if (s.draft.stage !== 'picking') return;
    const m = Draft.current(s);
    Draft.assign(s, m, m.isBot ? Draft.botChoice(s, m) : Draft.autoChoice(s, m), !m.isBot);
  },
  START_SEASON(s) {
    if (s.phase !== 'draftDone') return;
    s.season = newSeasonState(s); s.phase = 'season';
    s.managers.forEach(m => (s.season.bench[m.id] = { pids: Bench.roll(s), plus: 0, token: 1, respun: false }));
    s.managers.forEach(m => (s.season.bands[m.id] = Bands.defaults(m)));
    s.season.cup = modeOf(s).cup ? Cup.create(s) : null;
  },
  // Armbands: captain and star, changeable on the season 'ready' screen before every block.
  SET_BAND(s, { managerId, band, pid }) {
    const m = managerById(s, managerId);
    if (!m || m.isBot || s.phase !== 'season' || s.season.stage !== 'ready' || !['captain', 'star'].includes(band) || !m.slots.some(sl => sl.playerId === pid)) return;
    const b = s.season.bands[m.id] || (s.season.bands[m.id] = { captain: null, star: null });
    const other = band === 'captain' ? 'star' : 'captain';
    if (b[other] === pid) b[other] = b[band]; // same player picked for the other band: swap them
    b[band] = pid;
  },
  BENCH_RESPIN(s, { managerId }) {
    const m = managerById(s, managerId), b = m && s.season && s.season.bench[m.id];
    if (!b || m.isBot || s.season.stage !== 'ready' || b.respun || b.icon || !m.relics.includes('scope')) return;
    b.pids = Bench.roll(s, b.pids); b.token++; b.respun = true;
    s.season.log.push({ week: s.season.week, type: 'relic', mids: [m.id], text: `Scout's Spyglass: ${m.teamName} re-spun the bench and got ${b.pids.map(id => P(id).name).join(', ')}.` });
  },
  START_CHUNK(s) { if (s.season.stage === 'ready') Sim.startChunk(s); },
  SIM_WEEK(s) { if (s.season.stage === 'playing') Sim.simulateWeek(s); },
  FINISH_CHUNK(s) { while (s.season.stage === 'playing') Sim.simulateWeek(s); },
  CONTINUE(s) {
    if (s.phase !== 'season' || s.season.stage !== 'summary' || Shootout.current(s)) return;
    s.season.mods = {};
    s.season.pending = [];
    if (s.season.week >= totalWeeks(s)) { s.phase = 'final'; return; }
    // CL (Fredrik, 14 Dec): once every human is knocked out, play the rest at once and go to the final result.
    if (CL.allOut(s)) {
      while (s.season.week < totalWeeks(s)) { s.season.chunkIdx++; s.season.stage = 'playing'; while (s.season.stage === 'playing') Sim.simulateWeek(s); }
      s.season.mods = {}; s.phase = 'final'; return;
    }
    s.managers.forEach(m => (s.season.mods[m.id] = {}));
    // Golden duel lasts the rest of the season.
    for (const mid of Object.keys(s.season.golden || {})) s.season.mods[mid].golden = 1.03;
    // Duel prizes won in the block that just ended: every winner spins the prize wheel.
    const duelNight = {};
    for (const [mid, loser] of Object.entries(s.season.duelPrize || {})) {
      const m = managerById(s, mid), pr = drawDuelPrize(s, m);
      DUEL_PRIZES[pr.key].apply(s, m, loser);
      duelNight[mid] = { ...pr, loser };
      s.season.log.push({ week: s.season.week, type: 'duel', mids: [mid, loser], text: `Duel prize for ${teamName(s, mid)}: ${DUEL_TIER_LABEL[pr.tier]}, ${DUEL_PRIZES[pr.key].label} (${DUEL_PRIZES[pr.key].fx}).` });
    }
    s.season.duelPrize = {};
    const showDuel = Object.entries(duelNight).some(([w, x]) => !managerById(s, w).isBot || !managerById(s, x.loser).isBot);
    // Bots decide instantly; humans queue up.
    for (const m of s.managers.filter(x => x.isBot)) {
      const d = buildDilemmaFor(s, m);
      if (d) applyDilemma(s, d, pickOne(s, d.options).key, d.id === 'winter' ? Winter.botPicks(s, m, d.ctx.offers) : undefined);
    }
    s.dilemma = { queue: s.managers.filter(m => !m.isBot).map(m => m.id), next: null, current: null, timerEndsAt: null, duelQ: CONFIG.duels ? Duel.pairs(s) : [], cupNight: Cup.needsPlan(s).length ? { plan: true, round: Cup.roundIdx(s), plans: {} } : Cup.quietRound(s), duelNight: showDuel ? duelNight : null };
    s.phase = 'dilemmas';
    nextDilemmaOrChunk(s);
  },
  DUEL_SEEN(s) {
    if (s.phase !== 'dilemmas' || !s.dilemma.duelNight) return;
    s.dilemma.duelNight = null;
    nextDilemmaOrChunk(s);
  },
  CUP_PLAN(s, { mid, plan }) {
    const cn = s.dilemma.cupNight;
    if (s.phase !== 'dilemmas' || !cn || !cn.plan || !CONFIG.cupPlans[plan] || !Cup.needsPlan(s).includes(mid)) return;
    cn.plans[mid] = plan;
  },
  CUP_KICKOFF(s) {
    const cn = s.dilemma.cupNight;
    if (s.phase !== 'dilemmas' || !cn || !cn.plan || Cup.needsPlan(s).some(id => !cn.plans[id])) return;
    s.dilemma.cupNight = Cup.playRound(s, cn.plans);
  },
  CUP_SEEN(s) {
    if (s.phase !== 'dilemmas' || !s.dilemma.cupNight || s.dilemma.cupNight.plan || s.dilemma.cupNight.wait) return;
    s.dilemma.cupNight = null;
    nextDilemmaOrChunk(s);
  },
  PEN_AIM(s, { zone }) { Shootout.aim(s, zone); },
  PEN_DIVE(s, { zone }) { Shootout.dive(s, zone); },
  PEN_DONE(s) { Shootout.finish(s); },
  SHOW_DILEMMA(s, { now }) {
    const d = s.dilemma.next;
    if (s.phase !== 'dilemmas' || s.dilemma.current || !d || s.dilemma.cupNight || s.dilemma.duelNight) return;
    s.dilemma.current = d; s.dilemma.next = null;
    s.dilemma.timerEndsAt = s.settings.timers ? now + d.seconds * 1000 + (d.tier ? CONFIG.tierSpinMs : 0) : null; // the rarity reel spins before the clock counts
  },
  RPS_MOVE(s, { mid, move }) {
    const r = s.dilemma && s.dilemma.rps;
    if (!r || r.result || ![r.a, r.b].includes(mid) || !RPS_BEATS[move] || r.moves[mid]) return;
    r.moves[mid] = move;
    if (!r.moves[r.a] || !r.moves[r.b]) return;
    const ma = r.moves[r.a], mb = r.moves[r.b];
    if (ma === mb) { r.tie = { [r.a]: ma, [r.b]: mb }; r.moves = {}; r.round++; return; }
    const win = RPS_BEATS[ma] === mb ? r.a : r.b, lose = win === r.a ? r.b : r.a;
    rpsLoser(s, lose, r.pid);
    r.result = { win, lose, moves: { [r.a]: ma, [r.b]: mb } };
  },
  RPS_DONE(s) {
    const r = s.dilemma && s.dilemma.rps;
    if (!r || !r.result) return;
    s.dilemma.rps = null;
    settleParallel(s);
  },
  PULL_SLOT(s, { mid }) {
    if (s.phase === 'dilemmas' && s.dilemma.cards && s.dilemma.cards[mid]) s.dilemma.pulled[mid] = true;
  },
  RESOLVE_DILEMMA(s, { key, picks = [], mid }) {
    if (s.dilemma.cards) {
      const d = s.dilemma.cards[mid];
      if (!d || s.dilemma.chosen[mid] || s.dilemma.cupNight || s.dilemma.duelNight) return;
      s.dilemma.chosen[mid] = { key: d.options.some(o => o.key === key) ? key : d.safe, picks: Array.isArray(picks) ? picks.map(Number) : [] };
      settleParallel(s);
      return;
    }
    const d = s.dilemma.current;
    if (!d) return;
    applyDilemma(s, d, d.options.some(o => o.key === key) ? key : d.safe, Array.isArray(picks) ? picks.map(Number) : []);
    s.dilemma.current = null; s.dilemma.timerEndsAt = null;
    s.dilemma.queue.shift();
    nextDilemmaOrChunk(s);
  },
  REDRAFT(s) {
    // Same managers, new formations and a fresh draft.
    ACTIONS.CREATE_GAME(s, { humans: s.managers.filter(m => !m.isBot).map(m => m.name), leagueId: s.settings.leagueId, bots: s.managers.filter(m => m.isBot).length, botStyle: s.settings.botStyle, timers: s.settings.timers, online: s.settings.online });
  },
  RESET(s) { Object.assign(s, createInitialState(), { rngState: s.rngState }); },
};

const Store = (() => {
  let gameState = createInitialState();
  const listeners = new Set();
  return {
    get: () => gameState,
    dispatch(type, payload = {}) {
      if (!ACTIONS[type]) return console.warn('Unknown action', type);
      ACTIONS[type](gameState, payload);
      listeners.forEach(fn => fn(gameState, type, payload));
    },
    replaceState(next) { gameState = next; listeners.forEach(fn => fn(gameState, '@@REPLACE')); },
    subscribe(fn) { listeners.add(fn); return () => listeners.delete(fn); },
  };
})();
const dispatch = (type, payload) => (Net.isClient() ? Net.send(type, payload) : Store.dispatch(type, payload)); // guests ask the host

/* ---------------- 6. Controller (side effects) ---------------- */
const Controller = (() => {
  let key = null, timeout = null, fast = false;
  const later = (ms, fn) => { clearTimeout(timeout); timeout = setTimeout(fn, ms); };

  function schedule(s) {
    let k = s.phase;
    if (s.phase === 'draft') k += `:${s.draft.pickNo}:${s.draft.stage}:${s.draft.spinToken}`;
    if (s.phase === 'season') k += `:${s.season.week}:${s.season.stage}`;
    if (s.phase === 'dilemmas') k += `:${s.dilemma.queue.length}:${!!s.dilemma.current}:${s.dilemma.cards ? Object.keys(s.dilemma.cards).length + '/' + Object.keys(s.dilemma.chosen || {}).length : '-'}:${s.dilemma.rps ? `${s.dilemma.rps.round}/${Object.keys(s.dilemma.rps.moves).length}/${!!s.dilemma.rps.result}` : '-'}:${s.season.chunkIdx}:${!!s.dilemma.cupNight}:${!!s.dilemma.duelNight}`;
    if (k === key) return;
    key = k; clearTimeout(timeout);

    if (s.phase === 'draft') {
      const m = Draft.current(s);
      const last = s.draft.picks[s.draft.picks.length - 1], afterBot = last && managerById(s, last.managerId).isBot;
      if (s.draft.stage === 'awaitSpin' && !m.isBot) fast = false; // skipping stops at the next human turn
      if (s.draft.stage === 'awaitSpin' && m.isBot) later(fast ? 0 : afterBot ? CONFIG.botRevealMs : 250, () => dispatch('SPIN_REEL'));
      if (s.draft.stage === 'spinning') later((m.isBot && fast ? CONFIG.fastBotMs[0] : s.draft.spinMs) + 60, () => dispatch('REEL_LANDED', { now: Date.now() }));
      if (s.draft.stage === 'picking' && m.isBot) later(fast ? CONFIG.fastBotMs[1] : CONFIG.botPickMs, () => dispatch('AUTO_PICK'));
    }
    if (s.phase === 'season' && s.season.stage === 'playing' && !UI.koHold(s)) later(UI.koBlock(s) ? 150 : CONFIG.weekRevealMs, () => UI.koHold(Store.get()) || dispatch('SIM_WEEK'));
    if (s.phase === 'dilemmas' && s.dilemma.rps && s.dilemma.rps.result) later(3200, () => dispatch('RPS_DONE')); // show who won, then go on
    // A lone human needs no hand-over screen.
    // No hand-over screen for a lone human, or for gifts and setbacks (nothing to hide, nothing to decide).
    const quickNext = s.dilemma.next && isQuick(s.dilemma.next);
    if (s.phase === 'dilemmas' && !s.dilemma.current && (quickNext || Net.online() || s.managers.filter(m => !m.isBot).length === 1)) later(0, () => dispatch('SHOW_DILEMMA', { now: Date.now() }));
    if (s.phase === 'final') Records.save(s);
  }

  // Countdown ticker: updates timer DOM and fires the safe auto-action at 0.
  setInterval(() => {
    const s = Store.get();
    let endsAt = null, total = 0, onExpire = null;
    if (s.phase === 'draft' && s.draft.stage === 'picking' && !Draft.current(s).isBot) {
      endsAt = s.draft.timerEndsAt; total = CONFIG.pickSeconds; onExpire = () => dispatch('AUTO_PICK');
    } else if (s.phase === 'dilemmas' && s.dilemma.current) {
      endsAt = s.dilemma.timerEndsAt; total = s.dilemma.current.seconds; onExpire = () => dispatch('RESOLVE_DILEMMA', { key: s.dilemma.current.safe });
    }
    if (!endsAt) return;
    const left = Math.max(0, endsAt - Date.now());
    UI.updateTimer(left, total * 1000);
    if (left === 0 && !Net.isClient()) onExpire();
  }, 100);

  // UI "Skip" button: bots play at full speed until a human is up again.
  const skipBots = () => { fast = true; key = null; schedule(Store.get()); };
  return { schedule, skipBots, isFast: () => fast };
})();

/* ---------------- 6b. Net: online rooms (Fredrik, 13 Dec) ----------------
   The host's browser runs the game. Friends join with a 5-letter room code (PeerJS: browser to browser).
   Guests send the actions they want; the host checks the guest's seat and dispatches them. Every action
   the host dispatches is then replayed on every guest. Reducers are deterministic (seeded RNG in
   gameState), and the RNG state rides along as a checksum: a guest that drifts asks for a full snapshot.
   Add ?net=local to the URL to test with two tabs of one browser (BroadcastChannel, no network). */
const Net = (() => {
  const PREFIX = 'volleyo-room-', CHARS = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789', PEER_JS = 'https://unpkg.com/peerjs@1.5.4/dist/peerjs.min.js';
  const st = { mode: null, code: null, name: '', names: [], peer: null, conns: new Map(), conn: null, seq: 0, status: '', err: '', started: false };
  let onChange = () => {}, peerLib = null;
  const changed = () => onChange();
  const cleanName = n => String(n || '').replace(/\s+/g, ' ').trim().slice(0, 16);
  const errText = e => (e && e.type === 'peer-unavailable' ? `No room with code ${st.code}.` : e && e.type === 'network' ? 'Lost the connection to the room server.' : `Connection problem${e && e.type ? ` (${e.type})` : ''}.`);
  // Any fatal problem drops us out of the room; a guest mid-game goes back to the lobby (rejoin with the same name).
  const fail = msg => { const keep = { code: st.code, name: st.name }, midGame = st.mode === 'client' && st.started; close(); Object.assign(st, keep, { err: msg }); if (midGame) Store.dispatch('RESET'); changed(); };

  // Test transport: same API subset as PeerJS, over a BroadcastChannel between tabs of one browser.
  function localPeer(id) {
    id = id || 'p' + Math.random().toString(36).slice(2, 9);
    const bc = new BroadcastChannel('volleyo-net'), h = {}, conns = {};
    const on = (tbl) => function (ev, f) { (tbl[ev] = tbl[ev] || []).push(f); return this; };
    const emit = (tbl, ev, x) => (tbl[ev] || []).forEach(f => f(x));
    const mk = to => { const c = { peer: to, open: false, h: {}, send: data => bc.postMessage({ to, from: id, kind: 'data', data }), close() { bc.postMessage({ to, from: id, kind: 'close' }); delete conns[to]; } }; c.on = on(c.h); c.fire = (ev, x) => { if (ev === 'open') c.open = true; emit(c.h, ev, x); }; conns[to] = c; return c; };
    bc.onmessage = e => { const m = e.data; if (m.to !== id) return; const c = conns[m.from];
      if (m.kind === 'connect') { const n = mk(m.from); emit(h, 'connection', n); bc.postMessage({ to: m.from, from: id, kind: 'accept' }); setTimeout(() => n.fire('open'), 0); }
      else if (m.kind === 'accept' && c) c.fire('open');
      else if (m.kind === 'data' && c) c.fire('data', m.data);
      else if (m.kind === 'close' && c) { delete conns[m.from]; c.fire('close'); } };
    const p = { id, open: false, h, connect: to => { const c = mk(to); bc.postMessage({ to, from: id, kind: 'connect' }); return c; }, destroy: () => bc.close() };
    p.on = on(h); setTimeout(() => { p.open = true; emit(h, 'open', id); }, 0);
    return p;
  }
  function makePeer(id) {
    if (/[?&]net=local/.test(location.search)) return Promise.resolve(localPeer(id));
    peerLib = peerLib || new Promise((res, rej) => {
      if (window.Peer) return res(window.Peer);
      const sc = document.createElement('script'); sc.src = PEER_JS; sc.onload = () => res(window.Peer);
      sc.onerror = () => { peerLib = null; rej(new Error('Online play could not load here. Open volleyo.org to play online.')); };
      document.head.appendChild(sc);
    });
    return peerLib.then(PeerCtor => (id ? new PeerCtor(id) : new PeerCtor()));
  }
  function close() {
    for (const c of st.conns.keys()) { try { c.close(); } catch { /* gone */ } }
    try { st.conn && st.conn.close(); } catch { /* gone */ }
    try { st.peer && st.peer.destroy(); } catch { /* gone */ }
    Object.assign(st, { mode: null, code: null, names: [], peer: null, conns: new Map(), conn: null, seq: 0, status: '', err: '', started: false });
  }
  const seat = (s, name) => { const m = s.managers.find(x => !x.isBot && x.name === name); return m ? m.id : null; };
  const me = () => (st.mode && st.started ? seat(Store.get(), st.name) : null);

  // Who may send which action. Anything not listed is the host's (advancing the game, new draft).
  const OWNER = {
    REROLL_FORMATION: (s, p) => p.managerId, SET_BAND: (s, p) => p.managerId, BENCH_RESPIN: (s, p) => p.managerId, CUP_PLAN: (s, p) => p.mid,
    SPIN_REEL: s => s.phase === 'draft' && Draft.current(s).id, REROLL_CLUB: s => s.phase === 'draft' && Draft.current(s).id, DRAFT_PLAYER: s => s.phase === 'draft' && Draft.current(s).id,
    RESOLVE_DILEMMA: (s, p) => (s.dilemma.cards ? p.mid : s.dilemma.current && s.dilemma.current.managerId), PULL_SLOT: (s, p) => p.mid, RPS_MOVE: (s, p) => p.mid, SHOW_DILEMMA: s => s.dilemma.next && s.dilemma.next.managerId,
    PEN_AIM: s => { const sh = Shootout.current(s); return sh && !sh.winner && Shootout.next(s, sh).by; },
    PEN_DIVE: s => { const sh = Shootout.current(s); return sh && !sh.winner && Shootout.next(s, sh).vs; },
  };
  const allowed = (s, type, p, mid) => !!OWNER[type] && OWNER[type](s, p || {}) === mid;

  /* ----- host ----- */
  const broadcast = msg => { for (const c of st.conns.keys()) { try { c.send(msg); } catch { /* closed */ } } };
  const lobbyOut = () => broadcast({ t: 'lobby', names: st.names, host: st.names[0] });
  const snap = () => ({ t: 'snap', seq: st.seq, state: JSON.stringify(Store.get()), names: st.names });
  async function host(name) {
    close(); Object.assign(st, { mode: 'host', name: cleanName(name) || 'Host', status: 'Opening a room…' }); st.names = [st.name]; changed();
    for (let tries = 0; tries < 4 && st.mode === 'host'; tries++) {
      const code = Array.from({ length: 5 }, () => CHARS[Math.floor(Math.random() * CHARS.length)]).join('');
      let peer; try { peer = await makePeer(PREFIX + code); } catch (e) { return fail(e.message); }
      const ok = await new Promise(res => { peer.on('open', () => res('open')); peer.on('error', e => res(e && e.type === 'unavailable-id' ? 'taken' : e)); });
      if (ok === 'open') {
        Object.assign(st, { peer, code, status: '' });
        peer.on('connection', hostConn);
        peer.on('error', e => { st.err = errText(e); changed(); });
        changed(); return;
      }
      try { peer.destroy(); } catch { /* gone */ }
      if (ok !== 'taken') return fail(errText(ok));
    }
  }
  function hostConn(conn) {
    conn.on('data', msg => hostMsg(conn, msg));
    conn.on('close', () => {
      const nm = st.conns.get(conn); st.conns.delete(conn);
      if (nm && !st.started) { st.names = st.names.filter(n => n !== nm); lobbyOut(); }
      changed();
    });
  }
  function hostMsg(conn, msg) {
    if (!msg || typeof msg !== 'object') return;
    if (msg.t === 'hello') {
      let nm = cleanName(msg.name) || 'Friend';
      if (st.started) { // rejoin: only into a free human seat with the same name
        const taken = [...st.conns.values()].includes(nm);
        if (!seat(Store.get(), nm) || taken || nm === st.name) return conn.send({ t: 'full', why: 'The game has started. Rejoin with the same name you played with.' });
        st.conns.set(conn, nm); conn.send({ t: 'welcome', name: nm, code: st.code }); conn.send(snap()); changed(); return;
      }
      if (st.names.length >= CONFIG.maxManagers) return conn.send({ t: 'full', why: 'The room is full.' });
      const base = nm; for (let k = 2; st.names.includes(nm); k++) nm = cleanName(`${base.slice(0, 13)} ${k}`);
      st.names.push(nm); st.conns.set(conn, nm);
      conn.send({ t: 'welcome', name: nm, code: st.code }); lobbyOut(); changed(); return;
    }
    if (msg.t === 'act') { const s = Store.get(), mid = st.started && seat(s, st.conns.get(conn)); if (mid && ACTIONS[msg.type] && allowed(s, msg.type, msg.payload, mid)) Store.dispatch(msg.type, msg.payload || {}); return; }
    if (msg.t === 'resync' && st.started) conn.send(snap());
  }
  // Every dispatch on the host goes out to the guests (CREATE_GAME as a full snapshot: guests start from another seed).
  Store.subscribe((s, type, payload) => {
    if (st.mode !== 'host' || !st.started) return;
    st.seq++;
    if (type === 'CREATE_GAME' || type === 'REDRAFT') broadcast(snap());
    else broadcast({ t: 'act', seq: st.seq, type, payload: payload || {}, rng: s.rngState });
    if (type === 'RESET') { st.started = false; lobbyOut(); changed(); }
  });

  /* ----- guest ----- */
  async function join(code, name) {
    close(); code = String(code || '').toUpperCase().replace(/[^A-Z0-9]/g, '');
    Object.assign(st, { mode: 'client', code, name: cleanName(name) || 'Friend', status: 'Connecting…' }); changed();
    if (code.length !== 5) return fail('A room code has 5 letters.');
    let peer; try { peer = await makePeer(); } catch (e) { return fail(e.message); }
    st.peer = peer;
    peer.on('error', e => fail(errText(e)));
    const go = () => {
      const c = peer.connect(PREFIX + code, { reliable: true }); st.conn = c;
      c.on('open', () => { st.status = 'Joining…'; c.send({ t: 'hello', name: st.name }); changed(); });
      c.on('data', clientMsg);
      c.on('close', () => { if (st.mode === 'client') fail('The host closed the room.'); });
    };
    peer.open ? go() : peer.on('open', go);
  }
  function clientMsg(msg) {
    if (!msg || typeof msg !== 'object') return;
    if (msg.t === 'welcome') { st.name = msg.name; st.status = ''; changed(); }
    else if (msg.t === 'lobby') { st.names = msg.names || []; changed(); }
    else if (msg.t === 'full') fail(msg.why || 'Could not join.');
    else if (msg.t === 'snap') { st.seq = msg.seq; st.started = true; st.names = msg.names || st.names; Store.replaceState(JSON.parse(msg.state)); changed(); }
    else if (msg.t === 'act') {
      if (msg.seq !== st.seq + 1) { st.conn.send({ t: 'resync' }); return; }
      st.seq = msg.seq;
      if (msg.type === 'RESET') st.started = false;
      Store.dispatch(msg.type, msg.payload);
      if (msg.type !== 'RESET' && Store.get().rngState !== msg.rng) st.conn.send({ t: 'resync' });
      if (msg.type === 'RESET') changed();
    }
  }
  function send(type, payload) { if (st.conn && st.conn.open) st.conn.send({ t: 'act', type, payload: payload || {} }); }

  function leave() { const was = st.mode; close(); if (was) { Store.dispatch('RESET'); } changed(); }
  return {
    host, join, leave, send, allowed, me,
    online: () => !!st.mode && !!st.code, isHost: () => st.mode === 'host', isClient: () => st.mode === 'client',
    started: () => st.started, names: () => st.names, info: () => st,
    begin() { st.started = true; }, setHostName(n) { st.name = cleanName(n) || 'Host'; st.names[0] = st.name; lobbyOut(); },
    kick(nm) { for (const [c, n] of st.conns) if (n === nm) { try { c.send({ t: 'full', why: 'The host removed you from the room.' }); c.close(); } catch { /* gone */ } } st.names = st.names.filter(n => n !== nm); lobbyOut(); changed(); },
    onChange(fn) { onChange = fn; },
  };
})();

/* ---------------- records (localStorage, per manager name) ---------------- */
const Records = {
  key: 'venneLiga.records.v1',
  load() { try { return JSON.parse(localStorage.getItem(this.key)) || {}; } catch { return {}; } },
  save(s) {
    if (s.season.recorded) return;
    s.season.recorded = true;
    const all = this.load(), table = Sim.sortedTable(s);
    s.managers.filter(m => !m.isBot).forEach(m => {
      const r = all[m.name] || { seasons: 0, titles: 0, lasts: 0, bestPts: 0, streak: 0, bestStreak: 0 };
      const pos = table.findIndex(t => t.id === m.id);
      r.seasons++;
      if (s.season.ko ? s.season.ko.winner === m.id : pos === 0) { r.titles++; r.streak++; r.bestStreak = Math.max(r.bestStreak, r.streak); } else r.streak = 0;
      if (pos === table.length - 1) r.lasts++; // last of all 20
      r.bestPts = Math.max(r.bestPts, table[pos].pts);
      all[m.name] = r;
    });
    try { localStorage.setItem(this.key, JSON.stringify(all)); } catch { /* private mode */ }
  },
};

/* ---------------- 7. UI ---------------- */
const UI = (() => {
  const $app = document.getElementById('app');
  const local = { // UI-only state (never synced)
    names: (() => { try { return JSON.parse(localStorage.getItem('venneLiga.names')) || ['']; } catch { return ['']; } })(),
    bots: null, botStyle: 'smart', timers: false, // bots: null = default (1 solo, 0 with friends)
    leagueId: 'PL', filter: 'fit', pos: 'ALL', sort: 'pos', enteredSpin: null, title: true, viewTeam: null, tab: 'table', reels: {},
    joining: false, joinCode: '', copied: false,
    koSeen: {}, koHalf: 1, koSkip: null, // CL knockout nights: matches already shown, half on screen, block skipped
  };
  { const m = /#join=([A-Za-z0-9]{5})/.exec((typeof location !== 'undefined' && location.hash) || ''); if (m) Object.assign(local, { joining: true, title: false, joinCode: m[1].toUpperCase() }); }
  const esc = v => String(v).replace(/[&<>"']/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
  const rtClass = r => (r >= 85 ? 'r85' : r >= 80 ? 'r80' : r >= 75 ? 'r75' : r >= 70 ? 'r70' : '');
  const rt = r => `<span class="rt ${rtClass(Math.round(r))}">${Math.round(r)}</span>`;
  /* ---------- Volleyo pixel assets (all original, inline SVG, crispEdges) ---------- */
  // Club badge: 10×11 pixel shield, black outline, base colour, a second-colour pattern and a small diamond emblem. Never a copy of a real crest.
  const SHIELD_MASK = [[0, 9], [0, 9], [0, 9], [0, 9], [0, 9], [0, 9], [0, 9], [1, 8], [2, 7], [3, 6], [4, 5]];
  const SH_CELLS = SHIELD_MASK.flatMap(([a, b], y) => Array.from({ length: b - a + 1 }, (_, i) => [a + i, y]));
  const px = list => list.map(([x, y]) => `M${x} ${y}h1v1h-1z`).join('');
  const SH_OUTLINE = px([...new Set(SH_CELLS.flatMap(([x, y]) => [-1, 0, 1].flatMap(i => [-1, 0, 1].map(j => `${x + i},${y + j}`))))].map(k => k.split(',').map(Number)));
  const SH_BASE = px(SH_CELLS);
  const SH_EMBLEM = px([[4, 3], [5, 3], [3, 4], [4, 4], [5, 4], [6, 4], [4, 5], [5, 5]]);
  const SH_PAT = {
    stripes: ([x]) => x % 2 === 0, halves: ([x]) => x >= 5, band: ([, y]) => y >= 3 && y <= 5,
    sash: ([x, y]) => Math.abs(x - y) <= 1, chevron: ([x, y]) => y === Math.abs(x - 4.5) + 2.5 || y === Math.abs(x - 4.5) + 3.5, plain: () => false,
  };
  const SH_PAT_D = Object.fromEntries(Object.entries(SH_PAT).map(([k, f]) => [k, px(SH_CELLS.filter(f))]));
  const GOLD = 'oklch(0.88 0.13 90)';
  // [pattern, emblem] per club; colours come from the club data (base = colours[0], pattern = colours[1]).
  const CREST = {
    ARS: ['band', GOLD], AVL: ['chevron', GOLD], BOU: ['stripes', GOLD], BRE: ['stripes', 'oklch(0.15 0 0)'], BHA: ['stripes', GOLD],
    CHE: ['band', GOLD], COV: ['halves', GOLD], CRY: ['halves', GOLD], EVE: ['sash', 'oklch(0.97 0 0)'], FUL: ['band', 'oklch(0.6 0.22 27)'],
    HUL: ['stripes', 'oklch(0.97 0 0)'], IPS: ['sash', GOLD], LEE: ['chevron', GOLD], LIV: ['plain', GOLD], MCI: ['band', GOLD],
    MUN: ['plain', 'oklch(0.15 0 0)'], NEW: ['stripes', 'oklch(0.75 0.1 230)'], NFO: ['plain', 'oklch(0.97 0 0)'], SUN: ['stripes', GOLD], TOT: ['chevron', 'oklch(0.97 0 0)'],
  };
  const shield = (a, b, pat, e, cls, label) => `<svg class="badge ${cls}" viewBox="-1 -1 12 13" shape-rendering="crispEdges" role="img" aria-label="${esc(label)}"><path d="${SH_OUTLINE}" fill="oklch(0 0 0)"/><path d="${SH_BASE}" fill="${a}"/><path d="${SH_PAT_D[pat] || ''}" fill="${b}"/><path d="${SH_EMBLEM}" fill="${e}"/></svg>`;
  // Club pennants (13 Dec, Fredrik): every club is a hanging fan pennant in its own colours, code in gold on a black band; Cult Heroes = neon pink/blue. Original art.
  const PENNANT_DATA = { // 48×48 palette-indexed pixel art (rows joined, "." = transparent); generated by venne-liga/tools/badges/set.html + export.js
    ARS: { pal: ["#14161c", "#b8862b", "#f2c94c", "#ffffff", "#ef0107"], rows: '.....................................................................................................00000000000000000000000000000000000000..........00000000000000000000000000000000000000..........00111111111111111111111111111111111100..........00111111111111111111111111111111111100..........00000000000000000000000000000000000000..........00000022000022000022000022000022000000.............00322344422444422444422444322300................00333334444444444444444443333300................00033334444444444444444443333000.................003333444444444444444444333300..................000000000000000000000000000000...................0000000000000000000000000000....................0000000000000000000000000000....................0000000100011110001110000000.....................00000121002222202222200000......................00001222102100202100100000.......................000210120210020211100000........................000210020221210122220000........................000222220221220000020000.........................0021112021002021112000..........................0021002021002012221000...........................00000000000000000000............................00333444444444433300............................0003334444444433300..............................003334444444433300..............................003334444444433000...............................0033344444433300................................0033344444433300.................................00334444443300..................................00333444433300..................................00033444433000...................................003344443300....................................003344443300.....................................0033443300......................................0033443300......................................0003443000.......................................00333300........................................00333300.........................................003300..........................................003300..........................................00000............................................0000............................................0000.............................................00..............................................00.......................................................................' },
    AVL: { pal: ["#14161c", "#b8862b", "#f2c94c", "#95bfe5", "#670e36"], rows: '.....................................................................................................00000000000000000000000000000000000000..........00000000000000000000000000000000000000..........00111111111111111111111111111111111100..........00111111111111111111111111111111111100..........00000000000000000000000000000000000000..........00000022000022000022000022000022000000.............00322333322333322333322333322300................00333333333333333333333333333300................00044444444444444444444444444000.................004444444444444444444444444400..................000000000000000000000000000000...................0000000000000000000000000000....................0000000000000000000000000000....................0000000010001004101000000000.....................00000012104240124240000000......................00000122214240124240000000.......................000421012424012424000000........................000424012424012424000000........................000422222422122424000000.........................0042111204221042114000..........................0042401200420042221000...........................00000000000000000000............................00444444444444444400............................0004444444444444400..............................004444444444444400..............................003333333333333000...............................0033333333333300................................0033333333333300.................................00333333333300..................................00444444444400..................................00044444444000...................................004444444400....................................004444444400.....................................0044444400......................................0044444400......................................0004444000.......................................00444400........................................00444400.........................................004400..........................................004400..........................................00000............................................0000............................................0000.............................................00..............................................00.......................................................................' },
    BOU: { pal: ["#14161c", "#b8862b", "#f2c94c", "#000000", "#da291c"], rows: '.....................................................................................................00000000000000000000000000000000000000..........00000000000000000000000000000000000000..........00111111111111111111111111111111111100..........00111111111111111111111111111111111100..........00000000000000000000000000000000000000..........00000022000022000022000022000022000000.............00322344422333422433322444322300................00333344443333444433334444333300................00033344443333444433334444333000.................003334444333344443333444433300..................000000000000000000000000000000...................0000000000000000000000000000....................0000000000000000000000000000....................0000011110001110010001000000.....................00002222202222202100200000......................00002100202202202100200000.......................000211110210020210020000........................000222220210020210020000........................000210020210120210120000.........................0021112022122022122000..........................0022221012221012221000...........................00000000000000000000............................00443333444433334400............................0004333344443333400..............................004333344443333400..............................004333344443333000...............................0033334444333300................................0033334444333300.................................00333444433300..................................00333444433300..................................00033444433000...................................003344443300....................................003344443300.....................................0034444300......................................0034444300......................................0004444000.......................................00444400........................................00444400.........................................004400..........................................004400..........................................00000............................................0000............................................0000.............................................00..............................................00.......................................................................' },
    BRE: { pal: ["#14161c", "#f2c94c", "#ffffff", "#e30613", "#b8862b"], rows: '.....................................................................................................00000000000000000000000000000000000000..........00000000000000000000000000000000000000..........00000000000000000000000000000000000000..........00000000000000000000000000000000000000..........00000000000000000000000000000000000000..........00000011000011000011000011000011000000.............00211233311222311322211333211200................00222233332222333322223333222200................00022233332222333322223333222000.................002223333222233332222333322200..................000000000000000000000000000000...................0000000000000000000000000000....................0000000000000000000000000000....................0000004444004444004444000000.....................00004111144111144111100000......................00004100444100444100000000.......................000414414410044414400000........................000411114414410411100000........................000410044414414410000000.........................0041441441004441444000..........................0041111041004441111000...........................00000000000000000000............................00332222333322223300............................0003222233332222300..............................003222233332222300..............................003222233332222000...............................0022223333222200................................0022223333222200.................................00222333322200..................................00222333322200..................................00022333322000...................................002233332200....................................002233332200.....................................0023333200......................................0023333200......................................0003333000.......................................00333300........................................00333300.........................................003300..........................................003300..........................................00000............................................0000............................................0000.............................................00..............................................00.......................................................................' },
    BHA: { pal: ["#14161c", "#b8862b", "#f2c94c", "#ffffff", "#0057b8"], rows: '.....................................................................................................00000000000000000000000000000000000000..........00000000000000000000000000000000000000..........00111111111111111111111111111111111100..........00111111111111111111111111111111111100..........00000000000000000000000000000000000000..........00000022000022000022000022000022000000.............00322344422333422433322444322300................00333344443333444433334444333300................00033344443333444433334444333000.................003334444333344443333444433300..................000000000000000000000000000000...................0000000000000000000000000000....................0000000000000000000000000000....................0000011110010001000100000000.....................00002222202100200121000000......................00002100202100201222100000.......................000211110211120210120000........................000222220222220210020000........................000210020210020222220000.........................0021112021002021112000..........................0022221021002021002000...........................00000000000000000000............................00443333444433334400............................0004333344443333400..............................004333344443333400..............................004333344443333000...............................0033334444333300................................0033334444333300.................................00333444433300..................................00333444433300..................................00033444433000...................................003344443300....................................003344443300.....................................0034444300......................................0034444300......................................0004444000.......................................00444400........................................00444400.........................................004400..........................................004400..........................................00000............................................0000............................................0000.............................................00..............................................00.......................................................................' },
    CHE: { pal: ["#14161c", "#b8862b", "#f2c94c", "#ffffff", "#034694"], rows: '.....................................................................................................00000000000000000000000000000000000000..........00000000000000000000000000000000000000..........00111111111111111111111111111111111100..........00111111111111111111111111111111111100..........00000000000000000000000000000000000000..........00000022000022000022000022000022000000.............00322333322333322333322333322300................00333333333333333333333333333300................00044444444444444444444444444000.................004444444444444444444444444400..................000000000000000000000000000000...................0000000000000000000000000000....................0000000000000000000000000000....................0000001111001001101111000000.....................00001222211200111222200000......................00001210111200111200000000.......................000120000121121121100000........................000120000122221122200000........................000120000120011120000000.........................0012212112001112111000..........................0002222012001112222000...........................00000000000000000000............................00444444444444444400............................0004444444444444400..............................004444444444444400..............................003333333333333000...............................0033333333333300................................0033333333333300.................................00333333333300..................................00444444444400..................................00044444444000...................................004444444400....................................004444444400.....................................0044444400......................................0044444400......................................0004444000.......................................00444400........................................00444400.........................................004400..........................................004400..........................................00000............................................0000............................................0000.............................................00..............................................00.......................................................................' },
    COV: { pal: ["#14161c", "#b8862b", "#f2c94c", "#0b2341", "#59cbe8"], rows: '.....................................................................................................00000000000000000000000000000000000000..........00000000000000000000000000000000000000..........00111111111111111111111111111111111100..........00111111111111111111111111111111111100..........00000000000000000000000000000000000000..........00000022000022000022000022000022000000.............00322333322333322333322333322300................00333333333333333333333333333300................00044444444444444444444444444000.................004444444444444444444444444400..................000000000000000000000000000000...................0000000000000000000000000000....................0000000000000000000000000000....................0000001110001110010001000000.....................00002222202222202100200000......................00002200102202202100200000.......................000210000210020210020000........................000210000210020210020000........................000210000210120221220000.........................0022112022122001220000..........................0012221012221000200000...........................00000000000000000000............................00444444444444444400............................0004444444444444400..............................004444444444444400..............................003333333333333000...............................0033333333333300................................0033333333333300.................................00333333333300..................................00444444444400..................................00044444444000...................................004444444400....................................004444444400.....................................0044444400......................................0044444400......................................0004444000.......................................00444400........................................00444400.........................................004400..........................................004400..........................................00000............................................0000............................................0000.............................................00..............................................00.......................................................................' },
    CRY: { pal: ["#14161c", "#b8862b", "#f2c94c", "#1b458f", "#c4122e"], rows: '.....................................................................................................00000000000000000000000000000000000000..........00000000000000000000000000000000000000..........00111111111111111111111111111111111100..........00111111111111111111111111111111111100..........00000000000000000000000000000000000000..........00000022000022000022000022000022000000.............00322333322333322444422444422400................00333333333333334444444444444400................00033333333333334444444444444000.................003333333333333444444444444400..................000000000000000000000000000000...................0000000000000000000000000000....................0000000000000000000000000000....................0000001110011110010001100000.....................00002222202222202000110000......................00002201102001202000110000.......................000200000200120210021000........................000200000221210121220000........................000210000221220012200000.........................0022112020012000210000..........................0012221020012000210000...........................00000000000000000000............................00333333334444444400............................0003333333444444400..............................003333333444444400..............................003333333444444000...............................0033333344444400................................0033333344444400.................................00333334444400..................................00333334444400..................................00033334444000...................................003333444400....................................003333444400.....................................0033344400......................................0033344400......................................0003344000.......................................00334400........................................00334400.........................................003400..........................................003400..........................................00000............................................0000............................................0000.............................................00..............................................00.......................................................................' },
    EVE: { pal: ["#14161c", "#b8862b", "#f2c94c", "#003399", "#ffffff"], rows: '.....................................................................................................00000000000000000000000000000000000000..........00000000000000000000000000000000000000..........00111111111111111111111111111111111100..........00111111111111111111111111111111111100..........00000000000000000000000000000000000000..........00000022000022000022000022000022000000.............00322333322333322333322333322300................00333333333333333333333333334400................00033333333333333333333334444000.................003333333333333333333344444400..................000000000000000000000000000000...................0000000000000000000000000000....................0000000000000000000000000000....................0000001111010001011110000000.....................00000222202100202222100000......................00000200002100202100000000.......................000021100210020211100000........................000022210210020222100000........................000020000221220210000000.........................0002111001220021110000..........................0002222000200022221000...........................00000000000000000000............................00333333344444444400............................0003334444444444400..............................004444444444433300..............................004444444433333000...............................0044444333333300................................0044333333333300.................................00333333333300..................................00333333333300..................................00033333333000...................................003333333300....................................003333333300.....................................0033333300......................................0033333300......................................0003333000.......................................00333300........................................00333300.........................................003300..........................................003300..........................................00000............................................0000............................................0000.............................................00..............................................00.......................................................................' },
    FUL: { pal: ["#14161c", "#b8862b", "#f2c94c", "#000000", "#ffffff"], rows: '.....................................................................................................00000000000000000000000000000000000000..........00000000000000000000000000000000000000..........00111111111111111111111111111111111100..........00111111111111111111111111111111111100..........00000000000000000000000000000000000000..........00000022000022000022000022000022000000.............00322333322333322333322333322300................00333333333333333333333333333300................00044444444444444444444444444000.................004444444444444444444444444400..................000000000000000000000000000000...................0000000000000000000000000000....................0000000000000000000000000000....................0000001111101001101000000000.....................00000122211200111200000000......................00000110001200111200000000.......................000012110120011120000000........................000012220120011120000000........................000011000120021120000000.........................0001100012212112110000..........................0001100002222012220000...........................00000000000000000000............................00444444444444444400............................0004444444444444400..............................004444444444444400..............................003333333333333000...............................0033333333333300................................0033333333333300.................................00333333333300..................................00444444444400..................................00044444444000...................................004444444400....................................004444444400.....................................0044444400......................................0044444400......................................0004444000.......................................00444400........................................00444400.........................................004400..........................................004400..........................................00000............................................0000............................................0000.............................................00..............................................00.......................................................................' },
    HUL: { pal: ["#14161c", "#b8862b", "#f2c94c", "#000000", "#f5a12d"], rows: '.....................................................................................................00000000000000000000000000000000000000..........00000000000000000000000000000000000000..........00111111111111111111111111111111111100..........00111111111111111111111111111111111100..........00000000000000000000000000000000000000..........00000022000022000022000022000022000000.............00322333322333322333322333322300................00333333333333333333333333333300................00044444444444444444444444444000.................004444444444444444444444444400..................000000000000000000000000000000...................0000000000000000000000000000....................0000000000000000000000000000....................0000001000101000101000000000.....................00000200120200120200000000......................00000200120200120200000000.......................000021112020012020000000........................000022222020012020000000........................000020012021012020000000.........................0002001202212202110000..........................0002001201222102221000...........................00000000000000000000............................00444444444444444400............................0004444444444444400..............................004444444444444400..............................003333333333333000...............................0033333333333300................................0033333333333300.................................00333333333300..................................00444444444400..................................00044444444000...................................004444444400....................................004444444400.....................................0044444400......................................0044444400......................................0004444000.......................................00444400........................................00444400.........................................004400..........................................004400..........................................00000............................................0000............................................0000.............................................00..............................................00.......................................................................' },
    IPS: { pal: ["#14161c", "#b8862b", "#f2c94c", "#0044a9", "#ffffff"], rows: '.....................................................................................................00000000000000000000000000000000000000..........00000000000000000000000000000000000000..........00111111111111111111111111111111111100..........00111111111111111111111111111111111100..........00000000000000000000000000000000000000..........00000022000022000022000022000022000000.............00322333322333322444422444422400................00333333333333334444444444444400................00033333333333334444444444444000.................003333333333333444444444444400..................000000000000000000000000000000...................0000000000000000000000000000....................0000000000000000000000000000....................0000000101111100111100000000.....................00000021122221122221000000......................00000021110021110011000000.......................000002111002112111000000........................000002112112102222100000........................000002112111000002100000.........................0000211100001211210000..........................0000211100000222200000...........................00000000000000000000............................00333333334444444400............................0003333333444444400..............................003333333444444400..............................003333333444444000...............................0033333344444400................................0033333344444400.................................00333334444400..................................00333334444400..................................00033334444000...................................003333444400....................................003333444400.....................................0033344400......................................0033344400......................................0003344000.......................................00334400........................................00334400.........................................003400..........................................003400..........................................00000............................................0000............................................0000.............................................00..............................................00.......................................................................' },
    LEE: { pal: ["#14161c", "#f2c94c", "#1d428a", "#ffffff", "#b8862b"], rows: '.....................................................................................................00000000000000000000000000000000000000..........00000000000000000000000000000000000000..........00111111111111111111111111111111111100..........00111111111111111111111111111111111100..........00000000000000000000000000000000000000..........00000011000011000011000011000011000000.............00211222211222211222211222211200................00222222222222222222222222222200................00033333333333333333333333333000.................003333333333333333333333333300..................000000000000000000000000000000...................0000000000000000000000000000....................0000000000000000000000000000....................0000000400044440444440000000.....................00000410001111441114000000......................00000410001400044000000000.......................000041000144404144000000........................000041000111404111000000........................000041000140004400000000.........................0004144014440414440000..........................0004111011114411140000...........................00000000000000000000............................00333333333333333300............................0003333333333333300..............................003333333333333300..............................002222222222222000...............................0022222222222200................................0022222222222200.................................00222222222200..................................00333333333300..................................00033333333000...................................003333333300....................................003333333300.....................................0033333300......................................0033333300......................................0003333000.......................................00333300........................................00333300.........................................003300..........................................003300..........................................00000............................................0000............................................0000.............................................00..............................................00.......................................................................' },
    LIV: { pal: ["#14161c", "#b8862b", "#f2c94c", "#ffffff", "#c8102e"], rows: '.....................................................................................................00000000000000000000000000000000000000..........00000000000000000000000000000000000000..........00111111111111111111111111111111111100..........00111111111111111111111111111111111100..........00000000000000000000000000000000000000..........00000022000022000022000022000022000000.............00322333322333322333322333322300................00333333333333333333333333333300................00044444444444444444444444444000.................004444444444444444444444444400..................000000000000000000000000000000...................0000000000000000000000000000....................0000000000000000000000000000....................0000000010001101001100000000.....................00000002000111200110000000......................00000002000111200110000000.......................000000200011120011000000........................000000200011120011000000........................000000200011122121000000.........................0000021101101221000000..........................0000022211100110000000...........................00000000000000000000............................00444444444444444400............................0004444444444444400..............................004444444444444400..............................003333333333333000...............................0033333333333300................................0033333333333300.................................00333333333300..................................00444444444400..................................00044444444000...................................004444444400....................................004444444400.....................................0044444400......................................0044444400......................................0004444000.......................................00444400........................................00444400.........................................004400..........................................004400..........................................00000............................................0000............................................0000.............................................00..............................................00.......................................................................' },
    MCI: { pal: ["#14161c", "#b8862b", "#f2c94c", "#1c2c5b", "#6cabdd"], rows: '.....................................................................................................00000000000000000000000000000000000000..........00000000000000000000000000000000000000..........00111111111111111111111111111111111100..........00111111111111111111111111111111111100..........00000000000000000000000000000000000000..........00000022000022000022000022000022000000.............00322333322333322333322333322300................00333333333333333333333333333300................00044444444444444444444444444000.................004444444444444444444444444400..................000000000000000000000000000000...................0000000000000000000000000000....................0000000000000000000000000000....................0000001100031031110010000000.....................00000121002202222232300000......................00000122122232201132300000.......................000012122123230003230000........................000011020123230003230000........................000011000123210033230000.........................0001100012322112323000..........................0001100012012221323000...........................00000000000000000000............................00444444444444444400............................0004444444444444400..............................004444444444444400..............................003333333333333000...............................0033333333333300................................0033333333333300.................................00333333333300..................................00444444444400..................................00044444444000...................................004444444400....................................004444444400.....................................0044444400......................................0044444400......................................0004444000.......................................00444400........................................00444400.........................................004400..........................................004400..........................................00000............................................0000............................................0000.............................................00..............................................00.......................................................................' },
    MUN: { pal: ["#14161c", "#f2c94c", "#fbe122", "#da291c", "#b8862b"], rows: '.....................................................................................................00000000000000000000000000000000000000..........00000000000000000000000000000000000000..........00000000000000000000000000000000000000..........00000000000000000000000000000000000000..........00000000000000000000000000000000000000..........00000011000011000011000011000011000000.............00211222211222211222211222211200................00222222222222222222222222222200................00033333333333333333333333333000.................003333333333333333333333333300..................000000000000000000000000000000...................0000000000000000000000000000....................0000000000000000000000000000....................0000400004404004404400400000.....................00011004144100444140014000......................00011141144100444114014000.......................001411414410044411401400........................001401044410044414101400........................000400044410014410111000.........................0040004441141441041100..........................0040004401111041001100...........................00000000000000000000............................00333333333333333300............................0003333333333333300..............................003333333333333300..............................002222222222222000...............................0022222222222200................................0022222222222200.................................00222222222200..................................00333333333300..................................00033333333000...................................003333333300....................................003333333300.....................................0033333300......................................0033333300......................................0003333000.......................................00333300........................................00333300.........................................003300..........................................003300..........................................00000............................................0000............................................0000.............................................00..............................................00.......................................................................' },
    NEW: { pal: ["#14161c", "#b8862b", "#f2c94c", "#ffffff", "#241f20"], rows: '.....................................................................................................00000000000000000000000000000000000000..........00000000000000000000000000000000000000..........00111111111111111111111111111111111100..........00111111111111111111111111111111111100..........00000000000000000000000000000000000000..........00000022000022000022000022000022000000.............00322344422333422433322444322300................00333344443333444433334444333300................00033344443333444433334444333000.................003334444333344443333444433300..................000000000000000000000000000000...................0000000000000000000000000000....................0000000000000000000000000000....................0000114041411114140140140000.....................00022401242222421021021000......................00022201242400021021021000.......................002221124211402102102100........................002121124222102102102100........................000112224240002142142000.........................0010222421114122112200..........................0010122422224411042400...........................00000000000000000000............................00443333444433334400............................0004333344443333400..............................004333344443333400..............................004333344443333000...............................0033334444333300................................0033334444333300.................................00333444433300..................................00333444433300..................................00033444433000...................................003344443300....................................003344443300.....................................0034444300......................................0034444300......................................0004444000.......................................00444400........................................00444400.........................................004400..........................................004400..........................................00000............................................0000............................................0000.............................................00..............................................00.......................................................................' },
    NFO: { pal: ["#14161c", "#b8862b", "#f2c94c", "#dd0000", "#ffffff"], rows: '.....................................................................................................00000000000000000000000000000000000000..........00000000000000000000000000000000000000..........00111111111111111111111111111111111100..........00111111111111111111111111111111111100..........00000000000000000000000000000000000000..........00000022000022000022000022000022000000.............00322333322333322333322333322300................00333333333333333333333333334400................00033333333333333333333334444000.................003333333333333333333344444400..................000000000000000000000000000000...................0000000000000000000000000000....................0000000000000000000000000000....................0000011000101111001110000000.....................00002200120222202222200000......................00002220120200002202200000.......................000222112021100210020000........................000212112022210210020000........................000211222020000210120000.........................0021022202000022122000..........................0021012202000012221000...........................00000000000000000000............................00333333344444444400............................0003334444444444400..............................004444444444433300..............................004444444433333000...............................0044444333333300................................0044333333333300.................................00333333333300..................................00333333333300..................................00033333333000...................................003333333300....................................003333333300.....................................0033333300......................................0033333300......................................0003333000.......................................00333300........................................00333300.........................................003300..........................................003300..........................................00000............................................0000............................................0000.............................................00..............................................00.......................................................................' },
    SUN: { pal: ["#14161c", "#b8862b", "#f2c94c", "#ffffff", "#eb172b"], rows: '.....................................................................................................00000000000000000000000000000000000000..........00000000000000000000000000000000000000..........00111111111111111111111111111111111100..........00111111111111111111111111111111111100..........00000000000000000000000000000000000000..........00000022000022000022000022000022000000.............00322344422333422433322444322300................00333344443333444433334444333300................00033344443333444433334444333000.................003334444333344443333444433300..................000000000000000000000000000000...................0000000000000000000000000000....................0000000000000000000000000000....................0000001110010001011001100000.....................00002222202001202200110000......................00002001102001202210110000.......................000211100200120222011000........................000122220200120212111000........................000000120210120202221000.........................0021112022122020022100..........................0012221012221020012100...........................00000000000000000000............................00443333444433334400............................0004333344443333400..............................004333344443333400..............................004333344443333000...............................0033334444333300................................0033334444333300.................................00333444433300..................................00333444433300..................................00033444433000...................................003344443300....................................003344443300.....................................0034444300......................................0034444300......................................0004444000.......................................00444400........................................00444400.........................................004400..........................................004400..........................................00000............................................0000............................................0000.............................................00..............................................00.......................................................................' },
    TOT: { pal: ["#14161c", "#b8862b", "#f2c94c", "#132257", "#ffffff"], rows: '.....................................................................................................00000000000000000000000000000000000000..........00000000000000000000000000000000000000..........00111111111111111111111111111111111100..........00111111111111111111111111111111111100..........00000000000000000000000000000000000000..........00000022000022000022000022000022000000.............00322333322333322333322333322300................00333333333333333333333333333300................00044444444444444444444444444000.................004444444444444444444444444400..................000000000000000000000000000000...................0000000000000000000000000000....................0000000000000000000000000000....................0000001111001110011110000000.....................00000222202222202222100000......................00000011002202200120000000.......................000001100210020012000000........................000001100210020012000000........................000001100210120012000000.........................0000110022122001200000..........................0000110012221001200000...........................00000000000000000000............................00444444444444444400............................0004444444444444400..............................004444444444444400..............................003333333333333000...............................0033333333333300................................0033333333333300.................................00333333333300..................................00444444444400..................................00044444444000...................................004444444400....................................004444444400.....................................0044444400......................................0044444400......................................0004444000.......................................00444400........................................00444400.........................................004400..........................................004400..........................................00000............................................0000............................................0000.............................................00..............................................00.......................................................................' },
    HRO: { pal: ["#14161c", "#18e0ff", "#ff2bd6", "#2b0b52"], rows: '.....................................................................................................00000000000000000000000000000000000000..........00000000000000000000000000000000000000..........00111111111111111111111111111111111100..........00111111111111111111111111111111111100..........00000000000000000000000000000000000000..........00000022000022000022000022000022000000.............00122111122111122111122111122100................00122222222222222222222222222100................00022222222222222222222222222000.................001233333333333333333333332100..................001223333333333333333333322100...................0022333333333333333333332200....................0012300000000000000000032100....................0002200000000000000000022000.....................00120010101110110001002100......................00122010101000101010122100.......................002201110110011001012200........................001231010100010101012100........................000221010111010100122000.........................0012000000000000002100..........................0012200000000000022100...........................00220000000000002200............................00123333333333332100............................0002233333333332200..............................001233333333332100..............................001223333333322000...............................0022333333332200................................0012333333332100.................................00223333332200..................................00123333332100..................................00022333322000...................................002233332200....................................001233332100.....................................0022332200......................................0012332100......................................0002222000.......................................00222200........................................00122100.........................................002200..........................................001100..........................................00000............................................0000............................................0000.............................................00..............................................00.......................................................................' },
    ICN: { pal: ["#14161c", "#b8862b", "#f2c94c", "#1a1a1a", "#e8c547"], rows: '.....................................................................................................00000000000000000000000000000000000000..........00000000000000000000000000000000000000..........00111111111111111111111111111111111100..........00111111111111111111111111111111111100..........00000000000000000000000000000000000000..........00000022000022000022000022000022000000.............00322333322333322333322333322300................00333333333333333333333333333300................00044444444444444444444444444000.................004444444444444444444444444400..................000000000000000000000000000000...................0000000000000000000000000000....................0000000000000000000000000000....................0000003103111331100110000000.....................00000123422243220011000000......................00000123240113221011000000.......................000012323000322431100000........................000012323000321211100000........................000012321033323422100000.........................0001232211232332210000..........................0001231222132331210000...........................00000000000000000000............................00444444444444444400............................0004444444444444400..............................004444444444444400..............................003333333333333000...............................0033333333333300................................0033333333333300.................................00333333333300..................................00444444444400..................................00044444444000...................................004444444400....................................004444444400.....................................0044444400......................................0044444400......................................0004444000.......................................00444400........................................00444400.........................................004400..........................................004400..........................................00000............................................0000............................................0000.............................................00..............................................00.......................................................................' },
    // Champions League clubs (13–14 Dec, Fredrik OK'd mockups/cl/vimpler-cl.png; tools/badges/set-cl.html)
    RMA: { pal: ["#14161c", "#f2c94c", "#1f2a6b", "#f4f4f2", "#b8862b"], rows: '.....................................................................................................00000000000000000000000000000000000000..........00000000000000000000000000000000000000..........00111111111111111111111111111111111100..........00111111111111111111111111111111111100..........00000000000000000000000000000000000000..........00000011000011000011000011000011000000.............00211222211222211222211222211200................00222222222222222222222222222200................00033333333333333333333333333000.................003333333333333333333333333300..................000000000000000000000000000000...................0000000000000000000000000000....................0000000000000000000000000000....................0000444440440000400040000000.....................00041111441400110041400000......................00044001441141110411140000.......................004400144141141014041000........................004144104401041010041000........................000144144400041011111000.........................0040014440004101444100..........................0040014440004101004100...........................00000000000000000000............................00333333333333333300............................0003333333333333300..............................003333333333333300..............................002222222222222000...............................0022222222222200................................0022222222222200.................................00222222222200..................................00333333333300..................................00033333333000...................................003333333300....................................003333333300.....................................0033333300......................................0033333300......................................0003333000.......................................00333300........................................00333300.........................................003300..........................................003300..........................................00000............................................0000............................................0000.............................................00..............................................00.......................................................................' },
    BAR: { pal: ["#14161c", "#b8862b", "#f2c94c", "#004d98", "#a50044"], rows: '.....................................................................................................00000000000000000000000000000000000000..........00000000000000000000000000000000000000..........00111111111111111111111111111111111100..........00111111111111111111111111111111111100..........00000000000000000000000000000000000000..........00000022000022000022000022000022000000.............00322344422333422433322444322300................00333344443333444433334444333300................00033344443333444433334444333000.................003334444333344443333444433300..................000000000000000000000000000000...................0000000000000000000000000000....................0000000000000000000000000000....................0000011110000100011110000000.....................00002222200121002222200000......................00002100201222102100200000.......................000211110210120210020000........................000222220210020221210000........................000210020222220221220000.........................0021112021112021002000..........................0022221021002021002000...........................00000000000000000000............................00443333444433334400............................0004333344443333400..............................004333344443333400..............................004333344443333000...............................0033334444333300................................0033334444333300.................................00333444433300..................................00333444433300..................................00033444433000...................................003344443300....................................003344443300.....................................0034444300......................................0034444300......................................0004444000.......................................00444400........................................00444400.........................................004400..........................................004400..........................................00000............................................0000............................................0000.............................................00..............................................00.......................................................................' },
    BAY: { pal: ["#14161c", "#b8862b", "#f2c94c", "#f4f4f2", "#dc052d"], rows: '.....................................................................................................00000000000000000000000000000000000000..........00000000000000000000000000000000000000..........00111111111111111111111111111111111100..........00111111111111111111111111111111111100..........00000000000000000000000000000000000000..........00000022000022000022000022000022000000.............00322333322333322333322333322300................00333333333333333333333333333300................00044444444444444444444444444000.................004444444444444444444444444400..................000000000000000000000000000000...................0000000000000000000000000000....................0000000000000000000000000000....................0000011110000100010001100000.....................00002222200121002000110000......................00002001201222102000110000.......................000211110210120210021000........................000222220200120121220000........................000200120222220012200000.........................0021112021112000210000..........................0022221020012000210000...........................00000000000000000000............................00444444444444444400............................0004444444444444400..............................004444444444444400..............................003333333333333000...............................0033333333333300................................0033333333333300.................................00333333333300..................................00444444444400..................................00044444444000...................................004444444400....................................004444444400.....................................0044444400......................................0044444400......................................0004444000.......................................00444400........................................00444400.........................................004400..........................................004400..........................................00000............................................0000............................................0000.............................................00..............................................00.......................................................................' },
    PSG: { pal: ["#14161c", "#f4f4f2", "#f2c94c", "#004170", "#da291c", "#b8862b"], rows: '.....................................................................................................00000000000000000000000000000000000000..........00000000000000000000000000000000000000..........00111111111111111111111111111111111100..........00111111111111111111111111111111111100..........00000000000000000000000000000000000000..........00000022000022000022000022000022000000.............00322333322114422441122333322300................00333333333114444441133333333300................00033333333114444441133333333000.................003333333311444444113333333300..................000000000000000000000000000000...................0000000000000000000000000000....................0000000000000000000000000000....................0000055550005550005550000000.....................00002222202222202222200000......................00002500202500502200500000.......................000250020255500255550000........................000225220522220255220000........................000225550000020250020000.........................0025000025552022552000..........................0025000052225052225000...........................00000000000000000000............................00333114444441133300............................0003311444444113300..............................003311444444113300..............................003311444444113000...............................0031144444411300................................0031144444411300.................................00114444441100..................................00114444441100..................................00014444441000...................................001444444100....................................001444444100.....................................0044444400......................................0044444400......................................0004444000.......................................00444400........................................00444400.........................................004400..........................................004400..........................................00000............................................0000............................................0000.............................................00..............................................00.......................................................................' },
    INT: { pal: ["#14161c", "#b8862b", "#f2c94c", "#0068a8"], rows: '.....................................................................................................00000000000000000000000000000000000000..........00000000000000000000000000000000000000..........00111111111111111111111111111111111100..........00111111111111111111111111111111111100..........00000000000000000000000000000000000000..........00000022000022000022000022000022000000.............00022033322000322300022333022000................00000033330000333300003333000000................00000033330000333300003333000000.................000003333000033330000333300000..................000000000000000000000000000000...................0000000000000000000000000000....................0000000000000000000000000000....................0000000101100010111100000000.....................00000021121002022221000000......................00000021122002001200000000.......................000002112210200120000000........................000002112120200120000000........................000002111122200120000000.........................0000211101220012000000..........................0000211100220012000000...........................00000000000000000000............................00330000333300003300............................0003000033330000300..............................003000033330000300..............................003000033330000000...............................0000003333000000................................0000003333000000.................................00000333300000..................................00000333300000..................................00000333300000...................................000033330000....................................000033330000.....................................0003333000......................................0003333000......................................0003333000.......................................00333300........................................00333300.........................................003300..........................................003300..........................................00000............................................0000............................................0000.............................................00..............................................00.......................................................................' },
    ATM: { pal: ["#14161c", "#1b3d8f", "#f2c94c", "#f4f4f2", "#cb3524", "#b8862b"], rows: '.....................................................................................................00000000000000000000000000000000000000..........00000000000000000000000000000000000000..........00111111111111111111111111111111111100..........00111111111111111111111111111111111100..........00000000000000000000000000000000000000..........00000022000022000022000022000022000000.............00322344422333422433322444322300................00333344443333444433334444333300................00033344443333444433334444333000.................003334444333344443333444433300..................000000000000000000000000000000...................0000000000000000000000000000....................0000000000000000000000000000....................0000000500055550500005500000.....................00000525002222022005250000......................00005222500550022252250000.......................000250520055002522525000........................000200520055002502055000........................000222220055002500055000.........................0025552005500250005500..........................0020052005500250005500...........................00000000000000000000............................00443333444433334400............................0004333344443333400..............................004333344443333400..............................004333344443333000...............................0033334444333300................................0033334444333300.................................00333444433300..................................00333444433300..................................00033444433000...................................003344443300....................................003344443300.....................................0034444300......................................0034444300......................................0004444000.......................................00444400........................................00444400.........................................004400..........................................004400..........................................00000............................................0000............................................0000.............................................00..............................................00.......................................................................' },
    NAP: { pal: ["#14161c", "#b8862b", "#f2c94c", "#12a0d7", "#f4f4f2"], rows: '.....................................................................................................00000000000000000000000000000000000000..........00000000000000000000000000000000000000..........00111111111111111111111111111111111100..........00111111111111111111111111111111111100..........00000000000000000000000000000000000000..........00000022000022000022000022000022000000.............00322333322333322333322333322300................00333333333333333333333333334400................00033333333333333333333334444000.................003333333333333333333344444400..................000000000000000000000000000000...................0000000000000000000000000000....................0000000000000000000000000000....................0000011001100000001111000000.....................00002200110022001222210000......................00002210110222201200110000.......................000222011121021120011000........................000212111120011121121000........................000202221122221121110000.........................0020022112112112000000..........................0020012112001112000000...........................00000000000000000000............................00333333344444444400............................0003334444444444400..............................004444444444433300..............................004444444433333000...............................0044444333333300................................0044333333333300.................................00333333333300..................................00333333333300..................................00033333333000...................................003333333300....................................003333333300.....................................0033333300......................................0033333300......................................0003333000.......................................00333300........................................00333300.........................................003300..........................................003300..........................................00000............................................0000............................................0000.............................................00..............................................00.......................................................................' },
    BVB: { pal: ["#14161c", "#b8862b", "#f2c94c", "#fde100"], rows: '.....................................................................................................00000000000000000000000000000000000000..........00000000000000000000000000000000000000..........00111111111111111111111111111111111100..........00111111111111111111111111111111111100..........00000000000000000000000000000000000000..........00000022000022000022000022000022000000.............00022000022000022000022000022000................00000000000000000000000000000000................00033333333333333333333333333000.................003333333333333333333333333300..................000000000000000000000000000000...................0000000000000000000000000000....................0000000000000000000000000000....................0000011110010001011110000000.....................00002222202100202222200000......................00002100202100202100200000.......................000211110210020211110000........................000222220210020222220000........................000210020221220210020000.........................0021112001220021112000..........................0022221000200022221000...........................00000000000000000000............................00333333333333333300............................0003333333333333300..............................003333333333333300..............................000000000000000000...............................0000000000000000................................0000000000000000.................................00000000000000..................................00333333333300..................................00033333333000...................................003333333300....................................003333333300.....................................0033333300......................................0033333300......................................0003333000.......................................00333300........................................00333300.........................................003300..........................................003300..........................................00000............................................0000............................................0000.............................................00..............................................00.......................................................................' },
    ROM: { pal: ["#14161c", "#b8862b", "#f2c94c", "#f0bc42", "#8e1f2f"], rows: '.....................................................................................................00000000000000000000000000000000000000..........00000000000000000000000000000000000000..........00111111111111111111111111111111111100..........00111111111111111111111111111111111100..........00000000000000000000000000000000000000..........00000022000022000022000022000022000000.............00322333322333322333322333322300................00333333333333333333333333333300................00044444444444444444444444444000.................004444444444444444444444444400..................000000000000000000000000000000...................0000000000000000000000000000....................0000000000000000000000000000....................0000411140011140440004100000.....................00012223412223413400320000......................00011002113412112212220000.......................001100211100211312312000........................001311301100211103012000........................000311211300211100012000.........................0010021121321110001200..........................0010021022230110001200...........................00000000000000000000............................00444444444444444400............................0004444444444444400..............................004444444444444400..............................003333333333333000...............................0033333333333300................................0033333333333300.................................00333333333300..................................00444444444400..................................00044444444000...................................004444444400....................................004444444400.....................................0044444400......................................0044444400......................................0004444000.......................................00444400........................................00444400.........................................004400..........................................004400..........................................00000............................................0000............................................0000.............................................00..............................................00.......................................................................' },
    GAL: { pal: ["#14161c", "#b8862b", "#f2c94c", "#a90432", "#fdb912"], rows: '.....................................................................................................00000000000000000000000000000000000000..........00000000000000000000000000000000000000..........00111111111111111111111111111111111100..........00111111111111111111111111111111111100..........00000000000000000000000000000000000000..........00000022000022000022000022000022000000.............00322333322333322444422444422400................00333333333333334444444444444400................00033333333333334444444444444000.................003333333333333444444444444400..................000000000000000000000000000000...................0000000000000000000000000000....................0000000000000000000000000000....................0000000111000010001000000000.....................00000222220012100200000000......................00000220110122210200000000.......................000020111021012020000000........................000020222020012020000000........................000021012022222020000000.........................0002211202111202110000..........................0001222102001202221000...........................00000000000000000000............................00333333334444444400............................0003333333444444400..............................003333333444444400..............................003333333444444000...............................0033333344444400................................0033333344444400.................................00333334444400..................................00333334444400..................................00033334444000...................................003333444400....................................003333444400.....................................0033344400......................................0033344400......................................0003344000.......................................00334400........................................00334400.........................................003400..........................................003400..........................................00000............................................0000............................................0000.............................................00..............................................00.......................................................................' },
    FEN: { pal: ["#14161c", "#b8862b", "#f2c94c", "#ffed00", "#163962"], rows: '.....................................................................................................00000000000000000000000000000000000000..........00000000000000000000000000000000000000..........00111111111111111111111111111111111100..........00111111111111111111111111111111111100..........00000000000000000000000000000000000000..........00000022000022000022000022000022000000.............00322344422333422433322444322300................00333344443333444433334444333300................00033344443333444433334444333000.................003334444333344443333444433300..................000000000000000000000000000000...................0000000000000000000000000000....................0000000000000000000000000000....................0000001111011110110001000000.....................00001222202222022001200000......................00001200002000022201200000.......................000121100211002221120000........................000122200222102121120000........................000120000200002112220000.........................0012000021110210222000..........................0012000022220210122000...........................00000000000000000000............................00443333444433334400............................0004333344443333400..............................004333344443333400..............................004333344443333000...............................0033334444333300................................0033334444333300.................................00333444433300..................................00333444433300..................................00033444433000...................................003344443300....................................003344443300.....................................0034444300......................................0034444300......................................0004444000.......................................00444400........................................00444400.........................................004400..........................................004400..........................................00000............................................0000............................................0000.............................................00..............................................00.......................................................................' },
    COM: { pal: ["#14161c", "#b8862b", "#f2c94c", "#f4f4f2", "#1b4d9c"], rows: '.....................................................................................................00000000000000000000000000000000000000..........00000000000000000000000000000000000000..........00111111111111111111111111111111111100..........00111111111111111111111111111111111100..........00000000000000000000000000000000000000..........00000022000022000022000022000022000000.............00322333322333322333322333322300................00333333333333333333333333333300................00044444444444444444444444444000.................004444444444444444444444444400..................000000000000000000000000000000...................0000000000000000000000000000....................0000000000000000000000000000....................0000011110011110110000100000.....................00012222112222112100220000......................00012101112112112212220000.......................001100001100211212212000........................001100001100211102012000........................000200001200211100012000.........................0021121121221110001200..........................0022220022220110001200...........................00000000000000000000............................00444444444444444400............................0004444444444444400..............................004444444444444400..............................003333333333333000...............................0033333333333300................................0033333333333300.................................00333333333300..................................00444444444400..................................00044444444000...................................004444444400....................................004444444400.....................................0044444400......................................0044444400......................................0004444000.......................................00444400........................................00444400.........................................004400..........................................004400..........................................00000............................................0000............................................0000.............................................00..............................................00.......................................................................' },
    RBL: { pal: ["#14161c", "#b8862b", "#f2c94c", "#f4f4f2", "#dd0741"], rows: '.....................................................................................................00000000000000000000000000000000000000..........00000000000000000000000000000000000000..........00111111111111111111111111111111111100..........00111111111111111111111111111111111100..........00000000000000000000000000000000000000..........00000022000022000022000022000022000000.............00322333322333322333322333322300................00333333333333333333333333334400................00033333333333333333333334444000.................003333333333333333333344444400..................000000000000000000000000000000...................0000000000000000000000000000....................0000000000000000000000000000....................0000001111001111001000000000.....................00000222220222220200000000......................00000200120200120200000000.......................000020012021111020000000........................000022121022222020000000........................000022122020012020000000.........................0002001202111202110000..........................0002001202222102221000...........................00000000000000000000............................00333333344444444400............................0003334444444444400..............................004444444444433300..............................004444444433333000...............................0044444333333300................................0044333333333300.................................00333333333300..................................00333333333300..................................00033333333000...................................003333333300....................................003333333300.....................................0033333300......................................0033333300......................................0003333000.......................................00333300........................................00333300.........................................003300..........................................003300..........................................00000............................................0000............................................0000.............................................00..............................................00.......................................................................' },
    STU: { pal: ["#14161c", "#b8862b", "#f2c94c", "#e32219", "#f4f4f2"], rows: '.....................................................................................................00000000000000000000000000000000000000..........00000000000000000000000000000000000000..........00111111111111111111111111111111111100..........00111111111111111111111111111111111100..........00000000000000000000000000000000000000..........00000022000022000022000022000022000000.............00322333322333322333322333322300................00333333333333333333333333333300................00044444444444444444444444444000.................004444444444444444444444444400..................000000000000000000000000000000...................0000000000000000000000000000....................0000000000000000000000000000....................0000001111001111010001000000.....................00001222211222202001200000......................00001200110021002001200000.......................000121110002100200120000........................000022221002100200120000........................000000011002100210120000.........................0012112100210022122000..........................0002222000210012221000...........................00000000000000000000............................00444444444444444400............................0004444444444444400..............................004444444444444400..............................003333333333333000...............................0033333333333300................................0033333333333300.................................00333333333300..................................00444444444400..................................00044444444000...................................004444444400....................................004444444400.....................................0044444400......................................0044444400......................................0004444000.......................................00444400........................................00444400.........................................004400..........................................004400..........................................00000............................................0000............................................0000.............................................00..............................................00.......................................................................' },
    SCP: { pal: ["#14161c", "#b8862b", "#f2c94c", "#0a7a3e", "#f4f4f2"], rows: '.....................................................................................................00000000000000000000000000000000000000..........00000000000000000000000000000000000000..........00111111111111111111111111111111111100..........00111111111111111111111111111111111100..........00000000000000000000000000000000000000..........00000022000022000022000022000022000000.............00322333322333322333322333322300................00333333333333333333333333333300................00033333333333333333333333333000.................003333333333333333333333333300..................000000000000000000000000000000...................0000000000000000000000000000....................0000000000000000000000000000....................0000001110001110011110000000.....................00002222202222202222200000......................00002100102200102100200000.......................000211100210000210020000........................000122220210000221220000........................000000020210000221110000.........................0021112022112021000000..........................0012221012221021000000...........................00000000000000000000............................00333333333333333300............................0004444444444444400..............................004444444444444400..............................004444444444444000...............................0033333333333300................................0033333333333300.................................00333333333300..................................00444444444400..................................00044444444000...................................004444444400....................................003333333300.....................................0033333300......................................0033333300......................................0004444000.......................................00444400........................................00444400.........................................003300..........................................003300..........................................00000............................................0000............................................0000.............................................00..............................................00.......................................................................' },
    POR: { pal: ["#14161c", "#b8862b", "#f2c94c", "#f4f4f2", "#1b4f9c"], rows: '.....................................................................................................00000000000000000000000000000000000000..........00000000000000000000000000000000000000..........00111111111111111111111111111111111100..........00111111111111111111111111111111111100..........00000000000000000000000000000000000000..........00000022000022000022000022000022000000.............00322344422333422433322444322300................00333344443333444433334444333300................00033344443333444433334444333000.................003334444333344443333444433300..................000000000000000000000000000000...................0000000000000000000000000000....................0000000000000000000000000000....................0000011110001110011110000000.....................00002222202222202222200000......................00002100202202202100200000.......................000210020210020210020000........................000221220210020221210000........................000221110210120221220000.........................0021000022122021002000..........................0021000012221021002000...........................00000000000000000000............................00443333444433334400............................0004333344443333400..............................004333344443333400..............................004333344443333000...............................0033334444333300................................0033334444333300.................................00333444433300..................................00333444433300..................................00033444433000...................................003344443300....................................003344443300.....................................0034444300......................................0034444300......................................0004444000.......................................00444400........................................00444400.........................................004400..........................................004400..........................................00000............................................0000............................................0000.............................................00..............................................00.......................................................................' },
    BET: { pal: ["#14161c", "#b8862b", "#f2c94c", "#f4f4f2", "#0bb363"], rows: '.....................................................................................................00000000000000000000000000000000000000..........00000000000000000000000000000000000000..........00111111111111111111111111111111111100..........00111111111111111111111111111111111100..........00000000000000000000000000000000000000..........00000022000022000022000022000022000000.............00322344422333422433322444322300................00333344443333444433334444333300................00033344443333444433334444333000.................003334444333344443333444433300..................000000000000000000000000000000...................0000000000000000000000000000....................0000000000000000000000000000....................0000001111001111011110000000.....................00000222220222202222100000......................00000200120200000120000000.......................000021111021100012000000........................000022222022210012000000........................000020012020000012000000.........................0002111202111001200000..........................0002222102222001200000...........................00000000000000000000............................00443333444433334400............................0004333344443333400..............................004333344443333400..............................004333344443333000...............................0033334444333300................................0033334444333300.................................00333444433300..................................00333444433300..................................00033444433000...................................003344443300....................................003344443300.....................................0034444300......................................0034444300......................................0004444000.......................................00444400........................................00444400.........................................004400..........................................004400..........................................00000............................................0000............................................0000.............................................00..............................................00.......................................................................' },
    VIL: { pal: ["#14161c", "#b8862b", "#f2c94c", "#005187", "#ffe667"], rows: '.....................................................................................................00000000000000000000000000000000000000..........00000000000000000000000000000000000000..........00111111111111111111111111111111111100..........00111111111111111111111111111111111100..........00000000000000000000000000000000000000..........00000022000022000022000022000022000000.............00322333322333322333322333322300................00333333333333333333333333333300................00044444444444444444444444444000.................004444444444444444444444444400..................000000000000000000000000000000...................0000000000000000000000000000....................0000000000000000000000000000....................0000000010001010100000000000.....................00000002001202021000000000......................00000002001202021000000000.......................000000200120202100000000........................000000200120202100000000........................000000221220202100000000.........................0000002210020211100000..........................0000000200020222100000...........................00000000000000000000............................00444444444444444400............................0004444444444444400..............................004444444444444400..............................003333333333333000...............................0033333333333300................................0033333333333300.................................00333333333300..................................00444444444400..................................00044444444000...................................004444444400....................................004444444400.....................................0044444400......................................0044444400......................................0004444000.......................................00444400........................................00444400.........................................004400..........................................004400..........................................00000............................................0000............................................0000.............................................00..............................................00.......................................................................' },
    LIL: { pal: ["#14161c", "#b8862b", "#f2c94c", "#e01e13", "#24216a"], rows: '.....................................................................................................00000000000000000000000000000000000000..........00000000000000000000000000000000000000..........00111111111111111111111111111111111100..........00111111111111111111111111111111111100..........00000000000000000000000000000000000000..........00000022000022000022000022000022000000.............00322333322333322444422444422400................00333333333333334444444444444400................00033333333333334444444444444000.................003333333333333444444444444400..................000000000000000000000000000000...................0000000000000000000000000000....................0000000000000000000000000000....................0000000001000101100000000000.....................00000001200021110000000000......................00000001200021110000000000.......................000000120002111000000000........................000000120002111000000000........................000000120002111000000000.........................0000012110211211000000..........................0000012220211222000000...........................00000000000000000000............................00333333334444444400............................0003333333444444400..............................003333333444444400..............................003333333444444000...............................0033333344444400................................0033333344444400.................................00333334444400..................................00333334444400..................................00033334444000...................................003333444400....................................003333444400.....................................0033344400......................................0033344400......................................0003344000.......................................00334400........................................00334400.........................................003400..........................................003400..........................................00000............................................0000............................................0000.............................................00..............................................00.......................................................................' },
    RCL: { pal: ["#14161c", "#b8862b", "#f2c94c", "#e1000f", "#ffd100"], rows: '.....................................................................................................00000000000000000000000000000000000000..........00000000000000000000000000000000000000..........00111111111111111111111111111111111100..........00111111111111111111111111111111111100..........00000000000000000000000000000000000000..........00000022000022000022000022000022000000.............00322333322333322333322333322300................00333333333333333333333333333300................00044444444444444444444444444000.................004444444444444444444444444400..................000000000000000000000000000000...................0000000000000000000000000000....................0000000000000000000000000000....................0000001111000111001000000000.....................00000222220222220200000000......................00000200120220110200000000.......................000020012020000020000000........................000022121020000020000000........................000022122021000020000000.........................0002001202211202110000..........................0002001201222102221000...........................00000000000000000000............................00444444444444444400............................0004444444444444400..............................004444444444444400..............................003333333333333000...............................0033333333333300................................0033333333333300.................................00333333333300..................................00444444444400..................................00044444444000...................................004444444400....................................004444444400.....................................0044444400......................................0044444400......................................0004444000.......................................00444400........................................00444400.........................................004400..........................................004400..........................................00000............................................0000............................................0000.............................................00..............................................00.......................................................................' },
    PSV: { pal: ["#14161c", "#b8862b", "#f2c94c", "#ed1c24", "#f4f4f2"], rows: '.....................................................................................................00000000000000000000000000000000000000..........00000000000000000000000000000000000000..........00111111111111111111111111111111111100..........00111111111111111111111111111111111100..........00000000000000000000000000000000000000..........00000022000022000022000022000022000000.............00322333322333322444422444422400................00333333333333334444444444444400................00033333333333334444444444444000.................003333333333333444444444444400..................000000000000000000000000000000...................0000000000000000000000000000....................0000000000000000000000000000....................0000011110001110010001000000.....................00002222202222202100200000......................00002100202100102100200000.......................000210020211100210020000........................000221220122220210020000........................000221110000020221220000.........................0021000021112001220000..........................0021000012221000200000...........................00000000000000000000............................00333333334444444400............................0003333333444444400..............................003333333444444400..............................003333333444444000...............................0033333344444400................................0033333344444400.................................00333334444400..................................00333334444400..................................00033334444000...................................003333444400....................................003333444400.....................................0033344400......................................0033344400......................................0003344000.......................................00334400........................................00334400.........................................003400..........................................003400..........................................00000............................................0000............................................0000.............................................00..............................................00.......................................................................' },
    FEY: { pal: ["#14161c", "#f2c94c", "#e00000", "#f4f4f2", "#b8862b"], rows: '.....................................................................................................00000000000000000000000000000000000000..........00000000000000000000000000000000000000..........00000000000000000000000000000000000000..........00000000000000000000000000000000000000..........00000000000000000000000000000000000000..........00000011000011000011000011000011000000.............00211222211222211333311333311300................00222222222222223333333333333300................00022222222222223333333333333000.................002222222222222333333333333300..................000000000000000000000000000000...................0000000000000000000000000000....................0000000000000000000000000000....................0000004444044440400004000000.....................00004111101111014004100000......................00004100001000014004100000.......................000414400144001400410000........................000411100111404111140000........................000410000100000411400000.........................0041000014440004400000..........................0041000011110004400000...........................00000000000000000000............................00222222223333333300............................0002222222333333300..............................002222222333333300..............................002222222333333000...............................0022222233333300................................0022222233333300.................................00222223333300..................................00222223333300..................................00022223333000...................................002222333300....................................002222333300.....................................0022233300......................................0022233300......................................0002233000.......................................00223300........................................00223300.........................................002300..........................................002300..........................................00000............................................0000............................................0000.............................................00..............................................00.......................................................................' },
    CLB: { pal: ["#14161c", "#b8862b", "#f2c94c", "#0067b1"], rows: '.....................................................................................................00000000000000000000000000000000000000..........00000000000000000000000000000000000000..........00111111111111111111111111111111111100..........00111111111111111111111111111111111100..........00000000000000000000000000000000000000..........00000022000022000022000022000022000000.............00022033322000322300022333022000................00000033330000333300003333000000................00000033330000333300003333000000.................000003333000033330000333300000..................000000000000000000000000000000...................0000000000000000000000000000....................0000000000000000000000000000....................0000000111001000111110000000.....................00000222220200012222100000......................00000220110200011002100000.......................000020000020001211200000........................000020000020001222210000........................000021000020001100210000.........................0002211202110121121000..........................0001222102221122220000...........................00000000000000000000............................00330000333300003300............................0003000033330000300..............................003000033330000300..............................003000033330000000...............................0000003333000000................................0000003333000000.................................00000333300000..................................00000333300000..................................00000333300000...................................000033330000....................................000033330000.....................................0003333000......................................0003333000......................................0003333000.......................................00333300........................................00333300.........................................003300..........................................003300..........................................00000............................................0000............................................0000.............................................00..............................................00.......................................................................' },
    SHA: { pal: ["#14161c", "#b8862b", "#f2c94c", "#f26c21"], rows: '.....................................................................................................00000000000000000000000000000000000000..........00000000000000000000000000000000000000..........00111111111111111111111111111111111100..........00111111111111111111111111111111111100..........00000000000000000000000000000000000000..........00000022000022000022000022000022000000.............00022000022000022000022000022000................00000000000000000000000000000000................00033333333333333333333333333000.................003333333333333333333333333300..................000000000000000000000000000000...................0000000000000000000000000000....................0000000000000000000000000000....................0000001110010001000100000000.....................00002222202100200121000000......................00002100102100201222100000.......................000211100211120210120000........................000122220222220210020000........................000000020210020222220000.........................0021112021002021112000..........................0012221021002021002000...........................00000000000000000000............................00333333333333333300............................0003333333333333300..............................003333333333333300..............................000000000000000000...............................0000000000000000................................0000000000000000.................................00000000000000..................................00333333333300..................................00033333333000...................................003333333300....................................003333333300.....................................0033333300......................................0033333300......................................0003333000.......................................00333300........................................00333300.........................................003300..........................................003300..........................................00000............................................0000............................................0000.............................................00..............................................00.......................................................................' },
    AEK: { pal: ["#14161c", "#b8862b", "#f2c94c", "#ffd200"], rows: '.....................................................................................................00000000000000000000000000000000000000..........00000000000000000000000000000000000000..........00111111111111111111111111111111111100..........00111111111111111111111111111111111100..........00000000000000000000000000000000000000..........00000022000022000022000022000022000000.............00322333322333322000022000022000................00333333333333330000000000000000................00033333333333330000000000000000.................003333333333333000000000000000..................000000000000000000000000000000...................0000000000000000000000000000....................0000000000000000000000000000....................0000000010001111010010000000.....................00000012100222202102100000......................00000122210200002102100000.......................000021012021100212100000........................000020012022210222100000........................000022222020000211210000.........................0002111202111021021000..........................0002001202222021021000...........................00000000000000000000............................00333333330000000000............................0003333333000000000..............................003333333000000000..............................003333333000000000...............................0033333300000000................................0033333300000000.................................00333330000000..................................00333330000000..................................00033330000000...................................003333000000....................................003333000000.....................................0033300000......................................0033300000......................................0003300000.......................................00330000........................................00330000.........................................003000..........................................003000..........................................00000............................................0000............................................0000.............................................00..............................................00.......................................................................' },
    SLA: { pal: ["#14161c", "#b8862b", "#f2c94c", "#d71920", "#f4f4f2"], rows: '.....................................................................................................00000000000000000000000000000000000000..........00000000000000000000000000000000000000..........00111111111111111111111111111111111100..........00111111111111111111111111111111111100..........00000000000000000000000000000000000000..........00000022000022000022000022000022000000.............00322333322333322444422444422400................00333333333333334444444444444400................00033333333333334444444444444000.................003333333333333444444444444400..................000000000000000000000000000000...................0000000000000000000000000000....................0000000000000000000000000000....................0000000111001000000000000000.....................00000222220200000220000000......................00000200110200002222000000.......................000021110020001201210000........................000012222020001100210000........................000000012020001222210000.........................0002111202110121121000..........................0001222102221110021000...........................00000000000000000000............................00333333334444444400............................0003333333444444400..............................003333333444444400..............................003333333444444000...............................0033333344444400................................0033333344444400.................................00333334444400..................................00333334444400..................................00033334444000...................................003333444400....................................003333444400.....................................0033344400......................................0033344400......................................0003344000.......................................00334400........................................00334400.........................................003400..........................................003400..........................................00000............................................0000............................................0000.............................................00..............................................00.......................................................................' },
    LAS: { pal: ["#14161c", "#b8862b", "#f2c94c", "#f4f4f2"], rows: '.....................................................................................................00000000000000000000000000000000000000..........00000000000000000000000000000000000000..........00111111111111111111111111111111111100..........00111111111111111111111111111111111100..........00000000000000000000000000000000000000..........00000022000022000022000022000022000000.............00322300022333022033322000322300................00333300003333000033330000333300................00033300003333000033330000333000.................003330000333300003333000033300..................000000000000000000000000000000...................0000000000000000000000000000....................0000000000000000000000000000....................0000001000000000011110000000.....................00000200000220012222100000......................00000200002222011001100000.......................000020001201211211100000........................000020001100210222210000........................000020001222210000210000.........................0002110121121121121000..........................0002221110021022220000...........................00000000000000000000............................00003333000033330000............................0000333300003333000..............................000333300003333000..............................000333300003333000...............................0033330000333300................................0033330000333300.................................00333000033300..................................00333000033300..................................00033000033000...................................003300003300....................................003300003300.....................................0030000300......................................0030000300......................................0000000000.......................................00000000........................................00000000.........................................000000..........................................000000..........................................00000............................................0000............................................0000.............................................00..............................................00.......................................................................' },
    SLO: { pal: ["#14161c", "#b8862b", "#f2c94c", "#f4f4f2", "#7fb2e5"], rows: '.....................................................................................................00000000000000000000000000000000000000..........00000000000000000000000000000000000000..........00111111111111111111111111111111111100..........00111111111111111111111111111111111100..........00000000000000000000000000000000000000..........00000022000022000022000022000022000000.............00322344422444422444422444322300................00333334444444444444444443333300................00033334444444444444444443333000.................003333444444444444444444333300..................000000000000000000000000000000...................0000000000000000000000000000....................0000000000000000000000000000....................0000000111001000011110000000.....................00000222220200012222100000......................00000200110200012112100000.......................000021110020001100210000........................000012222020001100210000........................000000012020001200210000.........................0002111202110121221000..........................0001222102221022220000...........................00000000000000000000............................00333444444444433300............................0003334444444433300..............................003334444444433300..............................003334444444433000...............................0033344444433300................................0033344444433300.................................00334444443300..................................00333444433300..................................00033444433000...................................003344443300....................................003344443300.....................................0033443300......................................0033443300......................................0003443000.......................................00333300........................................00333300.........................................003300..........................................003300..........................................00000............................................0000............................................0000.............................................00..............................................00.......................................................................' },
    BOD: { pal: ["#14161c", "#b8862b", "#f2c94c", "#ffd800"], rows: '.....................................................................................................00000000000000000000000000000000000000..........00000000000000000000000000000000000000..........00111111111111111111111111111111111100..........00111111111111111111111111111111111100..........00000000000000000000000000000000000000..........00000022000022000022000022000022000000.............00022033322000322300022333022000................00000033330000333300003333000000................00000033330000333300003333000000.................000003333000033330000333300000..................000000000000000000000000000000...................0000000000000000000000000000....................0000000000000000000000000000....................0000011110001110011110000000.....................00002222202222202222200000......................00002100202202202102200000.......................000211110210020210020000........................000222220210020210020000........................000210020210120210120000.........................0021112022122021122000..........................0022221012221022221000...........................00000000000000000000............................00330000333300003300............................0003000033330000300..............................003000033330000300..............................003000033330000000...............................0000003333000000................................0000003333000000.................................00000333300000..................................00000333300000..................................00000333300000...................................000033330000....................................000033330000.....................................0003333000......................................0003333000......................................0003333000.......................................00333300........................................00333300.........................................003300..........................................003300..........................................00000............................................0000............................................0000.............................................00..............................................00.......................................................................' },
    VIK: { pal: ["#14161c", "#b8862b", "#f2c94c", "#003da5", "#f4f4f2"], rows: '.....................................................................................................00000000000000000000000000000000000000..........00000000000000000000000000000000000000..........00111111111111111111111111111111111100..........00111111111111111111111111111111111100..........00000000000000000000000000000000000000..........00000022000022000022000022000022000000.............00322333322333322444422444422400................00333333333333334444444444444400................00033333333333334444444444444000.................003333333333333444444444444400..................000000000000000000000000000000...................0000000000000000000000000000....................0000000000000000000000000000....................0000000110010110100100000000.....................00000011002111120120000000......................00000011002111120120000000.......................000001100211112110000000........................000001100211112220000000........................000001212211112022000000.........................0000012210111201200000..........................0000001100111201200000...........................00000000000000000000............................00333333334444444400............................0003333333444444400..............................003333333444444400..............................003333333444444000...............................0033333344444400................................0033333344444400.................................00333334444400..................................00333334444400..................................00033334444000...................................003333444400....................................003333444400.....................................0033344400......................................0033344400......................................0003344000.......................................00334400........................................00334400.........................................003400..........................................003400..........................................00000............................................0000............................................0000.............................................00..............................................00.......................................................................' },
    SAB: { pal: ["#14161c", "#b8862b", "#f2c94c", "#1a3d7c", "#f4f4f2"], rows: '.....................................................................................................00000000000000000000000000000000000000..........00000000000000000000000000000000000000..........00111111111111111111111111111111111100..........00111111111111111111111111111111111100..........00000000000000000000000000000000000000..........00000022000022000022000022000022000000.............00322333322333322333322333322300................00333333333333333333333333334400................00033333333333333333333334444000.................003333333333333333333344444400..................000000000000000000000000000000...................0000000000000000000000000000....................0000000000000000000000000000....................0000001110000100011110000000.....................00002222200121002222200000......................00002100101222102100200000.......................000211100210120211110000........................000122220210020222220000........................000000020222220210020000.........................0021112021112021112000..........................0012221021002022221000...........................00000000000000000000............................00333333344444444400............................0003334444444444400..............................004444444444433300..............................004444444433333000...............................0044444333333300................................0044333333333300.................................00333333333300..................................00333333333300..................................00033333333000...................................003333333300....................................003333333300.....................................0033333300......................................0033333300......................................0003333000.......................................00333300........................................00333300.........................................003300..........................................003300..........................................00000............................................0000............................................0000.............................................00..............................................00.......................................................................' },
  };
  const pennantCache = {};
  function pennant(cid, cls, label) {
    const P0 = PENNANT_DATA[cid];
    if (!pennantCache[cid]) {
      const paths = P0.pal.map(() => []);
      for (let y = 0; y < 48; y++) for (let x = 0; x < 48;) {
        const ch = P0.rows[y * 48 + x];
        if (ch === '.') { x++; continue; }
        let n = 1; while (x + n < 48 && P0.rows[y * 48 + x + n] === ch) n++;
        paths[parseInt(ch, 36)].push(`M${x} ${y}h${n}v1h-${n}z`); x += n;
      }
      pennantCache[cid] = paths.map((p, i) => p.length ? `<path d="${p.join('')}" fill="${P0.pal[i]}"/>` : '').join('');
    }
    return `<svg class="badge b24 ${cls}" viewBox="0 0 48 48" shape-rendering="crispEdges" role="img" aria-label="${label}">${pennantCache[cid]}</svg>`;
  }
  const badge = (cid, cls = '') => {
    const img = mediaSrc('clubs', cid);
    if (img) return `<img class="badge ${cls}" src="${img}" alt="${esc(DB.clubs[cid].name)}">`;
    const c = DB.clubs[cid];
    if (PENNANT_DATA[cid]) return pennant(cid, cls, esc(c.name));
    const [pat, e] = CREST[cid] || ['plain', GOLD];
    return shield(c.colors[0], c.colors[1], pat, e, cls, c.name);
  };
  // A manager's own badge: plain shield in the manager colour with a black emblem.
  const mbadge = (m, cls = '') => shield(m.color, m.color, 'plain', 'oklch(0.12 0 0)', cls, m.teamName);

  // Player shirt: 14×14 pixel shirt in the player's real club kit (body, sleeves, collar/hem trim).
  const KIT_OVERRIDE = { ARS: [null, 'oklch(0.97 0 0)', 'oklch(0.97 0 0)'], AVL: [null, '#95BFE5', '#95BFE5'], TOT: ['oklch(0.97 0 0)', 'oklch(0.97 0 0)', '#132257'], FUL: ['oklch(0.97 0 0)', 'oklch(0.97 0 0)', 'oklch(0.12 0 0)'], LEE: ['oklch(0.97 0 0)', 'oklch(0.97 0 0)', '#1D428A'], NEW: ['oklch(0.97 0 0)', 'oklch(0.18 0 0)', 'oklch(0.18 0 0)'], CRY: [null, '#C4122E', '#C4122E'] };
  const kitColors = cid => { const [a, b] = DB.clubs[cid].colors, o = KIT_OVERRIDE[cid] || []; return [o[0] || a, o[1] || a, o[2] || b]; };
  const SHIRT = 'M4 1h2v1h2V1h2v1h2v1h1v3h-2v7H3V6H1V3h1V2h2z', SLEEVES = 'M1 3h1V2h2v4H1zM10 2h2v1h1v3h-3z', TRIM = 'M6 1h2v1H6zM3 12h8v1H3z';
  const shirt = ({ body, sleeve, trim, stroke = 'oklch(0 0 0)', dash = '' }, cls = '', label = '') => `<svg class="kit ${cls}" viewBox="0 0 14 14" shape-rendering="crispEdges" ${label ? `role="img" aria-label="${esc(label)}"` : 'aria-hidden="true"'}><path d="${SHIRT}" fill="${body}" stroke="${stroke}" stroke-width="1"${dash ? ` stroke-dasharray="${dash}"` : ''}/>${sleeve ? `<path d="${SLEEVES}" fill="${sleeve}"/><path d="${TRIM}" fill="${trim}"/>` : ''}</svg>`;
  const playerShirt = (p, cls = '') => { const [body, sleeve, trim] = kitColors(p.club); return shirt({ body, sleeve, trim }, cls, p.name); };
  const colourShirt = (c, cls = '') => shirt({ body: c, sleeve: c, trim: 'oklch(0 0 0 / 0.35)' }, cls);
  const openShirt = (cls = '') => shirt({ body: 'oklch(0 0 0 / 0.25)', stroke: 'oklch(0.97 0 0 / 0.8)', dash: '1 1' }, cls);
  // kit(p, label): shirt with the rating (or a label) above it; used on pitches and bench reels.
  const kit = (p, label, cls = '') => `<span class="pk ${cls}">${label !== undefined && label !== '' ? `<b class="pk-r">${label}</b>` : ''}${playerShirt(p)}</span>`;
  // Line icons (24 grid, stroke 2 ≈ the weight of the 600–700 text beside them). currentColor, so they take the text colour.
  const ICONS = {
    ball: '<circle cx="12" cy="12" r="9"/><path d="M12 7.5l3.8 2.8-1.5 4.4H9.7l-1.5-4.4zM12 3v4.5M20.6 10.3l-4.8 0M17.3 19.4l-3-4.7M6.7 19.4l3-4.7M3.4 10.3l4.8 0"/>',
    cross: '<rect x="3.5" y="3.5" width="17" height="17" rx="4.5"/><path d="M12 8v8M8 12h8"/>',
    check: '<path d="M5 12.5l4.5 4.5L19 7.5"/>',
    tired: '<rect x="3" y="7.5" width="16" height="9" rx="2.5"/><path d="M22 11v2M7 10.5v3"/>',
    swap: '<path d="M4 8h15l-3.5-3.5M20 16H5l3.5 3.5"/>',
    lock: '<rect x="5" y="11" width="14" height="9.5" rx="2.5"/><path d="M8.5 11V8a3.5 3.5 0 0 1 7 0v3"/>',
    warn: '<path d="M12 4l9 16H3z"/><path d="M12 10v4M12 17v.01"/>',
    trophy: '<path d="M8 4h8v5a4 4 0 0 1-8 0zM8 6H4.5c0 2.5 1.5 4 3.8 4.2M16 6h3.5c0 2.5-1.5 4-3.8 4.2M12 13v4M9 20.5h6M10 17h4v3.5h-4z"/>',
    phone: '<rect x="7" y="2.5" width="10" height="19" rx="2.5"/><path d="M11 18.5h2"/>',
    play: '<path d="M8 5.5v13l10-6.5z"/>',
    skip: '<path d="M4.5 6v12l7-6zM12.5 6v12l7-6z"/>',
    spin: '<path d="M4.5 12a7.5 7.5 0 0 1 13-5.1M19.5 12a7.5 7.5 0 0 1-13 5.1M17.5 3v4h-4M6.5 21v-4h4"/>',
    card: '<rect x="5" y="3" width="14" height="18" rx="2.5"/><path d="M9.8 9.5a2.2 2.2 0 1 1 2.9 2.1c-.5.2-.7.6-.7 1.2v.4M12 16.3v.01"/>',
    bolt: '<path d="M13 3L5 13.5h6L10 21l8-10.5h-6z"/>',
    shield: '<path d="M12 3l8 3v5.5c0 5-3.5 8-8 9.5-4.5-1.5-8-4.5-8-9.5V6z"/>',
    home: '<path d="M4 11l8-7 8 7M6 9.5V20h12V9.5"/>',
    eye: '<path d="M2.5 12S6 5.5 12 5.5 21.5 12 21.5 12 18 18.5 12 18.5 2.5 12 2.5 12z"/><circle cx="12" cy="12" r="3"/>',
    pulse: '<path d="M3 12h4l2.5-6 5 12 2.5-6h4"/>',
    split: '<path d="M12 21v-7.5L6 7.5M6 4v3.5h3.5M12 13.5l6-6M18 4v3.5h-3.5"/>',
    dice: '<rect x="4" y="4" width="16" height="16" rx="4"/><path d="M9 9v.01M15 15v.01M12 12v.01M15 9v.01M9 15v.01"/>',
    gift: '<rect x="4" y="9.5" width="16" height="10.5" rx="2"/><path d="M3 9.5h18M12 9.5V20M12 9.5C10.5 5.5 6.5 5 6.5 7.5c0 1.5 2.5 2 5.5 2s5.5-.5 5.5-2C17.5 5 13.5 5.5 12 9.5"/>',
    down: '<path d="M3 7l6 6 4-4 8 8M21 11v6h-6"/>',
    star: '<path d="M12 3.5l2.6 5.4 5.9.8-4.3 4.1 1 5.8L12 16.8l-5.2 2.8 1-5.8-4.3-4.1 5.9-.8z"/>',
    x: '<path d="M6.5 6.5l11 11M17.5 6.5l-11 11"/>',
    arrow: '<path d="M5 12h14M13 6l6 6-6 6"/>',
  };
  const icon = (name, cls = '') => `<svg class="ic ${cls}" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">${ICONS[name]}</svg>`;
  const KIND_ICON = { valg: 'split', sjanse: 'dice', gave: 'gift', uflaks: 'down', relikvie: 'star', vinter: 'swap' };
  const LOG_ICON = { big: 'ball', hattrick: 'ball', injury: 'cross', return: 'check', tired: 'tired', bench: 'swap', relic: 'star', dilemma: 'card', duel: 'bolt', cup: 'trophy' };
  const logLine = (e, wk = false) => `<div class="ev ev-${e.type}">${icon(LOG_ICON[e.type] || 'ball')}<span>${wk ? `<span class="wk">R${e.week + 1}</span>` : ''}${esc(e.text)}</span></div>`;
  // Optional pictures: put data:image URIs here (artifacts block remote images). Anything missing or not a data URI falls back to the drawn crest/portrait, so a picture can never show up broken.
  const MEDIA = { clubs: {}, players: {} };
  const mediaSrc = (kind, id) => { const u = MEDIA[kind][id]; return typeof u === 'string' && u.startsWith('data:image/') ? u : null; };
  // Player picture: an optional data:image photo, else his pixel shirt. Never a broken image.
  const portrait = (p, cls = '') => {
    const img = mediaSrc('players', p.id);
    if (img) return `<img class="portrait ${cls}" src="${img}" alt="${esc(p.name)}">`;
    return `<span class="portrait ${cls}">${playerShirt(p)}</span>`;
  };
  const initials = name => name.split(' ').filter(Boolean).map(w => w[0]).slice(0, 2).join('').toUpperCase();
  // 16×16 sprites (relics, card kinds, event art, awards, trophy). Each sprite carries its own palette.
  const SPR_PAL = {
    k: 'oklch(0 0 0)', y: 'oklch(0.85 0.16 90)', o: 'oklch(0.65 0.14 75)', w: 'oklch(0.98 0 0)', r: 'oklch(0.58 0.21 27)', s: 'oklch(0.82 0.01 250)', b: 'oklch(0.5 0.09 55)',
    g: 'oklch(0.7 0.02 60)', d: 'oklch(0.4 0.01 60)', p: 'oklch(0.88 0.04 85)', v: 'oklch(0.82 0.22 140)', a: 'oklch(0.35 0.02 260)', f: 'oklch(0.75 0.19 55)', c: 'oklch(0.75 0.12 220)', n: 'oklch(0.65 0.2 140)',
    B: 'oklch(0.82 0.12 210)', G: 'oklch(0.75 0 0)', S: 'oklch(0.7 0.1 230)', V: 'oklch(0.88 0.2 130)', Y: 'oklch(0.92 0.2 105)', O: 'oklch(0.45 0.08 60)', U: 'oklch(0.6 0.15 250)', W: 'oklch(0.98 0.05 95)', X: 'oklch(0.85 0.16 90)', m: 'oklch(0.55 0.15 142)', M: 'oklch(0.48 0.14 142)', e: 'oklch(0.55 0.15 35)', E: 'oklch(0.78 0.03 70)',
  };
  const SPRITES = {
    boot: ['................',  '..kkkk..........',  '..kyyk..........',  '..kyyk..........',  '..kyyk..........',  '..kyyykkk.......',  '..kyyyyyykk.....',  '..kyywyyyyykk...',  '..kyyyyyyyyyyk..',  '..kooooooooooook',  '..kkdkkdkkdkkkk.',  '.kkk............',  'kwkwk...........',  'kkwkk...........',  'kwkwk...........',  '.kkk............'],
    baton: ['kkkkkkkkkkkkkkkk',  'kbbbbbbbbbbbbbbk',  'kbmmmmmmmmmmmmbk',  'kbmwwmmmmmmrmrbk',  'kbmwwmmmmmmmrmbk',  'kbmmmymmmmmrmrbk',  'kbmmmmymmmmmmmbk',  'kbmmmmmymmmmmmbk',  'kbwwwwwwywwwwwbk',  'kbmmmmmmmymmmmbk',  'kbmmmwwmmmymmmbk',  'kbmmmwwmmyyymmbk',  'kbmmmmmmmmymmmbk',  'kbmmmmmmmmmmmmbk',  'kbbbbbbbbbbbbbbk',  'kkkkkkkkkkkkkkkk'],
    knife: ['................',  '................',  '................',  '................',  '..........kkk...',  '.cccccc..kwwwk..',  '........kwkkwwk.',  '..cccccckwkkwwk.',  '........kwwwkkk.',  '...ccccc.kwwkk..',  '..........kkk...',  '................',  '................',  'mmmmmmmwmmmmmmmm',  'MMMMMMMwMMMMMMMM',  'mmmmmmmwmmmmmmmm'],
    wall: ['................',  'wwwwwwwwwwwwwwww',  'wg.g.g.g.g.g.g.w',  'w.g.g.g.g.g.g.gw',  'wg.g.g.g.g.g.g.w',  'w.g.g.g.g.g.g.gw',  'weeeEeeeeEeeeeew',  'wEEEEEEEEEEEEEEw',  'weeEeeeeEeeeeEew',  'wEEEEEEEEEEEEEEw',  'weeeeEeeeeEeeeew',  'wEEEEEEEEEEEEEEw',  'weeEeeeeEeeeeEew',  'weeeeeeeeeeeeeew',  'mmmmmmmmmmmmmmmm',  'MMMMMMMMMMMMMMMM'],
    tape: ['.....kkkkk......',  '.....kpppk......',  '.....kpppk......',  '.....kwwwk......',  '.....kwswk......',  '.....kwwwk......',  '.....kpppk......',  '.....kwwwk......',  '.....kwswk......',  '.....kpppk......',  '.....kpppkk.....',  '.....krrrrrkk...',  '.....krrrrrrrk..',  '.....kkkkkkkkk..',  '......k.k.k.k...',  '................'],
    magnet: ['..GG......GG....',  '.GGGG....GGGG...',  '..GG..GG..GG....',  '...f.GGGG..f....',  '..fyf.GG..fyf...',  '...r...f...r....',  '...r..fyf..r....',  'kkkkkkkrkkkkkkkk',  'araUawaraUawaraU',  'aaaaaaaaaaaaaaaa',  'kkkkkkkkkkkkkkkk',  'aUawaraUawaraUaw',  'aaaaaaaaaaaaaaaa',  'kkkkkkkkkkkkkkkk',  'awaraUawaraUawar',  'aaaaaaaaaaaaaaaa'],
    scope: ['....kkkkkk......',  'kkkkkGGGGkkkkk..',  'kbbbbbbbbbbbbk..',  'kbmmmmmmmmmmbk..',  'kbmmmwwwwmmmbk..',  'kbmmmmmmmmmmbk..',  'kbwwwwwwwwwwbk..',  'kbmmmmmmmmmmbk..',  'kbmmmmkkkkkkkkkk',  'kbmmmmkddddkdddk',  'kbmmmmkcccdkccck',  'kbmmmmkcwcdkcwck',  'kbbbbbkcccdkccck',  'kkkkkkkkkkkkkkkk',  '................',  '................'],
    calendar: ['................', '...kk......kk...', '..kwwk....kwwk..', 'kkkkkkkkkkkkkkkk', 'krrrrrrrrrrrrrrk', 'kkkkkkkkkkkkkkkk', 'kwwwwkwwwwkwwwwk', 'kwrrwkwwwwkwrrwk', 'kwrrwkwwwwkwrrwk', 'kwwwwkwwwwkwwwwk', 'kkkkkkkkkkkkkkkk', 'kwwwwkwwwwkwwwwk', 'kwwwwkwrrwkwwwwk', 'kwwwwkwrrwkwwwwk', 'kwwwwkwwwwkwwwwk', 'kkkkkkkkkkkkkkkk'],
    valg: ['................', '..kk........kk..', '.kBBk......kBBk.', '.kBBBk....kBBBk.', '..kBBBk..kBBBk..', '...kBBBkkBBBk...', '....kBBBBBBk....', '.....kBBBBk.....', '......kBBk......', '......kBBk......', '......kBBk......', '......kBBk......', '......kBBk......', '......kkkk......', '................', '................'],
    sjanse: ['................', '..kkkkkkkkkkkk..', '.kwwwwwwwwwwwwk.', '.kwkkwwwwwwkkwk.', '.kwkkwwwwwwkkwk.', '.kwwwwwwwwwwwwk.', '.kwwwwwkkwwwwwk.', '.kwwwwwkkwwwwwk.', '.kwwwwwwwwwwwwk.', '.kwkkwwwwwwkkwk.', '.kwkkwwwwwwkkwk.', '.kwwwwwwwwwwwwk.', '..kkkkkkkkkkkk..', '................', '................', '................'],
    gave: ['....kk....kk....', '...kYYk..kYYk...', '....kYYkkYYk....', '.kkkkkkkkkkkkkk.', '.kVVVVVYYVVVVVk.', '.kVVVVVYYVVVVVk.', '.kkkkkkkkkkkkkk.', '..kVVVVYYVVVVk..', '..kVVVVYYVVVVk..', '..kVVVVYYVVVVk..', '..kVVVVYYVVVVk..', '..kVVVVYYVVVVk..', '..kkkkkkkkkkkk..', '................', '................', '................'],
    uflaks: ['................', '.....kkkkk......', '...kkGGGGGkk....', '..kGGGGGGGGGkkk.', '.kGGGGGGGGGGGGGk', '.kGGGGGGGGGGGGk.', '..kkkkkkkkkkkk..', '...S...S...S....', '..S...S...S.....', '.....S...S...S..', '....S...S...S...', '................', '................', '................', '................', '................'],
    trophy: ['................', '...kkkkkkkkkk...', '.kkkXXWXXXXXkkk.', 'kXXkXXWXXXXXkXXk', 'kXkkXXWXXXXXkkXk', 'kXkkXXXXXXXXXkXk', '.kXkkXXXXXXXkXk.', '..kkkXXXXXXXkk..', '....kkXXXXXkk...', '......kXXXk.....', '......kXXXk.....', '.....kkXXXkk....', '....kOOOOOOOk...', '....kOOOOOOOk...', '...kkkkkkkkkkk..', '................'],
    star: ['.......kk.......', '......kXXk......', '......kXXk......', '.....kXXXXk.....', 'kkkkkkXXXXkkkkkk', 'kXXXXXXWXXXXXXXk', '.kXXXXXXXXXXXXk.', '..kXXXXXXXXXXk..', '...kXXXXXXXXk...', '...kXXXXXXXXk...', '..kXXXXkkXXXXk..', '..kXXXk..kXXXk..', '.kXXk......kXXk.', '.kkk........kkk.', '................', '................'],
    ball: ['.....kkkkkk.....', '...kkwwkkwwkk...', '..kwwwwkkwwwwk..', '.kwwwwwwwwwwwwk.', '.kwwwwwkkwwwwwk.', 'kwwwwwkkkkwwwwwk', 'kkwwwkkkkkkwwwkk', 'kkwwwkkkkkkwwwkk', 'kwwwwwkkkkwwwwwk', 'kwwwwwwwwwwwwwwk', '.kwwwwwwwwwwwwk.', '.kkwwwwwwwwwwkk.', '..kkwwwwwwwwkk..', '...kkwwwwwwkk...', '.....kkkkkk.....', '................'],
    shield: ['.kkkkkkkkkkkkkk.', '.kUUUUUUUUUUUUk.', '.kUwUUUUUUUUUUk.', '.kUwUUUUUUUUUUk.', '.kUUUUUUUUUUUUk.', '.kUUUUUUUUUUUUk.', '.kUUUUUUUUUUUUk.', '.kUUUUUUUUUUUUk.', '..kUUUUUUUUUUk..', '..kUUUUUUUUUUk..', '...kUUUUUUUUk...', '....kUUUUUUk....', '.....kUUUUk.....', '......kkkk......', '................', '................'],
    cross: ['................', '..kkkkkkkkkkkk..', '..kwwwwwwwwwwk..', '..kwwwwrrwwwwk..', '..kwwwwrrwwwwk..', '..kwwrrrrrrwwk..', '..kwwrrrrrrwwk..', '..kwwwwrrwwwwk..', '..kwwwwrrwwwwk..', '..kwwwwwwwwwwk..', '..kkkkkkkkkkkk..', '................', '................', '................', '................', '................'],
  };
  SPRITES.sjelden = ['................', '....kkkkkkkk....', '...kwcUUUUcwk...', '..kwcUUUUUUcwk..', '.kkkkkkkkkkkkkk.', '.kUcUUUUUUUUcUk.', '..kUcUUUUUUcUk..', '...kUcUUUUcUk...', '....kUcUUcUk....', '.....kUccUk.....', '......kUUk......', '.......kk.......', '................', '................', '................', '................'];
  SPRITES.ikon = ['................', '................', '.k.....kk.....k.', 'kXk...kXXk...kXk', 'kXXk.kXXXXk.kXXk', 'kXXXkXXXXXXkXXXk', 'kXXXXXXXXXXXXXXk', 'kXXrXXXwwXXXrXXk', 'kXXXXXXXXXXXXXXk', 'kkkkkkkkkkkkkkkk', 'kOOOOOOOOOOOOOOk', 'kkkkkkkkkkkkkkkk', '................', '................', '................', '................'];
  SPRITES.duell = ['................', '................', '................', 'kkkk.kkkk.kkkkk.', 'krrk.krrkkkwwwkk', 'krrk.krrkkwwkkwk', 'krrkkkrrkkwwkkkk', 'kkrrkrrkkkkwwwkk', '.krrkrrk..kkkwwk', '.kkrrrkk.kkkkwwk', '..krrrk..kwkkwwk', '..kkrkk..kkwwwkk', '...kkk....kkkkk.', '................', '................', '................']; // S redrawn round so it does not read as 5 (13 Dec)
  // 13 Dec: sprites for the eight new relics and the new cards (original pixel art)
  SPRITES.gloves = ['................', '...kk.kk.kk.....', '..kvvkvvkvvk....', '..kvvkvvkvvk....', '..kvvkvvkvvk.kk.', '..kvvkvvkvvkkvvk', '..kvvvvvvvvvkvvk', '..kvvvvvvvvvvvk.', '..kvvvwwwwvvvvk.', '..kvvvwwwwvvvk..', '..kvvvvvvvvvvk..', '...kvvvvvvvvk...', '...kkkkkkkkkk...', '...kaaaaaaaak...', '...kaaaaaaaak...', '...kkkkkkkkkk...'];
  SPRITES.sling = ['................', '..kk........kk..', '.kbbk......kbbk.', '.kbbk......kbbk.', '.kbbkr....rkbbk.', '..kbbkr..rkbbk..', '...kbbkrrkbbk...', '....kbbkkbbk....', '.....kbbbbk.....', '......kbbk......', '......kbbk......', '......kbbk......', '......kbbk......', '......kbbk......', '......kkkk......', '................'];
  SPRITES.academy = ['.kkkkkkkkkkkkkk.', '.kUUUUUUUUUUUUk.', '.kUUUUUyyUUUUUk.', '.kUUUUUyyUUUUUk.', '.kUUyyyyyyyyUUk.', '.kUUUyyyyyyUUUk.', '.kUUUUyyyyUUUUk.', '.kUUUyyUUyyUUUk.', '.kUUyyUUUUyyUUk.', '..kUUUUUUUUUUk..', '..kUUUUUUUUUUk..', '...kUUUUUUUUk...', '....kUUUUUUk....', '.....kUUUUk.....', '......kkkk......', '................'];
  SPRITES.oldguard = ['...kkkk..kkkk...', '...krrk..kwwk...', '....krrkkwwk....', '....krrrwwwk....', '.....krrwwk.....', '.....kkkkkk.....', '....kXXXXXXk....', '...kXXWWXXXXk...', '..kXXWXXXXXXXk..', '..kXXXXXXXXXXk..', '..kXXXXXXXXXXk..', '..kXXXXXXXOXXk..', '...kXXXXXOOXk...', '....kXXXXXXk....', '.....kkkkkk.....', '................'];
  SPRITES.chalk = ['................', '................', '.........kk.....', '.........kwk....', '.kkkkkkkkkwwk...', '.kwwwwwwwwwwwk..', '.kwwwwwwwwwwwwk.', '.kwwwwwwwwwwwk..', '.kkkkkkkkkwwk...', '.........kwk....', '.........kk.....', '................', 'mmmmmmmmmmmmmmmm', 'mwwmmwwmmwwmmwwm', 'MMMMMMMMMMMMMMMM', 'mmmmmmmmmmmmmmmm'];
  SPRITES.scarf = ['................', '..kkkkkkkkkkkk..', '.krrwwrrwwrrwwk.', '.krrwwrrwwrrwwk.', '.kkkkkkkkkkkkkk.', '.krrk......kwwk.', '.kwwk......krrk.', '.kwwk......krrk.', '.krrk......kwwk.', '.krrk......kwwk.', '.kwwk......krrk.', '.kwwk......krrk.', '.kkkk......kkkk.', '.r.r........w.w.', '.r.r........w.w.', '................'];
  SPRITES.horn = ['................', '....kkk.........', '....kGk.........', '...kkkkk........', '..krrrrrk.......', '..krwrrrkkk..kk.', '..krwrrrkyykkyyk', '..krwrrrkyyyyyyk', '..krwrrrkyyyyyyk', '..krwrrrkyykkyyk', '..krrrrrkkk..kk.', '..krrrrrk.......', '..krrrrrk.......', '..kkkkkkk.......', '................', '................'];
  SPRITES.drum = ['................', '.kk..........kk.', '..bk........kb..', '...bk......kb...', '....kkkkkkkk....', '..kkppppppppkk..', '.kppppppppppppk.', '.kkkppppppppkkk.', '.krrkkkkkkkkrrk.', '.krrwrrrrrrwrrk.', '.krrrwrrrrwrrrk.', '.krrrrwrrwrrrrk.', '.krrrrrwwrrrrrk.', '.krrrrrrrrrrrrk.', '..kkkkkkkkkkkk..', '................'];
  SPRITES.mic = ['......kkkk......', '.....kGGGGk.....', '....kGgGgGGk....', '....kGGGGGGk....', '....kGgGgGGk....', '....kGGGGGGk....', '.....kGGGGk.....', '......kkkk......', '.......kk.......', '.......ka.......', '.......ka.......', '.......ka.......', '......kaak......', '.....kaaaak.....', '....kkkkkkkk....', '................'];
  SPRITES.cake = ['.......y........', '.......f........', '......kwk.......', '......kwk.......', '..kkkkkkkkkkkk..', '..kWWWWWWWWWWk..', '..kWpWWpWWWpWk..', '..kppppppppppk..', '..kpprrppprrpk..', '..kppppppppppk..', '..kWWWWWWWWWWk..', '..kppppppppppk..', '..kppppppppppk..', '.kkkkkkkkkkkkkk.', '.kssssssssssssk.', '.kkkkkkkkkkkkkk.'];
  SPRITES.bus = ['................', '..ddd...........', '.dddd...........', '..dd............', 'kkkkkkkkkkkkkkk.', 'kyyyyyyyyyyyyyk.', 'kyccyccyccyccyk.', 'kyccyccyccyccyk.', 'kyyyyyyyyyyyyyk.', 'kyyyyyyyyyyyyyk.', 'kyyyyyyyyyyyyykk', 'kkkkkkkkkkkkkkkk', '..kak.....kak...', '..kkk.....kkk...', '................', '................'];
  SPRITES.redcard = ['................', '....kkkkkkk.....', '....krrrrrk.....', '....krrrrrk.....', '....krrrrrk.....', '....krrrrrk.....', '....krrrrrk.....', '....krrrrrk.....', '...kkkkrrrk.....', '..kpppkkkkk.....', '..kpppppppk.....', '..kpppppppk.....', '...kpppppk......', '....kpppk.......', '....kpppk.......', '....kkkkk.......'];
  SPRITES.chest = ['................', '................', '...kkkkkkkkkk...', '..kbbbbbbbbbbk..', '.kbbbbbbbbbbbbk.', '.kXXXXXXXXXXXXk.', '.kkkkkkkkkkkkkk.', '.kbbbbbkkbbbbbk.', '.kbbbbkXXkbbbbk.', '.kbbbbkXXkbbbbk.', '.kbbbbbkkbbbbbk.', '.kXXXXXXXXXXXXk.', '.kbbbbbbbbbbbbk.', '.kkkkkkkkkkkkkk.', '................', '................'];
  SPRITES.vinter = SPRITES.valg; SPRITES.relikvie = SPRITES.trophy;
  SPRITES.cup = SPRITES.trophy.map(r => r.replace(/X/g, 's').replace(/W/g, 'w')); // silver cup
  SPRITES.climb = ['................', '.......kk.......', '......kVVk......', '.....kVVVVk.....', '....kVVVVVVk....', '...kVVVVVVVVk...', '..kkkkVVVVkkkk..', '.....kVVVVk.....', '.....kVVVVk.....', '.....kVVVVk.....', '.....kVVVVk.....', '.....kVVVVk.....', '.....kVVVVk.....', '.....kkkkkk.....', '................', '................'];
  const spriteCache = {};
  const sprite = (key, cls = '') => {
    if (!spriteCache[key]) {
      const by = {};
      (SPRITES[key] || SPRITES.ball).forEach((row, y) => [...row.slice(0, 16)].forEach((ch, x) => { if (ch !== '.') (by[ch] = by[ch] || []).push(`M${x} ${y}h1v1h-1z`); }));
      spriteCache[key] = Object.entries(by).map(([ch, d]) => `<path d="${d.join('')}" fill="${SPR_PAL[ch]}"/>`).join('');
    }
    return `<svg class="spr ${cls}" viewBox="0 0 16 16" shape-rendering="crispEdges" aria-hidden="true">${spriteCache[key]}</svg>`;
  };
  // Who comes in and who makes way, shown on cards that put a new player in the XI (Fredrik, 13 Dec).
  const swapRow = ({ in: i, out: o }) => `<div class="eswap"><span class="sw in">${kit(P(i), P(i).rating)}<span><small>In</small><b>${esc(abbrName(P(i).name))}</b></span></span>${icon('swap')}<span class="sw out">${kit(P(o), P(o).rating)}<span><small>Makes way</small><b>${esc(abbrName(P(o).name))}</b></span></span></div>`;
  const EVENT_ART = { congested: 'calendar', physio: 'cross', hotstreak: 'star', mystery: 'gave', fanfund: 'gave', boots: 'boot', camp: 'calendar',
    mindgames: 'mic', party: 'cake', penalties: 'ball', storm: 'uflaks', viral: 'star', pitch: 'chalk', bus: 'bus', referee: 'redcard', science: 'cross', loan: 'climb', chest: 'chest' };
  const KIND_COLOR = { valg: 'oklch(0.82 0.12 210)', sjanse: 'oklch(0.8 0.13 310)', gave: 'oklch(0.88 0.2 130)', uflaks: 'oklch(0.65 0.22 27)', relikvie: 'oklch(0.92 0.2 105)', vinter: 'oklch(0.82 0.12 210)', sjelden: 'oklch(0.7 0.16 265)', ikon: 'oklch(0.86 0.16 85)', duell: 'oklch(0.7 0.2 0)' };
  const KIND_HINT = { valg: 'Pick a path', sjanse: 'Roll the dice', gave: 'Something nice', uflaks: 'Make the best of it' };
  // Rarity reel: sprite + colour per tier.
  // One rarity ladder for every wheel and the draft reel; colours live in CSS (--t-common … --t-icon).
  const TIER_LOOK = { common: ['ball', 'var(--t-common)'], uncommon: ['gave', 'var(--t-uncommon)'], rare: ['sjelden', 'var(--t-rare)'], icon: ['ikon', 'var(--t-icon)'] };
  const tierItem = t => `${sprite(TIER_LOOK[t][0])}<span data-tier="${t}" style="color:${TIER_LOOK[t][1]}">${TIERS[t].label}</span>`;
  const TIER_REEL = Object.keys(TIERS).flatMap(t => Array(Math.max(1, Math.round(TIERS[t].weight / 5))).fill(t)); // reel looks like the real odds
  const GROUP_COLOR = { GK: 'oklch(0.88 0 0)', DF: 'oklch(0.72 0.14 250)', MD: 'oklch(0.8 0.13 310)', ATTK: 'oklch(0.72 0.19 45)' }; // no green/red/yellow: those mean good/bad/press

  const LOGO_BALL = `<svg class="lg-ball" aria-hidden="true" viewBox="0 0 16 16" shape-rendering="crispEdges"><rect x="5" y="0" width="1" height="1" fill="#111"/><rect x="6" y="0" width="1" height="1" fill="#111"/><rect x="7" y="0" width="1" height="1" fill="#111"/><rect x="8" y="0" width="1" height="1" fill="#111"/><rect x="9" y="0" width="1" height="1" fill="#111"/><rect x="10" y="0" width="1" height="1" fill="#111"/><rect x="3" y="1" width="1" height="1" fill="#111"/><rect x="4" y="1" width="1" height="1" fill="#111"/><rect x="5" y="1" width="1" height="1" fill="#f6f6f6"/><rect x="6" y="1" width="1" height="1" fill="#f6f6f6"/><rect x="7" y="1" width="1" height="1" fill="#f6f6f6"/><rect x="8" y="1" width="1" height="1" fill="#f6f6f6"/><rect x="9" y="1" width="1" height="1" fill="#f6f6f6"/><rect x="10" y="1" width="1" height="1" fill="#f6f6f6"/><rect x="11" y="1" width="1" height="1" fill="#111"/><rect x="12" y="1" width="1" height="1" fill="#111"/><rect x="2" y="2" width="1" height="1" fill="#111"/><rect x="3" y="2" width="1" height="1" fill="#f6f6f6"/><rect x="4" y="2" width="1" height="1" fill="#f6f6f6"/><rect x="5" y="2" width="1" height="1" fill="#f6f6f6"/><rect x="6" y="2" width="1" height="1" fill="#f6f6f6"/><rect x="7" y="2" width="1" height="1" fill="#2a2a2a"/><rect x="8" y="2" width="1" height="1" fill="#2a2a2a"/><rect x="9" y="2" width="1" height="1" fill="#f6f6f6"/><rect x="10" y="2" width="1" height="1" fill="#f6f6f6"/><rect x="11" y="2" width="1" height="1" fill="#f6f6f6"/><rect x="12" y="2" width="1" height="1" fill="#f6f6f6"/><rect x="13" y="2" width="1" height="1" fill="#111"/><rect x="1" y="3" width="1" height="1" fill="#111"/><rect x="2" y="3" width="1" height="1" fill="#f6f6f6"/><rect x="3" y="3" width="1" height="1" fill="#f6f6f6"/><rect x="4" y="3" width="1" height="1" fill="#f6f6f6"/><rect x="5" y="3" width="1" height="1" fill="#f6f6f6"/><rect x="6" y="3" width="1" height="1" fill="#f6f6f6"/><rect x="7" y="3" width="1" height="1" fill="#2a2a2a"/><rect x="8" y="3" width="1" height="1" fill="#2a2a2a"/><rect x="9" y="3" width="1" height="1" fill="#f6f6f6"/><rect x="10" y="3" width="1" height="1" fill="#f6f6f6"/><rect x="11" y="3" width="1" height="1" fill="#f6f6f6"/><rect x="12" y="3" width="1" height="1" fill="#f6f6f6"/><rect x="13" y="3" width="1" height="1" fill="#f6f6f6"/><rect x="14" y="3" width="1" height="1" fill="#111"/><rect x="1" y="4" width="1" height="1" fill="#111"/><rect x="2" y="4" width="1" height="1" fill="#f6f6f6"/><rect x="3" y="4" width="1" height="1" fill="#f6f6f6"/><rect x="4" y="4" width="1" height="1" fill="#f6f6f6"/><rect x="5" y="4" width="1" height="1" fill="#f6f6f6"/><rect x="6" y="4" width="1" height="1" fill="#f6f6f6"/><rect x="7" y="4" width="1" height="1" fill="#f6f6f6"/><rect x="8" y="4" width="1" height="1" fill="#f6f6f6"/><rect x="9" y="4" width="1" height="1" fill="#f6f6f6"/><rect x="10" y="4" width="1" height="1" fill="#f6f6f6"/><rect x="11" y="4" width="1" height="1" fill="#f6f6f6"/><rect x="12" y="4" width="1" height="1" fill="#f6f6f6"/><rect x="13" y="4" width="1" height="1" fill="#f6f6f6"/><rect x="14" y="4" width="1" height="1" fill="#111"/><rect x="0" y="5" width="1" height="1" fill="#111"/><rect x="1" y="5" width="1" height="1" fill="#f6f6f6"/><rect x="2" y="5" width="1" height="1" fill="#2a2a2a"/><rect x="3" y="5" width="1" height="1" fill="#2a2a2a"/><rect x="4" y="5" width="1" height="1" fill="#f6f6f6"/><rect x="5" y="5" width="1" height="1" fill="#f6f6f6"/><rect x="6" y="5" width="1" height="1" fill="#f6f6f6"/><rect x="7" y="5" width="1" height="1" fill="#2a2a2a"/><rect x="8" y="5" width="1" height="1" fill="#2a2a2a"/><rect x="9" y="5" width="1" height="1" fill="#f6f6f6"/><rect x="10" y="5" width="1" height="1" fill="#f6f6f6"/><rect x="11" y="5" width="1" height="1" fill="#f6f6f6"/><rect x="12" y="5" width="1" height="1" fill="#2a2a2a"/><rect x="13" y="5" width="1" height="1" fill="#2a2a2a"/><rect x="14" y="5" width="1" height="1" fill="#f6f6f6"/><rect x="15" y="5" width="1" height="1" fill="#111"/><rect x="0" y="6" width="1" height="1" fill="#111"/><rect x="1" y="6" width="1" height="1" fill="#f6f6f6"/><rect x="2" y="6" width="1" height="1" fill="#2a2a2a"/><rect x="3" y="6" width="1" height="1" fill="#f6f6f6"/><rect x="4" y="6" width="1" height="1" fill="#f6f6f6"/><rect x="5" y="6" width="1" height="1" fill="#f6f6f6"/><rect x="6" y="6" width="1" height="1" fill="#2a2a2a"/><rect x="7" y="6" width="1" height="1" fill="#2a2a2a"/><rect x="8" y="6" width="1" height="1" fill="#2a2a2a"/><rect x="9" y="6" width="1" height="1" fill="#2a2a2a"/><rect x="10" y="6" width="1" height="1" fill="#f6f6f6"/><rect x="11" y="6" width="1" height="1" fill="#f6f6f6"/><rect x="12" y="6" width="1" height="1" fill="#f6f6f6"/><rect x="13" y="6" width="1" height="1" fill="#2a2a2a"/><rect x="14" y="6" width="1" height="1" fill="#f6f6f6"/><rect x="15" y="6" width="1" height="1" fill="#111"/><rect x="0" y="7" width="1" height="1" fill="#111"/><rect x="1" y="7" width="1" height="1" fill="#f6f6f6"/><rect x="2" y="7" width="1" height="1" fill="#f6f6f6"/><rect x="3" y="7" width="1" height="1" fill="#f6f6f6"/><rect x="4" y="7" width="1" height="1" fill="#f6f6f6"/><rect x="5" y="7" width="1" height="1" fill="#2a2a2a"/><rect x="6" y="7" width="1" height="1" fill="#2a2a2a"/><rect x="7" y="7" width="1" height="1" fill="#2a2a2a"/><rect x="8" y="7" width="1" height="1" fill="#2a2a2a"/><rect x="9" y="7" width="1" height="1" fill="#2a2a2a"/><rect x="10" y="7" width="1" height="1" fill="#2a2a2a"/><rect x="11" y="7" width="1" height="1" fill="#f6f6f6"/><rect x="12" y="7" width="1" height="1" fill="#f6f6f6"/><rect x="13" y="7" width="1" height="1" fill="#f6f6f6"/><rect x="14" y="7" width="1" height="1" fill="#f6f6f6"/><rect x="15" y="7" width="1" height="1" fill="#111"/><rect x="0" y="8" width="1" height="1" fill="#111"/><rect x="1" y="8" width="1" height="1" fill="#f6f6f6"/><rect x="2" y="8" width="1" height="1" fill="#f6f6f6"/><rect x="3" y="8" width="1" height="1" fill="#f6f6f6"/><rect x="4" y="8" width="1" height="1" fill="#f6f6f6"/><rect x="5" y="8" width="1" height="1" fill="#2a2a2a"/><rect x="6" y="8" width="1" height="1" fill="#2a2a2a"/><rect x="7" y="8" width="1" height="1" fill="#2a2a2a"/><rect x="8" y="8" width="1" height="1" fill="#2a2a2a"/><rect x="9" y="8" width="1" height="1" fill="#2a2a2a"/><rect x="10" y="8" width="1" height="1" fill="#2a2a2a"/><rect x="11" y="8" width="1" height="1" fill="#f6f6f6"/><rect x="12" y="8" width="1" height="1" fill="#f6f6f6"/><rect x="13" y="8" width="1" height="1" fill="#f6f6f6"/><rect x="14" y="8" width="1" height="1" fill="#f6f6f6"/><rect x="15" y="8" width="1" height="1" fill="#111"/><rect x="0" y="9" width="1" height="1" fill="#111"/><rect x="1" y="9" width="1" height="1" fill="#f6f6f6"/><rect x="2" y="9" width="1" height="1" fill="#f6f6f6"/><rect x="3" y="9" width="1" height="1" fill="#f6f6f6"/><rect x="4" y="9" width="1" height="1" fill="#f6f6f6"/><rect x="5" y="9" width="1" height="1" fill="#f6f6f6"/><rect x="6" y="9" width="1" height="1" fill="#2a2a2a"/><rect x="7" y="9" width="1" height="1" fill="#2a2a2a"/><rect x="8" y="9" width="1" height="1" fill="#2a2a2a"/><rect x="9" y="9" width="1" height="1" fill="#2a2a2a"/><rect x="10" y="9" width="1" height="1" fill="#f6f6f6"/><rect x="11" y="9" width="1" height="1" fill="#f6f6f6"/><rect x="12" y="9" width="1" height="1" fill="#f6f6f6"/><rect x="13" y="9" width="1" height="1" fill="#f6f6f6"/><rect x="14" y="9" width="1" height="1" fill="#f6f6f6"/><rect x="15" y="9" width="1" height="1" fill="#111"/><rect x="1" y="10" width="1" height="1" fill="#111"/><rect x="2" y="10" width="1" height="1" fill="#f6f6f6"/><rect x="3" y="10" width="1" height="1" fill="#f6f6f6"/><rect x="4" y="10" width="1" height="1" fill="#f6f6f6"/><rect x="5" y="10" width="1" height="1" fill="#f6f6f6"/><rect x="6" y="10" width="1" height="1" fill="#f6f6f6"/><rect x="7" y="10" width="1" height="1" fill="#f6f6f6"/><rect x="8" y="10" width="1" height="1" fill="#f6f6f6"/><rect x="9" y="10" width="1" height="1" fill="#f6f6f6"/><rect x="10" y="10" width="1" height="1" fill="#f6f6f6"/><rect x="11" y="10" width="1" height="1" fill="#f6f6f6"/><rect x="12" y="10" width="1" height="1" fill="#f6f6f6"/><rect x="13" y="10" width="1" height="1" fill="#f6f6f6"/><rect x="14" y="10" width="1" height="1" fill="#111"/><rect x="1" y="11" width="1" height="1" fill="#111"/><rect x="2" y="11" width="1" height="1" fill="#f6f6f6"/><rect x="3" y="11" width="1" height="1" fill="#f6f6f6"/><rect x="4" y="11" width="1" height="1" fill="#2a2a2a"/><rect x="5" y="11" width="1" height="1" fill="#2a2a2a"/><rect x="6" y="11" width="1" height="1" fill="#f6f6f6"/><rect x="7" y="11" width="1" height="1" fill="#f6f6f6"/><rect x="8" y="11" width="1" height="1" fill="#f6f6f6"/><rect x="9" y="11" width="1" height="1" fill="#f6f6f6"/><rect x="10" y="11" width="1" height="1" fill="#2a2a2a"/><rect x="11" y="11" width="1" height="1" fill="#2a2a2a"/><rect x="12" y="11" width="1" height="1" fill="#f6f6f6"/><rect x="13" y="11" width="1" height="1" fill="#f6f6f6"/><rect x="14" y="11" width="1" height="1" fill="#111"/><rect x="2" y="12" width="1" height="1" fill="#111"/><rect x="3" y="12" width="1" height="1" fill="#f6f6f6"/><rect x="4" y="12" width="1" height="1" fill="#f6f6f6"/><rect x="5" y="12" width="1" height="1" fill="#2a2a2a"/><rect x="6" y="12" width="1" height="1" fill="#f6f6f6"/><rect x="7" y="12" width="1" height="1" fill="#f6f6f6"/><rect x="8" y="12" width="1" height="1" fill="#f6f6f6"/><rect x="9" y="12" width="1" height="1" fill="#f6f6f6"/><rect x="10" y="12" width="1" height="1" fill="#2a2a2a"/><rect x="11" y="12" width="1" height="1" fill="#f6f6f6"/><rect x="12" y="12" width="1" height="1" fill="#f6f6f6"/><rect x="13" y="12" width="1" height="1" fill="#111"/><rect x="3" y="13" width="1" height="1" fill="#111"/><rect x="4" y="13" width="1" height="1" fill="#111"/><rect x="5" y="13" width="1" height="1" fill="#f6f6f6"/><rect x="6" y="13" width="1" height="1" fill="#f6f6f6"/><rect x="7" y="13" width="1" height="1" fill="#f6f6f6"/><rect x="8" y="13" width="1" height="1" fill="#f6f6f6"/><rect x="9" y="13" width="1" height="1" fill="#f6f6f6"/><rect x="10" y="13" width="1" height="1" fill="#f6f6f6"/><rect x="11" y="13" width="1" height="1" fill="#111"/><rect x="12" y="13" width="1" height="1" fill="#111"/><rect x="5" y="14" width="1" height="1" fill="#111"/><rect x="6" y="14" width="1" height="1" fill="#111"/><rect x="7" y="14" width="1" height="1" fill="#111"/><rect x="8" y="14" width="1" height="1" fill="#111"/><rect x="9" y="14" width="1" height="1" fill="#111"/><rect x="10" y="14" width="1" height="1" fill="#111"/></svg>`;
  const LOGO_KICK = `<svg class="lg-kick" aria-hidden="true" viewBox="0 0 19 18" shape-rendering="crispEdges"><rect x="13" y="1" width="1" height="1" fill="#f1c27d"/><rect x="13" y="2" width="1" height="1" fill="#f1c27d"/><rect x="13" y="3" width="1" height="1" fill="#f1c27d"/><rect x="14" y="1" width="1" height="1" fill="#f1c27d"/><rect x="14" y="2" width="1" height="1" fill="#f1c27d"/><rect x="14" y="3" width="1" height="1" fill="#f1c27d"/><rect x="15" y="1" width="1" height="1" fill="#f1c27d"/><rect x="15" y="2" width="1" height="1" fill="#f1c27d"/><rect x="15" y="3" width="1" height="1" fill="#f1c27d"/><rect x="13" y="0" width="1" height="1" fill="#3b2a1a"/><rect x="14" y="0" width="1" height="1" fill="#3b2a1a"/><rect x="15" y="0" width="1" height="1" fill="#3b2a1a"/><rect x="16" y="1" width="1" height="1" fill="#3b2a1a"/><rect x="16" y="2" width="1" height="1" fill="#3b2a1a"/><rect x="12" y="4" width="1" height="1" fill="#4aa8ff"/><rect x="12" y="5" width="1" height="1" fill="#4aa8ff"/><rect x="12" y="6" width="1" height="1" fill="#4aa8ff"/><rect x="12" y="7" width="1" height="1" fill="#4aa8ff"/><rect x="12" y="8" width="1" height="1" fill="#4aa8ff"/><rect x="13" y="4" width="1" height="1" fill="#4aa8ff"/><rect x="13" y="5" width="1" height="1" fill="#4aa8ff"/><rect x="13" y="6" width="1" height="1" fill="#4aa8ff"/><rect x="13" y="7" width="1" height="1" fill="#4aa8ff"/><rect x="13" y="8" width="1" height="1" fill="#4aa8ff"/><rect x="14" y="4" width="1" height="1" fill="#4aa8ff"/><rect x="14" y="5" width="1" height="1" fill="#4aa8ff"/><rect x="14" y="6" width="1" height="1" fill="#4aa8ff"/><rect x="14" y="7" width="1" height="1" fill="#4aa8ff"/><rect x="14" y="8" width="1" height="1" fill="#4aa8ff"/><rect x="15" y="5" width="1" height="1" fill="#4aa8ff"/><rect x="15" y="6" width="1" height="1" fill="#4aa8ff"/><rect x="11" y="4" width="1" height="1" fill="#f1c27d"/><rect x="10" y="3" width="1" height="1" fill="#f1c27d"/><rect x="9" y="2" width="1" height="1" fill="#f1c27d"/><rect x="8" y="2" width="1" height="1" fill="#f1c27d"/><rect x="16" y="7" width="1" height="1" fill="#f1c27d"/><rect x="17" y="8" width="1" height="1" fill="#f1c27d"/><rect x="18" y="9" width="1" height="1" fill="#f1c27d"/><rect x="11" y="9" width="1" height="1" fill="#111"/><rect x="11" y="10" width="1" height="1" fill="#111"/><rect x="12" y="9" width="1" height="1" fill="#111"/><rect x="12" y="10" width="1" height="1" fill="#111"/><rect x="13" y="9" width="1" height="1" fill="#111"/><rect x="13" y="10" width="1" height="1" fill="#111"/><rect x="14" y="9" width="1" height="1" fill="#111"/><rect x="14" y="10" width="1" height="1" fill="#111"/><rect x="10" y="9" width="1" height="1" fill="#f1c27d"/><rect x="9" y="9" width="1" height="1" fill="#f1c27d"/><rect x="8" y="9" width="1" height="1" fill="#f1c27d"/><rect x="7" y="9" width="1" height="1" fill="#f1c27d"/><rect x="6" y="9" width="1" height="1" fill="#fff"/><rect x="5" y="9" width="1" height="1" fill="#fff"/><rect x="4" y="9" width="1" height="1" fill="#fff"/><rect x="2" y="8" width="1" height="1" fill="#111"/><rect x="3" y="8" width="1" height="1" fill="#111"/><rect x="2" y="9" width="1" height="1" fill="#111"/><rect x="3" y="9" width="1" height="1" fill="#111"/><rect x="1" y="9" width="1" height="1" fill="#111"/><rect x="13" y="11" width="1" height="1" fill="#f1c27d"/><rect x="13" y="12" width="1" height="1" fill="#f1c27d"/><rect x="14" y="13" width="1" height="1" fill="#f1c27d"/><rect x="14" y="14" width="1" height="1" fill="#f1c27d"/><rect x="14" y="15" width="1" height="1" fill="#fff"/><rect x="15" y="15" width="1" height="1" fill="#fff"/><rect x="14" y="16" width="1" height="1" fill="#111"/><rect x="15" y="16" width="1" height="1" fill="#111"/><rect x="16" y="16" width="1" height="1" fill="#111"/><rect x="0" y="6" width="1" height="1" fill="#f2d649"/><rect x="1" y="5" width="1" height="1" fill="#f2d649"/><rect x="0" y="12" width="1" height="1" fill="#f2d649"/><rect x="1" y="13" width="1" height="1" fill="#f2d649"/><rect x="0" y="9" width="1" height="1" fill="#f2d649"/></svg>`;
  // Logo (Fredrik, 13 Dec): "VOLLEY" in the pixel font + a pixel ball as the O, volleyed in by a pixel player.
  const logo = (big = false) => `<div class="logo${big ? ' big' : ''}" role="img" aria-label="Volleyo"><span class="lg-w">VOLLEY</span><span class="lg-o">${LOGO_BALL}<span class="lg-trail"><i></i><i></i><i></i></span></span>${LOGO_KICK}</div>`;
  // 8-bit stadium: night sky, floodlights, crowd, ad boards and a striped pitch. One SVG behind every screen.
  const STADIUM = `<svg viewBox="0 0 320 200" preserveAspectRatio="xMidYMid slice" shape-rendering="crispEdges" aria-hidden="true"><defs><pattern id="crowd" width="8" height="6" patternUnits="userSpaceOnUse"><rect width="8" height="6" fill="oklch(0.25 0.04 270)"/><rect x="0" y="0" width="1" height="1" fill="oklch(0.65 0.2 27)"/><rect x="2" y="1" width="1" height="1" fill="oklch(0.85 0.06 60)"/><rect x="4" y="0" width="1" height="1" fill="oklch(0.6 0.15 250)"/><rect x="6" y="1" width="1" height="1" fill="oklch(0.92 0.16 100)"/><rect x="1" y="3" width="1" height="1" fill="oklch(0.95 0 0)"/><rect x="3" y="4" width="1" height="1" fill="oklch(0.65 0.2 27)"/><rect x="5" y="3" width="1" height="1" fill="oklch(0.7 0.08 50)"/><rect x="7" y="4" width="1" height="1" fill="oklch(0.6 0.15 250)"/><rect x="0" y="5" width="1" height="1" fill="oklch(0.85 0.06 60)"/><rect x="6" y="5" width="1" height="1" fill="oklch(0.95 0 0)"/></pattern></defs>
    <rect width="320" height="34" fill="oklch(0.2 0.05 270)"/><rect x="18" y="6" width="3" height="40" fill="oklch(0.4 0.02 270)"/><rect x="12" y="2" width="15" height="7" fill="oklch(0.95 0.12 100)"/><rect x="299" y="6" width="3" height="40" fill="oklch(0.4 0.02 270)"/><rect x="293" y="2" width="15" height="7" fill="oklch(0.95 0.12 100)"/>
    <rect x="0" y="28" width="320" height="4" fill="oklch(0.32 0.03 270)"/><rect x="0" y="32" width="320" height="50" fill="url(#crowd)"/><rect x="0" y="82" width="320" height="6" fill="oklch(0.62 0.22 27)"/><rect x="40" y="82" width="40" height="6" fill="oklch(0.95 0 0)"/><rect x="120" y="82" width="40" height="6" fill="oklch(0.6 0.15 250)"/><rect x="200" y="82" width="40" height="6" fill="oklch(0.92 0.16 100)"/><rect x="280" y="82" width="40" height="6" fill="oklch(0.95 0 0)"/>
    <rect x="0" y="88" width="320" height="112" fill="oklch(0.55 0.15 142)"/><rect x="0" y="98" width="320" height="10" fill="oklch(0.5 0.14 142)"/><rect x="0" y="118" width="320" height="10" fill="oklch(0.5 0.14 142)"/><rect x="0" y="138" width="320" height="10" fill="oklch(0.5 0.14 142)"/><rect x="0" y="158" width="320" height="10" fill="oklch(0.5 0.14 142)"/><rect x="0" y="178" width="320" height="10" fill="oklch(0.5 0.14 142)"/>
    <g fill="oklch(0.95 0 0)"><rect x="4" y="92" width="312" height="1"/><rect x="4" y="196" width="312" height="1"/><rect x="4" y="92" width="1" height="105"/><rect x="315" y="92" width="1" height="105"/><rect x="160" y="92" width="1" height="105"/><rect x="4" y="122" width="40" height="1"/><rect x="4" y="166" width="40" height="1"/><rect x="44" y="122" width="1" height="45"/><rect x="276" y="122" width="40" height="1"/><rect x="276" y="166" width="40" height="1"/><rect x="276" y="122" width="1" height="45"/><rect x="146" y="130" width="29" height="1"/><rect x="146" y="164" width="29" height="1"/><rect x="140" y="134" width="1" height="27"/><rect x="180" y="134" width="1" height="27"/></g></svg>`;
  if (typeof document !== 'undefined' && document.body && document.body.insertAdjacentHTML && !document.querySelector('.stadium')) {
    document.body.insertAdjacentHTML('afterbegin', `<div class="stadium" aria-hidden="true">${STADIUM}</div><div class="vignette" aria-hidden="true"></div>`);
  }
  // Shared header: small logo, context chips, and the four steps with the current one in yellow.
  const STEP_OF = { lobby: 0, formations: 1, draft: 2, draftDone: 2, season: 3, dilemmas: 3, final: 3 };
  const ppHeader = (s, chips = '') => `<header class="pph">${logo()}<div class="ctx">${chips}</div><ol class="steps" aria-label="Steps">${['Setup', 'Formations', 'Draft', 'Season'].map((t, i) => `<li class="${STEP_OF[s.phase] === i ? 'on' : ''}"${STEP_OF[s.phase] === i ? ' aria-current="step"' : ''}>${i + 1} ${t}</li>`).join('')}</ol></header>`;
  const youPlace = s => { const hs = humans(s); if (!hs.length || !s.season) return ''; if (s.season.ko && s.season.chunkIdx >= 2) return clPlace(s, hs); const t = Sim.sortedTable(s), pos = m => t.findIndex(r => r.id === m.id) + 1;
    if (hs.length === 1) return `<span class="cx y">You: ${ordinal(pos(hs[0]))}</span>`;
    return `<span class="cx y places">${hs.slice().sort((a, b) => pos(a) - pos(b)).map(m => `<span style="--mc:${m.color}">${esc(m.name)} ${ordinal(pos(m))}</span>`).join('')}</span>`; };
  // Long explanations live behind a small "?" so screens stay short (Fredrik, 13 Dec).
  // Effect line with gains in green and costs in red ("+4 % defence, −2 % attack").
  const fxHtml = t => esc(t).split(/(, | or )/).map(x => (/^\+\d/.test(x) ? `<span class="gup">${x}</span>` : /^[−-]\d/.test(x) ? `<span class="gdn">${x}</span>` : x)).join('');
  const help = (html, label = 'More info') => `<details class="help"><summary aria-label="${label}">?</summary><div class="help-body">${html}</div></details>`;
  const abbrName = n => { const w = n.split(' '); return w.length > 1 ? `${w[0][0]}. ${w.slice(1).join(' ')}` : n; };
  const GROUP_NAME = { GK: 'Goalkeeper', DF: 'Defence', MD: 'Midfield', ATTK: 'Attack' };
  const posChips = p => p.positions.map(x => POS_LABEL[x]).join(' · ');
  const humans = s => s.managers.filter(m => !m.isBot);
  // Block names: PL counts blocks, the Champions League names its stages.
  const blockName = (s, i) => (modeOf(s).blocks ? modeOf(s).blocks[i] : `Block ${i + 1}`);
  const weekChip = s => `<span class="cx">Week ${Math.min(s.season.week, totalWeeks(s))}/${totalWeeks(s)}</span>`;

  // Pitch: pixel shirts in club kit with the rating above and a name tag below. Open slots are dashed shirts;
  // with ghost on (formation draw) every slot shows a shirt in the manager colour, keeper in cyan.
  function pitch(s, m, { mini = false, showOpen = false, fitness = false, ghost = false } = {}) {
    let idx = 0;
    const onPitch = s.season ? xiPids(Sim.lineup(s, m)) : m.slots.filter(x => x.playerId).map(x => x.playerId);
    const mates = clubmates(onPitch), mateBonus = p => { const g = onPitch.includes(p.id) && mates.find(z => z.key === mateKey(p)); return g ? g.bonus : 0; };
    const rows = FORMATIONS[m.formation].map(row => `<div class="prow-f">${row.map(type => {
      const sl = m.slots[idx++];
      const p = sl.playerId && P(sl.playerId);
      const f = p && fitness && s.season ? Sim.fitness(s, p.id).status : 'fit';
      const cls = ['slot', p ? 'filled' : '', !p && showOpen ? 'open' : '', sl.oop ? 'oop' : '', f !== 'fit' ? f : ''].join(' ');
      const mark = f === 'injured' ? icon('cross', 'bad') : f === 'tired' ? icon('tired', 'warnc') : '';
      const mb = p ? mateBonus(p) : 0;
      const hb = p && p.hero ? `<i class="hbon" title="Cult Hero: lifts his line ${CONFIG.heroLine[primaryGroup(p)][0] === 'all' ? `(whole team +${CONFIG.heroLine.GK[1] * 100} %)` : `+${CONFIG.heroLine[primaryGroup(p)][1] * 100} %`}">H</i>` : '';
      const np = p ? nearPen(p, sl.type) : 0;
      const body = p ? kit(p, `${np ? `<span class="nearr" title="${p.rating} in his own role, −${np} here">${p.rating - np}</span>` : p.rating}${mb ? `<i class="mbon" title="Team bonus: ${mb === 1 ? '+1 rating' : `+${mb} rating`}">+${mb}</i>` : ''}${hb}`) : ghost ? `<span class="pk">${colourShirt(type === 'GK' ? 'oklch(0.82 0.12 210)' : m.color)}</span>` : `<span class="pk">${openShirt()}</span>`;
      const tag = p ? mark + esc(abbrName(p.name)) : SLOT_TYPES[type].label;
      const band = p && s.season && s.season.bands && s.season.bands[m.id];
      const bandTag = band && band.captain === p.id ? '<b class="band cap" title="Captain">C</b>' : band && band.star === p.id ? `<b class="band star" title="Star">${sprite('star')}</b>` : '';
      return `<div class="${cls}" data-si="${idx - 1}" title="${p ? esc(p.name) : SLOT_TYPES[type].label}">${bandTag}${body}<span class="slot-name">${tag}</span></div>`;
    }).join('')}</div>`).join('');
    return `<div class="pitch ${mini ? 'mini' : ''}">${rows}</div>`;
  }
  const teamHead = (s, m, extra = '') => `<div class="team-head" style="--mc:${m.color}">${mbadge(m, 'sm')}<b>${esc(m.teamName)}</b>${m.isBot ? '<span class="chip bot">Bot</span>' : ''}<span class="chip">${m.formation}</span>${extra}</div>`;

  /* ----- lobby ----- */
  const defaultBots = () => (local.names.length === 1 ? 1 : 0);
  const botCount = () => Math.max(0, Math.min(8 - local.names.length, local.bots ?? defaultBots()));
  function viewLobby() {
    if (local.joining || Net.isClient()) return viewJoin();
    const host = Net.isHost(), n = host ? Net.names().length : local.names.length, bots = botCount();
    if (local.title && !host) {
      return `<div class="title fade-in">${logo(true)}<p class="tagline">Draft your mates. Sim the season.</p>
        <nav class="menu panel" aria-label="Main menu"><button class="mi on" data-act="toSetup">${PIX_ARROW}New draft</button>
          <button class="mi" data-act="netHost">Host online room</button><button class="mi" data-act="netJoin">Join a room</button>
          <details class="mi-how"><summary class="mi">How it works</summary>${HOW_TO}</details></nav>
        <span class="corner l">v 2026.12</span><span class="corner r">Premier League 26/27</span></div>`;
    }
    const rec = Records.load();
    const recRows = Object.entries(rec).sort((a, b) => b[1].titles - a[1].titles);
    const lg = DB.leagues[local.leagueId];
    return `<div class="lobby fade-in">${ppHeader({ phase: 'lobby' })}
      <div class="setup">
      ${host ? roomPanel() : `<section class="panel tilt-l"><div class="spread"><h2 class="ph o">Managers</h2><span class="muted">${n}/8</span></div>
        ${local.names.map((nm, i) => `<div class="name-row${i === 0 ? ' host' : ''}">${colourShirt(MANAGER_COLORS[i], 'sm')}<input data-input="name" data-idx="${i}" value="${esc(nm)}" placeholder="Manager ${i + 1}" maxlength="16" autocomplete="off" aria-label="Manager ${i + 1} name">${i === 0 ? '<span class="muted host-tag">Host</span>' : ''}${n > 1 ? `<button data-act="removeName" data-idx="${i}" aria-label="Remove manager ${i + 1}">${icon('x')}</button>` : ''}</div>`).join('')}
        ${n < 8 ? '<button class="btn ghost add" data-act="addName">+ Add a friend</button>' : ''}
        ${help(`Everyone plays on this screen. Pass the mouse or the phone when it is your pick.`)}
      </section>`}
      <section class="panel tilt-r"><h2 class="ph l">Bots</h2>
        <div class="stepper"><button class="btn" data-act="bots" data-val="-1" ${bots <= 0 ? 'disabled' : ''} aria-label="Fewer bots">–</button><b>${bots}</b><button class="btn" data-act="bots" data-val="1" ${n + bots >= 8 ? 'disabled' : ''} aria-label="More bots">+</button></div>
        <div class="row seg2"><button class="chip ${local.botStyle === 'smart' ? 'on' : ''}" data-act="botStyle" data-val="smart">Smart</button><button class="chip ${local.botStyle === 'random' ? 'on' : ''}" data-act="botStyle" data-val="random">Random</button></div>
        ${help(`${local.botStyle === 'smart' ? 'Smart bots take the best player who fits.' : 'Random bots take any player who fits.'} The ${local.leagueId === 'CL' ? 'Champions League' : 'league'} always has ${MODES[local.leagueId].size} teams: the ${n + bots} drafted ${n + bots === 1 ? 'team replaces the weakest club' : `teams replace the ${n + bots} weakest clubs`}.${n > 2 ? ` With ${n} human managers sharing the player pool, the top ${CONFIG.topClubCount} clubs play at ${Math.round(topClubFactor(n) * 1000) / 10} % strength.` : ''}${n === 1 && bots === 0 ? ' Solo without bots is handy for a quick draft test.' : ''}`)}
        <h3 class="ph tl-h">Time limit</h3>
        <div class="row seg2"><button class="chip ${!local.timers ? 'on' : ''}" data-act="timers" data-val="off">Off</button><button class="chip ${local.timers ? 'on' : ''}" data-act="timers" data-val="on">On</button></div>
        ${help(local.timers ? `${CONFIG.pickSeconds} seconds per pick and a clock on every card. If time runs out, the safe choice is made for you.` : 'No clock. Take your time to read the cards and pick. Turn it on for quick games.', 'About the time limit')}
      </section>
      <section class="panel tilt-l"><h2 class="ph g">League</h2>
        <label class="league-card">${sprite('ball', 'md')}<span><select data-input="league" aria-label="League">${Object.values(DB.leagues).map(l => `<option value="${l.id}" ${l.id === local.leagueId ? 'selected' : ''}>${esc(l.name)}</option>`).join('')}</select><small class="muted">${esc(lg.season)} season</small></span></label>
        <dl class="kv"><dt>Clubs</dt><dd>${lg.clubIds.length}</dd><dt>Players</dt><dd>${lg.clubIds.reduce((a, c) => a + DB.clubs[c].playerIds.length, 0)}</dd><dt>Draft rounds</dt><dd>${CONFIG.draftRounds}</dd><dt>Match weeks</dt><dd>${local.leagueId === 'CL' ? '8 + knockouts' : 38}</dd></dl>
        ${help(esc(PLAYER_DATA.meta.note), "About the data")}
      </section>
      </div>
      <div class="actions"><button class="btn back" data-act="${host ? 'netLeave' : 'toTitle'}">${host ? 'Close room' : 'Back'}</button><button class="btn primary big" data-act="startGame" ${host && !Net.info().code ? 'disabled' : ''}>${PIX_ARROW}Draw formations</button></div>
      <details class="panel rules"><summary>How it works</summary><ul>
        <li>Everyone gets a random formation. The draft runs over 11 rounds in snake order (1→8, then 8→1).</li>
        <li>Spin the reel, get a club, and pick a player from their squad. With the time limit on you get 15 seconds; if time runs out, the best available player who fits your formation is picked.</li>
        <li>Players already taken are greyed out and locked.</li>
        <li>${local.leagueId === 'CL' ? 'Champions League: your teams replace the weakest of the 36 clubs. 8 league-phase matches, then the top 24 go on to two-leg knockouts and a one-match final.' : 'Your teams replace the weakest clubs, so the league always has 20 teams and 38 rounds split into 6 blocks.'} Clubs play at their normal strength, whoever you draft.</li>
        <li>Between blocks each manager turns over a card: a tough choice, a gamble, a gift or a setback. The same event never comes twice in a season. The fewer of you there are, the longer you get to think.</li>
        <li>After block 3 the winter window opens: three spots in your XI each get a transfer target, and you sign any of them (0–3) for the rest of the season.</li>
        <li>After blocks 2 and 4 you choose a relic that gives your team an identity, such as star striker or counter-attack. Some "?" cards also give relics. Up to ${CONFIG.maxRelics} at a time.</li>
        <li>At the start of the season the bench spins three reels: a centre-back, a midfielder and an attacker. When a starter they can cover gets injured, a bench player comes in by himself at his own rating.</li>
        <li>House rules are up to you: a normal title race, or "worst team wins".</li>
      </ul></details>
      ${recRows.length ? `<div class="panel"><h2 class="ph y">Records on this device</h2><table><tr><th class="l">Manager</th><th>Seasons</th><th>Titles</th><th>Streak</th><th>Best</th><th>Last</th></tr>
        ${recRows.map(([nm, r]) => `<tr><td class="l">${esc(nm)}</td><td>${r.seasons}</td><td>${r.titles}</td><td>${r.bestStreak}</td><td>${r.bestPts} p</td><td>${r.lasts}</td></tr>`).join('')}</table></div>` : ''}
    </div>`;
  }
  // Online room (host): code to share, who is in, and the host's own name.
  function roomPanel() {
    const st = Net.info(), link = st.code ? `${location.origin}${location.pathname}#join=${st.code}` : '';
    return `<section class="panel tilt-l net-room"><div class="spread"><h2 class="ph o">Online room</h2><span class="muted">${st.names.length}/8</span></div>
      ${st.code ? `<div class="room-code" aria-label="Room code">${st.code}</div>
        <input class="room-link" readonly value="${esc(link)}" aria-label="Invite link" onfocus="this.select()">
        <button class="btn wide" data-act="netCopy" data-val="${esc(link)}">${local.copied ? 'Link copied' : 'Copy invite link'}</button>`
        : `<p class="muted">${esc(st.err || st.status || 'Opening a room…')}</p>${st.err ? '<button class="btn wide" data-act="netHost">Try again</button>' : ''}`}
      <div class="name-row host">${colourShirt(MANAGER_COLORS[0], 'sm')}<input data-input="hostName" value="${esc(st.name)}" maxlength="16" autocomplete="off" aria-label="Your name"><span class="muted host-tag">Host</span></div>
      ${st.names.slice(1).map((nm, i) => `<div class="name-row">${colourShirt(MANAGER_COLORS[i + 1], 'sm')}<span class="nr-name">${esc(nm)}</span><button data-act="netKick" data-val="${esc(nm)}" aria-label="Remove ${esc(nm)}">${icon('x')}</button></div>`).join('')}
      ${help('Send the code or the link to your friends. They open the site, press Join a room and type the code. Keep this tab open while you play: the game runs here.')}
    </section>`;
  }
  // Online room (guest): join form, then a waiting room until the host starts.
  function viewJoin() {
    const st = Net.info(), inRoom = Net.isClient() && !st.status && st.names.length;
    const body = inRoom
      ? `<section class="panel net-wait"><h2 class="ph o">Room ${esc(st.code)}</h2>
          <ul class="net-names">${st.names.map((nm, i) => `<li>${colourShirt(MANAGER_COLORS[i], 'sm')}<span>${esc(nm)}${nm === st.name ? ' (you)' : ''}${i === 0 ? ' <span class="muted">host</span>' : ''}</span></li>`).join('')}</ul>
          <p class="muted">Waiting for ${esc(st.names[0])} to start the game.</p>
          <div class="actions"><button class="btn back" data-act="netLeave">Leave</button></div></section>`
      : `<section class="panel net-wait"><h2 class="ph o">Join a room</h2>
          <label class="net-field"><span>Your name</span><input data-input="joinName" value="${esc(local.names[0] || '')}" maxlength="16" autocomplete="off" placeholder="Name"></label>
          <label class="net-field"><span>Room code</span><input data-input="joinCode" class="code-in" value="${esc(local.joinCode)}" maxlength="5" autocomplete="off" autocapitalize="characters" spellcheck="false" placeholder="ABCDE"></label>
          ${st.err ? `<p class="net-err" role="alert">${esc(st.err)}</p>` : st.status ? `<p class="muted">${esc(st.status)}</p>` : ''}
          <div class="actions"><button class="btn back" data-act="netBack">Back</button><button class="btn primary big" data-act="netGo" ${st.status ? 'disabled' : ''}>${PIX_ARROW}Join</button></div></section>`;
    return `<div class="lobby fade-in">${ppHeader({ phase: 'lobby' })}<div class="net-join">${body}</div></div>`;
  }
  const PIX_ARROW = '<svg class="parr" viewBox="0 0 9 11" shape-rendering="crispEdges" aria-hidden="true"><path d="M0 0h2v1h2v1h2v1h2v1h1v3H8v1H6v1H4v1H2v1H0z" fill="currentColor"/></svg>';
  const HOW_TO = `<ul class="howto"><li>Everyone gets a random formation, then an 11-round snake draft.</li><li>Spin the reel, get a club, pick a player within 15 seconds.</li><li>Your teams replace the weakest clubs in a 20-team, 38-round league.</li><li>Between blocks: ? cards, relics after blocks 2 and 4, the winter window after block 3, and a 3-reel bench.</li></ul>`;

  /* ----- formations ----- */
  function viewFormations(s) {
    const order = s.draft.baseOrder.map((id, i) => { const m = managerById(s, id); return `<span class="chip" style="color:${m.color}">${i + 1}. ${esc(m.teamName)}</span>`; }).join(' ');
    return `<div class="fade-in">${ppHeader(s, '<span class="cx">Formation draw</span>')}
      <div class="panel order-panel"><span class="muted">Draft order, round 1</span><div class="row">${order}</div></div>
      <div class="grid fgrid n${s.managers.length}">${s.managers.map((m, i) => `<section class="panel ${i % 2 ? 'tilt-r' : 'tilt-l'}" style="--mc:${m.color}"><div class="spread"><h2 class="ph" style="color:${m.color}">${esc(m.teamName)}</h2>${m.isBot ? '<span class="chip bot">Bot</span>' : ''}</div>
        <div class="reel small"><div class="reel-marker"></div><div class="reel-strip" data-reel="form-${m.id}"></div></div>
        <div class="pitch-wrap" data-pitch="${m.id}">${pitch(s, m, { mini: true, ghost: true })}</div>
        ${m.isBot ? '' : `<button class="btn" style="width:100%;margin-top:8px" data-act="rerollFormation" data-val="${m.id}" ${m.formationRerolls < 1 ? 'disabled' : ''}>${m.formationRerolls < 1 ? 'Reroll used' : `${icon('spin')} Reroll ${m.formationRerolls}/1`}</button>`}</section>`).join('')}</div>
      <div class="actions"><span class="muted">Formations lock when the draft starts.</span><button class="btn primary big" data-act="startDraft">${PIX_ARROW}Start the draft</button></div></div>`;
  }

  /* ----- draft ----- */
  function viewDraft(s) {
    const d = s.draft, m = Draft.current(s), total = Draft.totalPicks(s);
    const view = managerById(s, local.viewTeam) || m;
    const need = [...new Set(openSlots(m).map(sl => SLOT_TYPES[sl.type].label))].join(', ');
    const upcoming = [];
    for (let k = d.pickNo; k < Math.min(total, d.pickNo + 10); k++) {
      const mm = managerById(s, Draft.managerIdForPick(s, k));
      upcoming.push(`<span class="chip ${k === d.pickNo ? 'now' : ''}" style="--mc:${mm.color}">${esc(mm.name)}</span>`);
    }
    const humanPicking = d.stage === 'picking' && !m.isBot;
    let action = '';
    if (d.stage === 'awaitSpin' && !m.isBot) action = `${posFilterRow()}${help(`With a position filter on, the reel keeps going until it lands on a club with free players there.`)}<button class="btn primary big" data-act="spin">${PIX_ARROW}Spin the reel, ${esc(m.name)}</button>`;
    if (d.notice) action = `<p class="warn">${esc(d.notice)}</p>` + action;
    const filled = view.slots.filter(sl => sl.playerId).length;
    // A bot's pick stays visible while the next reel spins, so you can follow what the others take.
    const last = d.picks[d.picks.length - 1], lastM = last && managerById(s, last.managerId), lp = last && P(last.playerId);
    const reveal = last && lastM.isBot && (d.stage === 'awaitSpin' || d.stage === 'spinning') && !Controller.isFast()
      ? `<div class="reveal panel" style="--mc:${lastM.color}">${kit(lp, lp.rating)}<div class="rv-txt"><small class="muted">Pick ${d.picks.length}</small><b><span style="color:${lastM.color}">${esc(lastM.name)} took</span> ${esc(lp.name)}</b><small class="muted">${esc(DB.clubs[lp.club].name)} · ${posChips(lp)}</small></div></div>` : '';
    const skip = m.isBot && humans(s).length && !Controller.isFast() ? `<button class="btn skip" data-act="skipBots">${icon('skip')} Skip to my turn</button>` : '';
    const me = (Net.started() && managerById(s, Net.me())) || (m.isBot ? humans(s)[0] : m), meNeed = [...new Set(openSlots(me).map(sl => SLOT_TYPES[sl.type].label))].join(' ');
    const mobChips = `<button class="cx mob team-btn" data-act="toggleTeam" aria-expanded="${!!local.showTeam}">${colourShirt(me.color)}Team ${me.slots.filter(sl => sl.playerId).length}/11</button>${meNeed ? `<span class="cx mob need">Need: ${meNeed}</span>` : ''}`;
    const ticker = d.picks.slice(-3).reverse().map(pk => { const p = P(pk.playerId), mm = managerById(s, pk.managerId); return `<span><span style="color:${mm.color}">${esc(mm.name)} took</span> ${esc(abbrName(p.name))} (${p.rating})${pk.auto ? ' auto' : ''}</span>`; }).join('<span class="sep">/</span>');
    return `<div class="fade-in draft">${ppHeader(s, `<span class="cx b">Round ${Draft.round(s)}/11</span><span class="cx">Pick ${d.pickNo + 1}/${total}</span>${humanPicking && s.settings.timers ? `<span class="cx y timer-chip"><span class="timer-text" id="timerText" data-fmt="clock">0:15</span></span>` : ''}${mobChips}`)}
      <div class="order">${upcoming.join('')}</div>
      <div class="draft-grid"><section class="draft-main">
        ${reveal}
        ${humanPicking ? '' : `<div class="turn panel" style="--c:${m.color}"><div style="flex:1"><b style="color:${m.color}">${esc(m.teamName)}</b> ${m.isBot ? `<span class="muted">${Controller.isFast() ? 'skipping …' : d.stage === 'picking' ? 'is picking …' : 'is spinning …'}</span>` : 'to pick'}<div class="muted small">${m.formation}<span class="mhide"> · Needs: ${need}</span>${m.isBot ? '' : ` · New club: ${m.clubRerolls}/1`}</div></div>${skip}</div>`}
        <div class="reel panel"><div class="reel-marker"></div><div class="reel-strip" data-reel="club"></div></div>
        ${action}
        ${squadView(s, m)}
      </section>
      ${local.showTeam ? '<div class="backdrop mob" data-act="toggleTeam"></div>' : ''}
      <aside class="panel tilt-l teampanel ${local.showTeam ? 'open' : ''}" style="--mc:${view.color}">
        <button class="btn mob closeteam" data-act="toggleTeam">Close</button>
        <div class="spread"><h2 class="ph" style="color:${view.color}">${esc(view.teamName)}</h2><span class="muted">${view.formation} · ${filled}/11</span></div>
        <select data-input="viewTeam" aria-label="Show team"><option value="">Picking now</option>${s.managers.map(x => `<option value="${x.id}" ${x.id === local.viewTeam ? 'selected' : ''}>${esc(x.teamName)}</option>`).join('')}</select>
        ${pitch(s, view, { showOpen: true })}
        ${view === m && !m.isBot ? `<p class="muted small">Needs: ${need || 'nothing'}</p>` : ''}
      </aside></div>
      <div class="ticker panel"><b class="y">Latest</b>${ticker || '<span class="muted">No picks yet.</span>'}</div></div>`;
  }

  const posGroupArg = () => (local.pos === 'ALL' ? null : local.pos);
  const posFilterRow = () => `<div class="row poschips" role="group" aria-label="Position filter">${['ALL', ...Object.keys(POS_GROUPS)].map(g => `<button class="chip ${local.pos === g ? 'on' : ''}" data-act="pos" data-val="${g}">${g === 'ALL' ? 'All' : g}</button>`).join('')}</div>`;
  function squadView(s, m) {
    const d = s.draft;
    if (d.stage !== 'picking') return `<div class="empty panel">${d.stage === 'spinning' ? 'The reel is spinning …' : m.isBot ? `${esc(m.name)} is spinning …` : 'Spin the reel to draw a club.'}</div>`;
    const club = DB.clubs[d.clubId];
    const anyFit = Draft.fittingAvailable(s, m, club.id).length > 0;
    const ids = clubPids(s, club.id).slice().sort((a, b) => P(b).rating - P(a).rating);
    const g = posGroupArg();
    const shown = (local.filter === 'fit' && anyFit ? ids.filter(id => fitsAnyOpen(m, P(id)) || nearOpen(m, P(id))) : ids).filter(id => inGroup(P(id), g));
    const noneInGroup = g && !Draft.available(s, club.id, g).length;
    const grouped = local.sort === 'pos';
    // Phones show one position group at a time; start on the first group with a free player who fits.
    if (local.mgSpin !== d.spinToken) { local.mgSpin = d.spinToken; local.mgroup = ['ATTK', 'MD', 'DF', 'GK'].find(gk => ids.some(id => primaryGroup(P(id)) === gk && !d.drafted[id] && fitsAnyOpen(m, P(id)))) || 'ATTK'; }
    const gfree = gk => ids.filter(id => primaryGroup(P(id)) === gk && !d.drafted[id]).length;
    const mtabs = grouped && !g ? `<div class="mtabs mob" role="tablist">${Object.keys(POS_GROUPS).map(gk => `<button role="tab" class="${local.mgroup === gk ? 'on' : ''}" style="--g:${GROUP_COLOR[gk]}" data-act="mgroup" data-val="${gk}" aria-selected="${local.mgroup === gk}">${gk} <small>${gfree(gk)}</small></button>`).join('')}</div>` : '';
    // Row: big rating, name, position tag in the group colour. Taken rows are dimmed; 86+ rows get a yellow border.
    const card = (id, k) => {
      const p = P(id), owner = d.drafted[id] && managerById(s, d.drafted[id]);
      const fits = fitsAnyOpen(m, p), near = !fits && !owner && !m.isBot ? nearOpen(m, p) : null;
      const pickable = !m.isBot && !owner && Draft.canPick(s, m, id);
      const cls = ['pcard prow', owner ? 'locked' : '', (fits || near) && !owner ? 'fits' : '', near ? 'near' : '', pickable ? 'pickable' : '', !owner && !pickable && !m.isBot ? 'nofit' : '', p.rating >= 86 && !owner ? 'star' : ''].join(' ');
      const act = pickable ? `data-act="pick" data-pid="${id}" aria-label="Pick ${esc(p.name)}, rating ${p.rating}"` : 'disabled';
      const grp = primaryGroup(p);
      return `<button class="${cls}" style="--i:${Math.min(k, 8)}" ${act}><span class="pr"${near ? ` title="${p.rating} in his own role"` : ''}>${near ? p.rating - near.pen : p.rating}</span><span class="pinfo"><b>${esc(abbrName(p.name))}</b><small>${p.age} yrs${p.era ? ` · ${p.era}` : ''}${owner ? ` · ${icon('lock')}${esc(owner.name)}` : near ? ` · <span class="nearfx">as ${SLOT_TYPES[near.slot.type].label} −${near.pen}</span>` : !fits && !m.isBot ? ' · no fit' : !m.isBot && onlyWBWinger(m, p) ? ` · as ${openSlots(m).find(sl => fitsSlot(p, sl.type)).type}` : ''}</small></span><span class="ptag" style="--g:${GROUP_COLOR[grp]}">${POS_LABEL[p.positions[0]]}</span>${!owner && !m.isBot ? mateGain(m.slots.filter(sl => sl.playerId).map(sl => sl.playerId), p) : ''}</button>`;
    };
    // Entrance only when a new club lands, not on every filter tap (frequency of use).
    const enter = local.enteredSpin !== d.spinToken ? 'enter' : '';
    local.enteredSpin = d.spinToken;
    const list = grouped
      ? `<div class="pgroups ${enter}">${Object.keys(POS_GROUPS).filter(gk => !g || gk === g).map(gk => { const ps = g ? shown : shown.filter(id => primaryGroup(P(id)) === gk); return `<div class="pgroup panel${!g && local.mgroup !== gk ? ' mhide' : ''}" style="--g:${GROUP_COLOR[gk]}"><div class="pg-head"><span class="pg-label">${gk} · ${GROUP_NAME[gk]}</span><span class="muted">${ps.length}</span></div><div class="plist">${ps.map(card).join('') || '<div class="muted pg-none">None left</div>'}</div></div>`; }).join('')}</div>`
      : `<div class="plist two ${enter}">${shown.map(card).join('') || '<div class="empty panel">No players to show.</div>'}</div>`;
    const reroll = m.isBot ? '' : `<button class="btn newclub" data-act="rerollClub" ${m.clubRerolls < 1 ? 'disabled' : ''}>New club ${m.clubRerolls}/1</button>`;
    const free = clubPids(s, club.id).filter(id => !d.drafted[id]), best = Math.max(0, ...free.map(id => P(id).rating));
    return `<div class="panel clubpanel"><div class="clubhead">${badge(club.id, 'lg')}<div class="clubhead-txt"><h1 class="ph w">${esc(club.name)}</h1><span class="muted">Best ${best} · ${free.length} players free</span>${club.confidence === 'lav' ? ` <small class="warn">${icon('warn')} uncertain data</small>` : ''}</div>${reroll}</div>
      ${!anyFit && !m.isBot ? '<p class="warn">No free player here fits your formation. You can pick anyone, but he will play out of position.</p>' : ''}
      ${m.isBot ? '' : `<div class="tools">${posFilterRow()}<div class="row">${anyFit ? `<button class="chip ${local.filter === 'fit' ? 'on' : ''}" data-act="filter" data-val="fit">Fits</button><button class="chip ${local.filter === 'all' ? 'on' : ''}" data-act="filter" data-val="all">Whole squad</button>` : ''}<div class="seg" role="group" aria-label="Sort">${[['pos', 'Position'], ['rating', 'Rating']].map(([k, l]) => `<button class="${local.sort === k ? 'on' : ''}" data-act="sort" data-val="${k}" aria-pressed="${local.sort === k}">${l}</button>`).join('')}</div><span class="muted small hint">Click to pick</span></div></div>`}</div>
      ${m.isBot ? '' : mateBar(m.slots.filter(sl => sl.playerId).map(sl => sl.playerId), 'Team bonus')}
      ${noneInGroup ? '' : mtabs}
      ${noneInGroup ? `<div class="empty panel">${esc(club.name)} have no ${POS_GROUPS[g].plural} left.<br><button class="btn" style="margin-top:10px" data-act="pos" data-val="ALL">Show all</button></div>`
        : list}`;
  }

  // Reel juice (Fredrik, 13 Dec: "satisfying to spin and open"): the marker ticks as each cell passes,
  // and the landing bursts in the tier colour. More particles the rarer it is. Off with reduced motion.
  const calm = () => window.matchMedia('(prefers-reduced-motion: reduce)').matches;
  function reelTicks(strip, center, endsAt) {
    const mk = strip.parentElement.querySelector('.reel-marker');
    if (!mk || calm()) return;
    let last = null;
    const step = () => {
      if (!strip.isConnected || Date.now() > endsAt) return;
      const x = new DOMMatrixReadOnly(getComputedStyle(strip).transform).m41;
      const i = Math.floor((center - x) / REEL_W);
      if (last !== null && i !== last) { mk.classList.remove('tick'); void mk.offsetWidth; mk.classList.add('tick'); }
      last = i;
      requestAnimationFrame(step);
    };
    requestAnimationFrame(step);
  }
  const TIER_RANK = { common: 0, uncommon: 1, rare: 2, icon: 3, hero: 3, bad: 0 };
  function landedTier(it) {
    const rt = it.querySelector('.rtier');
    if (rt) return (rt.className.match(/rtier-(icon|rare|uncommon|common|hero)/) || [])[1] || 'common';
    return it.querySelector('[data-tier]')?.dataset.tier || 'common';
  }
  function celebrate(reel, it) {
    if (!reel || calm()) return;
    const t = landedTier(it), rank = TIER_RANK[t] ?? 0;
    const col = t === 'hero' ? '#ff2bd6' : t === 'bad' ? 'var(--bad)' : (TIER_LOOK[t] || TIER_LOOK.common)[1];
    const box = it.getBoundingClientRect();
    const b = document.createElement('div');
    b.className = `burst b${rank}`;
    b.style.cssText = `left:${box.left + box.width / 2}px;top:${box.top + box.height / 2}px;--k:${col}`;
    const n = [0, 6, 10, 16][rank];
    let html = '<i class="ring"></i>';
    for (let i = 0; i < n; i++) {
      const a = (i / n) * Math.PI * 2 + Math.random() * 0.5, d = 40 + Math.random() * (30 + rank * 18);
      html += `<i class="px" style="--dx:${Math.round(Math.cos(a) * d)}px;--dy:${Math.round(Math.sin(a) * d)}px;--s:${4 + (i % 3) * 2}px;--t:${420 + Math.round(Math.random() * 260)}ms${t === 'hero' && i % 2 ? ';--k:#18e0ff' : ''}"></i>`;
    }
    b.innerHTML = html;
    document.body.appendChild(b);
    setTimeout(() => b.remove(), 1000);
    if (rank >= 2) { reel.classList.remove('jolt', 'big'); void reel.offsetWidth; reel.classList.add('jolt'); if (rank >= 3) reel.classList.add('big'); }
  }
  // Prize reveal (Fredrik, 13 Dec: "pop toward the screen, spin, confetti by how good it is"): a card flies out of
  // the reel at the viewer, flips once and settles; confetti scales with the tier. Click or 2.2 s closes it.
  // Several winners queue up so one reveal is staged at a time.
  const REVEAL_N = { common: 14, uncommon: 26, rare: 44, icon: 80 };
  const revealQ = [];
  function prizeReveal(x) {
    if (calm()) return;
    revealQ.push(x); if (revealQ.length === 1) showReveal();
  }
  function showReveal() {
    const x = revealQ[0]; if (!x) return;
    const col = x.tier === 'bad' ? 'var(--bad)' : (TIER_LOOK[x.tier] || TIER_LOOK.common)[1], n = REVEAL_N[x.tier] || 14;
    const ov = document.createElement('div');
    ov.className = `rv-ov rv-${x.tier}`; ov.style.setProperty('--k', col);
    let conf = '';
    for (let i = 0; i < n; i++) {
      const a = Math.random() * Math.PI * 2, d = 120 + Math.random() * (160 + n * 4);
      conf += `<i style="--dx:${Math.round(Math.cos(a) * d)}px;--dy:${Math.round(Math.sin(a) * d)}px;--s:${6 + (i % 3) * 3}px;--t:${700 + Math.round(Math.random() * 600)}ms;--r:${Math.round(Math.random() * 720 - 360)}deg${i % 4 === 0 ? ';--k:var(--y)' : i % 4 === 1 ? ';--k:oklch(0.95 0 0)' : ''}"></i>`;
    }
    const rain = x.tier === 'icon' ? Array.from({ length: 40 }, (_, i) => `<b style="left:${Math.round(Math.random() * 100)}%;--t:${1400 + Math.round(Math.random() * 900)}ms;--dl:${Math.round(Math.random() * 600)}ms;--s:${6 + (i % 3) * 3}px${i % 3 === 0 ? ';--k:var(--y)' : ''}"></b>`).join('') : '';
    ov.innerHTML = `<div class="rv-rain">${rain}</div><div class="rv-conf">${conf}</div><div class="rv-card"><span class="rv-tier">${esc(x.tierLabel)}</span>${sprite(x.sprite, 'xl')}<b class="ph">${esc(x.title)}</b><span class="fx">${esc(x.fx)}</span>${x.who ? `<span class="muted small">${x.who}</span>` : ''}</div>`;
    const close = () => { if (!ov.isConnected) return; ov.classList.add('out'); setTimeout(() => { ov.remove(); revealQ.shift(); showReveal(); }, 220); };
    ov.addEventListener('click', close);
    document.body.appendChild(ov);
    setTimeout(close, x.tier === 'icon' ? 2800 : 2200);
  }
  // Reel: UI-only strip of badges. The target club comes from gameState.
  // Generic horizontal slot reel (UI only). One spin = key + token; the landing value comes from gameState.
  const REEL_W = 92, REEL_TARGET = 46;
  function runReel(key, token, pool, target, toHtml, { animate, ms, onLand }) {
    const strip = document.querySelector(`[data-reel="${key}"]`);
    if (!strip) return;
    let r = local.reels[key];
    if (!r || r.token !== token) {
      const items = Array.from({ length: REEL_TARGET + 6 }, () => pool[Math.floor(Math.random() * pool.length)]);
      if (target != null) items[REEL_TARGET] = target;
      r = local.reels[key] = { token, items, jitter: (Math.random() - 0.5) * REEL_W * 0.6, endsAt: null };
    }
    const landed = r.endsAt !== null && Date.now() >= r.endsAt;
    strip.innerHTML = r.items.map((v, i) => `<div class="reel-item ${i === REEL_TARGET && landed ? 'landed' : ''}">${toHtml(v)}</div>`).join('');
    const center = strip.parentElement.clientWidth / 2;
    const startX = center - REEL_W * 2.5, finalX = center - (REEL_TARGET * REEL_W + REEL_W / 2 + r.jitter);
    strip.style.transition = 'none';
    const now = Date.now(), fresh = animate && r.endsAt === null;
    if (fresh) { r.endsAt = now + ms; r.ms = ms; r.wind = calm() || ms < 600 ? 0 : 130; } // wind = anticipation pull-back
    if (animate && now < r.endsAt) {
      // A re-render mid-spin (e.g. a solo game's next dispatch) gets a fresh strip: resume the spin where it is
      // with a negative transition delay instead of jumping to the end (Fredrik, 13 Dec: duel reel "did not spin").
      const run = r.ms - r.wind, elapsed = r.ms - (r.endsAt - now) - r.wind;
      strip.style.transform = `translateX(${startX}px)`;
      strip.getBoundingClientRect(); // commit start position
      const go = delay => {
        strip.style.transition = `transform ${run}ms cubic-bezier(0.12, 0.8, 0.18, 1) ${-Math.max(0, delay)}ms`;
        strip.style.transform = `translateX(${finalX}px)`;
      };
      if (fresh && r.wind) {
        strip.style.transition = `transform ${r.wind}ms cubic-bezier(0.3, 0, 0.6, 1)`;
        strip.style.transform = `translateX(${startX + 26}px)`;
        setTimeout(() => { if (strip.isConnected) go(0); }, r.wind);
      } else go(elapsed);
      reelTicks(strip, center, r.endsAt);
      setTimeout(() => {
        if (!strip.isConnected) return;
        const it = strip.children[REEL_TARGET];
        it.classList.add('landed');
        celebrate(strip.parentElement, it);
        if (onLand) onLand();
      }, r.endsAt - now);
    } else strip.style.transform = `translateX(${r.endsAt !== null ? finalX : startX}px)`;
  }
  // Reel cell colour = the best player still free at the club (the "Best NN" under it), on the
  // same rarity ladder as every other wheel: Common grey, Uncommon green, Rare blue, Icon gold (Fredrik, 13 Dec:
  // the old fit-based colours looked random). Cells where nothing fits your open slots are dimmed.
  const reelTier = r => (r >= 86 ? 'icon' : r >= 83 ? 'rare' : r >= 80 ? 'uncommon' : 'common');
  const clubReelItem = (s, m, cache = {}) => cid => {
    if (!(cid in cache)) {
      if (cid === 'HRO') cache[cid] = { cls: 'hero', sub: `${Draft.available(s, 'HRO').length} heroes` };
      else {
        const free = Draft.available(s, cid).map(id => P(id).rating).sort((a, b) => b - a);
        const fits = Draft.fittingAvailable(s, m, cid).length > 0;
        cache[cid] = { cls: reelTier(free[0] || 0) + (fits ? '' : ' nofit'), sub: free.length ? (fits ? `Best ${free[0]}` : 'No fit') : 'Empty' };
      }
    }
    const t = cache[cid];
    return `<div class="rtier rtier-${t.cls}">${badge(cid)}<span>${DB.clubs[cid].short}</span><small>${t.sub}</small></div>`;
  };
  function setupReels(s) {
    if (s.phase === 'draft') {
      const d = s.draft;
      runReel('club', d.spinToken, leagueClubIds(s).concat('HRO'), d.clubId, clubReelItem(s, Draft.current(s)), { animate: d.stage === 'spinning' || d.stage === 'picking', ms: Controller.isFast() && Draft.current(s).isBot ? CONFIG.fastBotMs[0] : d.spinMs });
    }
    if (s.phase === 'season' && s.season.stage === 'ready') {
      humans(s).forEach(m => {
        const b = s.season.bench[m.id];
        b.pids.forEach((pid, i) => runReel(`bench-${m.id}-${i}`, b.token, Bench.pool(s, BENCH_GROUPS[i]).concat(pid), pid, benchItem, { animate: true, ms: 1500 + i * 300 }));
      });
    }
    if (s.phase === 'dilemmas' && document.querySelector('.slotcv')) mountSlots(s, s.dilemma.current);
    if (s.phase === 'dilemmas' && s.dilemma.duelNight) {
      const dn = s.dilemma.duelNight;
      Object.keys(dn).filter(id => !managerById(s, id).isBot).forEach((id, i) => runReel(`duel-${id}-${s.season.chunkIdx}`, dn, DUEL_REEL, dn[id].tier, duelTierItem, { animate: true, ms: 1800 + i * 400,
        onLand: () => { const m = managerById(s, id), pr = DUEL_PRIZES[dn[id].key]; prizeReveal({ tier: dn[id].tier, tierLabel: DUEL_TIER_LABEL[dn[id].tier], sprite: TIER_LOOK[dn[id].tier][0], title: pr.label, fx: pr.fx, who: `<b style="color:${m.color}">${esc(m.teamName)}</b> · duel prize` }); } }));
    }
    if (s.phase === 'dilemmas' && s.dilemma.cupNight) {
      const cn = s.dilemma.cupNight;
      if (cn.prizes) humans(s).filter(m => cn.prizes[m.id]).forEach((m, i) => runReel(`cup-${m.id}-${cn.round}`, cn, PRIZE_REEL, cn.prizes[m.id], prizeItem, { animate: true, ms: 1600 + i * 300,
        onLand: () => { const k = cn.prizes[m.id], pr = CUP_PRIZES[k]; prizeReveal({ tier: pr.tier, tierLabel: pr.tier[0].toUpperCase() + pr.tier.slice(1), sprite: PRIZE_LOOK[k], title: pr.label, fx: pr.fx, who: `<b style="color:${m.color}">${esc(m.teamName)}</b> · cup prize` }); } }));
    }
    if (s.phase === 'formations') {
      s.managers.forEach(m => runReel(`form-${m.id}`, m.formationSpin, Object.keys(FORMATIONS), m.formation, f => `<b style="font-size:16px">${f}</b>`, {
        animate: true, ms: CONFIG.formationReelMs,
        onLand: () => document.querySelector(`[data-pitch="${m.id}"]`)?.classList.add('shown'),
      }));
      s.managers.forEach(m => { const r = local.reels[`form-${m.id}`]; if (r && Date.now() >= r.endsAt) document.querySelector(`[data-pitch="${m.id}"]`)?.classList.add('shown'); });
    }
  }

  /* ----- draft done ----- */
  function viewDraftDone(s) {
    const ovr = m => m.slots.reduce((sum, sl) => sum + P(sl.playerId).rating * posFactor(P(sl.playerId), sl.type), 0) / m.slots.length;
    const ranked = s.managers.slice().sort((a, b) => ovr(b) - ovr(a));
    return `<div class="fade-in">${ppHeader(s, '<span class="cx y">Draft complete</span>')}
      <div class="grid fgrid">${ranked.map((m, i) => `<section class="panel ${i % 2 ? 'tilt-r' : 'tilt-l'}" style="--mc:${m.color}">${teamHead(s, m, `<span class="chip">#${i + 1}</span> ${rt(ovr(m))}`)}${pitch(s, m, { mini: true })}</section>`).join('')}</div>
      <div class="actions">${help(`The number by each team is the average of its starting XI, adjusted for players out of position.`)}<button class="btn primary big" data-act="startSeason">${PIX_ARROW}Start the season</button></div></div>`;
  }

  /* ----- season ----- */
  function table(s) {
    const hs = humans(s).map(m => m.id), prev = s.season.prevPos;
    // Places gained or lost since the start of the last block played.
    const move = (id, pos) => { const d = prev && prev[id] ? prev[id] - pos : 0; return d ? `<span class="mv ${d > 0 ? 'up' : 'down'}">${d > 0 ? '▲' : '▼'}${Math.abs(d)}</span>` : ''; };
    return `<div class="tscroll"><table class="ltable"><tr><th>#</th><th class="l">Team</th><th>P</th><th>W</th><th>D</th><th>L</th><th>GD</th><th>Pts</th><th class="l">Form</th></tr>
      ${Sim.sortedTable(s).map((t, i) => {
        const club = isClub(t.id), gd = t.gf - t.ga;
        const zone = s.season.ko ? ` zone ${i < 8 ? 'z-top' : i < 24 ? 'z-po' : 'z-out'}${i === 8 || i === 24 ? ' cut' : ''}` : '';
        return `<tr class="${hs.includes(t.id) ? 'me' : ''}${club ? '' : ' mgr'}${zone}"${club ? '' : ` style="--mc:${teamColor(s, t.id)}"`}><td>${i + 1}${move(t.id, i + 1)}</td><td class="l tname">${club ? badge(t.id.slice(2), 'xs') : mbadge(managerById(s, t.id), 'xs')}<span>${esc(teamName(s, t.id))}</span></td><td>${t.mp}</td><td>${t.w}</td><td>${t.d}</td><td>${t.l}</td><td>${gd > 0 ? '+' : ''}${gd}</td><td><b>${t.pts}</b></td><td class="l form">${t.form.slice(-5).map(f => `<span class="${f}">${f}</span>`).join('')}</td></tr>`;
      }).join('')}</table></div>${s.season.ko ? '<div class="zleg"><span><i class="z-top"></i>1–8 Round of 16</span><span><i class="z-po"></i>9–24 Play-off</span><span><i class="z-out"></i>25–36 Out</span></div>' : ''}`;
  }
  /* ----- Champions League ----- */
  const tBadge = (s, id, cls = 'xs') => (isClub(id) ? badge(id.slice(2), cls) : mbadge(managerById(s, id), cls));
  const tName = (s, id) => `<span class="tname"${isClub(id) ? '' : ` style="color:${teamColor(s, id)}"`}>${tBadge(s, id)}<span>${esc(teamName(s, id))}</span></span>`;
  // Stage strip under the header: done, now, to come.
  const clFlow = s => { const se = s.season, done = se.stage === 'summary' ? se.chunkIdx + 1 : se.chunkIdx;
    return `<div class="flow">${modeOf(s).blocks.map((x, i) => `<span class="${i < done ? 'done' : i === se.chunkIdx ? 'now' : ''}">${x}</span>`).join('')}</div>`; };
  // Each human's stage in the knockouts (header chips).
  const clPlace = (s, hs) => `<span class="cx y places">${hs.map(m => `<span style="--mc:${m.color}">${esc(m.name)}: ${s.season.ko.out[m.id] ? 'out' : CL.short(s, m.id)}</span>`).join('')}</span>`;
  // League phase draw for one manager: two opponents from every pot, home or away.
  function clPots(s, m) {
    const se = s.season, ko = se.ko, mine = se.schedule.slice(0, modeOf(s).leagueWeeks).map((d, w) => { const g = d.find(x => x.includes(m.id)); return g && { w, home: g[0] === m.id, opp: g[0] === m.id ? g[1] : g[0] }; }).filter(Boolean);
    const rows = [0, 1, 2, 3].map(p => `<div class="pot"><b>Pot ${p + 1}</b>${mine.filter(g => ko.pots[g.opp] === p).map(g => `<div class="opp">${tName(s, g.opp)}<span class="ha">MD${g.w + 1} ${g.home ? 'Home' : 'Away'}</span></div>`).join('')}</div>`).join('');
    return `<section class="panel pots"><h3 class="ph">Your 8 opponents <small>You are in pot ${ko.pots[m.id] + 1}</small></h3>${rows}<p class="small muted">Two from every pot, one home and one away. Pots are set by strength after the draft.</p></section>`;
  }
  // Knockout bracket: one column per round (the play-off drops out once the Round of 16 is drawn, to save space).
  /* CL knockout nights (Fredrik, 14 Dec, mockups/cl/ko-sim2-*.png): each human's knockout match on its own
     full screen under a starry sky, stopped at half time, then full time with the aggregate. Pure presentation:
     the week is already simulated; the scheduler waits (koHold) until every human match of it has been shown. */
  const koBlock = s => !!(s.phase === 'season' && s.season.ko && s.season.chunkIdx >= 2 && local.koSkip !== s.season.chunkIdx);
  const koKey = r => `${r.week}|${r.home}`;
  function koShows(s) {
    if (!koBlock(s)) return [];
    const se = s.season, [a] = Sim.chunkBounds(s)[se.chunkIdx], hs = humans(s).map(m => m.id);
    return se.results.filter(r => r.week >= a && (hs.includes(r.home) || hs.includes(r.away)) && !local.koSeen[koKey(r)]);
  }
  const koHold = s => !(Net.started() && Net.isClient()) && koShows(s).length > 0;
  let koSkyHtml = null;
  function koSky() {
    if (koSkyHtml) return koSkyHtml;
    let seed = 7; const rnd = () => ((seed = (seed * 9301 + 49297) % 233280) / 233280);
    const shape = n => (n === 1 ? [[0, 0]] : n === 2 ? [[0, 0], [1, 0], [-1, 0], [0, 1], [0, -1]]
      : [[0, -3], [0, -2], [0, -1], [-1, -1], [1, -1], [-3, 0], [-2, 0], [-1, 0], [0, 0], [1, 0], [2, 0], [3, 0], [-1, 1], [0, 1], [1, 1], [-1, 2], [1, 2], [-2, 3], [2, 3]]);
    const star = (x, y, n, c) => shape(n).map(([dx, dy]) => `<rect x="${x + dx}" y="${y + dy}" width="1" height="1" fill="${c}"/>`).join('');
    let sky = '';
    for (let i = 0; i < 140; i++) sky += star(Math.floor(rnd() * 400), Math.floor(rnd() * 260), rnd() < 0.8 ? 1 : 2, rnd() < 0.5 ? '#ffffff' : '#9fb4ff');
    let arc = ''; // a crown of nine big stars over the title (own art, not a competition logo)
    for (let i = 0; i < 9; i++) { const v = Math.PI * (0.1 + 0.8 * i / 8); arc += star(Math.round(80 - Math.cos(v) * 70), Math.round(30 - Math.sin(v) * 24), 3, i % 2 ? '#dfe6ff' : '#ffffff'); }
    return (koSkyHtml = [`<svg class="ks-sky" viewBox="0 0 400 260" preserveAspectRatio="xMidYMin slice" shape-rendering="crispEdges" aria-hidden="true">${sky}</svg>`,
      `<svg class="ks-arc" viewBox="0 0 160 36" shape-rendering="crispEdges" aria-hidden="true">${arc}</svg>`]);
  }
  /* Penalty shootout screen (Fredrik, 14 Dec): one full-screen moment for the PL cup and the CL knockouts.
     The goal is the input: tap a target to shoot, or a side to dive. The last kick plays as a short animation. */
  const PEN_LABEL = { L: 'Left', C: 'Centre', R: 'Right', TL: 'Top left', TR: 'Top right', chip: 'Chip' };
  const PEN_POS = { L: [18, 72], C: [50, 72], R: [82, 72], TL: [14, 24], TR: [86, 24], chip: [50, 22] }; // % of the goal
  const KEEPER_PX = ['....kkkk....', '...kssssk...', '...kssssk...', '....kssk....', 'kkkkggggkkkk', 'wwggggggggww', 'ww.gggggg.ww', '...gggggg...', '...gggggg...', '...dddddd...', '...dd..dd...', '...ss..ss...', '...kk..kk...'];
  const pxSvg = (rows, pal, cls) => { let r = ''; rows.forEach((row, y) => [...row].forEach((c, x) => { if (pal[c]) r += `<rect x="${x}" y="${y}" width="1" height="1" fill="${pal[c]}"/>`; }));
    return `<svg class="${cls}" viewBox="0 0 ${rows[0].length} ${rows.length}" shape-rendering="crispEdges" aria-hidden="true">${r}</svg>`; };
  const keeperSvg = col => pxSvg(KEEPER_PX, { k: '#141225', s: '#f1c7a0', g: col, d: '#141225', w: '#ffffff' }, 'pg-keeper');
  function viewShootout(s) {
    const sh = Shootout.current(s), se = s.season, cl = sh.ctx === 'cl';
    const tie = cl ? se.ko.rounds[sh.round].ties[sh.tie] : s.dilemma.cupNight.ties[sh.tie];
    const title = cl ? se.ko.rounds[sh.round].name : CUP_ROUNDS[s.dilemma.cupNight.round];
    const before = cl ? `${tie.agg[0]}–${tie.agg[1]} ${se.ko.rounds[sh.round].weeks.length > 1 ? 'on aggregate' : 'after 90 minutes'}` : `${tie.hg}–${tie.ag} after 90 minutes`;
    const nk = sh.kicks.length, last = sh.kicks[nk - 1], fresh = nk > 0 && local.penSeen !== `${sh.a}|${sh.b}|${nk}`;
    local.penSeen = `${sh.a}|${sh.b}|${nk}`;
    const mgr = id => !isClub(id) && managerById(s, id), nameC = id => `<b${isClub(id) ? '' : ` style="color:${teamColor(s, id)}"`}>${esc(teamName(s, id))}</b>`;
    // Scoreboard: one row per team, a box per kick (5, then one more per sudden-death round).
    const slots = Math.max(5, Math.ceil(nk / 2));
    const row = id => { const ks = sh.kicks.filter(k => k.by === id);
      return `<div class="pg-row">${tBadge(s, id, 'sm')}<span class="pg-name">${nameC(id)}</span><span class="pg-dots">${Array.from({ length: slots }, (_, i) => { const k = ks[i]; return `<i class="${k ? (k.res === 'goal' ? 'g' : 'x') : ''}${k && fresh && k === last ? ' new' : ''}"${k ? ` title="${esc(P(k.pid).name)}: ${k.res}"` : ''}></i>`; }).join('')}</span><b class="pg-sc">${Shootout.goals(sh, id)}</b></div>`; };
    const k = !sh.winner && Shootout.next(s, sh), hb = k && Shootout.isHuman(s, k.by), hv = k && Shootout.isHuman(s, k.vs);
    const spot = gk => SPOT_STOPPERS.has(gk.pid) ? ' <span class="pg-spot">Spot Stopper</span>' : '';
    
    // Last kick: ball to its target (wide / over the bar on a miss), keeper to his side.
    let anim = '', verdict = '';
    if (last) {
      let [x, y] = PEN_POS[last.aim];
      if (last.res === 'miss') { if (last.aim === 'chip' || last.aim === 'C') y = -14; else x = x < 50 ? -8 : 108; }
      const kx = { L: -34, C: 0, R: 34 }[last.dive], kr = { L: -70, C: 0, R: 70 }[last.dive];
      anim = ` style="--bx:${x}%;--by:${y}%;--kx:${kx}%;--kr:${kr}deg;--ky:${last.dive === 'C' ? -10 : 6}%"`;
      const word = { goal: 'Goal!', save: 'Saved!', miss: last.aim === 'chip' || last.aim === 'C' ? 'Over the bar!' : 'Wide!' }[last.res];
      verdict = `<div class="pg-verdict ${last.res}${fresh ? ' pop' : ''}"><b>${word}</b><span>${esc(shortName(P(last.pid).name))} ${PEN_LABEL[last.aim].toLowerCase()} · ${esc(shortName(P(last.gk).name))} ${last.dive === 'C' ? 'stayed' : `dived ${PEN_LABEL[last.dive].toLowerCase()}`}</span></div>`;
    }
    // Input on the goal: targets for a human taker (the top row locked below the rating line), sides for a human keeper.
    let zones = '', prompt = '';
    const handoverTo = k && hb && hv && sh.aim ? mgr(k.vs) : null;
    if (sh.winner) prompt = `<p class="pg-prompt">${nameC(sh.winner)} win ${Shootout.score(sh, sh.winner)} on penalties!</p>`;
    else if (hb && !sh.aim) {
      const elite = k.aims.length > 3;
      zones = `<div class="pg-zones aim${fresh ? ' wait' : ''}">${['TL', 'chip', 'TR', 'L', 'C', 'R'].map(z => k.aims.includes(z)
        ? `<button class="pg-z z-${z}" data-act="penAim" data-val="${z}" aria-label="Shoot ${PEN_LABEL[z]}"><span>${PEN_LABEL[z]}</span></button>`
        : `<span class="pg-z z-${z} locked" aria-hidden="true"><span>${CONFIG.pens.eliteRating}+</span></span>`).join('')}</div>`;
      prompt = `<p class="pg-prompt"><span class="pg-who" style="--mc:${teamColor(s, k.by)}">${esc(mgr(k.by).name)}</span> <b>${esc(P(k.taker.pid).name)}</b> <span class="pg-r">${k.taker.r}</span> steps up. ${elite ? '<span class="pg-elite">Top corners and chip unlocked</span>' : `Pick a side.`}</p>
        <p class="pg-sub">In goal: ${esc(P(k.gk.pid).name)} ${k.gk.r}${spot(k.gk)}</p>`;
    } else if (hv) {
      zones = `<div class="pg-zones dive${fresh ? ' wait' : ''}">${PEN_DIVES.map(z => `<button class="pg-z d-${z}" data-act="penDive" data-val="${z}" aria-label="${z === 'C' ? 'Stay in the middle' : `Dive ${PEN_LABEL[z]}`}"><span>${z === 'C' ? 'Stay' : `Dive ${PEN_LABEL[z].toLowerCase()}`}</span></button>`).join('')}</div>`;
      prompt = handoverTo ? `<p class="pg-prompt">Aim locked. Pass the screen to <b style="color:${handoverTo.color}">${esc(handoverTo.name)}</b>: where does ${esc(shortName(P(k.gk.pid).name))} dive?</p>`
        : `<p class="pg-prompt"><span class="pg-who" style="--mc:${teamColor(s, k.vs)}">${esc(mgr(k.vs).name)}</span> ${esc(P(k.gk.pid).name)}${spot(k.gk)} faces <b>${esc(P(k.taker.pid).name)}</b> <span class="pg-r">${k.taker.r}</span>. Where do you dive?</p>`;
      if (!handoverTo) prompt += `<p class="pg-sub">${k.aims.length > 3 ? 'He can go for the top corners or a chip.' : 'Left, centre or right.'}</p>`;
    }
    const log = sh.kicks.map((q, i) => `<li class="${q.res}"><span>${Math.floor(i / 2) + 1}</span>${tBadge(s, q.by, 'xs')}<b>${esc(shortName(P(q.pid).name))}</b><em>${q.res === 'goal' ? 'Scores' : q.res === 'save' ? `Saved by ${esc(shortName(P(q.gk).name))}` : 'Misses'}</em></li>`).reverse().join('');
    const [sky, arc] = koSky();
    return `<div class="ko-sim pens${cl ? '' : ' pens-cup'} fade-in">${cl ? sky + arc : ''}<h1>Penalties</h1>
      <div class="sub">${esc(title)} · ${esc(teamName(s, sh.a))} v ${esc(teamName(s, sh.b))} · ${esc(before)}${(se.shoots || []).length > 1 ? ` · shootout 1 of ${se.shoots.length}` : ''}</div>
      <section class="ks-leg pg">
        <div class="pg-board">${sh.order.map(row).join('')}</div>
        <div class="pg-stage${fresh ? ' go' : ''}"${anim}>
          <div class="pg-goal"><div class="pg-net"></div>${keeperSvg('oklch(0.86 0.2 130)')}${last ? '<i class="pg-ball"></i>' : ''}${zones}</div>
          ${verdict}
        </div>
        ${prompt}
        ${sh.winner ? `<div class="ks-act"><button class="btn primary big" data-act="penDone">${PIX_ARROW}Continue</button></div>` : ''}
      </section>
      ${log ? `<ol class="pg-log">${log}</ol>` : ''}</div>`;
  }
  function koNight(s) {
    const se = s.season, ko = se.ko, [a, b] = Sim.chunkBounds(s)[se.chunkIdx], hs = humans(s).map(m => m.id);
    const r = koShows(s)[0], half = local.koHalf;
    const rnd = ko.rounds.find(x => x.weeks.includes(r.week)), tie = rnd.ties.find(t => [t.a, t.b].includes(r.home) && [t.a, t.b].includes(r.away));
    // every human match of this block, played or still to come, for "Match i of n"
    const all = [];
    for (let w = a; w < b; w++) for (const [h, x] of se.schedule[w] || []) if (hs.includes(h) || hs.includes(x)) all.push(`${w}|${h}`);
    const idx = all.indexOf(koKey(r)), me = hs.includes(r.home) ? r.home : r.away, opp = me === r.home ? r.away : r.home;
    const one = rnd.weeks.length === 1, leg = one ? 'Final' : r.week === rnd.weeks[0] ? '1st leg' : '2nd leg';
    const where = one ? 'one match' : hs.includes(r.home) && hs.includes(r.away) ? `at ${teamName(s, r.home)}` : me === r.home ? 'at home' : `at ${teamName(s, opp)}`;
    const goals = r.goals.filter(g => half === 2 || g.min <= 45);
    const score = gs => [r.home, r.away].map(id => gs.filter(g => g.mid === id).length).join('–');
    const side = id => `<div class="ks-t">${tBadge(s, id, 'lg')}<span${isClub(id) ? '' : ` style="color:${teamColor(s, id)}"`}>${esc(teamName(s, id))}</span></div>`;
    const glist = id => goals.filter(g => g.mid === id).map(g => `${g.min}' ${esc(shortName(P(g.pid).name))}`).join('<br>');
    let agg = '';
    if (half === 2 && tie && !one && r.week === rnd.weeks[1]) {
      const sum = id => se.results.filter(x => rnd.weeks.includes(x.week) && [x.home, x.away].includes(tie.a) && [x.home, x.away].includes(tie.b)).reduce((n, x) => n + (x.home === id ? x.hg : x.ag), 0);
      agg = `<div class="ks-agg">Aggregate <b>${sum(r.home)}–${sum(r.away)}</b>${tie.winner ? `<span>${esc(teamName(s, tie.winner))} ${tie.pens ? 'win on penalties' : 'go through'}</span>` : tie.pens ? '<span>Level. Penalties!</span>' : ''}</div>`;
    } else if (half === 2 && tie && one && !tie.winner && tie.pens) agg = '<div class="ks-agg"><b>Level</b><span>Penalties!</span></div>';
    else if (half === 2 && tie && one && tie.winner) agg = `<div class="ks-agg"><b>${esc(teamName(s, tie.winner))}</b><span>${tie.pens ? 'win on penalties and lift the trophy' : 'win the Champions League'}</span></div>`;
    const others = se.results.filter(x => x.week === r.week && !hs.includes(x.home) && !hs.includes(x.away));
    const next = koShows(s)[1] || (() => { const k = all[idx + 1]; if (!k) return null; const [w, h] = k.split('|'); const f = se.schedule[+w].find(x => x[0] === h); return { home: f[0], away: f[1] }; })();
    const pensNow = half === 2 && tie && tie.pens && !tie.winner && r.week === rnd.weeks[rnd.weeks.length - 1];
    const nextBtn = half === 1 ? `<button class="btn primary big" data-act="koHalf">${PIX_ARROW}Second half</button>`
      : pensNow ? `<button class="btn primary big" data-act="koNext">${PIX_ARROW}Penalties</button>` : `<button class="btn primary big" data-act="koNext">${PIX_ARROW}${next ? `Next match: ${esc(teamName(s, next.home))} v ${esc(teamName(s, next.away))}` : 'See the results'}</button>`;
    const [sky, arc] = koSky();
    return `<div class="ko-sim fade-in">${sky}${arc}<h1>${esc(rnd.name)}</h1>
      <div class="sub">Match ${idx + 1} of ${all.length} · ${esc(teamName(s, r.home))} v ${esc(teamName(s, r.away))} · ${leg}</div>
      ${all.length > 1 ? `<div class="ks-step">${all.map((k, i) => `<i class="${i < idx ? 'done' : i === idx ? 'on' : ''}"></i>`).join('')}</div>` : ''}
      <section class="ks-leg"><div class="ks-h"><span>${leg} · ${esc(where)}</span><b>${half === 1 ? 'Half time' : 'Full time'}</b></div>
        <div class="ks-sc">${side(r.home)}<div><div class="ks-n">${score(goals)}</div>${half === 2 ? `<span class="ks-ht">HT ${score(r.goals.filter(g => g.min <= 45))}</span>` : ''}</div>${side(r.away)}</div>
        <div class="ks-bar"><i style="width:${half === 1 ? 50 : 100}%"></i><em></em></div>
        <div class="ks-g"><div>${glist(r.home)}</div><div>${glist(r.away)}</div></div>${agg}
      </section>
      ${others.length ? `<div class="ks-others"><span>Same night</span>${others.slice(0, 3).map(x => `<span>${esc(teamName(s, x.home))} v ${esc(teamName(s, x.away))} <b>${x.hg}–${x.ag}</b></span>`).join('')}${others.length > 3 ? `<span>+${others.length - 3} more</span>` : ''}</div>` : ''}
      <div class="ks-act"><button class="btn" data-act="koSkip">Skip to the results</button>${nextBtn}</div></div>`;
  }
  function clBracket(s, inPanel = false, bare = false) {
    const se = s.season, ko = se.ko, hs = humans(s).map(m => m.id);
    const rounds = ko.rounds.length >= 2 ? ko.rounds.slice(1) : ko.rounds;
    const goals = (w, id, opp) => { const r = se.results.find(x => x.week === w && [x.home, x.away].includes(id) && [x.home, x.away].includes(opp)); return r ? (r.home === id ? r.hg : r.ag) : null; };
    const tie = (r, t) => {
      const one = r.weeks.length === 1, mine = hs.includes(t.a) || hs.includes(t.b);
      const row = (id, opp) => { const lg = r.weeks.map(w => goals(w, id, opp)), sum = lg.every(x => x === null) ? '–' : lg.reduce((a, x) => a + (x || 0), 0);
        return `<div class="r${t.winner && t.winner !== id ? ' out' : ''}">${tName(s, id)}${one ? '' : lg.map(x => `<em>${x === null ? '' : x}</em>`).join('')}<b>${sum}</b></div>`; };
      return `<div class="tie${mine ? ' mine' : ''}${one ? ' one' : ''}">${one ? '' : '<div class="hd"><span></span><span>1st</span><span>2nd</span><span>Agg</span></div>'}${row(t.a, t.b)}${row(t.b, t.a)}${t.pens ? `<div class="pens">${esc(teamName(s, t.winner))} win on penalties</div>` : ''}</div>`;
    };
    const body = `<div class="bracket n${rounds.length}">${rounds.map(r => `<div class="rnd"><h3>${r.name}</h3>${r.ties.map(t => tie(r, t)).join('')}</div>`).join('')}</div>`;
    if (bare) return body;
    return `<section class="${inPanel ? '' : 'panel '}kopanel"><h2 class="ph">Knockouts <small>Two legs, the better seed at home in the 2nd. Level = penalties.</small></h2>${body}</section>`;
  }
  // Before a ball is kicked the table is all zeros, so show how strong each team looks on paper instead.
  function strengthTable(s) {
    const hs = humans(s).map(m => m.id);
    const rows = Object.keys(s.season.table).map(id => {
      const pw = isClub(id) ? Sim.power(clubLineup(id.slice(2))) : Sim.power(Sim.lineup(s, managerById(s, id)));
      return { id, atk: pw.atk, ctl: pw.ctl, dfn: pw.dfn, all: (pw.atk + pw.ctl + pw.dfn) / 3 };
    }).sort((x, y) => y.all - x.all);
    return `<p class="muted small">How strong every XI looks on paper, before the first match.</p><div class="tscroll"><table class="ltable"><tr><th>#</th><th class="l">Team</th><th>ATT</th><th>MID</th><th>DEF</th><th>All</th></tr>
      ${rows.map((t, i) => { const club = isClub(t.id);
        return `<tr class="${hs.includes(t.id) ? 'me' : ''}${club ? '' : ' mgr'}"${club ? '' : ` style="--mc:${teamColor(s, t.id)}"`}><td>${i + 1}</td><td class="l tname">${club ? badge(t.id.slice(2), 'xs') : mbadge(managerById(s, t.id), 'xs')}<span>${esc(teamName(s, t.id))}</span></td><td>${Math.round(t.atk)}</td><td>${Math.round(t.ctl)}</td><td>${Math.round(t.dfn)}</td><td><b>${Math.round(t.all)}</b></td></tr>`; }).join('')}</table></div>`;
  }
  // Next block's fixtures for one manager: home/away, opponent, their place, and friends/duels marked.
  function fixtures(s, m) {
    const se = s.season, [a, b] = Sim.chunkBounds(s)[se.chunkIdx], tbl = Sim.sortedTable(s);
    const rows = [];
    for (let w = a; w < b; w++) {
      const fx = (se.schedule[w] || []).find(([h, x]) => h === m.id || x === m.id);
      if (!fx) continue;
      const home = fx[0] === m.id, opp = home ? fx[1] : fx[0], friend = !isClub(opp);
      const duel = (se.duels || []).some(d => d.week === w && ((d.a === fx[0] && d.b === fx[1])));
      const pos = tbl.findIndex(t => t.id === opp) + 1;
      rows.push(`<div class="fxr${friend ? ' friend' : ''}"><span class="muted fxw">W${w + 1}</span><span class="fxha ${home ? 'h' : 'a'}">${home ? 'H' : 'A'}</span><span class="fxo">${isClub(opp) ? badge(opp.slice(2), 'xs') : mbadge(managerById(s, opp), 'xs')}<span${friend ? ` style="color:${teamColor(s, opp)}"` : ''}>${esc(teamName(s, opp))}</span>${duel ? ' <span class="mf-duel">Duel</span>' : friend ? ' <span class="fxf">Friend</span>' : ''}</span><span class="muted fxp">${se.week > 0 ? ordinal(pos) : ''}</span></div>`);
    }
    if (!rows.length) return ''; // CL: knocked out, no matches
    const hm = rows.filter(r => r.includes('fxha h')).length;
    return `<section class="panel fixtures"><h3 class="ph">Next block <small>${hm} home · ${rows.length - hm} away</small></h3>${rows.join('')}</section>`;
  }
  // Live week: managers' matches first in a fixed order (humans, then bots), framed in the manager's colour
  // with a W/D/L tab on the frame from that manager's side. Club v club matches follow, unframed.
  function liveWeek(s, results) {
    const order = [...humans(s), ...s.managers.filter(m => m.isBot)].map(m => m.id);
    const rank = r => Math.min(...[r.home, r.away].map(id => (order.includes(id) ? order.indexOf(id) : 99)));
    return results.slice().sort((a, b) => rank(a) - rank(b)).map(r => {
      const mid = order.find(id => id === r.home || id === r.away);
      if (!mid) return matchRow(s, r);
      const [gf, ga] = mid === r.home ? [r.hg, r.ag] : [r.ag, r.hg], res = gf > ga ? 'W' : gf === ga ? 'D' : 'L';
      const duel = (s.season.duels || []).some(d => d.week === r.week && d.a === r.home && d.b === r.away);
      return `<div class="mframe" style="--mc:${teamColor(s, mid)}"><span class="mf-tag"><b>${esc(managerById(s, mid).name)}</b><span class="res ${res}">${res}</span>${duel ? '<span class="mf-duel">Duel</span>' : ''}</span>${matchRow(s, r)}</div>`;
    }).join('');
  }
  function matchRow(s, r) {
    const scorers = r.goals.map(g => `${shortName(P(g.pid).name)} ${g.min}'`).join(', ');
    return `<div class="match"><span class="h">${esc(teamName(s, r.home))}</span><span class="score">${r.hg}–${r.ag}</span><span>${esc(teamName(s, r.away))}</span>${scorers ? `<span class="goals">${icon('ball')}${esc(scorers)}</span>` : ''}</div>`;
  }
  // "Your block": each human result this block as a W/D/L chip, opponent and score.
  function yourBlock(s, a, b) {
    const hs = humans(s).map(m => m.id), multi = hs.length > 1;
    const rows = s.season.results.filter(r => r.week >= a && r.week < b && (hs.includes(r.home) || hs.includes(r.away))).map(r => {
      const me = hs.includes(r.home) ? r.home : r.away, home = me === r.home, opp = home ? r.away : r.home;
      const [gf, ga] = home ? [r.hg, r.ag] : [r.ag, r.hg], res = gf > ga ? 'W' : gf === ga ? 'D' : 'L';
      const duel = (s.season.duels || []).some(d => d.week === r.week && d.a === r.home && d.b === r.away);
      return `<div class="yb"><span class="res ${res}">${res}</span><span class="yb-t">${duel ? '<span class="mf-duel">Duel</span> ' : ''}${multi ? `<b style="color:${teamColor(s, me)}">${esc(teamName(s, me))}</b> ` : ''}${home ? 'vs' : 'at'} ${esc(teamName(s, opp))}</span><b class="yb-s">${gf}–${ga}</b></div>`;
    }).join('');
    return rows || '<p class="muted">No matches yet this block.</p>';
  }
  // Block recap (Fredrik, 13 Dec, mockup 1): one box per human in their colour with the block's record and every match.
  // Two players: their head-to-head cards sit between the boxes. Three or more: boxes in a row, head-to-heads below.
  // Block report (Fredrik, 13 Dec: facts only, no advice, so combos stay yours to find).
  // Chances worth (expected points from each match's xG) vs points won, phases vs the opponents, and what happened.
  const xPts = (x, y) => { const pmf = l => { const r = [Math.exp(-l)]; for (let k = 1; k <= 10; k++) r.push(r[k - 1] * l / k); return r; };
    const A = pmf(x), B = pmf(y); let w = 0, d = 0; for (let i = 0; i <= 10; i++) for (let j = 0; j <= 10; j++) { if (i > j) w += A[i] * B[j]; else if (i === j) d += A[i] * B[j]; } return 3 * w + d; };
  function blockReport(s, a, b) {
    const reps = humans(s).map(m => {
      const rs = s.season.results.filter(r => r.week >= a && r.week < b && (r.home === m.id || r.away === m.id) && r.xg);
      if (!rs.length) return '';
      let worth = 0, got = 0; const me = [0, 0, 0], op = [0, 0, 0];
      for (const r of rs) {
        const h = r.home === m.id, [x, y] = h ? r.xg : [r.xg[1], r.xg[0]], [gf, ga] = h ? [r.hg, r.ag] : [r.ag, r.hg];
        worth += xPts(x, y); got += gf > ga ? 3 : gf === ga ? 1 : 0;
        const [pm, po] = h ? r.ph : [r.ph[1], r.ph[0]]; for (let i = 0; i < 3; i++) { me[i] += pm[i] / rs.length; op[i] += po[i] / rs.length; }
      }
      const diff = got - worth, w1 = Math.round(worth * 10) / 10;
      const line = Math.abs(diff) < 1 ? 'Results matched the chances.' : diff < 0 ? `About ${Math.round(-diff)} ${Math.round(-diff) === 1 ? 'point' : 'points'} below what the chances were worth.` : `About ${Math.round(diff)} ${Math.round(diff) === 1 ? 'point' : 'points'} above what the chances were worth.`;
      const lo = 55, hi = 95, pct = v => Math.max(2, Math.min(100, (v - lo) / (hi - lo) * 100)).toFixed(1);
      const bar = (l, i) => `<div class="br-bar"><span class="br-l">${l}</span><span class="br-track"><i style="width:${pct(me[i])}%"></i><em style="left:${pct(op[i])}%"></em></span><span class="br-n">${Math.round(me[i])} <span class="muted">vs ${Math.round(op[i])}</span></span></div>`;
      const ev = s.season.log.filter(e => e.week >= a && e.week <= b && (e.mids || []).includes(m.id) && ['injury', 'tired', 'relic', 'bench', 'cup', 'duel'].includes(e.type));
      // tired lines collapse into one; the team's own name is dropped from each line (it is this team's report)
      const tired = ev.filter(e => e.type === 'tired').map(e => e.text.split(' (')[0]);
      const lines = ev.filter(e => e.type !== 'tired').map(e => ({ type: e.type, text: e.text.split(` (${m.teamName})`).join('') }));
      if (tired.length) lines.push({ type: 'tired', text: `Tired (played at 85 %): ${[...new Set(tired)].map(n => { const k = tired.filter(x => x === n).length; return k > 1 ? `${n} ×${k}` : n; }).join(', ')}.` });
      const evs = lines.slice(0, 7).map(e => `<li class="br-${e.type}">${esc(e.text)}</li>`).join('');
      return `<section class="panel br" style="--mc:${m.color}"><div class="br-top">${mbadge(m, 'sm')}<h3 class="ph" style="color:${m.color}">${esc(m.teamName)}: block report</h3></div>
        <div class="br-luck"><span>Chances worth <b>${w1} pts</b></span><span>Won <b>${got} pts</b></span><span class="muted">${line}</span></div>
        <div class="br-cols"><div><h4 class="ph">Your team vs your ${rs.length} opponents</h4>${bar('Attack', 0)}${bar('Control', 1)}${bar('Defence', 2)}<p class="muted small">Bar = your average. Line = the opponents' average.</p></div>
        <div><h4 class="ph">What happened</h4>${lines.length ? `<ul>${evs}</ul>` : '<p class="muted small">A quiet block: no injuries, tired legs or relic moments.</p>'}${lines.length > 7 ? `<p class="muted small">+${lines.length - 7} more in Events.</p>` : ''}</div></div></section>`;
    }).join('');
    return reps ? `<div class="br-grid">${reps}</div>` : '';
  }
  function blockRecap(s, a, b) {
    const hs = humans(s), ids = hs.map(m => m.id), rs = s.season.results.filter(r => r.week >= a && r.week < b), tbl = Sim.sortedTable(s);
    const box = m => {
      let W = 0, D = 0, L = 0;
      const rows = rs.filter(r => r.home === m.id || r.away === m.id).map(r => {
        const home = r.home === m.id, opp = home ? r.away : r.home, [gf, ga] = home ? [r.hg, r.ag] : [r.ag, r.hg], res = gf > ga ? 'W' : gf === ga ? 'D' : 'L';
        if (res === 'W') W++; else if (res === 'D') D++; else L++;
        const duel = (s.season.duels || []).some(d => d.week === r.week && d.a === r.home && d.b === r.away);
        return `<div class="yb${ids.includes(opp) ? ' rc-h2h' : ''}"><span class="res ${res}">${res}</span><span class="yb-t">${duel ? '<span class="mf-duel">Duel</span> ' : ''}${home ? 'vs' : 'at'} <span${isClub(opp) ? '' : ` style="color:${teamColor(s, opp)}"`}>${esc(teamName(s, opp))}</span></span><b class="yb-s">${gf}–${ga}</b></div>`;
      }).join('');
      const pos = tbl.findIndex(t => t.id === m.id) + 1;
      return `<section class="panel rc-box" style="--mc:${m.color}"><div class="rc-head">${mbadge(m, 'sm')}<b>${esc(m.name)}</b><span class="rc-rec">${W}W ${D}D ${L}L · ${W * 3 + D} pts</span><span class="rc-pos">${ordinal(pos)}</span></div>${rows || '<p class="muted">No matches.</p>'}</section>`;
    };
    const h2h = rs.filter(r => ids.includes(r.home) && ids.includes(r.away)).map(r => {
      const A = managerById(s, r.home), B = managerById(s, r.away), win = r.hg > r.ag ? A : r.ag > r.hg ? B : null;
      return `<div class="rc-h2hcard" style="--a:${A.color};--b:${B.color}"><span class="muted small">Head to head · week ${r.week + 1}</span><div class="rc-sc"><b style="color:${A.color}">${esc(A.name)}</b><span class="score">${r.hg}–${r.ag}</span><b style="color:${B.color}">${esc(B.name)}</b></div><span class="small">${win ? `<b style="color:${win.color}">${esc(win.name)}</b> takes the bragging rights` : 'Honours even'}</span></div>`;
    });
    if (hs.length === 2) return `<div class="recap rc-two">${box(hs[0])}<div class="rc-mid">${h2h.join('') || '<div class="panel rc-none"><span class="muted small">No head to head this block</span></div>'}</div>${box(hs[1])}</div>`;
    return `<div class="recap"><div class="rc-grid${hs.length === 1 ? ' rc-solo' : ''}">${hs.map(box).join('')}</div>${h2h.length ? `<div class="rc-band">${h2h.join('')}</div>` : ''}</div>`;
  }
  /* Short block card (Fredrik's players, 14 Dec: "too much to read after each block").
     One card per human: place and move, the block's record, one chip per match, and at most two short lines
     (top scorer, who is out now). The longer report sits behind "Full block report". */
  function blockCards(s, a, b) {
    const hs = humans(s), ids = hs.map(m => m.id), rs = s.season.results.filter(r => r.week >= a && r.week < b), tbl = Sim.sortedTable(s), prev = s.season.prevPos;
    const card = m => {
      let W = 0, D = 0, L = 0; const scorers = {};
      const chips = rs.filter(r => r.home === m.id || r.away === m.id).map(r => {
        const home = r.home === m.id, opp = home ? r.away : r.home, [gf, ga] = home ? [r.hg, r.ag] : [r.ag, r.hg], res = gf > ga ? 'W' : gf === ga ? 'D' : 'L';
        if (res === 'W') W++; else if (res === 'D') D++; else L++;
        r.goals.filter(g => g.mid === m.id).forEach(g => (scorers[g.pid] = (scorers[g.pid] || 0) + 1));
        return `<span class="bc-m ${res}${ids.includes(opp) ? ' h2h' : ''}" title="${home ? 'vs' : 'at'} ${esc(teamName(s, opp))}"><i>${res}</i><b>${gf}–${ga}</b></span>`;
      }).join('');
      const pos = tbl.findIndex(t => t.id === m.id) + 1, d = prev && prev[m.id] ? prev[m.id] - pos : 0;
      const top = Object.entries(scorers).sort((x, y) => y[1] - x[1])[0];
      const out = m.slots.map(sl => sl.playerId).filter(pid => pid && (s.season.fitness[pid] || {}).status === 'injured');
      const lines = [top && `<li>${icon('ball')}Top scorer: <b>${esc(shortName(P(top[0]).name))}</b> ${top[1]}</li>`,
        out.length && `<li class="bad">${icon('cross')}Out: ${out.slice(0, 2).map(pid => `<b>${esc(shortName(P(pid).name))}</b> ${s.season.fitness[pid].weeks} wk`).join(', ')}${out.length > 2 ? ` +${out.length - 2}` : ''}</li>`].filter(Boolean).join('');
      return `<section class="panel bc" style="--mc:${m.color}"><div class="bc-head">${mbadge(m, 'sm')}<b>${esc(m.name)}</b><span class="bc-pos">${ordinal(pos)}${d ? `<span class="mv ${d > 0 ? 'up' : 'down'}">${d > 0 ? '▲' : '▼'}${Math.abs(d)}</span>` : ''}</span></div>
        <div class="bc-rec"><b>${W * 3 + D}</b> pts this block <span class="muted">${W}W ${D}D ${L}L</span></div>
        <div class="bc-row">${chips}</div>${lines ? `<ul class="bc-lines">${lines}</ul>` : ''}</section>`;
    };
    const h2h = rs.filter(r => ids.includes(r.home) && ids.includes(r.away)).map(r => {
      const A = managerById(s, r.home), B = managerById(s, r.away);
      return `<div class="bc-h2h"><span class="muted small">Head to head</span><div><b style="color:${A.color}">${esc(A.name)}</b> <span class="score">${r.hg}–${r.ag}</span> <b style="color:${B.color}">${esc(B.name)}</b></div></div>`;
    }).join('');
    return `<div class="bc-grid${hs.length === 1 ? ' solo' : ''}">${hs.map(card).join('')}</div>${h2h ? `<div class="bc-band">${h2h}</div>` : ''}`;
  }
  function squadNews(s, a, b) {
    const hs = humans(s).map(m => m.id);
    const evs = s.season.log.filter(e => e.week >= a && e.week < b && e.type !== 'dilemma' && (e.mids || []).some(id => hs.includes(id))).slice(-6);
    return evs.map(e => logLine(e, true)).join('') || '<p class="muted">Quiet week. No injuries, no drama.</p>';
  }
  function blockBar(s, label, btn) {
    const se = s.season, done = se.stage === 'summary' ? se.chunkIdx + 1 : se.chunkIdx;
    const nb = modeOf(s).chunks.length;
    return `<div class="actions blockbar"><div class="blk"><div class="blocks" aria-label="Block ${Math.min(done + 1, nb)} of ${nb}">${Array.from({ length: nb }, (_, i) => `<span class="${i < done ? 'done' : i === se.chunkIdx ? 'now' : ''}"></span>`).join('')}</div><span class="muted">${label}</span></div>${btn}</div>`;
  }
  // Phones: one pane at a time behind tabs (UI-only local.stab, reset per screen); wide screens show all panes.
  const mTabs = (key, panes, def) => {
    if (local.stabKey !== key) { local.stabKey = key; local.stab = def; }
    return `<div class="mtabs mob" role="tablist">${panes.map(([k, l]) => `<button role="tab" class="${local.stab === k ? 'on' : ''}" data-act="stab" data-val="${k}" aria-selected="${local.stab === k}">${l}</button>`).join('')}</div>`;
  };
  const pane = k => (local.stab === k ? 'mpane' : 'mpane mhide');
  function viewSeason(s) {
    const se = s.season, [a, b] = Sim.chunkBounds(s)[se.chunkIdx];
    const head = ppHeader(s, `${weekChip(s)}<span class="cx">${se.ko ? blockName(s, se.chunkIdx) : `Block ${se.chunkIdx + 1}/6`}</span>${youPlace(s)}`) + (se.ko ? clFlow(s) : '');
    const bn = blockName(s, se.chunkIdx), tblName = se.ko ? 'League phase table' : 'League table';
    const key = `${se.stage}|${se.chunkIdx}`;
    const sh = Shootout.current(s); // a CL shootout comes once its deciding match has been shown
    if (sh && sh.ctx === 'cl' && !koShows(s).some(r => r.week === sh.week && [r.home, r.away].includes(sh.a))) return viewShootout(s);
    if (koShows(s).length) return koNight(s);
    if (se.stage === 'ready') {
      const tabs = mTabs(key, [['block', se.ko ? 'Next' : bn], ['table', se.week ? 'Table' : 'Strength']], 'block');
      const choices = se.log.filter(e => ['dilemma', 'duel', 'cup'].includes(e.type) && e.week === se.week);
      // QoL (Fredrik, 13 Dec): one tab per human manager, his team + armbands + fixtures + bench together, table below.
      const hs = humans(s);
      if (!hs.some(m => m.id === local.rmgr)) local.rmgr = hs[0] && hs[0].id;
      const m = managerById(s, local.rmgr);
      const mtabs = hs.length > 1 ? `<div class="rmtabs" role="tablist">${hs.map(x => `<button role="tab" class="${x.id === local.rmgr ? 'on' : ''}" style="--mc:${x.color}" data-act="rmgr" data-val="${x.id}" aria-selected="${x.id === local.rmgr}">${mbadge(x, 'xs')}${esc(x.teamName)}</button>`).join('')}</div>` : '';
      const out = m && se.ko && se.ko.out[m.id];
      const info = `<section class="panel tilt-r binfo"><h2 class="ph">${bn}: ${b - a === 1 ? `week ${b}` : `weeks ${a + 1}–${b}`}</h2>
        ${out ? `<p class="muted">${esc(m.teamName)} went out in the ${esc(out)}. You watch from the stands and still open ? cards.</p>` : ''}
        ${choices.length ? `<div class="log">${choices.map(e => logLine(e)).join('')}</div>` : `<p class="muted">Your teams replace ${se.replaced.map(cid => esc(DB.clubs[cid].name)).join(', ')} in the ${se.ko ? 'Champions League' : 'league'}. Everyone starts fully fit. Good luck!</p>`}</section>`;
      const mgr = m ? `${mtabs}<div class="ready-grid" style="--mc:${m.color}">
          <section class="panel rteam"><div class="team-head" style="--mc:${m.color}">${mbadge(m, 'sm')}<b>${esc(m.teamName)}</b><span class="chip">${m.formation}</span>${rt(Sim.teamRating(s, m))}</div>${pitch(s, m, { mini: true, fitness: true })}${mateBar(xiPids(Sim.lineup(s, m)), 'Team bonus on the pitch')}${bandRows(s, m)}</section>
          <div class="rside">${se.ko && se.chunkIdx === 0 ? clPots(s, m) : fixtures(s, m)}${info}</div></div>
        <section class="panel bench-panel"><div class="spread"><h2 class="ph">The bench <small>CB, MD and ATTK</small></h2>${help('When a starter gets injured, the bench player who fits his spot comes in by himself, at his own rating. No buttons needed. Other injuries get a weaker reserve.')}</div>${benchRow(s, m)}</section>` : info;
      return `<div class="fade-in">${head}${tabs}<div class="${pane('block')}">${mgr}</div>
        ${se.ko && se.ko.rounds.length ? `<div class="${pane('table')}">${clBracket(s)}</div>` : ''}
        <details class="panel tpanel rtable ${pane('table')}"${se.week === 0 || (typeof innerWidth === 'number' && innerWidth <= 760) ? ' open' : ''}><summary><h2 class="ph">${se.week ? tblName : 'Pre-season strength'}</h2></summary>${se.week ? table(s) : strengthTable(s)}</details>
        ${blockBar(s, `${se.ko ? bn : `Block ${se.chunkIdx + 1}`} is next. ${b - a === 1 ? `Week ${b}` : `Weeks ${a + 1} to ${b}`}.`, `<button class="btn primary big" data-act="startChunk">${PIX_ARROW}Play ${se.ko ? (bn === 'Final' ? 'the final' : bn.replace(/^League phase/, 'matchdays')) : `block ${se.chunkIdx + 1}`}</button>`)}</div>`;
    }
    if (se.stage === 'playing') {
      const tabs = mTabs(key, [['round', 'This week'], ['yours', 'Your block'], ['table', 'Table']], 'round');
      const last = se.results.filter(r => r.week === se.week - 1);
      return `<div>${head}${tabs}<div class="season-grid"><section class="panel tilt-l tpanel ${pane('table')}">${se.ko && se.chunkIdx >= 2 ? clBracket(s, true) : `<h2 class="ph">${tblName}</h2>${table(s)}`}</section>
        <aside class="side"><section class="panel tilt-r ${pane('round')}"><h2 class="ph">${se.week > a ? `Week ${se.week}` : 'Kick-off'}</h2>${liveWeek(s, last) || '<p class="muted">The matches are kicking off.</p>'}</section>
        <section class="panel ${pane('yours')}"><h2 class="ph">Your block</h2>${yourBlock(s, a, b)}</section></aside></div>
        ${blockBar(s, `Playing weeks ${a + 1} to ${b}.`, `<button class="btn big" data-act="finishChunk">${icon('skip')} Skip to the end of the block</button>`)}</div>`;
    }
    const tabs = mTabs(key, [['yours', 'Your block'], ['table', 'Table']], 'yours');
    return `<div class="fade-in">${head}${tabs}<div class="${pane('yours')}">${blockCards(s, a, b)}</div>
      <div class="season-grid one"><div class="${pane('table')}">${summary(s, a, b)}</div></div>
      <details class="panel more-rep"><summary><h2 class="ph">Full block report</h2><span class="muted small">Chances, attack and defence, every match, squad news</span></summary>${blockRecap(s, a, b)}${blockReport(s, a, b)}<h3 class="ph">Squad news</h3><div class="log">${squadNews(s, a, b)}</div></details>
      ${blockBar(s, `${se.ko ? bn : `Block ${se.chunkIdx + 1}`} done. ${b - a === 1 ? `Week ${b}` : `Weeks ${a + 1} to ${b}`} played.`, `<button class="btn primary big" data-act="continue">${PIX_ARROW}${se.week >= totalWeeks(s) ? 'See the final result' : CL.allOut(s) ? 'Everyone is out: skip to the final' : 'Open ? cards'}</button>`)}</div>`;
  }

  function summary(s, a, b) {
    const se = s.season, hs = humans(s).map(m => m.id);
    const inChunk = se.results.filter(r => r.week >= a && r.week < b);
    const tabs = [...(se.ko && se.ko.rounds.length ? [['ko', 'Knockouts']] : []), ['table', 'Table'], ['h2h', hs.length > 1 ? 'Head to head' : 'Your matches'], ['scorers', 'Top scorers'], ['events', 'Events'], ['teams', 'Team status']];
    let body = '';
    if (local.tab === 'ko' && !(se.ko && se.ko.rounds.length)) local.tab = 'table';
    if (local.tab === 'table') body = table(s);
    if (local.tab === 'ko') body = clBracket(s, true, true);
    if (local.tab === 'h2h') {
      const rs = hs.length > 1 ? inChunk.filter(r => hs.includes(r.home) && hs.includes(r.away)) : inChunk.filter(r => hs.includes(r.home) || hs.includes(r.away));
      body = rs.map(r => `<div class="muted wkl">Week ${r.week + 1}</div>${matchRow(s, r)}`).join('') || '<p class="muted">No head-to-head matches in this block.</p>';
    }
    if (local.tab === 'scorers') {
      body = `<div class="tscroll"><table class="ltable"><tr><th>#</th><th class="l">Player</th><th class="l">Team</th><th>Apps</th><th>Goals</th></tr>${Sim.topScorers(s).map((x, i) => `<tr class="${hs.includes(x.mid) ? 'me' : ''}"><td>${i + 1}</td><td class="l">${esc(P(x.pid).name)}</td><td class="l"${isClub(x.mid) ? '' : ` style="color:${teamColor(s, x.mid)}"`}>${esc(teamName(s, x.mid))}</td><td>${x.apps}</td><td><b>${x.goals}</b></td></tr>`).join('')}</table></div>`;
    }
    if (local.tab === 'events') {
      const evs = se.log.filter(e => e.week >= a && e.week < b && e.type !== 'dilemma' && (e.type === 'big' || e.type === 'hattrick' || e.mids.some(id => hs.includes(id))));
      const swing = hs.map(id => { const form = inChunk.filter(r => r.home === id || r.away === id).map(r => { const [gf, ga] = r.home === id ? [r.hg, r.ag] : [r.ag, r.hg]; return gf > ga ? 'W' : gf === ga ? 'D' : 'L'; }); return `<div class="ev"><b style="color:${teamColor(s, id)}">${esc(managerById(s, id).teamName)}</b> ${form.map(f => `<span class="${f}">${f}</span>`).join('')}</div>`; }).join('');
      body = `<div class="form swing">${swing}</div><div class="log">` + (evs.map(e => logLine(e, true)).join('') || '<p class="muted">A quiet block: no injuries and no thrashings.</p>') + '</div>';
    }
    if (local.tab === 'teams') {
      body = `<div class="grid">${s.managers.map(m => `<div>${teamHead(s, m, rt(Sim.teamRating(s, m)))}${pitch(s, m, { mini: true, fitness: true })}</div>`).join('')}</div><p class="muted legend">${icon('cross', 'bad')} injured (a reserve plays) ${icon('tired', 'warnc')} tired (85 %)</p>`;
    }
    return `<section class="panel tilt-l tpanel"><h2 class="ph">${blockName(s, se.chunkIdx)} summary</h2>
      <div class="tabs">${tabs.map(([k, l]) => `<button class="${local.tab === k ? 'on' : ''}" data-act="tab" data-val="${k}">${l}</button>`).join('')}</div>${body}</section>`;
  }

  /* ----- armbands (season ready screen) ----- */
  // Team bonus UI: clubmates groups of 2+ with their next step, and what adding a player does.
  const MATE_FX = n => { const b = mateSteps().filter(t => n >= t).length; return b ? `+${b} each` : ''; };
  const mateTag = k => (byNation() ? `<b class="nat">${k}</b>` : `${badge(k, 'xs')}${esc(DB.clubs[k].short)}`);
  const mateName = k => (byNation() ? DB.nations[k] : DB.clubs[k] ? DB.clubs[k].name : k);
  function mateBar(pids, label) {
    const gs = clubmates(pids).filter(g => g.n >= 2), steps = mateSteps(), unit = byNation() ? 'nation' : 'club';
    if (!gs.length) return '';
    const chips = gs.map(g => { const next = steps.find(t => t > g.n);
      return `<span class="stn${g.bonus ? ' on' : ''}" title="${esc(byNation() ? DB.nations[g.key] + ': ' : '')}${steps.map((t, i) => `${t} from one ${unit}: +${i + 1} rating each`).join(' · ')}">${mateTag(g.key)} ${g.n}${g.bonus ? ` <small>${MATE_FX(g.n)}</small>` : ''}${next ? ` <small class="muted">${next} for +${steps.indexOf(next) + 1}</small>` : ''}</span>`; }).join('');
    return `<div class="stbar"><span class="lbl muted">${label}</span>${chips}</div>`;
  }
  // "With him: 3 from Man United, +1 each" when adding p to these players reaches or raises a team bonus.
  function mateGain(pids, p) {
    const k = mateKey(p), before = clubmates(pids).find(g => g.key === k), after = clubmates([...pids, p.id]).find(g => g.key === k);
    if (!after || after.n < 2) return '';
    const up = after.bonus > (before ? before.bonus : 0);
    return `<span class="sgain${up ? '' : ' muted'}">${after.n} from ${esc(mateName(k))}${up ? `: +${after.bonus} each` : ''}</span>`;
  }
  function bandRows(s, m) {
    const b = s.season.bands[m.id] || {};
    const sel = (band, cur) => `<select data-input="band" data-mid="${m.id}" data-band="${band}" aria-label="${band === 'captain' ? 'Captain' : 'Star'} for ${esc(m.teamName)}">${m.slots.map(sl => P(sl.playerId)).sort((x, y) => y.rating - x.rating).map(p => `<option value="${p.id}" ${p.id === cur ? 'selected' : ''}>${esc(abbrName(p.name))} (${p.rating}, ${POS_LABEL[p.positions[0]]})</option>`).join('')}</select>`;
    return `<div class="band-grid rbands"><label class="band-row"><b class="band cap">C</b><span><b>Captain</b><small class="muted">${Math.round((1 - CONFIG.captainInjuryMult) * 100)} % less injury risk</small></span>${sel('captain', b.captain)}</label>
      <label class="band-row"><b class="band star">${sprite('star')}</b><span><b>Star</b><small class="muted">Team +${CONFIG.starTeamAtk * 100} % attack when he plays, −${CONFIG.starTeamAtk * 100} % when he is out. ${Math.round((CONFIG.starInjuryMult - 1) * 100)} % more injury risk</small></span>${sel('star', b.star)}</label></div>`;
  }
  /* ----- bench (season ready screen) ----- */
  const benchItem = pid => { const q = P(pid); return `<span class="bench-item">${kit(q, q.rating, 'sm')}<span class="bn">${esc(q.name.split(' ').pop())}</span></span>`; };
  const benchLanded = (m, b, i) => { const r = local.reels[`bench-${m.id}-${i}`]; return !!(r && r.token === b.token && r.endsAt !== null && Date.now() >= r.endsAt); };
  function benchRow(s, m) {
    const b = s.season.bench[m.id], plus = benchPlusOf(s, m);
    const relics = m.relics.map(r => `<span class="chip relic" title="${esc(RELICS[r].fx)}">${sprite(r)}${esc(RELICS[r].name)}: ${esc(RELICS[r].fx)}</span>`).join('');
    const covering = Object.fromEntries(Object.entries(s.season.reserves).filter(([, r]) => r && b.pids.includes(r)).map(([out, r]) => [r, out]));
    const cols = b.pids.map((pid, i) => {
      const q = P(pid), out = covering[pid];
      const can = [...new Set(m.slots.filter(sl => fitsSlot(q, sl.type)).map(sl => SLOT_TYPES[sl.type].label))];
      const status = out ? `<span class="bench-status on">${icon('swap')}Playing for ${esc(abbrName(P(out).name))} (injured)</span>`
        : can.length ? `<span class="bench-status">Covers ${esc(can.join(', '))}</span>` : '<span class="bench-status muted">Fits no spot in your XI</span>';
      return `<div class="bench-col"><div class="muted bench-g">${i === 0 ? 'CB' : BENCH_GROUPS[i]} · ${esc(q.positions.map(x => POS_LABEL[x]).join('/'))}</div>
        <div class="reel small bench-reel"><div class="reel-marker"></div><div class="reel-strip" data-reel="bench-${m.id}-${i}"></div></div>
        <div class="bench-name ${benchLanded(m, b, i) ? '' : 'late'}" style="--d:${1500 + i * 300}ms"><b>${esc(q.name)}</b> <span class="muted">${q.rating}${plus ? `+${plus}` : ''} · ${q.age} yrs · ${esc(DB.clubs[q.club].short)}</span></div>
        ${status}</div>`;
    }).join('') || (b.icon ? `<p class="muted bench-traded">Bench traded for ${esc(P(b.icon).name)}.</p>` : '');
    const respin = m.relics.includes('scope') && !b.respun && b.pids.length ? `<button class="chip" data-act="benchRespin" data-mid="${m.id}">${icon('eye')} Re-spin the bench</button>` : '';
    return `<div class="bench-mgr"><div class="team-head" style="--mc:${m.color}">${mbadge(m, 'sm')}<b>${esc(m.teamName)}</b>${plus ? `<span class="chip">Bench +${plus}</span>` : ''}${respin}</div>
      ${relics ? `<div class="row relics-row">${relics}</div>` : ''}<div class="bench-grid">${cols}</div></div>`;
  }


  /* ----- dilemmas ----- */
  const TIMER_BLOCKS = 14;
  const cardTimer = d => !Store.get().settings.timers ? '' : `<span class="cx y timer-chip"><span class="timer-text" id="timerText" data-fmt="clock">0:${String(d.seconds).padStart(2, '0')}</span></span>
    <div class="tblocks" id="timerBlocks" aria-hidden="true">${'<span class="on"></span>'.repeat(TIMER_BLOCKS)}</div>`;
  const kindChip = kind => `<span class="kchip" style="--k:${KIND_COLOR[kind] || KIND_COLOR.valg}">${sprite(kind)}${esc(EVENT_KINDS[kind].label)}</span>`;
  const dHead = s => ppHeader(s, `${weekChip(s)}${youPlace(s)}`);
  // Up next: the managers still waiting for their card this pause, in their colours.
  const upNext = s => { const q = (s.dilemma.cards ? Object.keys(s.dilemma.cards).filter(id => !s.dilemma.chosen[id] && (!s.dilemma.current || id !== s.dilemma.current.managerId)) : s.dilemma.queue.slice(s.dilemma.current ? 1 : 0)).map(id => managerById(s, id)).filter(Boolean);
    return q.length ? `<section class="panel side-note tilt-l"><h3 class="ph">${s.dilemma.cards ? 'Still choosing' : 'Up next'}</h3>${q.map(m => `<div class="un">${mbadge(m, 'xs')}<b style="color:${m.color}">${esc(m.name)}</b></div>`).join('')}</section>` : ''; };
  const TIER_PLATE = { common: '#d2d4e4', uncommon: '#9df09a', rare: '#9cc8ff', icon: '#f6c543' };
  const SLOT_SHORT = { common: 'A CHOICE', uncommon: 'GIFT OR GAMBLE', rare: 'BIG BOOST', icon: 'LEGEND OFFER' };
  const TIER_HINT = { common: 'Choices and setbacks', uncommon: 'A gift or a gamble', rare: 'A big boost', icon: 'Trade your bench for a legend' };
  const legend = () => { const tot = Object.values(TIERS).reduce((a, t) => a + t.weight, 0);
    return `<section class="panel side-note tilt-r"><h3 class="ph">Card odds</h3>${Object.keys(TIERS).map(t => `<div class="lg">${sprite(TIER_LOOK[t][0])}<span><b style="color:${TIER_LOOK[t][1]}">${TIERS[t].label} ${Math.round(TIERS[t].weight / tot * 100)} %</b><small>${TIER_HINT[t]}</small></span></div>`).join('')}</section>`; };
  const tierKey = (s, d) => `tier-${d.managerId}-${s.season.chunkIdx}`;
  const tierLanded = (s, d) => { const r = local.reels[tierKey(s, d)]; return !!(r && r.token === `${d.managerId}|${d.id}` && r.endsAt !== null && Date.now() >= r.endsAt); };
  // Slot machines (Fredrik, 14 Dec, mockup slot-kabinett7): the "?" rarity roll as a row of pixel-art cabinets,
  // one per human manager. The active manager pulls the lever (tap or Space); friends who rolled show their tier,
  // the rest wait. Drawn pixel by pixel on a small canvas and scaled up crisp. UI only: the tier is already in state.
  const Slots = (() => {
    const P = { ink: '#140f1f', st0: '#211d30', st1: '#2f2b42', st2: '#454260', st3: '#66648a', st4: '#9a9bb8', st5: '#d2d4e4', st6: '#f4f5fb',
      g0: '#5a2f0e', g1: '#9c5a14', g2: '#d98e1f', g3: '#f6c543', g4: '#fff2a8', r0: '#4a0d1c', r1: '#8f1d26', r2: '#d43a2f', r3: '#ff7a52', r4: '#ffc2a0',
      b0: '#16235e', b1: '#2a48a8', b2: '#4f86e8', b3: '#9cc8ff', b4: '#e0f0ff', n0: '#0f3a1c', n1: '#1d6a2c', n2: '#2f8a36', n3: '#4aa83e',
      lime: '#3fbf55', lime2: '#9df09a', paper: '#efe9d8', paper2: '#cfc6ad', paper3: '#9d9378', skin1: '#d9a07c', skin2: '#8a5a3c' };
    const TIER = { common: [P.st4, P.st5, P.st3], uncommon: [P.lime, P.lime2, P.n1], rare: [P.b2, P.b3, P.b1], icon: [P.g3, P.g4, P.g1] };
    const PAYROW = { common: [P.st5, P.st6, P.st3, P.st1], uncommon: [P.lime, P.lime2, P.n1, P.ink], rare: [P.b2, P.b3, P.b1, P.st6], icon: [P.g3, P.g4, P.g1, P.g0] };
    const SHORT = { common: 'A CHOICE', uncommon: 'GIFT OR GAMBLE', rare: 'BIG BOOST', icon: 'LEGEND OFFER' };
    const BAY = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]];
    const CROWN = ['#..#..#', '##.#.##', '#######', '#######', '.#####.'];
    let c = null;
    const R = (x, y, w, h, col) => { c.fillStyle = col; c.fillRect(x | 0, y | 0, w | 0, h | 0); };
    const px = (x, y, col) => R(x, y, 1, 1, col);
    const dith = (x, y, w, h, a, b, t) => { for (let j = 0; j < h; j++) for (let i = 0; i < w; i++) px(x + i, y + j, (BAY[(y + j) & 3][(x + i) & 3] + 0.5) / 16 < t(i, j) ? b : a); };
    const box = (x, y, w, h, fill, ol = P.ink) => { R(x, y, w, h, ol); R(x + 1, y + 1, w - 2, h - 2, fill); };
    const rbox = (x, y, w, h, fill, ol = P.ink, r = 2) => { R(x + r, y, w - 2 * r, h, ol); R(x, y + r, w, h - 2 * r, ol); if (r > 1) R(x + 1, y + 1, w - 2, h - 2, ol);
      R(x + r, y + 1, w - 2 * r, h - 2, fill); R(x + 1, y + r, w - 2, h - 2 * r, fill); if (r > 1) R(x + 2, y + 2, w - 4, h - 4, fill); };
    const circ = (cx, cy, r, col) => { for (let j = -r; j <= r; j++) for (let i = -r; i <= r; i++) if (i * i + j * j <= r * r + r * 0.8) px(cx + i, cy + j, col); };
    const line = (x0, y0, x1, y1, col, t = 1) => { const n = Math.max(Math.abs(x1 - x0), Math.abs(y1 - y0)) || 1; for (let k = 0; k <= n; k++) R(Math.round(x0 + (x1 - x0) * k / n), Math.round(y0 + (y1 - y0) * k / n), t, t, col); };
    const sparkle = (x, y, n, col) => { px(x, y, '#fff'); for (let k = 1; k <= n; k++) { px(x + k, y, col); px(x - k, y, col); px(x, y + k, col); px(x, y - k, col); } };
    // Crisp text: the pixel font drawn once, thresholded to hard pixels, cached as a small bitmap.
    const cache = new Map();
    const glyphs = (s, size) => {
      const key = size + '|' + s; if (cache.has(key)) return cache.get(key);
      const t = document.createElement('canvas'), tx = t.getContext('2d', { willReadFrequently: true });
      tx.font = `${size}px "Silkscreen"`; const w = Math.ceil(tx.measureText(s).width) + 4, h = size + 8;
      t.width = w; t.height = h; tx.font = `${size}px "Silkscreen"`; tx.textBaseline = 'top'; tx.fillText(s, 2, 2);
      const d = tx.getImageData(0, 0, w, h).data, on = new Uint8Array(w * h);
      for (let i = 0; i < w * h; i++) on[i] = d[i * 4 + 3] > 120 ? 1 : 0;
      const g = { w, h, tw: w - 4, on }; cache.set(key, g); return g;
    };
    const textCache = new Map();
    const text = (s, x, y, o = {}) => {
      const g0 = glyphs(s, o.size || 8), ox0 = (o.align === 'c' ? x - Math.round(g0.tw / 2) : o.align === 'r' ? x - g0.tw : x) - 2;
      const key = [s, o.size || 8, o.color, o.outline, o.drop, o.grad ? o.grad.toString() + o.grad(0) + o.grad(6) + o.grad(12) : ''].join('|');
      let spr = textCache.get(key);
      if (!spr) {
        spr = document.createElement('canvas'); spr.width = g0.w + 4; spr.height = g0.h + 4;
        const keep = c; c = spr.getContext('2d'); textRaw(s, 2, 2, { ...o, align: null }); c = keep;
        if (textCache.size > 400) textCache.clear();
        textCache.set(key, spr);
      }
      c.drawImage(spr, Math.round(ox0), Math.round(y) - 2);
      return g0.tw;
    };
    const textRaw = (s, x, y, o = {}) => {
      const g = glyphs(s, o.size || 8), at = (i, j) => i >= 0 && j >= 0 && i < g.w && j < g.h && g.on[j * g.w + i];
      const ox = (o.align === 'c' ? x - Math.round(g.tw / 2) : o.align === 'r' ? x - g.tw : x) - 2, oy = y - 2;
      if (o.drop) for (let j = 0; j < g.h; j++) for (let i = 0; i < g.w; i++) if (at(i, j)) { px(ox + i + 1, oy + j + 1, o.drop); if (o.outline) px(ox + i + 2, oy + j + 2, o.drop); }
      if (o.outline) for (let j = 0; j < g.h; j++) for (let i = 0; i < g.w; i++) if (at(i, j)) for (const [a, b] of [[1, 0], [-1, 0], [0, 1], [0, -1], [1, 1], [-1, -1], [1, -1], [-1, 1]]) if (!at(i + a, j + b)) px(ox + i + a, oy + j + b, o.outline);
      for (let j = 0; j < g.h; j++) for (let i = 0; i < g.w; i++) if (at(i, j)) px(ox + i, oy + j, o.grad ? o.grad(j - 2) : (o.color || P.st6));
      return g.tw;
    };
    const fit = (s, size, max) => { let t = s.toUpperCase(); while (t.length > 1 && glyphs(t, size).tw > max) t = t.slice(0, -1); return t; };

    // Drum paper, dithered darker toward the edges so it reads as a cylinder; and the lit pay row per tier. Cached.
    const drumBgs = {};
    function drumBg(w, h) {
      const k = w + 'x' + h; if (drumBgs[k]) return drumBgs[k];
      const cv = document.createElement('canvas'); cv.width = w; cv.height = h; const keep = c; c = cv.getContext('2d');
      for (let j = 0; j < h; j++) { const dist = Math.abs((j - h / 2) / (h / 2)); for (let i = 0; i < w; i++) { const b = (BAY[j & 3][i & 3] + 0.5) / 16; px(i, j, b < dist * dist * 0.9 ? P.paper3 : b < dist * 0.9 ? P.paper2 : P.paper); } }
      c = keep; return (drumBgs[k] = cv);
    }
    function payBg(t, w, h) {
      const k = t + w + 'x' + h; if (drumBgs[k]) return drumBgs[k];
      const cv = document.createElement('canvas'); cv.width = w; cv.height = h; const keep = c; c = cv.getContext('2d');
      for (let j = 0; j < h; j++) for (let i = 0; i < w; i++) { const b = (BAY[j & 3][i & 3] + 0.5) / 16; px(i, j, j < 2 ? PAYROW[t][1] : j > h - 4 ? PAYROW[t][2] : b < j / h * 0.6 ? PAYROW[t][0] : PAYROW[t][1]); }
      c = keep; return (drumBgs[k] = cv);
    }
    // Stadium behind the machines, drawn once per size (seeded, so it never flickers).
    const bgs = {};
    function stadium(W, H) {
      const k = W + 'x' + H; if (bgs[k]) return bgs[k];
      const cv = document.createElement('canvas'); cv.width = W; cv.height = H; const keep = c; c = cv.getContext('2d');
      let seed = 11; const rnd = () => (seed = (seed * 16807) % 2147483647) / 2147483647;
      const standH = Math.round(H * 0.42), boardY = standH, pitchY = boardY + 11;
      R(0, 0, W, H, P.st0); R(0, 0, W, 9, '#120e1c'); for (let i = 0; i < W; i += 6) R(i, 7, 3, 1, P.st1);
      for (const fx of [24, W - 46]) { box(fx, 1, 22, 7, P.st2); for (let q = 0; q < 5; q++) { R(fx + 2 + q * 4, 3, 3, 3, P.b4); px(fx + 2 + q * 4, 3, '#fff'); } }
      const shirts = [P.r2, P.b2, P.st5, P.g3, P.r1, P.b1, P.st4, P.n3, P.r3];
      for (let y = 10; y < standH; y += 4) { R(0, y, W, 4, y % 8 < 4 ? '#1a1628' : '#1e1a2e');
        for (let x = (y / 4 % 2) * 2; x < W; x += 4) { if (rnd() < 0.12) continue; const sh = shirts[(rnd() * shirts.length) | 0], dim = y < 44 || rnd() < 0.45;
          R(x, y + 2, 3, 2, dim ? (rnd() < 0.5 ? P.st1 : P.st2) : sh); R(x + 1, y, 2, 2, dim ? '#5a4a52' : (rnd() < 0.5 ? P.skin1 : P.skin2)); if (dim && rnd() < 0.3) px(x + 1, y + 3, sh); } }
      for (const [fx, fy, col] of [[W * 0.13, standH * 0.47, P.r2], [W * 0.33, standH * 0.62, P.b2], [W * 0.66, standH * 0.4, P.g3], [W * 0.84, standH * 0.7, P.r2]]) { R(fx, fy, 1, 10, P.st5); R(fx + 1, fy, 6, 4, col); }
      R(0, boardY, W, 11, P.ink);
      const ads = [[P.r1, P.st6, 'VOLLEYO'], [P.b1, P.g3, 'DRAFT & SIM'], [P.g2, P.ink, 'PITCH PANIC'], [P.n1, P.st6, 'FRIENDS LEAGUE']];
      for (let ax = 0, ai = 0; ax < W; ai++) { const [b, f, s] = ads[ai % 4], w = 70 + ((ai * 13) % 20); R(ax, boardY + 1, w - 1, 9, b); text(s, ax + w / 2, boardY + 2, { color: f, align: 'c' }); ax += w; }
      for (let y = pitchY; y < H; y++) { const t = (y - pitchY) / (H - pitchY); for (let x = 0; x < W; x++) px(x, y, Math.floor(((x - W / 2) / (0.6 + t * 0.9) + 400) / 38) % 2 ? P.n2 : P.n3); }
      R(0, pitchY + 4, W, 1, P.st5); R(0, Math.round(H * 0.86), W, 1, '#d8f0d0');
      dith(0, pitchY, W, 8, P.n1, P.n2, (i, j) => j / 8);
      c = keep; return (bgs[k] = cv);
    }

    // One cabinet. m: { x, y, w, state, name, color, rows: [t,t,t], frac, tier, lever (0 up … 1 down), spinning, plate: [l1, l2] }
    function machine(m) {
      const { x, y, w, state } = m, act = state === 'active', wait = state === 'wait', landed = m.tier && !m.spinning;
      const S0 = wait ? P.st2 : P.st1, S1 = wait ? P.st3 : P.st2, S2 = wait ? P.st4 : P.st3;
      const topH = act ? 34 : 26, by = y + topH, reelH = act ? 54 : 42, bh = act ? 128 : 112, footH = act ? 26 : 20, mx = x + (act ? 8 : 6), mw = w - (act ? 16 : 12);
      const glow = landed ? TIER[m.tier] : null;
      for (let j = 0; j < 7; j++) { const half = (w / 2 + 8) * (1 - Math.abs(j - 3) / 4); for (let i = -half; i < half; i++) if (((i | 0) + j) % 2 === 0) px(x + w / 2 + i, by + bh + footH - 1 + j, glow ? glow[2] : P.n0); }
      // marquee with bulbs: chase while spinning, tier colour once landed
      const mc = wait ? [P.st3, P.st4, P.st5] : [P.r1, P.r2, P.r3];
      rbox(mx, y, mw, topH + 2, mc[0], P.ink, 4); R(mx + 3, y + 2, mw - 6, 1, mc[2]); R(mx + 2, y + 3, mw - 4, topH - 4, mc[1]);
      dith(mx + 2, y + topH - 8, mw - 4, 6, mc[1], mc[0], (i, j) => j / 6);
      const on = glow ? glow[1] : act ? P.g4 : wait ? P.st5 : P.g3, off = glow ? glow[2] : wait ? P.st3 : act ? P.g1 : P.r0, phase = m.spinning ? Math.floor(performance.now() / 90) : 0;
      let k = 0; const bulb = (bx, by2) => { const lit = (k + phase) % 2 === 0; R(bx, by2, 2, 2, lit ? on : off); if (lit) px(bx, by2, '#fff'); k++; };
      for (let i = mx + 3; i < mx + mw - 4; i += 5) bulb(i, y + 2); for (let j = y + 7; j < y + topH - 2; j += 5) bulb(mx + mw - 4, j);
      for (let i = mx + mw - 5; i > mx + 2; i -= 5) bulb(i, y + topH - 2); for (let j = y + topH - 7; j > y + 3; j -= 5) bulb(mx + 2, j);
      const sx = mx + 7, sy = y + 7, sw = mw - 14, sh = topH - 12; box(sx, sy, sw, sh, '#0b0914'); R(sx + 1, sy + 1, sw - 2, 1, P.st1);
      const big = act && glyphs(m.name.toUpperCase(), 16).tw <= sw - 8, nm = fit(m.name, big ? 16 : 8, sw - 6);
      text(nm, mx + mw / 2, sy + Math.round((sh - (big ? 16 : 8)) / 2) + 1, big ? { size: 16, color: m.color, outline: P.ink, align: 'c' } : { color: wait ? P.st5 : m.color, drop: P.ink, align: 'c' });
      // body: bevelled steel, gold pillars on the active machine
      rbox(x, by, w, bh + 2, S1, P.ink, act ? 6 : 5); R(x + 2, by + 3, 2, bh - 4, S2); R(x + w - 4, by + 3, 2, bh - 4, S0); R(x + 5, by + 1, w - 10, 1, S2);
      if (act) { for (const gx of [x + 1, x + w - 9]) { R(gx, by + 4, 8, bh - 3, P.g2); R(gx + 1, by + 4, 1, bh - 3, P.g4); R(gx + 2, by + 4, 2, bh - 3, P.g3); R(gx + 6, by + 4, 2, bh - 3, P.g1); R(gx + 7, by + 4, 1, bh - 3, P.g0);
        for (let j = by + 10; j < by + bh; j += 14) { px(gx + 3, j, '#fff'); px(gx + 4, j, P.g4); } }
        R(x + 5, by + 1, w - 10, 3, P.g2); R(x + 6, by + 1, w - 12, 1, P.g4); }
      for (const [rx, ry] of [[x + (act ? 12 : 6), by + 5], [x + w - (act ? 13 : 7), by + 5], [x + (act ? 12 : 6), by + bh - 5], [x + w - (act ? 13 : 7), by + bh - 5]]) { R(rx, ry, 2, 2, P.st0); px(rx, ry, P.st5); }
      // status tag
      const ty = by + 6, [tl, tb, tf, tsh] = m.tag ? m.tag : state === 'done' ? ['DONE', P.lime, P.ink, P.n1] : act ? [m.spinning ? 'GOOD LUCK' : landed ? 'YOU ROLLED' : 'YOUR PULL', P.g3, P.ink, P.g1] : ['WAITING', P.st5, P.st1, P.st3];
      const tw = glyphs(tl, 8).tw + 10, tX = Math.round(x + w / 2 - tw / 2);
      R(x + (act ? 12 : 6), ty + 5, w - (act ? 24 : 12), 1, act ? P.g2 : S0);
      rbox(tX, ty, tw, 12, tb, P.ink, 2); R(tX + 2, ty + 9, tw - 4, 1, tsh); text(tl, tX + tw / 2, ty + 2, { color: tf, align: 'c' });
      // reel window: a paper drum, dithered darker toward its edges so it reads as a cylinder
      const wx = x + (act ? 14 : 9), wy = ty + 16, ww = w - (act ? 28 : 18), wh = reelH, rh = Math.floor((wh - 2) / 3);
      rbox(wx - 3, wy - 3, ww + 6, wh + 6, P.st0, P.ink, 3); R(wx - 1, wy - 2, ww + 2, 1, S0); R(wx - 2, wy + wh + 1, ww + 4, 1, S2); R(wx, wy, ww, wh, P.ink);
      c.save(); c.beginPath(); c.rect(wx + 1, wy + 1, ww - 2, wh - 2); c.clip();
      const off2 = Math.round(m.frac * rh);
      c.drawImage(drumBg(ww - 2, wh), wx + 1, wy);
      for (let i = -1; i < 4; i++) {
        const t = m.rows[i + 1], ry = wy + 1 + i * rh - off2; if (!t) continue;
        const pay = i === 1 && landed && !m.frac;
        if (pay) c.drawImage(payBg(t, ww - 2, rh), wx + 1, ry);
        const tc = TIER[t], ix = wx + 6, iy = ry + Math.round(rh / 2) - 4;
        box(ix, iy, 8, 8, tc[0]); R(ix + 1, iy + 1, 6, 1, tc[1]); R(ix + 1, iy + 1, 1, 6, tc[1]); R(ix + 6, iy + 2, 1, 5, tc[2]); R(ix + 2, iy + 6, 5, 1, tc[2]);
        text(pay ? TIERS[t].label.toUpperCase() : TIERS[t].label, ix + 13, ry + Math.round(rh / 2) - 4, { color: pay ? PAYROW[t][3] : P.st1, drop: pay && t === 'rare' ? P.b0 : null });
      }
      if (m.spinning) for (let j = wy + 1; j < wy + wh - 1; j += 2) R(wx + 1, j, ww - 2, 1, 'rgba(20,15,31,0.18)'); // motion blur lines
      c.restore();
      const py = wy + 1 + rh; R(wx, py - 1, ww, 1, P.r2); R(wx, py + rh, ww, 1, P.r2);
      for (let q = 0; q < 4; q++) { R(wx - 3 + q, py + rh / 2 - 3 + q, 1, 7 - 2 * q, P.r2); R(wx + ww + 2 - q, py + rh / 2 - 3 + q, 1, 7 - 2 * q, P.r2); }
      for (let q = 0; q < 10; q++) px(wx + ww - 14 + q, wy + 2, '#fff');
      // Icon or Rare on the active machine: the pay row bursts out of the window
      if (act && landed && (m.tier === 'icon' || m.tier === 'rare')) {
        const [a, b2, d2, e] = m.tier === 'icon' ? [P.g2, P.g4, P.g1, P.g0] : [P.b2, P.b4, P.b1, P.b0], tl2 = m.tier === 'icon' ? P.g3 : P.b3;
        const gx = wx - 8, gy = py - 3, gw = ww + 16, gh = rh + 6;
        rbox(gx, gy, gw, gh, a, e, 3); R(gx + 2, gy + 1, gw - 4, 2, b2); R(gx + 2, gy + 3, gw - 4, 3, tl2); dith(gx + 2, gy + gh - 7, gw - 4, 5, a, d2, (i, j) => j / 5);
        for (let q = 0; q < gw - 8; q += 9) px(gx + 4 + q, gy + 2, '#fff');
        box(gx + 6, gy + gh / 2 - 6, 13, 12, d2); R(gx + 7, gy + gh / 2 - 5, 11, 10, tl2);
        CROWN.forEach((row, j) => [...row].forEach((ch, i) => { if (ch === '#') px(gx + 9 + i, gy + gh / 2 - 3 + j, e); }));
        text(TIERS[m.tier].label.toUpperCase(), gx + 24, gy + Math.round(gh / 2) - 8, { size: 16, color: e, drop: b2 });
        for (const [ax, dir] of [[gx - 12, 1], [gx + gw + 3, -1]]) { const cy = gy + gh / 2; R(dir > 0 ? ax : ax + 3, cy - 1, 6, 2, tl2); for (let q = 0; q < 5; q++) R(dir > 0 ? ax + 6 + q : ax + 2 - q, cy - 4 + q, 1, 8 - 2 * q, b2); }
        sparkle(gx + gw - 10, gy - 4, 3, b2); sparkle(gx + 2, gy + gh + 3, 2, b2); sparkle(gx + gw + 6, gy + gh + 5, 2, tl2); sparkle(gx + gw / 2, gy - 6, 2, '#fff');
      }
      // buttons, plate, foot
      const bty = wy + wh + 8, bcols = wait ? [[P.st4, P.st5, P.st2], [P.st4, P.st5, P.st2], [P.r2, P.r3, P.r0]] : [[P.b2, P.b3, P.b0], [P.lime, P.lime2, P.n1], [P.r2, P.r3, P.r0]];
      const bw2 = act ? 16 : 12, gap = act ? 10 : 8; let bx = Math.round(x + w / 2 - (3 * bw2 + 2 * gap) / 2);
      for (const [mm, l, d] of bcols) { rbox(bx, bty, bw2, 8, mm, P.ink, 2); R(bx + 2, bty + 1, bw2 - 4, 1, l); R(bx + 1, bty + 6, bw2 - 2, 1, d); R(bx + 1, bty + 8, bw2 - 2, 1, P.st0); bx += bw2 + gap; }
      const lx = x + (act ? 14 : 8), ly = bty + 13, lw = w - (act ? 28 : 16), lh = act ? 20 : 24;
      rbox(lx, ly, lw, lh, act ? '#1a140a' : wait ? P.st2 : '#0e0c18', act ? P.g2 : P.ink, 2);
      const [l1, l2, c1] = m.plate;
      if (act) { R(lx + 1, ly + 1, lw - 2, 1, P.g4); text(fit(l1, 8, lw - 6), lx + lw / 2, ly + 4, { color: c1 || P.g3, align: 'c' }); if (l2) text(fit(l2, 8, lw - 6), lx + lw / 2, ly + 11, { color: P.g1, align: 'c' }); }
      else { text(fit(l1, 8, lw - 8), lx + 4, ly + (l2 ? 4 : 8), { color: c1 || P.st5 }); if (l2) text(fit(l2, 8, lw - 8), lx + 4, ly + 13, { color: P.st5 }); }
      const fy = by + bh + 1; rbox(x + 2, fy, w - 4, footH, P.st1, P.ink, 2); R(x + 3, fy + 1, w - 6, 1, S2);
      if (act) for (const gx of [x + 2, x + w - 10]) { R(gx + 1, fy + 1, 7, footH - 2, P.g2); R(gx + 2, fy + 1, 1, footH - 2, P.g4); R(gx + 6, fy + 1, 2, footH - 2, P.g1); }
      const fx = x + (act ? 14 : 8); for (let q = 0; q < (act ? 5 : 4); q++) R(fx, fy + 4 + q * 3, act ? 14 : 10, 1, P.ink);
      const dx = x + w / 2 - (act ? 16 : 11), dw = act ? 32 : 22; box(dx, fy + 4, dw, footH - 9, P.ink); R(dx + 1, fy + 4, dw - 2, 1, P.st3); R(dx + 2, fy + 5 + Math.round((footH - 11) / 2), dw - 4, 1, P.st2);
      const cx = x + w - (act ? 22 : 16), cy = fy + Math.round(footH / 2); circ(cx, cy, act ? 5 : 4, P.g1); circ(cx, cy, act ? 4 : 3, P.g3); px(cx - 1, cy - 2, P.g4); R(cx, cy - 1, 1, 3, P.g1);
      // lever: upright, or leaning out while pulled
      const lvx = x + w, lvy = by + 44;
      box(lvx, lvy + 18, 8, 16, P.st3); R(lvx + 1, lvy + 19, 2, 14, P.st5); R(lvx + 6, lvy + 19, 1, 14, P.st1); box(lvx + 1, lvy + 32, 6, 5, P.st2);
      if (act && m.lever > 0) {
        const t = m.lever, ex = lvx + 4 + Math.round(12 * t), ey = lvy - 10 + Math.round(36 * t);
        line(lvx + 4, lvy + 20, ex, ey, P.ink, 3); line(lvx + 5, lvy + 20, ex + 1, ey + 1, P.st5, 1);
        circ(ex + 1, ey - 4, 7, P.ink); circ(ex + 1, ey - 4, 6, P.r1); circ(ex, ey - 5, 5, P.r2); circ(ex - 1, ey - 6, 3, P.r3); px(ex - 3, ey - 8, '#fff');
        text('CLICK!', lvx + 2, lvy - 38, { color: P.st6, outline: P.ink, drop: P.ink });
        if (t > 0.5) for (const [a, b, cc, d] of [[16, 4, 22, 0], [18, 12, 25, 12]]) line(lvx + a, lvy + b, lvx + cc, lvy + d, P.g4, 1);
      } else {
        line(lvx + 4, lvy + 20, lvx + 4, lvy - 6, P.ink, 3); R(lvx + 4, lvy - 5, 1, 24, P.st5);
        const r = act ? 6 : 5; circ(lvx + 4, lvy - 10, r, P.ink); circ(lvx + 4, lvy - 10, r - 1, P.r1); circ(lvx + 3, lvy - 11, r - 2, P.r2); px(lvx + 2, lvy - 12, P.r4);
        if (act && !landed && !m.spinning) text('PULL!', lvx - 2, lvy - 28, { color: P.g4, outline: P.ink, drop: P.ink });
      }
      if (act && m.spinning && m.lever <= 0) text('SPIN!', lvx + 2, lvy + 42, { color: P.g4, outline: P.ink, drop: P.ink });
    }

    // Icon hit (Fredrik, 14 Dec): the cabinet shakes harder as the reel slows, then blows up in light,
    // a shock ring, sparks and coins. The machine itself survives so the card can follow.
    function boom(m) {
      const t = m.boomT, act = m.state === 'active', w = m.w, cx = m.x + w / 2, cy = m.y + (act ? 120 : 100);
      if (t < 140) { c.fillStyle = `rgba(255,248,210,${0.9 * (1 - t / 140)})`; c.fillRect(m.x - 10, m.y - 6, w + 20, act ? 210 : 180); }
      if (t < 360) { const r1 = 8 + t / 9; circ(cx, cy, Math.round(r1), t < 120 ? '#ffffff' : t < 240 ? P.g4 : P.g3); circ(cx, cy, Math.round(r1 * 0.6), t < 200 ? '#ffffff' : P.g4); if (t > 200) for (let a = 0; a < 24; a++) { const an = a / 24 * Math.PI * 2; R(cx + Math.cos(an) * r1, cy + Math.sin(an) * r1, 3, 3, P.r2); } }
      const ring = 6 + t / 3.2;
      if (t < 520) for (let a = 0; a < 96; a++) { const an = a / 96 * Math.PI * 2; R(Math.round(cx + Math.cos(an) * ring), Math.round(cy + Math.sin(an) * ring * 0.8), 2, 2, t < 260 ? P.g4 : P.g2); }
      let seed = (m.x * 31 + 7) | 0; const rnd = () => ((seed = (seed * 16807) % 2147483647) / 2147483647);
      const cols = [P.g4, P.g3, P.g2, '#ffffff', P.r3, P.r2];
      for (let i = 0; i < (act ? 140 : 70); i++) {
        const an = rnd() * Math.PI * 2, sp = 0.08 + rnd() * 0.2, life = 600 + rnd() * 1000, sz = 2 + Math.floor(rnd() * 3), col = cols[Math.floor(rnd() * cols.length)];
        if (t > life) continue;
        const x = cx + Math.cos(an) * sp * t, y = cy + Math.sin(an) * sp * t * 0.9 + 0.00012 * t * t;
        if (t > life * 0.7 && (i + Math.floor(t / 60)) % 2) continue; // flicker out
        R(x, y, sz, sz, col);
      }
      for (let i = 0; i < (act ? 14 : 8); i++) { // machine debris: chunks of steel and gold fly off
        const an = -Math.PI / 2 + (rnd() - 0.5) * 3.2, sp = 0.1 + rnd() * 0.12, x = cx + Math.cos(an) * sp * t, y = cy + Math.sin(an) * sp * t + 0.0003 * t * t;
        if (t > 1500) continue; const big = Math.floor(t / 80 + i) % 2;
        box(x, y, big ? 7 : 5, big ? 4 : 6, i % 3 ? P.st3 : P.g2); px(x + 1, y + 1, i % 3 ? P.st5 : P.g4);
      }
      for (let i = 0; i < (act ? 12 : 6); i++) { // coins
        const an = -Math.PI / 2 + (rnd() - 0.5) * 2.4, sp = 0.09 + rnd() * 0.08, x = cx + Math.cos(an) * sp * t, y = cy + Math.sin(an) * sp * t + 0.00022 * t * t;
        if (t > 1500) continue; const flip = Math.floor(t / 90 + i) % 3;
        R(x - 1, y - 2, flip ? 3 : 1, 5, P.ink); R(x, y - 1, flip ? 1 : 0, 3, P.g4); if (flip) { R(x - 1, y - 1, 3, 3, P.g3); px(x - 1, y - 1, P.g4); }
      }
      if (t > 120 && t < 1500 && (t < 1100 || Math.floor(t / 80) % 2)) text('ICON!', cx, m.y + (act ? 2 : 4) - Math.round(Math.min(6, (t - 120) / 30)), { size: act ? 32 : 16, outline: P.ink, drop: P.ink, align: 'c', grad: j => (j < (act ? 10 : 5) ? '#fff' : j < (act ? 18 : 9) ? P.g4 : P.g3) });
    }
    // view: { W, H, title, sub, left, right, active, arrows }
    function draw(cv, view) {
      const { W, H } = view;
      if (cv.width !== W || cv.height !== H) { cv.width = W; cv.height = H; }
      c = cv.getContext('2d'); c.imageSmoothingEnabled = false;
      c.drawImage(stadium(W, H), 0, 0);
      text(view.title, W / 2, 6, { size: 16, outline: P.ink, drop: P.ink, align: 'c', grad: j => (j < 5 ? P.g4 : j < 9 ? P.g3 : P.g2) });
      text(view.sub, W / 2, 27, { color: P.st6, outline: P.ink, align: 'c' });
      [view.left, view.right, view.active].forEach(m => {
        if (!m) return;
        const k = m.shake || 0;
        if (k) { c.save(); c.translate(Math.round((Math.random() * 2 - 1) * 3 * k), Math.round((Math.random() * 2 - 1) * 2 * k)); }
        machine(m);
        if (k) c.restore();
        if (m.boomT !== undefined && m.boomT >= 0 && m.boomT < 1800) boom(m);
      });
      if (view.arrows) for (const [nx, dir] of [[2, -1], [W - 12, 1]]) for (let q = 0; q < 10; q++) { const h = 20 - 2 * q; R(dir < 0 ? nx + 9 - q : nx + q, 150 - h / 2, 1, h, q % 2 ? P.st5 : P.st6); }
    }
    return { draw };
  })();
  const slotTok = d => `${d.managerId}|${d.id}`;
  const slotWall = s => `<section class="slotwall"><button class="slotcv-btn" data-act="slotPull" aria-label="Pull the lever"><canvas class="slotcv" aria-hidden="true"></canvas></button>${humans(s).length > 3 ? '<button class="slotnav l" data-act="slotPage" data-val="-1" aria-label="Show other machines"></button><button class="slotnav r" data-act="slotPage" data-val="1" aria-label="Show other machines"></button>' : ''}<p class="sr-only" aria-live="polite"></p></section>`;
  const tierPanel = (s, d) => (d.tier ? slotWall(s) : '');
  const SLOT_FIXED = [['rare', 'common', 'uncommon', 'common', 'uncommon'], ['common', 'uncommon', 'rare', 'common', 'icon']];
  const lastTier = m => { const id = m.usedDilemmas[m.usedDilemmas.length - 1]; return id && DILEMMAS[id] ? tierOfKind(DILEMMAS[id].kind) : null; };
  const TAG = { done: ['DONE', '#3fbf55', '#140f1f', '#1d6a2c'], spin: ['SPINNING', '#f6c543', '#140f1f', '#9c5a14'], choosing: ['CHOOSING', '#9cc8ff', '#140f1f', '#2a48a8'] };
  // Draws every visible machine. Local play: the manager whose turn it is stands in the middle.
  // Online (parallel cards): your own machine stands in the middle and friends' machines spin as they pull.
  function mountSlots(s, d) {
    const cv = document.querySelector('.slotcv');
    if (!cv) return;
    if (document.fonts && !document.fonts.check('8px "Silkscreen"')) { document.fonts.load('8px "Silkscreen"').then(() => { if (cv.isConnected) { const v = parView(Store.get()); mountSlots(v, v.dilemma.current); } }); return; }
    const par = !!s.dilemma.cards, hs = humans(s), meId = par ? parMe(s) : d && d.managerId, act = managerById(s, meId);
    if (!act) return;
    const key = `${s.season.chunkIdx}|${par ? 'par' : meId}`;
    if (!local.slot || local.slot.key !== key) local.slot = { key, page: 0, items: {}, start: {}, raf: 0, landedSeen: false };
    const sl = local.slot, ms = CONFIG.tierSpinMs;
    const wide = cv.parentElement.clientWidth >= 620, W = wide ? 456 : 200, H = wide ? 264 : 252;
    const scale = cv.parentElement.clientWidth >= W * 2 ? Math.min(3, Math.floor(cv.parentElement.clientWidth / W)) : cv.parentElement.clientWidth / W;
    cv.style.width = `${Math.floor(W * scale)}px`; cv.style.height = `${Math.floor(H * scale)}px`;
    const cardOf = mid => (par ? (!s.dilemma.chosen[mid] && s.dilemma.cards[mid]) || null : mid === meId ? d : null);
    const isDone = mid => (par ? !s.dilemma.cards[mid] || !!s.dilemma.chosen[mid] : !s.dilemma.queue.includes(mid));
    const tierOf = m => (par && s.dilemma.cards[m.id] ? s.dilemma.cards[m.id].tier || null : lastTier(m));
    // When did this manager's reel start? Your own pull is timed here; friends' pulls when they first show up.
    const startOf = mid => {
      const c = cardOf(mid);
      if (!c) return null;
      if (mid === meId) { const r = local.reels[tierKey(s, c)]; if (r && r.token === slotTok(c)) return r.endsAt - ms; return par && s.dilemma.pulled[mid] ? 0 : null; }
      if (par && s.dilemma.pulled[mid]) { if (sl.start[mid] === undefined) sl.start[mid] = Date.now() + 150; return sl.start[mid]; }
      return null;
    };
    const reel = (mid, tier, start, now) => {
      if (!sl.items[mid]) { const it = Array.from({ length: 30 }, () => TIER_REEL[Math.floor(Math.random() * TIER_REEL.length)]); it[24] = tier; sl.items[mid] = it; }
      const p = start === null ? 0 : Math.min(1, Math.max(0, (now - start) / ms)), pos = start === null ? 2 : 2 + 22 * (1 - Math.pow(1 - p, 3)), f = Math.floor(pos);
      return { rows: sl.items[mid].slice(f - 2, f + 3), frac: pos - f, landed: start !== null && p >= 1, spinning: start !== null && p < 1,
        shake: tier === 'icon' && start !== null && p > 0.55 && p < 1 && !calm() ? (p - 0.55) / 0.45 : 0, boomT: tier === 'icon' && start !== null && p >= 1 && !calm() ? now - start - ms : undefined };
    };
    const others = hs.filter(m => m !== act).sort((a, b) => isDone(b.id) - isDone(a.id));
    const pages = Math.max(1, Math.ceil(others.length / 2)), page = ((sl.page % pages) + pages) % pages;
    const pair = wide ? others.slice(page * 2, page * 2 + 2) : [];
    const side = (m, i, now) => {
      const base = { x: i ? 326 : 34, y: 86, w: 96, name: m.name, color: m.color, lever: 0 }, c = cardOf(m.id);
      if (isDone(m.id) || !c) { const t = isDone(m.id) ? tierOf(m) : null, rows = SLOT_FIXED[i % 2].slice(); if (t) rows[2] = t;
        return { ...base, state: isDone(m.id) ? 'done' : 'wait', rows, frac: 0, tier: t, plate: isDone(m.id) ? (t ? [TIERS[t].label.toUpperCase(), 'ROLLED', TIER_PLATE[t]] : ['DONE', '']) : ['NOT ROLLED', ''] }; }
      const r = reel(m.id, c.tier, startOf(m.id), now);
      if (!r.spinning && !r.landed) return { ...base, state: 'wait', rows: SLOT_FIXED[i % 2], frac: 0, tier: null, plate: ['NOT ROLLED', ''] };
      return { ...base, state: 'done', tag: r.spinning ? TAG.spin : TAG.choosing, shake: r.shake, boomT: r.boomT, rows: r.rows, frac: r.landed ? 0 : r.frac, tier: r.landed ? c.tier : null, spinning: r.spinning,
        plate: r.landed ? [TIERS[c.tier].label.toUpperCase(), 'CHOOSING', TIER_PLATE[c.tier]] : ['SPINNING', ''] };
    };
    const frame = () => {
      if (!cv.isConnected) return;
      const now = Date.now(), mine = cardOf(meId);
      let active, sub, busy = false;
      if (!mine) { // online, your card is done: your machine keeps its roll
        const t = tierOf(act), rows = SLOT_FIXED[0].slice(); if (t) rows[2] = t;
        active = { state: 'active', tag: TAG.done, rows, frac: 0, tier: t, lever: 0, plate: t ? [TIERS[t].label.toUpperCase(), 'DONE', TIER_PLATE[t]] : ['DONE', ''] };
        sub = 'WAITING FOR FRIENDS';
      } else {
        const st = startOf(meId), r = reel(meId, mine.tier, st, now), since = st === null ? 1e9 : now - (st - 150);
        const lever = calm() ? 0 : since < 120 ? since / 120 : since < 220 ? 1 : since < 520 ? 1 - (since - 220) / 300 : 0;
        busy = r.spinning || since < 600 || (r.boomT !== undefined && r.boomT < 1800);
        active = { state: 'active', shake: r.shake, boomT: r.boomT, rows: r.rows, frac: r.landed ? 0 : r.frac, tier: r.landed ? mine.tier : null, spinning: r.spinning, lever,
          plate: r.landed ? [TIERS[mine.tier].label.toUpperCase(), SLOT_SHORT[mine.tier], TIER_PLATE[mine.tier]] : r.spinning ? ['GOOD LUCK', ''] : ['PULL THE LEVER', 'TAP OR SPACE'] };
        sub = r.landed ? `${act.name.toUpperCase()} ROLLED ${TIERS[mine.tier].label.toUpperCase()}` : wide ? (par ? 'PULL THE LEVER. EVERYONE ROLLS AT ONCE.' : 'PULL THE LEVER. FRIENDS SHOW THEIR ROLLS.') : 'PULL THE LEVER';
        if (r.landed && !sl.landedSeen) {
          sl.landedSeen = true;
          const card = document.querySelector('.ecard.await');
          if (card) { card.classList.remove('await'); card.scrollIntoView({ behavior: calm() ? 'auto' : 'smooth', block: 'nearest' }); }
          const live = document.querySelector('.slotwall .sr-only'); if (live) live.textContent = `Rolled ${TIERS[mine.tier].label}`;
        }
      }
      const sides = pair.map((m, i) => side(m, i, now));
      busy = busy || sides.some(x => x.spinning || (x.boomT !== undefined && x.boomT < 1800));
      Slots.draw(cv, { W, H, title: 'REWARD ROLL', sub, left: sides[0], right: sides[1], active: { x: wide ? 164 : 24, y: 48, w: 128, name: act.name, color: act.color, ...active } });
      if (busy) sl.raf = requestAnimationFrame(frame);
    };
    cancelAnimationFrame(sl.raf);
    frame();
  }
  function pullSlot(s) {
    const d = s.dilemma.current;
    if (!d || !d.tier || !document.querySelector('.slotcv')) return;
    const key = tierKey(s, d), r = local.reels[key];
    if (r && r.token === slotTok(d)) return;
    local.reels[key] = { token: slotTok(d), endsAt: calm() ? Date.now() - 1 : Date.now() + 150 + CONFIG.tierSpinMs };
    if (s.dilemma.cards) dispatch('PULL_SLOT', { mid: d.managerId });
    mountSlots(parView(Store.get()), parView(Store.get()).dilemma.current || d);
  }
  const await_ = (s, d) => (d.tier && !tierLanded(s, d) ? ' await' : '');

  // Winter window: one row per offered slot, tap to toggle a signing, confirm any 0–3. Selection is UI-only until confirmed.
  function viewWinter(s, d, m) {
    const key = `${d.managerId}|${s.season.chunkIdx}`;
    if (!local.winter || local.winter.key !== key) local.winter = { key, sel: [] };
    const sel = local.winter.sel, offers = d.ctx.offers;
    const rows = offers.map((o, i) => {
      const out = P(o.out), inn = P(o.in), f = Sim.fitness(s, o.out).status, on = sel.includes(i);
      const diff = inn.rating - out.rating;
      return `<button class="wrow ${on ? 'on' : ''}" data-act="winterToggle" data-val="${i}" aria-pressed="${on}">
        <span class="wslot">${SLOT_TYPES[o.type].label}</span>
        <span class="wp">${portrait(out, 'xs')}<span><b>${esc(abbrName(out.name))}</b><small>${rt(out.rating)}${f !== 'fit' ? ` ${f === 'injured' ? icon('cross', 'bad') + 'injured' : icon('tired', 'warnc') + 'tired'}` : ''}</small></span></span>
        ${icon('arrow', 'warr')}
        <span class="wp">${portrait(inn, 'xs')}<span><b>${esc(abbrName(inn.name))}</b><small>${rt(inn.rating)} ${inn.age} yrs · ${DB.clubs[inn.club].short}</small>${mateGain(m.slots.map((sl, j) => { const k = offers.findIndex(x => x.slotIdx === j); return k >= 0 && sel.includes(k) && k !== i ? offers[k].in : sl.playerId; }).filter((id, j) => j !== o.slotIdx), inn)}</span></span>
        <span class="wdiff ${diff > 0 ? 'up' : diff < 0 ? 'down' : ''}">${diff > 0 ? '+' : ''}${diff}</span>
        <span class="wcheck">${on ? icon('check') : ''}</span></button>`;
    }).join('');
    return `<div class="fade-in">${dHead(s)}<div class="dilemma"><section class="panel ecard ev-vinter" style="--k:${KIND_COLOR.vinter}">
      <div class="ehead">${kindChip('vinter')}<span class="muted">for <b style="color:${m.color}">${esc(m.teamName)}</b></span>${cardTimer(d)}</div>
      <h2 class="ph">${esc(d.title)}</h2><p>${esc(d.text)}</p>
      <div class="wlist">${rows}</div>
      <button class="btn primary big wide" data-act="winterConfirm">${PIX_ARROW}${sel.length ? `Sign ${sel.length} ${sel.length === 1 ? 'player' : 'players'}` : 'Keep my squad'}</button>
      <p class="muted small timeout-note">If time runs out: no transfers.</p></section></div>${upNext(s)}</div>`;
  }
  // Relic pick: three tilted cards with a big sprite; the safe pick is tagged.
  // How well each relic fits this team right now: one short fact per relic, shown on the pick cards (Fredrik, 13 Dec: "see my team to judge synergies").
  function relicFit(s, m, r) {
    const xi = m.slots.map(sl => ({ type: sl.type, p: P(sl.playerId) }));
    const n = f => xi.filter(f).length;
    const WIDE = ['RB', 'LB', 'RWB', 'LWB', 'RM', 'LM', 'RW', 'LW'];
    const games = s.season.results.filter(x => x.home === m.id || x.away === m.id);
    const rec = list => { let w = 0, d = 0, l = 0; list.forEach(x => { const [gf, ga] = x.home === m.id ? [x.hg, x.ag] : [x.ag, x.hg]; if (gf > ga) w++; else if (gf === ga) d++; else l++; }); return `${w}W ${d}D ${l}L`; };
    const me = Sim.power(Sim.lineup(s, m)), clubs = leagueClubIds(s).filter(c => s.season.table['c:' + c]).map(c => Sim.power(clubLineup(c)));
    const pos = Sim.sortedTable(s).findIndex(t => t.id === m.id) + 1;
    const leftVsFriends = s.season.schedule.slice(s.season.week).flat().filter(([h, a]) => (h === m.id && !isClub(a)) || (a === m.id && !isClub(h))).length;
    const best = g => xi.filter(x => POS_GROUPS[g].positions.includes(x.p.positions[0])).sort((a, b) => b.p.rating - a.p.rating)[0];
    switch (r) {
      case 'boot': { const b = best('ATTK'); return b ? `Your best attacker: ${abbrName(b.p.name)} ${b.p.rating}` : 'You have no attacker'; }
      case 'baton': return `${n(x => SLOT_TYPES[x.type].line === 'mid')} midfielders in your XI`;
      case 'knife': return `${clubs.filter(c => c.atk > me.atk).length} of ${clubs.length} clubs attack better than you`;
      case 'wall': return `${clubs.filter(c => c.dfn > me.dfn).length} of ${clubs.length} clubs defend better than you`;
      case 'tape': return `${n(x => x.p.age >= 30)} starters aged 30+ (they get injured and tired more)`;
      case 'magnet': return `Home so far: ${rec(games.filter(x => x.home === m.id))}`;
      case 'scope': { const p0 = (s.season.bench[m.id] || {}).plus || 0; return m.relics.includes('scope') ? `Bench players now +${p0 + CONFIG.relic.scope} when they cover` : `Bench players now +${p0} when they cover, +${p0 + CONFIG.relic.scope} with this`; }
      case 'gloves': { const g = xi.find(x => x.type === 'GK'); return `Your keeper: ${abbrName(g.p.name)} ${g.p.rating}`; }
      case 'sling': return pos > 1 ? `${pos - 1} ${pos === 2 ? 'team is' : 'teams are'} above you (you are ${pos}.)` : 'You are top: no teams above you';
      case 'academy': return `${n(x => x.p.age <= 23)} of your XI are 23 or under`;
      case 'oldguard': return `${n(x => x.p.age >= 30)} of your XI are 30 or over`;
      case 'chalk': return `${n(x => WIDE.includes(x.type))} of your XI play wide`;
      case 'scarf': return `Away so far: ${rec(games.filter(x => x.away === m.id))}`;
      case 'horn': return `${leftVsFriends} ${leftVsFriends === 1 ? 'match' : 'matches'} left against friends`;
      case 'drum': return `Form: ${s.season.table[m.id].form.slice(-5).join(' ') || 'no games yet'}`;
    }
    return '';
  }
  // Slots a relic acts on, lit up on "Your team" while the card is hovered or focused.
  function relicAffects(m, r) {
    const idx = m.slots.map((sl, i) => ({ i, type: sl.type, p: P(sl.playerId) }));
    const WIDE = ['RB', 'LB', 'RWB', 'LWB', 'RM', 'LM', 'RW', 'LW'];
    const pick = f => idx.filter(f).map(x => x.i);
    if (r === 'boot') { const b = idx.filter(x => POS_GROUPS.ATTK.positions.includes(x.p.positions[0])).sort((a, c) => c.p.rating - a.p.rating)[0]; return b ? [b.i] : []; }
    if (r === 'gloves') return pick(x => x.type === 'GK');
    if (r === 'academy') return pick(x => x.p.age <= 23);
    if (r === 'oldguard' || r === 'tape') return pick(x => x.p.age >= 30);
    if (r === 'chalk') return pick(x => WIDE.includes(x.type));
    if (r === 'baton') return pick(x => SLOT_TYPES[x.type].line === 'mid');
    if (r === 'wall') return pick(x => ['def', 'gk'].includes(SLOT_TYPES[x.type].line));
    return [];
  }
  function viewRelic(s, d, m) {
    const opts = d.options.filter(o => RELICS[o.key]), skip = d.options.find(o => o.key === 'skip');
    const owned = m.relics.map(r => `<span class="chip relic">${sprite(r)}${esc(RELICS[r].name)}</span>`).join('') || '<span class="muted">None yet</span>';
    return `<div class="fade-in">${dHead(s)}<div class="relic-pick">
      <section class="panel relic-head"><div class="ehead"><h1 class="ph">${esc(d.title)}</h1><span class="muted">${esc(m.name)}, pick one for <b style="color:${m.color}">${esc(m.teamName)}</b>.</span>${cardTimer(d)}</div>
      <p class="muted small">${esc(d.text)}<span class="timeout-note"> If time runs out: "${esc(d.options.find(o => o.key === d.safe).label)}".</span></p></section>
      <div class="rcards">${opts.map((o, i) => `<button class="rcard ${['tilt-l', 'tilt-r', 'tilt-l'][i % 3]}" data-act="choose" data-val="${o.key}" data-hl="${relicAffects(m, o.key).join(',')}"><span class="rart">${sprite(o.key, 'xl')}</span><b class="ph">${esc(o.label)}${o.key === d.safe ? ' <span class="safe">Safe</span>' : ''}</b><span class="rbuild">${esc(o.desc)}</span><span class="fx">${fxHtml(o.fx)}</span><span class="rfit">${esc(relicFit(s, m, o.key))}</span></button>`).join('')}</div>
      <div class="relic-foot"><div class="rf-left"><section class="panel tilt-l"><h3 class="ph">Your relics ${m.relics.length}/${CONFIG.maxRelics}</h3><div class="row">${owned}</div>${skip ? `<button class="btn" data-act="choose" data-val="skip">${esc(skip.label)}</button>` : ''}</section>
        <details class="panel myteam"${typeof innerWidth === 'number' && innerWidth > 760 ? ' open' : ''}><summary><h3 class="ph">Your team</h3><span class="muted">${m.formation} · ${ordinal(Sim.sortedTable(s).findIndex(t => t.id === m.id) + 1)} in the table</span></summary>${pitch(s, m, { mini: true, fitness: true })}</details></div>
        <details class="panel tilt-r allrel"${typeof innerWidth === 'number' && innerWidth > 760 ? ' open' : ''}><summary><h3 class="ph">All relics</h3></summary><div class="rgrid">${Object.keys(RELICS).map(r => `<span class="rl ${m.relics.includes(r) ? 'own' : ''}" title="${esc(RELICS[r].fx)}">${sprite(r)}<small>${esc(RELICS[r].name)}</small></span>`).join('')}</div></details></div></div></div>`;
  }
  // Icon card: two legends as big gold cards, the bench you give up, and a plain "keep" button.
  function viewIcon(s, d, m) {
    const b = s.season.bench[m.id];
    const cards = d.ctx.offers.map((o, i) => { const p = P(o.in), out = P(o.out);
      return `<button class="icard ${i % 2 ? 'tilt-r' : 'tilt-l'}" data-act="choose" data-val="${i}"><span class="ishirt">${playerShirt(p)}</span><span class="irt">${p.rating}</span>
        <b class="ph">${esc(p.name)}</b><small>${esc(p.positions.map(x => POS_LABEL[x]).join('/'))}</small><span class="iout">Replaces ${esc(abbrName(out.name))} ${out.rating}</span><span class="fx imor">Team +${Math.round(CONFIG.iconMorale * 100)} % morale</span>${(() => { const n = iconLinks(m, p, o.slotIdx), on = n >= CONFIG.iconLinkNeed;
        return `<span class="ilink ${on ? 'on' : ''}">${p.clubs.map(c => badge(c, 'xs')).join('')} ${n}/${CONFIG.iconLinkNeed} old teammates${on ? ` · +${CONFIG.iconLinkBonus} rating` : ''}</span>`; })()}</button>`; }).join('');
    return `<div class="fade-in">${dHead(s)}${tierPanel(s, d)}<div class="event-grid">${upNext(s) || '<span></span>'}
      <div class="dilemma"><section class="panel ecard ev-ikon${await_(s, d)}" style="--k:${KIND_COLOR.ikon}">
      <div class="ehead">${kindChip('ikon')}<span class="muted">for <b style="color:${m.color}">${esc(m.teamName)}</b></span>${cardTimer(d)}</div>
      <h2 class="ph">${esc(d.title)}</h2><p>${esc(d.text)}</p>
      <div class="icards">${cards}</div>
      <div class="ilose"><span class="muted small">You give up</span>${b.pids.map(pid => `<span class="chip">${portrait(P(pid), 'xs')}${esc(abbrName(P(pid).name))} ${P(pid).rating}</span>`).join('')}</div>
      <button class="btn wide" data-act="choose" data-val="keep">Keep my bench</button>
      <p class="muted small timeout-note">If time runs out: "Keep my bench".</p></section></div>${legend()}</div></div>`;
  }
  // Cup night: this round's results (managers first), a prize reel for every human who won, then on to the cards.
  const PRIZE_LOOK = { boost: 'star', swap: 'boot', heal: 'cross', magic: 'sjelden', shelf: 'chest', legend: 'ikon' };
  const prizeItem = k => { const t = CUP_PRIZES[k].tier, c = t === 'bad' ? 'var(--bad)' : TIER_LOOK[t][1]; return `${sprite(PRIZE_LOOK[k])}<span data-tier="${t}" style="color:${c}">${esc(CUP_PRIZES[k].label)}</span>`; };
  const PRIZE_REEL = Object.keys(CUP_PRIZES).flatMap(k => Array({ common: 5, uncommon: 3, rare: 2, icon: 1 }[CUP_PRIZES[k].tier]).fill(k)); // reel looks like the odds
  function cupTie(s, t) {
    const side = (id, g) => { const m = !isClub(id) && managerById(s, id); return `<span class="${t.winner === id ? 'cw' : 'cl'}"${m ? ` style="color:${m.color}"` : ''}>${esc(teamName(s, id))}</span>`; };
    return `<div class="match ctie">${side(t.a)}<span class="score">${t.hg}–${t.ag}</span>${side(t.b)}${t.pens ? `<span class="goals">${esc(teamName(s, t.pens))} win on penalties</span>` : ''}</div>`;
  }
  // Cup plan (Fredrik, 13 Dec): before the ties every human in the round picks how to play it, in the open.
  const CUP_PLAN_UI = {
    rest: { label: 'Rest the stars', safe: true, k: 'oklch(0.8 0.19 145)', fx: '−5 % in the cup · +2 % in the league next block', desc: 'Fresh legs for the league. Win = normal prize spin.' },
    norm: { label: 'Normal', k: 'var(--y)', fx: 'No change', desc: 'Win = normal prize spin.' },
    all: { label: 'All in', k: 'oklch(0.72 0.19 45)', fx: '+5 % in the cup · better prize wheel', desc: 'Win or lose: 2 starters tired next block. Prize wheel: Rare or Icon 38 %.' },
  };
  function viewCupPlan(s) {
    const cn = s.dilemma.cupNight, ids = Cup.needsPlan(s), waiting = ids.filter(id => !cn.plans[id]).map(id => managerById(s, id));
    const odds = CONFIG.cupTiers;
    const card = id => {
      const m = managerById(s, id), pr = Cup.pairs(s).find(x => x.includes(id)), home = pr[0] === id, opp = home ? pr[1] : pr[0], sel = cn.plans[id];
      const opps = Object.keys(CUP_PLAN_UI).map(k => { const u = CUP_PLAN_UI[k];
        return `<button class="opt cpo${sel ? (sel === k ? ' sel' : ' dim') : ''}" style="--k:${u.k}" data-act="cupPlan" data-val="${id}:${k}" aria-pressed="${sel === k}"><span class="wc">${Cup.winChance(s, id, k)} %</span><b>${u.label}${u.safe ? ' <span class="safe">Safe</span>' : ''}${sel === k ? ' <span class="pk">Picked</span>' : ''}</b><span class="fx">${u.fx}</span><span>${u.desc}</span></button>`; }).join('');
      return `<section class="panel cc" style="--mc:${m.color}"><div class="team-head" style="--mc:${m.color}">${mbadge(m, 'sm')}<b>${esc(m.teamName)}</b><span class="muted">${home ? 'vs' : 'at'}</span><b class="cc-opp">${isClub(opp) ? badge(opp.slice(2), 'xs') : mbadge(managerById(s, opp), 'xs')} ${esc(teamName(s, opp))}</b></div>
        <p class="muted small">Chance to go through with each plan.</p><div class="opts">${opps}</div></section>`;
    };
    return `<div class="fade-in">${dHead(s)}<div class="cupnight">
      <section class="panel cuphead">${sprite('trophy', 'xl')}<div><span class="cx y">The Cup</span><h1 class="ph">${CUP_ROUNDS[cn.round]}</h1>
        <p class="muted">Pick how you play your tie. Everyone sees the choices. Prize wheel on a win: Common ${odds.common} % · Uncommon ${odds.uncommon} % · Rare ${odds.rare} % · Icon ${odds.icon} %.</p></div></section>
      <div class="cc-grid">${ids.map(card).join('')}</div>
      <div class="actions"><span class="muted small cc-wait">${waiting.length ? `Waiting for ${waiting.map(m => `<b style="color:${m.color}">${esc(m.name)}</b>`).join(', ')}.` : 'Everyone is ready.'}</span><button class="btn primary big" data-act="cupKickoff"${waiting.length ? ' disabled' : ''}>${PIX_ARROW}Kick off</button></div></div></div>`;
  }
  function viewCup(s) {
    if (s.dilemma.cupNight.plan) return viewCupPlan(s);
    if (Shootout.current(s)) return viewShootout(s);
    const cn = s.dilemma.cupNight, cup = s.season.cup, final = cn.round === CUP_ROUNDS.length - 1;
    const mine = t => !isClub(t.a) || !isClub(t.b);
    const ties = [...cn.ties.filter(mine), ...cn.ties.filter(t => !mine(t))];
    const winners = Object.keys(cn.prizes).map(id => managerById(s, id));
    const reels = winners.filter(m => !m.isBot).map((m, i) => `<div class="prize"><div class="team-head" style="--mc:${m.color}">${mbadge(m, 'sm')}<b>${esc(m.teamName)}</b></div>
      <div class="reel small prize-reel"><div class="reel-marker"></div><div class="reel-strip" data-reel="cup-${m.id}-${cn.round}"></div></div>
      <div class="bench-name late" style="--d:${1600 + i * 300}ms"><b>${esc(CUP_PRIZES[cn.prizes[m.id]].fx)}</b></div></div>`).join('');
    const bots = winners.filter(m => m.isBot).map(m => `<div class="un">${mbadge(m, 'xs')}<b style="color:${m.color}">${esc(m.name)}</b><span class="muted">${esc(CUP_PRIZES[cn.prizes[m.id]].label)}</span></div>`).join('');
    const out = humans(s).filter(m => cn.ties.some(t => (t.a === m.id || t.b === m.id) && t.winner !== m.id));
    const champ = cup.winner;
    return `<div class="fade-in">${dHead(s)}<div class="cupnight">
      <section class="panel cuphead">${sprite('trophy', 'xl')}<div><span class="cx y">The Cup</span><h1 class="ph">${CUP_ROUNDS[cn.round]}</h1>
        <p class="muted">${final ? `${esc(teamName(s, champ))} win the cup!${isClub(champ) ? '' : ` +${Math.round((CONFIG.cupWinnerBoost - 1) * 100)} % for the whole last block.`}` : `${cup.alive.length} teams left. Next round after block ${CONFIG.cupAfter[cn.round + 1] + 1}. Every win spins a prize: Common, Uncommon or Rare.`}</p></div></section>
      <div class="cup-grid"><section class="panel tilt-l"><h2 class="ph">Results</h2>${ties.map(t => cupTie(s, t)).join('')}</section>
      <section class="panel tilt-r cprizes"><h2 class="ph">Prizes</h2>${reels || (bots ? '' : '<p class="muted">No manager won a tie this round.</p>')}${bots ? `<div class="cup-bots">${bots}</div>` : ''}
        ${out.length ? `<p class="muted small">Knocked out: ${out.map(m => `<b style="color:${m.color}">${esc(m.name)}</b>`).join(', ')}.</p>` : ''}</section></div>
      <div class="actions"><button class="btn primary big" data-act="cupSeen">${PIX_ARROW}Open ? cards</button></div></div></div>`;
  }
  // Duel prizes: one rarity reel per human winner, the prize revealed when it lands (Fredrik, 13 Dec).
  const DUEL_REEL = Object.keys(CONFIG.duelTiers).flatMap(t => Array(Math.max(1, Math.round(CONFIG.duelTiers[t] / 7))).fill(t));
  const duelTierItem = t => `${sprite(TIER_LOOK[t][0])}<span data-tier="${t}" style="color:${TIER_LOOK[t][1]}">${DUEL_TIER_LABEL[t]}</span>`;
  function viewDuelNight(s) {
    const dn = s.dilemma.duelNight, ids = Object.keys(dn);
    const card = (mid, i) => {
      const m = managerById(s, mid), x = dn[mid], pr = DUEL_PRIZES[x.key], loser = managerById(s, x.loser), col = TIER_LOOK[x.tier][1];
      const res = (s.season.duels || []).filter(d => d.winner === mid).pop(), r = res && s.season.results.find(z => z.week === res.week && z.home === res.a && z.away === res.b);
      const score = r ? `${Math.max(r.hg, r.ag)}–${Math.min(r.hg, r.ag)}` : '';
      if (m.isBot) return `<div class="un">${mbadge(m, 'xs')}<b style="color:${m.color}">${esc(m.name)}</b><span class="muted">beat ${esc(loser.name)} ${score}: ${esc(pr.label)} (${esc(pr.fx)})</span></div>`;
      return `<section class="panel dprize" style="--mc:${m.color};--k:${col}"><div class="team-head" style="--mc:${m.color}">${mbadge(m, 'sm')}<b>${esc(m.teamName)}</b><span class="muted">beat <b style="color:${loser.color}">${esc(loser.teamName)}</b> ${score}</span></div>
        <div class="reel tier-reel"><div class="reel-marker"></div><div class="reel-strip" data-reel="duel-${mid}-${s.season.chunkIdx}"></div></div>
        <div class="dp-win late" style="--d:${1800 + i * 400}ms">${sprite(TIER_LOOK[x.tier][0], 'xl')}<div><span class="dp-tier">${DUEL_TIER_LABEL[x.tier]}</span><b class="ph">${esc(pr.label)}</b><span class="fx big">${esc(pr.fx)}</span></div></div></section>`;
    };
    const humanCards = ids.filter(id => !managerById(s, id).isBot).map(card).join('');
    const botLines = ids.filter(id => managerById(s, id).isBot).map(card).join('');
    return `<div class="fade-in">${dHead(s)}<div class="duelnight">
      <section class="panel cuphead">${sprite('duell', 'xl')}<div><span class="cx y">Duels</span><h1 class="ph">Duel prizes</h1><p class="muted">Every duel winner spins the prize wheel: Common, Uncommon, Rare or Icon.</p></div></section>
      <div class="dp-grid">${humanCards}</div>${botLines ? `<section class="panel cup-bots">${botLines}</section>` : ''}
      <div class="actions"><button class="btn primary big" data-act="duelSeen">${PIX_ARROW}Continue</button></div></div></div>`;
  }
  // Rock paper scissors for a player two friends both picked (Fredrik, 14 Dec).
  const RPS_ART = { rock: ['..####..', '.######.', '########', '########', '########', '.######.', '..####..'],
    paper: ['########', '#......#', '#.####.#', '#......#', '#.####.#', '#......#', '########'],
    scissors: ['##....##', '.##..##.', '..####..', '...##...', '..####..', '.#.##.#.', '##....##'] };
  const rpsSvg = (k, cls = '') => `<svg class="rps-art ${cls}" viewBox="0 0 8 7" shape-rendering="crispEdges" aria-hidden="true">${RPS_ART[k].flatMap((row, y) => [...row].map((c, x) => (c === '#' ? `<rect x="${x}" y="${y}" width="1" height="1"/>` : ''))).join('')}</svg>`;
  function viewRps(s) {
    const r = s.dilemma.rps, p = P(r.pid), A = managerById(s, r.a), B = managerById(s, r.b), me = parMe(s);
    const side = (m, other) => {
      const mv = r.result ? r.result.moves[m.id] : null, mine = m.id === me && !r.result, picked = r.moves[m.id];
      const body = r.result ? `${rpsSvg(mv, 'big')}<b>${mv[0].toUpperCase() + mv.slice(1)}</b>`
        : mine ? (picked ? `${rpsSvg(picked, 'big')}<b>Locked in</b>` : `<div class="rps-btns">${Object.keys(RPS_BEATS).map(k => `<button class="rps-btn" data-act="rps" data-val="${k}" data-mid="${m.id}" aria-label="${k}">${rpsSvg(k)}<span>${k[0].toUpperCase() + k.slice(1)}</span></button>`).join('')}</div>`)
        : `<div class="rps-wait">${picked ? 'Ready' : 'Choosing…'}</div>`;
      const tag = r.result ? (r.result.win === m.id ? '<span class="cx y">Wins</span>' : '<span class="cx">Loses</span>') : '';
      return `<section class="panel rps-side ${r.result ? (r.result.win === m.id ? 'win' : 'lose') : ''}" style="--k:${m.color}">${mbadge(m, 'lg')}<h3 class="ph" style="color:${m.color}">${esc(m.name)}</h3>${tag}${body}</section>`;
    };
    const lose = r.result && managerById(s, r.result.lose), ch = lose && s.dilemma.chosen[lose.id], dl = lose && s.dilemma.cards[lose.id];
    const instead = !lose ? '' : (() => { const got = wantedPids(dl, ch).map(P); return got.length ? `${esc(lose.name)} takes ${got.map(q => esc(q.name)).join(' and ')} instead.` : `${esc(lose.name)} gets the other option on the card.`; })();
    return `<div class="fade-in">${dHead(s)}<div class="rps">
      <div class="rps-head"><span class="cx y">Same player!</span><h2 class="ph">Both want ${esc(p.name)}</h2><p class="muted">${r.result ? instead : r.tie ? `Round ${r.round}: both picked ${r.tie[r.a]}. Go again!` : 'Rock paper scissors. The winner signs him, the loser takes what is left on their card.'}</p></div>
      <div class="rps-row">${side(A, B)}<div class="rps-mid">${portrait(p, 'lg')}<b class="ph">${p.rating}</b><span class="muted small">${esc(p.name)}</span><span class="rps-vs">VS</span></div>${side(B, A)}</div></div></div>`;
  }
  function viewDilemma(s) {
    if (s.dilemma.duelNight) return viewDuelNight(s);
    if (s.dilemma.cupNight) return viewCup(s);
    const d = s.dilemma.current;
    if (s.dilemma.rps) return viewRps(s);
    if (!d && s.dilemma.cards) {
      const left = Object.keys(s.dilemma.cards).filter(id => !s.dilemma.chosen[id]).map(id => managerById(s, id));
      return `<div class="fade-in">${dHead(s)}${(s.dilemma.cards[parMe(s)] || {}).tier ? slotWall(s) : ''}<div class="dilemma"><section class="panel ecard handover"><h2 class="ph">Waiting for ${left.map(m => `<span style="color:${m.color}">${esc(m.name)}</span>`).join(', ')}</h2><p class="muted">Your card is done. The season goes on when everyone has picked.</p></section></div></div>`;
    }
    if (!d) {
      const m = managerById(s, s.dilemma.queue[0]), nx = s.dilemma.next;
      if (!m || !nx || isQuick(nx)) return '<div class="dilemma"></div>'; // quick cards open by themselves
      return `<div class="fade-in">${dHead(s)}<div class="dilemma"><section class="panel ecard handover" style="--k:${m.color}">${mbadge(m, 'lg')}<h2 class="ph">Pass the screen to <span style="color:${m.color}">${esc(m.name)}</span></h2>
        <p class="muted">A card awaits ${esc(m.teamName)}. ${s.settings.timers ? `You get ${nx.seconds} seconds once it is turned.` : 'Only you should look.'}</p>
        <button class="btn primary big wide" data-act="showDilemma">${PIX_ARROW}Turn the card</button></section></div>${upNext(s)}</div>`;
    }
    const m = managerById(s, d.managerId);
    if (Net.started() && d.managerId !== Net.me()) return `<div class="fade-in">${dHead(s)}<div class="dilemma"><section class="panel ecard handover" style="--k:${m.color}">${mbadge(m, 'lg')}<h2 class="ph"><span style="color:${m.color}">${esc(m.name)}</span> is choosing</h2><p class="muted">A card for ${esc(m.teamName)}. The game goes on when they pick.</p></section></div>${upNext(s)}</div>`;
    if (d.kind === 'vinter') return viewWinter(s, d, m);
    if (d.kind === 'relikvie') return viewRelic(s, d, m);
    if (d.kind === 'ikon') return viewIcon(s, d, m);
    const safe = d.options.find(o => o.key === d.safe), quick = d.options.length === 1;
    const opp = d.kind === 'duell' && managerById(s, d.ctx.opp);
    const art = opp ? `<div class="eart vsrow">${mbadge(m, 'lg')}${sprite('duell', 'xl')}${mbadge(opp, 'lg')}</div>` : `<div class="eart">${sprite(EVENT_ART[d.id] || d.kind, 'xl')}</div>`;
    return `<div class="fade-in">${dHead(s)}${tierPanel(s, d)}<div class="event-grid">${upNext(s) || '<span></span>'}
      <div class="dilemma"><section class="panel ecard ev-${d.kind}${await_(s, d)}" style="--k:${KIND_COLOR[d.kind]}">
      <div class="ehead">${kindChip(d.kind)}<span class="muted">for <b style="color:${m.color}">${esc(m.teamName)}</b></span>${cardTimer(d)}</div>
      ${art}
      <h2 class="ph">${esc(d.title)}</h2><p>${esc(d.text)}</p>${d.swap ? swapRow(d.swap) : ''}
      ${quick ? `<p class="fx big">${fxHtml(d.options[0].fx)}</p><button class="btn primary big wide" data-act="choose" data-val="${d.options[0].key}">${esc(d.options[0].label)}</button>`
        : `<div class="opts">${d.options.map(o => `<button class="opt" data-act="choose" data-val="${o.key}"><b>${esc(o.label)}${o.key === d.safe ? ' <span class="safe">Safe</span>' : ''}</b>${o.fx ? `<span class="fx">${fxHtml(o.fx)}</span>` : ''}<span>${esc(o.desc)}</span></button>`).join('')}</div>`}
      <p class="muted small timeout-note">If time runs out: "${esc(safe.label)}".</p></section></div>${legend()}</div></div>`;
  }

  /* ----- final ----- */
  const CONFETTI = ['oklch(0.92 0.2 105)', 'oklch(0.72 0.19 45)', 'oklch(0.8 0.13 310)', 'oklch(0.88 0.2 130)', 'oklch(0.82 0.12 210)', 'oklch(0.65 0.22 27)'];
  // Fun season stats from the results (managers only). Each entry: [sprite, label, manager, detail]; entries with nothing to show are dropped.
  function seasonStats(s) {
    const se = s.season, ms = s.managers, res = se.results.slice().sort((a, b) => a.week - b.week), tbl = Sim.sortedTable(s);
    const pos = id => tbl.findIndex(t => t.id === id) + 1;
    const games = id => res.filter(r => r.home === id || r.away === id).map(r => { const h = r.home === id, [gf, ga] = h ? [r.hg, r.ag] : [r.ag, r.hg]; return { gf, ga, opp: h ? r.away : r.home, week: r.week, o: gf > ga ? 'W' : gf === ga ? 'D' : 'L' }; });
    const pts = g => (g.o === 'W' ? 3 : g.o === 'D' ? 1 : 0);
    const streak = (id, o) => { let best = 0, c = 0; for (const g of games(id)) { c = g.o === o ? c + 1 : 0; best = Math.max(best, c); } return best; };
    const top = f => ms.map(m => ({ m, ...f(m) })).sort((a, b) => b.v - a.v)[0];
    // Replay the table week by week to find each manager's lowest point (from week 6, so the first days don't count).
    const ids = Object.keys(se.table), t = {}, low = {};
    ids.forEach(i => (t[i] = { pts: 0, gd: 0, gf: 0 })); ms.forEach(m => (low[m.id] = { p: 0, w: 0 }));
    for (let w = 0; w < modeOf(s).leagueWeeks; w++) {
      for (const r of res.filter(x => x.week === w)) { const H = t[r.home], A = t[r.away]; H.gf += r.hg; A.gf += r.ag; H.gd += r.hg - r.ag; A.gd += r.ag - r.hg; if (r.hg > r.ag) H.pts += 3; else if (r.hg < r.ag) A.pts += 3; else { H.pts++; A.pts++; } }
      if (w < 5) continue;
      const order = ids.slice().sort((a, b) => t[b].pts - t[a].pts || t[b].gd - t[a].gd || t[b].gf - t[a].gf);
      ms.forEach(m => { const p = order.indexOf(m.id) + 1; if (p > low[m.id].p) low[m.id] = { p, w: w + 1 }; });
    }
    const margin = g => g.gf - g.ga;
    const big = top(m => { const g = games(m.id).sort((a, b) => margin(b) - margin(a))[0]; return { v: margin(g), g }; });
    const ouch = top(m => { const g = games(m.id).sort((a, b) => margin(a) - margin(b))[0]; return { v: -margin(g), g }; });
    const ship = top(m => ({ v: low[m.id].p - pos(m.id) }));
    const giant = top(m => ({ v: games(m.id).filter(g => isClub(g.opp) && isTopClub(s, g.opp.slice(2))).reduce((a, g) => a + pts(g), 0) }));
    const block = top(m => Sim.chunkBounds(s).map(([a, b], i) => ({ v: games(m.id).filter(g => g.week >= a && g.week < b).reduce((x, g) => x + pts(g), 0), i })).sort((a, b) => b.v - a.v)[0]);
    const hot = top(m => ({ v: streak(m.id, 'W') })), cold = top(m => ({ v: streak(m.id, 'L') }));
    const draws = top(m => ({ v: se.table[m.id].d })), duels = top(m => ({ v: (se.duels || []).filter(d => d.winner === m.id).length }));
    return [
      hot.v > 1 && ['star', 'Hot streak', hot.m, `${hot.v} wins in a row`],
      cold.v > 1 && ['uflaks', 'Losing run', cold.m, `${cold.v} defeats in a row`],
      ship.v > 0 && ['climb', 'Turned the ship', ship.m, `${ordinal(low[ship.m.id].p)} in week ${low[ship.m.id].w}, finished ${ordinal(pos(ship.m.id))}`],
      big.v > 0 && ['ball', 'Biggest win', big.m, `${big.g.gf}–${big.g.ga} vs ${teamName(s, big.g.opp)}`],
      ouch.v > 0 && ['cross', 'Heaviest defeat', ouch.m, `${ouch.g.gf}–${ouch.g.ga} vs ${teamName(s, ouch.g.opp)}`],
      giant.v > 0 && ['shield', 'Giant killer', giant.m, `${giant.v} pts against the top ${CONFIG.topClubCount}`],
      block.v > 0 && ['calendar', 'Best block', block.m, `${block.v} pts in ${blockName(s, block.i).replace(/^Block/, 'block')}`],
      draws.v > 0 && ['sjanse', 'Draw specialist', draws.m, `${draws.v} draws`],
      duels.v > 0 && ['duell', 'Duel king', duels.m, `${duels.v} ${duels.v === 1 ? 'duel' : 'duels'} won`],
    ].filter(Boolean);
  }
  // Final screen (Fredrik, 13 Dec mockup): your teams | league champions | cup winners, then season stats, awards and the full table.
  function viewFinal(s) {
    const se = s.season, tbl = Sim.sortedTable(s), champ = tbl[0], champM = !isClub(champ.id) && managerById(s, champ.id);
    const pos = id => tbl.findIndex(t => t.id === id) + 1;
    const mgrRows = tbl.filter(t => !isClub(t.id));
    const mine = Object.values(se.pstats).filter(st => !isClub(st.mid));
    const mvp = mine.filter(st => st.apps >= Math.floor(totalWeeks(s) / 2)).map(st => ({ ...st, avg: st.rsum / st.apps })).sort((a, b) => b.avg - a.avg)[0];
    const top = Sim.topScorers(s, 1, true)[0];
    const flop = Object.entries(se.lostWeeks).map(([pid, w]) => ({ pid, w, score: w * P(pid).rating })).sort((a, b) => b.score - a.score)[0];
    const wall = mgrRows.slice().sort((a, b) => a.ga - b.ga)[0];
    const col = mid => (mid && !isClub(mid) ? teamColor(s, mid) : 'oklch(0.97 0 0)');
    const award = (spr, k, v, sub, mid) => `<div class="award">${sprite(spr, 'lg')}<div><div class="k">${k}</div><div class="v">${v}</div><div class="muted" style="color:${col(mid)}">${sub}</div></div></div>`;
    const ownerId = pid => s.draft.drafted[pid] || ((se.transfers || []).find(t => t.out === pid) || {}).mid;
    const owner = pid => { const mid = ownerId(pid); return mid ? esc(teamName(s, mid)) : ''; };
    const gd = champ.gf - champ.ga;
    const confetti = Array.from({ length: 14 }, (_, i) => `<i style="--x:${(i * 37) % 100}%;--d:${(i * 53) % 900}ms;--c:${CONFETTI[i % CONFETTI.length]}"></i>`).join('');
    const cup = se.cup, fin = cup && cup.rounds[CUP_ROUNDS.length - 1] && cup.rounds[CUP_ROUNDS.length - 1][0];
    const cupOpp = fin && (fin.winner === fin.a ? fin.b : fin.a);
    const ko = se.ko, koFin = ko && ko.rounds[ko.rounds.length - 1].ties[0], koOpp = koFin && (koFin.winner === koFin.a ? koFin.b : koFin.a);
    if (ko) mgrRows.sort((x, y) => CL.depth(s, y.id) - CL.depth(s, x.id) || pos(x.id) - pos(y.id));
    const yours = mgrRows.map(t => { const m = managerById(s, t.id);
      return `<div class="fz-row" style="--mc:${m.color}"><span class="fz-pos"${ko ? ` title="${esc(CL.stage(s, t.id))}"` : ''}>${ko ? CL.short(s, t.id) : ordinal(pos(t.id))}</span><span class="tname">${mbadge(m, 'xs')}<b>${esc(m.name)}</b>${m.isBot ? '<span class="chip">Bot</span>' : ''}</span><span class="muted small">${t.w}W ${t.d}D ${t.l}L</span><span class="fz-pts">${t.pts}</span></div>`; }).join('');
    const stats = seasonStats(s).map(([spr, k, m, v]) => `<div class="fz-tile" style="--mc:${m.color}">${sprite(spr, 'md')}<div><div class="k">${k}</div><b>${esc(m.name)}</b><div class="muted small">${esc(v)}</div></div></div>`).join('');
    return `<div class="fade-in">${ppHeader(s, `<span class="cx y">Full time</span>${youPlace(s)}`)}
      <div class="fz-top">
        <section class="panel fz-yours"><h2 class="ph">Your teams</h2>${yours}</section>
        ${ko ? `<section class="panel fz-big champ-card" style="--mc:${col(ko.winner)}"><div class="confetti" aria-hidden="true">${confetti}</div><span class="cx y">Champions League winners</span>${sprite('trophy', 'xl')}
          <div class="fz-name">${esc(teamName(s, ko.winner))}</div><span class="muted">Final: ${koFin.winner === koFin.a ? koFin.agg.join('–') : koFin.agg.slice().reverse().join('–')}${koFin.pens ? ' (pens)' : ''} vs ${esc(teamName(s, koOpp))}${isClub(ko.winner) ? '' : ` · take a bow, ${esc(managerById(s, ko.winner).name)}`}</span></section>` : ''}
        <section class="panel fz-big${ko ? '' : ' champ-card'}" style="--mc:${col(champ.id)}">${ko ? '' : `<div class="confetti" aria-hidden="true">${confetti}</div>`}<span class="cx y">${ko ? 'League phase winners' : 'League champions'}</span>${sprite(ko ? 'cup' : 'trophy', 'xl')}
          <div class="fz-name">${esc(teamName(s, champ.id))}</div><span class="muted">${champ.pts} pts · GD ${gd > 0 ? '+' : ''}${gd}${champM ? ` · take a bow, ${esc(champM.name)}` : ''}</span></section>
        ${cup && cup.winner ? `<section class="panel fz-big" style="--mc:${col(cup.winner)}"><span class="cx y">Cup winners</span>${sprite('cup', 'xl')}
          <div class="fz-name">${esc(teamName(s, cup.winner))}</div><span class="muted">${fin ? `Final: ${fin.hg}–${fin.ag}${fin.pens ? ' (pens)' : ''} vs ${esc(teamName(s, cupOpp))}` : ''}</span></section>` : ''}
      </div>
      ${stats ? `<section class="panel fz-stats"><h2 class="ph">Season stats</h2><div class="fz-tiles">${stats}</div></section>` : ''}
      <div class="final-grid"><section class="panel tilt-l"><h2 class="ph">Awards</h2><div class="awards">
        ${mvp ? award('star', 'MVP', esc(P(mvp.pid).name), `${esc(teamName(s, mvp.mid))} · average ${mvp.avg.toFixed(2)} in ${mvp.apps} matches`, mvp.mid) : ''}
        ${top ? award('ball', 'Top scorer', `${esc(P(top.pid).name)}, ${top.goals} goals`, esc(teamName(s, top.mid)), top.mid) : ''}
        ${award('shield', 'Best defence', esc(teamName(s, wall.id)), `${wall.ga} conceded`, wall.id)}
        ${flop ? award('cross', 'Biggest injury blow', esc(P(flop.pid).name), `${owner(flop.pid)} · ${flop.w} weeks out`, ownerId(flop.pid)) : award('cross', 'Biggest injury blow', 'None!', 'An injury-free season. A miracle.')}
        </div></section>
      <section class="panel tilt-r tpanel"><h2 class="ph">${ko ? 'League phase table' : 'Final table'}</h2>${table(s)}</section></div>
      ${ko ? clBracket(s) : ''}
      <div class="actions"><button class="btn back" data-act="reset">Back to title</button><button class="btn primary big" data-act="redraft">${PIX_ARROW}Redraft</button></div>
    </div>`;
  }

  /* ----- render + events ----- */
  function render(s) {
    s = parView(s);
    const views = { lobby: viewLobby, formations: viewFormations, draft: viewDraft, draftDone: viewDraftDone, season: viewSeason, dilemmas: viewDilemma, final: viewFinal };
    // Frequency of use: play the entry fade only when the screen changes, not on every pick or filter tap
    const screen = [s.phase, s.season?.stage, s.dilemma?.queue.length, !!s.dilemma?.current, !!s.dilemma?.cupNight, !!s.dilemma?.duelNight, !!(s.season && s.season.shoots && s.season.shoots.length)].join('|');
    const cl = s.settings && s.settings.leagueId === 'CL'; // CL mode has its own Icons and Heroes pools, named so
    DB.clubs.ICN.name = cl ? 'CL Icons' : 'Icons'; DB.clubs.HRO.name = cl ? 'CL Heroes' : 'Cult Heroes';
    const html = netBar(s) + views[s.phase](s);
    $app.innerHTML = screen === local.screen ? html.replace('fade-in', '') : html;
    netLock(s);
    $app.className = s.settings.timers ? '' : 'no-timers'; // #app has no other classes
    local.screen = screen;
    setupReels(s);
    floatFx(s);
  }

  // Online: a thin bar with the room and whose move it is; buttons that are not yours are locked.
  // Online parallel cards: each screen shows its own manager's card as the current one.
  const parMe = s => (Net.started() && Net.me()) || s.dilemma.queue.find(id => s.dilemma.cards[id] && !s.dilemma.chosen[id]) || s.dilemma.queue[0] || null;
  function parView(s) {
    if (s.phase !== 'dilemmas' || !s.dilemma || !s.dilemma.cards) return s;
    const me = parMe(s), cur = !s.dilemma.cupNight && !s.dilemma.duelNight && !s.dilemma.rps && me && !s.dilemma.chosen[me] ? s.dilemma.cards[me] || null : null;
    return { ...s, dilemma: { ...s.dilemma, current: cur, next: null } };
  }
  const actorId = s => (s.phase === 'draft' ? Draft.current(s).id : s.phase === 'dilemmas' && s.dilemma.current ? s.dilemma.current.managerId : null);
  function netBar(s) {
    if (!Net.started()) return '';
    const st = Net.info(), a = actorId(s), am = a && managerById(s, a);
    const turn = !am ? '' : a === Net.me() ? '<b class="nb-you">Your turn</b>' : `<span>Waiting for <b style="color:${am.color}">${esc(am.name)}</b></span>`;
    return `<div class="net-bar"><span>Room <b>${esc(st.code)}</b></span>${turn}<button class="btn ghost sm" data-act="netLeave">Leave</button></div>`;
  }
  const HOST_ONLY = new Set(['startGame', 'startDraft', 'startSeason', 'startChunk', 'finishChunk', 'continue', 'cupSeen', 'cupKickoff', 'duelSeen', 'penDone', 'redraft', 'reset', 'skipBots']);
  function ownerOf(s, el) {
    const act = el.dataset.act, v = el.dataset.val;
    if (el.dataset.input === 'band') return el.dataset.mid;
    if (act === 'rerollFormation') return v;
    if (act === 'benchRespin') return el.dataset.mid;
    if (act === 'cupPlan') return v.split(':')[0];
    if (act === 'penAim' || act === 'penDive') { const sh = Shootout.current(s); return sh && !sh.winner ? Shootout.next(s, sh)[act === 'penAim' ? 'by' : 'vs'] : '-'; }
    if (['spin', 'rerollClub', 'pick'].includes(act)) return s.phase === 'draft' ? Draft.current(s).id : '-';
    if (['choose', 'winterToggle', 'winterConfirm'].includes(act)) return s.dilemma && s.dilemma.current ? s.dilemma.current.managerId : '-';
    if (act === 'rps') return el.dataset.mid;
    if (act === 'showDilemma') return s.dilemma && s.dilemma.next ? s.dilemma.next.managerId : '-';
    return null;
  }
  function netLock(s) {
    if (!Net.started()) return;
    const me = Net.me(), guest = Net.isClient();
    $app.querySelectorAll('[data-act], select[data-input="band"]').forEach(el => {
      const owner = ownerOf(s, el), lock = owner !== null ? owner !== me : guest && HOST_ONLY.has(el.dataset.act);
      if (!lock) return;
      el.classList.add('net-lock'); el.setAttribute('aria-disabled', 'true');
      if (el.tagName === 'BUTTON' || el.tagName === 'SELECT') el.disabled = true;
    });
  }

  // Floating result text after a card choice: each effect drifts up and fades, one after another.
  function floatFx(s) {
    const fx = s.dilemma && s.dilemma.fx;
    if (local.fxSeen === undefined && fx) { local.fxSeen = fx.token; return; } // not on page load or a joined game
    if (!fx) { local.fxSeen = 0; return; }
    if (fx.token === local.fxSeen) return;
    local.fxSeen = fx.token;
    if (!fx.items.length || typeof document.createElement !== 'function' || (Net.started() && fx.mid !== Net.me() && Net.me())) return;
    const box = document.createElement('div'); box.className = 'ffx-box'; box.setAttribute('aria-live', 'polite');
    box.innerHTML = fx.items.slice(0, 4).map((x, i) => `<div class="ffx ${x.up === true ? 'up' : x.up === false ? 'down' : 'neu'}" style="--d:${i * 160}ms">${esc(x.t)}</div>`).join('');
    document.body.appendChild(box);
    setTimeout(() => box.remove(), 1400 + fx.items.length * 160);
  }

  function updateTimer(leftMs, totalMs) {
    leftMs = Math.min(leftMs, totalMs); // the rarity reel adds time before the card clock starts
    const bar = document.getElementById('timerBar'), txt = document.getElementById('timerText');
    if (bar) { bar.style.transform = `scaleX(${leftMs / totalMs})`; bar.classList.toggle('low', leftMs < 5000); }
    if (txt) { const sec = Math.ceil(leftMs / 1000); txt.textContent = txt.dataset.fmt === 'clock' ? `0:${String(sec).padStart(2, '0')}` : sec; txt.parentElement && txt.parentElement.classList && txt.parentElement.classList.toggle('low', leftMs < 5000); }
    const blk = document.getElementById('timerBlocks');
    if (blk && blk.children) { const n = Math.ceil(blk.children.length * Math.max(0, leftMs) / totalMs); [...blk.children].forEach((c, i) => c.classList.toggle('on', i < n)); blk.classList.toggle('low', leftMs < 5000); }
  }

  const saveNames = () => { try { localStorage.setItem('venneLiga.names', JSON.stringify(local.names)); } catch { /* ignore */ } };
  $app.addEventListener('input', e => {
    const t = e.target;
    if (t.dataset.input === 'name') { local.names[+t.dataset.idx] = t.value; saveNames(); }
    if (t.dataset.input === 'joinName' || t.dataset.input === 'hostName') { local.names[0] = t.value; saveNames(); }
    if (t.dataset.input === 'hostName') Net.setHostName(t.value);
    if (t.dataset.input === 'joinCode') { t.value = t.value.toUpperCase().replace(/[^A-Z0-9]/g, ''); local.joinCode = t.value; }
  });
  $app.addEventListener('change', e => {
    const t = e.target, s = Store.get();
    if (t.dataset.input === 'league') { local.leagueId = t.value; render(s); }
    if (t.dataset.input === 'viewTeam') { local.viewTeam = t.value || null; render(s); }
    if (t.dataset.input === 'band') dispatch('SET_BAND', { managerId: t.dataset.mid, band: t.dataset.band, pid: t.value });
  });
  // Relic pick: light up the players a relic acts on while its card is hovered or focused.
  const relicHl = e => {
    const card = e.target.closest && e.target.closest('.rcard[data-hl]');
    const ids = card && e.type !== 'mouseout' && e.type !== 'focusout' ? card.dataset.hl.split(',').filter(Boolean) : [];
    document.querySelectorAll('.myteam .slot').forEach(el => el.classList.toggle('hl', ids.includes(el.dataset.si)));
    const t = document.querySelector('.myteam'); if (t) t.classList.toggle('hl-on', ids.length > 0);
  };
  ['mouseover', 'mouseout', 'focusin', 'focusout'].forEach(ev => $app.addEventListener(ev, relicHl));
  // Space pulls the lever on the slot machines (unless typing or a button has focus: Space already clicks buttons).
  if (typeof document.addEventListener === 'function') document.addEventListener('keydown', e => {
    if (e.key !== ' ' || e.repeat || !document.querySelector('.slotcv') || (e.target.closest && e.target.closest('input, textarea, select, button'))) return;
    e.preventDefault(); pullSlot(parView(Store.get()));
  });
  $app.addEventListener('click', e => {
    const el = e.target.closest('[data-act]');
    if (!el || el.classList.contains('net-lock')) return;
    const s = Store.get(), val = el.dataset.val;
    switch (el.dataset.act) {
      case 'netHost': local.title = false; local.joining = false; Net.host(local.names[0]); break;
      case 'netJoin': local.title = false; local.joining = true; render(s); break;
      case 'netGo': Net.join(local.joinCode, local.names[0]); break;
      case 'netBack': local.joining = false; local.title = true; if (Net.info().mode) Net.leave(); else { Net.info().err = ''; render(s); } break;
      case 'netLeave': local.title = true; local.joining = false; local.reels = {}; Net.leave(); render(Store.get()); break;
      case 'netKick': Net.kick(val); break;
      case 'netCopy': { const done = () => { local.copied = true; render(Store.get()); setTimeout(() => { local.copied = false; render(Store.get()); }, 1800); };
        if (navigator.clipboard) navigator.clipboard.writeText(val).then(done, () => {}); break; }
      case 'toSetup': local.title = false; render(s); break;
      case 'toTitle': local.title = true; render(s); break;
      case 'addName': local.names.push(''); saveNames(); render(s); break;
      case 'bots': local.bots = botCount() + Number(val); render(s); break;
      case 'botStyle': local.botStyle = val; render(s); break;
      case 'timers': local.timers = val === 'on'; render(s); break;
      case 'removeName': local.names.splice(+el.dataset.idx, 1); saveNames(); render(s); break;
      case 'startGame': {
        const humansList = local.names.map((n, i) => n.replace(/\s+/g, ' ').trim().slice(0, 20) || `Manager ${i + 1}`);
        local.reels = {};
        if (Net.isHost()) { Net.begin(); humansList.splice(0, humansList.length, ...Net.names()); }
        dispatch('CREATE_GAME', { humans: humansList, leagueId: local.leagueId, bots: botCount(), botStyle: local.botStyle, timers: local.timers, online: Net.isHost() });
        break;
      }
      case 'startDraft': dispatch('START_DRAFT'); break;
      case 'rerollFormation': dispatch('REROLL_FORMATION', { managerId: val }); break;
      case 'rerollClub': dispatch('REROLL_CLUB', { posGroup: posGroupArg() }); break;
      case 'spin': dispatch('SPIN_REEL', { posGroup: posGroupArg() }); break;
      case 'pos': local.pos = val; render(s); break;
      case 'pick': local.showTeam = false; dispatch('DRAFT_PLAYER', { playerId: el.dataset.pid }); break;
      case 'toggleTeam': local.showTeam = !local.showTeam; render(s); break;
      case 'mgroup': local.mgroup = val; render(s); break;
      case 'stab': local.stab = val; render(s); break;
      case 'rmgr': local.rmgr = val; render(s); break;
      case 'skipBots': Controller.skipBots(); render(Store.get()); break;
      case 'filter': local.filter = val; render(s); break;
      case 'sort': local.sort = val; render(s); break;
      case 'startSeason': local.tab = 'table'; dispatch('START_SEASON'); break;
      case 'startChunk': dispatch('START_CHUNK'); break;
      case 'benchRespin': dispatch('BENCH_RESPIN', { managerId: el.dataset.mid }); break;
      case 'finishChunk': dispatch('FINISH_CHUNK'); break;
      case 'koHalf': local.koHalf = 2; render(s); break;
      case 'koNext': { local.koSeen[koKey(koShows(s)[0])] = true; local.koHalf = 1;
        if (!koShows(s).length && s.season.stage === 'playing' && !Net.isClient()) dispatch('SIM_WEEK'); else render(s); break; }
      case 'koSkip': local.koSkip = s.season.chunkIdx; local.koHalf = 1;
        if (s.season.stage === 'playing' && !Net.isClient()) dispatch('FINISH_CHUNK'); else render(s); break;
      case 'tab': local.tab = val; render(s); break;
      case 'continue': local.tab = 'table'; dispatch('CONTINUE'); break;
      case 'cupSeen': dispatch('CUP_SEEN'); break;
      case 'penAim': dispatch('PEN_AIM', { zone: val }); break;
      case 'penDive': dispatch('PEN_DIVE', { zone: val }); break;
      case 'penDone': dispatch('PEN_DONE'); break;
      case 'cupPlan': { const [mid, plan] = val.split(':'); dispatch('CUP_PLAN', { mid, plan }); break; }
      case 'cupKickoff': dispatch('CUP_KICKOFF'); break;
      case 'duelSeen': dispatch('DUEL_SEEN'); break;
      case 'showDilemma': dispatch('SHOW_DILEMMA', { now: Date.now() }); break;
      case 'choose': dispatch('RESOLVE_DILEMMA', { key: val, mid: s.dilemma.cards ? parMe(s) : undefined }); break;
      case 'winterToggle': { const i = Number(val), sl = local.winter.sel; local.winter.sel = sl.includes(i) ? sl.filter(x => x !== i) : [...sl, i]; render(s); break; }
      case 'winterConfirm': dispatch('RESOLVE_DILEMMA', { key: 'done', picks: local.winter ? local.winter.sel : [], mid: s.dilemma.cards ? parMe(s) : undefined }); break;
      case 'redraft': local.viewTeam = null; local.reels = {}; dispatch('REDRAFT'); break;
      case 'slotPull': pullSlot(parView(s)); break;
      case 'rps': dispatch('RPS_MOVE', { mid: el.dataset.mid, move: val }); break;
      case 'slotPage': if (local.slot) { local.slot.page += Number(val); mountSlots(parView(s), parView(s).dilemma.current); } break;
      case 'reset': local.title = !Net.isHost(); local.viewTeam = null; local.reels = {}; dispatch('RESET'); break;
    }
  });

  return { render, updateTimer, koHold, koBlock };
})();

Store.subscribe(s => { UI.render(s); if (!Net.isClient()) Controller.schedule(s); });
Net.onChange(() => UI.render(Store.get()));
UI.render(Store.get());
