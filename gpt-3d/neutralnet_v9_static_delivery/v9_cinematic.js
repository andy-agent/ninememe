/**
 * NeutralNet V9 Cinematic Stage + Explainable Parameters
 * - Filmic tone mapping (ACES), restrained bloom, optional SSAO/DOF, subtle chromatic aberration
 * - Narrative chapters drive camera + morphology (deconstruct → aggregate → recompose)
 * - Financial-to-Visual mapping: Stake/Budget/Risk/Pool/Latency
 *
 * This script is intentionally framework-free (static deploy).
 */
(function(){
  const root = document;
  const container = root.getElementById('v9Stage');
  if(!container) return;

  const prefersReduced = window.matchMedia && window.matchMedia('(prefers-reduced-motion: reduce)').matches;
  const isMobile = window.matchMedia && window.matchMedia('(max-width: 980px)').matches;
  const lowPower = isMobile || (navigator.hardwareConcurrency && navigator.hardwareConcurrency <= 4);

  // --- Parameters (core + chapter drivers) ---
  const state = {
    stake: 420,        // NEUT
    budget: 1200,      // NC
    latency: 0.35,     // 0..1
    pool: 0.86,        // 0..1
    deductible: 0.18,  // 0..1
    sovereignty: 0.55, // 0..1
    threat: 0.25,      // 0..1
    agentDensity: 0.65 // 0..1
  };

  function clamp(v, a, b){ return Math.max(a, Math.min(b, v)); }
  function lerp(a,b,t){ return a + (b-a)*t; }

  function derived(){
    const stakeN = clamp(state.stake/1000, 0, 1);
    const budgetN = clamp(state.budget/5000, 0, 1);
    const pool = clamp(state.pool, 0, 1);
    const latency = clamp(state.latency, 0, 1);
    const deductible = clamp(state.deductible, 0, 1);

    // Risk is not a toy: increases with latency pressure + sovereignty fragmentation + deductible
    // decreases with stake and pool health.
    const risk = clamp(
      0.18
      + latency*0.42
      + state.sovereignty*0.18
      + deductible*0.14
      + state.threat*0.22
      + budgetN*0.12
      - stakeN*0.22
      - pool*0.16,
      0, 1
    );

    // "Price" here is illustrative for demo: expected NC cost per session including risk premium.
    const price = (state.budget * (0.0016 + risk*0.0032)) + (state.stake*0.00022);

    // P95 latency shaped by profile + risk (mitigation overhead) and improved by stake.
    const p95 = 180 + latency*620 + risk*260 - stakeN*120;

    // Pool health drift under risk and improves under stake.
    const poolHealth = clamp(pool*100 - risk*18 + stakeN*6, 0, 100);

    const pulseHz = 0.22 + budgetN*1.6 + (1-risk)*0.25;

    return { risk, price, p95, poolHealth, pulseHz, stakeN, budgetN };
  }

  // --- UI injection: Panel + Charts + Pills ---
  function fmtMoney(v){
    // locale aware
    try{
      const lang = document.documentElement.lang || 'zh-CN';
      return new Intl.NumberFormat(lang, { maximumFractionDigits: 0 }).format(v);
    }catch(e){
      return Math.round(v).toString();
    }
  }
  function fmtNum(v, digits=0){
    try{
      const lang = document.documentElement.lang || 'zh-CN';
      return new Intl.NumberFormat(lang, { maximumFractionDigits: digits, minimumFractionDigits: digits }).format(v);
    }catch(e){
      return v.toFixed(digits);
    }
  }

  const hudRisk = root.getElementById('v9HudRisk');
  const hudPrice = root.getElementById('v9HudPrice');
  const hudP95 = root.getElementById('v9HudP95');

  const panel = root.getElementById('v9ParamPanel');
  const chartSettlement = root.getElementById('v9ChartSettlement');
  const chartPayout = root.getElementById('v9ChartPayout');
  const chartLatency = root.getElementById('v9ChartLatency');

  function drawChartSettlement(){
    if(!chartSettlement) return;
    const { risk, pulseHz } = derived();
    const c = chartSettlement;
    const ctx = c.getContext('2d');
    const dpr = window.devicePixelRatio || 1;
    const w = c.clientWidth || 260, h = c.clientHeight || 86;
    c.width = Math.round(w*dpr); c.height = Math.round(h*dpr);
    ctx.setTransform(dpr,0,0,dpr,0,0);
    ctx.clearRect(0,0,w,h);

    // baseline
    ctx.globalAlpha = 0.7;
    ctx.strokeStyle = 'rgba(255,255,255,.12)';
    ctx.lineWidth = 1;
    ctx.beginPath();
    ctx.moveTo(0, h-14);
    ctx.lineTo(w, h-14);
    ctx.stroke();

    // pulses
    const t = performance.now()/1000;
    const pulses = 10;
    for(let i=0;i<pulses;i++){
      const x = ((t*pulseHz*22 + i*38) % (w+60)) - 60;
      const amp = lerp(10, 26, 1-risk);
      const y = h-14 - Math.sin((i*0.6+t*1.2))*amp*0.06;
      ctx.globalAlpha = 0.10 + (1-risk)*0.20;
      ctx.fillStyle = 'rgba(0,102,255,.95)';
      ctx.fillRect(x, y, 18, 2);
    }

    ctx.globalAlpha = 1;
  }

  function drawChartPayout(){
    if(!chartPayout) return;
    const { risk } = derived();
    const deductible = clamp(state.deductible, 0, 1);
    const c = chartPayout;
    const ctx = c.getContext('2d');
    const dpr = window.devicePixelRatio || 1;
    const w = c.clientWidth || 260, h = c.clientHeight || 86;
    c.width = Math.round(w*dpr); c.height = Math.round(h*dpr);
    ctx.setTransform(dpr,0,0,dpr,0,0);
    ctx.clearRect(0,0,w,h);

    const cap = 0.9 - risk*0.25;
    const slope = 0.7 + (1-deductible)*0.6;

    // axes
    ctx.strokeStyle = 'rgba(255,255,255,.10)';
    ctx.lineWidth = 1;
    ctx.beginPath();
    ctx.moveTo(10,10); ctx.lineTo(10,h-10); ctx.lineTo(w-10,h-10);
    ctx.stroke();

    // deductible line
    const dx = 10 + (w-20)*deductible;
    ctx.setLineDash([4,4]);
    ctx.strokeStyle = 'rgba(255,184,0,.45)';
    ctx.beginPath();
    ctx.moveTo(dx, 10);
    ctx.lineTo(dx, h-10);
    ctx.stroke();
    ctx.setLineDash([]);

    // curve
    ctx.strokeStyle = 'rgba(16,185,129,.75)';
    ctx.lineWidth = 2;
    ctx.beginPath();
    for(let i=0;i<=60;i++){
      const xN = i/60;
      const x = 10 + (w-20)*xN;
      let yN;
      if(xN < deductible) yN = 0;
      else{
        const z = (xN-deductible)/(1-deductible+1e-6);
        yN = cap*(1-Math.exp(-z*slope*3.2));
      }
      const y = (h-10) - (h-20)*yN;
      if(i===0) ctx.moveTo(x,y);
      else ctx.lineTo(x,y);
    }
    ctx.stroke();

    // cap marker
    ctx.globalAlpha = 0.9;
    ctx.fillStyle = 'rgba(16,185,129,.85)';
    ctx.fillRect(w-18, (h-10)-(h-20)*cap-1, 8, 3);
    ctx.globalAlpha = 1;
  }

  function drawChartLatency(){
    if(!chartLatency) return;
    const { p95, risk } = derived();
    const c = chartLatency;
    const ctx = c.getContext('2d');
    const dpr = window.devicePixelRatio || 1;
    const w = c.clientWidth || 260, h = c.clientHeight || 86;
    c.width = Math.round(w*dpr); c.height = Math.round(h*dpr);
    ctx.setTransform(dpr,0,0,dpr,0,0);
    ctx.clearRect(0,0,w,h);

    const max = 1200;
    const value = clamp(p95, 80, max);

    // bars
    const bars = 22;
    for(let i=0;i<bars;i++){
      const x = 10 + i*((w-20)/bars);
      const n = i/(bars-1);
      const g = Math.exp(-Math.pow((n - value/max)/0.12, 2));
      const bh = 6 + g*(h-26);
      ctx.globalAlpha = 0.08 + g*(0.30 + risk*0.20);
      ctx.fillStyle = 'rgba(59,130,246,1)';
      ctx.fillRect(x, (h-10)-bh, ((w-20)/bars)-2, bh);
    }
    ctx.globalAlpha = 1;

    // marker
    const mx = 10 + (w-20)*(value/max);
    ctx.strokeStyle = 'rgba(255,255,255,.22)';
    ctx.beginPath();
    ctx.moveTo(mx, 10);
    ctx.lineTo(mx, h-10);
    ctx.stroke();
  }

  function updateNumbers(){
    const d = derived();
    if(hudRisk) hudRisk.textContent = `${Math.round(d.risk*100)}/100`;
    if(hudPrice) hudPrice.textContent = `${fmtMoney(d.price)} NC`;
    if(hudP95) hudP95.textContent = `${Math.round(d.p95)} ms`;
    const elRisk = root.getElementById('v9ValRisk');
    const elPrice = root.getElementById('v9ValPrice');
    const elP95 = root.getElementById('v9ValP95');
    const elPool = root.getElementById('v9ValPool');
    if(elRisk) elRisk.textContent = `${Math.round(d.risk*100)}/100`;
    if(elPrice) elPrice.textContent = `${fmtMoney(d.price)} NC`;
    if(elP95) elP95.textContent = `${Math.round(d.p95)} ms`;
    if(elPool) elPool.textContent = `${fmtNum(d.poolHealth,1)}%`;
    const elStake = root.getElementById('v9ValStake');
    const elBudget = root.getElementById('v9ValBudget');
    const elLatency = root.getElementById('v9ValLatency');
    const elDed = root.getElementById('v9ValDeductible');
    if(elStake) elStake.textContent = `${fmtNum(state.stake,0)} NEUT`;
    if(elBudget) elBudget.textContent = `${fmtNum(state.budget,0)} NC`;
    if(elLatency) elLatency.textContent = `${fmtNum(state.latency,2)}`;
    if(elDed) elDed.textContent = `${fmtNum(state.deductible,2)}`;
  }

  function updateCharts(){
    drawChartSettlement();
    drawChartPayout();
    drawChartLatency();
  }

  function bindSlider(id, key, min, max, step){
    const el = root.getElementById(id);
    if(!el) return;
    el.min = String(min);
    el.max = String(max);
    el.step = String(step);
    el.value = String(state[key]);
    el.addEventListener('input', () => {
      state[key] = parseFloat(el.value);
      updateNumbers(); updateCharts();
      stage && stage.setParams(state, derived());
    });
  }

  // --- Three.js cinematic stage ---
  let stage = null;
  if(!prefersReduced && window.THREE){
    try{
      stage = createStage(container, state, derived, { lowPower });
    }catch(err){
      console.warn('[NeutralNet V9] 3D stage init failed:', err);
    }
  }

  // --- Bind panel sliders (if present) ---
  bindSlider('v9Stake', 'stake', 0, 1000, 10);
  bindSlider('v9Budget', 'budget', 0, 5000, 25);
  bindSlider('v9Latency', 'latency', 0, 1, 0.01);
  bindSlider('v9Pool', 'pool', 0.3, 1, 0.01);
  bindSlider('v9Deductible', 'deductible', 0, 0.6, 0.01);

  // initial paint
  updateNumbers(); updateCharts();
  stage && stage.setParams(state, derived());

  // --- Chapters wiring (scroll → chapter) ---
  const chapterEls = Array.from(root.querySelectorAll('.chapter'));
  const chapterIds = [
    'sovereignty','sha','relay_exit','iron_dome','handshake','tokenomics','risk_pool','a2a'
  ];

  chapterEls.forEach((el, idx) => {
    const id = chapterIds[idx] || `chapter_${idx+1}`;
    el.dataset.chapter = id;
    injectChapterControls(el, id);
  });

  function injectChapterControls(chEl, id){
    const isEn = ((document.documentElement.lang || '').toLowerCase().startsWith('en'));
    const openText = isEn ? 'Open in Console →' : '打开控制台 →';
    const viewText = isEn ? 'Protocol View' : '协议视图';

    const map = {
      sovereignty: { link: '/dashboard/projects/', param: { key: 'sovereignty', label: (isEn ? 'Sovereignty pressure' : '主权压力 Sovereignty pressure'), min:0, max:1, step:0.01,
        hint: (isEn
          ? 'Higher compliance/payment/network fencing increases fragmentation; the system must isolate harder and bridge more carefully.'
          : '合规/支付/网络围栏越强，碎片化越严重；系统需要更强的隔离与桥接。')
      } },

      sha: { link: '/dashboard/host-portal/', param: { key: 'stake', label: (isEn ? 'Stake (NEUT)' : 'NEUT 质押 Stake'), min:0, max:1000, step:10,
        hint: (isEn
          ? 'More NEUT stake increases executor credibility and SLA stability—less jitter, stronger links, clearer boundaries.'
          : 'NEUT 质押提升执行体的可信与稳定：更低波动、更强连线稳定性、更稳的 SLA 边界。')
      } },

      relay_exit: { link: '/dashboard/sessions/', param: { key: 'latency', label: (isEn ? 'Latency profile' : '延迟画像 Latency profile'), min:0, max:1, step:0.01,
        hint: (isEn
          ? 'Latency profile drives network turbulence and settlement pulse timing (P95 distribution).'
          : 'Latency profile 影响网络湍流与脉冲传播速度（P95 分布）。')
      } },

      iron_dome: { link: '/dashboard/incidents/', param: { key: 'threat', label: (isEn ? 'Threat level' : '威胁态势 Threat level'), min:0, max:1, step:0.01,
        hint: (isEn
          ? 'Higher threat level increases interception/mitigation pressure and makes evidence + RCA more critical.'
          : '威胁态势提高时：拦截/缓解强度提升，同时证据链与 RCA 重要性上升。')
      } },

      handshake: { link: '/dashboard/settlements/', param: { key: 'budget', label: (isEn ? 'Budget (NC)' : '预算 Budget（NC）'), min:0, max:5000, step:25,
        hint: (isEn
          ? 'Higher budget increases freeze/settlement frequency; risk premium and liquidation pressure become more visible.'
          : '预算冻结/结算频率随 Budget 上升；同时风险溢价与清算压力更明显。')
      } },

      tokenomics: { link: '/dashboard/billing/', param: { key: 'budget', label: (isEn ? 'Budget (NC)' : '预算 Budget（NC）'), min:0, max:5000, step:25,
        hint: (isEn
          ? 'As NC flow increases, the two-token rails intersect more often—pulses densify across the orbit.'
          : 'NC 计价与结算的流速提升时，双轨交汇更频繁，脉冲更密。')
      } },

      risk_pool: { link: '/dashboard/risk-pool/', param: { key: 'deductible', label: (isEn ? 'Deductible' : '免赔线 Deductible'), min:0, max:0.6, step:0.01,
        hint: (isEn
          ? 'Higher deductible improves pool solvency and stabilizes payouts; lower deductible improves UX but increases pool stress.'
          : '免赔线越高：赔付上限更可控，Pool health 更稳；越低：体验更好但偿付压力上升。')
      } },

      a2a: { link: '/dashboard/agents/', param: { key: 'agentDensity', label: (isEn ? 'Agent concurrency' : 'Agent 并发 Agent concurrency'), min:0, max:1, step:0.01,
        hint: (isEn
          ? 'Higher concurrency densifies the graph and accelerates budget flow; requires stricter identity, budget, settlement, and reputation constraints.'
          : '并发越高：图谱更密、预算流更快；需要更严的身份/预算/结算/声誉约束。')
      } }
    };;
    const cfg = map[id];
    if(!cfg) return;
    const link = isEn ? (`/en${cfg.link}`) : cfg.link;

    // Actions injection
    const stageInner = chEl.querySelector('.stage .inner') || chEl.querySelector('.stage') || chEl;
    const actions = document.createElement('div');
    actions.className = 'v9ChapterActions';
    actions.innerHTML = `
      <a class="btn primary" href="${link}">${openText}</a>
      <a class="btn ghost" href="${link}" data-link="true">${viewText}</a>
    `;
    stageInner.appendChild(actions);

    // Param injection
    const param = document.createElement('div');
    param.className = 'v9ChapterParam';
    const sliderId = `v9_${id}_slider`;
    param.innerHTML = `
      <div class="v9Field">
        <div class="row">
          <div class="label">${cfg.param.label}</div>
          <div class="value" id="${sliderId}_val"></div>
        </div>
        <input type="range" id="${sliderId}" />
        <div class="hint">${cfg.param.hint}</div>
      </div>
    `;
    stageInner.appendChild(param);

    const input = param.querySelector(`#${sliderId}`);
    const val = param.querySelector(`#${sliderId}_val`);
    input.min = String(cfg.param.min);
    input.max = String(cfg.param.max);
    input.step = String(cfg.param.step);

    const key = cfg.param.key;
    const is01 = (cfg.param.max <= 1.2);
    input.value = String(state[key]);
    function refresh(){
      val.textContent = is01 ? fmtNum(state[key], 2) : fmtNum(state[key], 0);
    }
    refresh();

    input.addEventListener('input', () => {
      state[key] = parseFloat(input.value);
      refresh();
      updateNumbers(); updateCharts();
      stage && stage.setParams(state, derived());
    });
  }

  // IntersectionObserver for chapter → stage
  if(stage && chapterEls.length){
    const obs = new IntersectionObserver((entries) => {
      entries.forEach(e => {
        if(e.isIntersecting && e.intersectionRatio > 0.55){
          const ch = e.target.dataset.chapter;
          if(ch) stage.setChapter(ch);
        }
      });
    }, { threshold: [0.2,0.4,0.55,0.7] });
    chapterEls.forEach(el => obs.observe(el));
  }

  // Resize
  window.addEventListener('resize', () => {
    stage && stage.resize();
    updateCharts();
  });

  // Charts animation tick
  function tickCharts(){
    updateCharts();
    requestAnimationFrame(tickCharts);
  }
  tickCharts();

  // -------- Stage implementation --------
  function createStage(container, params, deriveFn, opts){
    const { lowPower } = opts || {};
    const W = () => container.clientWidth || 800;
    const H = () => container.clientHeight || 420;

    const scene = new THREE.Scene();
    scene.fog = new THREE.Fog(0x0A0A0F, 70, 230);

    const camera = new THREE.PerspectiveCamera(50, W()/H(), 0.1, 2000);
    camera.position.set(0, 26, 86);

    const renderer = new THREE.WebGLRenderer({ antialias: !lowPower, alpha:true, powerPreference: lowPower ? 'low-power' : 'high-performance' });
    renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, lowPower ? 1.25 : 2));
    renderer.setSize(W(), H());
    renderer.toneMapping = THREE.ACESFilmicToneMapping;
    renderer.toneMappingExposure = 1.05;
    renderer.outputColorSpace = THREE.SRGBColorSpace;
    renderer.shadowMap.enabled = true;
    renderer.shadowMap.type = THREE.PCFSoftShadowMap;

    // mount
    renderer.domElement.className = 'v9StageCanvas';
    container.appendChild(renderer.domElement);

    // lights
    scene.add(new THREE.AmbientLight(0x9aa3b2, 0.22));
    const key = new THREE.DirectionalLight(0xffffff, 0.85);
    key.position.set(22, 38, 28);
    key.castShadow = true;
    key.shadow.mapSize.set(1024, 1024);
    key.shadow.camera.near = 1;
    key.shadow.camera.far = 160;
    key.shadow.camera.left = -60;
    key.shadow.camera.right = 60;
    key.shadow.camera.top = 60;
    key.shadow.camera.bottom = -60;
    scene.add(key);

    const rim = new THREE.DirectionalLight(0x3B82F6, 0.45);
    rim.position.set(-40, 20, -30);
    scene.add(rim);

    // contact plane
    const plane = new THREE.Mesh(
      new THREE.PlaneGeometry(220, 220),
      new THREE.ShadowMaterial({ opacity: 0.22 })
    );
    plane.rotation.x = -Math.PI/2;
    plane.position.y = -18;
    plane.receiveShadow = true;
    scene.add(plane);

    // particle texture
    const dotTex = new THREE.CanvasTexture(makeDotTexture());
    dotTex.needsUpdate = true;

    // network
    const count = lowPower ? 260 : 420;
    const positions = new Float32Array(count*3);
    const target = new Float32Array(count*3);
    const velocity = new Float32Array(count*3);

    for(let i=0;i<count;i++){
      const a = Math.random()*Math.PI*2;
      const r = 22 + Math.random()*18;
      positions[i*3+0] = Math.cos(a)*r;
      positions[i*3+1] = (Math.random()-0.5)*18;
      positions[i*3+2] = Math.sin(a)*r;
      target.set(positions.slice(i*3,i*3+3), i*3);
      velocity[i*3+0] = (Math.random()-0.5)*0.02;
      velocity[i*3+1] = (Math.random()-0.5)*0.02;
      velocity[i*3+2] = (Math.random()-0.5)*0.02;
    }

    const ptsGeo = new THREE.BufferGeometry();
    ptsGeo.setAttribute('position', new THREE.BufferAttribute(positions, 3));

    const ptsMat = new THREE.PointsMaterial({
      color: 0x3B82F6,
      size: lowPower ? 0.10 : 0.13,
      transparent: true,
      opacity: 0.85,
      map: dotTex,
      depthWrite: false,
      blending: THREE.AdditiveBlending
    });

    const points = new THREE.Points(ptsGeo, ptsMat);
    points.frustumCulled = false;
    scene.add(points);

    // lines
    const maxSeg = lowPower ? 1800 : 3200;
    const linePos = new Float32Array(maxSeg*2*3);
    const lineGeo = new THREE.BufferGeometry();
    lineGeo.setAttribute('position', new THREE.BufferAttribute(linePos, 3));

    const lineMat = new THREE.LineBasicMaterial({ color: 0x3B82F6, transparent:true, opacity: 0.10 });
    const lines = new THREE.LineSegments(lineGeo, lineMat);
    lines.frustumCulled = false;
    scene.add(lines);

    // chapter overlays
    const overlayGroup = new THREE.Group();
    scene.add(overlayGroup);

    const radar = makeRadar();
    overlayGroup.add(radar.group);

    const handshake = makeHandshakeBeam();
    overlayGroup.add(handshake.group);

    const tokenOrbits = makeTokenOrbits();
    overlayGroup.add(tokenOrbits.group);

    const riskShell = makeRiskShell();
    overlayGroup.add(riskShell.group);

    // composer
    const composer = (THREE.EffectComposer && THREE.RenderPass) ? new THREE.EffectComposer(renderer) : null;
    let bloomPass = null, ssaoPass = null, dofPass = null, rgbShift = null, copy = null;

    if(composer){
      composer.addPass(new THREE.RenderPass(scene, camera));

      if(THREE.SSAOPass && !lowPower){
        ssaoPass = new THREE.SSAOPass(scene, camera, W(), H());
        ssaoPass.kernelRadius = 16;
        ssaoPass.minDistance = 0.005;
        ssaoPass.maxDistance = 0.12;
        composer.addPass(ssaoPass);
      }

      if(THREE.BokehPass && !lowPower){
        dofPass = new THREE.BokehPass(scene, camera, { focus: 70.0, aperture: 0.00022, maxblur: 0.010 });
        composer.addPass(dofPass);
      }

      if(THREE.UnrealBloomPass){
        bloomPass = new THREE.UnrealBloomPass(new THREE.Vector2(W(), H()), 0.55, 0.55, 0.90);
        composer.addPass(bloomPass);
      }

      if(THREE.RGBShiftShader && THREE.ShaderPass && !lowPower){
        rgbShift = new THREE.ShaderPass(THREE.RGBShiftShader);
        rgbShift.uniforms['amount'].value = 0.00055; // very subtle
        composer.addPass(rgbShift);
      }

      if(THREE.ShaderPass && THREE.CopyShader){
        copy = new THREE.ShaderPass(THREE.CopyShader);
        copy.renderToScreen = true;
        composer.addPass(copy);
      }else{
        // fallback
        const last = composer.passes[composer.passes.length-1];
        if(last) last.renderToScreen = true;
      }
    }

    // camera spring
    const cam = {
      pos: camera.position.clone(),
      vel: new THREE.Vector3(0,0,0),
      tgt: new THREE.Vector3(0, 26, 86),
      look: new THREE.Vector3(0,0,0),
      lookVel: new THREE.Vector3(0,0,0),
      lookTgt: new THREE.Vector3(0,0,0)
    };

    // chapter layouts
    const layouts = buildLayouts(count);
    let active = 'sovereignty';

    function setChapter(ch){
      if(!layouts[ch]) return;
      active = ch;
      // copy new target
      target.set(layouts[ch].pos);
      // overlay toggles
      radar.group.visible = (ch === 'iron_dome');
      handshake.group.visible = (ch === 'handshake');
      tokenOrbits.group.visible = (ch === 'tokenomics');
      riskShell.group.visible = (ch === 'risk_pool');

      // camera targets
      const c = layouts[ch].cam;
      cam.tgt.set(c[0],c[1],c[2]);
      cam.lookTgt.set(0, 0, 0);

      // one-shot "climax" accent
      if(bloomPass){
        bloomPass.strength = (ch === 'a2a') ? 0.70 : 0.55;
      }
    }

    function setParams(p, d){
      // Financial-to-Visual mapping
      const stakeN = d.stakeN;
      const budgetN = d.budgetN;
      const risk = d.risk;
      const poolHealth = d.poolHealth/100;
      const latency = clamp(p.latency, 0, 1);

      // points glow & stability
      ptsMat.opacity = 0.70 + stakeN*0.20;
      ptsMat.size = (lowPower ? 0.10 : 0.13) * (0.95 + budgetN*0.10);

      // line intensity
      lineMat.opacity = 0.06 + stakeN*0.08 + (1-risk)*0.06;

      // turbulence (risk)
      turbulence = 0.015 + risk*0.05 + latency*0.03;

      // overlays
      radar.set(risk, p.threat);
      handshake.set(budgetN, stakeN);
      tokenOrbits.set(budgetN, risk);
      riskShell.set(poolHealth, risk);

      // post
      if(bloomPass){
        bloomPass.strength = 0.40 + stakeN*0.18 + (1-risk)*0.10;
        bloomPass.radius = 0.55;
        bloomPass.threshold = 0.90;
      }
      if(rgbShift){
        rgbShift.uniforms['amount'].value = lowPower ? 0.0 : (0.00042 + risk*0.00028);
      }
      if(dofPass){
        // focus moves with risk (more risk -> shallower DOF)
        const a = 0.00020 + risk*0.00035;
        dofPass.materialBokeh.uniforms['aperture'].value = a;
      }
      if(ssaoPass){
        ssaoPass.kernelRadius = 12 + risk*10;
      }
    }

    // connection calc pacing
    let frame = 0;
    let turbulence = 0.03;

    function updateConnections(){
      const pos = positions;
      const distLim = (active === 'a2a') ? 9.2 : (active === 'relay_exit' ? 7.2 : 6.4);
      const dist2 = distLim*distLim;

      let idx = 0;
      for(let i=0;i<count;i++){
        const ix = pos[i*3+0], iy = pos[i*3+1], iz = pos[i*3+2];
        for(let j=i+1;j<count;j++){
          const jx = pos[j*3+0], jy = pos[j*3+1], jz = pos[j*3+2];
          const dx = ix-jx, dy = iy-jy, dz = iz-jz;
          const d2 = dx*dx + dy*dy + dz*dz;
          if(d2 < dist2){
            if(idx >= linePos.length-6) break;
            linePos[idx++] = ix; linePos[idx++] = iy; linePos[idx++] = iz;
            linePos[idx++] = jx; linePos[idx++] = jy; linePos[idx++] = jz;
          }
        }
        if(idx >= linePos.length-6) break;
      }
      // clear rest
      for(let k=idx;k<linePos.length;k++) linePos[k] = 0;
      lineGeo.attributes.position.needsUpdate = true;
    }

    // animation loop
    let last = performance.now();
    function animate(now){
      const t = now*0.001;
      const dt = Math.min((now-last)/1000, 0.033); last = now;

      // morph + turbulence
      const d = deriveFn();
      const risk = d.risk;
      const stakeN = d.stakeN;

      for(let i=0;i<count;i++){
        const px = positions[i*3+0], py = positions[i*3+1], pz = positions[i*3+2];
        const tx = target[i*3+0], ty = target[i*3+1], tz = target[i*3+2];

        // stable core with stake; risk adds noise
        const k = 0.020 + stakeN*0.018;
        const nx = (Math.sin(t*0.7 + i*0.11) * turbulence) * (0.25 + risk);
        const ny = (Math.cos(t*0.6 + i*0.09) * turbulence) * (0.25 + risk);
        const nz = (Math.sin(t*0.5 + i*0.13) * turbulence) * (0.25 + risk);

        positions[i*3+0] = px + (tx - px)*k + nx;
        positions[i*3+1] = py + (ty - py)*k + ny;
        positions[i*3+2] = pz + (tz - pz)*k + nz;
      }
      ptsGeo.attributes.position.needsUpdate = true;

      // overlays animation
      radar.tick(t, risk);
      handshake.tick(t, risk);
      tokenOrbits.tick(t, risk);
      riskShell.tick(t, risk);

      // connections (not every frame)
      frame++;
      if(frame % (lowPower ? 3 : 2) === 0) updateConnections();

      // camera spring
      const spring = 22;
      const damping = 7;

      // slight breathing
      const breath = 0.6 + Math.sin(t*0.35)*0.55;
      const tgt = cam.tgt.clone().add(new THREE.Vector3(Math.sin(t*0.22)*0.5, 0.25*breath, Math.cos(t*0.18)*0.5));

      cam.vel.add(tgt.clone().sub(cam.pos).multiplyScalar(spring*dt));
      cam.vel.multiplyScalar(Math.exp(-damping*dt));
      cam.pos.add(cam.vel);

      camera.position.copy(cam.pos);
      camera.lookAt(cam.lookTgt);

      if(composer) composer.render();
      else renderer.render(scene, camera);

      requestAnimationFrame(animate);
    }

    if(!prefersReduced){
      setChapter('sovereignty');
      requestAnimationFrame(animate);
    }

    function resize(){
      const w = W(), h = H();
      camera.aspect = w/h;
      camera.updateProjectionMatrix();
      renderer.setSize(w, h);
      if(composer){
        composer.setSize(w, h);
        if(bloomPass) bloomPass.setSize(w, h);
        if(ssaoPass) ssaoPass.setSize(w, h);
      }
    }

    // initial connections
    updateConnections();

    return {
      resize,
      setChapter,
      setParams
    };
  }

  function makeDotTexture(){
    const c = document.createElement('canvas');
    c.width = 64; c.height = 64;
    const ctx = c.getContext('2d');
    const g = ctx.createRadialGradient(32,32,0,32,32,28);
    g.addColorStop(0, 'rgba(255,255,255,1)');
    g.addColorStop(0.25, 'rgba(255,255,255,0.65)');
    g.addColorStop(1, 'rgba(255,255,255,0)');
    ctx.fillStyle = g;
    ctx.beginPath();
    ctx.arc(32,32,28,0,Math.PI*2);
    ctx.fill();
    return c;
  }

  function buildLayouts(count){
    const layouts = {};
    function sphereFragment(){
      const a = new Float32Array(count*3);
      for(let i=0;i<count;i++){
        const u = Math.random();
        const v = Math.random();
        const theta = 2*Math.PI*u;
        const phi = Math.acos(2*v-1);
        const r = 28 + Math.random()*6;
        let x = r*Math.sin(phi)*Math.cos(theta);
        let y = r*Math.cos(phi);
        let z = r*Math.sin(phi)*Math.sin(theta);
        // fracture: remove a "corridor" and add offsets
        const cut = Math.sin(theta*3.0 + phi*1.4);
        x += cut*2.2;
        z += Math.cos(phi*4.0)*1.4;
        a[i*3+0]=x; a[i*3+1]=y*0.7; a[i*3+2]=z;
      }
      return a;
    }
    function clusters(){
      const centers = [
        [-18, 0, 10],
        [ 18, 0,  8],
        [-10, 0,-16],
        [ 12, 0,-18],
      ];
      const a = new Float32Array(count*3);
      for(let i=0;i<count;i++){
        const c = centers[i%centers.length];
        a[i*3+0] = c[0] + (Math.random()-0.5)*10;
        a[i*3+1] = (Math.random()-0.5)*10;
        a[i*3+2] = c[2] + (Math.random()-0.5)*10;
      }
      return a;
    }
    function layers(){
      const a = new Float32Array(count*3);
      for(let i=0;i<count;i++){
        const layer = (i%2===0) ? -10 : 10;
        a[i*3+0] = (Math.random()-0.5)*48;
        a[i*3+1] = layer + (Math.random()-0.5)*4;
        a[i*3+2] = (Math.random()-0.5)*28;
      }
      return a;
    }
    function ring(){
      const a = new Float32Array(count*3);
      for(let i=0;i<count;i++){
        const theta = (i/count)*Math.PI*2;
        const r = 32 + (Math.random()-0.5)*2.5;
        a[i*3+0] = Math.cos(theta)*r;
        a[i*3+1] = (Math.random()-0.5)*10;
        a[i*3+2] = Math.sin(theta)*r;
      }
      return a;
    }
    function handshake(){
      const a = new Float32Array(count*3);
      for(let i=0;i<count;i++){
        const side = (i%2===0) ? -1 : 1;
        a[i*3+0] = side*22 + (Math.random()-0.5)*10;
        a[i*3+1] = (Math.random()-0.5)*10;
        a[i*3+2] = (Math.random()-0.5)*12;
      }
      return a;
    }
    function doubleOrbit(){
      const a = new Float32Array(count*3);
      for(let i=0;i<count;i++){
        const ring = (i%2===0) ? 1 : 2;
        const theta = (i/count)*Math.PI*2*ring;
        const r = ring===1 ? 22 : 34;
        a[i*3+0] = Math.cos(theta)*r;
        a[i*3+1] = (Math.random()-0.5)*6;
        a[i*3+2] = Math.sin(theta)*r;
      }
      return a;
    }
    function shell(){
      const a = new Float32Array(count*3);
      for(let i=0;i<count;i++){
        const u = Math.random();
        const v = Math.random();
        const theta = 2*Math.PI*u;
        const phi = Math.acos(2*v-1);
        const r = 30 + (Math.random()-0.5)*1.2;
        let x = r*Math.sin(phi)*Math.cos(theta);
        let y = r*Math.cos(phi);
        let z = r*Math.sin(phi)*Math.sin(theta);
        // cracks: indent some band
        const crack = Math.sin(theta*4.0) * Math.cos(phi*2.5);
        x += crack*1.6;
        a[i*3+0]=x; a[i*3+1]=y*0.55; a[i*3+2]=z;
      }
      return a;
    }
    function cloud(){
      const a = new Float32Array(count*3);
      for(let i=0;i<count;i++){
        a[i*3+0] = (Math.random()-0.5)*58;
        a[i*3+1] = (Math.random()-0.5)*30;
        a[i*3+2] = (Math.random()-0.5)*46;
      }
      return a;
    }

    layouts.sovereignty = { pos: sphereFragment(), cam: [0, 26, 92] };
    layouts.sha = { pos: clusters(), cam: [10, 22, 78] };
    layouts.relay_exit = { pos: layers(), cam: [0, 48, 92] };
    layouts.iron_dome = { pos: ring(), cam: [0, 38, 82] };
    layouts.handshake = { pos: handshake(), cam: [0, 16, 74] };
    layouts.tokenomics = { pos: doubleOrbit(), cam: [0, 22, 88] };
    layouts.risk_pool = { pos: shell(), cam: [0, 18, 76] };
    layouts.a2a = { pos: cloud(), cam: [0, 34, 104] };
    return layouts;
  }

  function makeRadar(){
    const group = new THREE.Group();
    group.visible = false;

    // ring
    const ringGeo = new THREE.RingGeometry(18, 28, 64);
    const ringMat = new THREE.MeshBasicMaterial({ color: 0x10B981, transparent:true, opacity:0.18, side:THREE.DoubleSide });
    const ring = new THREE.Mesh(ringGeo, ringMat);
    ring.rotation.x = -Math.PI/2;
    ring.position.y = -2;
    group.add(ring);

    // sweep
    const sweepGeo = new THREE.CircleGeometry(28, 64, 0, Math.PI/10);
    const sweepMat = new THREE.MeshBasicMaterial({ color: 0x10B981, transparent:true, opacity:0.14, side:THREE.DoubleSide });
    const sweep = new THREE.Mesh(sweepGeo, sweepMat);
    sweep.rotation.x = -Math.PI/2;
    sweep.position.y = -1.9;
    group.add(sweep);

    return {
      group,
      set: (risk, threat) => {
        ringMat.opacity = 0.10 + (1-risk)*0.12;
        sweepMat.opacity = 0.06 + threat*0.20;
      },
      tick: (t, risk) => {
        sweep.rotation.z = t*0.65 + risk*0.35;
      }
    };
  }

  function makeHandshakeBeam(){
    const group = new THREE.Group();
    group.visible = false;

    const geo = new THREE.CylinderGeometry(0.22, 0.22, 52, 18, 1, true);
    const mat = new THREE.MeshBasicMaterial({ color: 0x3B82F6, transparent:true, opacity:0.12, side:THREE.DoubleSide });
    const beam = new THREE.Mesh(geo, mat);
    beam.rotation.z = Math.PI/2;
    beam.position.y = 0;
    group.add(beam);

    const lockGeo = new THREE.TorusGeometry(2.6, 0.16, 12, 42);
    const lockMat = new THREE.MeshBasicMaterial({ color: 0x8B5CF6, transparent:true, opacity:0.22 });
    const lockA = new THREE.Mesh(lockGeo, lockMat);
    lockA.position.set(-22, 0, 0);
    const lockB = lockA.clone();
    lockB.position.set(22, 0, 0);
    group.add(lockA); group.add(lockB);

    return {
      group,
      set: (budgetN, stakeN) => {
        mat.opacity = 0.06 + budgetN*0.22;
        lockMat.opacity = 0.12 + stakeN*0.25;
      },
      tick: (t, risk) => {
        beam.material.opacity = beam.material.opacity * (0.85 + 0.15*Math.sin(t*2.0));
        lockA.rotation.x = t*0.9;
        lockB.rotation.y = t*0.9;
      }
    };
  }

  function makeTokenOrbits(){
    const group = new THREE.Group();
    group.visible = false;

    const ring1 = new THREE.Mesh(
      new THREE.TorusGeometry(22, 0.08, 10, 160),
      new THREE.MeshBasicMaterial({ color: 0x3B82F6, transparent:true, opacity:0.16 })
    );
    ring1.rotation.x = Math.PI/2;
    group.add(ring1);

    const ring2 = new THREE.Mesh(
      new THREE.TorusGeometry(34, 0.08, 10, 180),
      new THREE.MeshBasicMaterial({ color: 0x8B5CF6, transparent:true, opacity:0.14 })
    );
    ring2.rotation.x = Math.PI/2;
    ring2.rotation.y = Math.PI/5;
    group.add(ring2);

    return {
      group,
      set: (budgetN, risk) => {
        ring1.material.opacity = 0.10 + budgetN*0.18;
        ring2.material.opacity = 0.08 + (1-risk)*0.16;
      },
      tick: (t, risk) => {
        ring1.rotation.z = t*0.25;
        ring2.rotation.z = -t*0.18;
      }
    };
  }

  function makeRiskShell(){
    const group = new THREE.Group();
    group.visible = false;

    const geo = new THREE.SphereGeometry(30.5, 34, 26);
    const mat = new THREE.MeshBasicMaterial({ color: 0x10B981, wireframe:true, transparent:true, opacity:0.10 });
    const shell = new THREE.Mesh(geo, mat);
    shell.scale.set(1, 0.55, 1);
    group.add(shell);

    return {
      group,
      set: (poolHealth, risk) => {
        // cracks intensity: lower health -> brighter cracks (still restrained)
        mat.opacity = 0.06 + (1-poolHealth)*0.18 + risk*0.10;
      },
      tick: (t, risk) => {
        shell.rotation.y = t*0.12;
        shell.rotation.x = Math.sin(t*0.12)*0.04;
      }
    };
  }

})();
