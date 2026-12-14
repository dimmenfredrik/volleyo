// Shootout screen by real clicks (Playwright): PL cup and CL. Taps during the kick animation are ignored,
// every kick lands in the log, Continue closes it. node tests/pens-click.js $PWD/index.html [m]
const { chromium } = require('playwright');
const file = process.argv[2], mob = process.argv[3] === 'm';
(async () => {
  const b = await chromium.launch(), errs = [], out = {};
  for (const lg of ['PL', 'CL']) {
    const p = await b.newPage({ viewport: mob ? { width: 390, height: 844 } : { width: 1440, height: 900 } });
    p.on('pageerror', e => errs.push(e.message)); p.on('console', m => { if (m.type() === 'error') errs.push(m.text()); });
    await p.goto('file://' + file);
    const found = await p.evaluate(lg => {
      const D = Store.dispatch, S = Store.get;
      for (let g = 0; g < 80; g++) {
        D('RESET'); D('CREATE_GAME', { humans: ['Fredrik'], leagueId: lg, bots: 0, botStyle: 'smart' }); const s = S(); D('START_DRAFT');
        let k = 0; while (s.phase === 'draft' && k++ < 5000) { if (s.draft.stage === 'awaitSpin') D('SPIN_REEL'); else if (s.draft.stage === 'spinning') D('REEL_LANDED', { now: 0 }); else D('AUTO_PICK'); }
        D('START_SEASON'); let q = 0;
        while (s.phase !== 'final' && q++ < 5000) {
          if (Shootout.current(s)) return true;
          if (s.phase === 'season') { if (s.season.stage === 'ready') D('START_CHUNK'); else if (s.season.stage === 'playing') D('SIM_WEEK'); else D('CONTINUE'); }
          else { const cn = s.dilemma.cupNight;
            if (cn && cn.plan) { for (const m of s.managers) D('CUP_PLAN', { mid: m.id, plan: 'norm' }); D('CUP_KICKOFF'); continue; }
            if (cn) { D('CUP_SEEN'); continue; } if (s.dilemma.duelNight) { D('DUEL_SEEN'); continue; }
            if (!s.dilemma.current) D('SHOW_DILEMMA', { now: 0 }); else D('RESOLVE_DILEMMA', { key: s.dilemma.current.safe }); }
        }
      }
      return false;
    }, lg);
    if (!found) { errs.push(lg + ': no human shootout found'); continue; }
    await p.evaluate(() => Store.replaceState(Store.get()));
    // CL: the deciding match is shown first; skip the knockout night to the shootout
    const skip = await p.$('[data-act=koSkip]'); if (skip) await skip.click();
    let clicks = 0, ignored = 0;
    while (clicks < 40) {
      const st = await p.evaluate(() => { const sh = Shootout.current(Store.get()); return sh ? { n: sh.kicks.length, done: !!sh.winner, logs: document.querySelectorAll('.pg-log li').length } : null; });
      if (!st || st.done) break;
      if (st.logs !== st.n) errs.push(`${lg}: log shows ${st.logs} of ${st.n} kicks`);
      const z = await p.$$('.pg-z[data-act]'); if (!z.length) { errs.push(lg + ': no zones'); break; }
      await z[clicks % z.length].click(); clicks++;
      // tap again at once: zones are locked while the kick plays
      const box = await (await p.$('.pg-goal')).boundingBox(); await p.mouse.click(box.x + box.width / 2, box.y + box.height / 2);
      const n2 = await p.evaluate(() => { const sh = Shootout.current(Store.get()); return sh ? sh.kicks.length : -1; });
      if (n2 === st.n + 1 || n2 === -1) ignored++; else errs.push(`${lg}: tap during animation counted (${st.n}→${n2})`);
      await p.waitForTimeout(950);
    }
    const done = await p.$('[data-act=penDone]'); if (!done) errs.push(lg + ': no Continue'); else await done.click();
    const after = await p.evaluate(lg => { const s = Store.get(); return { open: !!Shootout.current(s), log: s.season.log.filter(e => /Shootout/.test(e.text)).map(e => e.text).pop() }; }, lg);
    if (after.open) errs.push(lg + ': shootout still open');
    out[lg] = { clicks, ignored, log: after.log };
    await p.close();
  }
  console.log(JSON.stringify({ ...out, errors: errs }, null, 1)); await b.close();
})();
