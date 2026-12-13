// Fit each club's symbol as large as its badge field allows (vector -> pixels), output placed.json
const puppeteer=require('/tmp/t/node_modules/puppeteer-core');const fs=require('fs');const syms=require('./syms.js');const {makeBadge,DEF}=require('./frame7.js');
const grids=JSON.parse(fs.readFileSync('grids.json'));
const jobs={};
for(const id in DEF){const d=DEF[id];if(d[3]==='none')continue;const m=new Set();makeBadge(grids,d,id,'#ff0000','#ffffff',id,{g:['.'],x:-99,y:-99},m);
 const er=[...m];jobs[id]={sym:d[3],mask:er};}
(async()=>{const b=await puppeteer.launch({executablePath:'/usr/bin/google-chrome',args:['--no-sandbox']});const p=await b.newPage();
const out=await p.evaluate(async(syms,jobs)=>{
 const img=async(svg,W,H)=>{const i=new Image();i.src='data:image/svg+xml,'+encodeURIComponent(svg);await i.decode();const c=document.createElement('canvas');c.width=W;c.height=H;const x=c.getContext('2d');x.drawImage(i,0,0,W,H);return x.getImageData(0,0,W,H).data};
 const bbox={};for(const k in syms){const d=await img(`<svg xmlns="http://www.w3.org/2000/svg" width="400" height="340" viewBox="0 0 200 170">${syms[k].m}</svg>`,400,340);let x0=400,y0=340,x1=0,y1=0;for(let y=0;y<340;y++)for(let x=0;x<400;x++)if(d[(y*400+x)*4+3]>40){x0=Math.min(x0,x);x1=Math.max(x1,x);y0=Math.min(y0,y);y1=Math.max(y1,y)}bbox[k]=[x0/2,y0/2,(x1-x0+1)/2,(y1-y0+1)/2]}
 const grid=async(k,W,H)=>{const [bx,by,bw,bh]=bbox[k];const vb=`${bx} ${by} ${bw} ${bh}`;const L=async s=>s?await img(`<svg xmlns="http://www.w3.org/2000/svg" width="${W}" height="${H}" viewBox="${vb}" preserveAspectRatio="none">${s}</svg>`,W,H):null;
   const m=await L(syms[k].m),d=await L(syms[k].d),s=await L(syms[k].s);const g=[];for(let y=0;y<H;y++){let r='';for(let x=0;x<W;x++){const i=(y*W+x)*4+3;r+=m[i]>110?(d&&d[i]>110?'x':s&&s[i]>110?'s':'#'):'.'}g.push(r)}return g};
 const res={};const CROP=0.025;
 for(const id in jobs){const {sym,mask}=jobs[id];const M=new Set(mask);const pts=mask.map(k=>k.split(',').map(Number));const cx=pts.reduce((a,p)=>a+p[0],0)/pts.length,cy=pts.reduce((a,p)=>a+p[1],0)/pts.length;
  const [,,bw,bh]=bbox[sym];let best=null;
  for(let W=46;W>=10&&!best;W--){const H=Math.max(4,Math.round(W*bh/bw));if(H>46)continue;const g=await grid(sym,W,H);const on=[];g.forEach((r,y)=>[...r].forEach((c,x)=>c!=='.'&&on.push([x,y])));
   let cand=null;for(let y0=-6;y0+H<=46;y0++)for(let x0=-6;x0+W<=46;x0++){const outN=on.filter(([x,y])=>!M.has(`${x0+x},${y0+y}`)).length;if(outN<=on.length*(id==='BHA'||id==='BOU'?0:CROP)){const dd=(x0+W/2-cx-0.5)**2+(y0+H/2-cy-0.5)**2+outN*0.5;if(!cand||dd<cand.dd)cand={x:x0,y:y0,dd}}}
   if(cand)best={g,x:cand.x,y:cand.y,W,H}}
  res[id]=best}
 return res},syms,jobs);
fs.writeFileSync('placed.json',JSON.stringify(out));for(const id in out)console.log(id,out[id]&&out[id].W+'x'+out[id].H);await b.close()})();
