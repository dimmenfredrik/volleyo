const fs=require('fs');const {badge}=require('./frame8.js');const {makeBadge,DEF}=require('./frame7.js');const grids=JSON.parse(fs.readFileSync('grids.json'));
let src='';for(let i=1;i<=4;i++)src+=fs.readFileSync(`/mnt/project-files/venne-liga/src/data-${i}.js`,'utf8');
const re=/id: '([A-Z]{3})', name: '([^']+)', short: '[A-Z]+', colors: \['([^']+)', '([^']+)'\]/g;let m,cl=[];
while((m=re.exec(src)))cl.push([m[1],m[2],m[3],m[4]]);cl.push(['ICN','Icons','oklch(0.85 0.15 88)','oklch(0.16 0 0)']);cl.sort((a,b)=>a[0]<b[0]?-1:1);
const dir=process.argv[2];
const R=(id,a,b,n,s)=>(dir==='system'?makeBadge(grids,DEF[id],id,a,b,n):badge(dir,grids,id,a,b,n)).replace('<svg',`<svg width="${s}" height="${s}"`);
const T={sticker:['A · Klistremerke','Hver klubb er et utstanset pixel-klistremerke: hvit kant, hard skygge, stort symbol og ingen tekst.'],classic:['B · Klassisk våpenskjold','Rolig og eksklusivt: ensfarget felt, gull innerlinje, gullsymbol og klubbkoden i gull.'],system:['C · Byggesett','Form, navnebånd, mønster og symbol er faste byggeklosser som kombineres per klubb.']}[dir];
let h=`<html><head><meta charset="utf-8"></head><body style="background:#0b0f1e;color:#eee;font:14px sans-serif;margin:24px"><h1 style="font:700 28px sans-serif;margin:0 0 4px">${T[0]}</h1><p style="margin:0 0 20px;color:#aab">${T[1]}</p><div style="display:grid;grid-template-columns:repeat(7,1fr);gap:18px 10px">`;
for(const [id,n,a,b] of cl)h+=`<div style="text-align:center">${R(id,a,b,n,132)}<div style="margin-top:4px">${R(id,a,b,n,36)} ${R(id,a,b,n,22)}</div><div style="font-size:12px;color:#ccd">${n}</div></div>`;
// in-context: table rows
h+=`</div><div style="margin-top:24px;background:#000;padding:12px;width:420px;border:1px solid #333">`;
for(const [id,n,a,b] of cl.slice(0,6))h+=`<div style="display:flex;align-items:center;gap:10px;padding:4px 0;font:13px monospace">${R(id,a,b,n,22)} ${n}</div>`;
fs.writeFileSync(`dir-${dir}.html`,h+'</div></body></html>');
