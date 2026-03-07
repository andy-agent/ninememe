/* NeutralNet UI (Narrative-Driven)
   - reveal on scroll
   - hero canvas network animation
   - mobile nav
   - narrative scrollspy
   - scroll-trigger svg architecture draw
   - simple auth guard for console pages (localStorage)
*/
(function(){
  const $ = (q, el=document)=>el.querySelector(q);
  const $$ = (q, el=document)=>Array.from(el.querySelectorAll(q));

  // reveal
  const els = $$('.reveal');
  const io = new IntersectionObserver((entries)=>{
    entries.forEach(e=>{
      if(e.isIntersecting){ e.target.classList.add('in'); io.unobserve(e.target); }
    });
  }, {threshold: 0.12});
  els.forEach(el=>io.observe(el));

  // active link in top nav
  const path = location.pathname.split('/').pop() || 'index.html';
  $$('.navlinks a').forEach(a=>{
    const href = a.getAttribute('href');
    if(href === path) a.classList.add('active');
  });

  // language switch active
  const isEn = location.pathname.includes('/en/');
  $$('.langSwitch a').forEach(a=>{
    const t = a.getAttribute('data-lang');
    if((isEn && t==='en') || (!isEn && t==='zh')) a.classList.add('active');
  });

  // mobile menu
  const menuBtn = $('#menuBtn');
  const menu = $('#mobileMenu');
  if(menuBtn && menu){
    menuBtn.addEventListener('click', ()=> menu.classList.toggle('open'));
  }

  // Auth: fake login with localStorage
  const authed = localStorage.getItem('nn_authed') === '1';
  const needsAuth = document.body.getAttribute('data-auth') === '1';
  if(needsAuth && !authed){
    localStorage.setItem('nn_next', location.pathname.includes('/en/') ? '/en/dashboard/' : '/dashboard/');
    location.href = '/login.html';
    return;
  }

  // logout
  const logoutBtn = $('#logoutBtn');
  if(logoutBtn){
    logoutBtn.addEventListener('click', ()=>{
      localStorage.removeItem('nn_authed');
      localStorage.removeItem('nn_user');
      location.href = location.pathname.includes('/en/') ? 'index.html' : 'index.html';
    });
  }

  // Login form
  const loginForm = $('#loginForm');
  if(loginForm){
    loginForm.addEventListener('submit', (e)=>{
      e.preventDefault();
      const email = ($('#email')?.value || 'user@company.com').trim();
      localStorage.setItem('nn_authed','1');
      localStorage.setItem('nn_user', email);
      const next = localStorage.getItem('nn_next') || (location.pathname.includes('/en/') ? '/en/dashboard/' : '/dashboard/');
      localStorage.removeItem('nn_next');
      location.href = next;
t;
    });
  }

  // user pill
  const userPill = $('#userPill');
  if(userPill){
    const u = localStorage.getItem('nn_user') || 'user@company.com';
    userPill.textContent = u;
  }

  // Investor landing scroll spy
  const story = $('#storyNav');
  if(story){
    const sections = $$('[data-story]');
    const items = $$('.step', story);
    const map = new Map(items.map(it=>[it.getAttribute('href').slice(1), it]));
    const spy = new IntersectionObserver((entries)=>{
      entries.forEach(ent=>{
        if(ent.isIntersecting){
          items.forEach(i=>i.classList.remove('active'));
          const id = ent.target.id;
          const it = map.get(id);
          if(it) it.classList.add('active');
        }
      });
    }, {threshold: 0.45});
    sections.forEach(s=>spy.observe(s));
  }

  // Scroll-trigger SVG path draw
  const arch = $('#archDiagram');
  if(arch){
    const paths = $$('.nn-path', arch);
    const draw = ()=> paths.forEach(p=> p.classList.add('drawn'));
    const archIO = new IntersectionObserver((entries)=>{
      entries.forEach(e=>{
        if(e.isIntersecting){ draw(); archIO.disconnect(); }
      });
    }, {threshold: 0.35});
    archIO.observe(arch);
  }

  // Console tabs (optional)
  const tabRoot = $('#tabRoot');
  if(tabRoot){
    const tabs = $$('.tab', tabRoot);
    const panels = $$('.tabPanel');
    function activate(name){
      tabs.forEach(t=> t.classList.toggle('active', t.dataset.tab===name));
      panels.forEach(p=> p.style.display = (p.dataset.panel===name) ? 'block' : 'none');
    }
    tabs.forEach(t=> t.addEventListener('click', ()=> activate(t.dataset.tab)));
    activate((tabs[0] && tabs[0].dataset.tab) || 'overview');
  }

  // Toast helper
  function showToast(title, msg){
    const toast = $('#toast');
    if(!toast) return;
    $('.title', toast).textContent = title;
    $('.msg', toast).textContent = msg;
    toast.classList.add('show');
    setTimeout(()=> toast.classList.remove('show'), 3200);
  }
  $$('.demoToast').forEach(b=> b.addEventListener('click', ()=>{
    showToast(isEn ? 'Submitted (Demo)' : '已提交（Demo）',
              isEn ? 'This is a static demo. In production this triggers APIs / tickets / payments.' : '这是静态演示：真实产品会在此处触发 API / 工单 / 支付流程。');
  }));

  // hero canvas (if present)
  const c = $('#heroCanvas');
  if(c){
    const ctx = c.getContext('2d');
    let w, h, dpr;
    function resize(){
      dpr = Math.max(1, Math.min(2, window.devicePixelRatio || 1));
      w = c.clientWidth; h = c.clientHeight;
      c.width = Math.floor(w * dpr);
      c.height = Math.floor(h * dpr);
    }
    const N = 90;
    const pts = Array.from({length:N}, ()=> ({
      x: Math.random(), y: Math.random(),
      vx: (Math.random()-.5)*0.00055,
      vy: (Math.random()-.5)*0.00055,
      t: Math.random()*Math.PI*2
    }));

    function step(){
      if(!w) resize();
      ctx.setTransform(dpr,0,0,dpr,0,0);
      ctx.clearRect(0,0,w,h);

      // subtle grid
      ctx.globalAlpha = 0.12;
      ctx.strokeStyle = 'rgba(35,55,89,.65)';
      ctx.lineWidth = 1;
      const gap = 48;
      for(let x=0; x<w; x+=gap){ ctx.beginPath(); ctx.moveTo(x,0); ctx.lineTo(x,h); ctx.stroke(); }
      for(let y=0; y<h; y+=gap){ ctx.beginPath(); ctx.moveTo(0,y); ctx.lineTo(w,y); ctx.stroke(); }

      for(const p of pts){
        p.t += 0.002;
        p.x += p.vx + Math.cos(p.t)*0.00009;
        p.y += p.vy + Math.sin(p.t)*0.00009;
        if(p.x<0) p.x=1;
        if(p.x>1) p.x=0;
        if(p.y<0) p.y=1;
        if(p.y>1) p.y=0;
      }

      for(let i=0;i<N;i++){
        for(let j=i+1;j<N;j++){
          const a=pts[i], b=pts[j];
          const dx=(a.x-b.x)*w, dy=(a.y-b.y)*h;
          const dist=Math.hypot(dx,dy);
          if(dist<180){
            const alpha=(1-dist/180)*0.55;
            ctx.globalAlpha=alpha;
            ctx.strokeStyle='rgba(122,167,255,.60)';
            ctx.lineWidth=1;
            ctx.beginPath();
            ctx.moveTo(a.x*w,a.y*h);
            ctx.lineTo(b.x*w,b.y*h);
            ctx.stroke();
          }
        }
      }

      for(const p of pts){
        const x=p.x*w, y=p.y*h;
        ctx.globalAlpha=0.95;
        ctx.fillStyle='rgba(233,240,255,.9)';
        ctx.beginPath(); ctx.arc(x,y,1.6,0,Math.PI*2); ctx.fill();
        ctx.globalAlpha=0.16;
        ctx.fillStyle='rgba(123,255,211,.78)';
        ctx.beginPath(); ctx.arc(x,y,6.2,0,Math.PI*2); ctx.fill();
      }
      requestAnimationFrame(step);
    }
    window.addEventListener('resize', resize);
    resize();
    requestAnimationFrame(step);
  }

  // hero globe canvas (investor-grade visual)
  function initGlobe(){
    const c = document.getElementById('globeCanvas');
    if(!c) return;
    const ctx = c.getContext('2d', {alpha:true});
    let w,h, dpr;
    const prefersReduced = window.matchMedia && window.matchMedia('(prefers-reduced-motion: reduce)').matches;

    const points = [];
    const arcs = [];

    function resize(){
      dpr = Math.max(1, Math.min(2, window.devicePixelRatio || 1));
      w = c.clientWidth; h = c.clientHeight;
      c.width = Math.floor(w*dpr); c.height = Math.floor(h*dpr);
      ctx.setTransform(dpr,0,0,dpr,0,0);
    }

    function rnd(min,max){ return min + Math.random()*(max-min); }

    function seed(){
      points.length = 0; arcs.length = 0;
      const cx = w/2, cy = h/2;
      const r = Math.min(w,h)*0.36;

      // dot cloud (constellation / sovereignty islands)
      const n = Math.floor(220 * (w/900));
      for(let i=0;i<n;i++){
        const t = Math.acos(rnd(-1,1)); // 0..pi
        const p = rnd(0, Math.PI*2);
        const x = Math.sin(t)*Math.cos(p);
        const y = Math.cos(t);
        const z = Math.sin(t)*Math.sin(p);
        points.push({x,y,z, s:rnd(0.6,1.6), k:rnd(0.2,1)});
      }

      // arcs = relay-exit flows
      const m = Math.max(8, Math.floor(18*(w/900)));
      for(let i=0;i<m;i++){
        const a = points[Math.floor(Math.random()*points.length)];
        const b = points[Math.floor(Math.random()*points.length)];
        arcs.push({a,b, t:rnd(0,1), sp:rnd(0.002,0.006)});
      }

      return {cx,cy,r};
    }

    let geo = null;
    let rot = 0;

    function proj(pt, cx, cy, r){
      // rotate around Y
      const sin = Math.sin(rot), cos = Math.cos(rot);
      const x = pt.x * cos + pt.z * sin;
      const z = -pt.x * sin + pt.z * cos;
      const y = pt.y;

      // perspective
      const depth = 1.8;
      const scale = depth / (depth - z);
      return {x: cx + x * r * scale, y: cy + y * r * scale, z, scale};
    }

    function draw(){
      if(!geo) geo = seed();
      const {cx,cy,r} = geo;

      ctx.clearRect(0,0,w,h);

      // subtle grid
      ctx.save();
      ctx.globalAlpha = 0.35;
      ctx.strokeStyle = 'rgba(42,42,58,.55)';
      ctx.lineWidth = 1;
      const step = 26;
      for(let x=0;x<w;x+=step){ ctx.beginPath(); ctx.moveTo(x,0); ctx.lineTo(x,h); ctx.stroke(); }
      for(let y=0;y<h;y+=step){ ctx.beginPath(); ctx.moveTo(0,y); ctx.lineTo(w,y); ctx.stroke(); }
      ctx.restore();

      // sphere glow
      const grad = ctx.createRadialGradient(cx, cy, r*0.2, cx, cy, r*1.15);
      grad.addColorStop(0,'rgba(0,255,245,.10)');
      grad.addColorStop(0.5,'rgba(0,102,255,.10)');
      grad.addColorStop(1,'rgba(10,10,15,0)');
      ctx.fillStyle = grad;
      ctx.beginPath(); ctx.arc(cx,cy,r*1.22,0,Math.PI*2); ctx.fill();

      // sphere outline
      ctx.strokeStyle = 'rgba(0,102,255,.18)';
      ctx.lineWidth = 1.2;
      ctx.beginPath(); ctx.arc(cx,cy,r,0,Math.PI*2); ctx.stroke();

      // latitude lines
      ctx.save();
      ctx.strokeStyle = 'rgba(0,255,245,.10)';
      ctx.lineWidth = 1;
      for(let i=-2;i<=2;i++){
        const yy = cy + (i*0.18)*r;
        const rr = Math.cos(i*0.18)*r;
        ctx.beginPath(); ctx.ellipse(cx,yy,rr, rr*0.38, 0, 0, Math.PI*2); ctx.stroke();
      }
      ctx.restore();

      // arcs
      ctx.save();
      ctx.lineWidth = 1.4;
      arcs.forEach(e=>{
        const A = proj(e.a,cx,cy,r);
        const B = proj(e.b,cx,cy,r);
        if(A.z < -0.1 && B.z < -0.1) return; // behind too much
        // quadratic curve via mid control point lifted
        const mx = (A.x+B.x)/2;
        const my = (A.y+B.y)/2;
        const lift = 0.22*r*(0.7 + 0.6*Math.sin((e.t)*Math.PI*2));
        const cx2 = mx;
        const cy2 = my - lift;

        const g = ctx.createLinearGradient(A.x,A.y,B.x,B.y);
        g.addColorStop(0,'rgba(0,102,255,.0)');
        g.addColorStop(0.45,'rgba(0,102,255,.35)');
        g.addColorStop(0.55,'rgba(0,255,245,.40)');
        g.addColorStop(1,'rgba(0,255,245,.0)');
        ctx.strokeStyle = g;
        ctx.beginPath();
        ctx.moveTo(A.x,A.y);
        ctx.quadraticCurveTo(cx2,cy2,B.x,B.y);
        ctx.stroke();

        // moving pulse
        const t = e.t;
        const px = (1-t)*(1-t)*A.x + 2*(1-t)*t*cx2 + t*t*B.x;
        const py = (1-t)*(1-t)*A.y + 2*(1-t)*t*cy2 + t*t*B.y;
        ctx.fillStyle = 'rgba(255,184,0,.65)';
        ctx.beginPath(); ctx.arc(px,py,2.1,0,Math.PI*2); ctx.fill();
      });
      ctx.restore();

      // points
      // sort by z for proper alpha
      const sorted = points.map(p=>({p, pr: proj(p,cx,cy,r)})).sort((a,b)=>a.pr.z-b.pr.z);
      sorted.forEach(o=>{
        const pr = o.pr;
        const alpha = Math.max(0.04, Math.min(0.95, 0.55 + pr.z*0.28));
        ctx.globalAlpha = alpha;
        ctx.fillStyle = pr.z>0 ? 'rgba(0,255,245,.85)' : 'rgba(0,102,255,.65)';
        ctx.beginPath();
        ctx.arc(pr.x, pr.y, o.p.s*(0.9+pr.scale*0.65), 0, Math.PI*2);
        ctx.fill();
      });
      ctx.globalAlpha = 1;

      // status labels
      ctx.fillStyle = 'rgba(248,250,252,.62)';
      ctx.font = '12px ' + getComputedStyle(document.documentElement).getPropertyValue('--font').trim();
      ctx.fillText('Relay', 14, 22);
      ctx.fillText('Exit', 14, 40);
      ctx.fillStyle = 'rgba(0,255,245,.72)';
      ctx.fillRect(54, 14, 36, 2);
      ctx.fillStyle = 'rgba(0,102,255,.72)';
      ctx.fillRect(54, 32, 36, 2);
    }

    function tick(){
      if(!prefersReduced){
        rot += 0.0032;
        arcs.forEach(e=>{ e.t += e.sp; if(e.t>1) e.t = 0; });
      }
      draw();
      requestAnimationFrame(tick);
    }

    resize();
    geo = seed();
    window.addEventListener('resize', ()=>{ resize(); geo = seed(); });
    tick();
  }

  initGlobe();
})();


/* ===== NarrativeEngineV4: scroll-driven story canvas ===== */
(function(){
  const canvas = document.getElementById('storyCanvas');
  if(!canvas) return;

  const overlay = document.getElementById('storyOverlay');
  const chapters = Array.from(document.querySelectorAll('[data-chapter]'));
  const rail = document.getElementById('progressRail');
  const dots = rail ? Array.from(rail.querySelectorAll('.dot')) : [];

  const ctx = canvas.getContext('2d');
  let w=0,h=0,dpr=1;

  function resize(){
    dpr = Math.max(1, Math.min(2, window.devicePixelRatio || 1));
    w = canvas.clientWidth;
    h = canvas.clientHeight;
    canvas.width = Math.floor(w*dpr);
    canvas.height = Math.floor(h*dpr);
  }
  window.addEventListener('resize', resize);
  resize();

  // Scene config matches 8 narrative chapters
  const scenes = [
    {key:'Sovereignty Fragmentation', val:'地图碎片化：主权边界使账号/支付/合规断裂', accent:'map'},
    {key:'Sovereign Host Agent', val:'SHA：在主权内执行账号、支付与风控协作', accent:'sha'},
    {key:'Relay‑Exit Layering', val:'分层网络：Relay 弹性路由 + Exit 本地语义', accent:'flow'},
    {key:'Iron Dome 2.0', val:'协议级防御：检测→缓解→证据链→RCA→赔付', accent:'shield'},
    {key:'Economic Handshake', val:'调用前冻结预算，调用后结算；Session=可审计合约', accent:'handshake'},
    {key:'NEUT + NC', val:'NEUT 负责担保与激励；NC 负责计价与结算', accent:'tokens'},
    {key:'Risk Pool', val:'风险池：把不可恢复事件保险化，定义赔付边界', accent:'pool'},
    {key:'A2A Economy', val:'Agent‑to‑Agent：身份/预算/任务/结算/声誉原生化', accent:'a2a'},
  ];

  // Helpers
  function clear(){
    ctx.setTransform(dpr,0,0,dpr,0,0);
    ctx.clearRect(0,0,w,h);
  }
  function bg(){
    // deep minimal background with subtle gradients (non-cyber)
    const g = ctx.createLinearGradient(0,0,w,h);
    g.addColorStop(0,'rgba(10,14,24,1)');
    g.addColorStop(1,'rgba(6,8,14,1)');
    ctx.fillStyle = g;
    ctx.fillRect(0,0,w,h);

    // soft glows
    function glow(x,y,r,a,b,c,op){
      const rg = ctx.createRadialGradient(x,y,0,x,y,r);
      rg.addColorStop(0,`rgba(${a},${b},${c},${op})`);
      rg.addColorStop(1,'rgba(0,0,0,0)');
      ctx.fillStyle = rg;
      ctx.beginPath(); ctx.arc(x,y,r,0,Math.PI*2); ctx.fill();
    }
    glow(w*0.26,h*0.22,220,122,167,255,0.18);
    glow(w*0.78,h*0.26,260,208,166,255,0.12);
    glow(w*0.55,h*0.85,320,123,255,211,0.10);

    // subtle grid
    ctx.globalAlpha = 0.12;
    ctx.strokeStyle = 'rgba(35,55,89,.65)';
    ctx.lineWidth = 1;
    const gap = 56;
    for(let x=0; x<w; x+=gap){ ctx.beginPath(); ctx.moveTo(x,0); ctx.lineTo(x,h); ctx.stroke(); }
    for(let y=0; y<h; y+=gap){ ctx.beginPath(); ctx.moveTo(0,y); ctx.lineTo(w,y); ctx.stroke(); }
    ctx.globalAlpha = 1;
  }

  // animated state
  let t = 0;
  let active = 0;
  let target = 0;
  let last = performance.now();

  // build points for map/flows
  const pts = Array.from({length: 48}, ()=>({x:Math.random(), y:Math.random(), r:Math.random()*1.2+0.6}));
  const hubs = [
    {x:0.22,y:0.32, label:'US'},
    {x:0.58,y:0.30, label:'EU'},
    {x:0.70,y:0.42, label:'ME'},
    {x:0.78,y:0.52, label:'CN'},
    {x:0.36,y:0.58, label:'SA'},
  ];

  function drawMap(alpha){
    // sovereignty boundaries as rounded fragments
    ctx.save();
    ctx.globalAlpha = alpha;
    ctx.fillStyle = 'rgba(11,18,32,.55)';
    ctx.strokeStyle = 'rgba(35,55,89,.9)';
    ctx.lineWidth = 1.2;

    const frags = [
      [0.10,0.18,0.32,0.26],
      [0.46,0.16,0.26,0.28],
      [0.72,0.22,0.20,0.22],
      [0.18,0.50,0.28,0.30],
      [0.54,0.56,0.30,0.28],
    ];
    frags.forEach(([x,y,wf,hf])=>{
      const X=x*w, Y=y*h, W=wf*w, H=hf*h;
      roundRect(X,Y,W,H,22);
      ctx.fill(); ctx.stroke();
    });

    // dotted "fragmentation" gaps
    ctx.globalAlpha = alpha*0.7;
    ctx.fillStyle = 'rgba(233,240,255,.55)';
    pts.forEach(p=>{
      const X=p.x*w, Y=p.y*h;
      ctx.beginPath(); ctx.arc(X,Y,p.r,0,Math.PI*2); ctx.fill();
    });

    // hub labels
    ctx.globalAlpha = alpha*0.95;
    ctx.font = '12px ui-monospace, SFMono-Regular, Menlo, monospace';
    ctx.fillStyle = 'rgba(169,183,214,.95)';
    hubs.forEach(hb=>{
      const X=hb.x*w, Y=hb.y*h;
      ctx.fillText(hb.label, X+10, Y-8);
      ctx.strokeStyle='rgba(122,167,255,.55)';
      ctx.beginPath(); ctx.arc(X,Y,6,0,Math.PI*2); ctx.stroke();
      ctx.fillStyle='rgba(123,255,211,.18)';
      ctx.beginPath(); ctx.arc(X,Y,14,0,Math.PI*2); ctx.fill();
      ctx.fillStyle='rgba(169,183,214,.95)';
    });

    ctx.restore();
  }

  function drawSHA(alpha){
    ctx.save(); ctx.globalAlpha = alpha;
    // host nodes as "sovereign boxes" with attest lines
    const baseX = w*0.20, baseY = h*0.26;
    const cols = 3, rows = 2, gapX = w*0.22, gapY = h*0.20;
    ctx.strokeStyle='rgba(35,55,89,.9)';
    ctx.fillStyle='rgba(11,18,32,.55)';
    for(let r=0;r<rows;r++){
      for(let c=0;c<cols;c++){
        const x = baseX + c*gapX;
        const y = baseY + r*gapY;
        roundRect(x,y, w*0.18, h*0.14, 18);
        ctx.fill(); ctx.stroke();
        ctx.fillStyle='rgba(169,183,214,.92)';
        ctx.font='12px ui-monospace, SFMono-Regular, Menlo, monospace';
        ctx.fillText('Sovereign Host', x+14, y+30);
        ctx.fillStyle='rgba(169,183,214,.72)';
        ctx.fillText('Account · Pay · Risk', x+14, y+54);
        ctx.fillStyle='rgba(11,18,32,.55)';
      }
    }
    // bridge lines
    ctx.strokeStyle='rgba(122,167,255,.55)';
    ctx.lineWidth=1.6;
    for(let i=0;i<5;i++){
      const x1 = w*(0.22 + i*0.12);
      const y1 = h*0.12;
      const x2 = w*(0.28 + i*0.11);
      const y2 = h*0.80;
      ctx.globalAlpha = alpha*(0.25 + 0.15*Math.sin(t*0.9 + i));
      ctx.beginPath(); ctx.moveTo(x1,y1); ctx.bezierCurveTo(x1,y1+h*0.22,x2,y2-h*0.22,x2,y2); ctx.stroke();
    }
    ctx.restore();
  }

  function drawFlow(alpha){
    ctx.save(); ctx.globalAlpha = alpha;
    // relay ring
    const cx=w*0.50, cy=h*0.36;
    ctx.strokeStyle='rgba(122,167,255,.55)';
    ctx.lineWidth=2;
    ctx.beginPath(); ctx.arc(cx,cy,72,0,Math.PI*2); ctx.stroke();
    ctx.globalAlpha = alpha*0.22;
    ctx.fillStyle='rgba(122,167,255,.18)';
    ctx.beginPath(); ctx.arc(cx,cy,110,0,Math.PI*2); ctx.fill();

    // exits around
    const exits = [
      {x:0.22,y:0.30,label:'Exit-US'},
      {x:0.78,y:0.28,label:'Exit-EU'},
      {x:0.80,y:0.62,label:'Exit-CN'},
      {x:0.22,y:0.64,label:'Exit-SA'},
    ];
    ctx.globalAlpha = alpha;
    exits.forEach((e,i)=>{
      const X=e.x*w, Y=e.y*h;
      roundRect(X-80,Y-34,160,68,18);
      ctx.fillStyle='rgba(11,18,32,.55)';
      ctx.strokeStyle='rgba(35,55,89,.9)';
      ctx.fill(); ctx.stroke();
      ctx.fillStyle='rgba(169,183,214,.92)';
      ctx.font='12px ui-monospace, SFMono-Regular, Menlo, monospace';
      ctx.fillText(e.label, X-62, Y-6);
      ctx.fillStyle='rgba(169,183,214,.68)';
      ctx.fillText('SLA · latency', X-62, Y+16);

      // flow lines
      const phase = t*1.3 + i;
      ctx.strokeStyle='rgba(123,255,211,.42)';
      ctx.lineWidth=2;
      ctx.globalAlpha = alpha*(0.35 + 0.20*Math.sin(phase));
      ctx.beginPath();
      ctx.moveTo(cx,cy);
      ctx.bezierCurveTo(cx,cy+h*0.08, X, Y-h*0.08, X, Y);
      ctx.stroke();
    });
    ctx.restore();
  }

  function drawShield(alpha){
    ctx.save(); ctx.globalAlpha = alpha;
    const cx=w*0.52, cy=h*0.46;
    // radar rings
    ctx.strokeStyle='rgba(35,55,89,.85)';
    ctx.lineWidth=1.2;
    for(let r=60;r<260;r+=50){
      ctx.beginPath(); ctx.arc(cx,cy,r,0,Math.PI*2); ctx.stroke();
    }
    // sweep
    const ang = (t*0.8) % (Math.PI*2);
    ctx.fillStyle='rgba(122,167,255,.10)';
    ctx.beginPath();
    ctx.moveTo(cx,cy);
    ctx.arc(cx,cy,240,ang-0.45,ang+0.45);
    ctx.closePath(); ctx.fill();

    // shield icon
    ctx.globalAlpha = alpha*0.9;
    ctx.fillStyle='rgba(11,18,32,.62)';
    ctx.strokeStyle='rgba(123,255,211,.25)';
    ctx.lineWidth=2;
    const sx=cx-70, sy=cy-120;
    roundRect(sx,sy,140,170,24);
    ctx.fill(); ctx.stroke();
    ctx.fillStyle='rgba(169,183,214,.92)';
    ctx.font='14px ui-sans-serif, system-ui';
    ctx.fillText('Iron Dome 2.0', sx+20, sy+42);
    ctx.fillStyle='rgba(169,183,214,.70)';
    ctx.font='12px ui-monospace, SFMono-Regular, Menlo, monospace';
    ctx.fillText('detect → mitigate', sx+20, sy+74);
    ctx.fillText('evidence → RCA', sx+20, sy+94);
    ctx.fillText('payout / penalty', sx+20, sy+114);

    // blips
    for(let i=0;i<7;i++){
      const a = i*0.9 + t*0.25;
      const rr = 60 + (i*24);
      const X = cx + Math.cos(a)*rr;
      const Y = cy + Math.sin(a)*rr;
      ctx.globalAlpha = alpha*(0.35 + 0.35*Math.sin(t + i));
      ctx.fillStyle='rgba(233,240,255,.85)';
      ctx.beginPath(); ctx.arc(X,Y,2.2,0,Math.PI*2); ctx.fill();
    }
    ctx.restore();
  }

  function drawHandshake(alpha){
    ctx.save(); ctx.globalAlpha = alpha;
    // function curve
    ctx.strokeStyle='rgba(122,167,255,.55)';
    ctx.lineWidth=2.2;
    ctx.beginPath();
    for(let x=0;x<w;x+=6){
      const nx = x/w;
      const y = h*0.62 - Math.sin(nx*Math.PI*2 + t*0.9)*36 - Math.sin(nx*Math.PI*4)*10;
      if(x===0) ctx.moveTo(x,y);
      else ctx.lineTo(x,y);
    }
    ctx.stroke();

    // handshake blocks
    const bx=w*0.18, by=h*0.18;
    ctx.fillStyle='rgba(11,18,32,.55)';
    ctx.strokeStyle='rgba(35,55,89,.9)';
    ctx.lineWidth=1.2;
    roundRect(bx,by,w*0.28,h*0.16,18); ctx.fill(); ctx.stroke();
    roundRect(w*0.54,by,w*0.28,h*0.16,18); ctx.fill(); ctx.stroke();

    ctx.fillStyle='rgba(169,183,214,.92)';
    ctx.font='12px ui-monospace, SFMono-Regular, Menlo, monospace';
    ctx.fillText('Budget Freeze (NC)', bx+16, by+42);
    ctx.fillText('Stake Lock (NEUT)', bx+16, by+66);

    ctx.fillText('Policy Hash', w*0.54+16, by+42);
    ctx.fillText('Session Proof', w*0.54+16, by+66);

    // arrow pulses
    for(let i=0;i<6;i++){
      const p = ((t*0.6 + i*0.18) % 1);
      const x = w*0.46 + p*w*0.08;
      const y = by + h*0.08 + Math.sin(p*Math.PI)*8;
      ctx.globalAlpha = alpha*(0.15 + 0.35*(1-p));
      ctx.fillStyle='rgba(123,255,211,.65)';
      ctx.beginPath(); ctx.arc(x,y,3.2,0,Math.PI*2); ctx.fill();
    }
    ctx.restore();
  }

  function drawTokens(alpha){
    ctx.save(); ctx.globalAlpha = alpha;
    // two token orbits (minimal, finance-grade)
    const cx=w*0.50, cy=h*0.44;
    const r1=120, r2=190;
    ctx.strokeStyle='rgba(35,55,89,.85)';
    ctx.lineWidth=1.2;
    ctx.beginPath(); ctx.arc(cx,cy,r1,0,Math.PI*2); ctx.stroke();
    ctx.beginPath(); ctx.arc(cx,cy,r2,0,Math.PI*2); ctx.stroke();

    const a1=t*0.9, a2=-t*0.6;
    const n1={x:cx+Math.cos(a1)*r1, y:cy+Math.sin(a1)*r1, label:'NC', desc:'pricing / billing'};
    const n2={x:cx+Math.cos(a2)*r2, y:cy+Math.sin(a2)*r2, label:'NEUT', desc:'stake / guarantee'};

    [n1,n2].forEach((n,i)=>{
      ctx.globalAlpha = alpha;
      ctx.fillStyle='rgba(11,18,32,.62)';
      ctx.strokeStyle= i===0 ? 'rgba(122,167,255,.55)' : 'rgba(123,255,211,.35)';
      ctx.lineWidth=2;
      ctx.beginPath(); ctx.arc(n.x,n.y,34,0,Math.PI*2); ctx.fill(); ctx.stroke();
      ctx.fillStyle='rgba(233,240,255,.95)';
      ctx.font='14px ui-monospace, SFMono-Regular, Menlo, monospace';
      ctx.fillText(n.label, n.x-14, n.y+5);
      ctx.fillStyle='rgba(169,183,214,.70)';
      ctx.font='12px ui-sans-serif, system-ui';
      ctx.fillText(n.desc, n.x-52, n.y+56);
    });

    // settlement flow line
    ctx.globalAlpha = alpha*0.55;
    ctx.strokeStyle='rgba(122,167,255,.45)';
    ctx.lineWidth=2;
    ctx.beginPath();
    ctx.moveTo(n2.x,n2.y);
    ctx.bezierCurveTo(cx,cy+h*0.20,cx,cy-h*0.20,n1.x,n1.y);
    ctx.stroke();

    ctx.restore();
  }

  function drawPool(alpha){
    ctx.save(); ctx.globalAlpha = alpha;
    // pool as basin curve + droplets
    ctx.strokeStyle='rgba(122,167,255,.55)';
    ctx.lineWidth=2.2;
    ctx.beginPath();
    ctx.moveTo(w*0.20,h*0.62);
    ctx.quadraticCurveTo(w*0.50,h*0.78,w*0.80,h*0.62);
    ctx.stroke();

    ctx.globalAlpha = alpha*0.18;
    ctx.fillStyle='rgba(123,255,211,.55)';
    ctx.beginPath();
    ctx.moveTo(w*0.20,h*0.62);
    ctx.quadraticCurveTo(w*0.50,h*0.78,w*0.80,h*0.62);
    ctx.lineTo(w*0.80,h*0.92);
    ctx.lineTo(w*0.20,h*0.92);
    ctx.closePath(); ctx.fill();

    // droplets = incidents payouts
    for(let i=0;i<10;i++){
      const phase = (t*0.4 + i*0.11) % 1;
      const x = w*(0.25 + (i%5)*0.14);
      const y = h*(0.20 + phase*0.52);
      ctx.globalAlpha = alpha*(0.20 + 0.30*(1-phase));
      ctx.fillStyle = 'rgba(233,240,255,.85)';
      ctx.beginPath(); ctx.arc(x,y,2.4,0,Math.PI*2); ctx.fill();
    }

    // SLA bars
    ctx.globalAlpha = alpha;
    const sx=w*0.12, sy=h*0.16;
    ctx.fillStyle='rgba(11,18,32,.55)';
    ctx.strokeStyle='rgba(35,55,89,.9)';
    roundRect(sx,sy,w*0.30,h*0.16,18); ctx.fill(); ctx.stroke();
    ctx.fillStyle='rgba(169,183,214,.92)';
    ctx.font='12px ui-monospace, SFMono-Regular, Menlo, monospace';
    ctx.fillText('SLA Gauge', sx+16, sy+40);
    const barW=w*0.26;
    const v=0.86 + 0.06*Math.sin(t*0.6);
    ctx.globalAlpha = alpha*0.9;
    ctx.fillStyle='rgba(122,167,255,.30)';
    roundRect(sx+16, sy+58, barW, 10, 8); ctx.fill();
    ctx.fillStyle='rgba(123,255,211,.30)';
    roundRect(sx+16, sy+58, barW*v, 10, 8); ctx.fill();

    ctx.restore();
  }

  function drawA2A(alpha){
    ctx.save(); ctx.globalAlpha = alpha;
    // agent graph
    const nodes = 14;
    const center = {x:w*0.52, y:h*0.46};
    const arr = [];
    for(let i=0;i<nodes;i++){
      const ang = i*(Math.PI*2/nodes) + Math.sin(t*0.18)*0.6;
      const rr = 170 + 18*Math.sin(t*0.4 + i);
      arr.push({x:center.x + Math.cos(ang)*rr, y:center.y + Math.sin(ang)*rr});
    }
    // links
    ctx.lineWidth=1.4;
    for(let i=0;i<nodes;i++){
      for(let j=i+1;j<nodes;j++){
        if((i+j)%4!==0) continue;
        const a=arr[i], b=arr[j];
        const dx=a.x-b.x, dy=a.y-b.y;
        const dist=Math.hypot(dx,dy);
        if(dist>260) continue;
        ctx.globalAlpha = alpha*(0.10 + 0.18*(1-dist/260));
        ctx.strokeStyle='rgba(122,167,255,.55)';
        ctx.beginPath(); ctx.moveTo(a.x,a.y); ctx.lineTo(b.x,b.y); ctx.stroke();
      }
    }
    // nodes
    ctx.globalAlpha = alpha;
    arr.forEach((n,i)=>{
      ctx.fillStyle='rgba(11,18,32,.62)';
      ctx.strokeStyle='rgba(35,55,89,.9)';
      ctx.lineWidth=1.2;
      ctx.beginPath(); ctx.arc(n.x,n.y,14,0,Math.PI*2); ctx.fill(); ctx.stroke();
      ctx.globalAlpha = alpha*0.24;
      ctx.fillStyle='rgba(123,255,211,.65)';
      ctx.beginPath(); ctx.arc(n.x,n.y,30,0,Math.PI*2); ctx.fill();
      ctx.globalAlpha = alpha;
    });
    // center
    ctx.fillStyle='rgba(11,18,32,.72)';
    ctx.strokeStyle='rgba(123,255,211,.25)';
    ctx.lineWidth=2;
    ctx.beginPath(); ctx.arc(center.x,center.y,44,0,Math.PI*2); ctx.fill(); ctx.stroke();
    ctx.fillStyle='rgba(233,240,255,.92)';
    ctx.font='13px ui-monospace, SFMono-Regular, Menlo, monospace';
    ctx.fillText('A2A', center.x-14, center.y+5);
    ctx.restore();
  }

  function roundRect(x,y,w,h,r){
    const rr = Math.min(r, w/2, h/2);
    ctx.beginPath();
    ctx.moveTo(x+rr,y);
    ctx.arcTo(x+w,y,x+w,y+h,rr);
    ctx.arcTo(x+w,y+h,x,y+h,rr);
    ctx.arcTo(x,y+h,x,y,rr);
    ctx.arcTo(x,y,x+w,y,rr);
    ctx.closePath();
  }

  function render(){
    const now = performance.now();
    const dt = Math.min(0.05, (now-last)/1000);
    last = now;
    t += dt;

    // smooth scene transition
    target = clamp(target, 0, scenes.length-1);
    active += (target - active) * (1 - Math.pow(0.001, dt)); // critically damped-ish

    clear();
    bg();

    // draw adjacent scenes with crossfade for smoothness
    const i0 = Math.floor(active);
    const frac = active - i0;
    const drawScene = (i, a)=>{
      if(i<0 || i>=scenes.length) return;
      switch(scenes[i].accent){
        case 'map': drawMap(a); break;
        case 'sha': drawSHA(a); break;
        case 'flow': drawFlow(a); break;
        case 'shield': drawShield(a); break;
        case 'handshake': drawHandshake(a); break;
        case 'tokens': drawTokens(a); break;
        case 'pool': drawPool(a); break;
        case 'a2a': drawA2A(a); break;
      }
    };
    drawScene(i0, 1-frac);
    drawScene(i0+1, frac);

    requestAnimationFrame(render);
  }

  function clamp(v,a,b){return Math.max(a, Math.min(b,v));}

  // Scroll binding: activate scene by chapter in view
  const io = new IntersectionObserver((entries)=>{
    entries.forEach(e=>{
      if(!e.isIntersecting) return;
      const idx = parseInt(e.target.getAttribute('data-chapter')||'0',10);
      target = idx;

      chapters.forEach(c=>c.classList.toggle('active', c===e.target));

      if(overlay){
        overlay.querySelector('.k').textContent = scenes[idx].key;
        overlay.querySelector('.v').textContent = scenes[idx].val;
      }
      if(dots.length){
        dots.forEach(d=> d.classList.toggle('active', parseInt(d.dataset.i,10)===idx));
      }
    });
  }, {threshold: 0.55});

  chapters.forEach(c=>io.observe(c));

  // rail click scroll
  if(dots.length){
    dots.forEach(d=>{
      d.addEventListener('click', ()=>{
        const idx = parseInt(d.dataset.i,10);
        const el = chapters.find(x=> parseInt(x.getAttribute('data-chapter')||'0',10)===idx);
        if(el) el.scrollIntoView({behavior:'smooth', block:'start'});
      });
    });
  }

  // initial overlay
  if(overlay){
    overlay.querySelector('.k').textContent = scenes[0].key;
    overlay.querySelector('.v').textContent = scenes[0].val;
  }

  requestAnimationFrame(render);
})();


/* ===== NarrativeEngineV5: Apple-like transitions + pseudo-3D cutaway + interactive parameters ===== */
(function(){
  const canvas = document.getElementById('storyCanvas');
  if(!canvas) return;
  const ctx = canvas.getContext('2d');
  const curtain = document.getElementById('nnCurtain');
  const overlay = document.getElementById('storyOverlay');
  const chapters = Array.from(document.querySelectorAll('[data-chapter]'));
  const dots = Array.from(document.querySelectorAll('#progressRail .dot'));

  // Controls
  const $ = (id)=>document.getElementById(id);
  const controls = {
    latProfile: $('latProfile'),
    budgetNC: $('budgetNC'), budgetNCv: $('budgetNCv'),
    stakeNEUT: $('stakeNEUT'), stakeNEUTv: $('stakeNEUTv'),
    deduct: $('deduct'), deductv: $('deductv'),
    slope: $('slope'), slopev: $('slopev'),
    depth: $('depth'), depthv: $('depthv'),
    slice: $('slice'), slicev: $('slicev'),
    persp: $('persp'), perspv: $('perspv'),
    riskScore: $('riskScore'), priceNC: $('priceNC'),
    poolHealth: $('poolHealth'), payoutCap: $('payoutCap'),
  };

  // mode tabs
  const modeBtns = Array.from(document.querySelectorAll('.chipBtn[data-mode]'));
  let mode = 'auto';
  modeBtns.forEach(b=>b.addEventListener('click', ()=>{
    modeBtns.forEach(x=>x.classList.toggle('active', x===b));
    mode = b.dataset.mode;
  }));

  // DPR resize
  let w=0,h=0,dpr=1;
  function resize(){
    dpr = Math.max(1, Math.min(2, window.devicePixelRatio || 1));
    w = canvas.clientWidth;
    h = canvas.clientHeight;
    canvas.width = Math.floor(w*dpr);
    canvas.height = Math.floor(h*dpr);
  }
  window.addEventListener('resize', resize);
  resize();

  // chapter copy (must align with index.html chapters)
  const scenes = [
    {key:'Sovereignty Fragmentation', val:'地图碎片化：主权边界使账号/支付/合规断裂', accent:'map'},
    {key:'Sovereign Host Agent', val:'SHA：在主权内执行账号、支付与风控协作', accent:'sha'},
    {key:'Relay‑Exit Layering', val:'分层网络：Relay 弹性路由 + Exit 本地语义', accent:'flow'},
    {key:'Iron Dome 2.0', val:'协议级防御：检测→缓解→证据链→RCA→赔付', accent:'shield'},
    {key:'Economic Handshake', val:'调用前冻结预算，调用后结算；Session=可审计合约', accent:'handshake'},
    {key:'NEUT + NC', val:'NEUT 负责担保与激励；NC 负责计价与结算', accent:'tokens'},
    {key:'Risk Pool', val:'风险池：把不可恢复事件保险化，定义赔付边界', accent:'pool'},
    {key:'A2A Economy', val:'Agent‑to‑Agent：身份/预算/任务/结算/声誉原生化', accent:'a2a'},
  ];

  // interactive state
  const state = {
    latProfile: 'balanced',
    budgetNC: 40,
    stakeNEUT: 20,
    deduct: 12,
    slope: 45,
    depth: 55,
    slice: 35,
    persp: 48,
  };

  function bindRange(el, key, outEl){
    if(!el) return;
    const sync = ()=>{
      state[key] = parseFloat(el.value);
      if(outEl) outEl.textContent = el.value;
      recompute();
    };
    el.addEventListener('input', sync);
    sync();
  }
  function bindSelect(el, key){
    if(!el) return;
    const sync = ()=>{ state[key] = el.value; recompute(); };
    el.addEventListener('change', sync);
    sync();
  }

  bindSelect(controls.latProfile, 'latProfile');
  bindRange(controls.budgetNC, 'budgetNC', controls.budgetNCv);
  bindRange(controls.stakeNEUT, 'stakeNEUT', controls.stakeNEUTv);
  bindRange(controls.deduct, 'deduct', controls.deductv);
  bindRange(controls.slope, 'slope', controls.slopev);
  bindRange(controls.depth, 'depth', controls.depthv);
  bindRange(controls.slice, 'slice', controls.slicev);
  bindRange(controls.persp, 'persp', controls.perspv);

  function clamp(v,a,b){return Math.max(a, Math.min(b,v));}
  function lerp(a,b,t){return a+(b-a)*t;}
  function ease(t){return t<.5? 2*t*t : 1 - Math.pow(-2*t+2,2)/2;}

  // recompute headline metrics (finance-grade, not random)
  function recompute(){
    // Risk score decreases with stake/budget ratio; increases with volatile profile and low stake
    const b = Math.max(1, state.budgetNC);
    const s = Math.max(0, state.stakeNEUT);
    let baseRisk = 0.26 - Math.min(0.18, (s/(b+20))*0.22);
    if(state.latProfile==='low') baseRisk -= 0.02;
    if(state.latProfile==='volatile') baseRisk += 0.06;
    baseRisk = clamp(baseRisk, 0.06, 0.42);

    // Price per call: base + risk premium (risk score) and small discount for high stake
    let price = 0.012 + baseRisk*0.020 - Math.min(0.004, s/10000);
    price = clamp(price, 0.010, 0.030);

    // Pool health: decreases as deductible decreases & slope increases (more generous payouts)
    const ded = state.deduct/60; // 0..1
    const sl = state.slope/90;   // 0..1
    let health = 0.82 + ded*0.10 - sl*0.22;
    health = clamp(health, 0.35, 0.92);

    // payout cap multiplier
    let cap = 1.0 + (1-ded)*0.6 + sl*0.4;
    cap = clamp(cap, 1.0, 2.2);

    if(controls.riskScore) controls.riskScore.textContent = baseRisk.toFixed(2);
    if(controls.priceNC) controls.priceNC.textContent = price.toFixed(3);
    if(controls.poolHealth) controls.poolHealth.textContent = health.toFixed(2);
    if(controls.payoutCap) controls.payoutCap.textContent = cap.toFixed(2);

    // update overlay if in relevant scene and manual mode
    if(mode==='manual' && overlay){
      overlay.querySelector('.v').textContent = scenes[targetIndex()].val;
    }
  }

  function targetIndex(){
    return clamp(Math.round(target),0,scenes.length-1);
  }

  // Apple-like chapter transition: curtain flash when chapter changes
  let lastChapter = -1;
  function flashCurtain(){
    if(!curtain) return;
    curtain.classList.add('on');
    setTimeout(()=>curtain.classList.remove('on'), 460);
  }

  // Background and drawing helpers
  function setBase(){
    ctx.setTransform(dpr,0,0,dpr,0,0);
  }
  function clear(){
    setBase();
    ctx.clearRect(0,0,w,h);
  }
  function bg(){
    const g = ctx.createLinearGradient(0,0,w,h);
    g.addColorStop(0,'rgba(10,14,24,1)');
    g.addColorStop(1,'rgba(6,8,14,1)');
    ctx.fillStyle = g;
    ctx.fillRect(0,0,w,h);

    function glow(x,y,r,op, rgb){
      const [a,b,c] = rgb;
      const rg = ctx.createRadialGradient(x,y,0,x,y,r);
      rg.addColorStop(0,`rgba(${a},${b},${c},${op})`);
      rg.addColorStop(1,'rgba(0,0,0,0)');
      ctx.fillStyle = rg;
      ctx.beginPath(); ctx.arc(x,y,r,0,Math.PI*2); ctx.fill();
    }
    glow(w*0.26,h*0.22,240,0.18,[122,167,255]);
    glow(w*0.78,h*0.26,300,0.12,[208,166,255]);
    glow(w*0.55,h*0.85,360,0.10,[123,255,211]);

    ctx.globalAlpha = 0.12;
    ctx.strokeStyle = 'rgba(35,55,89,.65)';
    ctx.lineWidth = 1;
    const gap = 56;
    for(let x=0; x<w; x+=gap){ ctx.beginPath(); ctx.moveTo(x,0); ctx.lineTo(x,h); ctx.stroke(); }
    for(let y=0; y<h; y+=gap){ ctx.beginPath(); ctx.moveTo(0,y); ctx.lineTo(w,y); ctx.stroke(); }
    ctx.globalAlpha = 1;
  }

  function roundRect(x,y,w,h,r){
    const rr = Math.min(r, w/2, h/2);
    ctx.beginPath();
    ctx.moveTo(x+rr,y);
    ctx.arcTo(x+w,y,x+w,y+h,rr);
    ctx.arcTo(x+w,y+h,x,y+h,rr);
    ctx.arcTo(x,y+h,x,y,rr);
    ctx.arcTo(x,y,x+w,y,rr);
    ctx.closePath();
  }

  // Shared nodes
  const pts = Array.from({length: 48}, ()=>({x:Math.random(), y:Math.random(), r:Math.random()*1.2+0.6}));
  const hubs = [
    {x:0.22,y:0.32, label:'US'},
    {x:0.58,y:0.30, label:'EU'},
    {x:0.70,y:0.42, label:'ME'},
    {x:0.78,y:0.52, label:'CN'},
    {x:0.36,y:0.58, label:'SA'},
  ];

  // latency profiles affect flow turbulence & displayed latency
  function profileParams(){
    if(state.latProfile==='low') return {noise: 0.25, amp: 0.55, p95: 620};
    if(state.latProfile==='volatile') return {noise: 0.95, amp: 1.15, p95: 1040};
    return {noise: 0.55, amp: 0.85, p95: 780};
  }

  function drawMap(alpha, t){
    ctx.save(); ctx.globalAlpha = alpha;
    ctx.fillStyle = 'rgba(11,18,32,.55)';
    ctx.strokeStyle = 'rgba(35,55,89,.9)';
    ctx.lineWidth = 1.2;
    const frags = [
      [0.10,0.18,0.32,0.26],
      [0.46,0.16,0.26,0.28],
      [0.72,0.22,0.20,0.22],
      [0.18,0.50,0.28,0.30],
      [0.54,0.56,0.30,0.28],
    ];
    frags.forEach(([x,y,wf,hf])=>{
      const X=x*w, Y=y*h, W=wf*w, H=hf*h;
      roundRect(X,Y,W,H,22);
      ctx.fill(); ctx.stroke();
    });
    ctx.globalAlpha = alpha*0.7;
    ctx.fillStyle = 'rgba(233,240,255,.55)';
    pts.forEach(p=>{ ctx.beginPath(); ctx.arc(p.x*w,p.y*h,p.r,0,Math.PI*2); ctx.fill(); });
    ctx.globalAlpha = alpha*0.95;
    ctx.font = '12px ui-monospace, SFMono-Regular, Menlo, monospace';
    ctx.fillStyle = 'rgba(169,183,214,.95)';
    hubs.forEach(hb=>{
      const X=hb.x*w, Y=hb.y*h;
      ctx.fillText(hb.label, X+10, Y-8);
      ctx.strokeStyle='rgba(122,167,255,.55)';
      ctx.beginPath(); ctx.arc(X,Y,6,0,Math.PI*2); ctx.stroke();
      ctx.fillStyle='rgba(123,255,211,.18)';
      ctx.beginPath(); ctx.arc(X,Y,14,0,Math.PI*2); ctx.fill();
      ctx.fillStyle='rgba(169,183,214,.95)';
    });
    ctx.restore();
  }

  function drawSHA(alpha, t){
    ctx.save(); ctx.globalAlpha = alpha;
    const baseX = w*0.20, baseY = h*0.26;
    const cols=3, rows=2, gapX=w*0.22, gapY=h*0.20;
    ctx.strokeStyle='rgba(35,55,89,.9)';
    ctx.fillStyle='rgba(11,18,32,.55)';
    for(let r=0;r<rows;r++){
      for(let c=0;c<cols;c++){
        const x = baseX + c*gapX;
        const y = baseY + r*gapY;
        roundRect(x,y, w*0.18, h*0.14, 18);
        ctx.fill(); ctx.stroke();
        ctx.fillStyle='rgba(169,183,214,.92)';
        ctx.font='12px ui-monospace, SFMono-Regular, Menlo, monospace';
        ctx.fillText('Sovereign Host', x+14, y+30);
        ctx.fillStyle='rgba(169,183,214,.72)';
        ctx.fillText('Account · Pay · Risk', x+14, y+54);
        ctx.fillStyle='rgba(11,18,32,.55)';
      }
    }
    ctx.strokeStyle='rgba(122,167,255,.55)';
    ctx.lineWidth=1.6;
    for(let i=0;i<5;i++){
      const x1 = w*(0.22 + i*0.12);
      const y1 = h*0.12;
      const x2 = w*(0.28 + i*0.11);
      const y2 = h*0.80;
      ctx.globalAlpha = alpha*(0.25 + 0.15*Math.sin(t*0.9 + i));
      ctx.beginPath(); ctx.moveTo(x1,y1); ctx.bezierCurveTo(x1,y1+h*0.22,x2,y2-h*0.22,x2,y2); ctx.stroke();
    }
    ctx.restore();
  }

  // ===== Pseudo-3D cutaway architecture =====
  function drawCutaway(alpha, t){
    const depth = state.depth/100;      // 0.10..0.90
    const slice = state.slice/100;      // 0..1
    const persp = state.persp/100;      // 0.10..0.90

    const cx=w*0.52, cy=h*0.52;
    // camera tilt and parallax
    const tiltX = (persp-0.5)*0.8;
    const tiltY = (0.5-persp)*0.5;
    const zStep = 28 + depth*44;

    // layers: Client / Relay / Exit / Host / Settlement
    const layers = [
      {name:'Client', y:-140, w: 460, h: 86, color:'rgba(11,18,32,.55)', stroke:'rgba(35,55,89,.9)'},
      {name:'Relay Layer', y:-40, w: 560, h: 96, color:'rgba(11,18,32,.50)', stroke:'rgba(122,167,255,.40)'},
      {name:'Exit Layer', y:70, w: 600, h: 110, color:'rgba(11,18,32,.50)', stroke:'rgba(123,255,211,.22)'},
      {name:'Sovereign Host', y:200, w: 540, h: 96, color:'rgba(11,18,32,.55)', stroke:'rgba(35,55,89,.9)'},
      {name:'Settlement', y:320, w: 420, h: 86, color:'rgba(11,18,32,.60)', stroke:'rgba(208,166,255,.22)'},
    ];

    // slice plane: hide part of layers (like cutaway)
    const cutX = w*(0.18 + slice*0.58);

    ctx.save(); ctx.globalAlpha = alpha;
    // soft base shadow
    ctx.globalAlpha = alpha*0.22;
    ctx.fillStyle='rgba(0,0,0,.55)';
    ctx.beginPath(); ctx.ellipse(cx, cy+210, 260, 44, 0, 0, Math.PI*2); ctx.fill();

    // draw from back to front with z-offset
    for(let i=layers.length-1;i>=0;i--){
      const L = layers[i];
      const z = (layers.length-1-i) * zStep;
      const px = cx + tiltX*z;
      const py = cy + tiltY*z + L.y;
      const ww = L.w * (1 - persp*0.06);
      const hh = L.h * (1 - persp*0.04);

      // 3D top face hint
      ctx.globalAlpha = alpha*0.16;
      ctx.fillStyle = 'rgba(122,167,255,.12)';
      ctx.beginPath();
      ctx.moveTo(px-ww/2, py-hh/2);
      ctx.lineTo(px-ww/2+tiltX*zStep, py-hh/2+tiltY*zStep);
      ctx.lineTo(px+ww/2+tiltX*zStep, py-hh/2+tiltY*zStep);
      ctx.lineTo(px+ww/2, py-hh/2);
      ctx.closePath(); ctx.fill();

      // main block (with slice)
      ctx.globalAlpha = alpha;
      ctx.fillStyle = L.color;
      ctx.strokeStyle = L.stroke;
      ctx.lineWidth = 1.6;

      // if slice, clip left part away
      ctx.save();
      ctx.beginPath();
      ctx.rect(-10, -10, cutX, h+20);
      ctx.clip();

      roundRect(px-ww/2, py-hh/2, ww, hh, 18);
      ctx.fill(); ctx.stroke();

      ctx.fillStyle='rgba(169,183,214,.92)';
      ctx.font='12px ui-monospace, SFMono-Regular, Menlo, monospace';
      ctx.fillText(L.name, px-ww/2+16, py-hh/2+30);

      // micro labels
      ctx.fillStyle='rgba(169,183,214,.68)';
      ctx.font='12px ui-sans-serif, system-ui';
      const sub = (L.name==='Relay Layer')?'routing · resilience'
                : (L.name==='Exit Layer')?'local semantics · SLA'
                : (L.name==='Settlement')?'netting · proofs'
                : (L.name==='Sovereign Host')?'account · pay · risk'
                : 'calls · budgets';
      ctx.fillText(sub, px-ww/2+16, py-hh/2+54);
      ctx.restore();

      // side face hint (right)
      ctx.globalAlpha = alpha*0.12;
      ctx.fillStyle='rgba(0,0,0,.35)';
      ctx.beginPath();
      ctx.moveTo(px+ww/2, py-hh/2);
      ctx.lineTo(px+ww/2+tiltX*zStep, py-hh/2+tiltY*zStep);
      ctx.lineTo(px+ww/2+tiltX*zStep, py+hh/2+tiltY*zStep);
      ctx.lineTo(px+ww/2, py+hh/2);
      ctx.closePath(); ctx.fill();
    }

    // connect lines (client -> relay -> exit -> host -> settlement)
    ctx.globalAlpha = alpha*0.7;
    ctx.strokeStyle='rgba(123,255,211,.32)';
    ctx.lineWidth=2;
    const path = [
      {x: cx-180, y: cy-140},
      {x: cx-80,  y: cy-40},
      {x: cx+20,  y: cy+70},
      {x: cx+120, y: cy+200},
      {x: cx+60,  y: cy+320},
    ];
    ctx.beginPath();
    ctx.moveTo(path[0].x, path[0].y);
    for(let i=1;i<path.length;i++){
      const p=path[i];
      ctx.lineTo(p.x, p.y);
    }
    ctx.stroke();

    // pulses along path
    for(let i=0;i<7;i++){
      const p = ((t*0.35 + i*0.14)%1);
      const idx = Math.floor(p*(path.length-1));
      const lp = (p*(path.length-1))-idx;
      const a=path[idx], b=path[idx+1];
      const x=lerp(a.x,b.x,lp), y=lerp(a.y,b.y,lp);
      ctx.globalAlpha = alpha*(0.16 + 0.35*(1-lp));
      ctx.fillStyle='rgba(123,255,211,.75)';
      ctx.beginPath(); ctx.arc(x,y,3.2,0,Math.PI*2); ctx.fill();
    }

    ctx.restore();
  }

  // Flow visualization also shows latency distribution selection
  function drawFlow(alpha, t){
    const P = profileParams();
    ctx.save(); ctx.globalAlpha = alpha;

    // relay ring
    const cx=w*0.50, cy=h*0.36;
    ctx.strokeStyle='rgba(122,167,255,.55)';
    ctx.lineWidth=2;
    ctx.beginPath(); ctx.arc(cx,cy,72,0,Math.PI*2); ctx.stroke();
    ctx.globalAlpha = alpha*0.22;
    ctx.fillStyle='rgba(122,167,255,.18)';
    ctx.beginPath(); ctx.arc(cx,cy,110,0,Math.PI*2); ctx.fill();

    const exits = [
      {x:0.22,y:0.30,label:'Exit-US'},
      {x:0.78,y:0.28,label:'Exit-EU'},
      {x:0.80,y:0.62,label:'Exit-CN'},
      {x:0.22,y:0.64,label:'Exit-SA'},
    ];

    ctx.globalAlpha = alpha;
    exits.forEach((e,i)=>{
      const X=e.x*w, Y=e.y*h;
      roundRect(X-80,Y-34,160,68,18);
      ctx.fillStyle='rgba(11,18,32,.55)';
      ctx.strokeStyle='rgba(35,55,89,.9)';
      ctx.fill(); ctx.stroke();
      ctx.fillStyle='rgba(169,183,214,.92)';
      ctx.font='12px ui-monospace, SFMono-Regular, Menlo, monospace';
      ctx.fillText(e.label, X-62, Y-6);
      ctx.fillStyle='rgba(169,183,214,.68)';
      ctx.fillText('SLA · latency', X-62, Y+16);

      const phase = t*(0.9+P.noise) + i;
      ctx.strokeStyle='rgba(123,255,211,.42)';
      ctx.lineWidth=2;
      ctx.globalAlpha = alpha*(0.28 + 0.22*Math.sin(phase));
      ctx.beginPath();
      ctx.moveTo(cx,cy);
      const wob = Math.sin(phase*1.3)*16*P.amp;
      ctx.bezierCurveTo(cx+wob,cy+h*0.08, X-wob, Y-h*0.08, X, Y);
      ctx.stroke();
    });

    // mini latency distribution (right-bottom)
    ctx.globalAlpha = alpha*0.9;
    const bx=w*0.62, by=h*0.72, bw=w*0.30, bh=90;
    ctx.fillStyle='rgba(11,18,32,.45)';
    ctx.strokeStyle='rgba(35,55,89,.75)';
    roundRect(bx,by,bw,bh,18); ctx.fill(); ctx.stroke();
    ctx.fillStyle='rgba(169,183,214,.92)';
    ctx.font='12px ui-monospace, SFMono-Regular, Menlo, monospace';
    ctx.fillText('Latency distribution', bx+16, by+30);
    ctx.fillStyle='rgba(169,183,214,.70)';
    ctx.font='12px ui-sans-serif, system-ui';
    ctx.fillText(`P95 ≈ ${P.p95}ms · ${state.latProfile}`, bx+16, by+52);

    // histogram bars
    const bars=18;
    for(let i=0;i<bars;i++){
      const x = bx+16 + i*((bw-32)/bars);
      const noise = (Math.sin(t*1.4 + i*0.8) + 1)/2;
      let v = 0.25 + 0.65*noise;
      if(state.latProfile==='low') v *= 0.65;
      if(state.latProfile==='volatile') v *= 1.15;
      v = clamp(v, 0.08, 0.95);
      ctx.globalAlpha = alpha*(0.35 + 0.30*v);
      ctx.fillStyle='rgba(122,167,255,.35)';
      ctx.fillRect(x, by+bh-16-(bh-42)*v, 5, (bh-42)*v);
    }

    ctx.restore();
  }

  function drawShield(alpha, t){
    ctx.save(); ctx.globalAlpha = alpha;
    const cx=w*0.52, cy=h*0.46;
    ctx.strokeStyle='rgba(35,55,89,.85)';
    ctx.lineWidth=1.2;
    for(let r=60;r<260;r+=50){
      ctx.beginPath(); ctx.arc(cx,cy,r,0,Math.PI*2); ctx.stroke();
    }
    const ang = (t*0.8) % (Math.PI*2);
    ctx.fillStyle='rgba(122,167,255,.10)';
    ctx.beginPath(); ctx.moveTo(cx,cy); ctx.arc(cx,cy,240,ang-0.45,ang+0.45); ctx.closePath(); ctx.fill();

    ctx.globalAlpha = alpha*0.9;
    ctx.fillStyle='rgba(11,18,32,.62)';
    ctx.strokeStyle='rgba(123,255,211,.25)';
    ctx.lineWidth=2;
    const sx=cx-70, sy=cy-120;
    roundRect(sx,sy,140,170,24); ctx.fill(); ctx.stroke();
    ctx.fillStyle='rgba(169,183,214,.92)';
    ctx.font='14px ui-sans-serif, system-ui';
    ctx.fillText('Iron Dome 2.0', sx+20, sy+42);
    ctx.fillStyle='rgba(169,183,214,.70)';
    ctx.font='12px ui-monospace, SFMono-Regular, Menlo, monospace';
    ctx.fillText('detect → mitigate', sx+20, sy+74);
    ctx.fillText('evidence → RCA', sx+20, sy+94);
    ctx.fillText('payout / penalty', sx+20, sy+114);

    for(let i=0;i<7;i++){
      const a = i*0.9 + t*0.25;
      const rr = 60 + (i*24);
      const X = cx + Math.cos(a)*rr;
      const Y = cy + Math.sin(a)*rr;
      ctx.globalAlpha = alpha*(0.25 + 0.35*Math.sin(t + i));
      ctx.fillStyle='rgba(233,240,255,.85)';
      ctx.beginPath(); ctx.arc(X,Y,2.2,0,Math.PI*2); ctx.fill();
    }
    ctx.restore();
  }

  function drawHandshake(alpha, t){
    ctx.save(); ctx.globalAlpha = alpha;

    // curve reacts to risk score (higher risk => higher volatility)
    const risk = parseFloat((controls.riskScore && controls.riskScore.textContent) || '0.18');
    const amp = 22 + risk*70;

    ctx.strokeStyle='rgba(122,167,255,.55)';
    ctx.lineWidth=2.2;
    ctx.beginPath();
    for(let x=0;x<w;x+=6){
      const nx = x/w;
      const y = h*0.62 - Math.sin(nx*Math.PI*2 + t*0.9)*amp - Math.sin(nx*Math.PI*4)*10;
      if(x===0) ctx.moveTo(x,y); else ctx.lineTo(x,y);
    }
    ctx.stroke();

    const bx=w*0.18, by=h*0.18;
    ctx.fillStyle='rgba(11,18,32,.55)';
    ctx.strokeStyle='rgba(35,55,89,.9)';
    ctx.lineWidth=1.2;
    roundRect(bx,by,w*0.28,h*0.16,18); ctx.fill(); ctx.stroke();
    roundRect(w*0.54,by,w*0.28,h*0.16,18); ctx.fill(); ctx.stroke();

    ctx.fillStyle='rgba(169,183,214,.92)';
    ctx.font='12px ui-monospace, SFMono-Regular, Menlo, monospace';
    ctx.fillText(`Budget Freeze (NC): ${state.budgetNC}`, bx+16, by+42);
    ctx.fillText(`Stake Lock (NEUT): ${state.stakeNEUT}`, bx+16, by+66);

    ctx.fillText('Policy Hash', w*0.54+16, by+42);
    ctx.fillText('Session Proof', w*0.54+16, by+66);

    for(let i=0;i<6;i++){
      const p = ((t*0.6 + i*0.18) % 1);
      const x = w*0.46 + p*w*0.08;
      const y = by + h*0.08 + Math.sin(p*Math.PI)*8;
      ctx.globalAlpha = alpha*(0.12 + 0.38*(1-p));
      ctx.fillStyle='rgba(123,255,211,.65)';
      ctx.beginPath(); ctx.arc(x,y,3.2,0,Math.PI*2); ctx.fill();
    }

    // price label reacts to computed price
    const price = parseFloat((controls.priceNC && controls.priceNC.textContent) || '0.015');
    ctx.globalAlpha = alpha*0.85;
    ctx.fillStyle='rgba(11,18,32,.50)';
    ctx.strokeStyle='rgba(123,255,211,.20)';
    roundRect(w*0.34, h*0.76, 320, 64, 18); ctx.fill(); ctx.stroke();
    ctx.fillStyle='rgba(233,240,255,.95)';
    ctx.font='13px ui-monospace, SFMono-Regular, Menlo, monospace';
    ctx.fillText(`Price ≈ ${price.toFixed(3)} NC / call`, w*0.34+18, h*0.76+38);

    ctx.restore();
  }

  function drawTokens(alpha, t){
    ctx.save(); ctx.globalAlpha = alpha;
    const cx=w*0.50, cy=h*0.44;
    const r1=120, r2=190;
    ctx.strokeStyle='rgba(35,55,89,.85)';
    ctx.lineWidth=1.2;
    ctx.beginPath(); ctx.arc(cx,cy,r1,0,Math.PI*2); ctx.stroke();
    ctx.beginPath(); ctx.arc(cx,cy,r2,0,Math.PI*2); ctx.stroke();

    const a1=t*0.9, a2=-t*0.6;
    const n1={x:cx+Math.cos(a1)*r1, y:cy+Math.sin(a1)*r1, label:'NC', desc:'pricing / billing'};
    const n2={x:cx+Math.cos(a2)*r2, y:cy+Math.sin(a2)*r2, label:'NEUT', desc:'stake / guarantee'};

    // stake affects NEUT glow
    const stakeGlow = clamp(state.stakeNEUT/300, 0, 1);

    [n1,n2].forEach((n,i)=>{
      ctx.globalAlpha = alpha;
      ctx.fillStyle='rgba(11,18,32,.62)';
      ctx.strokeStyle= i===0 ? 'rgba(122,167,255,.55)' : `rgba(123,255,211,${0.22+0.25*stakeGlow})`;
      ctx.lineWidth=2;
      ctx.beginPath(); ctx.arc(n.x,n.y,34,0,Math.PI*2); ctx.fill(); ctx.stroke();
      ctx.globalAlpha = alpha*(0.10 + (i===1? stakeGlow*0.22 : 0.08));
      ctx.fillStyle='rgba(123,255,211,.65)';
      ctx.beginPath(); ctx.arc(n.x,n.y,56,0,Math.PI*2); ctx.fill();
      ctx.globalAlpha = alpha;
      ctx.fillStyle='rgba(233,240,255,.95)';
      ctx.font='14px ui-monospace, SFMono-Regular, Menlo, monospace';
      ctx.fillText(n.label, n.x-14, n.y+5);
      ctx.fillStyle='rgba(169,183,214,.70)';
      ctx.font='12px ui-sans-serif, system-ui';
      ctx.fillText(n.desc, n.x-52, n.y+56);
    });

    ctx.globalAlpha = alpha*0.55;
    ctx.strokeStyle='rgba(122,167,255,.45)';
    ctx.lineWidth=2;
    ctx.beginPath();
    ctx.moveTo(n2.x,n2.y);
    ctx.bezierCurveTo(cx,cy+h*0.20,cx,cy-h*0.20,n1.x,n1.y);
    ctx.stroke();
    ctx.restore();
  }

  function drawPool(alpha, t){
    ctx.save(); ctx.globalAlpha = alpha;
    ctx.strokeStyle='rgba(122,167,255,.55)';
    ctx.lineWidth=2.2;
    ctx.beginPath();
    ctx.moveTo(w*0.20,h*0.62);
    ctx.quadraticCurveTo(w*0.50,h*0.78,w*0.80,h*0.62);
    ctx.stroke();

    // payout curve reacts to deductible & slope
    const ded = state.deduct/60;
    const sl = state.slope/90;

    ctx.globalAlpha = alpha*0.18;
    ctx.fillStyle='rgba(123,255,211,.55)';
    ctx.beginPath();
    ctx.moveTo(w*0.20,h*0.62);
    ctx.quadraticCurveTo(w*0.50,h*0.78,w*0.80,h*0.62);
    ctx.lineTo(w*0.80,h*0.92);
    ctx.lineTo(w*0.20,h*0.92);
    ctx.closePath(); ctx.fill();

    // droplet impacts increase when slope high
    const drops = 8 + Math.round(sl*10);
    for(let i=0;i<drops;i++){
      const phase = (t*(0.30+sl*0.22) + i*0.11) % 1;
      const x = w*(0.26 + (i%6)*0.11);
      const y = h*(0.22 + phase*(0.50 + sl*0.10));
      ctx.globalAlpha = alpha*(0.18 + 0.32*(1-phase));
      ctx.fillStyle = 'rgba(233,240,255,.85)';
      ctx.beginPath(); ctx.arc(x,y,2.4,0,Math.PI*2); ctx.fill();
    }

    // deductible line indicator
    ctx.globalAlpha = alpha*0.75;
    ctx.strokeStyle='rgba(233,240,255,.35)';
    ctx.setLineDash([6,6]);
    const dy = h*(0.62 + (1-ded)*0.22);
    ctx.beginPath(); ctx.moveTo(w*0.18,dy); ctx.lineTo(w*0.82,dy); ctx.stroke();
    ctx.setLineDash([]);

    // label
    ctx.globalAlpha = alpha;
    ctx.fillStyle='rgba(11,18,32,.50)';
    ctx.strokeStyle='rgba(35,55,89,.75)';
    roundRect(w*0.12, h*0.14, 360, 78, 18); ctx.fill(); ctx.stroke();
    ctx.fillStyle='rgba(169,183,214,.92)';
    ctx.font='12px ui-monospace, SFMono-Regular, Menlo, monospace';
    ctx.fillText(`Deductible: ${state.deduct} · slope: ${state.slope}`, w*0.12+16, h*0.14+32);
    ctx.fillStyle='rgba(169,183,214,.70)';
    ctx.font='12px ui-sans-serif, system-ui';
    ctx.fillText('Pool health & payout boundary', w*0.12+16, h*0.14+54);

    ctx.restore();
  }

  function drawA2A(alpha, t){
    ctx.save(); ctx.globalAlpha = alpha;
    const nodes = 14;
    const center = {x:w*0.52, y:h*0.46};
    const arr = [];
    for(let i=0;i<nodes;i++){
      const ang = i*(Math.PI*2/nodes) + Math.sin(t*0.18)*0.6;
      const rr = 170 + 18*Math.sin(t*0.4 + i);
      arr.push({x:center.x + Math.cos(ang)*rr, y:center.y + Math.sin(ang)*rr});
    }
    ctx.lineWidth=1.4;
    for(let i=0;i<nodes;i++){
      for(let j=i+1;j<nodes;j++){
        if((i+j)%4!==0) continue;
        const a=arr[i], b=arr[j];
        const dist=Math.hypot(a.x-b.x,a.y-b.y);
        if(dist>260) continue;
        ctx.globalAlpha = alpha*(0.10 + 0.18*(1-dist/260));
        ctx.strokeStyle='rgba(122,167,255,.55)';
        ctx.beginPath(); ctx.moveTo(a.x,a.y); ctx.lineTo(b.x,b.y); ctx.stroke();
      }
    }
    ctx.globalAlpha = alpha;
    arr.forEach((n)=>{
      ctx.fillStyle='rgba(11,18,32,.62)';
      ctx.strokeStyle='rgba(35,55,89,.9)';
      ctx.lineWidth=1.2;
      ctx.beginPath(); ctx.arc(n.x,n.y,14,0,Math.PI*2); ctx.fill(); ctx.stroke();
      ctx.globalAlpha = alpha*0.24;
      ctx.fillStyle='rgba(123,255,211,.65)';
      ctx.beginPath(); ctx.arc(n.x,n.y,30,0,Math.PI*2); ctx.fill();
      ctx.globalAlpha = alpha;
    });
    ctx.fillStyle='rgba(11,18,32,.72)';
    ctx.strokeStyle='rgba(123,255,211,.25)';
    ctx.lineWidth=2;
    ctx.beginPath(); ctx.arc(center.x,center.y,44,0,Math.PI*2); ctx.fill(); ctx.stroke();
    ctx.fillStyle='rgba(233,240,255,.92)';
    ctx.font='13px ui-monospace, SFMono-Regular, Menlo, monospace';
    ctx.fillText('A2A', center.x-14, center.y+5);
    ctx.restore();
  }

  // Render loop with crossfade; additionally: when chapter 2 (Relay-Exit) is active, blend cutaway behind for pseudo-3D.
  let t = 0;
  let active = 0;
  let target = 0;
  let last = performance.now();

  function drawScene(i, alpha){
    if(i<0 || i>=scenes.length) return;
    const acc = scenes[i].accent;
    if(acc==='flow'){
      // flow + faint cutaway background for depth
      drawCutaway(alpha*0.45, t);
      drawFlow(alpha, t);
      return;
    }
    if(acc==='handshake'){
      drawCutaway(alpha*0.25, t);
      drawHandshake(alpha, t);
      return;
    }
    if(acc==='tokens'){
      drawCutaway(alpha*0.20, t);
      drawTokens(alpha, t);
      return;
    }
    if(acc==='pool'){
      drawCutaway(alpha*0.18, t);
      drawPool(alpha, t);
      return;
    }
    if(acc==='map'){ drawMap(alpha, t); return; }
    if(acc==='sha'){ drawSHA(alpha, t); return; }
    if(acc==='shield'){ drawShield(alpha, t); return; }
    if(acc==='a2a'){ drawA2A(alpha, t); return; }
  }

  function render(){
    const now = performance.now();
    const dt = Math.min(0.05, (now-last)/1000);
    last = now;
    t += dt;

    // smooth follow
    active += (target - active) * (1 - Math.pow(0.001, dt));

    clear();
    bg();

    const i0 = Math.floor(active);
    const frac = active - i0;
    const a0 = 1 - ease(clamp(frac,0,1));
    const a1 = ease(clamp(frac,0,1));

    // slight vignette for cinema
    drawScene(i0, a0);
    drawScene(i0+1, a1);

    // vignette
    ctx.save();
    ctx.globalAlpha = 0.55;
    const vg = ctx.createRadialGradient(w*0.50,h*0.45,120,w*0.50,h*0.45,520);
    vg.addColorStop(0,'rgba(0,0,0,0)');
    vg.addColorStop(1,'rgba(0,0,0,.55)');
    ctx.fillStyle = vg;
    ctx.fillRect(0,0,w,h);
    ctx.restore();

    requestAnimationFrame(render);
  }

  // Chapter activation
  const io = new IntersectionObserver((entries)=>{
    entries.forEach(e=>{
      if(!e.isIntersecting) return;
      const idx = parseInt(e.target.getAttribute('data-chapter')||'0',10);

      if(mode==='auto'){
        target = idx;
      } else {
        // manual mode: keep target but still update UI highlight
        target = idx;
      }

      chapters.forEach(c=>c.classList.toggle('active', c===e.target));
      dots.forEach(d=> d.classList.toggle('active', parseInt(d.dataset.i,10)===idx));

      if(overlay){
        overlay.querySelector('.k').textContent = scenes[idx].key;
        overlay.querySelector('.v').textContent = scenes[idx].val;
      }

      if(idx !== lastChapter){
        lastChapter = idx;
        flashCurtain();
      }

      // context-aware control emphasis: show relevant ctrl blocks by adding opacity
      const blocks = Array.from(document.querySelectorAll('.nnControls .ctrl'));
      blocks.forEach(b=> b.style.opacity = '0.55');
      if(idx===2) q('relay');
      if(idx===4) q('handshake');
      if(idx===6) q('pool');
      if(idx===2 || idx===4 || idx===5 || idx===6) q('arch'); // cutaway relevant
      function q(name){
        const el = document.querySelector(`.nnControls .ctrl[data-ctrl="${name}"]`);
        if(el) el.style.opacity = '1';
      }

      recompute();
    });
  }, {threshold: 0.55});

  chapters.forEach(c=>io.observe(c));

  // rail click scroll
  dots.forEach(d=>{
    d.addEventListener('click', ()=>{
      const idx = parseInt(d.dataset.i,10);
      const el = chapters.find(x=> parseInt(x.getAttribute('data-chapter')||'0',10)===idx);
      if(el) el.scrollIntoView({behavior:'smooth', block:'start'});
    });
  });

  // initial
  if(overlay){
    overlay.querySelector('.k').textContent = scenes[0].key;
    overlay.querySelector('.v').textContent = scenes[0].val;
  }
  recompute();
  requestAnimationFrame(render);
})();


/* ===== V6 Enhanced Motion Layer ===== */
(function(){
  const canvas = document.getElementById('storyCanvas');
  if(!canvas) return;
  const ctx = canvas.getContext('2d');
  let w=canvas.width, h=canvas.height;
  let lightT=0;

  function lightSweep(){
    w = canvas.width; h = canvas.height;
    lightT += 0.02;
    const x = (Math.sin(lightT)*0.5+0.5)*w;
    const grad = ctx.createRadialGradient(x,h*0.3,0,x,h*0.3,300);
    grad.addColorStop(0,"rgba(122,167,255,.12)");
    grad.addColorStop(1,"rgba(0,0,0,0)");
    ctx.fillStyle = grad;
    ctx.fillRect(0,0,w,h);
  }

  function motionBlur(){
    ctx.fillStyle="rgba(6,8,14,.05)";
    ctx.fillRect(0,0,w,h);
  }

  function enhancedLoop(){
    motionBlur();
    lightSweep();
    requestAnimationFrame(enhancedLoop);
  }

  enhancedLoop();
})();


/* ===== V7_ThreeStage: Full 3D Infrastructure Scene ===== */
(function(){
  const container = document.getElementById('threeStage');
  if(!container) return;

  const scene = new THREE.Scene();
  const camera = new THREE.PerspectiveCamera(55, container.clientWidth/container.clientHeight, 0.1, 2000);
  camera.position.set(0, 40, 160);

  const renderer = new THREE.WebGLRenderer({antialias:true, alpha:true});
  renderer.setSize(container.clientWidth, container.clientHeight);
  renderer.setPixelRatio(window.devicePixelRatio);
  container.appendChild(renderer.domElement);

  const controls = new THREE.OrbitControls(camera, renderer.domElement);
  controls.enableZoom = false;
  controls.enablePan = false;
  controls.autoRotate = true;
  controls.autoRotateSpeed = 0.4;

  const ambient = new THREE.AmbientLight(0x8899ff, 0.6);
  scene.add(ambient);

  const point = new THREE.PointLight(0x7aa7ff, 1.2);
  point.position.set(80,120,80);
  scene.add(point);

  // Network sphere core
  const coreGeo = new THREE.IcosahedronGeometry(28, 2);
  const coreMat = new THREE.MeshStandardMaterial({
    color: 0x0b1220,
    emissive: 0x7aa7ff,
    emissiveIntensity: 0.25,
    metalness:0.6,
    roughness:0.3,
    wireframe:false
  });
  const core = new THREE.Mesh(coreGeo, coreMat);
  scene.add(core);

  // Outer wireframe shell
  const shellGeo = new THREE.IcosahedronGeometry(48, 1);
  const shellMat = new THREE.MeshBasicMaterial({
    color:0x7aa7ff,
    wireframe:true,
    transparent:true,
    opacity:0.25
  });
  const shell = new THREE.Mesh(shellGeo, shellMat);
  scene.add(shell);

  // Orbiting nodes
  const nodes = [];
  for(let i=0;i<18;i++){
    const geo = new THREE.SphereGeometry(2.4, 16,16);
    const mat = new THREE.MeshStandardMaterial({color:0x7bffd3, emissive:0x7bffd3, emissiveIntensity:0.6});
    const m = new THREE.Mesh(geo, mat);
    const angle = (i/18)*Math.PI*2;
    m.position.set(Math.cos(angle)*70, (Math.random()-0.5)*30, Math.sin(angle)*70);
    scene.add(m);
    nodes.push(m);
  }

  // Animate
  function animate(){
    requestAnimationFrame(animate);
    core.rotation.y += 0.002;
    shell.rotation.y -= 0.0015;
    nodes.forEach((n,i)=>{
      n.position.applyAxisAngle(new THREE.Vector3(0,1,0), 0.002 + i*0.00002);
    });
    controls.update();
    renderer.render(scene,camera);
  }
  animate();

  window.addEventListener('resize', ()=>{
    camera.aspect = container.clientWidth/container.clientHeight;
    camera.updateProjectionMatrix();
    renderer.setSize(container.clientWidth, container.clientHeight);
  });
})();


/* ===== V8_CinematicEngine: Film-grade rendering ===== */
(function(){
  const container = document.getElementById('threeStage');
  if(!container) return;

  const scene = new THREE.Scene();
  const camera = new THREE.PerspectiveCamera(60, container.clientWidth/container.clientHeight, 0.1, 3000);
  camera.position.set(0, 60, 220);

  const renderer = new THREE.WebGLRenderer({antialias:true, alpha:true});
  renderer.setSize(container.clientWidth, container.clientHeight);
  renderer.setPixelRatio(window.devicePixelRatio);
  renderer.outputEncoding = THREE.sRGBEncoding;
  container.appendChild(renderer.domElement);

  // Postprocessing
  const composer = new THREE.EffectComposer(renderer);
  const renderPass = new THREE.RenderPass(scene, camera);
  composer.addPass(renderPass);

  const bloomPass = new THREE.UnrealBloomPass(
    new THREE.Vector2(container.clientWidth, container.clientHeight),
    1.2, 0.6, 0.85
  );
  composer.addPass(bloomPass);

  const ambient = new THREE.AmbientLight(0x99aaff, 0.7);
  scene.add(ambient);

  const dir = new THREE.DirectionalLight(0x7aa7ff, 1.4);
  dir.position.set(120,160,100);
  scene.add(dir);

  // Core object
  const coreGeo = new THREE.IcosahedronGeometry(36, 3);
  const coreMat = new THREE.MeshStandardMaterial({
    color:0x0b1220,
    emissive:0x7aa7ff,
    emissiveIntensity:0.6,
    metalness:0.8,
    roughness:0.2
  });
  const core = new THREE.Mesh(coreGeo, coreMat);
  scene.add(core);

  // Particle system (network cloud)
  const particles = new THREE.BufferGeometry();
  const count = 1200;
  const positions = new Float32Array(count*3);
  for(let i=0;i<count;i++){
    const r = 400*Math.random();
    const theta = Math.random()*Math.PI*2;
    const phi = Math.random()*Math.PI;
    positions[i*3] = r*Math.sin(phi)*Math.cos(theta);
    positions[i*3+1] = r*Math.sin(phi)*Math.sin(theta);
    positions[i*3+2] = r*Math.cos(phi);
  }
  particles.setAttribute('position', new THREE.BufferAttribute(positions,3));
  const pMat = new THREE.PointsMaterial({
    color:0x7bffd3,
    size:1.2,
    transparent:true,
    opacity:0.8
  });
  const pointCloud = new THREE.Points(particles, pMat);
  scene.add(pointCloud);

  // Camera cinematic path
  let camT = 0;

  function animate(){
    requestAnimationFrame(animate);
    camT += 0.002;

    camera.position.x = Math.sin(camT)*260;
    camera.position.z = Math.cos(camT)*260;
    camera.position.y = 80 + Math.sin(camT*0.6)*40;
    camera.lookAt(0,0,0);

    core.rotation.y += 0.003;
    core.rotation.x += 0.001;

    pointCloud.rotation.y -= 0.0008;

    composer.render();
  }
  animate();

  window.addEventListener('resize', ()=>{
    camera.aspect = container.clientWidth/container.clientHeight;
    camera.updateProjectionMatrix();
    renderer.setSize(container.clientWidth, container.clientHeight);
    composer.setSize(container.clientWidth, container.clientHeight);
  });
})();
