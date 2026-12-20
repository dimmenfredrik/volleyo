/* The host assigns the colour. Shape and hat are independent of seat order. */
(()=>{
'use strict';
const baseAvatar=window.avatar,baseCrest=window.crest;
const kits=['Boot','Glove','Whistle','Cup','Ball','Cone','Shirt','Bottle'];
const colors=['Gold','Blue','Red','Violet','Mint','Orange','Pink','Teal'];
const caps=['No hat','Captain','Beanie','Crown','Top hat','Bucket'];
const main=['#ffbf17','#429aff','#ff5366','#b97aff','#30e7a7','#fa761f','#fc70b3','#04b8bb'];
const shade=['#d97513','#2454c2','#c81f46','#7132b2','#078565','#cf3c14','#b52870','#066c83'];
const origin=[
 ['#ffbe21','#e67917','#de7218','#ef7d12'],
 ['#499dff','#2052b8','#1e64cd','#409cff'],
 ['#f4434a','#be123d','#a92340','#bf1540','#f58a78'],
 ['#b473ff','#6833a0','#8542d9'],
 ['#54e3a5','#137f6e','#1ba07a'],
 ['#ff8431','#cd4525','#dd5628'],
 ['#ff7baf','#aa2f78','#dc3c8e'],
 ['#20caca','#007991','#079799']
];
const pos=[[48,28,.86,8],[49,22,1,-6],[59,29,.83,-8],[49,18,.91,-4],[50,19,1,6],[50,23,.71,7],[49,23,.83,-5],[50,23,.8,-7]];
const stroke='#1b1526',milk='#fff8e4';
const p=(d,f='none',w=3.5,s=stroke)=>'<path d="'+d+'" stroke="'+s+'" stroke-width="'+w+'" fill="'+f+'"/>';
const dot=(x,y,r,f,w=2)=>'<circle cx="'+x+'" cy="'+y+'" r="'+r+'" fill="'+f+'" stroke="'+stroke+'" stroke-width="'+w+'"/>';
const shine=d=>p(d,'none',2.4,milk);
const hat=(d,f,detail)=>p(d,f,8,milk)+p(d,f)+detail;
const head=[
 '',
 hat('M-29 -2Q-27 -25 -5 -26Q19 -28 24 -9Q34 -9 40 -4Q44 1 36 2L8 4L-29 1Z','#3054be',
 p('M-28 0L-25 -7L12 -11Q36 -12 40 -3L15 -1L8 4Z','#74bdff',2.7)+p('M-24 -9Q-19 -25 -5 -26Q-11 -20 -10 -10','#203478',2)+dot(-5,-27,3,'#ec385c')+p('M4 -24L7 -20L12 -20L9 -16L10 -12L5 -14L1 -12L2 -17L-1 -20L3 -20Z','#ffde3d',1.2)+shine('M15 -7L29 -7')),
 hat('M-28 -10Q-26 -28 -7 -29C-14 -39 -1 -43 4 -39Q11 -34 6 -29Q24 -28 27 -9L30 -6L30 1Q1 5 -30 1L-30 -8Z','#ed364e',
 dot(0,-34,6,milk,2.4)+p('M-25 -15Q1 -20 26 -15L27 -10H-26Z',milk,1.8)+p('M-30 -9Q0 -13 30 -9V1Q0 5 -30 1Z','#ff5765',3)+p('M-23 -7V-1M-15 -8V0M-7 -8V0M1 -8V0M22 -7V-1','none',2,'#ac1836')+p('M9 -8H19V1H9Z',milk,1.5)+shine('M-16 -21L-12 -23')),
 hat('M-25 0L-32 -25L-14 -15L-1 -32L13 -15L31 -25L25 1Q0 5 -25 0Z','#ffd037',
 p('M-27 -8Q0 -12 27 -8L25 1Q0 4 -25 1Z','#ee9426',2.5)+p('M0 -19L7 -10L0 -3L-7 -10Z','#ff375a',2.4)+dot(-30,-25,3,'#ffec85')+dot(0,-31,3,'#ffec85')+dot(30,-25,3,'#ffec85')+shine('M-25 -18L-23 -12M-20 -4H-11M11 -4H20')),
 hat('M-31 0Q-39 -8 -21 -7L-24 -33Q0 -38 24 -33L21 -7Q39 -8 31 0Q0 6 -31 0Z','#31254c',
 p('M-21 -15Q0 -9 21 -15L20 -6Q0 -2 -20 -6Z','#fe426c',2.5)+p('M-22 -32Q0 -26 22 -32','none',2.4,'#9178da')+shine('M-17 -27L-16 -19M-28 -3L-21 -2')+dot(11,-9,4,'#ffc333')),
 hat('M-23 -9L-19 -26Q0 -30 20 -26L24 -10L34 0Q21 7 0 4Q-22 8 -34 0Z','#36d6ad',
 p('M-23 -15Q0 -11 23 -15L24 -8Q0 -5 -23 -8Z','#186572',2.2)+p('M-24 -9Q0 -5 24 -9L34 0Q20 7 0 4Q-22 8 -34 0Z','#4cf3c2',2.5)+p('M-17 -6L-23 1M-6 -4L-8 2M8 -4L9 2M17 -6L23 1','none',2,'#20947b')+dot(6,-20,4,'#ffcd44')+shine('M-13 -21H-7'))
];
const safe=(v,n,def)=>Number.isInteger(v)&&v>=0&&v<n?v:def;
function clean(obj,i=0){
 return {type:safe(obj?.type,8,i),color:safe(obj?.color,8,i),hat:safe(obj?.hat,6,0)};
}
const seat=i=>clean(window.looks?.[i],(Number(i)|0)&7);
function face({type,color,hat},mood){
 const palette=origin[type];
 const svg=baseAvatar(type,mood).replace(/#[\da-f]{6}/gi,hex=>{
  const k=palette.indexOf(hex);
  if(k<0)return hex;
  if(k===0||hex==='#409cff')return main[color];
  if(hex==='#f58a78')return milk;
  return shade[color];
 });
 if(!hat)return svg;
 const [x,y,z,rot]=pos[type];
 const top=Math.max(0,Math.ceil([0,35,46,39,42,35][hat]*z-y));
 return svg.replace('0 0 100 100',(-top/2)+' '+(-top)+' '+(100+top)+' '+(100+top)).replace('</svg>','<g transform="translate('+x+' '+y+') rotate('+rot+') scale('+z+')">'+head[hat]+'</g></svg>');
}
window.avatar=(i,mood='idle')=>face(seat(i),mood);
window.crest=i=>{
 const c=seat(i).color;
 return baseCrest(c).replace(['#ffbf17','#429aff','#e73241','#a452ed','#30e7a7','#fa761f','#fc70b3','#04b8bb'][c],main[c]);
};
const capIcon=h=>h?'<svg viewBox="-42 -42 87 55" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">'+head[h]+'</svg>':'<svg viewBox="0 0 50 50" aria-hidden="true"><circle cx="25" cy="25" r="18" stroke="#dacff9" stroke-width="4" fill="none"/><path d="M12 12L38 38" stroke="#dacff9" stroke-width="4"/></svg>';
window.dress=(look,takenColorsArray=[])=>{
 const l=clean(look);
 function row(kind,title,labels,selected,art){
  const group=labels.map((label,i)=>{
   const busy=kind==='Color'&&takenColorsArray.includes(i);
   const name=label+(busy?' (taken)':'');
   return '<button type="button" aria-label="'+name+'" title="'+name+'" aria-pressed="'+(i===selected)+'" data-act="style'+kind+'" data-value="'+i+'"'+(busy?' disabled':'')+'>'+art(i)+'</button>';
  }).join('');
  return '<section class="kit-options kit-'+kind+'"><div>'+title+'<span>'+labels[selected]+'</span></div><div role="group" aria-label="'+title+'">'+group+'</div></section>';
 }
 return '<div class="kit-editor"><div class="kit-title"><div class="kit-hero" style="--kit:'+main[l.color]+'">'+face(l,'idle')+'</div><div><h2 class="big">Club mascot</h2><span>Make it yours</span></div></div>'+
 row('Type','Mascot',kits,l.type,i=>face({type:i,color:l.color,hat:0},'idle'))+
 row('Color','Club colour',colors,l.color,i=>'<i style="background:'+main[i]+'">'+(takenColorsArray.includes(i)?'×':i===l.color?'✓':'')+'</i>')+
 row('Hat','Headwear',caps,l.hat,capIcon)+'</div>';
};
})();
