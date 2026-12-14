# Volleyo

Football draft + season sim to play with friends. Spin a club reel, draft Premier League (or Champions League) players into a random formation, then simulate a 38-week season with cards, relics, a winter window and a cup, or a Champions League with a 36-team league phase and two-leg knockouts.

- Play: https://volleyo.org
- Source: `src/` (app.js, style.css, fonts, data-1..4.js). `sh build.sh` assembles one self-contained `index.html`; copy it to `public/index.html` to deploy.
- Hosting: Cloudflare Pages serves `public/` (no build command).
- Tests: `node tests/stress.js public/index.html` (no dependencies). Design notes: `HANDOFF.md`.
