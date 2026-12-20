(()=>{
'use strict';
const list={
 skin:['Fair','Peach','Tan','Amber','Brown','Deep'],
 eyes:['Classic','Round','Sleepy','Sharp'],
 brows:['Bold','Thin','Raised','Split'],
 paint:['None','Stripes','Stars','Lightning'],
 hair:['Curls','Buzz','Curtains','Quiff','Topknot','Mohawk','Side part','Ponytail','Afro','Bob','Waves','Bald','Braids','Mullet','Crop','Buns'],
 dye:['Gold','Platinum','Ginger','Auburn','Brown','Black','Silver','Pink'],
 beard:['None','Stubble','Moustache','Beard','Goatee'],
 kit:['Jersey','Track jacket','Hoodie','Suit','Stripes'],
 color:['Gold','Blue','Red','Violet','Mint','Orange','Pink','Teal'],
 scarf:['None','Striped','Solid'],
 hat:['None','Backwards cap','Beanie','Crown','Top hat','Bucket'],
 glasses:['None','Round','Shades','Square'],
 mood:['Cocky','Angry','Chill','Tactical','Troll','Emotional']
};
const tones = s=>s.split('|').map(v=>v.split(' ').map(c=>'#'+c));
const palette={
 skin:tones('ffdebf f7a888 fff0db|ffbf80 e98456 ffe0ad|ec9d5a bc5937 ffd18f|c77743 8d4130 f8b371|905033 542335 c78355|633329 381832 9d5940'),
 dye:tones('ffcc2c e18213 fff099|ffe8a6 d19a56 fffae1|f58427 bd421a ffca71|bb4028 7f1f22 f77842|78412d 492331 b77449|322436 1a101e 73556b|a6a4b8 686383 e9ebff|f557a9 a62d80 ffa2d5'),
 color:tones('ffbf17 d97513 fff589|429aff 2454c2 97dfff|ff5366 c81f46 ff9b91|b97aff 7132b2 e0bcff|30e7a7 078565 aaffdd|fa761f cf3c14 ffb765|fc70b3 b52870 ffbddb|04b8bb 066c83 8cf9f5')
};
const keys=Object.keys(list);
const valid=x=>!!x&&keys.every(k=>Number.isInteger(x[k])&&x[k]>=0&&x[k]<list[k].length);
const copy=x=>Object.fromEntries(keys.map(k=>[k,x[k]]));
const presets=[
 [1,0,3,1,0,0,0,1,0,1,0,0,0],
 [3,2,0,1,6,5,0,0,1,1,0,1,3],
 [0,0,0,0,0,2,3,4,2,1,2,0,1],
 [2,1,1,1,7,5,0,2,3,1,0,0,4],
 [4,3,2,0,4,3,0,3,4,0,0,3,2],
 [5,0,1,2,1,5,0,0,5,2,1,0,5],
 [0,1,1,3,2,7,0,2,6,0,0,0,5],
 [2,0,3,1,3,6,2,4,7,0,0,2,0]
].map(values=>Object.fromEntries(keys.map((k,i)=>[k,values[i]])));
const preset=i=>({...presets[(i|0)&7]});
const seat=i=>window.looks?.[i]||preset(i);
const baseCrest=window.crest;
window.crest=i=>baseCrest(seat(i).color);
window.ULTRA={list,palette,valid,preset,copy,keys};
window.portrait=(l,mood='idle',full=false)=>{
 if(!valid(l))l=preset(0);
 return '<svg class="pa-avatar" xmlns="http://www.w3.org/2000/svg" aria-hidden="true" viewBox="0 0 240 '+(full?315:240)+'" stroke-linecap="round" stroke-linejoin="round">'+
 ultraHair(l,true)+(full?ultraOutfit(l,mood,'legs'):'')+ultraOutfit(l,mood,'body')+
 ultraFace(l,mood)+ultraOutfit(l,mood,'front')+ultraHair(l,false)+ultraOutfit(l,mood,'hands')+'</svg>'
};
window.avatar=(i,mood='idle',full=false)=>window.portrait(seat(i),mood,full)
})();
