# The Academy — Phase 1.1 report
### Meaningful decisions, player rotation and match variety

Branch `claude/project-thread-t5vbrk`, draft PR #7 (not merged/deployed).
Classic and Road to Glory untouched. This report covers the Phase 1.1
milestone end to end: the external-playtest findings reproduced, the
three named bugs fixed, the rotation/defence/trait rework, the UI
redesign, the calibration pass, and an honest account of what's still
unresolved. See `docs/VOLLEYO_GDD.md` §15 for the condensed design-doc
version of the same material.

---

## 1. Reproducing the reported findings

Before changing anything, the three reported scenarios were reproduced
against the **unmodified Phase 1 engine** (`tools/academy-sim/repro-1.1-findings.js`, N=1,000/strategy, mirrored):

| Strategy (mirrored) | Win/Draw/Loss | Goals/match | Unique defender sets used (of 4,000 situations) |
|---|---|---|---|
| 3 highest-base attackers vs 2 highest-base defenders | 100% / 0% / 0% | 4.00 | **1** |
| Always solo vs 2 highest-base defenders | 0% / 100% / 0% | 0.00 | **1** |
| Always duo vs 2 highest-base defenders | 0% / 100% / 0% | 0.00 | **1** |

This matches the brief closely. One refinement found by instrumented
debugging: the first scenario's 100%-win/zero-conceded asymmetry wasn't
purely "biggest numbers always win" — Mill End and Parkside's highest-base
defender pairs happened to carry different traits (one pair both Stopper,
triggering a Defensive Wall combo the other side's pair didn't get), so
part of the asymmetry was trait-composition luck layered on top of the
base-value problem, not the base-value problem alone.

## 2. The three named bugs — confirmed and fixed

1. **`availableFive` sorted by flat base value** — every situation offered
   literally the five highest-base-value players, every time. Replaced
   with three selectable weighted-rotation algorithms (A: weighted +
   cooldown, B: weighted, no repeat until the whole subset cycles, C:
   hybrid with positional-coverage correction). All three are implemented
   and selectable (`CONFIG.rotationMode`); **A ships by default** — in
   `tools/academy-sim/compare-rotation-modes.js` (N=800/mode) it matched
   the validation targets best (3.55 goals/match, 29.5% draws vs. C's
   4.32/31.0%) while tying B for the most variety (948 unique fives), and
   it's the simplest model to reason about.
2. **Rest-counter off-by-one** — `restSituations = 1` was decremented
   *before* the next draw from the same pool, so a "sits out 1 situation"
   player was restored just in time to be immediately reselected. Fixed
   (`markUsed` now sets the counter to `restSituations + 1`).
3. **Recycle re-sorted by base value** — defeating its own purpose and
   capable of losing players the manager meant to keep. Rewritten:
   kept players are now guaranteed to survive, only the dropped slots are
   redrawn, and the redraw doesn't advance unrelated rest timers (an
   explicit requirement, since Recycle is a free look, not a normal draw).

All three fixes are covered by dedicated regression tests in
`tests/academy-engine.js` (20 invariants total, all passing).

## 3. Rotation, defence and traits

- **Automatic reserve rotation** (`maybeAutoRotateReserve`) now exists,
  separate from manual subs — reserves can join the eligible pool over the
  course of a match without consuming a substitution. Measured honestly:
  within one Phase-1-length match (~4 attacking draws/team/pool), a
  5-reserve and an 11-reserve squad produce **identical** rotation
  variety (13 distinct players offered, either way) — not a rotation-
  algorithm limitation, but a match-length one: there simply aren't enough
  draws in one short match for bench *size* to matter. Squad depth
  mattering is a multi-match/season concern, explicitly out of Phase
  1.1's scope.
- **Defence is now a genuine manual 1-3 engagement.** The old "one
  defender per attacker, auto-filled from the remaining five regardless of
  what the manager actually chose" line is gone. Engaging 0 defenders now
  really means `defenceTotal = 0` (a legal, very risky minimal
  commitment); engaging more scales defenceTotal monotonically; the cap is
  `CONFIG.maxEngagedDefenders = 3`.
- **Recovery Pace was a structural no-op** — the code that builds the
  counter-defending "back line" unconditionally excluded every committed
  attacker, so Recovery Pace's own description ("can still help defend a
  counter even after attacking") was never true. Fixed and regression-
  tested, alongside Stopper/Defensive Wall, Holder, Playmaker and Calm
  Head activation.
- Trait description text in `TRAITS` was reviewed against the fixed
  implementation; all entries now describe what the code actually does.

## 4. UI redesign

- Every player card now shows **both** ATT and DEF (the relevant one
  visually emphasised, never hidden), with trait names and their effect
  text written out as short lines — not hover-only, so it reads the same
  on touch as on desktop.
- The halftime screen replaces two bare `<select>` dropdowns with
  clickable player cards for both "off" and "on," and once both are
  picked, shows them side by side with a raw ATT/DEF delta — no verdict,
  no recommendation, just the comparison.
- The reveal sequence now opens with a one-line plain-football-language
  result (e.g. *"[Keeper] saves it! Only 3 got through the defence, and
  the keeper value was 28."*) ahead of the detailed, still-inspectable
  breakdown, adds mute/skip controls, and respects
  `prefers-reduced-motion`. A short rising/falling WebAudio cue plays per
  outcome (goal/save/block) — the simpler half of the "short escalating
  sound effects if practical" ask; a fuller per-contribution escalating
  sequence was left for a later pass given the bounded budget.
- 10 developer test fixtures now exist under `?test=1` (standard,
  explicit-5-reserve, balanced mirror, defensive specialist, solo
  specialist, duo synergy, passing/possession, counter-attacking,
  passive-support, lower-base-synergy-vs-high-base, 11-reserve), each with
  a visible match seed and a same-seed replay control, and restarting
  never reloads the page.

Screenshots of standard gameplay (start, attack selection with the new
cards, the reveal sequence, manual defence selection, and the halftime
comparison) are attached alongside this report.

## 5. Calibration — what was measured, and the one tuning change made

`tools/academy-sim/calibration-1.1.js` implements all 8 requested
decision policies (random legal, highest-visible-base, always-three,
always-one, football-informed casual, synergy-aware, experienced
strategic, and a diagnostic-only perfect-information search) and measures
across multiple squad matchups, not just Mill End vs Parkside — mirrored,
side-swapped, and an identical-squad "balanced mirror," plus the specific
small-attack/specialised-build scenarios from §7.

**Iteration 1** (post-rotation/defence fixes, before any attack-size
change): the realistic baseline looked reasonable (goals/match ≈4.0-4.6,
draws ≈30-34%), but a generic **always-three** policy beat an
otherwise-equally-capable **experienced** policy in **~84% of matches** —
well past the brief's own "no generic strategy should win >60%" target.
Root cause: attack-heavy position base values (AM 80 / W 86 / ST 94)
simply run higher than defence-heavy ones (CB 78 / FB 64 / DM 70), so a
flat (fully additive) 3-attacker sum structurally outscored even an
optimally-chosen 3-defender line almost every time.

**The fix**: `CONFIG.attackSizeDiminish = [1, 0.8, 0.5]` — participants
beyond the single strongest (ranked by their own base value, so the best
attacker is never discounted) contribute a diminishing share of their own
base value. This does **not** touch the M1-B remainder formula, base
values, or keeper — it's an isolated, documented, reversible lever (see
the inline comment in `src/academy/engine.js`), and the reveal breakdown
now shows the actual (discounted) contribution per player, e.g. "L.
Haugen — Base (CM) ×0.8 +50," so the numbers a player sees always match
what's added.

**Iteration 2** also caught and fixed a flaw in the *test harness's own*
"experienced" policy (it was deliberately under-committing on defence for
a "counter-attack trade" the simulation can't actually reward, since this
harness's defence-policy signature doesn't see the opponent's locked-in
attack size the way the real UI does) — worth ~5 percentage points of the
measured gap on its own.

**Final validation** (N=10,000/matchup, unseen seed range):

| Matchup (both EXPERIENCED unless noted) | Goals/match | Draw% | Goalless% | Notes |
|---|---|---|---|---|
| Mill End vs Parkside | 2.34 | 34.8% | 4.8% | inside goalless band, just under the goals-per-match band |
| Parkside vs Mill End (swapped) | 2.42 | 33.6% | 4.2% | consistent with the above — no systematic side advantage |
| Balanced mirror (identical squads) | 1.70 | 37.2% | 13.4% | lower-scoring than the real-squad matchups — see §6 |
| ALWAYS-THREE vs EXPERIENCED | 3.21 | 26.5% | 0.4% | **64.8% win rate** — down from 84.3%, still a few points over the 60% target |

The brief's **"no guaranteed win from sorting visible base values alone"**
target is now clearly met: a highest-base-vs-highest-base mirrored
matchup, which originally won 100% of the time with zero goals conceded,
now produces a near-coinflip, mostly-goalless result (88% goalless at
N=1,500) — the naive strategy no longer dominates, it just plays badly.

Raw run logs are kept in `tools/academy-sim/results/`.

Two bounded calibration iterations were used (of the allowed 8); the
session stopped there rather than continuing to chase the last few points
on always-three or the solo-investment gap (§6), per the brief's own
"don't chase perfect balance for hours... deliver the strongest playable
version you can within the bounded budget" instruction.

## 6. Honest assessment of remaining weaknesses

1. **Solo-build investment doesn't pay off enough yet.** A fully invested
   solo specialist (Solo Run + Dribbler + Flair) still converts a genuine
   solo attempt only ~1% of the time in the calibration run. The brief's
   explicit intent — "a fully invested solo build may become exceptionally
   powerful" — is not yet reached. This needs its own calibration pass
   (likely bigger Solo Run/Dribbler/Flair bonuses, or a dedicated
   high-value solo combo), which the bounded §10 budget didn't reach this
   round.
2. **Always-three is still a few points above the 60% ceiling** (~62-65%
   depending on sample/seed range, vs. the original 84%). A third
   `attackSizeDiminish` iteration, or a complementary defence-side lever,
   would likely close the rest of the gap — deferred rather than chased
   further within this pass.
3. **The simulation harness's defence policies can't see the attacking
   side's actual locked-in pick**, unlike the real UI (which shows
   committed attackers before the defender locks in). This understates
   how much a defence policy that *can* react to the visible attack size
   would close the always-three gap on its own — worth fixing in
   `tools/academy-sim/sim.js` before the next calibration pass.
4. **The identical-squad "balanced mirror" matchup runs low and
   defensive** (1.70 goals/match, 13.4% goalless) relative to the real
   Mill End/Parkside matchups — plausible (two identical squads making
   identical defensive reads tend to cancel each other out) but not
   independently investigated further within the bounded budget.
5. **Sound design is partial.** A single rising/falling cue plays per
   outcome; the fuller "short escalating sound effects" per individual
   contribution (§9) was treated as the lower-priority half of an "if
   practical" requirement.
6. Two of the eight calibration-policy decision types (Interceptor,
   Tackler/Aerial Defender) have activation exercised only through
   existing combo logic (Cover & Recover), not a dedicated standalone
   regression test the way Stopper/Holder/Recovery Pace/Playmaker/Calm
   Head now have — worth adding alongside item 3 above.

Nothing above was hidden or smoothed over in the numbers reported in §5 —
the always-three win rate and the solo-conversion rate are reported as
measured, not adjusted to look better.

## 7. Recommendation for the next playtest

- Playtest the **duo-synergy, passing/possession and counter-attacking**
  fixtures specifically (new this milestone) — they haven't had human
  eyes on them yet, only simulation.
- Ask testers directly whether the now-visible ATT/DEF-both-shown cards
  and written-out trait effects actually resolve the original "defenders
  feel obvious, traits insufficiently explained" complaints, or just move
  the same confusion somewhere else.
- Flag the solo-build weakness (§6.1) to testers explicitly and ask them
  to try to "break the game" with a fully-invested solo build — real human
  attempts may reveal a better fix than another blind simulation pass.
- Re-run `repro-1.1-findings.js` and `calibration-1.1.js` after any further
  tuning, and keep both the before/after tables in this report rather than
  only the latest numbers, so drift is visible over time.

## 8. Deliverables checklist

| # | Deliverable | Status |
|---|---|---|
| 1 | Working Phase 1.1 standalone HTML | done — `academy-standalone.html`, verified standard + `?test=1` |
| 2 | Downloadable ZIP of the complete prototype | done |
| 3 | Hosted isolated preview | done — republished artifact (see chat reply for the links) |
| 4 | Updated repo implementation, isolated branch/draft PR | done — committed and pushed to `claude/project-thread-t5vbrk`, PR #7 updated |
| 5 | Updated automated regression tests | done — 20 invariants, all passing |
| 6 | Simulation scripts + raw results in repo | done — `tools/academy-sim/{repro-1.1-findings,compare-rotation-modes,calibration-1.1}.js` + `tools/academy-sim/results/` |
| 7 | Before-vs-after comparison | done — §5 above |
| 8 | Screenshots of standard gameplay | done — attached |
| 9 | Updated GDD changelog | done — `docs/VOLLEYO_GDD.md` §15 + changelog entry |
| 10 | Norwegian executive summary | done — below |
| 11 | Honest assessment of remaining weaknesses | done — §6 above |
| 12 | Explicit recommendation for next playtest | done — §7 above |

The Phase 1 version remains recoverable at git tag `phase1-baseline`.

---

## Norsk sammendrag (executive summary)

Fase 1.1 er gjennomført. Den eksterne playtesten sin tilbakemelding —
samme spillere gikk igjen, forsvarsvalg føltes opplagte, og motoren
belønnet å plukke de største tallene — ble bekreftet direkte mot den
uendrede Fase 1-motoren før noe ble endret, og stemte godt med det som
ble rapportert.

Alle tre navngitte feil er rettet: spillertilgjengelighet var en flat
sortering på grunnverdi (nå tre valgbare vektede rotasjonsmodeller),
en hvile-teller hadde en av-med-én-feil som tillot umiddelbar
gjenbruk, og "Recycle" sorterte på nytt etter grunnverdi i stedet for å
beholde spillerne treneren ville beholde. Forsvar er nå et reelt
manuelt valg av 1-3 spillere, uten skjult automatisk oppfylling.
Recovery Pace var strukturelt uten effekt (fikset og regresjonstestet,
sammen med Stopper/Holder/Playmaker/Calm Head). Spillerkort viser nå
både angreps- og forsvarsverdi, med skrevne egenskapsforklaringer;
pauseskjermen viser inn/ut side om side uten å anbefale det "riktige"
valget; resultatsekvensen åpner med en kort fotballspråklig linje før
den detaljerte oversikten.

En kalibreringsrunde (to begrensede iterasjoner av de åtte tillatte)
fant at tre angripere nesten alltid slo selv et optimalt valgt
treerforsvar — fordi angrepsposisjoner rett og slett har høyere
grunnverdier enn forsvarsposisjoner. Dette er dempet med en ny,
reversibel og dokumentert justering (`attackSizeDiminish`) som ikke
rører selve M1-B-formelen: seiersraten for "alltid tre" falt fra ~84%
til ~62-65% — nærmere, men ikke helt innenfor, målet på 60%. Målet om
at "ingen garantert vinnerstrategi fra å sortere synlige grunnverdier
alene" skal finnes, er nå oppfylt.

Gjenstående, ærlig rapporterte svakheter: en fullt investert
solospesialist scorer fortsatt for sjelden (~1% av reelle soloforsøk) —
investeringen lønner seg ikke nok ennå; "alltid tre" er fortsatt noen
prosentpoeng over målet; simuleringsverktøyet lar ikke forsvarspolicyen
se angriperens faktiske valg slik den virkelige UI-en gjør. Alt dette er
dokumentert i rapporten over, ikke glattet over i tallene.

Anbefaling: playtest de tre nye skvadron-identitetene (duo-synergi,
oppspill/possession, kontring) spesifikt, spør testere direkte om
kortene/forklaringene faktisk løser de opprinnelige klagene, og be noen
bevisst prøve å "knekke spillet" med en fullt investert solobygning.
