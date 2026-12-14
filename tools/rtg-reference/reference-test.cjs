// Run with Node from any folder. Only loads the bundled offline reference.
const fs=require('node:fs'), vm=require('node:vm'), assert=require('node:assert/strict')
const html=fs.readFileSync(__dirname+'/Volleyo-Academy-v0.2.html','utf8')
const dom={getElementById:()=>({showModal(){},close(){},addEventListener(){}})}
const ctx=vm.createContext({document:dom,assert,console})
vm.runInContext(html.split('<script>')[1].split('</script>')[0]+`
const eq=assert.equal
function checkDeck(){
 const ids=[...S.hand,...S.pile,...S.bin,...S.cut]
 eq(ids.sort((a,b)=>a-b).join(),all().join())
}
eq(S.hand.join(),'9,6,10,0,7')
play(10);play(0);play(6);end()
eq(S.us,1);eq(S.home,16);eq(S.energy,3);eq(S.block,0);eq(S.hp,60)
start(false);eq(type(10),0)
start(true,0);eq(val(0),9)
start(true,-1,[0,7]);eq(S.hp,42);checkDeck()
start();play(10);end();eq(S.double,true);eq(S.home,11)
start();S.energy=0;play(9);eq(S.hand.length,5);eq(S.energy,0)
start();S.turn=2;S.away=12;end();eq(S.away,14)
start();S.home=5;end();eq(S.them,1);eq(S.hp,54);eq(S.home,16)
start();S.us=3;S.them=1;S.away=1;play(0);eq(S.mercy,'')
function firstOffer(){
 start()
 for(const i of [10,0,9,2,-1,3,1,4,-1,10,4,9,8,-1,3,0,1]){
 if(i<0)end();else{assert(S.hand.includes(i));play(i)}
 checkDeck()
 }
 eq(S.mercy,'offer');eq(S.turn,3);eq(S.us,4);eq(S.them,0)
}
firstOffer();const held=JSON.stringify(S);end();eq(JSON.stringify(S),held)
resolveMercy(true);resolveMercy(true);eq(S.history.length,1);eq(S.wins,1)
firstOffer();resolveMercy(false);end()
S.away=1;S.hand=[0,1];S.energy=2;const old=S.hp
play(0);eq(S.hp,old+3);S.away=1;play(1);eq(S.hp,old+3)
end();end();eq(S.done,true)
const saved=S.hp;S.match++;kick();eq(S.hp,saved);eq(S.bonus,0);eq(S.away,16)
start();S.hp=6;S.home=1;end();eq(S.hp,0);eq(S.done,true)
start();S.turn=5;S.block=12;end();eq(S.hp,56)
start();S.turn=5;S.block=12;S.them=1;end();eq(S.hp,50)
for(trial=1;trial<=100;trial++){
 start(trial%2===0,trial%3===0?trial%11:-1,trial%3===1?[3,7]:[])
 for(let k=0;k<3;k++){
 if(k){S.match++;kick()}
 while(!S.done){
 checkDeck()
 for(const i of S.hand.slice()){play(i);checkDeck();if(S.mercy==='offer')resolveMercy(false)}
 end();assert(S.turn<=6)
 }
 if(!S.hp)break
 }
}
console.log('PASS: v0.2 rules, Mercy replay, and 100 seeded runs. No browser or network tests.')
`,ctx,{timeout:20000})
