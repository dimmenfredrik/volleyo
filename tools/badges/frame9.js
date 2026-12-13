// Hi-res (K× sub-pixel) renderer for the circle set: same layout as frame7, smoother curves, outline/rim stay 1 old pixel thick.
const { SHAPES, DEF } = require('./frame7.js'); const F3 = require('./f3.js');
const BK = 'oklch(0.16 0 0)', WH = 'oklch(0.97 0 0)', GOLD = 'oklch(0.85 0.15 88)';
const lum = h => { const m = /^#(..)(..)(..)$/.exec(h); return m ? (0.3 * parseInt(m[1], 16) + 0.59 * parseInt(m[2], 16) + 0.11 * parseInt(m[3], 16)) / 255 : 0.8; };
const PAT = { plain: () => false, stripes: x => (Math.floor(x) >> 1) % 2 === 1, halves: x => x >= 20 };
function badge9(K, sym, id, a, b, label) { // sym = {g, x, y} at K× resolution
  let [shape, band, pat, , sc, , , o = {}] = DEF[id]; if (o.swap) [a, b] = [b, a];
  const IN0 = SHAPES[shape], F = 42 * K, c = v => (v + 0.5) / K - 1 - 0.5; // fine pixel -> old pixel coords (shape convention)
  const IN = (X, Y) => X >= 0 && Y >= 0 && X < F && Y < F && IN0(c(X), c(Y));
  const inside = []; for (let Y = 0; Y < F; Y++) { inside.push([]); for (let X = 0; X < F; X++) inside[Y].push(IN(X, Y)); }
  const I = (X, Y) => X >= 0 && Y >= 0 && X < F && Y < F && inside[Y][X];
  const near = (X, Y, r, f) => { for (let j = -r; j <= r; j++) for (let i = -r; i <= r; i++) if ((i || j) && Math.abs(i) + Math.abs(j) <= r + (r > 1 ? 1 : 0) && f(X + i, Y + j)) return true; return false; };
  let top = 0; while (!IN0(20, top) && top < 39) top++;
  const tc = lum(b) < 0.5 && lum(a) < 0.6 ? WH : a, dark = sc === BK;
  const dc = dark ? WH : BK, ol = dark ? WH : BK, shc = o.shade || (sc === WH ? 'oklch(0.76 0.03 250)' : sc === GOLD ? 'oklch(0.66 0.14 65)' : 'oklch(0.36 0 0)');
  const bandY = band === 'top' ? top + 1 : 29, ty = band === 'top' ? bandY + 2 : 31;
  const txt = new Set(), tw = [...id].reduce((s, ch) => s + F3[ch][0].length + 1, -1); let tx = 20 - Math.ceil(tw / 2);
  for (const ch of id) { F3[ch].forEach((r, y) => [...r].forEach((cc, x) => cc === '#' && txt.add(`${tx + x},${ty + y}`))); tx += F3[ch][0].length + 1; }
  const S = (X, Y) => { const r = sym && sym.g[Y - sym.y]; return r && X >= sym.x && X < sym.x + sym.g[0].length ? r[X - sym.x] : '.'; };
  const L = { a: [], b: [], hi: [], lo: [], rim: [], ban: [], sep: [], txt: [], ol: [], s: [], sh: [], d: [], out: [] };
  for (let Y = 0; Y < F; Y++) for (let X = 0; X < F; X++) {
    const d = `M${X} ${Y}h1v1h-1z`, ox = (X + 0.5) / K - 1, oy = (Y + 0.5) / K - 1, oxi = Math.floor(ox), oyi = Math.floor(oy);
    if (!I(X, Y)) { if (near(X, Y, K, I)) L.out.push(d); continue; }
    const sv = S(X, Y);
    const edge = near(X, Y, K, (x, y) => !I(x, y));
    const inBand = band === 'top' ? oy < bandY + 8 : oy >= bandY;
    if (edge) { (sv === '.' && !inBand && near(X, Y, K, (x, y) => S(x, y) !== '.') ? L.ol : L.rim).push(d); continue; }
    if (inBand) { const sepRow = band === 'top' ? oy >= bandY + 8 - 1 : oy < bandY + 1; (sepRow ? L.sep : txt.has(`${oxi},${oyi}`) ? L.txt : L.ban).push(d); continue; }
    if (sv === '#') { (S(X + K, Y) === '.' || S(X, Y + K) === '.' ? L.sh : L.s).push(d); continue; }
    if (sv === 's') { L.sh.push(d); continue; } if (sv === 'x') { L.d.push(d); continue; }
    if (near(X, Y, K, (x, y) => S(x, y) !== '.')) { L.ol.push(d); continue; }
    if (pat !== 'plain' && near(X, Y, 2 * K, (x, y) => S(x, y) !== '.')) { L.a.push(d); continue; }
    (PAT[pat](ox) ? L.b : L.a).push(d);
    if (!I(X - 2 * K, Y) || !I(X, Y - 2 * K)) L.hi.push(d); else if (!I(X + 2 * K, Y) || !I(X, Y + 2 * K)) L.lo.push(d);
  }
  const P = (k, f) => (L[k].length ? `<path d="${L[k].join('')}" fill="${f}"/>` : '');
  return `<svg class="badge" viewBox="0 0 ${F} ${F}" shape-rendering="crispEdges" role="img" aria-label="${label}">` + P('a', a) + P('b', b) + P('hi', 'oklch(1 0 0 / 0.22)') + P('lo', 'oklch(0 0 0 / 0.28)') + P('rim', b) + P('ban', b) + P('sep', BK) + P('txt', tc) + P('ol', ol) + P('s', sc) + P('sh', shc) + P('d', dc) + P('out', BK) + '</svg>';
}
module.exports = { badge9 };
