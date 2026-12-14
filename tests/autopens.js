// Test helper for drivers that predate penalty shootouts: after every dispatch, any open shootout is
// played out at once (taker shoots left, keeper dives right) so the old loops keep moving.
module.exports = `;{const _d=Store.dispatch;Store.dispatch=(t,p)=>{_d(t,p);let sh,n=0;while((sh=Shootout.current(Store.get()))&&n++<100){const s=Store.get(),k=Shootout.next(s,sh);if(sh.winner)_d('PEN_DONE');else if(Shootout.isHuman(s,k.by)&&!sh.aim)_d('PEN_AIM',{zone:'L'});else _d('PEN_DIVE',{zone:'R'});}};}`;
