const fs=require('fs');const {makeBadge,DEF}=require('./frame7.js');const grids=JSON.parse(fs.readFileSync('grids.json'));
let src='';for(let i=1;i<=4;i++)src+=fs.readFileSync(`/mnt/project-files/venne-liga/src/data-${i}.js`,'utf8');
const re=/id: '([A-Z]{3})', name: '([^']+)', short: '[A-Z]+', colors: \['([^']+)', '([^']+)'\]/g;let m,cl=[];
while((m=re.exec(src)))cl.push([m[1],m[2],m[3],m[4]]);cl.push(['ICN','Icons','oklch(0.85 0.15 88)','oklch(0.16 0 0)']);cl.sort((a,b)=>a[0]<b[0]?-1:1);
let h=`<html><body style="background:#0b0f1e;color:#eee;font:13px sans-serif;margin:16px"><div style="display:grid;grid-template-columns:repeat(5,1fr);gap:14px">`;
for(const [id,n,a,b] of cl){const B=s=>makeBadge(grids,DEF[id],id,a,b,n).replace('<svg',`<svg width="${s}" height="${s}"`);
h+=`<div style="text-align:center">${B(220)}<div>${B(40)} ${B(24)}</div><div>${n}</div></div>`}
fs.writeFileSync('sheet.html',h+'</div></body></html>');
