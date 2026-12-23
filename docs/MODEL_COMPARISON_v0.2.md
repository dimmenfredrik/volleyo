# Volleyo: match-model refinement, v0.2

Claude · 15 Dec 2026 · Follows MODEL_COMPARISON_v0.1.md and Fredrik's Phase 2 brief. Exploratory research only: no game code was changed, and nothing was merged or deployed. **No final model is selected**, and no relic, name or value here is a design decision.

> **Note added with GDD v0.3 (15 Dec 2026):** this report predates two v0.3 decisions. Combinations are now hidden until they activate, even ones discovered earlier (the profiles below assumed the UI names them), and the game moves away from a single OVR (the calibration below is rating-based). Treat the numbers as the background for choosing M1-B, not as values for the new player model.

Labels: **[M]** measured in simulation · **[T]** follows from the rules without simulation · **[A]** assumption I had to invent · **[R]** my recommendation.
Simulated players are decision policies, not measured human behaviour.

Scripts and raw results: in the project files at `venne-liga/gdd/sim/v2/`, not in this repository (separate from production code). `out/` holds every JSON/log referred to below.

---

## 0. Executive summary

1. **M1 (summed totals) stays the strongest baseline.** After calibration and validation on unseen squads and fresh seeds (49,000 matches) [M], M1 with two structural fixes (a keeper slope and a trait scale, see §2) meets every representative target except one, which sits at the edge (synergy squad 1.61 ppg against the 1.60 ceiling). **M4** (M1 plus trait counters) is close behind, but makes synergy squads slightly too strong and has slightly too few 0-0s. **M2** calibrates fine but has no advantage over M1. **The hybrid fails:** it collapses synergy (1.05 ppg) and is dropped. **M3** stays archived.
2. **The single biggest finding: outcomes are a steep step function of the attack total.** One chance gives at most one goal and there are no dice, so +10 on every attack (about 7 % of a median attack) is worth **+0.39 points per game**, and a ×1.5 on just one attack per match is worth **+0.73 ppg** [M]. This drives almost everything else: relic balance, the keeper's weight, and the skill gap.
3. **Multipliers:** situational activation (losing late, two or more combos, once per match with a condition) puts single relics in a healthy +0.10 to +0.35 ppg band, and a five-relic "situational" loadout gives exceptional attacks on **4 %** of attacks, inside the 1–5 % target [M]. Unconditional, frequent and "trade-off" multipliers stay dominant even after three iterations. **Weak squads are never unbeatable** with the tuned pool (loss rate ≥ 15 %) [M].
4. **Counter-attacks:** the revised position-based rule fixes "three forwards leave zero defenders": counter-goal chance after three forwards drops from **100 % to about 5 %** [M]. But it exposes a structural problem [M/T]: **attacking with one player almost never scores** (0 % in the scenario test), so "conservative" isn't a real option and "commit three attackers" is close to dominant. That needs a design answer, not tuning (§4).
5. **Defensive specialists:** with revised counters, the 55–62 % draw rate from v0.1 drops to 26–38 % [M], under the 40 % target. The remaining problem is 0-0s (24 % in extreme-defensive mirrors). A **targeted reward for defensive combinations** (a stopped attack plus a defensive combo raises counter chance by 40 % and adds 25 to the counter) halves those 0-0s with the smallest side effects [M].
6. **Skill gap:** calculation is by far the strongest skill lever. Perfect calculation alone takes a Football Fan from 1.34 to 2.36 ppg [M]. Casual vs Football Fan is a fair contest (1.0 ppg against 1.4), but anyone who can do the hidden sums dominates. Hidden totals reward mental arithmetic more than football knowledge, which deserves a design discussion (§6).
7. **Season:** player-owned relics make humans clearly stronger over a season (attack +36 %, ppg 1.98 → 2.19 against static AI) [M]. Numerical AI growth (B) cancels that feeling (ppg falls to 1.77 by phase 3). The hybrid AI growth (D) keeps it roughly flat. Fixture order has no measurable effect on season-points spread [M]. **Training as modelled is too weak to matter** [M].
8. **[R] Candidate for the first playable prototype:** M1 with the keeper slope, trait scale, revised counters and the defensive-combo counter reward, using only situational multipliers. One open design question needs an answer first: what makes a small attack (1–2 players) worth choosing? (§4)

---

## 1. Changes since v0.1

- **Engine rewritten as an isolated research module** (`sim2.js`). Real positions (CB, FB, DM, CM, AM, W, ST), a starting XI of 11 plus 5 on the bench, three substitutions at half time, and six attack traits and six defence traits, each tagged for trait counters [A].
- **New models:** M4 (aggregate with trait counters) and the hybrid H (duels with base values decide whether the ball gets through, then the full sum decides against the keeper).
- **Revised counter-attacks** based on who was committed (§4).
- **Generic test relics** in five families (conditional, once per match, specific players, diminishing, trade-off), plus additive, retrigger and utility relics, and Fredrik's four examples (§5).
- **Six decision profiles** (Naive, Beginner, Casual, Football Fan, Experienced, Expert) with separate knobs for game knowledge, football knowledge, calculation, rating bias, mistake rate, recycle skill, planning and risk weight (§6).
- **Squad generator** with variations of seven archetypes and unseen squads for validation.
- **Season simulator** with 16 teams, 15 rounds and three phases, AI progression A–D, fatigue, training and starting relics (§7).
- **Exceptional attack defined before calibration** as an attack total of at least **296**, twice the median of a fixed reference (uncalibrated M1, Balanced vs Balanced, Football Fan, no relics: median 148, p99 246) [M].
- **Hidden totals respected** (Fredrik's decision, GDD 0.2): no policy below Expert does exact sums. Because the UI names recognised combinations, "game knowledge" now means understanding a combo's worth, plus how many selections a player tries [A].

## 2. Updated formulas (as simulated; every number is [A] unless marked as calibrated)

**Player values.** Attack = rating − 40 − position offset (CB 14, FB 8, DM 8, CM 4, AM/W/ST 0). Defence = rating − 40 − offset (CB 0, FB 2, DM 2, CM 6, AM 12, W 14, ST 16).

**Traits** (scaled by *traitScale*, calibrated to 0.7). Attack: Rapid +8 (+16 on a counter), Playmaker +8, Dribbler +10 (−6 if last), Finisher +14 if last, Aerial Threat +10 if last, Ball Winner +6 if first, Engine +6. Defence: Stopper 12, Tackler 8, Interceptor 8, Ball Winner 8, Holder 8, Aerial Defender 6, Recovery Pace 6, Engine 6.

**Combos** (chips scaled by *chipScale*, calibrated to 0.4; each training level adds 25 %): Through Ball (Playmaker → Rapid/Finisher) 25, Press & Go (Ball Winner → Playmaker) 20, Cross (W/FB → Aerial Threat) 22, Take-On (Dribbler → Finisher) 18, Overlap (FB + W) 18. Multipliers: Total Football ×1.3 (DEF → MID → ATT, all with traits), Club Trio ×1.25. Defensive combos: Wall (2 Stoppers) +20, Press Trap (Ball Winner + Interceptor) +15, Back Three ×1.2.

**Relics** run left to right on the running total: an additive relic adds to it, and a multiplying relic multiplies everything before it.

**Resolution.** One defender per attacker; the defence is scaled by *dScale*.
- M1: remainder = ΣA − ΣD. Goal if the remainder > K.
- M4: as M1, but each chosen defender with the matching counter trait cuts the tagged bonus by *m4r* (0.5), capped at 60 %. Recovery Pace counters Rapid, Aerial Defender counters Aerial, Interceptor counters Playmaker, Tackler counters Dribbler. A full combo is never cancelled.
- M2: duels in pass order with carry. M3: every duel must be won. H: an M2 gate on base values, then the M1 remainder.
- **Keeper (fix 1):** K = 45 × *kScale* + *kSlope* × (GK − 85). This separates how much the keeper does in general from how much a better keeper adds. In v0.1's form, (GK − 40) × kScale, the two were locked together, and calibration could not get the keeper's weight into range without breaking goals (pass 3, §10).

**Calibrated finalists [M].** M1: dScale 0.95, kScale 0.65, kSlope 0.5, traitScale 0.7, chipScale 0.4, cPerExp 0.12, breakChips 28. M4: dScale 0.92, kScale 0.70, kSlope 0.5, traitScale 0.7, chipScale 0.4, cPerExp 0.22, breakChips 20, m4r 0.5.

## 3. M1 vs M2 vs M4 (and the hybrid)

**Calibration targets** (Football Fan vs Football Fan, no relics, unseen squads, 2,000 representative matches plus 1,000–2,000 per side test) [M]:

| | M1 | M4 | M2 | Hybrid | M3 (archived) |
|---|---|---|---|---|---|
| Goals per match (2.5–3.5) | 2.47 | 2.69 | 2.68 | 2.77 | 2.62 |
| Draws (20–30 %) | 27 % | 24 % | 27 % | 23 % | 26 % |
| 0-0 (4–10 %) | 7.6 % | 5.1 % | 5.7 % | 3.7 % | 6.7 % |
| 6+ goals (< 12 %) | 2.5 % | 2.9 % | 3.0 % | 2.6 % | 2.8 % |
| Defensive-squad draws (< 40 %) | 28 % | 24 % | 26 % | 24 % | 27 % |
| Synergy 82 vs High-rated 86, ppg (1.25–1.60) | 1.64 | 1.65 | 1.49 | **1.05** | 1.46 |
| High-rated 86 vs Balanced 84, ppg | 1.23 | 1.27 | 1.31 | 1.63 | 1.35 |
| Keeper 75 → 95, ppg gain (0.15–0.45) | 0.32 | 0.33 | 0.39 | 0.42 | 0.47 |

**Final validation [M]:** 10,000 representative matches plus 5,000 per side test, unseen squads, fresh seeds; 95 % confidence intervals. With the defensive-combo reward (the candidate, see §5), dScale was refitted once by bisection:

| | M1 + DC | M4 + DC | M1 without DC |
|---|---|---|---|
| Goals | 2.89 ± 0.03 | 2.98 ± 0.03 | 2.47 ± 0.03 |
| Draws | 23.6 ± 0.8 % | 20.9 ± 0.8 % | 26.5 ± 0.9 % |
| 0-0 | 4.8 ± 0.4 % | **3.7 ± 0.4 %** | 7.6 ± 0.5 % |
| 6+ goals | 5.1 % | 5.0 % | 2.2 % |
| Defensive draws | 24 % | 23 % | 27 % |
| Synergy vs High-rated, ppg | **1.61 ± 0.04** | **1.70 ± 0.04** | 1.60 ± 0.04 |
| Keeper 75 → 95 | +0.39 | +0.37 | +0.39 |
| Keeper saves, share of attacks | 42 % | 45 % | 42 % |
| Archetypes with > 60 % wins vs Balanced | none | none | none |

Reading [R]: M1 + DC is the most robust candidate. M4's trait counters work as designed: the right defender trims a bonus without cancelling the combo, defensive selection gains a real "who marks whom" choice, and nothing breaks. But in the current numbers they slightly favour combo-heavy squads, because AI and human defenders often lack the matching counter trait. M4 is worth keeping as the "if defending feels flat" upgrade path. The hybrid is out: by judging duels on base values, it punishes exactly the synergy the GDD wants to reward [M].

Caveat [M]: the confidence intervals above cover match randomness only. Squad sampling matters more. The same archetype across different generated variants varies by ±0.3 ppg (for example, Synergy vs High-rated gave 1.55 on one set of 8 variants and 1.81 on another).

## 4. Counter-attacks: original vs revised

**Revised rule [A]:** risk = 0.06 + cPerExp × exposure, between 3 % and 65 %. Exposure: ST 0.10, W 0.20, AM 0.30, CM 0.45, FB 0.70, DM 0.80, CB 1.00, halved for a committed player with Recovery Pace, and −0.35 if an uncommitted Holder is on the pitch. **Counter defenders:** 2 slots, −1 if a CB is committed, −1 if both FBs are committed, +1 with an uncommitted Holder (max 2), chosen from the uncommitted back line (players with Recovery Pace can get back at 70 %). The counter attack counts at 0.9 (rushed).

**Scenarios** (M1 calibrated, 4,000 attacks each, averaged over 4 own and 12 opposing squads) [M]:

| Commitment | Goal chance | Original: counter risk / counter goal if counter | Revised: counter risk / defenders / counter goal | Net goals per attack, original → revised |
|---|---|---|---|---|
| Three forwards (W, ST, W) | 52 % | 19 % / 100 % | 6 % / 2 / 5 % | +0.32 → **+0.51** |
| Two forwards + AM | 37 % | 26 % / 100 % | 9 % / 2 / 4 % | +0.10 → +0.37 |
| Fullback joins (FB, W, ST) | 29 % | 29 % / 100 % | 12 % / 2 / 5 % | 0.00 → +0.28 |
| Both fullbacks (FB, FB, ST) | 3 % | 39 % / 100 % | 21 % / 1 / 89 % | −0.36 → −0.16 |
| Centre-back joins (CB, AM, ST) | 3 % | 39 % / 100 % | 22 % / 1 / 97 % | −0.35 → −0.18 |
| One striker only | **0 %** | 9 % / 21 % | 7 % / 2 / 2 % | ≈ 0 → ≈ 0 |
| Same, with a Holder (selected rows) | | three forwards: 12 % / 100 % | three forwards: 3 %; both FBs: 17 % / **2** / 3 % | both FBs: −0.23 → **+0.02** |

What this shows:
- **Fixed [M]:** three natural forwards no longer leave an empty defence. A Holder now matters a lot: it turns both-fullbacks-forward from a disaster into a neutral play.
- **New problem [M/T]:** counters are near binary. With 2 defenders back they almost never score, and with 1 they almost always do, because outcomes are deterministic and the counter's spread is small. In two more iterations (a per-player risk term up to +0.40, defenders weakened to 85 %), three forwards still came out ahead: net +0.50 against ≈ 0 for one striker [M].
- **The root cause is offensive, not defensive [M/T]:** a one- or two-player attack faces the full keeper on its own, so it almost never scores. The choice "attack small and safe" doesn't really exist, so no counter rule can make it attractive.
- **Defenders joining only pays when it enables a combo** (Overlap, Cross) [M]. In these squads that's rare, so committing defenders is almost always wrong.

**[R] Open design question for Fredrik/ChatGPT:** how should a small attack be worth choosing? Options to test, not decided: (a) the keeper's value scales with the number of attackers (a solo run faces part of the keeper); (b) solo traits (Dribbler/Rapid "solo run" bonus for one attacker); (c) fewer attackers keep more players for your next defence (availability). All three keep deterministic scoring and one goal per chance.

## 5. Multiplier balancing

**Why it is hard [M]:** a synthetic relic "×m on the first k attacks" against a Balanced baseline of 1.57 ppg (900 matches each, M1):

| | ×1.5 | ×2 | ×3 | ×5 |
|---|---|---|---|---|
| 1 of 4 attacks | 2.29 | 2.20 | 2.39 | 2.30 |
| 2 of 4 attacks | 2.69 | 2.78 | 2.78 | 2.78 |
| every attack | 2.99 | 3.00 | 3.00 | 3.00 |

Additive: +10 per attack → 1.96, +20 → 2.43, +40 → 2.86.

Above about ×1.5 the size of the multiplier no longer matters: any boost that clears defence plus keeper is a goal, and the rest is spectacle [M/T]. **So balance comes from activation frequency (as the brief suspected), and the frequency budget is small.** For a single relic to be worth +0.10 to +0.35 ppg, it should fire on roughly 5–15 % of attacks (about 0.2–0.6 times per match) [M]. Additive bonuses give power with no spectacle: +5 per attack gives +0.15 ppg and 0 % exceptional attacks [M].

**Approaches A–E** (three iterations, M1; M4 within ±0.1 ppg). Gain = ppg gain on Balanced; weak = an 80-rated multiplier squad against an 84-rated Balanced squad [M]:

| Family | Relic (generic, not final) | Fires per match | Gain | Exceptional | Weak squad loses | Verdict |
|---|---|---|---|---|---|---|
| Reference | ×2 unconditional | 4.0 | +1.43 | 9 % | 0 % | dominant |
| A Conditional | ×2 if ≥ 2 combos | 0.65 | +0.26 | 8 % | 14 % | ok |
| A Conditional | Last Dance ×3 (last regular attack, losing) | 0.25 | +0.18 | 3 % | 23 % | ok |
| A Conditional | ×3 once, 2nd half, only when losing | 0.19 | +0.13 | 2 % | 24 % | ok |
| A Conditional | One Touch ×1.5 (last attack, no recycle used, not winning) | 0.35 | +0.27 | 0 % | 23 % | ok after 3 iterations (×1.5 every match: +1.10) |
| B Once per match | ×3 once, player-timed | 0.92 | +0.63 | 10 % | 17 % | too strong |
| B Once per match | ×3 once, only with ≥ 2 combos | 0.11 | +0.10 | 1 % | 26 % | ok |
| C Specific players | ×2.5 / ×3 exact Playmaker → Rapid → Finisher | ≈ 0 | +0.04 | 0 % | 26 % | too rare |
| C Specific players | Golden Boot ×2/×3 (fresh finisher) | 0.04 | ≈ 0 | 0.5 % | 22 % | too rare |
| D Diminishing | ×2, 1.5, 1.25, 1.1 unconditional | 4.0 | +1.31 | 2 % | 4 % | dominant |
| D Diminishing | ×2, 1.5, 1.25 only with ≥ 2 combos | 0.63 | +0.24 | 6 % | 11 % | ok |
| E Trade-off | ×2 with 3 attackers, +15 % counter risk | 3.7 | +1.42 | 9 % | 1 % | dominant |
| E Trade-off | ×1.25 with a CB committed, +30 % counter risk | 2.0 | +0.45 | 0 % | 24 % | still too strong |
| Substitute | Fresh Legs ×2 (each sub's first activation) | 1.4 | +0.92 | 2 % | 12 % | too strong |
| Substitute | ×1.5, first substitute only, with a combo | 0.63 | +0.41 | 0 % | 22 % | slightly strong |
| Retrigger | First combo's chips count twice | — | +0.22 | 0 % | 23 % | ok |
| Additive | +5 per attack / +8 with a combo | 4 / 2.1 | +0.15 / +0.24 | 0 % | 25 % | ok |
| Utility | +1 Recycle | — | ≈ 0 | 0 % | 27 % | no effect (policies rarely run out of Recycles) |

**Trade-off multipliers (E) don't balance themselves here [M/T]:** the trade-off is a counter risk that only applies when the attack fails, and a ×2 attack rarely fails. In this model, trade-offs need costs that apply whether or not the attack succeeds.

**Interactions [M]** (several relics stay active together, left to right):
- Situational loadout (Last Dance, ×3 losing, ×3 with 2 combos, Golden Boot, +5): **+0.36 ppg, exceptional 4.1 %** ✓. A weak squad with the same five still loses 15 %.
- Combo loadout (×3 with 2 combos, diminishing with 2 combos, Last Dance, retrigger, ×2 with 2 combos): +0.58 ppg, exceptional 11 %. Combo-conditional relics overlap, because the same strong attacks trigger all of them.
- Additive loadout: +0.92 ppg with exceptional ≈ 0.5 %. All power, no spectacle.
- Relic order (+15 before or after a ×2): no measurable difference (2.74 vs 2.73) in this setup [M], because the ×2 rarely fires when the +15 matters.
- **A defensive relic** (×1.5 defence when a defensive combo fires) flips relic matches hard: the relic side drops to 0.78–1.23 ppg [M]. Defensive multipliers need the same activation discipline.

**[R] Suitable ranges (generic, for the future relic catalogue):** multiplicative relics ×1.5–×3 with conditions that fire on 5–15 % of attacks. Conditions should differ between relics (score state, combos, timing, substitutes), so they don't all trigger on the same attack. Additive relics +4–8 per qualifying attack. No unconditional multiplier. Trade-off relics need a cost that is paid every time. Spectacle (×5 and up) is affordable when the condition fires on ≤ 2 % of attacks, because the outcome saturates at one goal.

## 6. Defensive specialists

**Why the v0.1 55–62 % draw rate disappeared [M]:** the old counter rule (zero defenders, every counter a goal) was doing the scoring in defensive matches. With the revised counters, defensive squads draw 24–38 % (under 40 %). The real issue is now **0-0s**: Extreme-defensive (DX) mirror 24 %, normal Defensive mirror 26 % [M, M1, before rewards].

**Rewards tested one at a time** (M1, 1,000 matches per cell; draws / 0-0, plus the side effect on Balanced mirrors) [M]:

| Mechanism | DX vs DX | DF vs DF | DX vs Balanced | Balanced mirror goals / draws |
|---|---|---|---|---|
| None | 37 % / 24 % | 38 % / 26 % | 28 % / 13 % | 2.92 / 21 % |
| Carry 25 % of defensive surplus to the next attack (cap 40) | 30 % / 13 % | 26 % / 11 % | 21 % / 6 % | 3.34 / 19 % |
| Keeper save → +20 on the next attack | 31 % / 12 % | 26 % / 9 % | 19 % / 3 % | 3.70 / 19 % |
| **Defensive combo stops the attack → +40 % counter chance, +25 on the counter** | **29 % / 12 %** | **31 % / 15 %** | **23 % / 8 %** | **3.25 / 19 %** |
| Same + 15 % surplus carry | 27 % / 10 % | 28 % / 11 % | 20 % / 6 % | 3.48 / 18 % |

**[R]** The defensive-combo reward is the most targeted: it rewards defending well rather than just being a defender, keeps counters as the specialist's weapon, and has the smallest effect on normal matches. It was validated in §3 (0-0 back to 4.8 % in representative matches, defensive draws 24 %). The keeper-save reward inflates scoring everywhere and isn't recommended. Defensive squads stay competitive: 1.50–1.56 ppg against Balanced, no wins above 60 % [M].

## 7. Decision profiles: Casual vs Expert vs Naive

**Profiles [A]** (g = understanding combo worth, f = football sense: pass order and risk, c = calculation, m = mistake rate, explore = share of selections considered):

| | g | f | c | bias | m | explore |
|---|---|---|---|---|---|---|
| Beginner | 0.5 | 0.3 | 0.2 | 0.6 | 20 % | 15 % |
| Casual | 0.7 | 0.5 | 0.4 | 0.4 | 10 % | 30 % |
| Football Fan | 0.8 | 0.85 | 0.5 | 0.3 | 7 % | 50 % |
| Experienced | 0.9 | 0.9 | 0.75 | 0.1 | 4 % | 80 % |
| Expert (theoretical reference) | 1 | 1 | 1 | 0 | 0 % | 100 % |

**Identical squads on both sides (mirrors), M1, 600–1,000 matches each [M]** (ppg for the row profile):

| vs Football Fan | Naive | Beginner | Casual | Football Fan | Experienced | Expert |
|---|---|---|---|---|---|---|
| ppg | 0.61 | 0.79 | 1.01 | 1.34 | 2.09 | 2.63 |

Head to head: Beginner vs Casual 1.04 (even) · Casual vs Football Fan 1.03 · Casual vs Experienced 0.54 · Football Fan vs Experienced 0.67 · Experienced vs Expert 0.63. M4 is within ±0.1 [M].

**Which skill matters (Football Fan with one knob changed) [M]:**

| Knob | Low | High |
|---|---|---|
| Calculation c (0.2 / 1.0) | 0.92 | **2.36** |
| Football sense f (0.3 / 1.0) | 1.22 | 1.43 |
| Combo understanding g (0.3 / 1.0) | 1.21 | 1.29 |
| Rating bias (0.8 / 0) | 1.28 | 1.34 |
| Planning (0 / 1), recycle skill 0.2 | ≈ 1.31 | ≈ 1.31 |

**Mistake rate** (Casual / Football Fan vs Football Fan): 0 % 1.17 / 1.39 · 5 % 1.09 / 1.40 · 10 % 1.01 / 1.35 · 20 % 1.02 / 1.17 · 30 % 0.85 / 1.06. That's gradual, with no cliff [M].

**Synergy needs skill [M]:** Synergy 82 vs High-rated 86, both sides piloted by the same profile: Naive 1.21, Beginner 1.53, Casual 1.77, Football Fan 1.81, Experienced 2.24, Expert 2.41 ppg. Synergy helps everyone above Naive, and helps the skilled most.

What it means:
- **[M]** A casual fan is competitive with an engaged fan, and a beginner with a casual player. The steep part of the curve is calculation.
- **[T]** With hidden totals, exact calculation means *memorising hidden values*. The deterministic threshold turns small estimation errors into large result swings (§0 point 2). So the game currently rewards arithmetic more than football knowledge, which works against "fotballkunnskap skal hjelpe".
- **[R] Options for discussion** (none breaks a confirmed rule): fewer, bigger and more legible effects (lower calculation load); show the *direction* of risk and power qualitatively (for example "strong/very strong" tiers for combos, which shows the level as the rule allows); or use the post-confirm review screen as a teaching tool, so that casual players' estimation error shrinks with play.
- Relic awareness had no clear effect (non-monotonic within noise) because the tested relics mostly fire automatically [M].

## 8. Early, middle and late season

Fifteen-match seasons, three human managers (Balanced 84, Synergy 82, High-rated 86) and 13 AI clubs (rated 78–86), all Football Fan; 120 seasons per row; M1 [M]. Human progression [A]: a relic from the tuned pool after matches 5 and 10, +1 training level on the two most-used combos per phase, and optionally one starting relic. Systems were added one at a time:

| Step | Human ppg P1 / P2 / P3 | Human attack total P1 → P3 | Season points (Bal / Syn / HR) | A human wins the league |
|---|---|---|---|---|
| S0 baseline, static AI | 1.78 / 1.84 / 1.87 | 138 → 137 | 24.9 / 30.7 / 26.6 | 26 % |
| + in-match fatigue | 1.81 / 1.84 / 1.89 | 137 → 138 | 25.2 / 31.1 / 26.9 | 26 % |
| + training (combo levels) | 1.81 / 1.86 / 1.86 | 137 → 138 | 24.5 / 31.9 / 26.6 | 33 % |
| + a relic per phase | 1.81 / 1.96 / 2.13 | 137 → 165 | 26.9 / 33.3 / 28.4 | 43 % |
| + starting relic (static AI, "A") | 1.98 / 2.10 / 2.19 | 153 → 186 | 29.6 / 34.8 / 29.6 | 60 % |
| AI B: +1.5 / +3 rating | 1.98 / 1.88 / **1.77** | 153 → 193 (AI 126 → 135) | 26.2 / 32.2 / 26.2 | 36 % |
| AI C: AI combo levels + relics | 1.98 / 1.87 / 1.85 | 153 → 188 (AI 126 → 157) | 26.1 / 32.5 / 27.0 | 41 % |
| AI D: hybrid | 1.98 / 2.00 / 1.86 | 153 → 190 (AI 126 → 146) | 27.3 / 33.2 / 27.1 | 52 % |

Further findings [M]:
- **Fatigue (basic) and training (+25 % combo chips per level) change almost nothing.** Training needs bigger steps or other effects to be felt.
- **Feeling stronger:** human attack totals grow about +24 % under every AI option, but the *results* only rise against static AI. B makes late phases feel harder, which suppresses the progression feeling; D keeps it roughly flat.
- **Against the four strongest AI clubs, by phase:** static 1.44 → 1.66 ppg, B 1.44 → 1.17, D 1.44 → 1.27. Under any AI progression it is better to meet strong clubs early, and under static AI late. Over a 4-match subset that is worth about ±1 point.
- **Fixture order:** same squads, fixed vs random round order, give the same spread of human points (SD 4.7 vs 4.8; M4 4.5 vs 4.6). No measurable scheduling unfairness at this sample size.
- **Comebacks** (behind at half time, not beaten) rise from 26 % to 37–47 % with relics, because Last Dance-style relics work as designed. That's an effect of situational relics, not an artificial catch-up bonus.
- An untuned relic pool (v0.1-style ×2 and "every match" relics) let humans win the league 97 % of the time, with attack totals doubling (kept as `season-M1B-untunedpool`).

**[R]** AI progression D (small numerical growth plus AI combos/relics in phase 3), with predetermined season rules that are the same for every manager, is the best of the four. Wanting humans to *feel* stronger points towards growing the AI slower than the humans.

## 9. Remaining dominant strategies and flags

1. **Commit three attackers** (§4). Near dominant in every model; one-player attacks don't score. Needs a design answer. [M]
2. **Calculation dominates skill** (§7). Not a strategy but a skill: Expert 2.6 ppg against Football Fan. [M]
3. **Frequent multipliers:** unconditional, diminishing-unconditional, trade-off, "every sub" and player-timed once-per-match relics all give +0.4 to +1.4 ppg. Each must be conditional, rare or removed. [M]
4. **Synergy at the edge:** 4 rating points weaker synergy squads score 1.61 (M1) to 1.70 (M4) ppg against high-rated ones, at the top of the "can compete" band. With full skill it rises to 2.4. That's acceptable if synergy is meant to be the skill path, but watch it. [M]
5. **No archetype exceeded 60 % wins** against Balanced in validation; the Counter specialist is highest under M4 (54 %). [M]
6. **A strong keeper is worth +0.32 to +0.39 ppg for 20 rating points** (validated); v0.1's +0.84 is fixed by the keeper slope. [M]

## 10. Iteration history (short)

| # | What | Matches | Result |
|---|---|---|---|
| 1 | Built `sim2.js`; first M1/M4/M2 calibrations (5/5/3 accepted steps) | ~60 k | All within the first target set [M] |
| 2 | Counter rework: scenario test, then counter attack ×0.9 | ~120 k | Zero-defender problem fixed; counters near binary [M] |
| 3 | Re-check after the counter fix (M1 0, M4 0, M2 2 accepted steps) | ~40 k | Still within targets |
| 4 | Wider squad variation exposed a keeper worth +0.85 ppg and over-strong synergy; added keeper and rating targets | ~90 k | M1 and M4 hit their 10-step budget without meeting them (score 0.89 / 0.66) [M] |
| 5 | Root cause: keeper value tied to keeper level, trait bonuses unscaled → added kSlope and traitScale as new variants (M1B, M4B) | ~110 k | M1B: 1 coupled step → all targets; M4B: 3 steps → all but one [M] |
| 6 | Profiles updated so the UI shows combos (g = understanding, explore = breadth); calibration restarted | — | — |
| 7 | Relics: 3 iterations on activation conditions | ~95 k | 9 relics in band, 5 still dominant [M] |
| 8 | Defensive rewards: 2 iterations | ~60 k | Defensive-combo counter reward chosen [M] |
| 9 | Seasons: 8 steps × 120 seasons × 2 models, plus fixture tests | ~290 k | §8 |
| 10 | Final validation (fresh seeds, unseen squads) | 147 k | §3 |

Stopping reasons: M1/M4 base forms reached the 10-step budget (§10 row 4); relics stopped after 3 iterations (no further gains without dropping relic families); counters stopped because further gains need a design change (§4).

## 11. Recommended candidate for the first playable prototype [R]

**M1-B:** summed totals, keeper slope, trait scale; revised position-based counters with the Holder; a defensive-combo reward on counters; deterministic; one goal per chance; hidden totals as decided. Relics only from the "situational" family (§5). AI progression D. Start the playtest without fatigue and training, which add little as modelled.

Before building it, decide the **small-attack question** (§4), because it decides whether the attack choice is real.

Keep M4's trait counters ready as the first upgrade if defending feels like "pick your best three".

## 12. Known limitations and unresolved questions

- **[A] Everything in the engine is placeholder:** traits, combos, values, exposure weights, counter rules, AI behaviour, generated squads. Results show the *shape* of the trade-offs, not production numbers.
- **[A] Policies are not humans.** The profile knobs are transparent guesses, and calculation noise in particular is a model of hidden-total estimation, not data.
- **Squad sampling variance** (±0.3 ppg between variants) is larger than match noise. More variants or real squads are needed before any balance claim.
- **AI vs AI matches** use the Football Fan profile; AI difficulty itself was not varied.
- **Not modelled:** market, trading, injuries, early finish, a human-vs-human head-to-head season layer, between-match fatigue, real player data.
- **Open questions:** small attacks (§4); calculation-heavy skill (§7); whether defensive multipliers belong in the relic catalogue; training effect size; how often spectacular (×5) moments should occur; whether synergy at full skill (2.4 ppg) is acceptable.

## 13. Reproduce

`cd venne-liga/gdd/sim/v2` then, in order: `node ref.js` (exceptional threshold), `node calibrate.js M1` (or start files plus `V2B=1` for the B variants), `node counters.js`, `node relics.js|relics2.js <calib file>`, `node defence.js|defence2.js <calib file>`, `node profiles.js <calib file>`, `node season.js <calib file> 120`, `node validate.js <calib file> [DC]`, `node compare.js`. Every run is seeded. Raw output is in `out/`.
