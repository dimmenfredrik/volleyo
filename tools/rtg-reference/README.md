# Road to Glory reference (Academy Nights v0.2)

Playable prototype by Fredrik and ChatGPT, kept unchanged as the rules reference for `src/rtg/engine.js`.

- `Volleyo-Academy-v0.2.html`: open in a browser to play.
- `reference-test.cjs`: `node tools/rtg-reference/reference-test.cjs` runs the prototype's own checks.
- `tests/rtg-parity.js` replays the same seeded inputs on this file and on the new engine and compares state after every action.

Known deliberate deviation (GDD §2, recommended edge correction): if confidence hits zero from a conceded goal while ahead, the new engine shows the sacking and does not credit a win. v0.2 credits it.
