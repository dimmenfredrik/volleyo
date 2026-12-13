const fs=require('fs');const h=fs.readFileSync(process.argv[2],'utf8');
let js=[...h.matchAll(/<script>([\s\S]*?)<\/script>/g)].map(m=>m[1]).join('\n');
const el={parentElement:{clientWidth:400},style:{},getBoundingClientRect(){},addEventListener(){},classList:{add(){}},children:[]};
global.document={getElementById:()=>el,querySelector:()=>null};global.localStorage={getItem:()=>null,setItem(){}};
global.setInterval=()=>0;global.setTimeout=()=>0;global.clearTimeout=()=>{};
js+=`;module.exports={eventSeconds};`;const m={exports:{}};new Function('module','require',js)(m,require);
const out=[];for(let n=1;n<=8;n++){const s={managers:Array.from({length:n},()=>({isBot:false})).concat([{isBot:true}])};out.push(`${n}: valg ${m.exports.eventSeconds(s,false)} s, gave/uflaks ${m.exports.eventSeconds(s,true)} s`);}console.log(out.join('\n'));
