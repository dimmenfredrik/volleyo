/* A story follows the first fixture after each pair makes its deal. */
(() => {
  const num = n=>Number(n);
  const bet = c => c === 1 ? 'Betray' : 'Share';
  const cash = n => '<span class="tr-cash">+'+num(n)+' <i aria-hidden="true"></i><span> coins</span></span>';
  const badge = (i,mood)=> i>=0 ? window.avatar(i,mood) :
    '<svg viewBox="0 0 90 90" aria-hidden="true"><path d="M7 10H83V46Q83 68 45 85Q7 68 7 46Z" fill="#57418e" stroke="#fcf5dd" stroke-width="5"/><path d="m45 17 7 15 16 2-12 12 3 16-14-8-14 8 3-16-12-12 16-2Z" fill="#ffd24a"/></svg>';
  function seat(v,p,side,reveal){
    const first = side==='a', i=first?p.a:p.b, name=first?p.an:p.bn;
    const gain=first?p.ga:p.gb, pick=first?p.ca:p.cb;
    const mood=!reveal?'idle':gain===3?'win':gain===2?'happy':'lose';
    const note=i===v.me?'You':i<0||v.managers[i]?.bot?'CPU':'Rival';
    return `<div class="tr-seat" style="--tr-color:${i>=0?color(i):'#c5b8f9'}">
      <div class="tr-face">${badge(i,mood)}</div>
      <div class="tr-name"><small>${note}</small><strong>${esc(name)}</strong></div>
      ${reveal?`<div class="tr-slip tr-${num(pick)}">${bet(pick)} ${cash(gain)}</div>`:''}</div>`;
  }
  function title(p) {
    if(p.ca!==p.cb)return 'Betrayal derby';
    return p.ca?'Double cross':'Honour among rivals';
  }
  const scoreline=p=>`${esc(p.an)} ${num(p.result.ag)}–${num(p.result.bg)} ${esc(p.bn)}`;
  function story(p) {
    const {ag,bg}=p.result;
    const won=esc(ag>bg?p.an:p.bn),draw=ag===bg;
    if(p.ca!==p.cb){
      const betrayed=esc(p.ca?p.bn:p.an), culprit=esc(p.ca?p.an:p.bn);
      if(draw)return ['Stalemate',`${culprit} took the coins. ${betrayed} held them to a draw.`];
      if((p.ca===1)===(ag>bg))return ['No mercy',`${culprit} took the coins, then beat ${betrayed} for all three points.`];
      return ['Revenge is sweet',`${culprit} took the coins. ${betrayed} took the three points.`];
    }
    if(p.ca)return draw?['No winners','Both chose betrayal. Neither could win on the pitch.']:
      ['Double cross',`Both left empty-handed. ${won} won on the pitch.`];
    return draw?['Even split','First they shared the coins. Now they share the points.']:
      ['Deal done',`They split the coins, but ${won} kept all three points.`];
  }
  function otherDeal(p) {
    const line=(n,c,g)=>`<span>${esc(n)} <b class="tr-${num(c)}">${bet(c)}</b> ${cash(g)}</span>`;
    return `<div class="tr-other">${line(p.an,p.ca,p.ga)}<small>W${num(p.week)}</small>${line(p.bn,p.cb,p.gb)}</div>`;
  }
  window.showTrust=v=>{
    const row=v.trust.find(p=>p.a===v.me||p.b===v.me);
    if(!row)return '';
    const reveal=v.phase==='trustReveal';
    const others=v.trust.filter(p=>p!==row);
    const left=row.a===v.me?'a':'b';
    let body;
    if(reveal){
      body=`<div class="tr-more">${others.map(otherDeal).join('')}</div>
        ${v.practice?'<button class="action" data-act="exit">Finish practice</button>':v.host?'<button class="action" data-act="next">Continue ›</button>':'Waiting for the host…'}`;
    }else if(v.waiting){
      body=`<p class="tr-wait">Sealed · ${bet(v.selected)}</p>
        <div>${v.managers.filter(m=>m.ready).length} / ${v.managers.length} locked in</div>`;
    }else{
      body=`<div class="tr-options">
        <button data-act="trust" data-value="0"><b>Share</b>Both share? Each gets 2 coins.</button>
        <button data-act="trust" data-value="1"><b>Betray</b>Take 3 if they share. They get 0.</button></div>
        <div class="tr-note">Both betray? Both get 0. &nbsp;·&nbsp; Choices stay secret until the reveal.</div>`;
    }
    return `<section class="tr-stage">
      <div class="tr-kicker">${reveal?'The reveal':'Club meeting'} · Week ${num(v.week)}</div>
      <h2 class="big">${reveal?title(row):'Trust <span>or</span> Betray?'}</h2>
      <div class="tr-pair">${seat(v,row,left,reveal)}<div class="tr-vs">VS</div>${seat(v,row,left==='a'?'b':'a',reveal)}</div>
      <div class="tr-meet">${v.practice?'Practice round':'You meet on the pitch in week '+num(row.week)}</div>
      ${body}</section>`;
  };
  window.trustNews=v=>{
    if(!v.trust?.length || !['live','report','final'].includes(v.phase))return '';
    const fixtures=v.trust.filter(p=>p.ca!=null&&p.cb!=null);
    const items=fixtures.filter(p=>p.result && (v.phase==='final'||(v.phase==='live'?p.week===v.week:v.matches.some(g=>g.week===p.week))));
    const priority=p=>(v.phase!=='live'&&(p.a===v.me||p.b===v.me)?40:0)
      +(!v.managers[p.a].bot?10:0)+(p.b>=0&&!v.managers[p.b].bot?10:0)+(p.ca!==p.cb?3:p.ca);
    items.sort((x,y)=>priority(y)-priority(x)||y.week-x.week);
    if(!items.length){
      if(v.phase!=='live')return '';
      const derby=fixtures.find(p=>p.week===v.week+1 && (p.ca||p.cb));
      if(!derby)return '';
      return `<aside class="tr-news tr-pre"><b>${title(derby)}</b><span>Up next · ${esc(derby.an)} vs ${esc(derby.bn)}</span></aside>`;
    }
    const row=p=>{
      const [headline,body]=story(p);
      const live=v.phase==='live';
      return `<div class="tr-news ${live?'tr-film':''}">
        <b>${live?title(p):headline}</b>
        <span>W${num(p.week)} · ${scoreline(p)}</span><strong>${body}</strong></div>`;
    };
    return `<aside class="tr-post">${row(items[0])}${items.length===1?'':v.phase==='live'?items.slice(1).map(row).join(''):
      `<details><summary>More from the deal room (+${items.length-1})</summary>${items.slice(1).map(row).join('')}</details>`}</aside>`;
  };
})();
