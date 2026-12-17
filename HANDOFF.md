# Pitch Panic! (was Draft & Sim: Friends League) — Handoff & Architecture Brief

_Last updated 13 Dec 2026, 01:00 (Europe/Oslo). Written from the code in `venne-liga/src`, not from memory._

## 0. Quick start for a new session

- **What it is:** a single-file football draft game and season simulator for a group of friends on one phone (hot-seat). It uses Premier League 2026/27 squads.
- **Owner:** Fredrik.
  - He writes in Norwegian, so reply in Norwegian.
  - The code and **all UI text are English.** He switched the UI to English on 12 Dec. Some later requests still say "Norwegian UI text". Keep the UI English and mention that.
- **Source:** `/mnt/project-files/venne-liga/src/`
- **Build:** `cd /mnt/project-files/venne-liga && sh build.sh` writes `index.html`.
  - Use `sh build.sh`, not `./build.sh`. The network mount has no exec bit.
- **Published artifact:** https://claude.ai/artifact/3YH1bF6pNHGrB58MVar9s6 (slug `14903368-83dc-4655-ad52-9eea574a8d31`). It is private to Fredrik.
  - Republish with `publish_files`: `index.html` from `/mnt/project-files/venne-liga/index.html`, `base_version` = the current live version (latest `1797119623-9a75`).
  - Call `get_artifact` first if unsure which version is live.
- **Standing working rules (Fredrik):**
  - Simplicity first.
  - Surgical changes.
  - Ask before assuming.
  - Keep it one `index.html`.
  - Never touch logic, `gameState` shape, RNG, timers, relics or the bench during a "visual only" task.
- **Project memory:** `/channel_private/venne-liga.md` (game facts) and `/channel_private/ui-design-rules.md` (design and motion rules).

## 1. Architecture & build pipeline

### Files

| File | Role |
|---|---|
| `src/fonts.css` | Barlow Condensed 600/700, base64-embedded (OFL, latin subset). Used for headings and every number. |
| `src/style.css` | All styling. OKLCH tokens in `:root`. |
| `src/data-1.js` … `data-4.js` | `PLAYER_DATA`: plain data only. 20 PL clubs, rows `[name, "RW/ST", age, rating]`, club colours, `confidence`. |
| `src/app.js` | Everything else (~1700 lines), in layers (see below). |
| `build.sh` | Concatenates into `index.html`: one style tag (fonts + style), then one script tag for the data and one for the app. Sets `lang="en"` and the title. |
| `tests/*.js` | Node integration tests and puppeteer browser checks (see §1.4). |
| `kalibrering.md` | Rating calibration notes (Norwegian). It lists the 135 lowered ratings. |
| `screens/` | Screenshots and old stylesheets (`pre-redesign/`, `style-før-oppfriskning.css`). |

### Layers in `app.js` (top → bottom)

1. **`CONFIG`**: every tunable number (see §2.6).
2. **`DB`**: `buildDatabase(PLAYER_DATA)` gives `DB.players[id]`, `DB.clubs[cid]` and `DB.leagues.PL`. `P(id)` is the player lookup.
3. **RNG**: mulberry32 kept in `gameState.rngState`.
   - Engines must only use `rand(s)`, `randInt`, `pickOne`, `shuffle`, `poisson` and `weightedPick`.
   - `Math.random` is allowed only in the UI (reel filler items, jitter).
4. **Engines**: `Draft`, `Bench`, `Sim`, the dilemma functions and `RELICS`.
   - They mutate `gameState` only and never touch the DOM.
5. **Store**: one `gameState`. `dispatch(type, payload)` → `ACTIONS[type](state, payload)` → subscribers (`UI.render`, `Controller.schedule`).
6. **Controller**: all side effects.
   - Bot turns, reel landing timeouts and week reveal.
   - A 100 ms countdown ticker. It calls `UI.updateTimer` and fires `AUTO_PICK` / `RESOLVE_DILEMMA(safe)` at 0.
7. **UI**: `render(state)` rebuilds `#app.innerHTML` from `views[phase]`, then runs `setupReels`.
   - Event delegation uses `data-act` / `data-input`.
   - UI-only state lives in `local` (filters, sort, tab, reels, names). It is never part of `gameState`.

### `gameState` shape (`createInitialState`)

```
phase: lobby → formations → draft → draftDone → season ⇄ dilemmas → final
rngState, settings {leagueId, botStyle}, managers[{id,name,isBot,teamName,color,formation,slots[{type,playerId,oop}],
  usedDilemmas[], relics[], formationSpin, formationRerolls, clubRerolls}],
draft {baseOrder, pickNo, stage: idle|awaitSpin|spinning|picking|done, clubId, spinToken, spinMs, timerEndsAt,
  drafted{pid→mid}, picks[], posGroup, notice},
season {replaced, schedule, week, chunkIdx, stage: ready|playing|summary, table, results, log[{week,type,mids,text}],
  pstats, fitness{pid→{status,weeks}}, lostWeeks, reserves{pid→reservePid}, pending[], mods{mid→{...}}, relicHits, bench{mid→{pids,swaps,token,respun}}},
dilemma {queue[mid], next, current, timerEndsAt}
```

### Actions (`ACTIONS`)

| Group | Actions |
|---|---|
| Setup | `CREATE_GAME`, `REROLL_FORMATION`, `START_DRAFT` |
| Draft | `SPIN_REEL {posGroup}`, `REROLL_CLUB`, `REEL_LANDED {now}`, `DRAFT_PLAYER {playerId}`, `AUTO_PICK` |
| Season | `START_SEASON`, `BENCH_SWAP {managerId,pid,slotIdx}`, `BENCH_UNDO`, `BENCH_RESPIN`, `START_CHUNK`, `SIM_WEEK`, `FINISH_CHUNK`, `CONTINUE` |
| Events | `SHOW_DILEMMA {now}`, `RESOLVE_DILEMMA {key}` |
| Restart | `REDRAFT`, `RESET` |

- Phase guards exist on `START_DRAFT`, `START_SEASON`, `CONTINUE`, the bench actions and the spin actions.
- Timestamps (`now`) are passed in, so the actions stay deterministic.

### 1.4 Tests and browser checks

Run from `/mnt/project-files/venne-liga`, and always give an absolute path to `index.html`. A relative path breaks the puppeteer tests.

| Test | Kind | What it checks |
|---|---|---|
| `node tests/stress.js $PWD/index.html` | node | 84 full games, all lobby sizes. Expected: `"errors":[]` (CHE/MUN fixed 13 Dec). |
| `node tests/fallback.js …` | node | Position-filter fallbacks, reroll limits, "no goalkeepers left". All `true`. |
| `node tests/events.js …` | node | 150 seasons. `repeats: 0`, `badText: 0`, timer totals. |
| `node tests/relics.js …` | node | `maxRel` 2, `benchDup`/`benchBad`/`lineupDup` 0, every relic logged. |
| `node tests/secs.js …` | node | Event timer seconds by human count. |
| `node tests/lobby-balance.js … 30 1,2,4,6,8` | node | Balance by lobby size. Slow: about 1–2 min per size at 30 seasons. |
| `tests/ui2.js`, `timer.js`, `flow.js`, `grouped.js` | puppeteer | Screens, event cards, timer direction, grouped draft view, one-tap pick, timer ring. |

- **Node tests** eval the inline script tags with stubbed `document` / `localStorage` / timers. If the UI code calls a DOM API the stub lacks (for example `classList.toggle`), the tests crash. Keep render code stub-safe.
- **Puppeteer setup:**
  - Puppeteer tests need `puppeteer-core` (`npm i puppeteer-core` in a scratch dir such as `/tmp/t`).
  - They use the system Chrome at `/usr/bin/google-chrome` and write PNGs to the working dir.
  - `/tmp` does not survive across sessions, so reinstall if needed.
- **Viewport:** 390 px mobile is the reference. The overflow check should report 390 for every screen.

## 2. Core game & season rules

### 2.1 Lobby

- 1–8 managers in total. Human names come from inputs: trimmed, whitespace collapsed, max 20 characters.
- Bots: 0–7.
  - Default is 1 when solo and 0 with 2 or more humans. Solo with 0 bots is allowed for testing.
  - Bot style is smart (best fitting player plus a little noise) or random (any fitting player).
- League: PL 2026/27. There are 17 stayers plus promoted Coventry, Hull and Ipswich. West Ham, Burnley and Wolves were relegated.
- Squads were checked against Transfermarkt 26/27 (Dec 2026). Each club has max 25 players and 3 GKs.
  - Known exception: CHE and MUN have 26. This is flagged to Fredrik and not changed.
- Ratings are estimates. New players are rated from market value and age, then calibrated (`kalibrering.md`).
- Records per human name are kept in `localStorage['venneLiga.records.v1']`: seasons, titles, streak, best points, lasts.

### 2.2 Formations

- Formations: 4-3-3, 4-4-2, 4-2-3-1, 3-5-2, 3-4-3, 5-3-2.
- Each manager gets one by a reel.
- Each human has **1 formation reroll**. Formations lock when the draft starts.
- `SLOT_TYPES[type].accepts` defines a natural fit. Out-of-position (`oop`) play uses a penalty via `posFactor`.

### 2.3 Draft

- 11 rounds, snake order (`Draft.managerIdForPick`).
- A spin lands on a random league club that still has free players.
  - Human spin: 2.0 s. Bot spin: 1.0 s. Bot pick delay: 450 ms.
- A human has **15 s** to pick.
  - On timeout, `AUTO_PICK` takes the best available fitting player, otherwise the best available.
- Each player can be drafted **once per lobby**.
- **`canPick`:** the player must fit an open slot, unless nobody at that club fits. Then any player is allowed, and he plays out of position.
- Each human has **1 club reroll** per draft. Bots never reroll.
- **Position filters** (ALL/GK/DF/MD/ATTK):
  - They stay set between turns.
  - With a filter on, `REEL_LANDED` re-spins until it hits a club with free players in that group.
  - If none exist league-wide, `SPIN_REEL` refuses and shows a notice.

### 2.4 League & season

- The league is **always 20 teams and 38 rounds** (double round robin).
- Drafted teams replace the N weakest clubs by `clubStrength`, which uses the same `Sim.power` phases as the engine. Hull, Coventry and Ipswich are the weakest.
- Clubs (`'c:ARS'`) play with their full-squad best XI (`clubLineup`, 4-3-3). The draft does not affect them.
- Rounds are played in **6 blocks** (`chunkSizes` 7,7,6,6,6,6).
- Block flow:
  1. `ready`: bench swaps happen here.
  2. `playing`: one week per 420 ms, or skip to the end.
  3. `summary`: tabs for Table, Head to head / Your matches, Top scorers, Events and Team status.
  4. `CONTINUE` leads to the events.

### 2.5 Match engine (`Sim`)

- **`Sim.power(lineup, mods)`:**
  - Each slot feeds attack, control and defence by its line role multiplied by player-type aptitude.
  - The results are weighted averages, so stacking forwards adds nothing by itself.
  - It also returns `attackers` and `exposure`.
- **`Sim.expectedGoals`:**
  - `1.3 · exp((atk − oppDfn)/strengthSpread)`.
  - Possession comes from the control difference (0.35–0.65), raised to the power 0.6.
  - +2.5 % per attacker over 3.
  - The opponent gets +`counterPerGap` per exposure point (attackers over 3 plus defenders under 4).
  - Home advantage is 1.08 / 0.92. Goals are Poisson.
- **Goal scorers** are weighted by `SCORE_WEIGHT[slot] × (eff/80)^4`. Player ratings feed MVP.
- **Calibration:** `strengthSpread` 22 gives a champion average of about 83–85 points and last place about 25.

### 2.6 Injuries, reserves, fatigue (`Sim.updateFitness`, every week, drafted teams only)

- **Injury:** per starter per week, the chance is `0.011 + 0.0015·max(0, age−29)`.
  - Length is drawn from [1,1,2,2,3,3,4,5,6,8] weeks, with a random injury type.
- **Tired:** otherwise, the chance is `0.03 + 0.005·max(0, age−29)`. It lasts 1–2 weeks and the player plays at **85 %**.
- **Reserve cover** is deterministic, with no RNG:
  - The best undrafted player who fits the slot, natural position first, rated at least 5 below the injured player.
  - He plays at a rating clamped between 5 and 12 below the injured player (`reserveStep [5,12]`).
  - Reserves are unique: no reserve covers twice, and none comes from a bench or the prospect pool.
- **Lucky Tape** halves the ordinary injury risk and the ordinary fatigue risk (same half as the soft pitch / science lab, so they do not stack). Scripted injuries (pushed player) and forced fatigue (cards, camp, cup "All in") still happen. The physio "prevent" option stops all new injuries for one block.
- **Lobby-size scaling (top 6):**
  - The top 6 clubs by `clubStrength` are ARS, CHE, LIV, MCI, MUN and TOT.
  - Their attack, control and defence are multiplied by `topClubFactor(h) = 1 − topClubTrim·clamp(h−2, 0, 6)/6`.
  - `h` = **number of human managers** (bots do not count). `topClubTrim` = 0.03.
  - So 1–2 humans: 100 %, 4: 99 %, 6: 98 %, 8: 97 %.
  - The lobby shows the percentage when it applies.
  - Measured with auto-pick and no bench: with 8 managers, a manager wins about 25 % of seasons (was 3 %), and the top-6 average is about 60 points (was 65). The numbers vary a lot between runs.

CONFIG at a glance:

```
maxManagers 8, draftRounds 11, pickSeconds 15, dilemmaSeconds [28,14], quickEventSeconds [8,4], maxRelics 2,
relicPauses [1,3], benchSwaps 2, reelMs 2000, formationReelMs 1800, botReelMs 1000, botPickMs 450, weekRevealMs 420,
chunkSizes [7,7,6,6,6,6], pushInjuryChance 0.35, counterPerGap 0.03, reserveStep [5,12], strengthSpread 22,
topClubCount 6, topClubTrim 0.03
```

## 3. Roguelike & pacing systems

### 3.1 "?" event cards (`DILEMMAS`, `EVENT_KINDS`)

After every block except the last, each manager gets one card.

- **Humans** are queued one at a time.
- **Bots** resolve instantly with a random option.

There are **15 random events and 1 special relic card.** Older notes say 14; `mystery` was added later.

| Kind (key → UI label) | Weight | Events (id: title) |
|---|---|---|
| `valg` → **Choice** | 4 | `congested` Fixture pile-up · `mentality` Tactical crossroads · `camp` Mid-season training camp · `contract` Contract drama · `scout` Misplaced scouting report · `sponsor` The sponsor wants an advert |
| `sjanse` → **Gamble** | 2 | `prospect` The kid knocks on the door · `lab` Mystery training method |
| `gave` → **Gift** (quick) | 2 | `physio` The miracle physio · `hotstreak` Purple patch · `fanfund` The fans chip in · `mystery` Mystery parcel in the dressing room (gives a relic or +2 %) |
| `uflaks` → **Setback** (quick) | 2 | `flu` Stomach bug in the camp · `boots` Wrong boots delivered · `haircut` The keeper has a new haircut |
| `relikvie` → **Relic** | 0 | `relic` Choose a relic (special, only at relic pauses) |

**How a card is drawn (`buildDilemmaFor`):**
1. At relic pauses, the relic card comes first.
2. Otherwise, a kind is drawn by weight from the kinds that still have unused events. Where possible, it is not the same kind as the manager's previous card.
3. Then an unused event of that kind is chosen. `build()` returns `null` if the event does not apply, and the next candidate is tried.
4. Events **never repeat per manager** until the whole pool is used up. `usedDilemmas` resets on `REDRAFT` / `CREATE_GAME`.

**Effects:**
- Most effects last **one block**, through `season.mods[mid]` (`att`, `def`, `all`, `playerMult`, `rest`, `push`, `camp`, `noInjury`, `prospect`, `bench`).
- `CONTINUE` clears the mods.
- `push` schedules a 35 % injury in `pending`.

**Card UI:**
- Every option shows a bold effect line from `EVENT_FX[id.key]` (or `o.fx`).
- The safe option is tagged "Safe" and is used on timeout.

**Timers** (`eventSeconds`) are linear in the number of **human** managers, from 1 to 8:
- Choice/Gamble: **28 → 14 s**.
- Gift/Setback (quick): **8 → 4 s**.

**Hand-over screen** ("Pass the phone to X"):
- Shown only for Choice/Gamble cards with 2 or more humans.
- Quick cards and solo players skip it. `s.dilemma.next` is prebuilt so the UI knows which case it is.
- Gift/Setback cards have 2 options each (for agency) and stay quick.

### 3.2 Relics (`RELICS`)

The relics are original names:

| id | Name | Effect | Trigger |
|---|---|---|---|
All numbers live in **`CONFIG.relic`** (14 Dec balance audit, PR #5; Fredrik approved and it went live on volleyo.org on 14 Dec after his own validation over 9,600 season continuations. No further balance changes planned for now). The engine and every relic text (`RELICS[].fx`, built with `relicPct`) read them, so change a value there only.

| id | Name | Effect (14 Dec) | Was | Trigger |
|---|---|---|---|---|
| boot | Golden Boot | Best attacker on the pitch +5 % | +8 % | `Sim.lineup` |
| baton | Conductor's Baton | +2 % midfield control | +5 % | `playMatch` (hit when it flips control) |
| knife | Counter Knife | +25 % chances vs a better attack | +10 % | `playMatch` |
| wall | Concrete Wall | +5 % defence, −2 % attack | same | `playMatch` |
| tape | Lucky Tape | Half the ordinary injury **and fatigue** risk | injury only | `updateFitness` |
| magnet | The Cauldron | +11 % chances at home | +6 % | `playMatch` |
| scope | Scout's Spyglass | Bench players **and emergency reserves** +5 when they cover an injury, plus one bench re-spin | bench +2 | `Sim.lineup`, `BENCH_RESPIN` |
| gloves | Iron Gloves | Keeper +9 % | +6 % | `Sim.lineup` |
| sling | Giant's Sling | +16 % chances vs teams above you | +8 % | `playMatch` |
| academy | Academy Badge | Age ≤23 +6 % | +4 % | `Sim.lineup` |
| oldguard | Old Guard Medal | Age ≥30 +3.5 % | +5 % | `Sim.lineup` |
| chalk | Wing Chalk | Wide slots +2 % | +5 % | `Sim.lineup` |
| scarf | Away Day Scarf | +11 % chances away | +6 % | `playMatch` |
| horn | Derby Horn | +20 % chances vs other managers | +10 % | `playMatch` |
| drum | Momentum Drum | +12 % chances after a win | +4 % | `playMatch` |

- **Scout's Spyglass is passive** (`scopePlus(m)`, `benchPlusOf(s, m)`): it is read from `m.relics` every time, so it ends the moment the relic is put away and can never stack. `bench.plus` now holds only card/cup bench boosts (Sharp bench, Bench training, favour). Before 14 Dec `addRelic` added +2 to `bench.plus` for good, even after the relic was replaced. Healthy starters get nothing from it.
- Lineup relics (Boot, Gloves, Academy, Old Guard, Chalk) also act on whoever stands in the slot, reserves and bench cover included (unchanged).
- Tests: `node tests/relic-balance.js index.html` (296 deterministic checks: every value, conditions on/off, stacking, Tape on injury + fatigue, Spyglass on bench + reserves, removal, re-acquire, duplicates). `node tests/relic-value.js index.html 60 2,3,4,6,8` (expected league points each relic adds by lobby size, see the PR for the table).

- Relics are picked **1 of 3** on the relic card after **block 2 and block 4** (`relicPauses [1,3]`). The `mystery` gift can also give one.
- **Max 2.** A third replaces the oldest. On the relic card with 2 held, the player can also choose "Keep what I have".
- Hits are counted in `season.relicHits` and logged once per block (`Sim.logRelics`).
- Bots get relics too, through their instant random choice.

### 3.3 Bench (`Bench`, 3 reels)

- At `START_SEASON`, every manager blind-spins **3 bench players**: one DF, one MD and one ATTK.
  - Each is drawn at random from the top 40 undrafted players with that primary group.
  - A player is never on two benches, never a reserve and never a prospect.
- On the block `ready` screen, a human can bring **1 bench player in per block**, **`benchSwaps` = 2 per season** (old, see the 13 Dec bench notes: swaps were removed; the Spyglass now gives +5 cover and one re-spin).
  - The bench player must fit the target slot (`canSwap`).
  - He plays the whole next block in that slot while the starter rests. A tired starter recovers. It also works for an injured starter.
  - `BENCH_UNDO` refunds the swap before the block starts.
- Bots only swap to cover an injured starter.
- The three bench reels spin together (1.5 / 1.8 / 2.1 s) on the ready screen. They are UI-only, and the result is already in state.

### 3.4 Winter window (added 13 Dec)
- After block 3 (`CONFIG.winterAfter` = 2, i.e. after round 20) the "?" card for that pause is replaced by the **Winter window** card (`DILEMMAS.winter`, kind `vinter`, special).
- `Winter.offers`: 3 distinct XI slots drawn with `shuffle(s, …)`; per slot one target drawn with `pickOne` from the 12 free players who fit the slot naturally and are closest in rating to the current player (+1). Free = undrafted, not on any bench, not covering an injury, not already offered in this window.
- The manager toggles 0–3 rows (UI-only `local.winter.sel`) and confirms; `RESOLVE_DILEMMA {key:'done', picks:[i]}`. Timeout = no transfers. Hand-over screen and timer (`dilemmaSeconds`) as for Choice cards.
- `Winter.execute` re-validates each pick; the outgoing player leaves `draft.drafted` (back to the pool), his fitness/reserve entries are cleared and his unserved injury weeks are taken off `lostWeeks`. Signings are logged in `season.transfers` and as one log line.
- Bots: `Winter.botPicks` signs a target only if his rating beats the current player's effective rating (injured = 0).
- Tests: `node tests/winter.js $PWD/index.html 40` (invariants: no duplicate players, drafted map consistent, no bench/reserve clash, valid offers); `tests/winter-ui.js` (puppeteer).

## 4. Current UI & pending work

### 4.0 Pitch Panic reskin (13 Dec, live; overrides older visual notes in 4.2–4.3)
- Name "Pitch Panic!", tagline "Draft your mates. Sim the season." Spec: `mockups/RESKIN.md`. Visual only; logic, state, RNG, timers untouched.
- Fonts: `src/fonts-pp.css` (Silkscreen 400/700 for all text, Bungee for the logo), included by `build.sh` instead of `fonts.css`. `style.css` fully rewritten (pre-reskin copies in `screens/pre-pitchpanic/`).
- Assets in app.js: `shield()/badge()/mbadge()` 10×11 pixel crests (original, `CREST` map), `shirt()/playerShirt()/colourShirt()/openShirt()` 14×14 kits (`KIT_OVERRIDE`), `SPRITES`+`sprite()` 16×16 art, `logo()`, `STADIUM` svg injected once into body, `ppHeader()` shared header with step chips, `youPlace()`.
- Title screen = `local.title` (data-act toSetup / toTitle). Puppeteer tests must click `[data-act=toSetup]` before typing names.
- Draft: team pitch left (≥1000 px), club panel + groups right, ticker below; timer is a "0:15" chip (`data-fmt="clock"`). Ring and pickbar removed.
- Season: table left, "Your block" + "Squad news" right, 6 block segments + "Open ? cards". Event cards: kind chip, 14-block timer (`#timerBlocks`, driven by `updateTimer`), `EVENT_ART` sprite, up-next queue, legend. Relic pick has its own view (`viewRelic`). Final: trophy + confetti, 4 tiles, awards with sprites.
- Not built (no feature behind them): title menu "Continue" and "Options"; formation reel stays horizontal.

### 3.5 Armbands (added 13 Dec)
- `season.bands[mid] = {captain, star}`; `Bands.defaults(m)` at START_SEASON (captain = best non-attacker, star = best attacker). Humans change them with `SET_BAND` on the 'ready' screen before every block (same player for both = swap). Bots keep defaults.
- Captain: injury chance × `CONFIG.captainInjuryMult` 0.6. Star (option A, 13 Dec): `Sim.starPlays` → team attack ×(1 ± `CONFIG.starTeamAtk` 0.03) in `playMatch` (+ when he starts fit, − when out/tired/rested); injury chance × `CONFIG.starInjuryMult` 1.3. Measured +2.5 pts/season vs no star. Winter signing inherits the outgoing player's band. Test: `tests/bands.js index.html 80`.

### 4.0b Readability pass (13 Dec)
- Fonts: Silkscreen for headings, buttons, chips, labels, numbers; Pixelify Sans (in fonts-pp.css) for running text, base 16 px. Tilt only on relic cards and formation panels. `help(html)` = small "?" details for long explanations. Group colours avoid green/red/yellow (green good, red bad, yellow press/selected). Relic sprites redrawn football-themed (wall in goal, boot+ball, tactics board, ball with speed lines, taped ankle, stand with flares, binoculars over clipboard).

### 4.1 Screens (`views` in `render`)

- **Lobby:** managers, bots, league, rules, records.
- **Formations:** one reel per manager, mini pitch, reroll.
- **Draft:** see 4.2.
- **Draft done:** ranked mini pitches.
- **Season:** ready (block card, bench, table), playing (latest round), summary (tabs).
- **Dilemmas:** hand-over screen, then the card with its timer.
- **Final:** champion, drafted teams, awards (MVP, top scorer, biggest injury blow, best defence), final table.

### 4.2 Draft player selection (styled after Fredrik's mockup, 13 Dec)

- **Status bar `.draftbar`:**
  - "Round X of 11" and "Pick n of N".
  - A countdown ring `#timerRing`: `UI.updateTimer` sets `--p`, and the ring turns red under 5 s. The number is `#timerText`.
- The turn box (`.turn`) is hidden while a human picks. It shows during spins and bot turns.
- The club reel sits under the status bar.
  - `REEL_W = 92` in JS **must match** `.reel-item { width: 92px }` in CSS.
- **Club header `.clubhead`:** large SVG crest `badge(cid,'lg')`, uppercase name, and the chip "Best: N · M players available".
- **Tools row:**
  - Fits / Whole squad (`local.filter`).
  - New club (1/1).
  - ALL/GK/DF/MD/ATTK (`local.pos`). These also steer the reel.
- **Segmented control** "Position | Rating" (`local.sort`, default `'pos'`), with "Sorted: highest rating first".
- **Position view** `.pgroups`:
  - 4 group cards: GK · Goalkeeper (green), DF · Defence (blue), MD · Midfield (purple), ATTK · Attack (red).
  - 2×2 on mobile, 4 columns from 900 px.
  - A player is grouped by his **primary** position (`primaryGroup`).
  - With a position filter on, only that group shows, at full width.
  - Inside a group, players are sorted by rating, highest first.
- **Rating view:** one flat list of `.pcard`s sorted by rating, with a fit/lock tag.
- **Row `.pcard.prow`:**
  - Portrait, rating box, abbreviated name (`abbrName`: "W. Saliba"), and "age yrs · positions".
  - A lock icon shows if the player is taken.
- **One tap picks:** `button.pcard.pickable[data-act=pick]` dispatches `DRAFT_PLAYER`. There is no confirm step.
  - Rows that are taken (`.locked`) or ineligible (`.nofit`) are dimmed and `disabled`.
  - Hover/focus-visible lifts the row 2 px with a floodlight border.
  - The entrance stagger runs once per landed club (`local.enteredSpin` vs `draft.spinToken`), not on filter taps.
- **Sticky `.pickbar`:** "Tap a player to pick", plus whose turn it is, the formation and the open positions. It is info only.

### 4.3 Pictures

- Artifacts cannot load remote images (CSP), and real crests and photos are licensed, so everything is inline SVG:
  - `badge(cid, cls)`: a shield in club colours with 6 patterns chosen by a hash of the club id.
  - `kit(p, label)`: a shirt with the rating, used on the pitch and bench. GKs wear a lime kit.
  - `portrait(p)`: a head-and-shoulders silhouette in the club shirt, used in the pick list, latest picks and awards.
- **Optional images:** `MEDIA.clubs[cid]` / `MEDIA.players[pid]` accept only `data:image/...` URIs. Anything else falls back to the drawn SVG, so an image never shows broken. This path is not yet tested with a real image.
- **Icons:** `icon(name)` draws line icons (24 grid, stroke 2, `currentColor`) from `ICONS`. Maps: `RELIC_ICON`, `KIND_ICON`, `LOG_ICON`. `logLine(e)` renders a log entry with its icon.
- **No decorative emojis** anywhere in the UI or log texts. The `emoji` fields in `DILEMMAS` and `RELICS` remain as data but are not rendered.

### 4.4 Active design rules (Fredrik, standing, for every UI)

- **Visual:**
  - Nested radius: inner = outer − padding (`--r-in`).
  - Alpha borders (`--line`).
  - OKLCH palette.
  - Gradients use `in oklch`.
  - Icon stroke matches the weight of the text beside it.
  - Scrollers and carousels fade their edges with `mask: linear-gradient(90deg, transparent, black 15% 85%, transparent)`. Applied to the reels.
  - Blur the outgoing icon on icon swaps.
  - Dark-mode depth comes from lighter surfaces, not shadows.
  - Use `100dvh`, never `vh`.
  - Product shots on white use `mix-blend-mode: multiply`.
- **Motion and UX laws:**
  - Snappy UI motion under 300 ms, eased, never linear (timers excepted).
  - Frequency of use: frequent actions animate less. `render()` strips `.fade-in` when the screen key is unchanged.
  - Exaggerated feedback and follow-through: the landed reel item pops in 280 ms.
  - Fitts: 44 px hit areas (chips use an `::after` hit area).
  - Hick and Miller: few choices, chunked information.
  - Doherty: respond within 400 ms.
  - Postel: tidy name input.
  - Jakob: familiar patterns.
  - Respect `prefers-reduced-motion`.
- **Look:** "floodlit night match".
  - Pitch-dark green surfaces (hue 158) stepping lighter.
  - Floodlight yellow `--accent` for primary actions, timers and the reel marker.
  - Barlow Condensed for headings and numbers, with `tabular-nums` on ratings, timers and tables.
- **Density:** `--pad` 12, `--radius` 18, buttons ≥44 px (big 50 px).

### 4.5 Known issues, open items, edge cases

- **Fixed 13 Dec:** CHE and MUN had 26 players (Welbeck at CHE, Heaton as 3rd GK at MUN). Both rows removed, with a comment in data-2.js / data-4.js. The import script that applied the 25 cap lived in /tmp and is gone, so why these two slipped past it cannot be traced. MUN now has 2 GKs, like LIV.
- **Language mismatch:** Fredrik's latest mockup and some requests say Norwegian UI ("Posisjon", "Runde 3 av 11"). The UI is English by his 12 Dec decision. Ask him if he wants Norwegian back.
- **Re-rendering:** `render()` rebuilds all of `#app` on every dispatch.
  - Keep heavy work out of views.
  - Avoid state in the DOM.
  - Text inputs live in the lobby only, which does not re-render while you type.
- **`Records.save`** runs from the Controller and sets `season.recorded` directly. This is a small side effect outside `dispatch`. Keep it in mind for multiplayer sync.
- **Multiplayer (v2) is not built.** The design allows it: send actions to a server and call `Store.replaceState`.
- **Balance numbers are noisy.** Use 30 or more seasons per lobby size before you tune `topClubTrim` or `strengthSpread`.
- **The `--i` stagger** is capped at 8, so long lists don't wait.
- **Mobile 2×2 grid at 390 px:** long names get truncated ("K. Tzola…"). Wider phones and the 4-column layout are fine.
- **Not visually checked:** the landed-reel pop and the hover lift. They are hard to see in headless screenshots.
- **Stray files:** `1-lobby.png` … `9-final.png` in the `venne-liga/` root are old test screenshots and safe to move into `screens/`.
- **Possible next polish** (Fredrik said visual polish comes next): match the mockup's group card spacing on very small phones, and decide on Norwegian vs English.

## 3.6 "?" rarity wheel, Icons, duels (13 Dec, Fredrik)
- Every random "?" card first spins a tier reel (CONFIG.tierSpinMs 1600, timer extended by that). TIERS in app.js: Common 45 (valg/gave/uflaks), Gamble 25 (sjanse), Rare 20 (kind sjelden: masterclass, superagent, genius), Icon 10 (kind ikon). Icon falls back to Rare if no bench left / no icon improves the XI. Relic and winter pauses have no wheel. Bots roll tiers too; log lines get "Rare card:"/"Icon card:".
- Icons: ICON_DATA (24 PL legends, rating 85–91) in club 'ICN', never in a league pool (gold kit). Card offers 2 icons that beat the weakest fitting starter; signing (via Winter.execute) costs the whole bench (pids [], swaps 0, bench.icon set; bench re-spin blocked). Replaced player returns to the pool. viewIcon() UI.
- Duels: Duel.pairs = manager pairs meeting in the next block, max one per manager per block, none before the last block. Human gets "Challenge / Not this time"; bot opponent always accepts; human opponent gets "Accept / Chicken out" (decline = challenger +2 %, CONFIG.duelDeclineBonus). Two bots: 50 % (botDuelChance). Duel.settle after each week; winner gets mods.duel = CONFIG.duelPrize 1.05 for the block after (applied in CONTINUE). power() multiplies all by mods.duel. "Duel" tag in live week and Your block.
- Test: tests/duel-icon.js index.html 40. stress.js loop guard raised to 2000.
- Time limit (Fredrik, 13 Dec 13:00): settings.timers, OFF by default (lobby "Time limit Off/On" under Bots). Off = no draft or card clock, no auto-pick or auto-choice, "If time runs out" notes hidden (#app.no-timers .timeout-note). On = old behaviour. Tests: tests/notimer.js (off), tests/grouped.js turns it on.
- Icon morale (Fredrik, 13 Dec 13:07): CONFIG.iconMorale 0.02 — a fit Icon in the XI (not covered by a reserve) gives the whole team ×1.02 on attack, control and defence in playMatch. +1 % all season ≈ +3.4 pts (300-season sim), so +2 % ≈ +7 pts if held all season.
- Icon reunion (Fredrik, 13 Dec 13:10): ICON_DATA 5th field = old clubs in this league. iconLinks(m,p) counts XI teammates whose current club is one of them; >= CONFIG.iconLinkNeed 3 → +CONFIG.iconLinkBonus 1 rating (Sim.lineup via iconBonus). Card shows old-club badges and n/3. Also font-variant-ligatures: none (Pixelify "fi" ligature showed as "A").

## 3.7 The Cup (Fredrik, 13 Dec 13:40)
- Cup module in app.js. START_SEASON: s.season.cup = {alive: 16 shuffled teams (all managers + strongest clubs), rounds: [], winner}. Rounds (CUP_ROUNDS R16/QF/SF/Final) played in CONTINUE after blocks 2–5 (CONFIG.cupAfter [1,2,3,4]), after mods reset, via Cup.playRound → s.dilemma.cupNight {round, ties, prizes}. Engine strength (Sim.power + top-club trim), no table/stats effect; draw = 50/50 penalties.
- Every manager win: Cup.prize spin, bad with CONFIG.cupBadChance 0.22 (Fredrik's number). CUP_PRIZES good: boost +3 % (mods.cup), swap +1 bench swap, heal; bad: party/Hangover −2 %, legs 2 tired. Swap/heal fall back to boost when useless. Final winner: mods.cup × CONFIG.cupWinnerBoost 1.06 for the last block. power() all × mods.cup.
- UI: viewCup (Cup night) shown before the ? cards; CUP_SEEN continues (SHOW_DILEMMA and nextDilemmaOrChunk wait while cupNight is set). Prize reels per human winner (PRIZE_REEL weighted 5:2). Log type 'cup' on the ready screen; "Cup winner" award on the final screen.
- Tests: tests/cup.js index.html 60. All node tests dispatch CUP_SEEN before SHOW_DILEMMA; ui2.js clicks cupSeen. Measured: managers win the cup ~10 % of seasons (2 humans + 0–2 bots).
- Block recap (Fredrik, 13 Dec 13:56, chose mockup 1): summary stage shows blockRecap() full width: one .rc-box per human (record, position, all matches), 2 humans = head-to-head cards in the middle column, 3+ = boxes in a row + head-to-head band below. Replaced the "Your block" panel on the summary screen (playing screen keeps yourBlock). Mockups in mockups/h2h-*.png; final-screen mockup mockups/final-*.png (awaiting his feedback).
- Final screen (Fredrik approved mockup, 13 Dec 14:01): viewFinal top row .fz-top = Your teams (managers, pos/WDL/pts) | League champions (trophy, confetti) | Cup winners (silver SPRITES.cup, final score); then Season stats tiles from seasonStats(s) (hot streak, losing run, turned the ship = lowest pos from week 6 vs final, biggest win, heaviest defeat, giant killer vs top 6, best block, draw specialist, duel king; tiles with nothing to show are dropped); then Awards + Final table. Old champ hero and "drafted teams" list removed.

### Club badges v4 (13 Dec, Fredrik)
24×24 pixel badges, nickname symbols (original art, never copies of real crests): BADGE_SHAPE / BADGE_PAT / BADGE_SYM (13×13 grids, '#' symbol colour, 'x' dark, '+' light) / BADGE_DEF [shape, pattern, symbol, symbol colour] per club incl. ICN, pixelBadge() cached. badge(cid) uses it (class b24, square via CSS); old 10×11 shield() kept for mbadge and clubs without a def. Busy patterns (stripes/hoops/sash) get a round plate r 8.8 behind the symbol. Sheet: mockups/badges-v4.png. Version 1797170912-8783.

### Club badges v5 (13 Dec, replaces v4 above)
Fredrik found v4 random-looking. v5 = one shared 32×32 shield system: black outline, rim + top name band (3-letter code in a 3×5 pixel font) in colour 2, bevelled field, roundel behind the symbol on busy patterns (stripes/halves), every symbol outlined. Symbols are drawn as simple SVG vectors (tools/badges/syms.js), rasterised to 20×16 in Chrome (raster.js → grids.json) and embedded as BADGE_SYM in app.js. pixelBadge(def, code, a, b, label, cls). Sheet: mockups/badges-v5.png.

### Club badges v7 "kit of parts" (13 Dec, Fredrik picked direction C of 3; replaces v4–v6 notes)
Each club has its own silhouette in BADGE_SHAPES (heater, circle, octagon, hexagon, castle, spade, rsquare, house, oval, french, scallop, tabbed, wheel, horned, rbottom, pennant, diamond, notched, ogee, crown) + band style (top band with code and two stars / ring band / ribbon scroll) + pattern (plain/stripes/halves; busy patterns get a roundel) + symbol from BADGE_SYM (26×21, shaded). BADGE_DEF[id] = [shape, band, pattern, symbol, symbol colour, symY?, bandY?]. viewBox 42×42. Edit symbols in tools/badges/syms.js, run raster.js, then re-embed. Sheets: mockups/badges-dir-*.png (A sticker, B classic, C chosen).

## Pennants, reel tiers, Cult Heroes (13 Dec, version 1797175078-61cc)
- Club badges are now hanging pennants (PENNANT_DATA in app.js: per club palette + 48×48 pixel rows, run-length drawn to SVG paths by pennant()). Made with tools/badges/set.html (SVG → 48×48 quantised to club palette), exported by tools/badges/export.js (puppeteer). The v7 "kit of parts" badge code is gone (backup /tmp only).
- Draft reel cells are coloured by the best free player at that club who fits the spinner's open slots: gold 84+, purple 80–83, blue 76–79, grey <76 or "No fit" (clubReelItem/reelTier, CSS .rtier-*). Label under the code: "Best NN".
- Cult Heroes club 'HRO' (HERO_DATA, 19 players 82–87 with era "NEW 11/12"). drawHeroes(s) at CREATE_GAME puts a seeded 5-a-side (1 GK, 1 DF, 1 MD, 1 ATTK + 1 any) in s.draft.heroes; clubPids(s, cid) returns it for HRO. SPIN_REEL lands on HRO with CONFIG.heroChance 0.05 when it has a free player in the active filter. HRO is never a league club; it is in the reel filler pool. Neon pink/cyan cell "N heroes". Test: tests/heroes.js index.html.

## More relics + "?" cards (13 Dec, version 1797177519-7f75)
- CONFIG.maxRelics 3 (was 2). Relic picks still after block 2 and 4; the third slot fills via Mystery parcel (gift) or the new rare card "The old kit room" (chest: pick 1 of 2 relics).
- 8 new relics (RELICS): gloves (GK +6 %), sling (+8 % chances vs teams above you, sortedTable per match), academy (age ≤23 +4 %), oldguard (age ≥30 +5 %), chalk (wide slots RB/LB/RWB/LWB/RM/LM/RW/LW +5 %), scarf (+6 % away), horn (+10 % vs managers), drum (+4 % after a win, table form). Lineup ones in Sim.lineup, chance ones in playMatch boost(); logs in Sim.logRelics.
- New card mods: mods.home / mods.away / mods.vsMgr (chance multipliers in boost()), mods.lowInjury and season-long s.season.lab[mid] (half injury risk, same half as Lucky Tape so they do not stack).
- 11 new cards: valg mindgames, party; sjanse penalties, storm; gave viral, pitch; uflaks bus, referee; sjelden science, loan (top-6 player for one block via mods.prospect), chest. FX lines in EVENT_FX or option fx.
- Cards that swap a player into the XI set d.swap {in,out}; swapRow() shows In / Makes way with kits (prospect + loan). Prospect option fx now names who he replaces.
- 13 new 16×16 sprites (SPRITES.gloves … chest), EVENT_ART maps cards to them. Screenshot script tests/cards-shot.js (needs puppeteer in /tmp/t).

## QoL pass (13 Dec, version 1797178987-dfb9, Fredrik: "Liker alle, kjør på")
- Relic pick: relicFit(s,m,r) one synergy fact per relic on each card (.rfit); "Your team" details panel with mini pitch; hovering/focusing a card lights up affected slots (relicAffects → data-hl, pitch slots carry data-si, listener relicHl).
- Ready screen rebuilt: one tab per human (local.rmgr, .rmtabs), per manager: pitch + armbands (bandRows), fixtures(s,m) for next block (H/A, opponent place, Friend/Duel tags), block info, bench row. Table moved to a <details> below; at week 0 it shows strengthTable (ATT/MID/DEF/All by Sim.power). bandCard/benchCard removed. Blockbar sticky on PC too.
- Table arrows: s.season.prevPos set in Sim.startChunk (week > 0); table() shows ▲n/▼n.
- Bench: full name + age under reel, last name in reel cells, buttons "Bring him in for one block, instead of: CB · E. Pinnock 76".
- "No head to head this block" in a small panel.
- buildSchedule rewritten: greedy home/away balancing + best of 30 seeded tries (worst block now ~5/2 instead of 1/6 or 0/6).

## Duel prize wheel, Uncommon tier, reel colours (13 Dec, Fredrik)
- Readable digits: @font-face 'PP Digits' (Jersey 10, digits only, size-adjust 125%) first in --read. Duel sprite S redrawn.
- Duel winners no longer get flat +5 %: Duel.settle stores duelPrize[winner] = loser; CONTINUE draws drawDuelPrize (CONFIG.duelTiers common 45 / uncommon 30 / rare 18 / icon 7) from DUEL_PRIZES (buzz, icebath | extrasub, fired | bragging, shelf, sore | legend, golden), applies it, logs it, and sets s.dilemma.duelNight when a human is involved. Screen viewDuelNight (reel per human winner, prize pops in), action DUEL_SEEN, shown before cup night. legend = best free Icon for the weakest slot via mods.prospect for one block (prospect card skips when mods.prospect is set); golden = s.season.golden[mid] → mods.golden 1.03 every block. Tests call D('DUEL_SEEN') before CUP_SEEN.
- "?" rarity wheel: new Uncommon tier (weight 15, kind gave), Common now valg+uflaks (35). TIER_LOOK uncommon green.
- Draft reel colours now one ladder for all wheels: Icon gold (best free ≥86), Rare blue (83–85), Uncommon green (80–82), Common grey (≤79); dimmed + "No fit" when nothing fits your open slots. Heroes neon unchanged.

## Reel juice + Uncommon in the cup (13 Dec, version 1797180659-6761)
- Cup prizes have tiers: boost common, swap/heal uncommon, new `magic` rare (+6 % next block), party/legs = bad (Setback). CONFIG.cupTiers {common 50, uncommon 35, rare 15}; bad share unchanged (~22 %). PRIZE_REEL weights 5/3/2/2 by tier.
- runReel: 130 ms wind-up (strip pulls back 26px) before the spin; reelTicks() pulses .reel-marker (.tick) each time a cell passes; on land celebrate() puts a fixed .burst (ring + pixel confetti, 0/6/10/16 particles for common/uncommon/rare/icon+hero) in the tier colour, and rare/icon jolt the reel (.jolt/.big, icon landBig squash). Tier read from .rtier-* or [data-tier] (tierItem/duelTierItem/prizeItem carry it).
- Unboxing: .dp-win and cup prize names pop with a wobble (unbox) + sprite lidPop + outline glow; ? card flips in (rotateY) after the tier reel; relic cards are dealt one by one (only on first render, via .fade-in).
- All off under prefers-reduced-motion. Shot scripts: tests/juice.js, tests/burst.js (need puppeteer in /tmp/t).

## Playtest QoL (13 Dec 18:15, version 1797182194-974d)
- tests/play-click.js (puppeteer from /tmp/t): plays a whole game by real clicks (`node play-click.js pc|m tag humans bots`), screenshots each new screen, counts reel bursts, reports page errors and horizontal overflow. 4 runs (PC 2+2, mobile 2+2, PC 4+0, PC 1+3): all finished, 0 errors, 0 overflow, 38–44 landing bursts per game.
- Top bar: with 2+ humans it lists every human's place in their colour, best first (youPlace); phones show the top 2. Was only the first human.
- Formation screen: 4 teams on one row on PC (.fgrid.n4). Draft-complete grid kept as is (pitches too narrow in 4 cols).
- Phones: turn box no longer repeats "Needs" (the sticky strip has it).

## Cup plan + block report (13 Dec 18:37, version 1797183451-e69d)
- Cup plan: CONTINUE sets s.dilemma.cupNight = { plan: true, round, plans: {} } when a human has a tie (Cup.needsPlan). Actions CUP_PLAN {mid, plan} and CUP_KICKOFF (only when every needed human has picked) → Cup.playRound(s, plans). CONFIG.cupPlans: rest {cup 0.95, league 1.02}, norm, all {cup 1.05, tired 2, tiers common 25/uncommon 40/rare 35}. Bots play Normal. Random Setbacks removed (party/legs prizes and cupBadChance deleted). Cup.winChance(s, id, plan) = Poisson win + half the draws, shown on each option. UI viewCupPlan/CUP_PLAN_UI. Tests use a CUP_PLAN+CUP_KICKOFF helper before CUP_SEEN; cup.js also checks winChance and records win rate per plan.
- Block report (facts only, Fredrik's choice): results now store xg [home, away] and ph [[atk,ctl,dfn] home, away] for managers' matches. blockReport(s,a,b) under the recap: chances worth (expected pts) vs won, phases vs opponents' average (bar + line), "What happened" from the log (injury, tired collapsed into one line, relic, bench, cup, duel). No advice, no ≈pts per cause. Check: over 10 seasons expected pts/game 1.51 vs actual 1.52.

## Team styles + Morten Gamst Pedersen (13 Dec 19:08, version 1797185309-9fcf)
- STYLES / styleOf(p): Talent ≤21, Veteran ≥31, else Rock (GK/CB), Flair (ST/LW/RW/CAM), Engine (CM/CDM/LB/RB). styleCounts(pids) → counts, levels (STYLES[k].at thresholds), Mentor, Clubmates groups. Counted on the pitch (xiPids: no reserves; bench/prospect count).
- Thresholds: Flair 5/7, Engine 5/7, Rock 4/6, Talent 2/4, Veteran 3/4 (raised so a best-rating draft rarely gets them free: auto teams ~13 % any one set). CONFIG.styleBoost per level: Flair 3 % attack, Engine 2 % control, Rock 2 % defence, Veteran 1 % all three + half injury and tired risk (styleInjury 0.5); Engine halves tired risk (styleTired). Talent: growTalents() at block end, +1/+2 per block (lvl 1/2), cap talentCap [4, 8], stored in season.growth, log type 'growth'. Mentor (2 Talent + 2 Veteran): Talents +1. Clubmates (CONFIG.clubmates [3,4,6]): +1/+2/+3 rating each.
- Applied in Sim.lineup (rating adds) and Sim.power via lineup.sty (phase multipliers). Fitness uses the set levels.
- Balance (tests/style-balance.js, 80 games, swap to style within −6 rating): best 53 pts; Talent 59, Veteran 56, Flair 55, Rock 54, Engine 56, Clubmates 56, Mentor 64. Auto-draft managers 1.53 pts/game (was 1.52).
- UI: styleChip on draft rows + "Activates X" (styleGain), styleBar tracker above the pick list and "Styles on the pitch" on the ready screen. Tooltips (title) explain thresholds.
- Heroes: Morten Gamst Pedersen LW 83 (BLB 05/06).

## Simplified: Clubmates only + auto bench (13 Dec 19:49, version 1797187758-7688)
- Fredrik found team styles and the bench confusing. REMOVED styles (STYLES/styleOf/growth/Mentor and their CONFIG). Kept only the team bonus: clubmates(pids) → groups; CONFIG.clubmates [3,4,6] = +1/+2/+3 rating each (applied in Sim.lineup). UI: mateBar ("Team bonus" chips for clubs with 2+) above the draft list and on the ready screen; mateGain on draft rows and winter offers ("3 from Manchester United: +1 each"). Winter.offers prefers a close target from a club you already have 2+ of.
- Bench: CB + MD + ATTK spun at season start (DF pool = CB only). No manual swaps (BENCH_SWAP/UNDO, swaps, benchSwaps, mods.bench all removed). Sim.reserveFor first asks Bench.coverFor(owner, slot type): a free fitting bench player covers an injured starter at his own rating + bench.plus (fromBench in lineup); otherwise the old reserve. Things that gave swaps now give bench.plus += CONFIG.benchPlus (2): Scout's Spyglass (+ one respin), fan fund "Bench training", super-agent favour, duel "Sharp bench", cup "Sharp bench". Icon trade still empties the bench.
- Deals (curses) mockup: mockups/deal-pc.png (Oil Money card, curse row). Not built.

## Fix: reel lands only on clubs with a fitting free player (13 Dec 20:09, version 1797188988-0596)
- Bug (Fredrik): landed on Chelsea, no free left-back left, needed a LB, could not spin again. Draft.spinClubs(s, m, group, exclude): clubs with a free player (in the filter group) who fits an open spot; if the filter has nobody who fits, the filter is dropped; last fallback any club with players. Used by SPIN_REEL, REROLL_CLUB and the REEL_LANDED filter respin. Cult Heroes only when they have a fitting player. tests/no-fit-landing.js: 5,400 landings, 0 no-fit landings.

## Reels resume + prize reveal (13 Dec 20:15, version 1797189348-8d67)
- Bug (Fredrik): duel prize reel did not spin. Cause: in solo games a dispatch right after CONTINUE re-rendered the screen and runReel jumped the new strip to the end (and the land callback on the old strip never ran). runReel now stores r.ms/r.wind and, on a re-render mid-spin, resumes with a negative transition-delay and schedules its own landing. Fixes every reel (draft, bench, ?, duel, cup, formations). tests/duelsolo.js samples the strip transform.
- prizeReveal(x) / showReveal(): fixed overlay card that flies out (translateZ, scale, one rotateY flip), glow pulse, confetti from the centre by tier (REVEAL_N common 14 → icon 80) and an Icon confetti rain. Queued (one at a time), click or 2.2 s (Icon 2.8 s) closes. Fired from onLand of duel and cup prize reels. Off with reduced motion.

## Clubmates +N on the pitch (13 Dec 19:22, version 1797189723-ed66)
pitch() computes clubmates() over the XI (Sim.lineup during the season, else drafted slots) and adds a green `<i class="mbon">+N</i>` inside the kit rating tag (.pk-r) for every player whose club group gives a bonus (3+ = +1, 4+ = +2, 6+ = +3). CSS `.pk-r .mbon` at the end of style.css. Screenshot mockups/lagbonus-pluss.png.

## Cleanup + complexity check (13 Dec 21:25)
- CHE/MUN trimmed to 25 (see 4.5). All node tests pass with `"errors":[]`; click play pc 2 humans + 1 bot: errs [], no overflow.
- tests/style-balance.js, style-freq.js, styles-shot.js moved to tests/retired/ (they test the removed team styles and crash).
- No leftover code from removed systems (bench swaps, styles, cupBadChance) in app.js.
- Complexity audit with simplification proposals: Claude Doc "Pitch Panic! – systemsjekk" (nothing removed, awaiting Fredrik).

## Simplify 1–3 (Fredrik "alle 3", 13 Dec 21:35)
1. Duels off: `CONFIG.duels = false` gates `Duel.pairs` in CONTINUE. Duel code (Duel, DUEL_PRIZES, duel UI) is kept behind the switch until a playtest confirms; delete it then. The cup took over the best duel prizes: CUP_PRIZES `shelf` (Rare, random relic) and `legend` (Icon, Legend's visit via mods.prospect; falls back to Cup magic). cupTiers {common 50, uncommon 32, rare 15, icon 3}; All in {25, 37, 30, 8}.
2. Pause rhythm: one card per manager per pause (block 1 "?", 2 relic, 3 winter, 4 relic, 5 "?") plus the shared cup night after blocks 2–5. With duels gone there are no extra offer/reply/prize screens. Click play (2 humans + 1 bot): 113 steps vs 123 before.
3. One rarity ladder: Common/Uncommon/Rare/Icon everywhere. The "Gamble" tier is gone; sjanse cards sit in Uncommon (TIERS common 35, uncommon 35, rare 20, icon 10). Colours in CSS `--t-common/--t-uncommon/--t-rare/--t-icon`, used by TIER_LOOK and the draft reel `.rtier-*`.
Tests: all node tests errors []; duel-icon now shows duelCards 0 (expected). Backups of the pre-change app.js/style.css only in /tmp.

## Renamed to Volleyo (13 Dec 21:55, Fredrik picked logo F "med volley", small)
- Game name is now **Volleyo** (domain volleyo.org, Fredrik buys it). `<title>` in build.sh, aria-label, artifact title.
- `logo(big)` in app.js: "VOLLEY" in Jersey 10 (--pix, blue oklch(0.72 0.15 250)) + LOGO_BALL (16×16 pixel football as the O) + speed trail + LOGO_KICK (19×18 pixel player volleying, impact sparks). CSS `.logo/.lg-*` in style.css; title screen plays a one-shot kick + ball fly-in (respects reduced motion). Bungee font is still embedded but no longer used by the logo.
- Mockups: mockups/volleyo-logoer.png (6 options), volleyo-F-volley.png, volleyo-logo-zoom.png.

## Online rooms (13 Dec, evening)
- `Net` module in app.js (before Records). Host runs the whole game (Controller, bots, timers). Guests send `{t:'act'}` for their own moves only (Net OWNER map); host checks `allowed()` and dispatches; every host dispatch is broadcast with seq + rngState, guests replay it and ask `resync` (full snapshot) on mismatch. CREATE_GAME/REDRAFT go out as snapshots.
- Transport: PeerJS 1.5.4 from unpkg, public PeerJS server, peer id `volleyo-room-<CODE>` (5 chars). `?net=local` = BroadcastChannel transport for tests. Artifact CSP blocks PeerJS, so online only works on volleyo.pages.dev / volleyo.org.
- UI: title buttons Host online room / Join a room; `#join=CODE` link opens the join form; host lobby room panel (code, invite link, kick); guest waiting room; `.net-bar` (room, whose turn, Leave); `netLock()` disables what isn't yours; other players' ? cards show "X is choosing". Rejoin mid-game with the same name.
- Test: tests/net-play.js (puppeteer, two tabs over ?net=local, plays a full season, checks sync). Live tested on volleyo.pages.dev with two tabs.
- Host's tab must stay open; if the host leaves, the room ends.

## Legends/Heroes cleanup + hero boost (13 Dec, 23:25)
- Icons (Legends) gain Yaya Touré (90), lose Eden Hazard (now a Hero, CHE 14/15, 87). Kane/Salah not added (still active, Fredrik).
- HERO_DATA ordered by status; removed Al-Habsi and Samba; Bolasie kept; 18 heroes (2 GK, 3 CB).
- CONFIG.heroLine: each fit Hero in the XI lifts his line (ATTK atk +2 %, MD ctl +2 %, DF dfn +2 %, GK whole team +1 %). Pink "H" next to the rating on the pitch (.hbon).
- CONFIG.heroChance 0.10 (was 0.05).

## Champions League mode (13 Dec, late evening, own thread; Fredrik OK'd mockups/cl/*.png)
- Pick "Champions League" in the lobby league select. Data: `src/data-cl.js` (36 clubs, Transfermarkt 26/27, Dec 2026). The 5 English clubs (MCI ARS LIV MUN AVL) reuse their PL squads via `include` (same club ids). The other 31: top 3 GK + 22 outfield by market value; ratings = my estimate for known players (OVR list), else the PL value formula. Generator + raw data: project files `venne-liga/cl/` (make.py, raw-transfermarkt.txt).
- `MODES` in app.js holds the season shape per league (size, block sizes, winter/relic pauses, FA cup on/off). `Sim.chunkBounds(s)` and `totalWeeks(s)` read it. CL: blocks [4,4,2,2,2,2,1] = league phase 1–4, 5–8, Play-off, R16, QF, SF, Final (17 weeks). Relic picks after block 1 and the R16, winter window after the league phase, no FA cup.
- `CL` engine: `draw` = 4 pots of 9 by paper strength after the draft, 2 opponents per pot (1 H, 1 A), 8 matchdays found by an ejection-chain edge colouring (retries with a new draw if it gets stuck; ~5 ms). `afterBlock` runs when a block ends: settles the knockout round (aggregate, level = 50/50 penalties), logs it, and writes the next round into `season.schedule`. Seeds: 9–24 play-off (9v24…), top 8 meet the play-off winners (1 v winner of 16/17), fixed bracket after. Better seed hosts the 2nd leg. Knockout matches do not touch the table. `season.ko = {pots, rounds[{name,ties[{a,b,agg,pens,winner}],weeks}], out{mid→round}, seeds, winner}`.
- Knocked-out managers watch: no matches, still get ? cards. Final screen: CL winners + league phase winners, "Your teams" ranked by how far they got, bracket. Records: a title = winning the CL.
- UI: stage strip (`.flow`), table zones (green 1–8, cyan 9–24, red 25–36), "Your 8 opponents" by pot on the first ready screen, bracket (`clBracket`) on ready/playing screens and a Knockouts tab in the summary.
- Test: `node tests/cl.js $PWD/index.html 14` (36 teams, 4H/4A, 2 per pot, one game per day, 5 rounds 8/8/4/2/1, legs played, top 8 in R16).
- Pennants for the 31 new clubs (Fredrik OK, 14 Dec): in PENNANT_DATA, made with tools/badges/set-cl.html + shot-cl.js (project files), sheet mockups/cl/vimpler-cl.png. New patterns: stripe (PSG), hoops (Sporting).
- Team bonus by nationality in CL mode (Fredrik, 14 Dec): `src/data-nat.js` (PLAYER_DATA.nations, made by venne-liga/cl/nations.py from cl/nat-raw.txt, Transfermarkt first citizenship). `mateKey(p)` = p.nat in CL, p.club otherwise; steps `CONFIG.nationmates` [3,5,7] → +1/+2/+3. Chips show the nation code.
- CL Legends + CL Heroes (Fredrik, 14 Dec): `CL_ICON_DATA` (20, Messi/Ronaldo/Zidane…) and `CL_HERO_DATA` (15 one-season CL heroes) live in clubs ICN/HRO with `cl: true`; `modePids(s, cid)` picks the pool for the game's mode (hero draw, Icon card, Legend's visit).
- CL knockout nights (Fredrik OK'd mockups/cl/ko-sim2-*.png, 14 Dec): in knockout blocks each human's match gets a full-screen `koNight` (starry sky + star arc, own pixel art), stopped at half time ("Second half"), then full time with HT score, aggregate and who goes through. Pure UI over already simulated weeks: `local.koSeen` marks shown matches, `UI.koHold(s)` makes the scheduler wait, "Skip to the results" sets `local.koSkip` and finishes the block. Bots-only and club ties show as "Same night".

## Penalty shootouts (14 Dec, own thread; built on the CL branch, preview until Fredrik OKs the screen)
- Trigger: a PL cup tie level after 90 minutes, or a CL knockout tie level on aggregate (or a level final). With a human manager in the tie the shootout is played on its own screen; ties without a human are kicked out by the same engine at once (`Shootout.auto`) instead of the old coin flip. Logs read "4–3 on penalties (Krul saved 2)".
- State: `s.season.shoots` (queue, first = current). Actions `PEN_AIM {zone}`, `PEN_DIVE {zone}`, `PEN_DONE`. Seeded RNG only. Online owners: aim = taking side, dive = keeping side, PEN_DONE = host.
- Flow: cup → `Cup.playRound` returns `{wait:true}` while shootouts are open, `Cup.settle` runs after the last one (prizes, alive, logs). CL → `CL.afterBlock` settles ties, `CL.advance` (logs + next round schedule) runs after the last shootout. CONTINUE / CUP_SEEN are blocked while one is open. The CL shootout screen comes after the deciding match on the knockout night ("Penalties" button).
- Rules: 5 kicks each, early finish when it can't be caught, then sudden death. Order = XI outfielders by rating, keeper last (−15 as a taker). Who kicks first: seeded coin toss.
- Aims (CONFIG.pens): every taker Left / Centre / Right; rated ≥ `eliteRating` 84 (or any Icon / Cult Hero) also Top left / Top right / Chip. Keeper: Dive left / Stay / Dive right. Top corners miss more but are rarely saved; the chip scores against any dive and is almost always saved if the keeper stays. Taker rating cuts misses and saves; keeper rating scales saves (×0.75–1.25).
- Spot Stoppers (SPOT_STOPPERS): Krul, E. Martínez, Diogo Costa, Pickford, Livaković, Sommer, Donnarumma, Lunin, K. Schmeichel, Dudek, Casillas, Kepa. ×1.2 saves on a right guess, +12 % reach on top corners, takers +4 % miss. Blind conversion ~72 % vs a normal 80 keeper, ~63 % vs a Spot Stopper.
- Tests: `node tests/pens.js index.html 10` (odds, aims by rating, rules of every shootout, PL+CL games, two humans, online owners, determinism); `node tests/pens-click.js $PWD/index.html [m]` (Playwright clicks). Older headless drivers use tests/autopens.js to play any shootout through.

## Road to Glory (14 Dec, own thread, milestone 1: combat foundation only)
- New single-player roguelike deckbuilder mode, designed by Fredrik + ChatGPT (kickoff package: START-HERE.md, RTG-GDD.md). Not wired into the game yet: Classic (`src/app.js`, `build.sh`, `public/index.html`) is untouched.
- Engine: `src/rtg/engine.js`, a pure `RTG` namespace (no DOM, no Classic globals). One state `{rng, run, zones{draw,hand,discard,removed}, match, events}`. `RTG.dispatch(s, 'PLAY'|'END_TURN'|'MERCY'|'NEXT_MATCH', payload)` returns false and changes nothing for rejected input. `RTG.forecast(s)` = what End Turn will do (shown before input). Same LCG + Fisher–Yates as v0.2, so seeds replay identically.
- Reference: `tools/rtg-reference/` (v0.2 prototype + its test, unchanged). Only deliberate rule change: sacked by a conceded goal while ahead does not credit a win (GDD's recommended correction).
- Tests: `node tests/rtg-engine.js` (reference cases + GDD edge cases, invariants after every action), `node tests/rtg-parity.js` (same seeded inputs on v0.2 and the engine, every field compared after every action). Analysis: `node tools/rtg-sim/mercy.js`.
- Mockup (awaiting Fredrik's OK): `tools/rtg-mockup/match.html?s=first|mercy`, PNGs in project files `rtg/mockup/`.
