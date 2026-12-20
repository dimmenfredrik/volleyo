/* The locker room is a pure view. Values and labels come from the avatar catalogue. */
(()=>{
'use strict';
const tabs=['face','hair','kit','extras','mood'];
const icon=d=>'<svg aria-hidden="true" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round"><path d="'+d+'"/></svg>';
const lock=on=>icon('M5 10H19V21H5ZM12 14V17M8 10V7A4 4 0 0 1 16 7'+(on?'V10':''));
const dice=icon('M2 7L12 2L22 7V17L12 22L2 17ZM2 7L12 12L22 7M12 12V22M11.9 7H12M5 11H5.1M9 17H9.1M15 17H15.1M19 11H19.1M17 14H17.1');
const tick=icon('M4 13L10 19L21 5');
const close=icon('M5 5L19 19M5 19L19 5');
const chevron=forward=>icon(forward?'M9 5L16 12L9 19':'M15 5L8 12L15 19');
const button=(act,val,label,body,attrs='')=>'<button type="button" data-act="'+act+'" data-value="'+val+'" aria-label="'+esc(label)+'" title="'+esc(label)+'" '+attrs+'>'+body+'</button>';
const actions=['idle','win','lose','laugh','shock','sad','happy'];
const previewLabels=['Default','Win','Loss','Laugh','Shock','Sad','Happy'];
window.dress=(l,taken=[],tab='hair',locks=[],preview='idle',name='',page=Math.floor(l.hair/6))=>{
 const {list,palette}=window.ULTRA;
 const locked=locks.includes(tab);
 const image=(opt={},pose='idle')=>window.portrait({...l,...opt},pose);
 const heading=(title,extra='')=>'<div class="ul-heading"><span>'+title+'</span><i></i>'+extra+'</div>';
 function group(key,title,kind='chips',count=list[key].length,first=0,extra=''){
  const cols=kind==='tiles'?3:Math.min(count,list[key].length);
  let choices='';
  list[key].slice(first,first+count).forEach((label,j)=>{
   const i=j+first,active=l[key]===i,disabled=key==='color'&&taken.includes(i);
   const attrs='data-key="'+key+'" aria-pressed="'+active+'"'+(disabled?' disabled':'');
   let body;
   if(kind==='palette'){
    body='<i style="background:'+palette[key][i][0]+'">'+(disabled?close:active?tick:'')+'</i>';
   }else if(kind==='chips')body=esc(label);
   else{
    // Remove anything obscuring the particular feature being compared.
    const delta=key==='hair'?{hat:0}:key==='kit'?{scarf:0}:key==='beard'?{scarf:0}:{};
    body=image({...delta,[key]:i},key==='mood'?(preview==='lose'?'lose':'win'):'idle');
    if(key!=='hair')body+='<span>'+esc(label)+'</span>';
    if(active)body+='<i class="ul-check">'+tick+'</i>';
   }
   choices+=button('option',i,title+' · '+label+(disabled?' (taken)':''),body,attrs)
  });
  return '<section>'+heading(title,extra)+'<div class="ul-options ul-'+kind+'" role="group" aria-label="'+title+'" style="--cols:'+cols+'">'+choices+'</div></section>';
 }
 const pages=Math.ceil(list.hair.length/6),p=Math.max(0,Math.min(pages-1,page||0));
 const pager='<div class="ul-pager">'+button('stylePage',(p+pages-1)%pages,'Previous hairstyles',chevron(false))+'<span>'+(p+1)+' / '+pages+'</span>'+button('stylePage',(p+1)%pages,'More hairstyles',chevron(true))+'</div>';
 const body=({
  face:()=>group('skin','Skin tone','palette')+group('eyes','Eyes','mini')+group('brows','Brows')+group('paint','Face paint'),
  hair:()=>group('hair','Hairstyle','tiles',6,p*6,pager)+group('dye','Hair colour','palette'),
  kit:()=>group('kit','Outfit','mini')+group('color','Club colour','palette')+group('scarf','Scarf'),
  extras:()=>group('hat','Headwear','mini')+group('glasses','Glasses','mini')+group('beard','Facial hair'),
  mood:()=>group('mood','Personality','tiles')+'<div class="ul-hint">Preview a win or loss. Your personality only affects reactions.</div>'
 })[tab]();
 const nav=tabs.map(t=>button('tab',t,t,t+(locks.includes(t)?lock(true):''),'aria-pressed="'+(tab===t)+'"')).join('');
 const panelName=String(name||'Coach').trim().slice(0,12)||'Coach';
 return `<div class="ul-room">
   <div class="ul-left">
    <h2><i>Volleyo</i> Locker room</h2>
    <div class="ul-hero">${image({},preview)}</div>
    <div class="ul-name"><span>${esc(panelName)}</span></div>
    <div class="ul-reactions">${actions.slice(0,3).map((a,i)=>button('preview',a,previewLabels[i],image({},a)+'<span>'+previewLabels[i]+'</span>','aria-pressed="'+(a===preview)+'"')).join('')}</div>
   </div>
   <div class="ul-right">
    <div class="ul-tabs">${nav}${button('close','','Close locker room',close)}</div>
    <div class="ul-card">
     <div class="ul-editor ul-tab-${tab}">${body}</div>
     <div class="ul-actions">
      ${button('lock',tab,(locked?'Unlock ':'Lock ')+tab+' for random outfits',lock(locked)+(locked?'Locked':'Lock')+' '+tab,'aria-pressed="'+locked+'"')}
      ${button('random','','Random',dice+'Random')}
      ${button('saveLook','','Save look','Save look')}
     </div>
    </div>
   </div>
  </div>`;
};
})();
