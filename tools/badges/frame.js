// Pitch Panic club badge v5: one shared 32×32 shield for every club (outline, rim, name band, bevelled field, outlined symbol).
const BADGE_FONT = { A: '.#.#.####.##.#', B: '###.#.##.#.###' }; // placeholder, replaced below
const F3 = { // 3×5 pixel letters
  A:['.#.','#.#','###','#.#','#.#'],B:['##.','#.#','##.','#.#','##.'],C:['.##','#..','#..','#..','.##'],E:['###','#..','##.','#..','###'],F:['###','#..','##.','#..','#..'],
  H:['#.#','#.#','###','#.#','#.#'],I:['###','.#.','.#.','.#.','###'],L:['#..','#..','#..','#..','###'],M:['#...#','##.##','#.#.#','#...#','#...#'],N:['#..#','##.#','#.##','#..#','#..#'],
  O:['.#.','#.#','#.#','#.#','.#.'],P:['##.','#.#','##.','#..','#..'],R:['##.','#.#','##.','#.#','#.#'],S:['.##','#..','.#.','..#','##.'],T:['###','.#.','.#.','.#.','.#.'],
  U:['#.#','#.#','#.#','#.#','###'],V:['#.#','#.#','#.#','#.#','.#.'],W:['#...#','#...#','#.#.#','##.##','#...#'],Y:['#.#','#.#','.#.','.#.','.#.'],
};
const BK = 'oklch(0.16 0 0)', WH = 'oklch(0.97 0 0)', GOLD = 'oklch(0.85 0.15 88)';
const PAT = { plain: () => false, stripes: x => (x >> 1) % 2 === 1, halves: x => x >= 16, hoops: (x, y) => (y >> 1) % 2 === 1, sash: (x, y) => Math.abs((x - 5) - (y - 11)) <= 3 };
const halfW = y => (y <= 19 ? 18.5 : 18.5 * Math.sqrt(Math.max(0, 1 - ((y - 19) / 20.2) ** 2)));
const IN = (x, y) => y >= 1 && y <= 38 && Math.abs(x + 0.5 - 20) <= halfW(y);
function makeBadge(grids, def, code, a, b, label, cls = '') {
  const [pat, sym, sc] = def, g = grids[sym], dark = sc === BK;
  const dc = dark ? WH : BK, ol = dark ? WH : BK, shc = sc === WH ? 'oklch(0.76 0.03 250)' : sc === GOLD ? 'oklch(0.66 0.14 65)' : 'oklch(0.36 0 0)';
  const S = (x, y) => { const r = g[y - 12]; return r && x >= 7 && x < 33 ? r[x - 7] : '.'; };
  const lum = h => { const m = /^#(..)(..)(..)$/.exec(h); return m ? (0.3 * parseInt(m[1], 16) + 0.59 * parseInt(m[2], 16) + 0.11 * parseInt(m[3], 16)) / 255 : 0.8; };
  const tc = lum(b) < 0.5 && lum(a) < 0.6 ? WH : a, busy = ['stripes', 'hoops', 'sash', 'halves'].includes(pat);
  const near2 = (x, y) => { for (let j = -2; j <= 2; j++) for (let i = -2; i <= 2; i++) if (S(x + i, y + j) !== '.') return true; return false; };
  const txt = new Set(), tw = [...code].reduce((s, ch) => s + F3[ch][0].length + 1, -1); let tx = 20 - Math.ceil(tw / 2);
  for (const ch of code) { F3[ch].forEach((r, y) => [...r].forEach((c, x) => c === '#' && txt.add(`${tx + x},${4 + y}`))); tx += F3[ch][0].length + 1; }
  const L = { sh: [], out: [], rim: [], ban: [], txt: [], sep: [], a: [], b: [], hi: [], lo: [], s: [], d: [], ol: [] };
  const n4 = [[1, 0], [-1, 0], [0, 1], [0, -1]];
  const STAR = new Set(['5,5', '4,6', '5,6', '6,6', '5,7', '34,5', '33,6', '34,6', '35,6', '34,7']);
  for (let y = 0; y < 40; y++) for (let x = 0; x < 40; x++) {
    const d = `M${x} ${y}h1v1h-1z`;
    if (!IN(x, y)) { if ([...n4, [1, 1], [-1, -1], [1, -1], [-1, 1]].some(([i, j]) => IN(x + i, y + j))) L.out.push(d); continue; }
    if (n4.some(([i, j]) => !IN(x + i, y + j))) { L.rim.push(d); continue; }
    if (y <= 9) { (txt.has(`${x},${y}`) || STAR.has(`${x},${y}`) ? L.txt : L.ban).push(d); continue; }
    if (y === 10) { L.sep.push(d); continue; }
    const c = S(x, y);
    if (c === '#') { (S(x + 1, y) === '.' || S(x, y + 1) === '.' ? L.sh : L.s).push(d); continue; } if (c === 's') { L.sh.push(d); continue; } if (c === 'x') { L.d.push(d); continue; }
    if (n4.some(([i, j]) => S(x + i, y + j) !== '.')) { L.ol.push(d); continue; }
    const rr = (x + 0.5 - 20) ** 2 + (y + 0.5 - 22.5) ** 2;
    if (busy && rr <= 14.2 ** 2) { (rr > 13 ** 2 ? L.b : L.a).push(d); continue; }
    (PAT[pat](x, y) ? L.b : L.a).push(d);
    if (!IN(x - 2, y) || y === 11) L.hi.push(d); else if (!IN(x + 2, y) || !IN(x, y + 2)) L.lo.push(d);
  }
  const P = (k, f) => (L[k].length ? `<path d="${L[k].join('')}" fill="${f}"/>` : '');
  return `<svg class="badge ${cls}" viewBox="0 0 40 40" shape-rendering="crispEdges" role="img" aria-label="${label}">` +
    P('out', BK) + P('rim', b) + P('ban', b) + P('txt', tc) + P('sep', BK) + P('a', a) + P('b', b) +
    P('hi', 'oklch(1 0 0 / 0.22)') + P('lo', 'oklch(0 0 0 / 0.28)') + P('ol', ol) + P('s', sc) + P('sh', shc) + P('d', dc) + '</svg>';
}
const DEF = {
  ARS: ['plain', 'cannon', WH], AVL: ['halves', 'star', GOLD], BOU: ['stripes', 'cherries', WH], BRE: ['stripes', 'bee', GOLD], BHA: ['stripes', 'gull', WH],
  CHE: ['plain', 'lion', WH], COV: ['plain', 'elephant', WH], CRY: ['halves', 'eagle', WH], EVE: ['plain', 'toffee', WH], FUL: ['plain', 'cottage', BK],
  HUL: ['stripes', 'tiger', GOLD], IPS: ['plain', 'tractor', WH], LEE: ['plain', 'rose', GOLD], LIV: ['plain', 'bird', WH], MCI: ['plain', 'ship', WH],
  MUN: ['plain', 'devil', GOLD], NEW: ['stripes', 'magpie', WH], NFO: ['plain', 'tree', WH], SUN: ['stripes', 'cat', BK], TOT: ['plain', 'cockerel', WH], ICN: ['plain', 'crown', GOLD],
};
module.exports = { makeBadge, DEF };
