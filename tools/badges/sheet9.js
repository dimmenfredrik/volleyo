const fs=require('fs');const {badge9}=require('./frame9.js');const {makeBadge,DEF}=require('./frame7.js');const grids=JSON.parse(fs.readFileSync('grids.json'));const P1=JSON.parse(fs.readFileSync('placed.json'));const P2=JSON.parse(fs.readFileSync('placed2.json'));
let src='';for(let i=1;i<=4;i++)src+=fs.readFileSync(`/mnt/project-files/venne-liga/src/data-${i}.js`,'utf8');
const re=/id: '([A-Z]{3})', name: '([^']+)', short: '[A-Z]+', colors: \['([^']+)', '([^']+)'\]/g;let m,cl=[];
while((m=re.exec(src)))cl.push([m[1],m[2],m[3],m[4]]);cl.push(['ICN','Icons','oklch(0.85 0.15 88)','oklch(0.16 0 0)']);cl.sort((a,b)=>a[0]<b[0]?-1:1);
const sz=(s,v)=>v.replace('<svg',`<svg width="${s}" height="${s}"`);
const NEW=(id,a,b,n,s)=>sz(s,badge9(2,P2[id],id,a,b,n)),OLD=(id,a,b,n,s)=>sz(s,makeBadge(grids,DEF[id],id,a,b,n,P1[id]));
let h=`<html><head><meta charset="utf-8"></head><body style="background:#0b0f1e;color:#eee;font:14px sans-serif;margin:24px"><h1 style="font:700 26px sans-serif;margin:0 0 4px">Forslag 4: dobbel oppløsning, samme 8-bit-stil</h1><p style="margin:0 0 18px;color:#aab">Venstre = ny (84×84 piksler, mykere kurver, samme tykke omriss). Høyre, svakere = forslag 3 (42×42). Under: størrelsene i spillet.</p><div style="display:grid;grid-template-columns:repeat(4,1fr);gap:22px 10px">`;
for(const [id,n,a,b] of cl)h+=`<div style="text-align:center">${NEW(id,a,b,n,150)} <span style="opacity:.5">${OLD(id,a,b,n,70)}</span><div style="margin-top:4px">${NEW(id,a,b,n,64)} ${NEW(id,a,b,n,40)} ${NEW(id,a,b,n,22)}</div><div style="font-size:12px;color:#ccd">${n}</div></div>`;
fs.writeFileSync('sheet9.html',h+'</div></body></html>');
