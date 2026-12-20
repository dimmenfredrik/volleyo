/* Terrace tailoring. Each layer shares the face artist's 240-unit canvas. */
(()=>{
'use strict';
const I='#1a101e',W='#fff5d8',N='#2b202e';
const p=(d,f=I,w=0,c=I)=>'<path d="'+d+'" fill="'+f+'"'+(w?' stroke="'+c+'" stroke-width="'+w+'"':'')+'/>';
const line=(d,w=4,c=I)=>p(d,'none',w,c);
const disk=(x,y,r,f,w=0)=>'<circle cx="'+x+'" cy="'+y+'" r="'+r+'" fill="'+f+'" stroke="'+I+'" stroke-width="'+w+'"/>';
const g=(s,tx='')=>'<g transform="'+tx+'" stroke-linejoin="round" stroke-linecap="round">'+s+'</g>';
const flip=s=>g(s,'translate(240 0) scale(-1 1)');
const pair=s=>s+flip(s);
const shadow=(d,a=.23)=>'<g opacity="'+a+'">'+p(d)+'</g>';
const shield=(f,t)=>p('M-12 -11Q0 -15 12 -11L11 2Q10 10 0 15Q-10 10 -11 2Z',f,3.8)+p('M-6 -7H6V-3H2V8L0 10L-2 8V-3H-6Z',t);
const spark=p('M5 86L11 80L20 95ZM17 72L25 69L27 88Z','#ffde64',2.5);
function legs(c){
 const leg=p('M76 236L72 286L108 289L117 246Z',W,5)+line('M75 269L108 273',5,c)+p('M69 281Q90 270 109 282L111 301Q98 308 58 305C42 302 51 285 69 281Z',c,5)+p('M52 295Q65 276 91 284L80 285Q66 286 62 296Z',W)+line('M69 282L77 289M81 280L88 286M54 301L108 298',3.3)+p('M63 226H120V248L115 262L65 258Z',N,4)+p('M66 239L73 236V256H67Z',c);
 return pair(leg)+p('M113 244H127L121 251H119Z',N);
}
function tailor(l,mood,layer){
 const [c,d,h]=ULTRA.palette.color[l.color], [s,b,k]=ULTRA.palette.skin[l.skin];
 if(layer==='legs')return g(legs(c));
 const kit=l.kit, contrast=l.color===0?N:W;
 const suit=kit===3, jacket=kit===1, hoodie=kit===2;
 const base=suit?'#433857':jacket?N:c, edge=suit?N:jacket?I:d;
 const win=mood==='win',pose=!(win||mood==='lose')?'none':[
  win?'point':'rant',win?'punch':'rant','sip','plan',win?'point':'giggle',win?'punch':'rant'
 ][l.mood];
 if(layer==='body'){
  const arm=p('M88 173Q38 169 26 218Q20 246 58 234L88 206Z',base,5)
   +line('M37 213Q47 185 73 183',6,jacket?c:W)
   +p('M31 208Q52 198 65 229L60 234Q13 250 31 208Z',suit||hoodie||jacket?edge:s,4.7)
   +shadow('M27 218Q28 238 63 222L56 234Q21 244 27 218');
  let art=(['punch','rant','point','plan'].includes(pose)?'':arm)+(['punch','rant','plan','sip','giggle'].includes(pose)?'':flip(arm));
  const top='M59 234L61 204Q61 172 120 153Q179 171 179 204L181 234Q126 242 59 234Z';
  art+=p(top,base,5);
  if(kit===4)art+=pair(p('M69 188L86 178L84 235L67 233Z M98 171L110 166L110 237H96Z',W));
  art+=shadow('M63 200L72 202L71 226Q130 238 168 208L175 184L178 232Q112 242 62 232Z')+line(top,5);
  if(jacket){
   art+=pair(p('M73 174L56 143L115 164L120 203Z',base,5)+line('M65 148L76 171L118 198',4,c)+p('M71 184Q55 196 62 227L68 222Q63 199 83 180Z',c))+line('M120 200V236',4,W)+p('M115 206H125V216H115Z',c,3);
  }else if(hoodie){
   art+=pair(p('M120 197Q44 182 47 154C49 133 102 161 120 167',c,5)+p('M55 158L119 185L118 192Q84 185 55 158Z',d)+line('M106 189L100 218',5,W)+disk(106,193,3,I));
   art+=p('M84 232L96 220H143L156 233Z',d)+line('M87 228L96 220H143L152 228',3);
  }else if(suit){
   art+=p('M85 164H155L120 232Z',W,5)+p('M110 176H130L125 184L132 211L120 230L109 211L115 184Z',c,3)+pair(p('M87 163L66 180L81 184L71 193L120 233Z',N,4))+disk(120,233,3,W);
  }else art+=p('M81 168L120 193L159 168L151 161H89Z',W,4)+p('M93 164L120 182L148 164Z',b,4);
  return g(art+g(shield(jacket?c:contrast,jacket?I:c),'translate(153 214) scale(.91)'));
 }
 if(layer==='front'){
  if(!l.scarf)return '';
  const wool='M65 155Q117 179 176 155C198 148 201 185 184 187Q120 212 56 184C40 178 46 145 65 155Z';
  let scarf=p('M84 182L116 188L103 237L65 233Z',c,5)+line('M67 229L105 234',4,contrast)+line('M79 204L105 210',12,l.scarf===1?contrast:d);
  scarf+=p(wool,c);
  if(l.scarf===1)scarf+=p('M59 155Q45 173 62 186L83 193Q70 172 85 162Z M105 167Q96 186 107 198L133 198Q125 183 131 166Z M151 163Q161 173 154 195L177 188Q183 172 173 156Z',contrast);
  return g(scarf+shadow('M49 172Q116 199 194 171L183 187Q122 212 56 184Z')+line(wool,5)+line('M51 165Q53 158 61 159',4,W));
 }
 if(layer!=='hands'||pose==='none')return '';
 // Flexible sleeve construction. The outline follows the elbow centreline.
 const sleeve=(a,stripe)=>line(a,41)+line(a,31,base)+line(stripe,5,suit?edge:jacket?c:W);
 const palm=(x,y,r=17)=>disk(x,y,r,s,5)+p('M'+(x-r+3)+' '+(y+2)+'q4 10 '+(2*r-6)+' -1q-3 13 -14 13q-9 0 -'+(r-3)+' -12Z',b)+line('M'+(x-r*.6)+' '+(y-r*.4)+'q3 -6 10 -5',3,k);
 const fist=(x,y)=>g(p('M-16 7Q-19 0 -15 -10C-13 -16 -4 -21 7 -17C17 -14 20 -4 16 6Q14 17 2 17Q-13 18 -16 7Z',s,5)+p('M-13 4Q-4 16 14 -1Q13 16 1 14Q-11 13 -13 4',b)+line('M15 0Q1 -10 1 1L4 5',3.4)+line('M-10 -8Q-6 -14 2 -13',3,k),'translate('+x+' '+y+')');
 if(pose==='point')return g(sleeve('M57 202Q27 235 58 188','M38 207L49 193')+
  p('M44 193Q42 179 58 165C68 157 76 162 71 171L90 174C102 179 97 190 85 189L78 189Q79 202 63 205Q48 206 44 193Z',s,5)+p('M47 186Q56 207 76 190Q74 204 60 202Q47 200 47 186',b)+line('M52 180L62 168M77 177L88 178',3,k)+line('M73 188L79 189',3));
 if(pose==='punch'||pose==='rant'){
  const rage=pose==='rant';
  const arm=sleeve(rage?'M65 203Q12 194 36 141':'M65 205Q17 191 24 145',rage?'M28 178L29 155':'M16 169L16 150')
   +line(rage?'M19 150L49 159':'M8 152L39 156',7)+line(rage?'M22 150L46 158':'M10 152L37 156',4,contrast)
   +fist(rage?43:23,rage?127:130);
  return g(pair(arm+spark));
 }
 if(pose==='giggle')return flip(g(sleeve('M55 206Q27 234 76 174','M43 213L67 181')+p('M64 168Q76 140 89 139C98 138 110 155 108 164Q106 179 83 185Q67 181 64 168Z',s,5)+line('M74 163L86 147',4,k)));
 if(pose==='sip')return g(flip(sleeve('M63 203Q18 226 41 175','M35 204L34 188'))+
   p('M176 154C215 135 214 201 182 184L178 176C198 187 207 154 177 164Z',W,4)+
   p('M133 143L187 148L179 189Q159 196 137 185Z',W,5)+p('M139 176Q166 189 181 174L178 187Q161 194 139 183Z','#d4b68f')+g(shield(c,W),'translate(159 167) rotate(5) scale(.78)')+fist(203,171)+
   p('M173 138C201 123 161 120 188 101C181 118 210 128 173 138',W));
 return g(pair(sleeve('M63 205L49 218','M56 207L50 214'))+
  g(p('M68 165H172V235H68Z',W,5)+p('M96 167H144V177H96Z M110 167V160H130V167Z','#afb1c0',4)+line('M88 184L97 193M97 184L88 193M139 214L148 223M148 214L139 223M110 221Q147 208 137 186L131 199M137 186L147 195',3)+disk(103,222,6,c,3)+disk(152,191,5,d,3),'rotate(-4 120 201)')+pair(palm(67,211,16)));
}
window.ultraOutfit=tailor;
})();
