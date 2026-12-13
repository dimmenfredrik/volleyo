const puppeteer=require('/tmp/t/node_modules/puppeteer-core');const fs=require('fs');
(async()=>{const b=await puppeteer.launch({executablePath:'/usr/bin/google-chrome',args:['--no-sandbox','--allow-file-access-from-files']});const p=await b.newPage();await p.goto('file:///tmp/b6/set.html');await p.waitForFunction("document.title==='done'",{timeout:60000});
const out=await p.evaluate(async()=>{const res={};for(const c of CL){const cv=await draw(c,48);const d=cv.getContext('2d').getImageData(0,0,48,48).data;const pal=[];let rows='';
 for(let i=0;i<d.length;i+=4){if(!d[i+3]){rows+='.';continue}const h='#'+[d[i],d[i+1],d[i+2]].map(v=>v.toString(16).padStart(2,'0')).join('');let k=pal.indexOf(h);if(k<0){pal.push(h);k=pal.length-1}rows+=k.toString(36)}
 res[c[0]==='HERO'?'HRO':c[0]]={pal,rows}}return res});
fs.writeFileSync('/tmp/b6/pennants.json',JSON.stringify(out));console.log(Object.keys(out).length,JSON.stringify(out).length);await b.close()})();
