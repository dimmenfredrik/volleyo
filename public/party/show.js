(() => {
  const e = s=>esc(String(s??''));
  const label = (s,cl='')=>`<span class="sv-cut ${cl}" title="${e(s)}">${e(s)}</span>`;
  const mine = (v,idx)=>idx===v.me?' sv-me':'';
  function badge(i) {
    return i>=0 ? `<span class="sv-badge">${window.crest(i)}</span>` : '';
  }
  function footer(v,final=false){
    return v.host ? `<button class="action sv-next" data-act="${final?'rematch':'next'}">${final?'Rematch':v.week===7&&v.trustEnabled?'Trust or Betray':v.week===20?'Winter window':'Next block'} ›</button>` :
      '<div class="sv-wait">Waiting for the host…</div>';
  }
  function standings(v,compact=false){
    const rows=v.table.filter(r=>!compact||r.idx>=0);
    return `<aside class="sv-paper sv-standings ${compact?'sv-compact':''}">
      <div class="sv-rank sv-th"><span>#</span><span>${compact?'Room standings':v.phase==='final'?'Final table':'League table'}</span>${compact?'':'<span>P</span>'}<span>PTS</span></div>
      <div class="sv-scroll" tabindex="0" aria-label="League standings">${rows.map(r=>`<div class="sv-rank${mine(v,r.idx)}">
      <span>${r.rank}</span><span class="sv-club">${badge(r.idx)}${label(r.name)}</span>${compact?'':'<span>'+r.mp+'</span>'}<b>${r.pts}</b></div>`).join('')}</div></aside>`;
  }
  function result(v,g){
    return `<div class="sv-result">${label(g.home,mine(v,g.hi))}<b>${g.hg} - ${g.ag}</b>${label(g.away,mine(v,g.ai))}</div>`;
  }
  function featureScore(g) {
    const last=g.goals.at(-1);
    const close=Math.abs(g.hg-g.ag)<=1;
    const humanWinner=g.hg>g.ag?g.hi>=0:g.ag>g.hg?g.ai>=0:false;
    return (g.hi>=0&&g.ai>=0?200:0)+(last?100:0)+(last?.idx>=0?120:0)+(close?50:0)+(humanWinner?40:0)+(last?.min||0);
  }
  const digit = (n,changed)=>changed ? `<span class="sv-flip"><i>${n-1}</i><i>${n}</i></span>` : `<span class="sv-flip"><i>${n}</i></span>`;
  const NET = '<div class="sv-net"></div><span class="sv-ball"></span>';
  function highlight(v,g) {
    const z=g.goals.at(-1), home=z?.idx===g.hi;
    const margin=z ? (home?1:-1)*(g.hg-g.ag) : 0;
    const club = home?g.home:g.away;
    const n=z?g.goals.filter(t=>t.idx===z.idx&&t.name===z.name).length:0;
    const call=!z?'No way through':margin===0?(z.min>=80?'Late equaliser!':'All square!'):margin===1?(z.min>=80?'Late winner!':'The winner!'):margin<0?'Too little, too late':n>=3?'Hat-trick!':n===2?'At the double!':'On target!';
    const scorer=z? `<div class="sv-card">
      <span class="sv-cardshirt">${window.jersey(z.player)}</span>
      ${label(z.name,'sv-player')}<strong>GOAL!</strong></div>`:'';
    return `<article class="sv-feature">
      <div class="sv-score">
        ${badge(g.hi)}${label(g.home)}
        <div class="sv-digits">${digit(g.hg,!!z&&home)}<span>–</span>${digit(g.ag,!!z&&!home)}</div>
        ${label(g.away)}${badge(g.ai)}
      </div>
      <div class="sv-pitch ${z?'':'sv-nil'}">
        <div class="sv-comment"><div class="sv-time">${z?z.min+'′':'FT'}</div><div class="sv-call">${call}</div>
        <div class="sv-for">${z?e(club):'Two clean sheets'}</div></div>
        ${scorer}${NET}
      </div>
      <div class="sv-feed">${g.goals.slice(-4).map(t=>`<span>${t.min}′ ${e(t.name)}</span>`).join('')||'<span>Full time · Points shared</span>'}</div>
    </article>`;
  }
  window.showLive=v=>{
    const pairs=(v.trust||[]).filter(p=>p.week===v.week&&p.result);
    const priority=p=>(!v.managers[p.a].bot?10:0)+(p.b>=0&&!v.managers[p.b].bot?10:0)+(p.ca!==p.cb?3:p.ca);
    const focus=pairs.sort((x,y)=>priority(y)-priority(x))[0];
    const weight=g=>focus&&(g.hi===focus.a||g.ai===focus.a)?1000:featureScore(g);
    const games=v.matches.filter(g=>g.week===v.week&&(g.ai>=0||g.hi>=0)).sort((a,b)=>weight(b)-weight(a));
    const main=games.shift();
    if(!main)return '<div class="sv-wait">Kick-off…</div>';
    return `<div class="sv-root sv-live ${v.managers.length>6?'sv-crowd':''}">
      <div class="sv-main">
        <div class="sv-flag">Matchweek ${v.week} <i></i> ${focus?(focus.ca||focus.cb?'Rival watch':'Partners meet'):'Spotlight'}</div>
        ${highlight(v,main)}
      </div>
      <div class="sv-side">${standings(v,true)}
      ${games.length?`<div class="sv-paper sv-results"><div class="sv-th">Around the grounds</div>${games.map(g=>result(v,g)).join('')}</div>`:''}</div>
    </div>`;
  };
  window.showReport=v=>{
    const games=v.matches.filter(g=>g.hi===v.me||g.ai===v.me);
    const m=v.managers[v.me];
    const records=games.map(g=>Math.sign((g.hg-g.ag)*(g.hi===v.me?1:-1)));
    const pts=records.reduce((s,r)=>s+(r>0?3:r===0?1:0),0);
    const note=v.notes?.[0];
    return `<div class="sv-root sv-report"><div class="sv-main">
      <div class="sv-flag">Block ${v.block} · Weeks ${games[0]?.week}–${v.week}</div>
      <div class="sv-paper sv-ticket">
        <div class="sv-head">${badge(v.me)}${label(m.name)}<span>+${pts} pts</span></div>
        ${games.map((g,i)=>`<div class="sv-fixture"><small>${g.week}</small>${result(v,g)}<b class="sv-form sv-f${records[i]}">${['L','D','W'][1+records[i]]}</b></div>`).join('')}
        <div class="sv-note">${note?e(note):'League position #'+m.rank+' · '+m.pts+' points'}</div>
      </div>${footer(v)}</div>${standings(v)}</div>`;
  };
  window.showFinal=v=>{
    const win=v.table[0];
    return `<div class="sv-root sv-final"><div class="sv-main">
      <div class="sv-paper sv-news">
        <div class="sv-mast">★ &nbsp; THE VOLLEYO POST &nbsp; ★</div>
        <div class="sv-crown">League champions</div>
        <div class="sv-champion">${badge(win.idx)}${label(win.name)}</div>
        <div class="sv-photo">${v.managers.map((m,i)=>`<div>${window.avatar(i,i===win.idx?'happy':m.rank===2?'shock':m.rank>v.table.length/2?'sad':'laugh')}</div>`).join('')}</div>
        <div class="sv-awards">${(v.awards||[]).slice(0,4).map(a=>`<div class="sv-prize">${label(a.title)}${label(a.name)}${label(a.detail)}</div>`).join('')}</div>
      </div>${footer(v,true)}</div>${standings(v)}</div>`;
  };
})();
