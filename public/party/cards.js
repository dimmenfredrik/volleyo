(()=> {
  // Hand-drawn, 16-unit tokens. The same icon travels into the player's collection.
  const tokens=[
    [/boot/i,'M2 2h6v5h2v1h2v1h2v1h1v3H1V8h1z','M3 3h2v4H3zm3 5h2v1H6zm3 2h2v1H9zM1 12h14v1H1z'],
    [/glove/i,'M3 1h2v5h1V0h2v6h1V1h2v6h1V3h2v8h-1v2h-2v3H5v-3H3v-2H2V9H1V6h2z','M5 8h6v2H5zm0 5h6v1H5z'],
    [/knife/i,'M11 2h4v4h-1v1h-1v1h-1v1h-1v1H8v2h1v2H7v-1H6v-1H5v1H4v1H2v-2h1v-1h1v-1H3V9H2V7h2v1h2V7h1V6h1V5h1V4h1V3h1z','M13 3h1v1h-1v1h-1v1h-1v1h-1v1H9V7h1V6h1V5h1V4h1z'],
    [/wall/i,'M1 2h4v2h2V2h2v2h2V2h4v12H1z','M1 6h14v1H1zm0 4h14v1H1zM5 7h1v3H5zm5 0h1v3h-1zm-3 4h2v3H7z'],
    [/drum/i,'M2 5h12v8h-2v1H4v-1H2zM2 1h2v1h2v1h1v1H4V3H2zm10 0h2v2h-2v1H9V3h1V2h2z','M2 6h12v1H2zm0 6h12v1H2zM4 8h2v3H4zm6 0h2v3h-2z'],
    [/tape|medic/i,'M2 2h12v12H2z','M7 4h2v3h3v2H9v3H7V9H4V7h3z'],
    [/medal|guard/i,'M1 1h4v2h1v1h4V3h1V1h4v3h-2v2h-2v1h1v1h1v5h-2v2H5v-2H3V8h1V7h1V6H3V4H1z','M7 7h2v2h2v2H9v2H7v-2H5V9h2z'],
    [/sling/i,'M1 1h3v3h1v1h1v1h4V5h1V4h1V1h3v5h-2v2h-2v1h-1v6H6V9H5V8H3V6H1z','M4 2h8v1H4zM7 9h1v5H7z'],
    [/baton/i,'M5 3h9v10h-1v1h-3v-1H9v-2h1v-1h2V6H7v7H6v1H3v-1H2v-2h1v-1h2z','M6 4h7v1H6z'],
    [/scarf/i,'M1 2h14v12h-4V7H5v7H1z','M1 11h4v2H1zm10 0h4v2h-4zM3 2h2v5H3zm4 0h2v5H7zm4 0h2v5h-2z'],
    [/chalk|wing/i,'M0 3h6v1h2v2h2v2h2v3h2v2H8v-1H6v-1H4V9H2V7H1V5H0z','M1 4h4v1H1zm2 3h4v1H3zm3 3h4v1H6z'],
    [/cauldron/i,'M1 5h14v2h-1v5h-2v2H4v-2H2V7H1zM4 1h2v3H4zm5 0h2v3H9z','M1 6h14v1H1zm3 2h2v3H4z'],
    [/badge|academy/i,'M1 2h14v8h-2v2h-2v1H9v2H7v-2H5v-1H3v-2H1z','M7 3h2v2h3v2h-2v3H9V9H7v1H6V7H4V5h3z'],
    [/.*/,'M7 1h2v1h1v1h1v1h1v1h1v1h1v2h-4v7H6V8H2V6h1V5h1V4h1V3h1V2h1z','M7 6h1v7H7z']
  ];
  function charm(title) {
    const [,shape,mark]=tokens.find(t=>t[0].test(title));
    return '<svg class="pc-token" aria-hidden="true" viewBox="-1 -1 18 18" shape-rendering="crispEdges"><path fill="#ffb21f" stroke="#281d29" stroke-width="2" d="'+shape+'"/><path fill="#ffca31" d="'+shape+'"/><path fill="#fff6bb" d="'+mark+'"/></svg>';
  }
  const coin='<i class="pc-coin" aria-hidden="true"></i>';
  const heading=v=>'<header class="pc-head"><h2>'+esc(v.title)+'</h2><p>'+esc(v.subtitle)+'</p></header>';
  const logo=p=>'<span class="pc-shirt">'+jersey(p)+'</span>';
  const badge=p=>'<span class="pc-stats"><span><b>'+p.rating+'</b> OVR</span><span>'+esc(p.pos)+' · '+esc(p.club)+'</span></span>';
  function pick(c,i,v){
    const p=c.player, text=esc(c.title);
    const tag=esc(c.tag), locked=v.waiting;
    return '<button class="pc-card pc-n'+i+'" data-act="pick" data-value="'+i+'" '+(locked?'disabled':'')+'>'+
      (p?badge(p):'')+
      '<span class="pc-art">'+(p?logo(p):charm(c.title))+'</span><span class="pc-copy">'+
      '<span class="pc-tag">'+tag+'</span>'+
      '<span class="pc-name" style="--pc-length:'+Math.max(13,[...c.title].length)+'">'+text+'</span>'+
      '<span class="pc-info">'+esc(c.detail)+'</span></span>'+
      '<span class="pc-sign">'+(p?'Sign':'Take')+' <span aria-hidden="true">›</span></span></button>';
  }
  let currentTurn,amount=0;
  function playerCard(p){
    return '<div class="pc-lot">'+badge(p)+logo(p)+'<strong>'+esc(p.name)+'</strong></div>';
  }
  function bidForm(v){
    const cap=v.managers[v.me].coins;
    if(v.turn!==currentTurn) {currentTurn=v.turn;amount=0}
    return '<div class="pc-bid"><div>Budget &nbsp;'+coin+' '+cap+'</div>'+
      '<div class="pc-count"><button data-pc-adjust="-1" aria-label="Reduce bid">−</button><output aria-live="polite">'+amount+'</output><button data-pc-adjust="1" aria-label="Raise bid">+</button></div>'+
      '<button class="action pc-submit" data-act="bid" data-value="'+amount+'" data-max="'+cap+'">'+(amount?'Seal bid':'Pass')+'</button>'+
      '<div class="pc-save">Keep '+(cap-amount)+' coins</div></div>';
  }
  document.addEventListener('click',e=>{
    const btn=e.target.closest('[data-pc-adjust]');
    if(!btn)return;
    const form=btn.closest('.pc-bid'), submit=form.querySelector('.pc-submit'), cap=Number(submit.dataset.max);
    amount=Math.max(0,Math.min(cap,amount+Number(btn.dataset.pcAdjust)));
    submit.dataset.value=amount; submit.textContent=amount?'Seal bid':'Pass';
    form.querySelector('output').textContent=amount;
    form.querySelector('.pc-save').textContent='Keep '+(cap-amount)+' coins';
  });
  function bids(v){
    const a=v.auction;
    const side=j=>'<div class="pc-bids">'+v.managers.map((m,i)=>{
      const wins=i===a.winner;
      return i%2===j?'<div class="pc-result '+(wins?'pc-won':'')+'" style="--pc-manager:'+color(i)+';--pc-order:'+i+'"><span>'+avatar(i,wins?'happy':a.bids[i]?'shock':'idle')+'</span><b>'+esc(m.name)+'</b><strong>'+coin+' '+a.bids[i]+'</strong></div>':'';
    }).join('')+'</div>';
    return '<div class="pc-sides">'+side(0)+playerCard(a.player)+side(1)+'</div>'+
      (v.host?'<button class="action" data-act="next">Continue ›</button>':'<div class="pc-wait">Waiting for the host</div>');
  }
  window.showCards=v=>{
    let body;
    if(v.phase!=='auction') currentTurn=null;
    if(v.waiting){
      const done=v.managers.filter(m=>m.ready).length;
      body='<div class="pc-wait"><strong>'+(v.phase==='auction'?'Bid sealed':'Locked in')+'</strong><div class="pc-table">'+v.managers.map((m,i)=>'<div style="--pc-manager:'+color(i)+'">'+avatar(i,m.ready?'happy':'idle')+'<span>'+esc(m.name)+'</span><b>'+(m.ready?'✓':'…')+'</b></div>').join('')+'</div>'+done+' / '+v.managers.length+' ready</div>';
    }else if(v.phase==='auction')body='<div class="pc-sale">'+playerCard(v.auction.player)+bidForm(v)+'</div>';
    else if(v.phase==='reveal')body=bids(v);
    else body='<div class="pc-stack">'+v.cards.map((c,i)=>pick(c,i,v)).join('')+'</div>';
    return '<section class="pc-area pc-'+v.phase+'">'+(v.waiting?'':heading(v))+body+'</section>';
  };
})();
