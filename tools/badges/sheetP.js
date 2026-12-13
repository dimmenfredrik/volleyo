const fs=require('fs');const {makeBadge,DEF}=require('./frame7.js');const grids=JSON.parse(fs.readFileSync('grids.json'));const placed=JSON.parse(fs.readFileSync('placed.json'));
let src='';for(let i=1;i<=4;i++)src+=fs.readFileSync(`/mnt/project-files/venne-liga/src/data-${i}.js`,'utf8');
const re=/id: '([A-Z]{3})', name: '([^']+)', short: '[A-Z]+', colors: \['([^']+)', '([^']+)'\]/g;let m,cl=[];
while((m=re.exec(src)))cl.push([m[1],m[2],m[3],m[4]]);cl.push(['ICN','Icons','oklch(0.85 0.15 88)','oklch(0.16 0 0)']);cl.sort((a,b)=>a[0]<b[0]?-1:1);
const R=(id,a,b,n,s,old)=>makeBadge(grids,DEF[id],id,a,b,n,old?null:placed[id]).replace('<svg',`<svg width="${s}" height="${s}"`);
let h=`<html><head><meta charset="utf-8"></head><body style="background:#0b0f1e;color:#eee;font:14px sans-serif;margin:24px"><h1 style="font:700 26px sans-serif;margin:0 0 4px">Forslag 2: symbolet går helt ut til kanten (som Brighton og Bournemouth)</h1><p style="margin:0 0 18px;color:#aab">Stor = nytt forslag. Liten grå til høyre = slik det er i spillet nå.</p><div style="display:grid;grid-template-columns:repeat(7,1fr);gap:18px 10px">`;
for(const [id,n,a,b] of cl)h+=`<div style="text-align:center">${R(id,a,b,n,140)}<div style="margin-top:4px">${R(id,a,b,n,36)} ${R(id,a,b,n,22)} <span style="opacity:.55">${R(id,a,b,n,36,1)}</span></div><div style="font-size:12px;color:#ccd">${n}</div></div>`;
fs.writeFileSync('sheetP.html',h+'</div></body></html>');
