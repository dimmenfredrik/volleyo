/* Volleyo tabletop • original pixel tokens, 40x40 logical pixels. */
(()=>{
const ink='#201628', milk='#fff7dc', memo=new Map();
const seat=n=>(Number(n)|0)&7;
const colors=['#ffbf17','#429aff','#e73241','#a452ed','#30e7a7','#fa761f','#fc70b3','#04b8bb'];
const shade=(c,v)=>'#'+[1,3,5].map(a=>Math.min(255,Math.max(0,parseInt(c.slice(a,a+2),16)+v)).toString(16).padStart(2,'0')).join('');
function draw(key,cls,fn){
 if(memo.has(key))return memo.get(key);
 const n=40, p=Array.from({length:n},()=>Array(n).fill(null));
 const box=(x,y,w,h,c)=>{for(let j=Math.max(y,0);j<Math.min(y+h,n);j++)p[j].fill(c,Math.max(x,0),Math.min(n,x+w))};
 const oval=(x,y,w,h,c)=>{for(let j=-h;j<=h;j++){let d=Math.floor((w+.4)*Math.sqrt(1-(j/(h+.45))**2)); box(x-d,y+j,2*d+1,1,c)}};
 const line=(x,y,X,Y,c,w=1)=>{let d=Math.max(1,Math.abs(X-x),Math.abs(Y-y));for(let j=0;j<=d;j++)box(Math.round(x+(X-x)*j/d),Math.round(y+(Y-y)*j/d),w,w,c)};
 fn(box,oval,line);
 const b=p.map(a=>a.slice());
 for(let y=0;y<n;y++)for(let x=0;x<n;x++)if(!b[y][x]&&(b[y-1]?.[x]||b[y+1]?.[x]||b[y][x-1]||b[y][x+1]))p[y][x]=ink;
 const d={};
 for(let j=0;j<n;j++)for(let x=0;x<n;){let y=x,c=p[j][x];while(y<n&&p[j][y]===c)y++;if(c)d[c]=(d[c]||'')+'M'+x+' '+j+'h'+(y-x)+'v1H'+x+'Z';x=y}
 const result='<svg class="pa-'+cls+'" viewBox="0 0 40 40" shape-rendering="crispEdges" aria-hidden="true" xmlns="http://www.w3.org/2000/svg">'+Object.keys(d).map(c=>'<path fill="'+c+'" d="'+d[c]+'"/>').join('')+'</svg>';
 memo.set(key,result);return result
}
window.avatar=(i,mood='idle')=>{
 const k=seat(i), m=['idle','happy','sad','shock','laugh'].indexOf(mood);
 return draw('a'+k+m,'avatar',(r,o,l)=>{
 const c=colors[k],dark=shade(c,-67),bright=shade(c,53),h=['#a45424','#553338','#efae54','#de632a','#402845','#342b2f','#b74c51','#c6c8dc'][k],
 hs=shade(h,-37),hl=shade(h,50),f=['#ffcd93','#f3ab77','#ffdb9f','#ffc087','#a86040','#c87e52','#ffcbab','#e9a56c'][k],s=shade(f,-41);
 // scarf, winter jacket
 o(20,40,16,9,dark);o(19,40,14,9,c);l(8,35,6,38,bright,2);
 r(11,34,2,6,ink);r(27,34,2,6,ink);r(14,34,5,6,ink);r(15,34,3,5,c);
 r(15,37,3,2,milk);o(20,32,12,5,ink);o(20,32,11,4,dark);o(20,31,11,4,c);
 for(const x of [13,18,23,28])l(x,31,x-1,34,k?milk:ink,2);
 // hair back
 const curl=(x,y,b,a)=>{o(x,y,b,a,hs);o(x-1,y-1,b-1,a-1,h);r(x-2,y-a+1,3,1,hl)};
 if(k===1||k===6)curl(29,8,7,6);
 if(k===4||k===6)for(let x of [8,30]){curl(x,22,5,8);curl(x+1,29,5,5)}
 o(20,17,14,13,hs);o(20,15,13,11,h);
 // face
 for(let x of [7,33]){o(x,22,3,3,ink);o(x,22,2,2,f);r(x-1,22,2,2,s)}
 o(20,22,12,11,ink);o(20,22,11,10,s);o(19,22,10,9,f);
 for(let x of [13,27]){r(x-2,24,4,2,k===4?'#933e35':'#f8846d')}
 r(19,24,2,1,s);
 // hair styles
 if(k===0||k===4){
   for(let [x,y] of [[9,12],[13,8],[20,7],[26,8],[30,11],[31,15],[9,16],[15,13],[22,12],[28,11]])curl(x,y,4,4)
 }else if(k===2){
  r(8,13,24,3,h);r(10,16,3,3,h);r(21,15,3,3,h);
  o(20,9,13,8,ink);o(20,9,12,7,'#493c53');o(18,9,10,6,'#605575');
  for(let x=12;x<=28;x+=4)l(x,6,x-1,11,'#48384e');
  r(5,11,30,6,ink);r(6,12,28,4,'#47394f');for(let x=7;x<=32;x+=3)r(x,12,1,3,'#766687');
  r(25,12,5,4,c);r(26,13,3,1,milk)
 }else if(k===5){
  o(20,11,13,8,ink);o(20,11,12,7,c);o(17,11,8,7,bright);r(18,9,5,5,milk);r(19,10,3,3,c);r(3,13,30,4,ink);r(4,14,27,2,dark);r(5,14,17,1,c)
 }else{
   for(let a=0;a<8;a++){l(10+a,15-a,20+a,7,h,3);l(21+a,8+a,31,13+a,h,2)}
   l(10,14,19,8,hl,2);l(21,7,27,9,hl);
   if(k===3||k===7){for(let x of [10,16,22,28]){l(x,9,x-3,4,h,3);l(x,10,x-3,14,h,4);r(x,9,3,1,hl)}}
   if(k===1||k===6){r(29,8,4,2,c);l(10,13,8,19,h,2);l(14,14,24,9,h,2)}
 }
 // expressive eyes and brows
 for(let x of [14,26]){
  let a=x===14?1:-1;
  l(x-2*a,m===3?15:18,x+2*a,m===2?16:17,hs);
  if(m===1||m===4){l(x-2,21,x,19,ink,2);l(x,19,x+2,21,ink,2)}
  else if(m===3){o(x,21,3,3,milk);o(x,21,1,2,ink)}
  else {r(x-1,19,3,4,ink);r(x-1,19,1,1,milk);if(m===2)r(x-1,23,2,4,'#81d7ff')}
 }
 if(k===7){for(let x of [10,22]){r(x,18,9,1,ink);r(x,23,9,1,ink);r(x,19,1,4,ink);r(x+8,19,1,4,ink)}r(19,20,3,1,ink)}
 if(m===1||m===4){o(20,27,m===4?5:4,3,ink);r(15,24,11,2,f);r(16,25,9,1,milk);o(20,29,2,1,'#fa6260')}
 else if(m===3)o(20,28,2,2,ink);
 else if(m===2){r(18,27,5,1,ink);r(17,28,1,1,ink);r(23,28,1,1,ink)}
 else {r(18,28,5,1,ink);r(17,27,1,1,ink);r(23,27,1,1,ink)}
 });
};
window.crest=i=>{
 const k=seat(i), c=colors[k];
 return draw('c'+k,'crest',(r,o,l)=>{
 for(let y=0;y<35;y++){
  let w=Math.min(16,10+y*2,Math.round(Math.sqrt((35-y)*16)));
  r(20-w,y+2,w*2+1,1,y<31?milk:'#d1a877');
  if(y>1&&y<32){let d=Math.min(w-2,Math.ceil(Math.sqrt((32-y)*14)));r(20-d,y+2,d*2+1,1,shade(c,-55));if(y>3&&y<30)r(21-d,y+2,d*2-2,1,c)}
 }
 let fg=k===0||k===4?ink:milk;
 if(k===0){ // lion
 o(20,18,10,9,fg);r(12,10,4,5,fg);r(25,10,4,5,fg);l(16,22,20,28,fg,2);l(24,22,20,28,fg,2);
 for(let x of [15,23])r(x,16,3,2,c);r(19,19,3,2,c);r(17,22,7,1,c)
 }else if(k===1){for(let y of [11,17,23])for(let x=9;x<=30;x++)r(x,y+Math.round(1.5*Math.sin(x*.51)),1,3,fg)}
 else if(k===2){
 for(let y=0;y<11;y++){r(10+y,16+y,21-2*y,1,fg);if(y<6){r(11,10+y,y+1,1,fg);r(29-y,10+y,y+1,1,fg)}}
 l(14,18,17,20,c,2);l(24,18,21,20,c,2);r(19,24,3,2,ink)
 }else if(k===3){for(let y=0;y<10;y++){r(19-y,8+y,10,1,fg)}r(11,17,18,3,fg);for(let y=0;y<10;y++)r(19-Math.floor(y*.4),20+y,10-y,1,fg)}
 else if(k===4){l(20,10,11,22,fg,3);l(20,10,28,22,fg,3);r(12,22,17,3,fg)}
 else if(k===5){for(let x=11;x<=27;x+=8)l(x,13,x+(20-x)/4,22,fg,3);r(13,19,17,4,fg);r(14,24,15,2,fg)}
 else if(k===6){for(let x of [16,24])o(x,15,5,5,fg);for(let y=0;y<10;y++)r(11+y,17+y,19-y*2,1,fg)}
 else {o(20,18,9,9,fg);o(20,18,6,6,c);r(18,9,5,19,fg);r(11,16,19,5,fg)}
 });
};
window.jersey=p=>{
 let club=String(p?.club||'');
 let pair=typeof DB!=='undefined'?DB.clubs?.[club]?.colors:null;
 if(!Array.isArray(pair)||!pair.slice(0,2).every(c=>/^#[0-9a-f]{6}$/i.test(c))||pair.length<2){club='';pair=['#518dff','#ffffff']}
 if(club==='TOT')pair=[pair[1],pair[0]];
 const [a,b]=pair;
 return draw('j'+a+b+club,'jersey',(r,o,l)=>{
 let stripes=['NEW','BRE','BHA','SUN','BOU','CRY'].includes(club);
 for(let y=5;y<=35;y++){
  let d=Math.min(17,8+Math.floor((y-5)*2),12+Math.floor((y-5)*.65));
  for(let x=20-d;x<=20+d;x++){
    const w=Math.abs(x-20),arm=w>9;
    let slope=y+Math.floor((w-10)*.55);
    if(arm&&slope>21)continue;
    let color=(arm?(['ARS','AVL'].includes(club)||slope>=19):stripes&&Math.floor((x-10)/4)%2===0)?b:a;
    let lum=y<=7?25:w===9?-53:w===8&&y>12?-27:arm&&slope>19?-34:arm&&w===d?32:arm&&w===10?-46:y===35?-52:y===34?12:x===14&&y<29?23:x>24&&y>22?-18:0;
    r(x,y,1,1,shade(color,lum))
  }
 }
 o(20,5,6,5,b);o(20,5,5,4,ink);r(16,3,9,2,ink);
 for(let q=0;q<3;q++)r(15+q,0,11-2*q,3+q,null);
 l(10,8,13,7,b);l(27,7,30,8,b);
 r(23,13,4,4,ink);r(23,13,4,3,milk);r(24,16,2,1,milk);r(24,14,2,2,'#ffc730');
 r(14,14,3,1,b);r(17,13,1,1,b);
 l(12,29,16,33,shade(a,-27));l(26,28,28,26,shade(a,-24))
 });
};
})();
