const puppeteer=require('/tmp/t/node_modules/puppeteer-core');const syms=require('./syms.js');const fs=require('fs');
(async()=>{const b=await puppeteer.launch({executablePath:'/usr/bin/google-chrome',args:['--no-sandbox']});const p=await b.newPage();
const out=await p.evaluate(async(syms)=>{const W=26,H=21,res={};
 const grid=async(inner)=>{const svg=`<svg xmlns="http://www.w3.org/2000/svg" width="${W}" height="${H}" viewBox="0 0 200 170">${inner}</svg>`;const img=new Image();img.src='data:image/svg+xml,'+encodeURIComponent(svg);await img.decode();const c=document.createElement('canvas');c.width=W;c.height=H;const x=c.getContext('2d');x.drawImage(img,0,0);const d=x.getImageData(0,0,W,H).data;const g=[];for(let y=0;y<H;y++){let r='';for(let i=0;i<W;i++)r+=d[(y*W+i)*4+3]>110?'1':'0';g.push(r)}return g};
 for(const k in syms){const m=await grid(syms[k].m),d=syms[k].d?await grid(syms[k].d):null,s=syms[k].s?await grid(syms[k].s):null;res[k]=m.map((r,y)=>[...r].map((c,i)=>c!=='1'?'.':d&&d[y][i]==='1'?'x':s&&s[y][i]==='1'?'s':'#').join(''))}
 return res},syms);
fs.writeFileSync('grids.json',JSON.stringify(out));for(const k in out)console.log(k+'\n'+out[k].join('\n'));await b.close()})();
