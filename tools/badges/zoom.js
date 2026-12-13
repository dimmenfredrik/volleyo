const fs=require('fs');const {makeBadge,DEF}=require('./frame7.js');const grids=JSON.parse(fs.readFileSync('grids.json'));
const C={LIV:['Liverpool','#C8102E','#ffffff'],TOT:['Tottenham Hotspur','#132257','#ffffff'],NFO:['Nottingham Forest','#DD0000','#ffffff']};
let h='<html><head><meta charset="utf-8"></head><body style="background:#0b0f1e;color:#eee;font:16px sans-serif;margin:24px;display:flex;gap:40px">';
for(const id in C){const [n,a,b]=C[id];const R=s=>makeBadge(grids,DEF[id],id,a,b,n).replace('<svg',`<svg width="${s}" height="${s}"`);h+=`<div style="text-align:center">${R(300)}<div>${R(48)} ${R(24)}</div><div>${n}</div></div>`}
fs.writeFileSync('zoom.html',h+'</body></html>');
