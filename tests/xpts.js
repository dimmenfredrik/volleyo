const fs=require('fs');const h=fs.readFileSync(process.argv[2],'utf8');
let js=[...h.matchAll(/<script>([\s\S]*?)<\/script>/g)].map(m=>m[1]).join('\n');
const el={parentElement:{clientWidth:400},style:{},getBoundingClientRect(){},addEventListener(){},classList:{add(){}},children:[]};
global.document={getElementById:()=>el,querySelector:()=>null};global.localStorage={getItem:()=>null,setItem(){}};
global.setInterval=()=>0;global.setTimeout=()=>0;global.clearTimeout=()=>{};
js+=require('./autopens.js')+`;module.exports={Store};`;const m={exports:{}};new Function('module','require',js)(m,require);
const {Store}=m.exports;const D=Store.dispatch,s=Store.get();
const pmf=l=>{const r=[Math.exp(-l)];for(let k=1;k<=10;k++)r.push(r[k-1]*l/k);return r};
const xP=(x,y)=>{const A=pmf(x),B=pmf(y);let w=0,d=0;for(let i=0;i<=10;i++)for(let j=0;j<=10;j++){if(i>j)w+=A[i]*B[j];else if(i===j)d+=A[i]*B[j];}return 3*w+d};
let X=0,G=0,n=0,size=0,XG=0,GF=0;
for(let g=0;g<10;g++){D('RESET');D('CREATE_GAME',{humans:['A','B'],leagueId:'PL',bots:2,botStyle:'smart'});D('START_DRAFT');
 let k=0;while(s.phase==='draft'&&k++<5000){if(s.draft.stage==='awaitSpin')D('SPIN_REEL');else if(s.draft.stage==='spinning')D('REEL_LANDED',{now:0});else D('AUTO_PICK');}
 D('START_SEASON');let q=0;while(s.phase!=='final'&&q++<4000){if(s.phase==='season'){if(s.season.stage==='ready')D('START_CHUNK');else if(s.season.stage==='playing')D('SIM_WEEK');else D('CONTINUE');}else{const cn=s.dilemma.cupNight;if(cn&&cn.plan){s.managers.forEach(m=>D('CUP_PLAN',{mid:m.id,plan:'norm'}));D('CUP_KICKOFF');}D('DUEL_SEEN');D('CUP_SEEN');if(!s.dilemma.current)D('SHOW_DILEMMA',{now:0});else D('RESOLVE_DILEMMA',{key:s.dilemma.current.safe});}}
 for(const r of s.season.results){if(!r.xg)continue;for(const id of [r.home,r.away]){if(id.startsWith('c:'))continue;const h=r.home===id;const[x,y]=h?r.xg:[r.xg[1],r.xg[0]];const[gf,ga]=h?[r.hg,r.ag]:[r.ag,r.hg];X+=xP(x,y);XG+=x;GF+=gf;G+=gf>ga?3:gf===ga?1:0;n++;}}
 size=JSON.stringify(s).length;}
console.log({xg:(XG/n).toFixed(3),gf:(GF/n).toFixed(3),games:n,xPperGame:(X/n).toFixed(3),ptsPerGame:(G/n).toFixed(3),saveKB:Math.round(size/1024)});
