// v7 mockup: every club gets its own badge silhouette + band style, shared render rules.
const F3 = require('./f3.js');
const BK = 'oklch(0.16 0 0)', WH = 'oklch(0.97 0 0)', GOLD = 'oklch(0.85 0.15 88)';
const PAT = { plain: () => false, stripes: x => (x >> 1) % 2 === 1, halves: x => x >= 20, hoops: (x, y) => (y >> 1) % 2 === 1 };
const pip = (pts, x, y) => { let c = false; for (let i = 0, j = pts.length - 1; i < pts.length; j = i++) { const [xi, yi] = pts[i], [xj, yj] = pts[j]; if ((yi > y) !== (yj > y) && x < ((xj - xi) * (y - yi)) / (yj - yi) + xi) c = !c; } return c; };
const P = pts => (x, y) => pip(pts, x + 0.5, y + 0.5);
const C = (cx, cy, r) => (x, y) => (x + 0.5 - cx) ** 2 + (y + 0.5 - cy) ** 2 <= r * r;
const U = (...f) => (x, y) => f.some(g => g(x, y));
const arcPts = (cx, cy, r, a0, a1, n = 24) => Array.from({ length: n + 1 }, (_, i) => { const a = (a0 + (a1 - a0) * i / n) * Math.PI / 180; return [cx + r * Math.cos(a), cy + r * Math.sin(a)]; });
const SHAPES = {
  heater: P([[1, 1], [39, 1], [39, 20], ...arcPts(20, 20, 19, 0, 90, 12).slice(1).map(([x, y]) => [x, 20 + (y - 20) * 1]), [20, 39], ...arcPts(20, 20, 19, 90, 180, 12).slice(1)]),
  circle: C(20, 20, 19),
  octagon: P([[12, 1], [28, 1], [39, 12], [39, 28], [28, 39], [12, 39], [1, 28], [1, 12]]),
  hexagon: P([[20, 0.5], [38.5, 10.5], [38.5, 29.5], [20, 39.5], [1.5, 29.5], [1.5, 10.5]]),
  castle: P([[1, 1], [7, 1], [7, 5], [12, 5], [12, 1], [17, 1], [17, 5], [23, 5], [23, 1], [28, 1], [28, 5], [33, 5], [33, 1], [39, 1], [39, 24], [20, 39], [1, 24]]),
  spade: P([[1, 1], [39, 1], [39, 22], [20, 39.5], [1, 22]]),
  rsquare: U(P([[6, 1], [34, 1], [39, 6], [39, 34], [34, 39], [6, 39], [1, 34], [1, 6]]), C(6, 6, 5.5), C(34, 6, 5.5), C(6, 34, 5.5), C(34, 34, 5.5)),
  house: P([[20, 0.5], [39, 14], [39, 39], [1, 39], [1, 14]]),
  oval: (x, y) => ((x + 0.5 - 20) / 17.5) ** 2 + ((y + 0.5 - 20) / 19.5) ** 2 <= 1,
  french: P([[1, 1], [39, 1], [39, 28], ...arcPts(30, 28, 9, 0, 90, 8).slice(1), [22, 37], [20, 39.5], [18, 37], ...arcPts(10, 28, 9, 90, 180, 8)]),
  scallop: (x, y) => { const dx = x + 0.5 - 20, dy = y + 0.5 - 20, a = Math.atan2(dy, dx); return Math.hypot(dx, dy) <= 17 + 2.2 * Math.cos(10 * a); },
  horned: P([[1, 0], [9, 6], [31, 6], [39, 0], [39, 22], ...arcPts(20, 22, 19, 0, 180, 18).slice(1, -1), [1, 22]]),
  arch: U(P([[1, 14], [39, 14], [39, 26], [20, 39.5], [1, 26]]), (x, y) => y < 15 && C(20, 15, 19)(x, y)),
  pennant: P([[1, 1], [39, 1], [39, 39], [20, 29], [1, 39]]),
  diamond: P([[20, 0], [39.5, 20], [20, 40], [0.5, 20]]),
  notched: (x, y) => x >= 1 && x <= 38 && y >= 1 && y <= 38 && ![[1, 1], [39, 1], [1, 39], [39, 39]].some(([cx, cy]) => (x + 0.5 - cx) ** 2 + (y + 0.5 - cy) ** 2 < 36),
  tabbed: U(P([[4, 4], [36, 4], [36, 22], ...arcPts(20, 22, 16, 0, 180, 16).slice(1, -1), [4, 22]]), C(4.5, 4.5, 4.2), C(35.5, 4.5, 4.2)),
  rbottom: U(P([[2, 1], [38, 1], [38, 21], [2, 21]]), C(20, 21, 18)),
  ogee: P([[20, 0], [39, 10], [39, 26], [20, 39.5], [1, 26], [1, 10]].map(([x, y]) => [x, y])),
  wheel: U(C(20, 20, 16.5), ...Array.from({ length: 8 }, (_, i) => { const a = i * Math.PI / 4 + Math.PI / 8; return C(20 + 18.2 * Math.cos(a), 20 + 18.2 * Math.sin(a), 2.4); })),
  pine: U(P([[20, 0.5], [31, 12], [9, 12]]), P([[20, 6], [35.5, 21], [4.5, 21]]), P([[20, 13], [39.5, 30], [0.5, 30]]), P([[16, 29], [24, 29], [24, 38], [16, 38]])),
  crown: P([[1, 2], [8, 9], [14, 2], [20, 8], [26, 2], [32, 9], [39, 2], [39, 25], [20, 39.5], [1, 25]]),
};
// band: top (rows y0..y0+7 inside the shape), ring (bottom band inside), ribbon (scroll across the bottom), none
const shape0 = d => d[0];
function makeBadge(grids, d, code, a, b, label, placed, maskOut) {
  const IN = SHAPES[shape0(d)], noSym = d[3] === 'none';
  let top = 0; while (!IN(20, top) && top < 39) top++;
  const [shape, band, pat, sym, sc, symY = band === 'top' ? top + 12 : band === 'none' ? 10 : 6, bandY = top + 1, o = {}] = d;
  if (o.swap) [a, b] = [b, a];
  const g = grids[sym] || [], dark = sc === BK;
  const lum = h => { const m = /^#(..)(..)(..)$/.exec(h); return m ? (0.3 * parseInt(m[1], 16) + 0.59 * parseInt(m[2], 16) + 0.11 * parseInt(m[3], 16)) / 255 : 0.8; };
  const tc = lum(b) < 0.5 && lum(a) < 0.6 ? WH : a, busy = pat !== 'plain';
  const dc = dark ? WH : BK, ol = dark ? WH : BK, shc = o.shade || (sc === WH ? 'oklch(0.76 0.03 250)' : sc === GOLD ? 'oklch(0.66 0.14 65)' : 'oklch(0.36 0 0)');
  const S = placed ? (x, y) => { const r = placed.g[y - placed.y]; const w = placed.g[0].length; return r && x >= placed.x && x < placed.x + w ? r[x - placed.x] : '.'; } : (x, y) => { const r = g[y - symY]; return r && x >= 7 && x < 33 ? r[x - 7] : '.'; };
  // text
  const ty = band === 'top' ? bandY + 2 : band === 'ring' ? 31 : 31;
  const txt = new Set(), tw = [...code].reduce((s, ch) => s + F3[ch][0].length + 1, -1); let tx = 20 - Math.ceil(tw / 2);
  for (const ch of code) { F3[ch].forEach((r, y) => [...r].forEach((c, x) => c === '#' && txt.add(`${tx + x},${ty + y}`))); tx += F3[ch][0].length + 1; }
  const inBand = (x, y) => band === 'top' ? y <= bandY + 8 : band === 'ring' ? y >= 29 && y <= 37 : false;
  const sy = bandY + 3, STARS = new Set(band === 'top' && IN(4, sy) && IN(36, sy) && IN(3, sy) && IN(37, sy) ? [[5, sy + 1], [4, sy + 2], [5, sy + 2], [6, sy + 2], [5, sy + 3], [34, sy + 1], [33, sy + 2], [34, sy + 2], [35, sy + 2], [34, sy + 3]].map(p => p.join(',')) : []);
  const RIB = band === 'ribbon' ? P([[5, 29], [35, 29], [35, 37], [5, 37]]) : () => false;
  const TAIL = band === 'ribbon' ? U(P([[0, 31], [6, 31], [6, 39], [0, 39], [3, 35]]), P([[34, 31], [40, 31], [37, 35], [40, 39], [34, 39]])) : () => false;
  const L = { out: [], rim: [], ban: [], txt: [], sep: [], a: [], b: [], hi: [], lo: [], s: [], sh: [], d: [], ol: [], tail: [], rib: [] };
  const n4 = [[1, 0], [-1, 0], [0, 1], [0, -1]], n8 = [...n4, [1, 1], [-1, -1], [1, -1], [-1, 1]];
  const ANY = (x, y) => IN(x, y) || RIB(x, y) || TAIL(x, y);
  const cx = 20, cy = symY + 10.5;
  for (let y = -1; y < 41; y++) for (let x = -1; x < 41; x++) {
    const d = `M${x + 1} ${y + 1}h1v1h-1z`;
    if (!ANY(x, y)) { if (n8.some(([i, j]) => ANY(x + i, y + j))) L.out.push(d); continue; }
    if (RIB(x, y)) { if (n4.some(([i, j]) => !RIB(x + i, y + j) && !IN(x + i, y + j) && !TAIL(x + i, y + j)) || y === 29 || y === 37) L.out.push(d); else (txt.has(`${x},${y}`) ? L.txt : L.rib).push(d); continue; }
    if (TAIL(x, y) && !IN(x, y)) { (n4.some(([i, j]) => !TAIL(x + i, y + j) && !RIB(x + i, y + j)) ? L.out : L.tail).push(d); continue; }
    if (TAIL(x, y)) { L.tail.push(d); continue; }
    if (n4.some(([i, j]) => !IN(x + i, y + j))) { (placed && n4.some(([i, j]) => S(x + i, y + j) !== '.') ? L.ol : L.rim).push(d); continue; }
    if (inBand(x, y)) { const edge = band === 'top' ? y === bandY + 8 : y === 29; (edge ? L.sep : txt.has(`${x},${y}`) || STARS.has(`${x},${y}`) ? L.txt : L.ban).push(d); continue; }
    if (maskOut) maskOut.add(`${x},${y}`);
    const c = S(x, y);
    if (c === '#') { (S(x + 1, y) === '.' || S(x, y + 1) === '.' ? L.sh : L.s).push(d); continue; } if (c === 's') { L.sh.push(d); continue; } if (c === 'x') { L.d.push(d); continue; }
    if (n4.some(([i, j]) => S(x + i, y + j) !== '.')) { L.ol.push(d); continue; }
    const rr = (x + 0.5 - cx) ** 2 + (y + 0.5 - cy) ** 2;
    if (busy && placed && [[2, 0], [-2, 0], [0, 2], [0, -2], [1, 1], [-1, -1], [1, -1], [-1, 1]].some(([i, j]) => S(x + i, y + j) !== '.')) { L.a.push(d); continue; }
    if (busy && !placed && rr <= 13.6 ** 2) { (rr > 12.5 ** 2 ? L.b : L.a).push(d); continue; }
    (PAT[pat](x, y) ? L.b : L.a).push(d);
    if (o.lines && o.lines.includes(y)) L.lo.push(d); else if (!IN(x - 2, y) || !IN(x, y - 2)) L.hi.push(d); else if (!IN(x + 2, y) || !IN(x, y + 2)) L.lo.push(d);
  }
  const Pp = (k, f) => (L[k].length ? `<path d="${L[k].join('')}" fill="${f}"/>` : '');
  return `<svg class="badge" viewBox="0 0 42 42" shape-rendering="crispEdges" role="img" aria-label="${label}">` +
    Pp('a', a) + Pp('b', b) + Pp('hi', 'oklch(1 0 0 / 0.22)') + Pp('lo', 'oklch(0 0 0 / 0.28)') + Pp('rim', b) + Pp('ban', b) + Pp('sep', BK) +
    Pp('ol', ol) + Pp('s', sc) + Pp('sh', shc) + Pp('d', dc) + Pp('tail', 'oklch(0 0 0 / 0)') + Pp('tail', b) + Pp('tail', 'oklch(0 0 0 / 0.3)') + Pp('rib', b) + Pp('txt', tc) + Pp('out', BK) + '</svg>';
}
const DEF = {
  ARS: ['heater', 'top', 'plain', 'cannon', WH], AVL: ['pennant', 'top', 'halves', 'star', GOLD], BHA: ['circle', 'ring', 'stripes', 'gull', WH],
  BOU: ['octagon', 'top', 'stripes', 'cherries', WH], BRE: ['hexagon', 'ribbon', 'stripes', 'bee', GOLD, 5], CHE: ['circle', 'ribbon', 'plain', 'lion', GOLD, 7],
  COV: ['castle', 'top', 'plain', 'elephant', WH, 14, 6], CRY: ['spade', 'ribbon', 'halves', 'eagle', WH, 5], EVE: ['rsquare', 'top', 'plain', 'toffee', WH],
  FUL: ['house', 'ring', 'plain', 'cottage', BK, 7], HUL: ['oval', 'ribbon', 'stripes', 'tiger', GOLD, 6], IPS: ['french', 'top', 'plain', 'tractor', WH],
  LEE: ['scallop', 'ribbon', 'plain', 'rose', GOLD, 8], LIV: ['spade', 'top', 'plain', 'bird', '#C8102E', 12, undefined, { swap: true, shade: 'oklch(0.42 0.15 25)' }], MCI: ['wheel', 'ring', 'plain', 'ship', WH, 6],
  MUN: ['horned', 'top', 'plain', 'devil', GOLD, 17, 7], NEW: ['rbottom', 'top', 'stripes', 'magpie', WH, 12, 3], NFO: ['pine', 'ribbon', 'plain', 'none', WH, undefined, undefined, { lines: [12, 13, 21, 22] }],
  SUN: ['ogee', 'ribbon', 'stripes', 'cat', BK, 6], TOT: ['notched', 'top', 'plain', 'cockerel', WH, undefined, undefined, { shade: 'oklch(0.62 0.1 255)' }], ICN: ['crown', 'ribbon', 'plain', 'crown', GOLD, 10],
};
module.exports = { makeBadge, DEF, SHAPES };
