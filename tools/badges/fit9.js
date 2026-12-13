// Re-rasterise each symbol at K× the size/offset found by fit.js (placed.json) -> placed9.json
const puppeteer=require('/tmp/t/node_modules/puppeteer-core');const fs=require('fs');const syms=require('./syms.js');const placed=JSON.parse(fs.readFileSync('placed.json'));const {DEF}=require('./frame7.js');const K=+process.argv[2]||2;
(async()=>{const b=await puppeteer.launch({executablePath:'/usr/bin/google-chrome',args:['--no-sandbox']});const p=await b.newPage();
const jobs={};for(const id in placed)if(placed[id])jobs[id]={sym:DEF[id][3],...placed[id],g:undefined};
const out=await p.evaluate(async(syms,jobs,K)=>{
 const img=async(svg,W,H)=>{const i=new Image();i.src='data:image/svg+xml,'+encodeURIComponent(svg);await i.decode();const c=document.createElement('canvas');c.width=W;c.height=H;const x=c.getContext('2d');x.drawImage(i,0,0,W,H);return x.getImageData(0,0,W,H).data};
 const res={};for(const id in jobs){const {sym,W,H,x,y}=jobs[id];
  const d0=await img(`<svg xmlns="http://www.w3.org/2000/svg" width="400" height="340" viewBox="0 0 200 170">${syms[sym].m}</svg>`,400,340);let x0=400,y0=340,x1=0,y1=0;for(let yy=0;yy<340;yy++)for(let xx=0;xx<400;xx++)if(d0[(yy*400+xx)*4+3]>40){x0=Math.min(x0,xx);x1=Math.max(x1,xx);y0=Math.min(y0,yy);y1=Math.max(y1,yy)}
  const vb=`${x0/2} ${y0/2} ${(x1-x0+1)/2} ${(y1-y0+1)/2}`,W2=W*K,H2=H*K;
  const L=async s=>s?await img(`<svg xmlns="http://www.w3.org/2000/svg" width="${W2}" height="${H2}" viewBox="${vb}" preserveAspectRatio="none">${s}</svg>`,W2,H2):null;
  const m=await L(syms[sym].m),d=await L(syms[sym].d),s=await L(syms[sym].s);const g=[];for(let yy=0;yy<H2;yy++){let r='';for(let xx=0;xx<W2;xx++){const i=(yy*W2+xx)*4+3;r+=m[i]>110?(d&&d[i]>110?'x':s&&s[i]>110?'s':'#'):'.'}g.push(r)}
  res[id]={g,x:(x+1)*K,y:(y+1)*K}}return res},syms,jobs,K);
fs.writeFileSync(`placed${K}.json`,JSON.stringify(out));await b.close()})();
