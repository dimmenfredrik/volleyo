/* Ultras — hand-inked facial layers on the common 240 × 240 portrait grid. */
(()=>{
'use strict';
const ink='#1a101e',ivory='#fff6d8';
const path=(d,f=ink,w=0,s=ink)=>'<path d="'+d+'" fill="'+f+'"'+(w?' stroke="'+s+'" stroke-width="'+w+'"':'')+'/>';
const line=(d,w=5,s=ink)=>path(d,'none',w,s);
const dot=(x,y,r,f=ink)=>'<circle cx="'+x+'" cy="'+y+'" r="'+r+'" fill="'+f+'"/>';
const mirror=s=>'<g transform="translate(240 0) scale(-1 1)">'+s+'</g>';
const pair=s=>s+mirror(s);
const glaze=(s,o)=>'<g opacity="'+o+'">'+s+'</g>';
const ears='M52 112Q33 88 21 112C10 134 39 157 55 138';
const cheek='M120 36C73 36 42 57 43 101L44 124C45 158 70 174 120 174C170 174 195 158 196 124L197 101C198 57 167 36 120 36Z';
function head(s,d){
 const ear=path(ears,s,5)+path('M21 115Q26 98 43 106Q29 107 21 121Z',ivory)+path('M25 131Q34 138 43 129L46 141Q31 145 25 131Z',d)+path('M28 125Q31 111 42 119L41 124Q35 121 28 125');
 return pair(ear)+path(cheek,s)+path('M44 97Q51 56 105 53Q161 51 174 71L182 111L188 104L194 107Q195 41 120 36Q47 37 44 97Z',d)+
 path('M45 125Q49 175 122 174Q196 174 196 116Q176 162 122 163Q53 164 45 125Z',d)+
 line(cheek,5.5)+glaze(line('M48 113Q46 134 58 146',3,ivory),.72)
}
const drop=path('M84 114Q72 117 67 130C57 156 85 155 81 137Q78 126 86 120Z','#3cb7ef',3)+path('M79 122Q72 125 70 137Q70 146 74 144Q77 143 76 139Q75 130 79 122Z','#eeffff');
const chuckle=path('M54 103Q33 96 30 88Q27 77 40 81Q49 84 54 103Z','#55ceff',3)+dot(37,87,3,ivory);
function beard(style,[base,low,lit]){
 if(!style)return '';
 if(style===1)return pair(glaze(line('M56 142l-1 5m7-3l1 7m6-4l1 8m6-5l1 8m5-5l1 7m6-4l1 6m5-4v7m6-4v5m6-4v5m6-4v4',2.4,ink),.55));
 if(style===2)return path('M120 123C106 113 95 138 77 128C81 145 109 142 120 132C131 142 159 145 163 128C145 138 134 113 120 123Z',base,3.8)+pair(path('M85 133Q99 137 113 125Q102 139 85 133',low));
 if(style===4)return path('M92 154L100 159L99 154Q120 161 141 154L140 159L148 154Q145 173 132 179L131 174L120 184L109 174L108 179Q95 173 92 154Z',base,4)+path('M134 160L128 172L128 166L120 179L113 166L113 172L105 160Z',low);
 const shape='M44 118L54 134L58 128Q62 142 74 144Q85 119 120 118Q155 119 166 144Q178 142 182 128L186 134L196 118Q199 140 210 151L196 149Q200 159 209 164Q194 169 184 163Q183 174 189 179L169 175L170 185L146 179L147 190L126 185L119 193L100 182L96 189L76 174L70 181L61 166Q55 172 42 167Q49 161 48 154L32 157Q42 145 44 118Z';
 return path(shape,base,5)+path('M47 135L66 159L63 150L89 168L86 161L111 172L108 165L129 178L140 166L151 172L154 162L173 167L172 151L197 159L184 146L198 151Q200 158 204 162L181 159L183 175L166 172L167 181L142 175L143 186L125 182L119 189L99 178L95 185L75 170L70 177L61 161L47 166L52 150L40 153Z',low)+pair(path('M62 145L70 151L67 143Z M85 137Q97 125 111 126L103 122Q91 124 85 137',lit)+line('M80 154l-2 4M96 143l-3 6',2.2));
}
function paint(style,[base,low]){
 const white=ivory;
 if(!style)return '';
 if(style===1)return pair(path('M52 125L74 124L75 132L54 133Z',base)+path('M54 133L75 132L76 139L58 141Z',base==='#ffbf17'?ink:white));
 if(style===2)return pair(path('M62 119L67 127L77 126L71 134L74 143L65 139L57 144L58 134L51 129L60 127Z',base,1.8,white));
 return pair(path('M48 120L70 119L63 130L76 129L54 151L59 137L48 138L55 127Z',base,1.7,white));
}
function lenses(type){
 if(!type)return '';
 const rim=type===1?'M66 110a23 23 0 1 0 46 0a23 23 0 1 0-46 0Z':'M67 93Q87 90 110 94L111 113Q111 127 96 128L80 128Q64 127 64 111L64 99Q64 94 67 93Z';
 const tint=type===2?path(rim,'#352844')+path('M69 94L83 94L67 111L67 102Z M90 94L99 94L72 123L68 118Z','#675982'):glaze(path(rim,'#fff6d8'),.09);
 return line('M111 107Q120 100 129 107',5)+pair(line('M46 104L64 107',5)+tint+line(rim,4.7)+line(type===1?'M71 105Q73 97 82 94':'M70 98L80 97',2.5,ivory));
}
function eyes(style,m){
 const sleepy=path('M71 105Q72 124 89 124Q106 124 106 105Z',ivory,3)+line('M65 105H107',5);
 const happy=pair(line('M72 111Q86 91 102 110',7));
 switch(m){
 case 'happy':case 'laugh':case 'joy':return happy;
 case 'sad':return pair(line('M70 112Q80 102 102 114L83 115',5));
 case 'shock':return pair(dot(89,107,18,ivory)+line('M71 107a18 18 0 1 0 36 0a18 18 0 1 0-36 0Z',3)+dot(90,108,5));
 case 'angry':case 'roar':return pair(line('M73 100L102 110L74 116',7));
 case 'coffee':return pair(sleepy)+dot(97,111,6)+dot(160,111,6);
 case 'smug':case 'squint':return pair(path('M68 100L105 105L105 109L98 108Q98 123 90 121Q83 120 84 106L68 104Z'));
 case 'confused':return dot(89,109,6)+line('M150 103v11',12);
 }
 return pair([line('M90 100v15',12),dot(90,109,10)+dot(87,105,3,ivory),sleepy+dot(90,111,6),path('M69 97L104 106L103 110L98 109Q98 123 89 121Q83 120 84 106L69 101Z')][style]);
}
function brows(style,m){
 let y=0,tilt=6;
 if(['shock','sad','confused','joy'].includes(m)){y=-4;tilt=-13}
 if(['happy','laugh'].includes(m)){y=-5;tilt=0}
 if(['roar','angry','squint'].includes(m)){tilt=17;y=2}
 if(m==='coffee'){tilt=0;y=3}
 const thickness=style===1?4:9;
 const shape=style===3?'M69 -4H79V5H69Z M82 -4H107V5H82Z':style===2?'M68 4Q81 -12 107 -3L106 5Q83 -1 68 9Z':'M69 -4H107V'+(thickness-4)+'H69Z';
 function brow(rev){
  let raised=rev&&(m==='idle'||m==='smug'||m==='confused'||style===2);
  return '<g transform="translate(0 '+(84+y-(raised?4:0))+') rotate('+(raised?tilt+13:tilt)+' 88 0)">'+path(shape)+'</g>';
 }
 return brow(false)+mirror(brow(true));
}
function mouth(m){
 if(m==='coffee'||m==='squint')return line('M108 143L131 141',5);
 if(m==='confused')return line('M109 145Q119 136 136 143',5);
 if(m==='shock')return dot(120,143,12);
 if(m==='smug')return path('M91 134Q122 138 150 126Q147 151 126 155Q105 159 91 134Z',ivory,5);
 if(m==='idle')return line('M104 139Q123 148 140 133',5);
 if(m==='happy')return path('M93 134H147Q142 156 120 156Q99 156 93 134Z',ivory,5);
 const yell=m==='angry'||m==='roar'||m==='sad';
 return path(yell?'M99 143Q102 120 120 120Q138 120 141 143Q142 162 120 162Q98 162 99 143':'M92 127Q121 121 148 127Q144 161 120 161Q98 161 92 127',ink,3)
 +path('M108 125H132L131 132H109Z',ivory)+path('M106 154Q119 135 134 154Q121 164 106 154','#ed6263');
}
window.ultraFace=(l,m)=>{
 const {skin,dye,color}=ULTRA.palette;
 if(m==='win')m=['smug','roar','coffee','smug','laugh','joy'][l.mood];
 if(m==='lose')m=['confused','angry','coffee','squint','laugh','sad'][l.mood];
 const smile=mouth(m);
 return head(...skin[l.skin])+paint(l.paint,color[l.color])+beard(l.beard,dye[l.dye])+eyes(l.eyes,m)+brows(l.brows,m)+
 (l.beard===2?'<g transform="translate(30 45) scale(.75)">'+smile+'</g>':smile)+lenses(l.glasses)+
 (m==='sad'||m==='joy'?pair(drop):m==='laugh'?chuckle:'');
}
})();
