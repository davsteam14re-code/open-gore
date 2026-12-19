/* ============================================================
   OPEN GORE - sandbox de gore 3D com fisica
   Three.js local (lib/three.min.js, r149) + fisica propria.
   Comentado em pt-BR.
   ============================================================ */
(() => {
  'use strict';

  // ------------------------------------------------------------
  // Utilidades gerais
  // ------------------------------------------------------------
  const $ = (sel, root = document) => root.querySelector(sel);
  const $$ = (sel, root = document) => [...root.querySelectorAll(sel)];
  const clamp = (v, a, b) => Math.max(a, Math.min(b, v));
  const lerp = (a, b, t) => a + (b - a) * t;
  const damp = (a, b, l, dt) => lerp(a, b, 1 - Math.exp(-l * dt));
  const rand = (a = 0, b = 1) => a + Math.random() * (b - a);
  const randInt = (a, b) => Math.floor(rand(a, b + 1));
  const pick = (arr) => arr[(Math.random() * arr.length) | 0];
  const chance = (p) => Math.random() < p;
  const TAU = Math.PI * 2;

  // ------------------------------------------------------------
  // Estado global
  // ------------------------------------------------------------
  const params = new URLSearchParams(location.search);

  const state = {
    mode: 'menu',            // menu | play | surgery
    mapId: 'room',
    weapon: 0,
    camMode: 'fp',           // fp (primeira pessoa) | tp (terceira pessoa)
    locked: false,
    muted: false,
    volume: 0.8,
    stats: { blood: 0, limbs: 0, heads: 0 },
    hitstop: 0,
    shake: 0,
    hurt: 0,
    playerHP: 100,
    time: 0,
    fps: 60,
  };

  // Parâmetros de debug/validacao (usados tambem pelos screenshots headless)
  const debug = {
    auto: params.get('auto') === '1',
    third: params.get('third') === '1',
    surgery: params.get('surgery') === '1',
    open: params.get('open') === '1',
    suture: parseFloat(params.get('suture') || '0'),
    demo: params.get('demo') === '1',
    map: params.get('map'),
    zombie: params.get('zombie') === '1',
    lowfx: params.get('lowfx') === '1',
    nothumbs: params.get('nothumbs') === '1',
  };
  if (debug.map) state.mapId = debug.map;

  // ------------------------------------------------------------
  // Renderer, cena e camera
  // ------------------------------------------------------------
  const host = $('#game');
  let renderer;
  try {
    renderer = new THREE.WebGLRenderer({ antialias: true, powerPreference: 'high-performance' });
  } catch (err) {
    $('#webgl-error').classList.remove('hidden');
    throw err;
  }
  renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, 1.75));
  renderer.setSize(window.innerWidth, window.innerHeight);
  renderer.shadowMap.enabled = true;
  renderer.shadowMap.type = THREE.PCFSoftShadowMap;
  if ('outputEncoding' in renderer) renderer.outputEncoding = THREE.sRGBEncoding;
  renderer.toneMapping = THREE.ACESFilmicToneMapping;
  renderer.toneMappingExposure = 1.05;
  if (debug.lowfx) {
    // modo leve para validacao headless / GPUs fracas
    renderer.shadowMap.enabled = false;
    renderer.setPixelRatio(1);
  }
  host.appendChild(renderer.domElement);

  const scene = new THREE.Scene();
  scene.background = new THREE.Color(0x14161b);

  const camera = new THREE.PerspectiveCamera(74, window.innerWidth / window.innerHeight, 0.03, 420);
  camera.rotation.order = 'YXZ';
  scene.add(camera);

  const clock = new THREE.Clock();

  // Vetores temporarios reutilizados (evita alocacao por frame)
  const tmpV = new THREE.Vector3();
  const tmpV2 = new THREE.Vector3();
  const tmpV3 = new THREE.Vector3();
  const tmpQ = new THREE.Quaternion();
  const ray = new THREE.Raycaster();

  window.addEventListener('resize', () => {
    camera.aspect = window.innerWidth / window.innerHeight;
    camera.updateProjectionMatrix();
    renderer.setSize(window.innerWidth, window.innerHeight);
  });

  // ------------------------------------------------------------
  // Texturas procedurais (canvas) - concreto, tijolo, asfalto...
  // ------------------------------------------------------------
  const texCache = new Map();

  function makeTexture(key, w, h, draw, opts = {}) {
    if (texCache.has(key)) return texCache.get(key);
    const c = document.createElement('canvas');
    c.width = w; c.height = h;
    const g = c.getContext('2d');
    draw(g, w, h);
    const t = new THREE.CanvasTexture(c);
    t.wrapS = t.wrapT = THREE.RepeatWrapping;
    if (opts.srgb !== false) t.encoding = THREE.sRGBEncoding;
    t.anisotropy = Math.min(8, renderer.capabilities.getMaxAnisotropy());
    texCache.set(key, t);
    return t;
  }

  // Repete uma textura sem alterar a original em cache
  function texRepeat(tex, x, y) {
    const t = tex.clone();
    t.needsUpdate = true;
    t.wrapS = t.wrapT = THREE.RepeatWrapping;
    t.repeat.set(x, y);
    return t;
  }

  function speckle(g, w, h, n, colors, rmin, rmax, alpha = 1) {
    for (let i = 0; i < n; i++) {
      g.globalAlpha = alpha * rand(0.12, 0.9);
      g.fillStyle = pick(colors);
      const r = rand(rmin, rmax);
      g.beginPath();
      g.arc(rand(0, w), rand(0, h), r, 0, TAU);
      g.fill();
    }
    g.globalAlpha = 1;
  }

  function scratches(g, w, h, n, color, alpha = 0.2) {
    g.strokeStyle = color;
    g.globalAlpha = alpha;
    for (let i = 0; i < n; i++) {
      g.lineWidth = rand(0.5, 1.6);
      g.beginPath();
      const x = rand(0, w), y = rand(0, h);
      g.moveTo(x, y);
      g.lineTo(x + rand(-60, 60), y + rand(-8, 8));
      g.stroke();
    }
    g.globalAlpha = 1;
  }

  const TEX = {
    concrete: () => makeTexture('concrete', 512, 512, (g, w, h) => {
      g.fillStyle = '#b7babd'; g.fillRect(0, 0, w, h);
      speckle(g, w, h, 5200, ['#a2a5a9', '#c7cacd', '#8f9296', '#d3d5d7'], 0.4, 2.4, 0.5);
      scratches(g, w, h, 26, '#7e8286', 0.12);
      g.strokeStyle = 'rgba(90,94,98,.35)'; g.lineWidth = 2;
      for (let i = 1; i < 4; i++) {
        g.beginPath(); g.moveTo(i * w / 4, 0); g.lineTo(i * w / 4, h); g.stroke();
        g.beginPath(); g.moveTo(0, i * h / 4); g.lineTo(w, i * h / 4); g.stroke();
      }
      // manchas de sujeira
      for (let i = 0; i < 6; i++) {
        const gr = g.createRadialGradient(rand(0, w), rand(0, h), 2, rand(0, w), rand(0, h), rand(30, 90));
        gr.addColorStop(0, 'rgba(80,84,88,.16)');
        gr.addColorStop(1, 'rgba(80,84,88,0)');
        g.fillStyle = gr; g.fillRect(0, 0, w, h);
      }
    }),
    brick: (palette = 'warm') => makeTexture('brick-' + palette, 512, 512, (g, w, h) => {
      g.fillStyle = '#cfcac0'; g.fillRect(0, 0, w, h);
      const bw = 64, bh = 32, gap = 3;
      const cols = palette === 'warm'
        ? ['#9a6650', '#8c5a45', '#a06e57', '#7f4f3d', '#95614a']
        : ['#7d7a74', '#6d6a64', '#88847c', '#75726c'];
      for (let y = 0; y < h; y += bh) {
        const off = ((y / bh) | 0) % 2 ? bw / 2 : 0;
        for (let x = -bw; x < w + bw; x += bw) {
          g.fillStyle = pick(cols);
          g.fillRect(x + off + gap, y + gap, bw - gap * 2, bh - gap * 2);
          g.fillStyle = 'rgba(0,0,0,.07)';
          g.fillRect(x + off + gap, y + bh - gap - 3, bw - gap * 2, 3);
        }
      }
      speckle(g, w, h, 2200, ['#000', '#fff', '#5a3a2c'], 0.3, 1.6, 0.14);
    }),
    asphalt: () => makeTexture('asphalt', 512, 512, (g, w, h) => {
      g.fillStyle = '#55575b'; g.fillRect(0, 0, w, h);
      speckle(g, w, h, 7000, ['#43454a', '#67696d', '#3c3e42', '#727479'], 0.4, 1.8, 0.7);
      scratches(g, w, h, 18, '#2f3135', 0.18);
      // rachaduras
      g.strokeStyle = 'rgba(32,34,38,.55)'; g.lineWidth = 1.4;
      for (let i = 0; i < 5; i++) {
        g.beginPath();
        let x = rand(0, w), y = rand(0, h);
        g.moveTo(x, y);
        for (let j = 0; j < 8; j++) { x += rand(-26, 26); y += rand(8, 30); g.lineTo(x, y); }
        g.stroke();
      }
    }),
    sand: () => makeTexture('sand', 512, 512, (g, w, h) => {
      g.fillStyle = '#c9b184'; g.fillRect(0, 0, w, h);
      speckle(g, w, h, 5200, ['#b59d70', '#d8c295', '#a8905f', '#e0cda4'], 0.4, 2, 0.5);
      // ondulacoes do deserto
      g.strokeStyle = 'rgba(150,128,84,.22)';
      for (let i = 0; i < 12; i++) {
        g.lineWidth = rand(2, 7);
        g.beginPath();
        const y = rand(0, h);
        g.moveTo(0, y);
        g.bezierCurveTo(w * 0.3, y + rand(-24, 24), w * 0.7, y + rand(-24, 24), w, y + rand(-14, 14));
        g.stroke();
      }
    }),
    metal: () => makeTexture('metal', 512, 512, (g, w, h) => {
      g.fillStyle = '#8b9197'; g.fillRect(0, 0, w, h);
      for (let i = 0; i < 900; i++) {
        g.globalAlpha = rand(0.03, 0.12);
        g.strokeStyle = chance(0.5) ? '#fff' : '#3a3f44';
        g.beginPath();
        const y = rand(0, h);
        g.moveTo(rand(0, w), y); g.lineTo(rand(0, w), y + rand(-1, 1)); g.stroke();
      }
      g.globalAlpha = 1;
      // paineis
      g.strokeStyle = 'rgba(40,44,48,.55)'; g.lineWidth = 3;
      for (let i = 1; i < 4; i++) { g.beginPath(); g.moveTo(0, i * h / 4); g.lineTo(w, i * h / 4); g.stroke(); }
      // rebites
      g.fillStyle = '#5d6268';
      for (let y = 16; y < h; y += 64) for (let x = 16; x < w; x += 64) {
        g.beginPath(); g.arc(x, y, 3, 0, TAU); g.fill();
        g.fillStyle = 'rgba(255,255,255,.25)'; g.beginPath(); g.arc(x - 1, y - 1, 1.4, 0, TAU); g.fill();
        g.fillStyle = '#5d6268';
      }
      speckle(g, w, h, 350, ['#6b4a36', '#4c5257'], 0.6, 3.5, 0.18); // ferrugem
    }),
    tile: () => makeTexture('tile', 512, 512, (g, w, h) => {
      g.fillStyle = '#d9dcda'; g.fillRect(0, 0, w, h);
      const s = 64;
      for (let y = 0; y < h; y += s) for (let x = 0; x < w; x += s) {
        g.fillStyle = chance(0.5) ? '#e7e9e7' : '#dfe2e0';
        g.fillRect(x + 2, y + 2, s - 4, s - 4);
        g.fillStyle = 'rgba(255,255,255,.16)';
        g.fillRect(x + 3, y + 3, s - 6, 3);
      }
      g.strokeStyle = 'rgba(140,146,146,.55)'; g.lineWidth = 2;
      for (let i = 0; i <= w; i += s) {
        g.beginPath(); g.moveTo(i, 0); g.lineTo(i, h); g.stroke();
        g.beginPath(); g.moveTo(0, i); g.lineTo(w, i); g.stroke();
      }
      speckle(g, w, h, 900, ['#9aa09e', '#c4c8c5'], 0.4, 1.6, 0.2);
    }),
    wood: () => makeTexture('wood', 512, 512, (g, w, h) => {
      g.fillStyle = '#7c5a3c'; g.fillRect(0, 0, w, h);
      const plank = 64;
      for (let y = 0; y < h; y += plank) {
        g.fillStyle = `hsl(${randInt(24, 34)}, ${randInt(28, 40)}%, ${randInt(30, 42)}%)`;
        g.fillRect(0, y, w, plank - 2);
        for (let i = 0; i < 26; i++) {
          g.strokeStyle = 'rgba(40,24,12,.18)';
          g.lineWidth = rand(0.5, 1.4);
          g.beginPath();
          const yy = y + rand(2, plank - 4);
          g.moveTo(0, yy);
          g.bezierCurveTo(w * 0.3, yy + rand(-3, 3), w * 0.7, yy + rand(-3, 3), w, yy + rand(-2, 2));
          g.stroke();
        }
        g.strokeStyle = 'rgba(20,12,6,.5)'; g.lineWidth = 2;
        g.beginPath(); g.moveTo(0, y + plank - 1); g.lineTo(w, y + plank - 1); g.stroke();
      }
    }),
    wallpaper: () => makeTexture('wallpaper', 512, 512, (g, w, h) => {
      g.fillStyle = '#8d8f84'; g.fillRect(0, 0, w, h);
      g.strokeStyle = 'rgba(255,255,255,.08)';
      for (let x = 0; x < w; x += 32) { g.beginPath(); g.moveTo(x, 0); g.lineTo(x, h); g.stroke(); }
      for (let y = 0; y < h; y += 48) {
        for (let x = 0; x < w; x += 64) {
          g.fillStyle = 'rgba(60,64,54,.18)';
          g.beginPath(); g.arc(x + 16, y + 20, 7, 0, TAU); g.fill();
          g.beginPath(); g.arc(x + 42, y + 34, 4, 0, TAU); g.fill();
        }
      }
      // descolando / manchado
      for (let i = 0; i < 8; i++) {
        g.fillStyle = 'rgba(50,48,40,.12)';
        g.beginPath(); g.ellipse(rand(0, w), rand(0, h), rand(14, 60), rand(8, 30), rand(0, TAU), 0, TAU); g.fill();
      }
      speckle(g, w, h, 1200, ['#6f7268', '#a2a496'], 0.4, 1.6, 0.2);
    }),
    plaster: () => makeTexture('plaster', 512, 512, (g, w, h) => {
      g.fillStyle = '#c9c4b8'; g.fillRect(0, 0, w, h);
      speckle(g, w, h, 2600, ['#b8b3a6', '#d8d4c8', '#a9a497'], 0.5, 3, 0.35);
      scratches(g, w, h, 20, '#8f8a7e', 0.1);
    }),
    // fachada de predio com janelas (usada na Cidade)
    facade: (kind = 'brick') => makeTexture('facade-' + kind, 256, 256, (g, w, h) => {
      if (kind === 'brick') {
        g.fillStyle = '#9a6650'; g.fillRect(0, 0, w, h);
        const bw = 32, bh = 16;
        for (let y = 0; y < h; y += bh) {
          const off = ((y / bh) | 0) % 2 ? bw / 2 : 0;
          for (let x = -bw; x < w + bw; x += bw) {
            g.fillStyle = `hsl(${randInt(12, 22)}, ${randInt(26, 40)}%, ${randInt(32, 44)}%)`;
            g.fillRect(x + off + 1, y + 1, bw - 2, bh - 2);
          }
        }
      } else {
        g.fillStyle = '#b9b2a4'; g.fillRect(0, 0, w, h);
        speckle(g, w, h, 1400, ['#a8a294', '#c9c3b5', '#8f8a7c'], 0.4, 2.2, 0.4);
      }
      const cols = 4, rows = 4, cw = w / cols, chh = h / rows;
      for (let r = 0; r < rows; r++) {
        for (let c = 0; c < cols; c++) {
          const x = c * cw + cw * 0.22, y = r * chh + chh * 0.2, ww = cw * 0.56, hh = chh * 0.5;
          g.fillStyle = '#2a3138'; g.fillRect(x - 3, y - 3, ww + 6, hh + 6);
          g.fillStyle = chance(0.28) ? '#e8c27a' : '#45525c'; g.fillRect(x, y, ww, hh);
          g.fillStyle = 'rgba(255,255,255,.25)'; g.fillRect(x, y, ww, 3);
          g.fillStyle = 'rgba(0,0,0,.35)'; g.fillRect(x + ww / 2 - 1, y, 2, hh);
        }
      }
    }),
  };

  // Mapa de ambiente simples (reflexo sutil em pisos e metais)
  function makeEnvMap() {
    const faces = [];
    for (let f = 0; f < 6; f++) {
      const c = document.createElement('canvas');
      c.width = c.height = 64;
      const g = c.getContext('2d');
      const gr = g.createLinearGradient(0, 0, 0, 64);
      if (f === 2) { gr.addColorStop(0, '#ffffff'); gr.addColorStop(1, '#9aa2ac'); }       // topo
      else if (f === 3) { gr.addColorStop(0, '#3a3d42'); gr.addColorStop(1, '#22252a'); } // baixo
      else { gr.addColorStop(0, '#e8ecf2'); gr.addColorStop(0.55, '#b9c0c9'); gr.addColorStop(1, '#6f757d'); }
      g.fillStyle = gr; g.fillRect(0, 0, 64, 64);
      faces.push(c);
    }
    const tex = new THREE.CubeTexture(faces);
    tex.encoding = THREE.sRGBEncoding;
    tex.needsUpdate = true;
    return tex;
  }
  const envMap = makeEnvMap();

  // ------------------------------------------------------------
  // Audio procedural (WebAudio) - tiros, impactos, gritos
  // ------------------------------------------------------------
  const Sfx = {
    ctx: null,
    master: null,
    muted: false,
    volume: 0.8,
    cat: { sfx: 0.9, voice: 0.9, ambient: 0.7 },
    _noise: null,
    _lastScream: 0,

    init() {
      if (this.ctx) return;
      const AC = window.AudioContext || window.webkitAudioContext;
      if (!AC) return;
      try { this.ctx = new AC(); } catch (e) { return; }
      this.master = this.ctx.createGain();
      this.master.gain.value = this.muted ? 0 : this.volume;
      // limitador para nao estourar
      const limiter = this.ctx.createDynamicsCompressor();
      limiter.threshold.value = -10;
      limiter.knee.value = 8;
      limiter.ratio.value = 10;
      limiter.attack.value = 0.002;
      limiter.release.value = 0.15;
      this.master.connect(limiter);
      limiter.connect(this.ctx.destination);
      const len = Math.floor(this.ctx.sampleRate * 1.2);
      const buf = this.ctx.createBuffer(1, len, this.ctx.sampleRate);
      const data = buf.getChannelData(0);
      for (let i = 0; i < len; i++) data[i] = Math.random() * 2 - 1;
      this._noise = buf;
    },

    resume() {
      if (this.ctx && this.ctx.state === 'suspended') this.ctx.resume();
    },

    setVolume(v) {
      this.volume = v;
      if (this.master) this.master.gain.value = this.muted ? 0 : v;
    },

    toggleMute() {
      this.muted = !this.muted;
      if (this.master) this.master.gain.value = this.muted ? 0 : this.volume;
      return this.muted;
    },

    // Camada de ruido filtrado (tiros, impactos, folego...)
    noise(dur = 0.2, opts = {}) {
      this.init();
      if (!this.ctx) return;
      const { type = 'lowpass', freq = 900, freqEnd = null, q = 0.8, gain = 0.4,
        attack = 0.002, decay = null, rate = 1, pan = 0 } = opts;
      const t = this.ctx.currentTime;
      const src = this.ctx.createBufferSource();
      src.buffer = this._noise;
      src.playbackRate.value = rate;
      const f = this.ctx.createBiquadFilter();
      f.type = type;
      f.frequency.setValueAtTime(freq, t);
      if (freqEnd) f.frequency.exponentialRampToValueAtTime(Math.max(40, freqEnd), t + dur);
      f.Q.value = q;
      const g = this.ctx.createGain();
      g.gain.setValueAtTime(0, t);
      g.gain.linearRampToValueAtTime(gain * this.cat.sfx, t + attack);
      g.gain.exponentialRampToValueAtTime(0.0001, t + (decay || dur));
      src.connect(f); f.connect(g);
      if (pan && this.ctx.createStereoPanner) {
        const p = this.ctx.createStereoPanner();
        p.pan.value = clamp(pan, -1, 1);
        g.connect(p); p.connect(this.master);
      } else {
        g.connect(this.master);
      }
      src.start(t); src.stop(t + dur + 0.05);
    },

    // Camada tonal (corpo do tiro, batida, vidro...)
    tone(freq, endFreq, dur, opts = {}) {
      this.init();
      if (!this.ctx) return;
      const { type = 'sine', gain = 0.2, attack = 0.004, pan = 0 } = opts;
      const t = this.ctx.currentTime;
      const o = this.ctx.createOscillator();
      o.type = type;
      o.frequency.setValueAtTime(Math.max(20, freq), t);
      o.frequency.exponentialRampToValueAtTime(Math.max(20, endFreq), t + dur);
      const g = this.ctx.createGain();
      g.gain.setValueAtTime(0, t);
      g.gain.linearRampToValueAtTime(gain * this.cat.sfx, t + attack);
      g.gain.exponentialRampToValueAtTime(0.0001, t + dur);
      o.connect(g);
      if (pan && this.ctx.createStereoPanner) {
        const p = this.ctx.createStereoPanner();
        p.pan.value = clamp(pan, -1, 1);
        g.connect(p); p.connect(this.master);
      } else {
        g.connect(this.master);
      }
      o.start(t); o.stop(t + dur + 0.05);
    },

    shot(id) {
      this.init(); this.resume();
      const v = 0.85;
      switch (id) {
        case 'pistol':
          this.noise(0.14, { type: 'highpass', freq: 620, gain: 0.42 * v, decay: 0.11 });
          this.tone(190, 62, 0.13, { type: 'triangle', gain: 0.3 * v });
          break;
        case 'shotgun':
          this.noise(0.38, { type: 'lowpass', freq: 2200, freqEnd: 300, gain: 0.62 * v, decay: 0.32 });
          this.tone(118, 38, 0.3, { type: 'sawtooth', gain: 0.32 * v });
          break;
        case 'smg':
          this.noise(0.09, { type: 'bandpass', freq: 2100, q: 1.4, gain: 0.3 * v, decay: 0.07 });
          this.tone(240, 95, 0.07, { type: 'square', gain: 0.14 * v });
          break;
        case 'sniper':
          this.noise(0.6, { type: 'highpass', freq: 480, gain: 0.7 * v, decay: 0.52 });
          this.tone(95, 28, 0.5, { type: 'sawtooth', gain: 0.36 * v });
          break;
        case 'launcher':
          this.tone(95, 38, 0.24, { type: 'square', gain: 0.26 * v });
          this.noise(0.26, { type: 'lowpass', freq: 700, gain: 0.36 * v });
          break;
        case 'boom':
          this.tone(72, 22, 0.7, { type: 'sine', gain: 0.5 });
          this.noise(0.65, { type: 'lowpass', freq: 480, freqEnd: 90, gain: 0.55, decay: 0.6 });
          break;
        case 'swing':
          this.noise(0.2, { type: 'bandpass', freq: 400, freqEnd: 1600, q: 1.2, gain: 0.22, decay: 0.16 });
          break;
        case 'swing-heavy':
          this.noise(0.3, { type: 'bandpass', freq: 250, freqEnd: 900, q: 1.6, gain: 0.3, decay: 0.26 });
          break;
        case 'slice':
          this.noise(0.13, { type: 'highpass', freq: 2800, gain: 0.28, decay: 0.1 });
          break;
        case 'click':
          this.noise(0.04, { type: 'highpass', freq: 3400, gain: 0.14, decay: 0.03 });
          break;
        case 'reload':
          this.noise(0.06, { type: 'bandpass', freq: 1400, q: 2, gain: 0.16 });
          this.tone(420, 280, 0.06, { type: 'square', gain: 0.05 });
          break;
      }
    },

    impact(kind = 'flesh', power = 1) {
      this.init(); this.resume();
      if (kind === 'flesh') {
        this.noise(0.16, { type: 'lowpass', freq: 780, freqEnd: 180, gain: 0.45 * power, decay: 0.13 });
        this.tone(120, 42, 0.12, { type: 'sine', gain: 0.26 * power });
        this.noise(0.05, { type: 'bandpass', freq: 2400, q: 2, gain: 0.12 * power });
      } else if (kind === 'bone') {
        this.noise(0.09, { type: 'bandpass', freq: 1900, q: 3.4, gain: 0.34 * power, decay: 0.08 });
        this.tone(180, 90, 0.07, { type: 'square', gain: 0.1 * power });
      } else if (kind === 'metal') {
        this.noise(0.1, { type: 'highpass', freq: 1800, gain: 0.22, decay: 0.08 });
        this.tone(880, 520, 0.12, { type: 'triangle', gain: 0.08 });
      } else if (kind === 'concrete') {
        this.noise(0.12, { type: 'lowpass', freq: 700, gain: 0.2, decay: 0.1 });
      } else if (kind === 'glass') {
        this.noise(0.2, { type: 'highpass', freq: 2600, gain: 0.24, decay: 0.18 });
        this.tone(1800, 700, 0.16, { type: 'triangle', gain: 0.1 });
      }
    },

    // Curva de distorcao para as vozes (cache)
    _distCurve(k) {
      this._curves = this._curves || {};
      if (this._curves[k]) return this._curves[k];
      const n = 2048;
      const curve = new Float32Array(n);
      for (let i = 0; i < n; i++) {
        const x = (i * 2) / n - 1;
        curve[i] = ((3 + k) * x * 20 * (Math.PI / 180)) / (Math.PI + k * Math.abs(x));
      }
      this._curves[k] = curve;
      return curve;
    },

    // Grito procedural com formantes (normal, zumbi, estertor...)
    scream(kind = 'pain', intensity = 1, pitchMul = 1) {
      this.init(); this.resume();
      if (!this.ctx) return;
      const now = performance.now();
      if (now - this._lastScream < 260) return; // evita metralhar gritos
      this._lastScream = now;

      const t = this.ctx.currentTime;
      const zombie = kind === 'zombie';
      const rattle = kind === 'rattle';
      const fear = kind === 'fear';
      const dur = (zombie ? 1.15 : fear ? 0.65 : 0.85) * (0.8 + intensity * 0.45);
      const base = (zombie ? 74 : fear ? 300 : 185) * pitchMul * rand(0.92, 1.1);

      const osc = this.ctx.createOscillator();
      osc.type = 'sawtooth';
      osc.frequency.setValueAtTime(base, t);
      osc.frequency.linearRampToValueAtTime(base * (zombie ? 0.72 : 1.28), t + dur * 0.22);
      osc.frequency.exponentialRampToValueAtTime(base * (zombie ? 0.5 : 0.78), t + dur);

      const vib = this.ctx.createOscillator();
      vib.frequency.value = zombie ? 4.6 : rattle ? 11 : 7.4;
      const vibGain = this.ctx.createGain();
      vibGain.gain.value = zombie ? 7 : rattle ? 24 : 15;
      vib.connect(vibGain); vibGain.connect(osc.frequency);

      const shaper = this.ctx.createWaveShaper();
      shaper.curve = this._distCurve(zombie ? 24 : rattle ? 14 : 6);

      const env = this.ctx.createGain();
      env.gain.setValueAtTime(0, t);
      env.gain.linearRampToValueAtTime(0.34 * (0.45 + intensity * 0.55) * this.cat.voice, t + 0.05);
      env.gain.exponentialRampToValueAtTime(0.0001, t + dur);

      const formants = zombie
        ? [[310, 4, 0.55], [720, 5, 0.35], [1080, 7, 0.2]]
        : fear
          ? [[700, 6, 0.5], [1550, 7, 0.34], [2700, 8, 0.18]]
          : [[520, 5, 0.5], [1180, 6, 0.34], [2350, 7, 0.18]];

      for (const [f, q, g] of formants) {
        const bp = this.ctx.createBiquadFilter();
        bp.type = 'bandpass'; bp.frequency.value = f; bp.Q.value = q;
        const gg = this.ctx.createGain(); gg.gain.value = g;
        osc.connect(bp); bp.connect(gg); gg.connect(shaper);
      }
      shaper.connect(env); env.connect(this.master);

      osc.start(t); osc.stop(t + dur + 0.05);
      vib.start(t); vib.stop(t + dur + 0.05);

      // Camada rouca (zumbi / estertor)
      if (zombie || rattle) {
        this.noise(dur * 0.9, {
          type: 'bandpass', freq: zombie ? 420 : 900, q: 2.2,
          gain: zombie ? 0.14 : 0.1, attack: 0.04, decay: dur * 0.9,
        });
      }
    },

    stitch() {
      this.noise(0.035, { type: 'highpass', freq: 4200, gain: 0.09, decay: 0.03 });
    },

    heart(power = 1) {
      this.tone(58, 40, 0.16, { type: 'sine', gain: 0.16 * power });
      this.tone(48, 34, 0.2, { type: 'sine', gain: 0.1 * power });
    },
  };

  // ------------------------------------------------------------
  // Mapas - definicoes (Room e Cidade sao os mapas obrigatorios)
  // ------------------------------------------------------------
  const MAPS = {
    room: {
      id: 'room', name: 'Room', theme: 'room', half: 7.5, wallH: 3.4,
      desc: 'Sala fechada e aconchegante. 2-3 alvos.',
      sky: 0x0b0c0f,
      fog: { color: 0x101114, near: 4, far: 26 },
      dummies: [
        { x: -2.6, z: 1.6, type: 'normal' },
        { x: 2.4, z: -1.4, type: 'normal' },
        { x: 0.4, z: -4.2, type: 'zombie' },
      ],
      light: { hemi: 0.1, sun: 0xffe0b0, sunI: 0.12, sunPos: [3, 8, 3], amb: 0.04 },
      thumb: { pos: [4.6, 2.6, 5.2], look: [0, 1.2, 0] },
    },
    cidade: {
      id: 'cidade', name: 'Cidade', theme: 'city', half: 40, wallH: 12,
      desc: 'Cidade de rua média a grande. 9 alvos espalhados.',
      sky: 0x6b7891,
      fog: { color: 0x77839a, near: 55, far: 140 },
      dummies: [
        { x: -24, z: 2, type: 'normal' },
        { x: -12, z: -3, type: 'normal' },
        { x: 2, z: 3.5, type: 'normal' },
        { x: 14, z: -2, type: 'normal' },
        { x: 26, z: 2.5, type: 'zombie' },
        { x: -2, z: -18, type: 'normal' },
        { x: 3, z: -27, type: 'normal' },
        { x: -3.5, z: 20, type: 'normal' },
        { x: 18, z: 0.5, type: 'zombie' },
      ],
      light: { hemi: 0.55, sun: 0xffb070, sunI: 1.25, sunPos: [-26, 30, 18], amb: 0.1 },
      thumb: { pos: [26, 18, 30], look: [0, 3, 0] },
    },
    armazem: {
      id: 'armazem', name: 'Armazém', theme: 'warehouse', half: 22, wallH: 8,
      desc: 'Galpão industrial com caixas e prateleiras.',
      sky: 0xb9c4cf,
      fog: { color: 0xb9c4cf, near: 34, far: 80 },
      dummies: [
        { x: 0, z: 1, type: 'normal' },
        { x: -5, z: -3, type: 'normal' },
        { x: 5.5, z: -2, type: 'zombie' },
      ],
      light: { hemi: 0.7, sun: 0xfff2dd, sunI: 1.25, sunPos: [16, 24, 12], amb: 0.12 },
      thumb: { pos: [18, 12, 18], look: [0, 2, 0] },
    },
    beco: {
      id: 'beco', name: 'Beco Urbano', theme: 'alley', half: 18, wallH: 12,
      desc: 'Beco de tijolos, lixo e canos. Crepúsculo.',
      sky: 0x4a5267,
      fog: { color: 0x515a70, near: 26, far: 64 },
      dummies: [
        { x: 0, z: 2, type: 'normal' },
        { x: -5, z: -4, type: 'normal' },
        { x: 4, z: -6, type: 'zombie' },
      ],
      light: { hemi: 0.5, sun: 0xffb37a, sunI: 0.9, sunPos: [-10, 20, 8], amb: 0.12 },
      thumb: { pos: [12, 9, 14], look: [0, 2, 0] },
    },
    deserto: {
      id: 'deserto', name: 'Deserto Abandonado', theme: 'desert', half: 26, wallH: 6,
      desc: 'Areia, rochas e um barraco esquecido. Sol forte.',
      sky: 0xcfe0ea,
      fog: { color: 0xd8c9a8, near: 40, far: 95 },
      dummies: [
        { x: 0, z: 2, type: 'normal' },
        { x: -6, z: -5, type: 'normal' },
        { x: 6, z: -4, type: 'zombie' },
      ],
      light: { hemi: 0.75, sun: 0xfff0c8, sunI: 1.5, sunPos: [22, 34, 10], amb: 0.12 },
      thumb: { pos: [20, 12, 20], look: [0, 1.5, 0] },
    },
    laboratorio: {
      id: 'laboratorio', name: 'Laboratório', theme: 'lab', half: 20, wallH: 6.5,
      desc: 'Câmara de testes branca e estéril.',
      sky: 0xdde3e6,
      fog: { color: 0xdde3e6, near: 30, far: 75 },
      dummies: [
        { x: 0, z: 2, type: 'normal' },
        { x: -5, z: -4, type: 'normal' },
        { x: 5, z: -4, type: 'zombie' },
      ],
      light: { hemi: 0.8, sun: 0xf2f6ff, sunI: 0.85, sunPos: [10, 24, 10], amb: 0.18 },
      thumb: { pos: [15, 10, 15], look: [0, 1.8, 0] },
    },
  };
  const MAP_LIST = Object.values(MAPS);

  // ------------------------------------------------------------
  // Helpers de construcao
  // ------------------------------------------------------------
  const boxGeoCache = new Map();
  function boxGeo(w, h, d) {
    const k = w + '|' + h + '|' + d;
    if (!boxGeoCache.has(k)) boxGeoCache.set(k, new THREE.BoxGeometry(w, h, d));
    return boxGeoCache.get(k);
  }

  function addBox(g, w, h, d, x, y, z, mat, opts = {}) {
    const m = new THREE.Mesh(boxGeo(w, h, d), mat);
    m.position.set(x, y, z);
    if (opts.ry) m.rotation.y = opts.ry;
    if (opts.rx) m.rotation.x = opts.rx;
    if (opts.rz) m.rotation.z = opts.rz;
    m.castShadow = opts.cast !== false;
    m.receiveShadow = opts.receive !== false;
    g.add(m);
    return m;
  }

  function addCyl(g, rt, rb, h, seg, x, y, z, mat, opts = {}) {
    const m = new THREE.Mesh(new THREE.CylinderGeometry(rt, rb, h, seg), mat);
    m.position.set(x, y, z);
    if (opts.ry) m.rotation.y = opts.ry;
    if (opts.rx) m.rotation.x = opts.rx;
    if (opts.rz) m.rotation.z = opts.rz;
    m.castShadow = opts.cast !== false;
    m.receiveShadow = opts.receive !== false;
    g.add(m);
    return m;
  }

  function addSphere(g, r, x, y, z, mat, opts = {}) {
    const m = new THREE.Mesh(new THREE.SphereGeometry(r, opts.seg || 10, opts.seg2 || 8), mat);
    m.position.set(x, y, z);
    if (opts.sx || opts.sy || opts.sz) m.scale.set(opts.sx || 1, opts.sy || 1, opts.sz || 1);
    m.castShadow = opts.cast !== false;
    m.receiveShadow = opts.receive !== false;
    g.add(m);
    return m;
  }

  function matStd(opts) { return new THREE.MeshStandardMaterial(opts); }

  // Material de piso/parede com textura repetida
  function texturedMat(baseTex, rx, ry, opts = {}) {
    return matStd(Object.assign({
      map: texRepeat(baseTex, rx, ry),
      roughness: 0.82, metalness: 0.04,
      envMap, envMapIntensity: 0.18,
    }, opts));
  }

  // Ceu em gradiente (domo) - deixa os mapas externos mais bonitos
  function addSky(g, top, bottom) {
    const geo = new THREE.SphereGeometry(300, 24, 12);
    const mat = new THREE.ShaderMaterial({
      side: THREE.BackSide, depthWrite: false, fog: false,
      uniforms: {
        top: { value: new THREE.Color(top) },
        bottom: { value: new THREE.Color(bottom) },
      },
      vertexShader: 'varying vec3 vP; void main(){ vP = position; gl_Position = projectionMatrix * modelViewMatrix * vec4(position,1.0); }',
      fragmentShader: 'uniform vec3 top; uniform vec3 bottom; varying vec3 vP; void main(){ float t = smoothstep(-0.08, 0.45, normalize(vP).y); gl_FragColor = vec4(mix(bottom, top, t), 1.0); }',
    });
    const m = new THREE.Mesh(geo, mat);
    m.frustumCulled = false;
    g.add(m);
    return m;
  }

  // Chão + paredes padrão da arena (dimensoes do mapa)
  function addArenaShell(g, def, floorMat, wallMat, opts = {}) {
    const half = def.half, H = def.wallH;
    const floor = new THREE.Mesh(new THREE.PlaneGeometry(half * 2, half * 2), floorMat);
    floor.rotation.x = -Math.PI / 2;
    floor.receiveShadow = true;
    g.add(floor);

    const t = opts.thickness || 0.8;
    const wallSpecs = [
      [half * 2 + t * 2, H, t, 0, H / 2, -half - t / 2],
      [half * 2 + t * 2, H, t, 0, H / 2, half + t / 2],
      [t, H, half * 2, -half - t / 2, H / 2, 0],
      [t, H, half * 2, half + t / 2, H / 2, 0],
    ];
    for (const [w, h, d, x, y, z] of wallSpecs) addBox(g, w, h, d, x, y, z, wallMat, { cast: true });

    if (opts.ceiling) {
      const ceil = new THREE.Mesh(new THREE.PlaneGeometry(half * 2, half * 2), opts.ceiling);
      ceil.rotation.x = Math.PI / 2;
      ceil.position.y = H;
      ceil.receiveShadow = true;
      g.add(ceil);
    }
    // rodapé simples
    if (opts.baseboard) {
      const bm = opts.baseboard;
      const bt = 0.06, bh = 0.18;
      addBox(g, half * 2, bh, bt, 0, bh / 2, -half + bt / 2, bm, { cast: false });
      addBox(g, half * 2, bh, bt, 0, bh / 2, half - bt / 2, bm, { cast: false });
      addBox(g, bt, bh, half * 2, -half + bt / 2, bh / 2, 0, bm, { cast: false });
      addBox(g, bt, bh, half * 2, half - bt / 2, bh / 2, 0, bm, { cast: false });
    }
    return floor;
  }

  // ------------------------------------------------------------
  // Construtores de cada mapa
  // ------------------------------------------------------------
  function buildRoom(def, g, ctx) {
    const half = def.half, H = def.wallH;
    const woodFloor = texturedMat(TEX.wood(), 4, 4, { roughness: 0.7, metalness: 0.04, envMapIntensity: 0.25 });
    const wallMat = texturedMat(TEX.wallpaper(), 3, 1.4, { roughness: 0.9 });
    const ceilMat = matStd({ color: 0xd8d4cc, roughness: 0.95 });
    addArenaShell(g, def, woodFloor, wallMat, { ceiling: ceilMat, baseboard: matStd({ color: 0x4a4038, roughness: 0.8 }) });

    // tapete
    const rugMat = matStd({ color: 0x6d3f3a, roughness: 1 });
    const rug = new THREE.Mesh(new THREE.PlaneGeometry(5.4, 3.8), rugMat);
    rug.rotation.x = -Math.PI / 2; rug.position.set(0, 0.012, 0.7); rug.receiveShadow = true;
    g.add(rug);

    const sofaMat = matStd({ color: 0x53606b, roughness: 0.92 });
    const woodMat = matStd({ color: 0x5b4433, roughness: 0.7 });
    const darkMat = matStd({ color: 0x22262b, roughness: 0.5, metalness: 0.3 });

    // sofá encostado na parede oeste
    addBox(g, 1.1, 0.5, 3.2, -half + 1.1, 0.3, 1.2, sofaMat);
    addBox(g, 0.35, 0.75, 3.2, -half + 0.7, 0.55, 1.2, sofaMat);
    addBox(g, 1.0, 0.22, 3.0, -half + 1.15, 0.63, 1.2, matStd({ color: 0x5d6a76, roughness: 0.9 }));
    ctx.colliders.push({ minX: -half, maxX: -half + 1.8, minZ: -0.5, maxZ: 2.9 });

    // mesa de centro
    addBox(g, 2.2, 0.12, 1.1, 0, 0.42, 0.7, woodMat);
    for (const sx of [-0.95, 0.95]) for (const sz of [-0.4, 0.4]) addBox(g, 0.1, 0.42, 0.1, sx, 0.21, 0.7 + sz, woodMat);
    ctx.colliders.push({ minX: -1.2, maxX: 1.2, minZ: 0.1, maxZ: 1.3 });
    // garrafa e copos
    addCyl(g, 0.06, 0.07, 0.3, 8, 0.4, 0.63, 0.6, matStd({ color: 0x2f4a2a, roughness: 0.2, metalness: 0.1 }));
    addCyl(g, 0.045, 0.04, 0.12, 8, -0.4, 0.54, 0.8, matStd({ color: 0xcfd6d8, roughness: 0.1, metalness: 0.1, transparent: true, opacity: 0.65 }));

    // TV + rack na parede norte
    addBox(g, 3.0, 0.5, 0.6, 0, 0.25, -half + 0.5, darkMat);
    addBox(g, 2.3, 1.35, 0.1, 0, 1.35, -half + 0.32, matStd({ color: 0x0c0e11, roughness: 0.35, metalness: 0.2 }));
    const screen = new THREE.Mesh(new THREE.PlaneGeometry(2.14, 1.2), new THREE.MeshBasicMaterial({ color: 0x1d2a33 }));
    screen.position.set(0, 1.35, -half + 0.38);
    g.add(screen);
    // brilho de tela
    const glow = new THREE.PointLight(0x6fa6c8, 0.5, 7);
    glow.position.set(0, 1.4, -half + 1.2);
    g.add(glow);

    // estante na parede leste
    addBox(g, 0.45, 2.0, 2.2, half - 0.5, 1.0, -1.6, woodMat);
    for (let i = 0; i < 4; i++) {
      addBox(g, 0.4, 0.06, 2.1, half - 0.5, 0.35 + i * 0.5, -1.6, darkMat);
    }
    ctx.colliders.push({ minX: half - 1.0, maxX: half, minZ: -2.9, maxZ: -0.4 });

    // luminária de pé
    addCyl(g, 0.03, 0.03, 1.6, 6, half - 1.3, 0.8, 2.6, darkMat);
    addCyl(g, 0.28, 0.2, 0.34, 10, half - 1.3, 1.7, 2.6, matStd({ color: 0xe8d9b8, roughness: 0.9, emissive: 0xffd9a0, emissiveIntensity: 0.35 }));
    const lamp = new THREE.PointLight(0xffd9a0, 0.9, 9, 2);
    lamp.position.set(half - 1.3, 1.75, 2.6);
    g.add(lamp);

    // luminária de teto
    addCyl(g, 0.34, 0.5, 0.22, 12, 0, H - 0.2, 0, matStd({ color: 0xe8e2d4, roughness: 0.6, emissive: 0xfff2d8, emissiveIntensity: 0.4 }), { cast: false });
    const ceilLamp = new THREE.PointLight(0xffeccc, 1.15, 16, 2);
    ceilLamp.position.set(0, H - 0.5, 0);
    g.add(ceilLamp);

    // poster
    const posterC = document.createElement('canvas');
    posterC.width = 128; posterC.height = 180;
    const pg = posterC.getContext('2d');
    pg.fillStyle = '#d8d0c2'; pg.fillRect(0, 0, 128, 180);
    pg.fillStyle = '#a3272f'; pg.fillRect(12, 12, 104, 80);
    pg.fillStyle = '#22262b'; pg.font = 'bold 22px sans-serif'; pg.fillText('OPEN', 20, 130); pg.fillText('GORE', 20, 154);
    const posterTex = new THREE.CanvasTexture(posterC); posterTex.encoding = THREE.sRGBEncoding;
    const poster = new THREE.Mesh(new THREE.PlaneGeometry(0.9, 1.25), new THREE.MeshStandardMaterial({ map: posterTex, roughness: 0.9 }));
    poster.position.set(-2.4, 2.1, -half + 0.06);
    g.add(poster);

    // planta
    addCyl(g, 0.22, 0.16, 0.36, 8, -half + 1.2, 0.18, -half + 1.1, matStd({ color: 0x7a5a45, roughness: 0.9 }));
    for (let i = 0; i < 5; i++) addBox(g, 0.06, 0.7, 0.22, -half + 1.2 + rand(-0.1, 0.1), 0.65, -half + 1.1, matStd({ color: 0x3f6b3a, roughness: 0.9 }), { rz: rand(-0.5, 0.5) });
  }

  function buildCity(def, g, ctx) {
    const half = def.half;
    const asphalt = texturedMat(TEX.asphalt(), 14, 14, { roughness: 0.95, envMapIntensity: 0.22 });
    const sidewalkMat = texturedMat(TEX.concrete(), 6, 6, { roughness: 0.9, color: 0xb8b4ac });
    const brickMat = texturedMat(TEX.brick('warm'), 3, 2, { roughness: 0.88 });
    const brickMat2 = texturedMat(TEX.brick('gray'), 3, 2, { roughness: 0.9 });
    const plasterMat = texturedMat(TEX.plaster(), 3, 2, { roughness: 0.92 });
    const facadeMatA = texturedMat(TEX.facade('brick'), 3, 3, { roughness: 0.88 });
    const facadeMatB = texturedMat(TEX.facade('plaster'), 3, 3, { roughness: 0.9 });
    const metalMat = texturedMat(TEX.metal(), 2, 2, { roughness: 0.5, metalness: 0.6, envMapIntensity: 0.5 });
    const glassMat = matStd({ color: 0x2b3947, roughness: 0.18, metalness: 0.55, envMap, envMapIntensity: 0.9 });

    addSky(g, 0x2d3a55, 0xd6a273);

    // chão
    const floor = new THREE.Mesh(new THREE.PlaneGeometry(half * 2, half * 2), asphalt);
    floor.rotation.x = -Math.PI / 2; floor.receiveShadow = true; g.add(floor);

    // paredes de contorno (prédios altos nas bordas)
    addArenaShell(g, def, new THREE.MeshBasicMaterial({ visible: false }), plasterMat, { thickness: 1.4 });
    // remove o piso invisível duplicado? addArenaShell já criou um piso com material invisível sobre o asfalto:
    // por isso passamos material invisível - ele fica acima do asfalto e esconde. Corrigimos:
    g.children[g.children.length - 1].visible = true;

    // faixas da rua principal (ao longo de X, z=0) e transversal (x=0)
    const lineMat = matStd({ color: 0xc9b458, roughness: 0.9 });
    for (let x = -half + 2; x < half - 2; x += 6) {
      addBox(g, 3, 0.012, 0.18, x, 0.012, 0, lineMat, { cast: false });
    }
    for (let z = -half + 2; z < half - 2; z += 6) {
      addBox(g, 0.18, 0.012, 3, 0, 0.012, z, lineMat, { cast: false });
    }

    // calcadas em volta dos quarteiroes
    const blocks = [
      { x0: -half + 2, x1: -8, z0: -half + 2, z1: -8 },
      { x0: 8, x1: half - 2, z0: -half + 2, z1: -8 },
      { x0: -half + 2, x1: -8, z0: 8, z1: half - 2 },
      { x0: 8, x1: half - 2, z0: 8, z1: half - 2 },
    ];

    for (const b of blocks) {
      const w = b.x1 - b.x0, d = b.z1 - b.z0;
      const cx = (b.x0 + b.x1) / 2, cz = (b.z0 + b.z1) / 2;
      // calcada elevada
      addBox(g, w, 0.16, d, cx, 0.08, cz, sidewalkMat, { cast: false });
      // predios dentro do quarteirao
      const n = 2;
      for (let i = 0; i < n; i++) {
        for (let j = 0; j < n; j++) {
          const bw = w / n - 3, bd = d / n - 3;
          const bx = b.x0 + w / n * (i + 0.5), bz = b.z0 + d / n * (j + 0.5);
          const bh = rand(6, 14);
          const m = chance(0.55) ? facadeMatA : facadeMatB;
          addBox(g, bw, bh, bd, bx, bh / 2 + 0.16, bz, m);
          ctx.colliders.push({ minX: bx - bw / 2, maxX: bx + bw / 2, minZ: bz - bd / 2, maxZ: bz + bd / 2 });
        }
      }
      // becos: caixas de lixo e canos
      addBox(g, 1.6, 1.1, 1.0, cx + w / 2 - 1.4, 0.7, b.z0 + 1.2, matStd({ color: 0x2e4a34, roughness: 0.7, metalness: 0.3 }));
      addBox(g, 0.9, 0.8, 0.9, cx - w / 2 + 1.2, 0.55, b.z1 - 1.2, matStd({ color: 0x3a3f45, roughness: 0.6, metalness: 0.4 }));
    }

    // carros estacionados na avenida
    function car(x, z, ry, color) {
      const carMat = matStd({ color, roughness: 0.35, metalness: 0.55, envMap, envMapIntensity: 0.75 });
      const grp = new THREE.Group();
      addBox(grp, 4.2, 0.75, 1.9, 0, 0.55, 0, carMat);
      addBox(grp, 2.2, 0.62, 1.75, -0.25, 1.18, 0, matStd({ color: 0x1d2830, roughness: 0.16, metalness: 0.6, envMap, envMapIntensity: 0.9 }));
      addBox(grp, 4.3, 0.18, 1.95, 0, 0.3, 0, matStd({ color: 0x14171a, roughness: 0.8 }));
      for (const wx of [-1.35, 1.35]) for (const wz of [-0.95, 0.95]) {
        addCyl(grp, 0.36, 0.36, 0.3, 12, wx, 0.36, wz, matStd({ color: 0x101214, roughness: 0.85 }), { rx: Math.PI / 2 });
      }
      // faróis
      addBox(grp, 0.08, 0.18, 0.4, -2.12, 0.62, -0.55, new THREE.MeshBasicMaterial({ color: 0xfff1c8 }), { cast: false });
      addBox(grp, 0.08, 0.18, 0.4, -2.12, 0.62, 0.55, new THREE.MeshBasicMaterial({ color: 0xfff1c8 }), { cast: false });
      grp.position.set(x, 0, z); grp.rotation.y = ry;
      g.add(grp);
      ctx.colliders.push({ minX: x - 2.3, maxX: x + 2.3, minZ: z - 1.2, maxZ: z + 1.2 });
    }
    car(-20, -5.4, 0, 0x7a2b2b);
    car(-10, 5.4, Math.PI, 0x2b3f5a);
    car(12, -5.2, 0, 0x8a8a7a);
    car(24, 5.6, Math.PI, 0x3c4a3e);
    car(5.6, -18, Math.PI / 2, 0x5a4632);

    // postes de luz na avenida
    for (let x = -half + 6; x < half - 4; x += 16) {
      for (const z of [-7.2, 7.2]) {
        addCyl(g, 0.07, 0.09, 5.4, 6, x, 2.7, z, metalMat);
        addBox(g, 1.2, 0.12, 0.12, x + 0.5, 5.35, z, metalMat);
        addBox(g, 0.5, 0.16, 0.28, x + 1.0, 5.28, z, matStd({ color: 0x2a2a2a, roughness: 0.5 }));
        if (z > 0 && Math.abs(x) < 24) {
          const pl = new THREE.PointLight(0xffca82, 0.5, 16, 2);
          pl.position.set(x + 1.0, 5.1, z);
          g.add(pl);
        }
      }
    }

    // placa de rua
    const sign = addBox(g, 0.1, 1.2, 0.1, 4.6, 2.2, -7.4, metalMat);
    addBox(g, 0.1, 0.5, 1.6, 4.6, 3.0, -6.7, matStd({ color: 0x2c5a3c, roughness: 0.6 }));
  }

  // Room sombrio e vazio: concreto cru, uma unica luz de teto e nevoa densa.
  function buildRoomDark(def, g, ctx) {
    const half = def.half, H = def.wallH;
    const floorMat = texturedMat(TEX.concrete(), 4, 4, { roughness: 0.94, metalness: 0.03, envMapIntensity: 0.08 });
    const wallMat = texturedMat(TEX.plaster(), 3, 2, { roughness: 0.96, color: 0x8c8d90 });
    const ceilMat = matStd({ color: 0x4e5054, roughness: 0.96 });
    addArenaShell(g, def, floorMat, wallMat, { ceiling: ceilMat, baseboard: matStd({ color: 0x2b2d30, roughness: 0.9 }) });

    // porta de metal
    const doorMat = matStd({ color: 0x363a3e, roughness: 0.5, metalness: 0.55, envMap, envMapIntensity: 0.35 });
    addBox(g, 1.5, 2.6, 0.12, 0, 1.3, -half + 0.06, doorMat);
    addBox(g, 1.72, 0.12, 0.18, 0, 2.68, -half + 0.08, matStd({ color: 0x232629, roughness: 0.7 }));
    addBox(g, 0.07, 0.32, 0.1, 0.56, 1.18, -half + 0.16, matStd({ color: 0x8a8f94, metalness: 0.7, roughness: 0.3 }));

    // ralo central
    addCyl(g, 0.3, 0.3, 0.02, 16, 0, 0.015, 2.6, matStd({ color: 0x292b2e, metalness: 0.6, roughness: 0.4 }), { cast: false });
    for (let i = -1; i <= 1; i++) addBox(g, 0.5, 0.03, 0.05, 0, 0.03, 2.6 + i * 0.12, matStd({ color: 0x18191b, roughness: 0.6 }), { cast: false });

    // luminaria pendente unica
    addCyl(g, 0.015, 0.015, 0.9, 4, 0, H - 0.45, 0, matStd({ color: 0x1e1f21 }), { cast: false });
    addCyl(g, 0.42, 0.6, 0.22, 14, 0, H - 0.98, 0, matStd({ color: 0x2c3033, emissive: 0xffe6b8, emissiveIntensity: 0.5, roughness: 0.55 }), { cast: false });
    const bulb = new THREE.PointLight(0xffd9a0, 1.4, 20, 2);
    bulb.position.set(0, H - 1.15, 0);
    g.add(bulb);

    // cone de luz volumetrico
    const coneTex = makeTexture('light-cone', 64, 128, (gg, w, h) => {
      const gr = gg.createLinearGradient(0, 0, 0, h);
      gr.addColorStop(0, 'rgba(255,230,190,.55)');
      gr.addColorStop(1, 'rgba(255,230,190,0)');
      gg.fillStyle = gr; gg.fillRect(0, 0, w, h);
    });
    const cone = new THREE.Mesh(
      new THREE.ConeGeometry(3.4, H - 0.9, 24, 1, true),
      new THREE.MeshBasicMaterial({ map: coneTex, transparent: true, opacity: 0.18, side: THREE.DoubleSide, depthWrite: false, blending: THREE.AdditiveBlending })
    );
    cone.position.set(0, (H - 0.9) / 2, 0);
    g.add(cone);
  }

  function buildWarehouse(def, g, ctx) {
    const half = def.half;
    const floorMat = texturedMat(TEX.concrete(), 8, 8, { roughness: 0.88, metalness: 0.05 });
    const wallMat = texturedMat(TEX.brick('warm'), 5, 2.5, { roughness: 0.9 });
    const metal = texturedMat(TEX.metal(), 2, 2, { roughness: 0.5, metalness: 0.65, envMapIntensity: 0.5 });
    addArenaShell(g, def, floorMat, wallMat, { baseboard: matStd({ color: 0x3a3d40, roughness: 0.8 }) });
    const crateMat = matStd({ color: 0x8a6a44, roughness: 0.85 });
    const crateMat2 = matStd({ color: 0x6f5538, roughness: 0.9 });

    // prateleiras
    for (const sx of [-1, 1]) {
      const x = sx * (half - 4);
      for (let i = 0; i < 3; i++) addBox(g, 2.6, 4.2, 0.4, x, 2.1, -6 + i * 6, metal);
      for (let i = 0; i < 3; i++) for (let k = 0; k < 3; k++) addBox(g, 2.2, 0.12, 0.9, x, 0.9 + k * 1.3, -6 + i * 6, metal);
      for (let i = 0; i < 3; i++) for (let k = 0; k < 3; k++) if (chance(0.7)) addBox(g, rand(0.5, 1.1), rand(0.4, 0.9), rand(0.5, 0.8), x + rand(-0.5, 0.5), 1.0 + k * 1.3, -6 + i * 6 + rand(-0.2, 0.2), chance(0.5) ? crateMat : crateMat2);
      ctx.colliders.push({ minX: x - 1.4, maxX: x + 1.4, minZ: -14, maxZ: 14 });
    }
    // pilhas de caixas
    for (let i = 0; i < 7; i++) {
      const x = rand(-half + 5, half - 5), z = rand(-half + 5, half - 5);
      if (Math.abs(x) < 7 && Math.abs(z) < 7) continue;
      const n = randInt(1, 3);
      for (let k = 0; k < n; k++) addBox(g, 1.1, 0.8, 1.1, x + rand(-0.1, 0.1), 0.4 + k * 0.82, z + rand(-0.1, 0.1), chance(0.5) ? crateMat : crateMat2, { ry: rand(-0.2, 0.2) });
    }
    // barris
    for (let i = 0; i < 6; i++) {
      const x = rand(-half + 4, half - 4), z = rand(-half + 4, half - 4);
      addCyl(g, 0.35, 0.35, 0.95, 10, x, 0.48, z, matStd({ color: chance(0.5) ? 0x3f5a6b : 0x6b4a3f, roughness: 0.55, metalness: 0.5 }));
    }
    // luminarias penduradas
    for (let i = 0; i < 4; i++) {
      const x = (i % 2 ? 1 : -1) * 7, z = i < 2 ? -7 : 7;
      addCyl(g, 0.02, 0.02, 2.4, 4, x, def.wallH - 1.2, z, matStd({ color: 0x222 }));
      addCyl(g, 0.55, 0.7, 0.28, 12, x, def.wallH - 2.5, z, matStd({ color: 0x30343a, emissive: 0xfff0d0, emissiveIntensity: 0.5, roughness: 0.5 }), { cast: false });
    }
    // empilhadeira estilizada
    addBox(g, 2.2, 1.2, 1.6, -half + 6, 0.8, half - 7, matStd({ color: 0xb58a2a, roughness: 0.5, metalness: 0.35 }));
    addBox(g, 1.0, 0.9, 1.2, -half + 6.4, 1.7, half - 7, metalStdDark());
    addBox(g, 0.16, 2.4, 0.16, -half + 5.2, 1.4, half - 7.5, metal);
    addBox(g, 0.16, 2.4, 0.16, -half + 5.2, 1.4, half - 6.5, metal);
    ctx.colliders.push({ minX: -half + 4.8, maxX: -half + 7.4, minZ: half - 8, maxZ: half - 6 });
    function metalStdDark() { return matStd({ color: 0x2e3236, roughness: 0.55, metalness: 0.5 }); }
  }

  function buildAlley(def, g, ctx) {
    const half = def.half;
    const floorMat = texturedMat(TEX.asphalt(), 8, 8, { roughness: 0.95 });
    const wallMat = texturedMat(TEX.brick('warm'), 6, 3, { roughness: 0.9 });
    addArenaShell(g, def, floorMat, wallMat, {});
    const metal = texturedMat(TEX.metal(), 2, 2, { roughness: 0.5, metalness: 0.6 });
    // dutos na parede
    for (let i = 0; i < 6; i++) addCyl(g, 0.14, 0.14, 6, 8, -half + 0.7, 4.5, -8 + i * 3.2, metal, { rx: Math.PI / 2 });
    // escada de incendio
    for (let i = 0; i < 5; i++) {
      addBox(g, 2.4, 0.08, 0.7, half - 2.0, 2.2 + i * 1.5, -4 + i * 0.2, metal);
      addBox(g, 0.08, 1.5, 0.08, half - 3.1, 2.95 + i * 1.5, -4.3 + i * 0.2, metal);
      addBox(g, 0.08, 1.5, 0.08, half - 3.1, 2.95 + i * 1.5, -3.7 + i * 0.2, metal);
    }
    // lixeiras
    for (let i = 0; i < 4; i++) {
      const x = rand(-half + 3, half - 3), z = rand(-half + 3, half - 3);
      addBox(g, 1.4, 1.1, 1.0, x, 0.55, z, matStd({ color: i % 2 ? 0x2e4a34 : 0x3a3f45, roughness: 0.7, metalness: 0.35 }), { ry: rand(0, TAU) });
      addBox(g, 1.5, 0.1, 1.1, x, 1.15, z, matStd({ color: 0x22262a, roughness: 0.8 }), { ry: rand(0, TAU) });
    }
    // sacos de lixo
    for (let i = 0; i < 6; i++) addSphere(g, rand(0.3, 0.5), rand(-half + 2, half - 2), 0.35, rand(-half + 2, half - 2), matStd({ color: 0x1f2325, roughness: 0.95 }), { sy: 0.8, seg: 8, seg2: 6 });
    // grafite
    const graf = document.createElement('canvas'); graf.width = 256; graf.height = 128;
    const gg = graf.getContext('2d');
    gg.fillStyle = 'rgba(0,0,0,0)'; gg.fillRect(0, 0, 256, 128);
    gg.strokeStyle = '#d84a6b'; gg.lineWidth = 10; gg.lineCap = 'round';
    gg.beginPath(); gg.moveTo(20, 90); gg.quadraticCurveTo(70, 20, 120, 80); gg.quadraticCurveTo(170, 130, 230, 40); gg.stroke();
    gg.strokeStyle = '#e8c14a'; gg.lineWidth = 5;
    gg.beginPath(); gg.moveTo(30, 40); gg.lineTo(220, 100); gg.stroke();
    const gt = new THREE.CanvasTexture(graf); gt.encoding = THREE.sRGBEncoding;
    const gp = new THREE.Mesh(new THREE.PlaneGeometry(4, 2), new THREE.MeshBasicMaterial({ map: gt, transparent: true }));
    gp.position.set(-half + 0.06, 2.6, 6.5); gp.rotation.y = Math.PI / 2;
    g.add(gp);
    // poste
    addCyl(g, 0.06, 0.08, 4.5, 6, 4, 2.25, half - 2, metal);
    const pl = new THREE.PointLight(0xffbe7a, 0.8, 14, 2);
    pl.position.set(4, 4.4, half - 2.4);
    g.add(pl);
    addSphere(g, 0.2, 4, 4.5, half - 2.4, new THREE.MeshBasicMaterial({ color: 0xffd9a0 }), { cast: false });
  }

  function buildDesert(def, g, ctx) {
    const half = def.half;
    const floorMat = texturedMat(TEX.sand(), 10, 10, { roughness: 1, metalness: 0 });
    const wallMat = texturedMat(TEX.wood(), 4, 1.4, { roughness: 0.95, color: 0xc7ab84 });
    addArenaShell(g, def, floorMat, wallMat, {});
    addSky(g, 0x7fa7cc, 0xe8d8b4);
    const rockMat = matStd({ color: 0xa08668, roughness: 1, flatShading: true });
    const dryMat = matStd({ color: 0x8a7a4a, roughness: 1 });
    // rochas
    for (let i = 0; i < 10; i++) {
      const x = rand(-half + 4, half - 4), z = rand(-half + 4, half - 4);
      if (Math.abs(x) < 6 && Math.abs(z) < 6) continue;
      const m = new THREE.Mesh(new THREE.DodecahedronGeometry(rand(0.6, 1.8), 0), rockMat);
      m.position.set(x, rand(0.2, 0.7), z);
      m.scale.y = rand(0.5, 1.1);
      m.rotation.set(rand(0, TAU), rand(0, TAU), rand(0, TAU));
      m.castShadow = m.receiveShadow = true;
      g.add(m);
    }
    // cactos
    for (let i = 0; i < 5; i++) {
      const x = rand(-half + 4, half - 4), z = rand(-half + 4, half - 4);
      if (Math.abs(x) < 6 && Math.abs(z) < 6) continue;
      const h = rand(1.2, 2.4);
      addCyl(g, 0.16, 0.2, h, 8, x, h / 2, z, matStd({ color: 0x5f7a4a, roughness: 0.95 }));
      addCyl(g, 0.1, 0.12, 0.8, 6, x + 0.3, h * 0.6, z, matStd({ color: 0x5f7a4a, roughness: 0.95 }), { rz: -0.7 });
    }
    // barraco de madeira
    const shedX = -half + 6, shedZ = -half + 7;
    addBox(g, 5, 2.4, 4, shedX, 1.2, shedZ, texturedMat(TEX.wood(), 2, 1, { roughness: 0.95 }));
    addBox(g, 5.4, 0.2, 4.4, shedX, 2.5, shedZ, matStd({ color: 0x6b5235, roughness: 0.9 }));
    addBox(g, 1.1, 1.9, 0.1, shedX, 0.95, shedZ + 2.04, matStd({ color: 0x4a3826, roughness: 0.9 }));
    ctx.colliders.push({ minX: shedX - 2.6, maxX: shedX + 2.6, minZ: shedZ - 2.2, maxZ: shedZ + 2.2 });
    // moitas secas
    for (let i = 0; i < 24; i++) {
      addBox(g, 0.08, rand(0.3, 0.7), 0.08, rand(-half + 2, half - 2), 0.2, rand(-half + 2, half - 2), dryMat, { rz: rand(-0.4, 0.4), cast: false });
    }
    // poste de madeira
    addCyl(g, 0.1, 0.14, 3.6, 6, 6, 1.8, 6, matStd({ color: 0x5a4632, roughness: 1 }));
    addBox(g, 1.4, 0.1, 0.1, 6.6, 3.4, 6, matStd({ color: 0x5a4632, roughness: 1 }));
  }

  function buildLab(def, g, ctx) {
    const half = def.half;
    const floorMat = texturedMat(TEX.tile(), 8, 8, { roughness: 0.35, metalness: 0.12, envMapIntensity: 0.5 });
    const wallMat = texturedMat(TEX.tile(), 4, 1.4, { roughness: 0.4, metalness: 0.1, envMapIntensity: 0.4 });
    addArenaShell(g, def, floorMat, wallMat, { ceiling: matStd({ color: 0xe7eae9, roughness: 0.8 }) });
    const white = matStd({ color: 0xe2e5e4, roughness: 0.5, metalness: 0.1 });
    const glass = new THREE.MeshStandardMaterial({ color: 0x9fc2c6, roughness: 0.08, metalness: 0.2, transparent: true, opacity: 0.28, envMap, envMapIntensity: 1 });
    // pilares
    for (const sx of [-1, 1]) for (const sz of [-1, 1]) addBox(g, 1.2, def.wallH, 1.2, sx * (half - 3), def.wallH / 2, sz * (half - 3), white);
    // câmara de vidro central
    for (const sx of [-1, 1]) for (const sz of [-1, 1]) addBox(g, 0.12, 3.2, 0.12, sx * 4.4, 1.6, sz * 4.4, white);
    addBox(g, 8.9, 0.12, 8.9, 0, 3.25, 0, white, { cast: false });
    const glassPane = new THREE.Mesh(new THREE.PlaneGeometry(8.6, 3.1), glass);
    glassPane.position.set(0, 1.6, -4.4); g.add(glassPane);
    // consoles
    for (const sx of [-1, 1]) {
      addBox(g, 3.2, 1.0, 0.9, sx * (half - 4.5), 0.5, -half + 2.2, matStd({ color: 0x2b3238, roughness: 0.45, metalness: 0.4 }));
      addBox(g, 2.7, 0.1, 0.7, sx * (half - 4.5), 1.03, -half + 2.2, matStd({ color: 0x11181d, roughness: 0.3 }));
      addBox(g, 2.4, 0.5, 0.06, sx * (half - 4.5), 1.5, -half + 2.6, new THREE.MeshBasicMaterial({ color: 0x6fd8c8 }), { cast: false });
      ctx.colliders.push({ minX: sx * (half - 4.5) - 1.7, maxX: sx * (half - 4.5) + 1.7, minZ: -half + 1.7, maxZ: -half + 2.8 });
    }
    // tubos no teto
    for (let i = 0; i < 5; i++) addCyl(g, 0.12, 0.12, half * 2, 8, 0, def.wallH - 0.5, -8 + i * 4, matStd({ color: 0xb9c0c2, roughness: 0.4, metalness: 0.5 }), { rz: Math.PI / 2 });
    // luzes embutidas
    for (let i = 0; i < 4; i++) {
      addBox(g, 3.4, 0.08, 0.5, (i % 2 ? 6 : -6), def.wallH - 0.12, (i < 2 ? -5 : 5), new THREE.MeshBasicMaterial({ color: 0xf4fbff }), { cast: false });
    }
    // macas de teste
    for (const sx of [-1, 1]) {
      addBox(g, 2.2, 0.12, 0.9, sx * 6.5, 0.85, 5.5, white);
      for (const d of [-0.9, 0.9]) addBox(g, 0.12, 0.85, 0.12, sx * 6.5 + d, 0.42, 5.5, matStd({ color: 0x9aa2a5, metalness: 0.6, roughness: 0.4 }));
    }
  }

  function buildMapGeometry(def, g, ctx) {
    switch (def.theme) {
      case 'room': return buildRoomDark(def, g, ctx);
      case 'city': return buildCity(def, g, ctx);
      case 'warehouse': return buildWarehouse(def, g, ctx);
      case 'alley': return buildAlley(def, g, ctx);
      case 'desert': return buildDesert(def, g, ctx);
      case 'lab': return buildLab(def, g, ctx);
      default: return buildWarehouse(def, g, ctx);
    }
  }

  // ------------------------------------------------------------
  // Luzes por mapa
  // ------------------------------------------------------------
  function buildMapLights(def) {
    const g = new THREE.Group();
    const L = def.light || {};
    const hemi = new THREE.HemisphereLight(0xffffff, 0x8a8f97, L.hemi !== undefined ? L.hemi : 0.6);
    g.add(hemi);
    if (L.amb) g.add(new THREE.AmbientLight(0xffffff, L.amb));

    const sun = new THREE.DirectionalLight(L.sun || 0xffffff, L.sunI !== undefined ? L.sunI : 1.1);
    sun.position.set(...(L.sunPos || [12, 22, 10]));
    sun.castShadow = true;
    sun.shadow.mapSize.set(2048, 2048);
    const sc = sun.shadow.camera;
    const r = Math.max(12, def.half + 4);
    sc.left = -r; sc.right = r; sc.top = r; sc.bottom = -r;
    sc.near = 1; sc.far = Math.max(120, def.half * 4);
    sun.shadow.bias = -0.00035;
    sun.shadow.normalBias = 0.02;
    g.add(sun);
    g.add(sun.target);

    // luz de preenchimento suave vinda do lado oposto
    const fill = new THREE.DirectionalLight(0xbfd0e8, 0.22);
    fill.position.set(-12, 10, -8);
    g.add(fill);

    if (def.theme === 'room') {
      const lamp = new THREE.PointLight(0xffe2b8, 0.35, 14, 2);
      lamp.position.set(0, def.wallH - 1, 0);
      g.add(lamp);
    }
    if (def.theme === 'city' || def.theme === 'alley') {
      // brilho noturno das janelas / postes ja vem do mapa
    }
    if (def.theme === 'lab') {
      const p = new THREE.PointLight(0xdff4ff, 0.55, 20, 2);
      p.position.set(0, 5, 0);
      g.add(p);
    }
    return g;
  }

  // ------------------------------------------------------------
  // Sangue em superfícies - canvas por piso/parede, com poças que crescem
  // ------------------------------------------------------------
  const bloodShapeCache = new Map();

  // Forma organica de respingo (deterministica por semente)
  function splatShape(seed) {
    if (bloodShapeCache.has(seed)) return bloodShapeCache.get(seed);
    const rnd = mulberry32(seed);
    const blobs = [{ dx: 0, dy: 0, r: 0.42, a: 0.95 }];
    const n = 5 + Math.floor(rnd() * 7);
    for (let i = 0; i < n; i++) {
      const ang = rnd() * TAU, dist = 0.28 + rnd() * 0.75;
      blobs.push({ dx: Math.cos(ang) * dist, dy: Math.sin(ang) * dist * 0.8, r: 0.06 + rnd() * 0.2, a: 0.3 + rnd() * 0.5 });
    }
    const runs = [];
    const nr = 1 + Math.floor(rnd() * 3);
    for (let i = 0; i < nr; i++) {
      const ang = rnd() * TAU;
      runs.push({ ang, len: 0.35 + rnd() * 0.9, w: 0.05 + rnd() * 0.08 });
    }
    const shape = { blobs, runs };
    bloodShapeCache.set(seed, shape);
    return shape;
  }

  function mulberry32(a) {
    return function () {
      a |= 0; a = (a + 0x6D2B79F5) | 0;
      let t = Math.imul(a ^ (a >>> 15), 1 | a);
      t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
      return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
    };
  }

  const BLOOD_COLORS = ['#5e060c', '#7d0a12', '#96101a', '#4a0409', '#a81622'];

  class BloodSurface {
    constructor(opts) {
      this.kind = opts.kind;
      this.plane = opts.plane;
      this.cw = opts.cw; this.ch = opts.ch;
      this.scaleX = opts.scaleX; this.scaleY = opts.scaleY;
      this.toUV = opts.toUV;
      this.max = opts.max || 60;
      this.canvas = document.createElement('canvas');
      this.canvas.width = this.cw; this.canvas.height = this.ch;
      this.ctx = this.canvas.getContext('2d');
      this.texture = new THREE.CanvasTexture(this.canvas);
      this.texture.encoding = THREE.sRGBEncoding;
      this.plane.material.map = this.texture;
      this.plane.material.needsUpdate = true;
      this.records = [];
      this.puddles = [];
      this.dirty = false;
      this._redrawTimer = 0;
      this._fadeTimer = 0;
      this._id = 0;
      this.maxPuddles = opts.maxPuddles || 0;
    }

    splat(point, size = 0.3, alpha = 1) {
      const uv = this.toUV(point);
      if (uv.u < -0.05 || uv.u > 1.05 || uv.v < -0.05 || uv.v > 1.05) return;
      const rec = {
        u: clamp(uv.u, 0, 1), v: clamp(uv.v, 0, 1),
        size: Math.max(0.02, size),
        alpha: clamp(alpha, 0.15, 1),
        shape: splatShape((Math.random() * 1e9) | 0),
        born: state.time,
      };
      this.records.push(rec);
      let removed = false;
      while (this.records.length > this.max) { this.records.shift(); removed = true; }
      this.drawSplat(rec);
      this.texture.needsUpdate = true;
      if (removed) this.dirty = true;
    }

    // poça viscosa que cresce no chão
    puddle(point, grow = 0.25) {
      if (!this.maxPuddles) return;
      const uv = this.toUV(point);
      if (uv.u < 0 || uv.u > 1 || uv.v < 0 || uv.v > 1) return;
      let best = null, bestD = 1e9;
      for (const p of this.puddles) {
        const d = Math.hypot((p.u - uv.u) * this.cw, (p.v - uv.v) * this.ch);
        if (d < bestD) { bestD = d; best = p; }
      }
      if (best && bestD < 70) {
        best.r = Math.min(best.maxR, best.r + grow * 14);
        best.alpha = Math.min(0.92, best.alpha + 0.02);
        best.grow = Math.min(1, best.grow + 0.12);
        this.drawPuddle(best);
        this.texture.needsUpdate = true;
      } else {
        if (this.puddles.length >= this.maxPuddles) this.puddles.shift();
        const p = {
          u: uv.u, v: uv.v, r: rand(6, 12), maxR: rand(40, 130),
          alpha: 0.5, grow: 0, seed: (Math.random() * 1e9) | 0,
        };
        this.puddles.push(p);
        this.drawPuddle(p);
        this.texture.needsUpdate = true;
      }
    }

    clear() {
      this.records.length = 0;
      this.puddles.length = 0;
      this.ctx.clearRect(0, 0, this.cw, this.ch);
      this.texture.needsUpdate = true;
      this.dirty = false;
    }

    update(dt) {
      this._redrawTimer += dt;
      this._fadeTimer += dt;

      // envelhecimento lento: manchas antigas perdem opacidade
      if (this._fadeTimer > 6) {
        this._fadeTimer = 0;
        let faded = false;
        for (const rec of this.records) {
          const age = state.time - rec.born;
          if (age > 150) { rec.alpha *= 0.9; faded = true; }
        }
        this.records = this.records.filter((r) => r.alpha > 0.06);
        if (faded) this.dirty = true;
      }

      if (this.dirty && this._redrawTimer > 0.22) {
        this._redrawTimer = 0;
        this.redraw();
      }
    }

    drawSplat(rec) {
      const c = this.ctx;
      const W = this.cw, H = this.ch;
      const x = rec.u * W, y = rec.v * H;
      const base = rec.size * Math.min(this.scaleX, this.scaleY);
      const R = Math.max(1.2, base);
      const sh = rec.shape;
      c.save();
      c.globalCompositeOperation = 'source-over';
      for (const b of sh.blobs) {
        const bx = x + b.dx * R, by = y + b.dy * R * (this.scaleY / this.scaleX);
        const br = Math.max(0.7, b.r * R);
        const grd = c.createRadialGradient(bx, by, 0, bx, by, br);
        const col = BLOOD_COLORS[(Math.abs(rec.shape.blobs.length + b.dx * 13) | 0) % BLOOD_COLORS.length];
        grd.addColorStop(0, hexA(col, 0.9 * rec.alpha * b.a));
        grd.addColorStop(0.6, hexA('#5e060c', 0.7 * rec.alpha * b.a));
        grd.addColorStop(1, hexA('#4a0409', 0));
        c.fillStyle = grd;
        c.beginPath(); c.arc(bx, by, br, 0, TAU); c.fill();
      }
      for (const run of sh.runs) {
        const len = run.len * R;
        const ex = x + Math.cos(run.ang) * len, ey = y + Math.sin(run.ang) * len;
        c.strokeStyle = hexA('#6a0710', 0.55 * rec.alpha);
        c.lineWidth = Math.max(0.7, run.w * R);
        c.lineCap = 'round';
        c.beginPath(); c.moveTo(x, y); c.lineTo(ex, ey); c.stroke();
      }
      c.restore();
    }

    drawPuddle(p) {
      const c = this.ctx;
      const x = p.u * this.cw, y = p.v * this.ch;
      const rnd = mulberry32(p.seed);
      const n = 7;
      for (let i = 0; i < n; i++) {
        const ang = rnd() * TAU, d = rnd() * p.r * 0.55;
        const bx = x + Math.cos(ang) * d, by = y + Math.sin(ang) * d * 0.9;
        const br = p.r * (0.55 + rnd() * 0.55);
        const grd = c.createRadialGradient(bx, by, 0, bx, by, br);
        grd.addColorStop(0, hexA('#74070e', p.alpha));
        grd.addColorStop(0.65, hexA('#5c050b', p.alpha * 0.85));
        grd.addColorStop(1, hexA('#4a0409', 0));
        c.fillStyle = grd;
        c.beginPath(); c.ellipse(bx, by, br, br * (0.7 + rnd() * 0.3), ang, 0, TAU); c.fill();
      }
      // brilho viscoso
      c.fillStyle = hexA('#c02836', p.alpha * 0.12);
      c.beginPath(); c.ellipse(x - p.r * 0.2, y - p.r * 0.25, p.r * 0.5, p.r * 0.22, -0.6, 0, TAU); c.fill();
    }

    redraw() {
      const c = this.ctx;
      c.clearRect(0, 0, this.cw, this.ch);
      for (const p of this.puddles) this.drawPuddle(p);
      for (const rec of this.records) this.drawSplat(rec);
      this.texture.needsUpdate = true;
      this.dirty = false;
    }
  }

  function hexA(hex, a) {
    const n = parseInt(hex.slice(1), 16);
    const r = (n >> 16) & 255, g = (n >> 8) & 255, b = n & 255;
    return `rgba(${r},${g},${b},${clamp(a, 0, 1)})`;
  }

  // Superfícies de sangue do mapa atual (piso + 4 paredes)
  let bloodSurfaces = [];
  let floorBlood = null;

  function disposeBloodSurfaces() {
    for (const s of bloodSurfaces) {
      if (s.plane.parent) s.plane.parent.remove(s.plane);
      s.plane.geometry.dispose();
      s.plane.material.dispose();
      s.texture.dispose();
    }
    bloodSurfaces = [];
    floorBlood = null;
  }

  function createBloodSurfaces(def) {
    disposeBloodSurfaces();
    const half = def.half, H = def.wallH;
    const floorRes = half > 30 ? 2048 : half > 14 ? 1536 : 1024;
    const wallRes = half > 30 ? 2048 : 1280;

    const mkPlane = (w, h, pos, rotY, rotX, rough) => {
      const m = new THREE.Mesh(
        new THREE.PlaneGeometry(w, h),
        new THREE.MeshStandardMaterial({
          transparent: true, roughness: rough, metalness: 0.03,
          envMap, envMapIntensity: rough < 0.5 ? 0.5 : 0.12,
          depthWrite: false, polygonOffset: true, polygonOffsetFactor: -4, polygonOffsetUnits: -4,
        })
      );
      m.position.copy(pos);
      if (rotY) m.rotation.y = rotY;
      if (rotX) m.rotation.x = rotX;
      m.receiveShadow = true;
      m.renderOrder = 4;
      scene.add(m);
      return m;
    };

    // piso (plano deitado logo acima do chão)
    const floorPlane = mkPlane(half * 2, half * 2, new THREE.Vector3(0, 0.015, 0), 0, -Math.PI / 2, 0.3);
    floorBlood = new BloodSurface({
      kind: 'floor', plane: floorPlane, cw: floorRes, ch: floorRes,
      scaleX: floorRes / (half * 2), scaleY: floorRes / (half * 2),
      max: 140, maxPuddles: 44,
      toUV: (p) => ({ u: (p.x + half) / (half * 2), v: (p.z + half) / (half * 2) }),
    });
    bloodSurfaces.push(floorBlood);

    // paredes
    const walls = [
      { pos: [0, H / 2, -half + 0.03], ry: 0, toUV: (p) => ({ u: (p.x + half) / (half * 2), v: 1 - p.y / H }) },
      { pos: [0, H / 2, half - 0.03], ry: Math.PI, toUV: (p) => ({ u: (half - p.x) / (half * 2), v: 1 - p.y / H }) },
      { pos: [-half + 0.03, H / 2, 0], ry: Math.PI / 2, toUV: (p) => ({ u: (half - p.z) / (half * 2), v: 1 - p.y / H }) },
      { pos: [half - 0.03, H / 2, 0], ry: -Math.PI / 2, toUV: (p) => ({ u: (p.z + half) / (half * 2), v: 1 - p.y / H }) },
    ];
    for (const w of walls) {
      const plane = mkPlane(half * 2, H, new THREE.Vector3(...w.pos), w.ry, 0, 0.6);
      bloodSurfaces.push(new BloodSurface({
        kind: 'wall', plane, cw: wallRes, ch: Math.max(128, Math.round(wallRes * H / (half * 2))),
        scaleX: wallRes / (half * 2), scaleY: (wallRes * H / (half * 2)) / H,
        max: 20, toUV: w.toUV,
      }));
    }
  }

  function updateBloodSurfaces(dt) {
    for (const s of bloodSurfaces) s.update(dt);
  }

  function clearBloodSurfaces() {
    for (const s of bloodSurfaces) s.clear();
  }

  // Respinga sangue perto de um ponto, escolhendo piso/parede
  function splatterAt(point, dir, amount = 1, big = 1) {
    if (!floorBlood) return;
    // piso
    const nFloor = Math.round(amount * (big > 1 ? 3 : 1.6));
    for (let i = 0; i < nFloor; i++) {
      const spread = 0.5 + big * 0.5;
      tmpV.set(
        point.x + dir.x * rand(0, 1.2) + rand(-spread, spread),
        rand(0.02, 0.5),
        point.z + dir.z * rand(0, 1.2) + rand(-spread, spread)
      );
      floorBlood.splat(tmpV, rand(0.14, 0.42) * big, rand(0.4, 0.95));
    }
    if (chance(0.35 + 0.2 * big)) floorBlood.puddle(point, rand(0.15, 0.5) * big);

    // paredes próximas na direção do respingo
    for (const s of bloodSurfaces) {
      if (s === floorBlood) continue;
      const wallPoint = tmpV2.copy(point);
      // projeta até a parede correspondente, se perto
      const half = MAPS[state.mapId] ? MAPS[state.mapId].half : 20;
      if (s.plane.position.z < 0 && dir.z < -0.15) wallPoint.z = -half + 0.1;
      else if (s.plane.position.z > 0 && dir.z > 0.15) wallPoint.z = half - 0.1;
      else if (s.plane.position.x < 0 && dir.x < -0.15) wallPoint.x = -half + 0.1;
      else if (s.plane.position.x > 0 && dir.x > 0.15) wallPoint.x = half - 0.1;
      else continue;
      wallPoint.y = clamp(point.y + rand(-0.6, 1.2), 0.2, MAPS[state.mapId].wallH - 0.2);
      if (chance(0.72 + big * 0.15)) {
        s.splat(wallPoint, rand(0.18, 0.5) * big, rand(0.45, 0.95));
        if (chance(0.6)) s.splat(wallPoint, rand(0.1, 0.25), 0.7);
        if (chance(0.35)) s.splat(tmpV3.copy(wallPoint).add(new THREE.Vector3(rand(-0.6, 0.6), rand(-0.3, 0.3), rand(-0.6, 0.6))), rand(0.06, 0.18), 0.55);
      }
    }
  }

  // ------------------------------------------------------------
  // Particulas de sangue (pool unico em Points + shader)
  // ------------------------------------------------------------
  class BloodParticles {
    constructor(max = 1000) {
      this.max = max;
      this.cursor = 0;
      const geo = new THREE.BufferGeometry();
      this.pos = new Float32Array(max * 3);
      this.col = new Float32Array(max * 3);
      this.size = new Float32Array(max);
      this.alpha = new Float32Array(max);
      geo.setAttribute('position', new THREE.BufferAttribute(this.pos, 3).setUsage(THREE.DynamicDrawUsage));
      geo.setAttribute('pcolor', new THREE.BufferAttribute(this.col, 3).setUsage(THREE.DynamicDrawUsage));
      geo.setAttribute('psize', new THREE.BufferAttribute(this.size, 1).setUsage(THREE.DynamicDrawUsage));
      geo.setAttribute('palpha', new THREE.BufferAttribute(this.alpha, 1).setUsage(THREE.DynamicDrawUsage));
      this.geo = geo;

      this.mat = new THREE.ShaderMaterial({
        transparent: true, depthWrite: false,
        vertexShader: `
          attribute float psize;
          attribute float palpha;
          attribute vec3 pcolor;
          varying float vA;
          varying vec3 vC;
          void main() {
            vA = palpha;
            vC = pcolor;
            vec4 mv = modelViewMatrix * vec4(position, 1.0);
            gl_PointSize = min(38.0, psize * (320.0 / max(0.1, -mv.z)));
            gl_Position = projectionMatrix * mv;
          }`,
        fragmentShader: `
          varying float vA;
          varying vec3 vC;
          void main() {
            vec2 uv = gl_PointCoord - 0.5;
            float d = length(uv);
            float a = smoothstep(0.5, 0.1, d) * vA;
            if (a < 0.015) discard;
            gl_FragColor = vec4(vC, a);
          }`,
      });
      this.points = new THREE.Points(geo, this.mat);
      this.points.frustumCulled = false;
      this.points.renderOrder = 6;
      scene.add(this.points);

      // dados em JS (vida, velocidade)
      this.vel = new Float32Array(max * 3);
      this.life = new Float32Array(max);
      this.maxLife = new Float32Array(max);
      this.baseSize = new Float32Array(max);
      this.active = 0;
    }

    spawn(p, dir, opts = {}) {
      const i = this.cursor;
      this.cursor = (this.cursor + 1) % this.max;
      const i3 = i * 3;
      this.pos[i3] = p.x; this.pos[i3 + 1] = p.y; this.pos[i3 + 2] = p.z;
      const speed = opts.speed !== undefined ? opts.speed : rand(2, 7);
      const spread = opts.spread !== undefined ? opts.spread : 0.55;
      const d = tmpV.copy(dir || UP).normalize();
      this.vel[i3] = (d.x + rand(-spread, spread)) * speed;
      this.vel[i3 + 1] = (d.y + rand(-spread, spread)) * speed + rand(0.4, 2.2);
      this.vel[i3 + 2] = (d.z + rand(-spread, spread)) * speed;
      const c = new THREE.Color().setHSL(rand(0.985, 1.005), rand(0.72, 0.95), rand(0.2, 0.4));
      if (opts.color) c.set(opts.color);
      this.col[i3] = c.r; this.col[i3 + 1] = c.g; this.col[i3 + 2] = c.b;
      const s = opts.size !== undefined ? opts.size : rand(0.05, 0.16);
      this.baseSize[i] = s;
      this.size[i] = s;
      this.life[i] = this.maxLife[i] = opts.life || rand(0.5, 1.4);
      this.alpha[i] = 1;
      this.geo.attributes.pcolor.needsUpdate = true;
      return i;
    }

    // Jato principal: muitas gotas rapidas + nevoa lenta
    burst(point, dir, power = 1, opts = {}) {
      const n = Math.round((opts.count || 26) * power);
      for (let k = 0; k < n; k++) {
        this.spawn(point, dir, {
          speed: rand(2.5, 9) * power,
          spread: opts.spread !== undefined ? opts.spread : 0.5,
          size: rand(0.04, 0.13) * (1 + power * 0.25),
          life: rand(0.35, 1.1),
        });
      }
      const mist = Math.round(n * 0.4);
      for (let k = 0; k < mist; k++) {
        this.spawn(point, dir, {
          speed: rand(0.4, 2.2), spread: 1.1,
          size: rand(0.1, 0.26), life: rand(0.6, 1.5),
        });
      }
    }

    drip(point) {
      this.spawn(point, DOWN, { speed: rand(0.2, 0.8), spread: 0.08, size: rand(0.03, 0.07), life: rand(0.8, 1.6) });
    }

    update(dt) {
      const half = MAPS[state.mapId] ? MAPS[state.mapId].half : 20;
      let any = false;
      for (let i = 0; i < this.max; i++) {
        if (this.life[i] <= 0) { this.alpha[i] = 0; continue; }
        any = true;
        const i3 = i * 3;
        this.life[i] -= dt;
        if (this.life[i] <= 0) { this.alpha[i] = 0; continue; }
        // fisica: gravidade + arrasto
        this.vel[i3 + 1] -= 11.5 * dt;
        const drag = Math.exp(-1.6 * dt);
        this.vel[i3] *= drag; this.vel[i3 + 1] *= drag; this.vel[i3 + 2] *= drag;
        this.pos[i3] += this.vel[i3] * dt;
        this.pos[i3 + 1] += this.vel[i3 + 1] * dt;
        this.pos[i3 + 2] += this.vel[i3 + 2] * dt;

        const x = this.pos[i3], y = this.pos[i3 + 1], z = this.pos[i3 + 2];
        // chao: respinga e morre
        if (y <= 0.02) {
          if (floorBlood && chance(0.42)) floorBlood.splat(tmpV.set(x, 0.02, z), this.baseSize[i] * rand(1.5, 3.4), rand(0.3, 0.8));
          if (floorBlood && chance(0.22)) floorBlood.puddle(tmpV.set(x, 0.02, z), 0.16);
          this.life[i] = 0; this.alpha[i] = 0;
          continue;
        }
        // paredes
        if (Math.abs(x) > half - 0.06 || Math.abs(z) > half - 0.06) {
          for (const s of bloodSurfaces) {
            if (s === floorBlood) continue;
            const wp = tmpV2.set(x, y, z);
            if (Math.abs(x) > half - 0.06 && Math.abs(s.plane.position.x) > half - 1) {
              wp.x = Math.sign(x) * (half - 0.04);
              s.splat(wp, this.baseSize[i] * rand(1.2, 2.6), rand(0.3, 0.75));
            } else if (Math.abs(z) > half - 0.06 && Math.abs(s.plane.position.z) > half - 1) {
              wp.z = Math.sign(z) * (half - 0.04);
              s.splat(wp, this.baseSize[i] * rand(1.2, 2.6), rand(0.3, 0.75));
            }
          }
          this.life[i] = 0; this.alpha[i] = 0;
          continue;
        }
        this.alpha[i] = Math.min(1, (this.life[i] / Math.min(0.45, this.maxLife[i])) * 0.95);
      }
      this.geo.attributes.position.needsUpdate = true;
      this.geo.attributes.psize.needsUpdate = true;
      this.geo.attributes.palpha.needsUpdate = true;
      return any;
    }
  }

  const UP = new THREE.Vector3(0, 1, 0);
  const DOWN = new THREE.Vector3(0, -1, 0);
  const bloodParticles = new BloodParticles(1000);

  // ------------------------------------------------------------
  // Flash branco curto no ponto do acerto (feedback)
  // ------------------------------------------------------------
  class FlashPool {
    constructor(n = 8) {
      this.items = [];
      const geo = new THREE.SphereGeometry(1, 8, 6);
      for (let i = 0; i < n; i++) {
        const mat = new THREE.MeshBasicMaterial({ color: 0xffffff, transparent: true, opacity: 0, depthWrite: false });
        const m = new THREE.Mesh(geo, mat);
        m.visible = false;
        m.renderOrder = 8;
        scene.add(m);
        this.items.push({ mesh: m, life: 0, max: 0.09 });
      }
      this.cursor = 0;
    }
    flash(point, size = 0.12) {
      const it = this.items[this.cursor];
      this.cursor = (this.cursor + 1) % this.items.length;
      it.mesh.position.copy(point);
      it.mesh.scale.setScalar(size);
      it.mesh.material.opacity = 0.95;
      it.mesh.visible = true;
      it.life = it.max;
    }
    update(dt) {
      for (const it of this.items) {
        if (it.life <= 0) continue;
        it.life -= dt;
        it.mesh.material.opacity = Math.max(0, it.life / it.max) * 0.95;
        it.mesh.scale.multiplyScalar(1 + dt * 10);
        if (it.life <= 0) it.mesh.visible = false;
      }
    }
  }
  const flashes = new FlashPool(8);

  // ------------------------------------------------------------
  // Corpos fisicos (pedacos, orgaos, ossos, dentes)
  // ------------------------------------------------------------
  const debris = [];
  const MAX_DEBRIS = 38;

  function spawnDebris(mesh, opts = {}) {
    if (debris.length >= MAX_DEBRIS) removeDebris(0);
    debrisGroup.add(mesh);
    const b = {
      mesh,
      vel: opts.vel ? opts.vel.clone() : new THREE.Vector3(),
      angVel: opts.angVel ? opts.angVel.clone() : new THREE.Vector3(rand(-6, 6), rand(-6, 6), rand(-6, 6)),
      radius: opts.radius || 0.12,
      restY: opts.restY !== undefined ? opts.restY : (opts.radius || 0.12),
      mass: opts.mass || 1,
      bleed: opts.bleed !== undefined ? opts.bleed : 1.5,
      stain: 0,
      age: 0,
      kind: opts.kind || 'limb',
      ownGeo: !!opts.ownGeo,
      puddle: !!opts.puddle,
    };
    mesh.userData.body = b;
    debris.push(b);
    return b;
  }

  function removeDebris(index) {
    const b = debris[index];
    if (!b) return;
    debrisGroup.remove(b.mesh);
    if (b.ownGeo) {
      b.mesh.traverse((o) => {
        if (o.isMesh && o.geometry && o.geometry !== boxGeo(1, 1, 1)) o.geometry.dispose();
      });
    }
    debris.splice(index, 1);
  }

  function clearDebris() {
    while (debris.length) removeDebris(debris.length - 1);
  }

  function updateDebris(dt) {
    const half = MAPS[state.mapId] ? MAPS[state.mapId].half : 20;
    for (let i = debris.length - 1; i >= 0; i--) {
      const b = debris[i];
      b.age += dt;
      b.vel.y -= 13.5 * dt;
      b.mesh.position.addScaledVector(b.vel, dt);

      b.mesh.rotation.x += b.angVel.x * dt;
      b.mesh.rotation.y += b.angVel.y * dt;
      b.mesh.rotation.z += b.angVel.z * dt;

      const p = b.mesh.position;
      // chao
      if (p.y < b.restY) {
        p.y = b.restY;
        if (b.vel.y < -1.2) {
          // quique + respingo
          b.vel.y *= -0.28;
          b.vel.x *= 0.7; b.vel.z *= 0.7;
          b.angVel.multiplyScalar(0.6);
          if (b.bleed > 0 && floorBlood) {
            floorBlood.splat(p, rand(0.15, 0.4), rand(0.45, 0.9));
            floorBlood.puddle(p, rand(0.2, 0.5));
          }
          Sfx.impact('flesh', 0.6);
        } else {
          b.vel.y = 0;
          b.vel.x *= Math.max(0, 1 - 5 * dt);
          b.vel.z *= Math.max(0, 1 - 5 * dt);
          b.angVel.multiplyScalar(Math.max(0, 1 - 5 * dt));
          // mancha o membro caido e continua sangrando
          if (b.bleed > 0) {
            b.stain += dt;
            if (b.stain > 0.3) {
              b.stain = 0;
              bloodParticles.drip(tmpV.copy(p).setY(0.06));
              if (floorBlood) floorBlood.puddle(tmpV.copy(p).setY(0.02), 0.22);
              if (b.mesh.material && b.mesh.material.color) {
                b.mesh.material.color.lerp(new THREE.Color(0x5e0a10), 0.06);
              }
            }
          }
        }
      }
      // paredes
      if (p.x > half - 0.4) { p.x = half - 0.4; b.vel.x *= -0.4; }
      if (p.x < -half + 0.4) { p.x = -half + 0.4; b.vel.x *= -0.4; }
      if (p.z > half - 0.4) { p.z = half - 0.4; b.vel.z *= -0.4; }
      if (p.z < -half + 0.4) { p.z = -half + 0.4; b.vel.z *= -0.4; }

      // sangramento no ar
      if (b.bleed > 0 && p.y > b.restY + 0.05 && chance(0.35)) {
        bloodParticles.drip(tmpV.copy(p).addScaledVector(b.vel, -0.02));
      }

      // remove pedacos muito antigos
      if (b.age > 150) { removeDebris(i); continue; }
    }
  }

  // ------------------------------------------------------------
  // Helpers de gore
  // ------------------------------------------------------------
  function addBlood(liters) {
    state.stats.blood += liters;
    updateStatsHUD();
  }

  function hitstop(sec = 0.04) {
    state.hitstop = Math.max(state.hitstop, sec);
  }

  function shake(amount = 0.3) {
    state.shake = Math.min(1.2, state.shake + amount);
  }

  // Tampa de ferida: disco de carne + anel osseo + nucleo (cerebro)
  function makeWoundCap(radius, opts = {}) {
    const g = new THREE.Group();
    const fleshMat = new THREE.MeshStandardMaterial({ color: 0x8f1420, roughness: 0.32, metalness: 0.05, emissive: 0x3a0509, emissiveIntensity: 0.4 });
    const disc = new THREE.Mesh(new THREE.CircleGeometry(radius, 18), fleshMat);
    g.add(disc);
    // anel de carne mais escuro
    const rim = new THREE.Mesh(new THREE.RingGeometry(radius * 0.82, radius * 1.02, 18), new THREE.MeshStandardMaterial({ color: 0x5c0a12, roughness: 0.5, side: THREE.DoubleSide }));
    rim.position.z = 0.001;
    g.add(rim);
    if (opts.bone) {
      const boneRing = new THREE.Mesh(new THREE.RingGeometry(radius * 0.5, radius * 0.72, 16), new THREE.MeshStandardMaterial({ color: 0xe8ddc4, roughness: 0.55 }));
      boneRing.position.z = 0.002;
      g.add(boneRing);
    }
    if (opts.brain) {
      const brain = new THREE.Mesh(new THREE.SphereGeometry(radius * 0.5, 10, 8), new THREE.MeshStandardMaterial({ color: 0xc98a92, roughness: 0.35, emissive: 0x552028, emissiveIntensity: 0.35 }));
      brain.scale.z = 0.4;
      brain.position.z = 0.006;
      g.add(brain);
    }
    if (opts.marrow) {
      const marrow = new THREE.Mesh(new THREE.CircleGeometry(radius * 0.35, 10), new THREE.MeshStandardMaterial({ color: 0x7a3a32, roughness: 0.6 }));
      marrow.position.z = 0.004;
      g.add(marrow);
    }
    return g;
  }

  // Deforma a malha no ponto exato do acerto (indentacao/rasgo)
  function dentMesh(mesh, worldPoint, worldDir, strength = 1) {
    if (!mesh.geometry || !mesh.geometry.attributes.position) return;
    if ((mesh.userData.dents || 0) > 6) return;
    mesh.userData.dents = (mesh.userData.dents || 0) + 1;
    const local = mesh.worldToLocal(worldPoint.clone());
    const d = worldDir.clone().transformDirection(mesh.matrixWorld.clone().invert()).normalize();
    const pos = mesh.geometry.attributes.position;
    const v = new THREE.Vector3();
    const radius = 0.16 + strength * 0.06;
    for (let i = 0; i < pos.count; i++) {
      v.fromBufferAttribute(pos, i);
      const dist = v.distanceTo(local);
      if (dist < radius) {
        const fall = 1 - dist / radius;
        v.addScaledVector(d, -0.045 * strength * fall * fall);
        pos.setXYZ(i, v.x, v.y, v.z);
      }
    }
    pos.needsUpdate = true;
    mesh.geometry.computeVertexNormals();

    // marca vermelha no local
    const wound = new THREE.Mesh(
      new THREE.SphereGeometry(0.035 + strength * 0.012, 8, 6),
      new THREE.MeshStandardMaterial({ color: 0x7d0a12, roughness: 0.3, emissive: 0x2a0306, emissiveIntensity: 0.5 })
    );
    wound.position.copy(local);
    wound.scale.z = 0.35;
    mesh.add(wound);
    if (mesh.userData.woundMarks) mesh.userData.woundMarks.push(wound);
  }

  // Organo simples (esferas com brilho)
  const organGeo = new THREE.SphereGeometry(1, 10, 8);
  function spawnOrgan(point, dir, kind = 'gore') {
    const colors = { heart: 0x7d0f16, liver: 0x5c2a20, lung: 0xa2606a, intestine: 0xb06a62, brain: 0xc98a92, kidney: 0x6e2a28, gore: 0x8a1018 };
    const m = new THREE.Mesh(organGeo, new THREE.MeshStandardMaterial({ color: colors[kind] || colors.gore, roughness: 0.28, metalness: 0.05, emissive: 0x260508, emissiveIntensity: 0.3 }));
    m.scale.set(rand(0.03, 0.07), rand(0.03, 0.07), rand(0.03, 0.07));
    if (kind === 'intestine') m.scale.set(rand(0.06, 0.09), rand(0.02, 0.035), rand(0.02, 0.035));
    m.position.copy(point);
    m.castShadow = true;
    const b = spawnDebris(m, {
      vel: tmpV.copy(dir).multiplyScalar(rand(2, 6)).add(new THREE.Vector3(rand(-1, 1), rand(1, 3), rand(-1, 1))),
      angVel: new THREE.Vector3(rand(-8, 8), rand(-8, 8), rand(-8, 8)),
      radius: 0.03, restY: 0.03, bleed: rand(0.6, 1.6), kind: 'organ',
    });
    return b;
  }

  function spawnTeeth(point, dir, n = 5) {
    const toothGeo = new THREE.BoxGeometry(0.022, 0.03, 0.018);
    const toothMat = new THREE.MeshStandardMaterial({ color: 0xe9e2ce, roughness: 0.5 });
    for (let i = 0; i < n; i++) {
      const m = new THREE.Mesh(toothGeo, toothMat);
      m.position.copy(point).add(new THREE.Vector3(rand(-0.05, 0.05), rand(-0.03, 0.05), rand(-0.05, 0.05)));
      spawnDebris(m, {
        vel: tmpV.copy(dir).multiplyScalar(rand(1, 3.6)).add(new THREE.Vector3(rand(-2, 2), rand(1, 3.4), rand(-2, 2))),
        radius: 0.012, restY: 0.012, bleed: 0.15, kind: 'tooth',
      });
    }
  }

  function spawnBoneShard(point, dir) {
    const m = new THREE.Mesh(new THREE.CylinderGeometry(0.018, 0.03, rand(0.09, 0.17), 5), new THREE.MeshStandardMaterial({ color: 0xe5dbc2, roughness: 0.5 }));
    m.position.copy(point);
    spawnDebris(m, {
      vel: tmpV.copy(dir).multiplyScalar(rand(1.5, 4)).add(new THREE.Vector3(rand(-1, 1), rand(1.5, 3), rand(-1, 1))),
      radius: 0.02, restY: 0.02, bleed: 0.8, kind: 'bone',
    });
  }

  // Jato de sangue na direcao oposta ao golpe + respingos + poieira
  function goreBurst(point, hitDir, power = 1, opts = {}) {
    const back = tmpV.copy(hitDir).multiplyScalar(-1);
    bloodParticles.burst(point, back, power, { count: opts.count || 26, spread: 0.6 });
    splatterAt(point, back, power, power > 1.6 ? 2 : 1);
    flashes.flash(point, 0.06 + power * 0.03);
    addBlood(0.12 * power + rand(0, 0.08));
    state.goreEdge = Math.min(1, (state.goreEdge || 0) + 0.14 * power);
    Sfx.impact(opts.bone ? 'bone' : 'flesh', clamp(0.5 + power * 0.25, 0.5, 1.4));
    hitstop(0.04);
    if (opts.bone) spawnBoneShard(point, back);
    if (opts.teeth) spawnTeeth(point, back, opts.teeth);
    if (opts.organs) {
      const n = opts.organs;
      for (let i = 0; i < n; i++) spawnOrgan(point, back, pick(['gore', 'brain', 'intestine', 'liver']));
    }
  }

  // ------------------------------------------------------------
  // Corte por plano em geometria (pedaco mantido / removido / tampa)
  // ------------------------------------------------------------
  function clipTriangle(a, b, c, plane, out, capPts, capKeys) {
    const verts = [[a, plane.distanceToPoint(a)], [b, plane.distanceToPoint(b)], [c, plane.distanceToPoint(c)]];
    const poly = [];
    for (let i = 0; i < 3; i++) {
      const [p1, d1] = verts[i];
      const [p2, d2] = verts[(i + 1) % 3];
      if (d1 >= 0) poly.push(p1);
      if ((d1 >= 0) !== (d2 >= 0)) {
        const t = d1 / (d1 - d2);
        const p = new THREE.Vector3().lerpVectors(p1, p2, t);
        poly.push(p);
        if (capPts) {
          const k = Math.round(p.x * 2000) + '|' + Math.round(p.y * 2000) + '|' + Math.round(p.z * 2000);
          if (!capKeys.has(k)) { capKeys.add(k); capPts.push(p); }
        }
      }
    }
    for (let i = 1; i + 1 < poly.length; i++) {
      out.push(poly[0].x, poly[0].y, poly[0].z, poly[i].x, poly[i].y, poly[i].z, poly[i + 1].x, poly[i + 1].y, poly[i + 1].z);
    }
  }

  function positionsToGeometry(arr) {
    if (arr.length < 9) return null;
    const g = new THREE.BufferGeometry();
    g.setAttribute('position', new THREE.Float32BufferAttribute(arr, 3));
    g.computeVertexNormals();
    g.computeBoundingSphere();
    return g;
  }

  // Retorna { kept, removed, cap, keptTris, removedTris, removedFrac }
  function sliceGeometry(geo, plane) {
    const src = geo.index ? geo.toNonIndexed() : geo.clone();
    const pos = src.attributes.position;
    const keep = [], rem = [], capPts = [], capKeys = new Set();
    const a = new THREE.Vector3(), b = new THREE.Vector3(), c = new THREE.Vector3();
    const invPlane = plane.clone().negate();
    for (let i = 0; i < pos.count; i += 3) {
      a.fromBufferAttribute(pos, i);
      b.fromBufferAttribute(pos, i + 1);
      c.fromBufferAttribute(pos, i + 2);
      clipTriangle(a, b, c, plane, keep, capPts, capKeys);
      clipTriangle(a, b, c, invPlane, rem, null, null);
    }
    const kept = positionsToGeometry(keep);
    const removed = positionsToGeometry(rem);
    if (!kept || !removed || capPts.length < 3) {
      if (src !== geo) src.dispose();
      return null;
    }
    const totalTris = keep.length / 9 + rem.length / 9;
    const result = {
      kept, removed, capPts,
      removedFrac: clamp((rem.length / 9) / totalTris, 0.02, 0.98),
      planeNormal: plane.normal.clone(),
    };
    if (src !== geo) src.dispose();
    return result;
  }

  // Tampa de corte: disco de carne + anel osseo + miolo
  function makeCapGroup(capPts, normal, opts = {}) {
    if (!capPts || capPts.length < 3) return null;
    const center = new THREE.Vector3();
    for (const p of capPts) center.add(p);
    center.multiplyScalar(1 / capPts.length);

    let u = new THREE.Vector3(1, 0, 0);
    if (Math.abs(normal.dot(u)) > 0.9) u.set(0, 1, 0);
    u.crossVectors(normal, u).normalize();
    const v = new THREE.Vector3().crossVectors(normal, u).normalize();

    const sorted = capPts.slice().sort((p, q) => {
      const pp = p.clone().sub(center), qq = q.clone().sub(center);
      return Math.atan2(pp.dot(v), pp.dot(u)) - Math.atan2(qq.dot(v), qq.dot(u));
    });
    const fan = [];
    for (let i = 0; i < sorted.length; i++) {
      const p1 = sorted[i], p2 = sorted[(i + 1) % sorted.length];
      fan.push(center.x, center.y, center.z, p1.x, p1.y, p1.z, p2.x, p2.y, p2.z);
    }
    const fanGeo = positionsToGeometry(fan);
    if (!fanGeo) return null;

    let radius = 0.02;
    for (const p of sorted) radius = Math.max(radius, p.distanceTo(center));

    const group = new THREE.Group();
    const flesh = new THREE.Mesh(fanGeo, new THREE.MeshStandardMaterial({
      color: opts.zombie ? 0x6d1a1a : 0x941523, roughness: 0.3, metalness: 0.04,
      side: THREE.DoubleSide, emissive: 0x2a0407, emissiveIntensity: 0.45,
    }));
    group.add(flesh);

    const quat = new THREE.Quaternion().setFromUnitVectors(new THREE.Vector3(0, 0, 1), normal.clone().normalize());

    if (opts.bone) {
      const ring = new THREE.Mesh(new THREE.RingGeometry(radius * 0.42, radius * 0.66, 16), new THREE.MeshStandardMaterial({ color: 0xe4d9bf, roughness: 0.55, side: THREE.DoubleSide }));
      ring.position.copy(center).addScaledVector(normal, 0.002);
      ring.quaternion.copy(quat);
      group.add(ring);
    }
    if (opts.brain) {
      const brain = new THREE.Mesh(new THREE.SphereGeometry(radius * 0.46, 10, 8), new THREE.MeshStandardMaterial({ color: 0xc98a92, roughness: 0.32, emissive: 0x4a1c24, emissiveIntensity: 0.4 }));
      brain.position.copy(center).addScaledVector(normal, 0.006);
      brain.scale.z = 0.4;
      group.add(brain);
    }
    group.userData.radius = radius;
    group.userData.center = center;
    return group;
  }

  // ------------------------------------------------------------
  // Jogador / colisao
  // ------------------------------------------------------------
  const EYE = 1.66;
  const player = {
    pos: new THREE.Vector3(0, 0, 5),
    yaw: 0, pitch: -0.06,
    hp: 100,
    blood: 5.0,
    damage: { head: 0, torso: 0, armL: 0, armR: 0, legL: 0, legR: 0 },
    bob: 0,
    moving: false,
    vel: new THREE.Vector3(),
  };

  let mapColliders = [];

  function resolveCircle(x, z, r, colliders, half) {
    x = clamp(x, -half + r, half - r);
    z = clamp(z, -half + r, half - r);
    for (const c of colliders) {
      const minX = c.minX - r, maxX = c.maxX + r, minZ = c.minZ - r, maxZ = c.maxZ + r;
      if (x > minX && x < maxX && z > minZ && z < maxZ) {
        const dx1 = x - minX, dx2 = maxX - x, dz1 = z - minZ, dz2 = maxZ - z;
        const m = Math.min(dx1, dx2, dz1, dz2);
        if (m === dx1) x = minX;
        else if (m === dx2) x = maxX;
        else if (m === dz1) z = minZ;
        else z = maxZ;
      }
    }
    return { x, z };
  }

  // ------------------------------------------------------------
  // Manequins / NPCs
  // ------------------------------------------------------------
  const debrisGroup = new THREE.Group();
  scene.add(debrisGroup);
  const targetsGroup = new THREE.Group();
  scene.add(targetsGroup);

  const mannequins = [];
  const MAX_MANNEQUINS = 10;

  const SKIN_TONES = [0xd9b08c, 0xc79a73, 0xa9764f, 0x8a5c3c, 0xe4c2a0, 0xb5835e, 0x6f4a30];
  const SHIRT_COLORS = [0x4a6fa5, 0x8a3b3b, 0x3f6b4a, 0x6b5a8a, 0xb08a3a, 0x2f5f6b, 0x7a4a2a, 0x555b63, 0xa85a3a, 0x3a6b6b];
  const PANTS_COLORS = [0x2b3138, 0x3a3f4a, 0x4a4030, 0x2f3a2f, 0x33363d, 0x4a3a3a];
  const HAIR_COLORS = [0x1c1712, 0x3a2a1a, 0x6b4a2a, 0x141414, 0x7a5a3a, 0x2a2018];

  class Mannequin {
    constructor(opts = {}) {
      this.type = opts.type === 'zombie' ? 'zombie' : 'normal';
      this.sex = opts.sex || (chance(0.5) ? 'm' : 'f');
      this.look = opts.look || (chance(0.28) ? 'soldier' : 'civil');
      this.hf = this.sex === 'f' ? rand(0.92, 0.98) : rand(0.98, 1.05);
      this.root = new THREE.Group();
      this.root.position.set(opts.x || 0, 0, opts.z || 0);
      this.root.rotation.order = 'YXZ';
      this.root.rotation.y = opts.ry || 0;
      this.parts = [];
      this.byId = {};
      this.bleeders = [];
      this.stumps = [];
      this.hp = 14;
      this.dead = false;
      this.down = false;
      this.downT = 0;
      this.fallX = 1;
      this.ai = 'idle';
      this.aiT = 0;
      this.aimTime = 0;
      this.attackCd = 0;
      this.walkPhase = rand(0, 10);
      this.speed = 0;
      this.lastScream = rand(-2, 0);
      this.leanX = 0; this.leanZ = 0; this.leanVX = 0; this.leanVZ = 0; this.tiltX = 0;
      this.home = new THREE.Vector3(opts.x || 0, 0, opts.z || 0);
      this.build();
      targetsGroup.add(this.root);
      mannequins.push(this);
    }

    Y(v) { return v * this.hf; }

    addPart(id, cfg) {
      const parentPart = cfg.parent ? this.byId[cfg.parent] : null;
      const pivot = new THREE.Group();
      pivot.position.set(cfg.joint[0], cfg.joint[1], cfg.joint[2]);
      pivot.userData.partId = id;
      (parentPart ? parentPart.pivot : this.root).add(pivot);

      const geo = cfg.geo();
      const mesh = new THREE.Mesh(geo, cfg.mat);
      mesh.castShadow = true;
      mesh.receiveShadow = true;
      pivot.add(mesh);

      const part = {
        mannequin: this,
        id, pivot, mesh, parent: parentPart, children: [],
        hp: cfg.hp, maxHp: cfg.hp, mass: cfg.mass, radius: cfg.radius,
        kind: cfg.kind, len: cfg.len, detached: false, body: null,
        mat: cfg.mat, bleedRate: 0, bleedTimer: 0,
      };
      mesh.userData.part = part;
      if (parentPart) parentPart.children.push(part);
      this.parts.push(part);
      this.byId[id] = part;
      return part;
    }

    build() {
      const H = this.hf;
      const fem = this.sex === 'f';
      const zombie = this.type === 'zombie';

      const skinColor = new THREE.Color(pick(SKIN_TONES));
      if (zombie) skinColor.set(0x7d8f5e).lerp(new THREE.Color(0x5f7348), rand(0, 0.5));
      this.skinMat = new THREE.MeshStandardMaterial({ color: skinColor, roughness: 0.62, metalness: 0.02 });
      this.shirtMat = new THREE.MeshStandardMaterial({ color: zombie ? 0x3f4a33 : pick(SHIRT_COLORS), roughness: 0.92 });
      this.pantsMat = new THREE.MeshStandardMaterial({ color: zombie ? 0x2f3829 : pick(PANTS_COLORS), roughness: 0.95 });
      this.shoeMat = new THREE.MeshStandardMaterial({ color: zombie ? 0x2a2a24 : pick([0x24262a, 0xd8d4c8, 0x5a3a2a]), roughness: 0.8 });
      this.hairMat = new THREE.MeshStandardMaterial({ color: zombie ? 0x24301e : pick(HAIR_COLORS), roughness: 0.95 });
      if (this.look === 'soldier') {
        this.shirtMat.color.set(zombie ? 0x3d4632 : pick([0x3a423c, 0x3f444a, 0x4a4a38]));
        this.pantsMat.color.set(zombie ? 0x2f3829 : pick([0x2b302b, 0x30343a]));
        this.shoeMat.color.set(0x17191b);
        this.shoeMat.roughness = 0.9;
      }

      const sx = (fem ? 0.17 : 0.215);
      const hx = (fem ? 0.13 : 0.11);
      const chestTop = fem ? 0.15 : 0.185;
      const chestBot = fem ? 0.135 : 0.15;
      const abTop = fem ? 0.14 : 0.135;
      const abBot = fem ? 0.155 : 0.12;

      // ---------- tronco ----------
      const chest = this.addPart('chest', {
        parent: null, joint: [0, this.Y(1.54), 0], kind: 'torso', hp: 9, mass: 18, radius: 0.22, len: this.Y(0.42),
        mat: this.shirtMat,
        geo: () => {
          const g = new THREE.CylinderGeometry(chestTop, chestBot, this.Y(0.42), 14, 4);
          g.translate(0, -this.Y(0.42) / 2, 0);
          g.scale(1, 1, fem ? 0.68 : 0.62);
          return g;
        },
      });

      const abdomen = this.addPart('abdomen', {
        parent: 'chest', joint: [0, -this.Y(0.42), 0], kind: 'torso', hp: 4, mass: 9, radius: 0.17, len: this.Y(0.2),
        mat: this.shirtMat,
        geo: () => {
          const g = new THREE.CylinderGeometry(abTop, abBot, this.Y(0.2), 12, 3);
          g.translate(0, -this.Y(0.2) / 2, 0);
          g.scale(1, 1, 0.7);
          return g;
        },
      });

      // ---------- cabeca ----------
      const head = this.addPart('head', {
        parent: 'chest', joint: [0, 0, 0], kind: 'head', hp: 3, mass: 3.4, radius: 0.14, len: 0.3,
        mat: this.skinMat,
        geo: () => {
          const g = new THREE.SphereGeometry(0.128, 18, 14);
          g.scale(0.96, 1.16, 1);
          g.translate(0, 0.14, 0);
          return g;
        },
      });
      this.buildFace(head);
      this.buildHair(head);

      // ---------- bracos ----------
      for (const side of ['L', 'R']) {
        const s = side === 'L' ? -1 : 1;
        const arm = this.addPart('upperArm' + side, {
          parent: 'chest', joint: [s * sx, -this.Y(0.09), 0], kind: 'arm', hp: 1.9, mass: 2.1, radius: 0.085, len: this.Y(0.26),
          mat: this.shirtMat,
          geo: () => {
            const g = new THREE.CylinderGeometry(fem ? 0.048 : 0.056, fem ? 0.042 : 0.048, this.Y(0.26), 10, 3);
            g.translate(0, -this.Y(0.26) / 2, 0);
            return g;
          },
        });
        const fore = this.addPart('forearm' + side, {
          parent: 'upperArm' + side, joint: [0, -this.Y(0.26), 0], kind: 'arm', hp: 1.2, mass: 1.3, radius: 0.06, len: this.Y(0.24),
          mat: this.skinMat,
          geo: () => {
            const g = new THREE.CylinderGeometry(fem ? 0.038 : 0.045, fem ? 0.032 : 0.038, this.Y(0.24), 10, 3);
            g.translate(0, -this.Y(0.24) / 2, 0);
            return g;
          },
        });
        this.addPart('hand' + side, {
          parent: 'forearm' + side, joint: [0, -this.Y(0.24), 0], kind: 'hand', hp: 0.7, mass: 0.5, radius: 0.06, len: 0.13,
          mat: this.skinMat,
          geo: () => {
            const g = new THREE.SphereGeometry(0.052, 8, 6);
            g.scale(0.9, 1.25, 0.8);
            g.translate(0, -0.055, 0);
            return g;
          },
        });
      }

      // ---------- pernas ----------
      for (const side of ['L', 'R']) {
        const s = side === 'L' ? -1 : 1;
        const thigh = this.addPart('thigh' + side, {
          parent: 'abdomen', joint: [s * hx, -this.Y(0.2), 0], kind: 'leg', hp: 2.3, mass: 6, radius: 0.11, len: this.Y(0.42),
          mat: this.pantsMat,
          geo: () => {
            const g = new THREE.CylinderGeometry(fem ? 0.072 : 0.082, fem ? 0.058 : 0.066, this.Y(0.42), 10, 3);
            g.translate(0, -this.Y(0.42) / 2, 0);
            return g;
          },
        });
        const shin = this.addPart('shin' + side, {
          parent: 'thigh' + side, joint: [0, -this.Y(0.42), 0], kind: 'leg', hp: 1.4, mass: 3, radius: 0.08, len: this.Y(0.41),
          mat: this.pantsMat,
          geo: () => {
            const g = new THREE.CylinderGeometry(fem ? 0.052 : 0.06, fem ? 0.042 : 0.048, this.Y(0.41), 10, 3);
            g.translate(0, -this.Y(0.41) / 2, 0);
            return g;
          },
        });
        this.addPart('foot' + side, {
          parent: 'shin' + side, joint: [0, -this.Y(0.41), 0], kind: 'foot', hp: 0.9, mass: 1, radius: 0.08, len: 0.2,
          mat: this.shoeMat,
          geo: () => {
            const g = new THREE.BoxGeometry(0.1, 0.085, 0.25);
            g.translate(0, -0.045, 0.05);
            return g;
          },
        });
      }

      // equipamento militar (depois de todos os membros existirem)
      if (this.look === 'soldier') this.buildSoldierGear(head);

      // articulacoes visiveis + detalhes de roupa (menos "massinha")
      const jointSkin = new THREE.MeshStandardMaterial({ color: this.skinMat.color, roughness: 0.7 });
      const jointCloth = new THREE.MeshStandardMaterial({ color: this.shirtMat.color, roughness: 0.95 });
      for (const side of ['L', 'R']) {
        const elbow = new THREE.Mesh(new THREE.SphereGeometry(0.044, 8, 6), jointSkin);
        elbow.position.y = 0.004;
        this.byId['forearm' + side].mesh.add(elbow);
        const knee = new THREE.Mesh(new THREE.SphereGeometry(0.056, 8, 6), this.pantsMat);
        knee.position.y = 0.004;
        this.byId['shin' + side].mesh.add(knee);
        const shoulder = new THREE.Mesh(new THREE.SphereGeometry(0.052, 8, 6), jointCloth);
        shoulder.position.y = -0.004;
        this.byId['upperArm' + side].mesh.add(shoulder);
      }
      // cinto
      const belt = new THREE.Mesh(new THREE.BoxGeometry(0.29, 0.04, 0.2), new THREE.MeshStandardMaterial({ color: 0x241c16, roughness: 0.75 }));
      belt.position.y = -this.Y(0.2) + 0.015;
      this.byId.abdomen.mesh.add(belt);
      const buckle = new THREE.Mesh(new THREE.BoxGeometry(0.05, 0.035, 0.015), new THREE.MeshStandardMaterial({ color: 0x9a8a5a, roughness: 0.4, metalness: 0.6 }));
      buckle.position.set(0, -this.Y(0.2) + 0.015, 0.102);
      this.byId.abdomen.mesh.add(buckle);
      // gola da camisa
      const collar = new THREE.Mesh(new THREE.CylinderGeometry(0.085, 0.105, 0.05, 10, 1, true), new THREE.MeshStandardMaterial({ color: this.shirtMat.color, roughness: 0.9, side: THREE.DoubleSide }));
      collar.position.y = -0.025;
      this.byId.chest.mesh.add(collar);

      // sombra falsa suave sob o boneco
      const blobTex = makeTexture('blob-shadow', 128, 128, (g, w, h) => {
        const gr = g.createRadialGradient(w / 2, h / 2, 4, w / 2, h / 2, w / 2);
        gr.addColorStop(0, 'rgba(0,0,0,.42)');
        gr.addColorStop(1, 'rgba(0,0,0,0)');
        g.fillStyle = gr; g.fillRect(0, 0, w, h);
      });
      const blob = new THREE.Mesh(new THREE.PlaneGeometry(1.1, 0.8), new THREE.MeshBasicMaterial({ map: blobTex, transparent: true, depthWrite: false }));
      blob.rotation.x = -Math.PI / 2;
      blob.position.y = 0.02;
      blob.renderOrder = 2;
      this.root.add(blob);
    }

    buildFace(head) {
      const f = {};
      const scleraMat = new THREE.MeshStandardMaterial({ color: 0xf2efe6, roughness: 0.45 });
      const pupilMat = new THREE.MeshBasicMaterial({ color: this.type === 'zombie' ? 0x5a0808 : 0x191b1e });
      const browMat = new THREE.MeshStandardMaterial({ color: this.hairMat.color, roughness: 0.9 });
      const mouthMat = new THREE.MeshStandardMaterial({ color: 0x4a1618, roughness: 0.7 });

      // pescoco
      const neck = new THREE.Mesh(new THREE.CylinderGeometry(0.042, 0.05, 0.11, 8), this.skinMat);
      neck.position.y = 0.01;
      head.mesh.add(neck);

      const eyeY = 0.158, eyeZ = 0.113;
      for (const s of [-1, 1]) {
        const eye = new THREE.Mesh(new THREE.SphereGeometry(0.021, 10, 8), scleraMat);
        eye.position.set(s * 0.046, eyeY, eyeZ);
        eye.scale.set(1, 1.15, 0.55);
        head.mesh.add(eye);
        const pupil = new THREE.Mesh(new THREE.SphereGeometry(0.009, 8, 6), pupilMat);
        pupil.position.set(s * 0.046, eyeY, eyeZ + 0.011);
        head.mesh.add(pupil);
        const brow = new THREE.Mesh(new THREE.BoxGeometry(0.048, 0.011, 0.012), browMat);
        brow.position.set(s * 0.046, 0.195, 0.108);
        head.mesh.add(brow);
        if (s === -1) { f.eyeL = eye; f.browL = brow; } else { f.eyeR = eye; f.browR = brow; }
        // orelhas
        const ear = new THREE.Mesh(new THREE.SphereGeometry(0.02, 8, 6), this.skinMat);
        ear.position.set(s * 0.12, 0.145, -0.005);
        ear.scale.set(0.5, 1, 0.8);
        head.mesh.add(ear);
      }

      // nariz
      const nose = new THREE.Mesh(new THREE.ConeGeometry(0.014, 0.038, 4), this.skinMat);
      nose.position.set(0, 0.135, 0.118);
      nose.rotation.x = Math.PI / 2;
      nose.rotation.z = Math.PI / 4;
      head.mesh.add(nose);

      f.mouth = new THREE.Mesh(new THREE.BoxGeometry(0.046, 0.011, 0.01), mouthMat);
      f.mouth.position.set(0, 0.083, 0.118);
      head.mesh.add(f.mouth);

      this.face = f;
      this.head = head;
    }

    buildHair(head) {
      const style = this.sex === 'f'
        ? pick(['long', 'bun', 'short', 'long'])
        : pick(['short', 'short', 'bun', 'long']);
      const cap = new THREE.Mesh(
        new THREE.SphereGeometry(0.144, 14, 9, 0, TAU, 0, Math.PI * 0.6),
        this.hairMat
      );
      cap.position.y = 0.15;
      cap.scale.set(1.03, 1.06, 1.03);
      head.mesh.add(cap);
      // franja
      const fringe = new THREE.Mesh(new THREE.BoxGeometry(this.sex === 'f' ? 0.16 : 0.13, 0.035, 0.02), this.hairMat);
      fringe.position.set(0, 0.19, 0.1);
      fringe.rotation.x = 0.25;
      head.mesh.add(fringe);
      if (style === 'long') {
        const back = new THREE.Mesh(new THREE.BoxGeometry(0.2, 0.24, 0.06), this.hairMat);
        back.position.set(0, 0.05, -0.1);
        head.mesh.add(back);
      } else if (style === 'bun') {
        const bun = new THREE.Mesh(new THREE.SphereGeometry(0.05, 8, 6), this.hairMat);
        bun.position.set(0, 0.22, -0.09);
        head.mesh.add(bun);
      }
    }

    buildSoldierGear(head) {
      const zombie = this.type === 'zombie';
      const helmetMat = new THREE.MeshStandardMaterial({ color: zombie ? 0x343d2a : 0x2e332f, roughness: 0.55, metalness: 0.2 });
      const helmet = new THREE.Mesh(new THREE.SphereGeometry(0.148, 14, 9, 0, TAU, 0, Math.PI * 0.6), helmetMat);
      helmet.position.y = 0.155;
      helmet.scale.set(1.06, 1.02, 1.06);
      head.mesh.add(helmet);
      const brim = new THREE.Mesh(new THREE.CylinderGeometry(0.155, 0.16, 0.02, 14), helmetMat);
      brim.position.y = 0.152;
      head.mesh.add(brim);
      const vestMat = new THREE.MeshStandardMaterial({ color: zombie ? 0x333b2a : 0x262c26, roughness: 0.9 });
      const vest = new THREE.Mesh(new THREE.BoxGeometry(0.335, 0.36, 0.27), vestMat);
      vest.position.y = -this.Y(0.19);
      this.byId.chest.mesh.add(vest);
      for (const s of [-1, 1]) {
        const pouch = new THREE.Mesh(new THREE.BoxGeometry(0.09, 0.09, 0.06), vestMat);
        pouch.position.set(s * 0.11, -this.Y(0.2), 0.14);
        this.byId.chest.mesh.add(pouch);
        const pad = new THREE.Mesh(new THREE.SphereGeometry(0.055, 8, 6), vestMat);
        pad.position.y = 0.01;
        this.byId['shin' + (s < 0 ? 'L' : 'R')].mesh.add(pad);
      }
    }

    // ---------------- dano / corte ----------------

    hit(part, point, dir, damage, weapon) {
      if (!part || part.detached || this.dead && part.body) return;
      const cut = weapon && weapon.cut !== undefined ? weapon.cut : 0.4;
      const dmg = damage;
      part.hp -= dmg * (0.55 + cut);

      dentMesh(part.mesh, point, dir, clamp(dmg, 0.3, 2));
      if (part.mat && part.mat.color && part.kind !== 'head') part.mat.color.lerp(new THREE.Color(0x4a0a0e), clamp(0.06 + dmg * 0.05, 0, 0.35));

      const isHead = part.kind === 'head';
      if (isHead) {
        state.stats.heads++;
        updateStatsHUD();
      }

      const power = clamp(0.8 + dmg * 0.55, 0.8, 3);
      goreBurst(point, dir, power, {
        count: 18 + Math.round(dmg * 16),
        bone: isHead || chance(0.3),
        teeth: isHead && dmg > 1.4 ? Math.min(8, Math.round(dmg * 2)) : 0,
        organs: part.kind === 'torso' && dmg > 1.6 ? 1 + (chance(0.5) ? 1 : 0) : 0,
      });

      if (isHead && dmg > 2.4 && chance(0.7)) {
        bloodParticles.burst(point, dir, 2.4, { count: 46, spread: 0.9 });
        Sfx.impact('bone', 1);
      }

      let sliced = false;
      if (cut > 0.5 || (cut > 0.3 && dmg > 2)) sliced = this.slicePart(part, point, dir, { cut, dmg });

      if (!sliced && part.hp <= 0) {
        this.detachPart(part, dir, { dmg });
      }

      this.reactToHit(part, dmg, dir);
    }

    slicePart(part, point, dir, opts) {
      this.root.updateMatrixWorld(true);
      const mesh = part.mesh;
      const planeWorld = new THREE.Plane().setFromNormalAndCoplanarPoint(dir.clone().normalize(), point);
      const inv = new THREE.Matrix4().copy(mesh.matrixWorld).invert();
      const planeLocal = planeWorld.clone().applyMatrix4(inv);
      const res = sliceGeometry(mesh.geometry, planeLocal);
      if (!res || res.removedFrac < 0.06) {
        if (res) { res.kept.dispose(); res.removed.dispose(); }
        return false;
      }

      const isHead = part.kind === 'head';
      mesh.geometry.dispose();
      mesh.geometry = res.kept;

      // tampa no pedaco que ficou
      const cap = makeCapGroup(res.capPts, res.planeNormal, {
        bone: isHead || part.kind === 'torso' || chance(0.4),
        brain: isHead,
        zombie: this.type === 'zombie',
      });
      if (cap) {
        mesh.add(cap);
        this.bleeders.push({ obj: cap, rate: 2.5 + res.removedFrac * 5, t: 0, life: 22, jet: true });
        part.bleedRate += 1.5 + res.removedFrac * 3;
      }

      // pedaco que voa
      const fly = new THREE.Mesh(res.removed, part.mat.clone());
      fly.applyMatrix4(mesh.matrixWorld);
      fly.castShadow = true;
      fly.receiveShadow = true;
      const capFly = makeCapGroup(res.capPts, res.planeNormal.clone().negate(), { zombie: this.type === 'zombie' });
      if (capFly) fly.add(capFly);

      const mass = Math.max(0.15, part.mass * res.removedFrac);
      const impulse = (opts.cut || 0.6) * (1.4 + opts.dmg * 0.6);
      const body = spawnDebris(fly, {
        vel: dir.clone().multiplyScalar(impulse * 2.2 / Math.max(0.5, mass)).add(new THREE.Vector3(rand(-1, 1), rand(1, 2.6), rand(-1, 1))),
        angVel: new THREE.Vector3(rand(-7, 7), rand(-7, 7), rand(-7, 7)),
        radius: Math.max(0.04, part.radius * 0.8),
        restY: Math.max(0.03, part.radius * 0.55),
        mass,
        bleed: 1.4 + res.removedFrac * 3,
        ownGeo: true,
      });

      // filhos abaixo do corte voam junto com o pedaco
      debrisGroup.updateMatrixWorld(true);
      fly.updateMatrixWorld(true);
      for (const ch of part.children) {
        if (ch.detached) continue;
        ch.pivot.updateMatrixWorld(true);
        fly.attach(ch.pivot);
        ch.body = body;
        ch.detached = true;
        ch.pivot.traverse((o) => { if (o.userData.partId) { const pp = this.byId[o.userData.partId]; if (pp) pp.body = body; } });
      }

      state.stats.limbs++;
      updateStatsHUD();
      addBlood(0.25 + res.removedFrac * 0.9);
      this.stagger(dir, 1.2);
      Sfx.impact(isHead ? 'bone' : 'flesh', 1.2);
      Sfx.shot('slice');

      if (isHead && (this.byId.head.detached || res.removedFrac > 0.5)) this.markHeadCritical();
      return true;
    }

    detachPart(part, dir, opts = {}) {
      if (part.detached) return;
      this.root.updateMatrixWorld(true);
      const pivot = part.pivot;
      const jointWorld = new THREE.Vector3();
      pivot.getWorldPosition(jointWorld);

      const subtree = [];
      pivot.traverse((o) => {
        if (o.userData.partId) {
          const pp = this.byId[o.userData.partId];
          if (pp && !pp.detached) subtree.push(pp);
        }
      });

      const isHead = part.kind === 'head';
      const outDir = new THREE.Vector3();
      part.mesh.getWorldPosition(outDir);
      outDir.sub(jointWorld).normalize();
      if (outDir.lengthSq() < 0.01) outDir.copy(dir).normalize();

      // tampa/toco preso ao pai
      const parentPivot = part.parent ? part.parent.pivot : this.root;
      parentPivot.updateMatrixWorld(true);
      const stump = new THREE.Group();
      stump.position.copy(jointWorld);
      stump.quaternion.setFromUnitVectors(new THREE.Vector3(0, 0, 1), outDir);
      const cap = makeCapGroup(
        this.stumpCapPoints(part.radius),
        new THREE.Vector3(0, 0, 1),
        { bone: isHead || chance(0.5), brain: isHead, zombie: this.type === 'zombie' }
      );
      if (cap) stump.add(cap);
      parentPivot.attach(stump);
      this.bleeders.push({ obj: stump, rate: isHead ? 12 : 3 + part.mass, t: 0, life: 26, jet: true });

      debrisGroup.attach(pivot);
      const mass = subtree.reduce((s, p) => s + p.mass, 0);
      const body = spawnDebris(pivot, {
        vel: dir.clone().multiplyScalar((isHead ? 4.5 : 3.2) * 2.2 / Math.max(0.6, mass * 0.35)).add(new THREE.Vector3(rand(-0.8, 0.8), rand(0.6, 2), rand(-0.8, 0.8))),
        angVel: new THREE.Vector3(rand(-8, 8), rand(-8, 8), rand(-8, 8)),
        radius: Math.max(0.06, part.radius * 0.8),
        restY: Math.max(0.04, part.radius * 0.5),
        mass,
        bleed: isHead ? 5 : 2.2,
        kind: isHead ? 'head' : 'limb',
      });
      for (const p of subtree) { p.detached = true; p.body = body; }

      state.stats.limbs++;
      updateStatsHUD();
      addBlood(isHead ? 1.4 : 0.6 + mass * 0.05);
      this.stagger(dir, isHead ? 2.2 : 1.4);
      this.reactToHit(part, 2.2, dir);

      if (isHead) {
        toast('DECAPITADO', true);
        bloodParticles.burst(jointWorld, outDir, 2.6, { count: 60, spread: 0.8 });
        splatterAt(jointWorld, outDir, 2.4, 2);
        this.markHeadCritical();
        this.knockDown(dir, true);
      } else if (part.kind === 'leg') {
        this.knockDown(dir, false);
      }
    }

    stumpCapPoints(radius) {
      const pts = [];
      const n = 12;
      for (let i = 0; i < n; i++) {
        const a = i / n * TAU;
        pts.push(new THREE.Vector3(Math.cos(a) * radius * 0.7, Math.sin(a) * radius * 0.7, 0));
      }
      return pts;
    }

    markHeadCritical() {
      this.headCritical = true;
      if (this.type === 'zombie') this.dead = true;
    }

    // cambaleio / queda / ragdoll simples
    stagger(dir, force) {
      this.leanVX += dir.z * force * 1.4;
      this.leanVZ += -dir.x * force * 1.4;
    }

    knockDown(dir, hard) {
      if (this.down) return;
      this.down = true;
      this.downT = 0;
      this.ai = 'down';
      this.fallX = dir.z >= 0 ? 1 : -1;
      this.scream(chance(0.6) ? 'pain' : 'rattle', 1);
      if (hard && this.type === 'normal') this.hp = Math.min(this.hp, 0.5);
    }

    reactToHit(part, dmg, dir) {
      if (this.type === 'zombie') {
        if (part.kind === 'head' && dmg > 0.6) this.knockDown(dir, false);
        else if (part.kind === 'leg' && dmg > 0.8) this.knockDown(dir, false);
        else if (this.ai === 'idle') this.ai = 'hunt';
        if (part.kind === 'head' && (part.detached || part.hp <= 0)) this.markHeadCritical();
        return;
      }
      // normal
      if (this.dead) return;
      this.ai = 'pain';
      this.aiT = 0;
      this.scream('pain', clamp(0.4 + dmg * 0.3, 0.4, 1.4));
      if (part.kind === 'head' && dmg > 0.7) this.knockDown(dir, false);
      else if (part.kind === 'leg' && dmg > 0.9) this.knockDown(dir, false);
      else if (dmg > 2.2) this.knockDown(dir, true);
      if (this.hp <= 0) { this.dead = true; this.knockDown(dir, true); }
    }

    scream(kind = 'pain', intensity = 1) {
      const t = state.time;
      if (t - this.lastScream < 0.55) return;
      this.lastScream = t;
      const pitch = this.type === 'zombie' ? 0.85 : (this.sex === 'f' ? 1.18 : 0.95);
      Sfx.scream(this.type === 'zombie' && kind !== 'rattle' ? 'zombie' : kind, intensity, pitch);
    }

    setExpression(expr) {
      const f = this.face;
      if (!f) return;
      const open = expr === 'fear' || expr === 'pain';
      f.mouth.scale.set(open ? 0.85 : 1, open ? 2.6 : 1, 1);
      f.browL.rotation.z = expr === 'pain' ? -0.45 : expr === 'fear' ? 0.25 : 0;
      f.browR.rotation.z = expr === 'pain' ? 0.45 : expr === 'fear' ? -0.25 : 0;
      f.browL.position.y = expr === 'fear' ? 0.235 : 0.222;
      f.browR.position.y = expr === 'fear' ? 0.235 : 0.222;
    }

    // ---------------- IA ----------------

    update(dt) {
      if (this.disposed) return;
      this.aiT += dt;
      this.attackCd = Math.max(0, this.attackCd - dt);

      if (this.byId.head && (this.byId.head.detached || this.byId.head.hp <= 0) && !this.headCritical) {
        this.headCritical = true;
        if (this.type === 'zombie') this.dead = true;
      }

      const px = player.pos.x, pz = player.pos.z;
      const dx = px - this.root.position.x;
      const dz = pz - this.root.position.z;
      const dist = Math.hypot(dx, dz);
      const nx = dist > 0.001 ? dx / dist : 0;
      const nz = dist > 0.001 ? dz / dist : 0;

      this.aimTime = Math.max(0, this.aimTime - dt * 0.6);
      if (this.aimTime > 0.55 && !this.down && !this.dead && this.type === 'normal' && this.ai !== 'fear' && this.ai !== 'flee') {
        this.aimTime = 0;
        this.ai = 'fear'; this.aiT = 0;
        this.scream('fear', 0.9);
      }

      if (!this.down && !this.dead) {
        if (this.type === 'zombie') this.aiZombie(dt, dist, nx, nz);
        else this.aiNormal(dt, dist, nx, nz);
      }

      // fisica do ragdoll simples / levantar
      this.updateRagdoll(dt);

      // animacao procedural
      this.animate(dt);

      // sangramento dos tocos / cortes
      this.updateBleeders(dt);

      // mola de cambaleio
      const k = 38, dampv = 6.5;
      this.leanVX += (-this.leanX * k - this.leanVX * dampv) * dt;
      this.leanVZ += (-this.leanZ * k - this.leanVZ * dampv) * dt;
      this.leanX = clamp(this.leanX + this.leanVX * dt, -0.7, 0.7);
      this.leanZ = clamp(this.leanZ + this.leanVZ * dt, -0.7, 0.7);

      if (!this.down) {
        this.root.rotation.x = this.tiltX + this.leanX;
        this.root.rotation.z = this.leanZ;
        this.root.position.y = Math.abs(Math.sin(this.walkPhase)) * this.speed * 0.012;
      }

      this.hpRegen(dt);
    }

    hpRegen(dt) {
      if (this.dead || this.down) return;
      this.hp = Math.min(14, this.hp + dt * 0.4);
    }

    aiNormal(dt, dist, nx, nz) {
      const r = this.root;
      switch (this.ai) {
        case 'idle':
          this.speed = damp(this.speed, 0, 6, dt);
          if (dist < 5 && this.aiT > 2 && chance(dt * 0.3)) { this.ai = 'fear'; this.aiT = 0; this.scream('fear', 0.7); }
          break;
        case 'fear':
          this.speed = damp(this.speed, 0, 8, dt);
          this.faceToward(nx, nz, dt, 8);
          if (this.aiT > 1.1) { this.ai = 'flee'; this.aiT = 0; }
          break;
        case 'flee': {
          this.speed = damp(this.speed, 4.2, 6, dt);
          this.move(-nx * this.speed * dt, -nz * this.speed * dt);
          this.faceToward(-nx, -nz, dt, 9);
          if (this.aiT > 5 && dist > 12) { this.ai = 'idle'; this.aiT = 0; }
          if (chance(dt * 0.18)) this.scream('fear', 0.6);
          break;
        }
        case 'pain':
          this.speed = damp(this.speed, 0, 8, dt);
          if (this.aiT > 0.7) { this.ai = chance(0.65) ? 'flee' : 'limp'; this.aiT = 0; }
          break;
        case 'limp': {
          this.speed = damp(this.speed, 1.6, 5, dt);
          this.move(-nx * this.speed * dt, -nz * this.speed * dt);
          this.faceToward(-nx, -nz, dt, 7);
          if (this.aiT > 6) { this.ai = 'idle'; this.aiT = 0; }
          break;
        }
        case 'down':
          break;
        default:
          this.ai = 'idle';
      }
    }

    aiZombie(dt, dist, nx, nz) {
      if (this.down || this.dead) return;
      this.ai = 'hunt';
      this.speed = damp(this.speed, dist > 2 ? 1.15 : 0.5, 4, dt);
      if (dist > 1.3) this.move(nx * this.speed * dt, nz * this.speed * dt);
      this.faceToward(nx, nz, dt, 5);
      if (dist < 1.5 && this.attackCd <= 0) {
        this.attackCd = 1.7;
        this.scream('zombie', 0.7);
        hurtPlayer(7 + rand(0, 4));
        this.attackPulse = 0.35;
      }
      if (chance(dt * 0.05)) this.scream('zombie', 0.5);
    }

    move(dx, dz) {
      const half = (MAPS[state.mapId] || MAPS.room).half;
      const p = this.root.position;
      const res = resolveCircle(p.x + dx, p.z + dz, 0.34, mapColliders, half);
      p.x = res.x; p.z = res.z;
    }

    faceToward(dx, dz, dt, speed) {
      if (Math.abs(dx) + Math.abs(dz) < 0.0001) return;
      const target = Math.atan2(dx, dz);
      let d = ((target - this.root.rotation.y + Math.PI) % TAU + TAU) % TAU - Math.PI;
      this.root.rotation.y += d * (1 - Math.exp(-speed * dt));
    }

    updateRagdoll(dt) {
      if (this.down) {
        this.downT += dt;
        const target = this.fallX * 1.48;
        this.tiltX = damp(this.tiltX, target, 4.5, dt);
        this.root.rotation.x = this.tiltX;
        this.root.rotation.z = damp(this.root.rotation.z, 0, 4, dt);
        this.root.position.y = 0;
        // membros moles
        const flail = Math.max(0, 1 - this.downT * 0.7);
        for (const id of ['upperArmL', 'upperArmR', 'thighL', 'thighR', 'forearmL', 'forearmR', 'shinL', 'shinR']) {
          const p = this.byId[id];
          if (!p || p.detached) continue;
          p.pivot.rotation.z = damp(p.pivot.rotation.z, Math.sin(state.time * 7 + p.mass) * 0.8 * flail + (id.endsWith('L') ? 0.9 : -0.9) * flail, 5, dt);
          p.pivot.rotation.x = damp(p.pivot.rotation.x, Math.cos(state.time * 5 + p.mass) * 0.5 * flail, 5, dt);
        }
        // levantar (zumbi sempre; normal se nao morreu)
        const canRise = !this.headCritical && !this.dead && this.hp > 0;
        if (canRise && this.downT > (this.type === 'zombie' ? 2.6 : 4.2)) {
          if (this.type === 'zombie' || chance(0.5)) {
            this.down = false;
            this.ai = this.type === 'zombie' ? 'hunt' : 'flee';
            this.aiT = 0;
            this.scream(this.type === 'zombie' ? 'zombie' : 'fear', 0.7);
          }
        }
      } else if (this.root.rotation.x !== 0) {
        this.tiltX = damp(this.tiltX, 0, 6, dt);
        this.root.rotation.x = this.tiltX;
      }
    }

    animate(dt) {
      const t = state.time;
      const walking = this.speed > 0.2 && !this.down;
      if (walking) this.walkPhase += dt * (3 + this.speed * 2);
      const sw = walking ? Math.sin(this.walkPhase) * Math.min(0.85, 0.2 + this.speed * 0.16) : 0;

      const fear = this.ai === 'fear' || this.ai === 'flee' || (this.type === 'zombie' && this.down === false && this.ai === 'hunt');
      const pain = this.ai === 'pain';

      const armsUp = this.type === 'normal' && (this.ai === 'fear' || this.ai === 'flee');
      for (const side of ['L', 'R']) {
        const s = side === 'L' ? -1 : 1;
        const arm = this.byId['upperArm' + side];
        const fore = this.byId['forearm' + side];
        if (arm && !arm.detached) {
          const targetZ = armsUp ? s * -2.45 : (this.type === 'zombie' ? s * -0.25 : s * -0.12);
          arm.pivot.rotation.z = damp(arm.pivot.rotation.z, targetZ, 8, dt);
          arm.pivot.rotation.x = damp(arm.pivot.rotation.x, -sw * 0.9 + (pain ? -0.6 : 0) + (armsUp ? -0.4 : 0), 8, dt);
        }
        if (fore && !fore.detached) {
          fore.pivot.rotation.x = damp(fore.pivot.rotation.x, armsUp ? -0.8 : this.type === 'zombie' ? -0.55 : -0.1, 8, dt);
        }
      }
      for (const side of ['L', 'R']) {
        const s = side === 'L' ? -1 : 1;
        const thigh = this.byId['thigh' + side];
        const shin = this.byId['shin' + side];
        if (thigh && !thigh.detached) thigh.pivot.rotation.x = damp(thigh.pivot.rotation.x, sw * s, 10, dt);
        if (shin && !shin.detached) shin.pivot.rotation.x = damp(shin.pivot.rotation.x, Math.max(0, -sw * s) * 1.1, 10, dt);
      }
      if (this.head && !this.head.detached) {
        this.head.pivot.rotation.x = damp(this.head.pivot.rotation.x, Math.sin(this.walkPhase * 2) * 0.03 + (this.down ? 0.2 : 0), 6, dt);
      }

      // expressao facial
      if (this.dead) this.setExpression('pain');
      else if (pain) this.setExpression('pain');
      else if (armsUp) this.setExpression('fear');
      else if (this.type === 'zombie') this.setExpression('angry');
      else this.setExpression('neutral');
      // recalcula a cada ~0.2s para poupar
      if (!this._exprT || t - this._exprT > 0.25) {
        this._exprT = t;
      }
    }

    updateBleeders(dt) {
      for (let i = this.bleeders.length - 1; i >= 0; i--) {
        const b = this.bleeders[i];
        b.t += dt;
        b.life -= dt;
        if (b.life <= 0) { this.bleeders.splice(i, 1); continue; }
        if (b.t < 1 / Math.max(1, b.rate)) continue;
        b.t = 0;
        const p = new THREE.Vector3();
        b.obj.getWorldPosition(p);
        const n = b.obj.quaternion ? new THREE.Vector3(0, 0, 1).applyQuaternion(b.obj.getWorldQuaternion(new THREE.Quaternion())) : UP;
        if (b.jet) bloodParticles.spawn(p, n.clone().add(new THREE.Vector3(rand(-0.3, 0.3), -0.35, rand(-0.3, 0.3))), { speed: rand(0.8, 2.4), spread: 0.22, size: rand(0.02, 0.05), life: rand(0.35, 0.8) });
        if (chance(0.25) && floorBlood) floorBlood.splat(new THREE.Vector3(p.x + rand(-0.3, 0.3), 0.02, p.z + rand(-0.3, 0.3)), rand(0.1, 0.3), rand(0.3, 0.7));
        if (chance(0.15) && floorBlood) floorBlood.puddle(new THREE.Vector3(p.x, 0.02, p.z), 0.18);
        if (chance(0.1)) this.scream('rattle', 0.4);
      }
    }

    dispose() {
      this.disposed = true;
      targetsGroup.remove(this.root);
      this.root.traverse((o) => {
        if (o.isMesh) { if (o.geometry) o.geometry.dispose(); if (o.material && o.material.dispose) o.material.dispose(); }
      });
      const idx = mannequins.indexOf(this);
      if (idx >= 0) mannequins.splice(idx, 1);
    }
  }

  function spawnMannequin(opts = {}) {
    if (mannequins.length >= MAX_MANNEQUINS) return null;
    const def = MAPS[state.mapId] || MAPS.room;
    const res = resolveCircle(opts.x || 0, opts.z || 0, 0.6, mapColliders, def.half);
    const m = new Mannequin(Object.assign({}, opts, { x: res.x, z: res.z }));
    updateStatsHUD();
    return m;
  }

  function clearMannequins() {
    while (mannequins.length) mannequins[mannequins.length - 1].dispose();
  }

  function updateMannequins(dt) {
    for (let i = mannequins.length - 1; i >= 0; i--) mannequins[i].update(dt);
  }

  // Dano no jogador (usado por zumbis e testes)
  function hurtPlayer(amount) {
    player.hp = Math.max(0, player.hp - amount);
    player.blood = Math.max(0.3, player.blood - amount * 0.012);
    player.damage.torso = Math.min(1, player.damage.torso + amount * 0.05);
    const reg = pick(['armL', 'armR', 'head', 'legL', 'legR']);
    player.damage[reg] = Math.min(1, player.damage[reg] + amount * 0.035);
    state.hurt = 1;
    shake(0.5);
    Sfx.impact('flesh', 1);
    Sfx.scream('pain', 0.5, 0.85);
    if (player.hp <= 0) {
      player.hp = 100;
      toast('VOCÊ CAIU - RECUPERANDO', true);
      if (state.camMode === 'tp') {
        // ragdoll do jogador na terceira pessoa
        if (player.body) player.body.downT = 0;
      }
    }
  }

  // Silhueta do corpo no HUD: regioes feridas acendem em vermelho
  let bodyHudT = 0;
  function updateBodyHUD(dt) {
    bodyHudT += dt;
    if (bodyHudT < 0.1) return;
    bodyHudT = 0;
    const d = player.damage;
    for (const k of ['head', 'torso', 'armL', 'armR', 'legL', 'legR']) {
      const el = $('#reg-' + k);
      if (el) el.style.fill = `rgba(214, 20, 36, ${(0.1 + d[k] * 0.88).toFixed(2)})`;
      d[k] = Math.max(0, d[k] - 0.008);
    }
    const b = $('#blood-volume');
    if (b) b.textContent = `${player.blood.toFixed(1).replace('.', ',')} L / 5,0 L`;
    const fill = $('#blood-bar-fill');
    if (fill) fill.style.width = (player.blood / 5 * 100) + '%';
    const vig = $('#vignette');
    if (vig) vig.classList.toggle('low-blood', player.blood < 2.5);
  }

  // ------------------------------------------------------------
  // Arsenal - dados das armas (fogo + melee)
  // ------------------------------------------------------------
  const WEAPONS = [
    // ---------------- FOGO ----------------
    { id: 'pistol', name: 'Pistola', cat: 'Fogo', kind: 'gun', vm: 'pistol', mag: 12, rate: 0.17, dmg: 1.0, pellets: 1, spread: 0.008, range: 90, reload: 0.9, auto: false, cut: 0.12, sound: 'pistol', goreFx: 1 },
    { id: 'revolver', name: 'Revólver', cat: 'Fogo', kind: 'gun', vm: 'revolver', mag: 6, rate: 0.5, dmg: 2.1, pellets: 1, spread: 0.004, range: 90, reload: 1.5, auto: false, cut: 0.25, sound: 'revolver', goreFx: 1.4 },
    { id: 'shotgun', name: 'Escopeta', cat: 'Fogo', kind: 'gun', vm: 'shotgun', mag: 6, rate: 0.85, dmg: 0.62, pellets: 9, spread: 0.065, range: 45, reload: 2.0, auto: false, cut: 0.55, sound: 'shotgun', goreFx: 1.6, falloff: true },
    { id: 'sawnoff', name: 'Escopeta Serrada', cat: 'Fogo', kind: 'gun', vm: 'sawnoff', mag: 2, rate: 0.6, dmg: 1.5, pellets: 12, spread: 0.115, range: 22, reload: 1.7, auto: false, cut: 0.9, sound: 'sawnoff', goreFx: 2.4, falloff: true },
    { id: 'smg', name: 'Uzi / SMG', cat: 'Fogo', kind: 'gun', vm: 'smg', mag: 30, rate: 0.075, dmg: 0.55, pellets: 1, spread: 0.032, range: 65, reload: 1.6, auto: true, cut: 0.18, sound: 'smg', goreFx: 1.1 },
    { id: 'rifle', name: 'Rifle de Assalto', cat: 'Fogo', kind: 'gun', vm: 'rifle', mag: 30, rate: 0.1, dmg: 0.95, pellets: 1, spread: 0.02, range: 100, reload: 1.9, auto: true, cut: 0.3, sound: 'rifle', goreFx: 1.3 },
    { id: 'sniper', name: 'Sniper', cat: 'Fogo', kind: 'gun', vm: 'sniper', mag: 5, rate: 1.15, dmg: 4.5, pellets: 1, spread: 0.0015, range: 160, reload: 2.2, auto: false, cut: 0.9, sound: 'sniper', goreFx: 2.6 },
    { id: 'crossbow', name: 'Besta', cat: 'Fogo', kind: 'gun', vm: 'crossbow', mag: 1, rate: 0.9, dmg: 2.6, pellets: 1, spread: 0.002, range: 110, reload: 1.4, auto: false, cut: 0.4, sound: 'crossbow', goreFx: 1.5 },
    { id: 'flamer', name: 'Lança-chamas', cat: 'Fogo', kind: 'flame', vm: 'flamer', mag: 100, rate: 0.08, dmg: 0.22, pellets: 1, spread: 0.05, range: 8, reload: 2.4, auto: true, cut: 0.1, sound: 'flamer', goreFx: 0.7 },
    { id: 'launcher', name: 'Lança-granadas', cat: 'Fogo', kind: 'launcher', vm: 'launcher', mag: 3, rate: 1.2, dmg: 4, pellets: 1, spread: 0, range: 80, reload: 2.5, auto: false, cut: 0.8, sound: 'launcher', goreFx: 2 },
    // ---------------- MELEE ----------------
    { id: 'knife', name: 'Faca', cat: 'Melee', kind: 'melee', vm: 'knife', rate: 0.36, range: 2.0, dmg: 1.3, cut: 0.75, sound: 'swing', goreFx: 1.1 },
    { id: 'dagger', name: 'Adaga', cat: 'Melee', kind: 'melee', vm: 'dagger', rate: 0.3, range: 1.9, dmg: 1.1, cut: 0.8, sound: 'swing', goreFx: 1.1 },
    { id: 'machete', name: 'Machete', cat: 'Melee', kind: 'melee', vm: 'machete', rate: 0.5, range: 2.3, dmg: 2.6, cut: 1.05, sound: 'swing', goreFx: 1.5 },
    { id: 'katana', name: 'Katana', cat: 'Melee', kind: 'melee', vm: 'katana', rate: 0.42, range: 2.6, dmg: 3.2, cut: 1.25, sound: 'swing', goreFx: 1.6 },
    { id: 'longsword', name: 'Espada Longa', cat: 'Melee', kind: 'melee', vm: 'longsword', rate: 0.55, range: 2.8, dmg: 3.4, cut: 1.1, sound: 'swing', goreFx: 1.6 },
    { id: 'cleaver', name: 'Cutelo', cat: 'Melee', kind: 'melee', vm: 'cleaver', rate: 0.62, range: 2.1, dmg: 3.0, cut: 0.95, sound: 'swing', goreFx: 1.5 },
    { id: 'bat', name: 'Taco de Beisebol', cat: 'Melee', kind: 'melee', vm: 'bat', rate: 0.5, range: 2.5, dmg: 2.2, cut: 0.25, sound: 'swing', goreFx: 1.3 },
    { id: 'stick', name: 'Bastão', cat: 'Melee', kind: 'melee', vm: 'stick', rate: 0.45, range: 2.2, dmg: 1.7, cut: 0.15, sound: 'swing', goreFx: 1.1 },
    { id: 'pipe', name: 'Cano de Ferro', cat: 'Melee', kind: 'melee', vm: 'pipe', rate: 0.55, range: 2.4, dmg: 2.4, cut: 0.2, sound: 'swing', goreFx: 1.3 },
    { id: 'crowbar', name: 'Pé de Cabra', cat: 'Melee', kind: 'melee', vm: 'crowbar', rate: 0.52, range: 2.3, dmg: 2.5, cut: 0.3, sound: 'swing', goreFx: 1.3 },
    { id: 'hammer', name: 'Martelo', cat: 'Melee', kind: 'melee', vm: 'hammer', rate: 0.6, range: 2.1, dmg: 3.2, cut: 0.15, sound: 'swing-heavy', goreFx: 1.5 },
    { id: 'sledge', name: 'Marreta', cat: 'Melee', kind: 'melee', vm: 'sledge', rate: 0.85, range: 2.4, dmg: 5.0, cut: 0.1, sound: 'swing-heavy', goreFx: 2.2 },
    { id: 'axe', name: 'Machado', cat: 'Melee', kind: 'melee', vm: 'axe', rate: 0.68, range: 2.3, dmg: 4.0, cut: 0.9, sound: 'swing', goreFx: 1.9 },
    { id: 'sickle', name: 'Foice', cat: 'Melee', kind: 'melee', vm: 'sickle', rate: 0.55, range: 2.2, dmg: 2.8, cut: 1.0, sound: 'swing', goreFx: 1.6 },
    { id: 'spear', name: 'Lança', cat: 'Melee', kind: 'melee', vm: 'spear', rate: 0.6, range: 3.2, dmg: 3.0, cut: 0.4, pierce: true, sound: 'swing', goreFx: 1.5 },
    { id: 'chainsaw', name: 'Motosserra', cat: 'Melee', kind: 'melee', vm: 'chainsaw', rate: 0.22, range: 2.2, dmg: 1.5, cut: 1.3, sound: 'chainsaw', goreFx: 1.4 },
    { id: 'saw', name: 'Serra', cat: 'Melee', kind: 'melee', vm: 'saw', rate: 0.45, range: 2.1, dmg: 2.2, cut: 0.85, sound: 'swing', goreFx: 1.4 },
    { id: 'pickaxe', name: 'Picareta', cat: 'Melee', kind: 'melee', vm: 'pickaxe', rate: 0.7, range: 2.3, dmg: 3.6, cut: 0.35, pierce: true, sound: 'swing-heavy', goreFx: 1.7 },
  ];
  const GUNS = WEAPONS.filter((w) => w.cat === 'Fogo');
  const MELEES = WEAPONS.filter((w) => w.cat === 'Melee');

  const ammo = {};
  for (const w of WEAPONS) if (w.kind !== 'melee') ammo[w.id] = w.mag;

  // ------------------------------------------------------------
  // Viewmodels low-poly (primeira pessoa)
  // ------------------------------------------------------------
  const weaponRoot = new THREE.Group();
  weaponRoot.position.set(0.4, -0.36, -0.72);
  weaponRoot.scale.setScalar(0.5);
  camera.add(weaponRoot);
  const vmCache = {};
  let currentVM = null;

  function vmMat(color, opts = {}) {
    const m = new THREE.MeshStandardMaterial(Object.assign({ color, roughness: 0.45, metalness: 0.55, emissive: 0x000000 }, opts));
    return m;
  }

  function vmBox(g, w, h, d, x, y, z, mat, opts = {}) {
    const m = new THREE.Mesh(new THREE.BoxGeometry(w, h, d), mat);
    m.position.set(x, y, z);
    if (opts.rx) m.rotation.x = opts.rx;
    if (opts.ry) m.rotation.y = opts.ry;
    if (opts.rz) m.rotation.z = opts.rz;
    g.add(m);
    return m;
  }
  function vmCyl(g, r1, r2, h, x, y, z, mat, opts = {}) {
    const m = new THREE.Mesh(new THREE.CylinderGeometry(r1, r2, h, 10), mat);
    m.position.set(x, y, z);
    if (opts.rx) m.rotation.x = opts.rx;
    if (opts.rz) m.rotation.z = opts.rz;
    g.add(m);
    return m;
  }

  function buildGunVM(w) {
    const g = new THREE.Group();
    const steel = vmMat(0x3c4147, { metalness: 0.75, roughness: 0.32 });
    const dark = vmMat(0x1c1f22, { metalness: 0.2, roughness: 0.65 });
    const wood = vmMat(0x6b4a2e, { metalness: 0.05, roughness: 0.8 });
    const accent = vmMat(0x8a2026, { metalness: 0.4, roughness: 0.4 });
    let muzzle = new THREE.Vector3(0, 0.02, -0.5);

    switch (w.vm) {
      case 'pistol':
        vmBox(g, 0.075, 0.075, 0.3, 0, 0.02, -0.1, steel);
        vmBox(g, 0.07, 0.16, 0.09, 0, -0.1, 0.02, dark, { rx: -0.22 });
        vmBox(g, 0.05, 0.03, 0.12, 0, -0.02, -0.28, accent);
        muzzle.set(0, 0.02, -0.33);
        break;
      case 'revolver':
        vmBox(g, 0.07, 0.08, 0.32, 0, 0.02, -0.1, steel);
        vmCyl(g, 0.055, 0.055, 0.11, 0, 0.01, -0.08, steel, { rx: Math.PI / 2 });
        vmBox(g, 0.065, 0.17, 0.09, 0, -0.1, 0.03, wood, { rx: -0.25 });
        muzzle.set(0, 0.02, -0.34);
        break;
      case 'shotgun':
        vmBox(g, 0.075, 0.075, 0.62, 0, 0.02, -0.28, steel);
        vmCyl(g, 0.035, 0.035, 0.6, 0, -0.035, -0.28, dark, { rx: Math.PI / 2 });
        vmBox(g, 0.08, 0.12, 0.26, 0, -0.09, 0.08, wood, { rx: -0.2 });
        vmBox(g, 0.07, 0.1, 0.2, 0, -0.02, -0.52, wood);
        muzzle.set(0, 0.02, -0.62);
        break;
      case 'sawnoff':
        vmBox(g, 0.095, 0.085, 0.36, 0, 0.02, -0.18, steel);
        vmCyl(g, 0.033, 0.033, 0.36, -0.025, -0.015, -0.18, dark, { rx: Math.PI / 2 });
        vmCyl(g, 0.033, 0.033, 0.36, 0.025, -0.015, -0.18, dark, { rx: Math.PI / 2 });
        vmBox(g, 0.09, 0.14, 0.22, 0, -0.1, 0.06, wood, { rx: -0.3 });
        muzzle.set(0, 0.02, -0.38);
        break;
      case 'smg':
        vmBox(g, 0.085, 0.12, 0.34, 0, 0, -0.14, steel);
        vmBox(g, 0.055, 0.05, 0.18, 0, 0.07, -0.3, dark);
        vmBox(g, 0.06, 0.19, 0.08, 0, -0.15, -0.08, dark, { rx: -0.12 });
        vmBox(g, 0.06, 0.15, 0.07, 0, -0.12, 0.08, dark, { rx: 0.25 });
        vmBox(g, 0.02, 0.02, 0.4, 0.05, 0.03, -0.16, accent);
        muzzle.set(0, 0.07, -0.4);
        break;
      case 'rifle':
        vmBox(g, 0.08, 0.1, 0.5, 0, 0.01, -0.22, steel);
        vmBox(g, 0.06, 0.06, 0.24, 0, 0.02, -0.55, dark);
        vmBox(g, 0.055, 0.18, 0.08, 0, -0.13, -0.06, dark, { rx: -0.15 });
        vmBox(g, 0.07, 0.11, 0.2, 0, -0.06, 0.12, dark);
        vmBox(g, 0.04, 0.04, 0.16, 0, 0.08, -0.28, dark);
        muzzle.set(0, 0.02, -0.68);
        break;
      case 'sniper':
        vmBox(g, 0.075, 0.09, 0.62, 0, 0, -0.28, steel);
        vmCyl(g, 0.022, 0.022, 0.42, 0, 0.03, -0.62, dark, { rx: Math.PI / 2 });
        vmCyl(g, 0.04, 0.04, 0.24, 0, 0.1, -0.24, dark, { rx: Math.PI / 2 });
        vmBox(g, 0.08, 0.13, 0.24, 0, -0.08, 0.1, dark);
        vmBox(g, 0.05, 0.16, 0.07, 0, -0.13, -0.02, dark, { rx: -0.18 });
        muzzle.set(0, 0.03, -0.84);
        break;
      case 'crossbow':
        vmBox(g, 0.07, 0.07, 0.34, 0, 0, -0.2, wood);
        vmBox(g, 0.5, 0.035, 0.05, 0, 0.03, -0.34, dark);
        vmBox(g, 0.02, 0.02, 0.3, 0, 0.05, -0.34, steel);
        vmBox(g, 0.07, 0.13, 0.1, 0, -0.09, 0.0, wood, { rx: -0.2 });
        muzzle.set(0, 0.03, -0.5);
        break;
      case 'flamer':
        vmBox(g, 0.09, 0.09, 0.5, 0, 0, -0.24, steel);
        vmCyl(g, 0.05, 0.03, 0.3, 0, 0.02, -0.58, dark, { rx: Math.PI / 2 });
        vmCyl(g, 0.09, 0.09, 0.2, 0, -0.11, 0.08, accent, { rx: Math.PI / 2 });
        vmBox(g, 0.05, 0.13, 0.07, 0, -0.11, -0.08, dark, { rx: -0.15 });
        muzzle.set(0, 0.02, -0.74);
        break;
      case 'launcher':
        vmCyl(g, 0.07, 0.07, 0.46, 0, 0.02, -0.24, steel, { rx: Math.PI / 2 });
        vmBox(g, 0.06, 0.15, 0.08, 0, -0.12, -0.04, dark, { rx: -0.2 });
        vmBox(g, 0.09, 0.09, 0.16, 0, 0.02, 0.04, dark);
        vmBox(g, 0.02, 0.02, 0.4, 0.06, 0.08, -0.24, accent);
        muzzle.set(0, 0.02, -0.48);
        break;
    }
    // maos estilizadas
    const hand = vmMat(0x8a6a52, { roughness: 0.8, metalness: 0 });
    vmBox(g, 0.09, 0.12, 0.12, 0, -0.1, 0.02, hand, { rx: -0.2 });
    vmBox(g, 0.08, 0.1, 0.1, 0, -0.06, -0.26, hand, { rx: -0.4 });
    g.userData.muzzle = muzzle;
    return g;
  }

  // Texturas procedurais dos viewmodels de melee
  function vmWoodTex() {
    return makeTexture('vm-wood', 128, 128, (g, w, h) => {
      g.fillStyle = '#5a3d25'; g.fillRect(0, 0, w, h);
      for (let i = 0; i < 44; i++) {
        g.strokeStyle = `rgba(${randInt(40, 70)}, ${randInt(24, 40)}, ${randInt(10, 22)}, ${rand(0.2, 0.6)})`;
        g.lineWidth = rand(0.5, 1.8);
        g.beginPath();
        const y = rand(0, h);
        g.moveTo(0, y);
        g.bezierCurveTo(w * 0.3, y + rand(-4, 4), w * 0.7, y + rand(-4, 4), w, y + rand(-3, 3));
        g.stroke();
      }
      speckle(g, w, h, 220, ['#2a1a10', '#7a5a3a'], 0.4, 1.4, 0.3);
    });
  }

  function vmMetalTex() {
    return makeTexture('vm-metal', 128, 128, (g, w, h) => {
      g.fillStyle = '#33373c'; g.fillRect(0, 0, w, h);
      for (let i = 0; i < 300; i++) {
        g.globalAlpha = rand(0.04, 0.18);
        g.strokeStyle = chance(0.5) ? '#0c0e10' : '#aeb4ba';
        g.beginPath();
        const y = rand(0, h);
        g.moveTo(rand(0, w), y); g.lineTo(rand(0, w), y + rand(-1, 1)); g.stroke();
      }
      g.globalAlpha = 1;
      speckle(g, w, h, 90, ['#6b3a22', '#1a1c1f', '#8a4a2a'], 0.5, 2.2, 0.4);
      scratches(g, w, h, 24, '#c9d0d6', 0.18);
    });
  }

  function buildMeleeVM(w) {
    const g = new THREE.Group();
    const inner = new THREE.Group();
    g.add(inner);

    const metalTex = vmMetalTex();
    const woodTex = vmWoodTex();
    const darkSteel = new THREE.MeshStandardMaterial({ color: 0x2b2f34, map: metalTex, metalness: 0.88, roughness: 0.34 });
    const blackMetal = new THREE.MeshStandardMaterial({ color: 0x17191c, map: metalTex, metalness: 0.85, roughness: 0.28 });
    const wornBlade = new THREE.MeshStandardMaterial({ color: 0x4a5058, map: metalTex, metalness: 0.95, roughness: 0.2 });
    const wood = new THREE.MeshStandardMaterial({ color: 0x8a6038, map: woodTex, metalness: 0.02, roughness: 0.82 });
    const darkWood = new THREE.MeshStandardMaterial({ color: 0x4a3220, map: woodTex, metalness: 0.02, roughness: 0.9 });
    const blueWood = new THREE.MeshStandardMaterial({ color: 0x3a6a8a, map: woodTex, metalness: 0.05, roughness: 0.75 });
    const rust = new THREE.MeshStandardMaterial({ color: 0x6b3520, metalness: 0.5, roughness: 0.85 });
    const redAccent = new THREE.MeshStandardMaterial({ color: 0x8a1418, metalness: 0.4, roughness: 0.45 });
    const tape = new THREE.MeshStandardMaterial({ color: 0x1e2022, roughness: 0.95 });
    const hand = new THREE.MeshStandardMaterial({ color: 0x9a7860, roughness: 0.75, metalness: 0 });
    const t = w.vm;

    const bx = (ww, hh, dd, x, y, z, m, o = {}) => vmBox(inner, ww, hh, dd, x, y, z, m, o);
    const cy = (r1, r2, hh, x, y, z, m, o = {}) => vmCyl(inner, r1, r2, hh, x, y, z, m, o);

    if (t === 'knife' || t === 'dagger') {
      const len = t === 'dagger' ? 0.24 : 0.3;
      bx(0.035, len, 0.012, 0, 0.16 + len / 2, 0, wornBlade);
      bx(0.028, 0.07, 0.014, 0, 0.16 + len - 0.02, 0.002, blackMetal);
      bx(0.075, 0.018, 0.03, 0, 0.15, 0, blackMetal);
      cy(0.016, 0.018, 0.16, 0, 0.06, 0, darkWood);
      for (let i = 0; i < 4; i++) bx(0.036, 0.008, 0.02, 0, 0.03 + i * 0.03, 0, tape, { rz: 0.15 });
    } else if (t === 'machete' || t === 'cleaver' || t === 'sickle') {
      const broad = t === 'cleaver';
      const len = broad ? 0.32 : 0.48;
      bx(broad ? 0.15 : 0.06, len, 0.012, 0, 0.18 + len / 2, 0, wornBlade);
      if (broad) bx(0.1, 0.02, 0.014, 0.02, 0.18 + len, 0, darkSteel);
      bx(0.09, 0.02, 0.03, 0, 0.17, 0, blackMetal);
      cy(0.018, 0.02, 0.14, 0, 0.08, 0, darkWood);
      if (t === 'sickle') bx(0.05, 0.26, 0.012, 0.12, len + 0.1, 0, wornBlade, { rz: 1.0 });
    } else if (t === 'katana' || t === 'longsword') {
      const big = t === 'longsword';
      const len = big ? 0.82 : 0.66;
      bx(big ? 0.07 : 0.045, len, 0.014, 0, 0.22 + len / 2, 0, big ? blackMetal : wornBlade);
      bx(big ? 0.052 : 0.035, len * 0.92, 0.016, 0, 0.22 + len / 2, 0.002, darkSteel);
      bx(big ? 0.18 : 0.11, 0.022, 0.04, 0, 0.21, 0, blackMetal);
      cy(0.019, 0.022, big ? 0.22 : 0.18, 0, 0.1, 0, darkWood);
      for (let i = 0; i < 6; i++) bx(0.044, 0.014, 0.026, 0, 0.04 + i * 0.025, 0, i % 2 ? redAccent : tape, { rz: 0.5 });
    } else if (t === 'bat' || t === 'stick') {
      const len = t === 'bat' ? 0.8 : 0.68;
      cy(t === 'bat' ? 0.06 : 0.036, 0.024, len, 0, 0.16 + len / 2, 0, wood);
      cy(0.026, 0.026, 0.16, 0, 0.12, 0, darkWood);
      for (let i = 0; i < 5; i++) bx(0.05, 0.012, 0.05, 0, 0.08 + i * 0.03, 0, tape, { rz: 0.1 });
      if (t === 'bat') bx(0.13, 0.02, 0.13, 0.02, 0.98, 0, rust);
    } else if (t === 'pipe' || t === 'crowbar') {
      cy(0.024, 0.028, 0.7, 0, 0.32, 0, t === 'pipe' ? darkSteel : rust);
      if (t === 'crowbar') {
        bx(0.05, 0.14, 0.03, 0.02, 0.7, 0, blackMetal, { rz: 0.65 });
        bx(0.04, 0.05, 0.03, 0.07, 0.76, 0, blackMetal, { rz: 0.2 });
      }
      if (t === 'pipe') cy(0.032, 0.032, 0.1, 0, -0.02, 0, tape);
    } else if (t === 'hammer' || t === 'sledge') {
      const big = t === 'sledge';
      cy(0.026, 0.032, big ? 0.92 : 0.6, 0, 0.4, 0, wood);
      if (big) {
        cy(0.075, 0.075, 0.3, 0, 0.92, 0, blackMetal, { rz: Math.PI / 2 });
        cy(0.077, 0.077, 0.05, 0.14, 0.92, 0, wornBlade, { rz: Math.PI / 2 });
      } else {
        bx(0.22, 0.11, 0.11, 0, 0.72, 0, blackMetal);
        bx(0.23, 0.03, 0.12, 0, 0.72, 0, darkSteel);
      }
    } else if (t === 'axe' || t === 'pickaxe') {
      cy(0.024, 0.03, 0.78, 0, 0.36, 0, t === 'pickaxe' ? blueWood : wood);
      if (t === 'axe') {
        bx(0.22, 0.18, 0.04, 0.13, 0.7, 0, blackMetal);
        bx(0.05, 0.2, 0.03, 0.24, 0.7, 0, wornBlade);
        bx(0.06, 0.04, 0.05, 0, 0.7, 0, darkSteel);
      } else {
        bx(0.04, 0.06, 0.34, 0, 0.74, -0.12, blackMetal, { rx: 0.5 });
        bx(0.035, 0.02, 0.16, 0, 0.7, -0.27, wornBlade, { rx: 0.5 });
        bx(0.04, 0.06, 0.34, 0, 0.74, 0.12, blackMetal, { rx: -0.5 });
        bx(0.05, 0.06, 0.05, 0, 0.72, 0, darkSteel);
      }
    } else if (t === 'spear') {
      cy(0.018, 0.022, 1.3, 0, 0.6, 0, wood);
      bx(0.07, 0.24, 0.018, 0, 1.36, 0, wornBlade);
      bx(0.03, 0.1, 0.02, 0, 1.24, 0, blackMetal);
      bx(0.06, 0.02, 0.03, 0, 1.2, 0, rust);
    } else if (t === 'chainsaw') {
      bx(0.17, 0.17, 0.34, 0, 0.12, 0.06, darkSteel);
      bx(0.1, 0.1, 0.14, 0, 0.2, -0.08, blackMetal);
      bx(0.15, 0.05, 0.1, 0, 0.05, 0.2, redAccent);
      cy(0.025, 0.025, 0.16, 0, -0.08, 0.16, darkWood);
      const barLen = 0.55;
      bx(0.05, barLen, 0.028, 0, barLen / 2 + 0.2, 0, wornBlade);
      bx(0.058, barLen * 0.92, 0.034, 0, barLen / 2 + 0.2, 0.002, darkSteel);
      const teeth = [];
      for (let i = 0; i < 12; i++) {
        const tooth = new THREE.Mesh(new THREE.BoxGeometry(0.016, 0.016, 0.03), blackMetal);
        tooth.position.set(0, 0.24 + i * 0.045, 0.02);
        inner.add(tooth);
        teeth.push(tooth);
      }
      g.userData.chainTeeth = teeth;
      g.userData.chainTop = 0.24;
      g.userData.chainSpan = 0.5;
    } else if (t === 'saw') {
      // arma exotica: garfo/afiador com cabo
      cy(0.02, 0.024, 0.2, 0, 0.08, 0, darkWood);
      bx(0.05, 0.05, 0.12, 0, 0.22, 0, blackMetal);
      for (let i = -1; i <= 1; i++) bx(0.014, 0.34, 0.014, i * 0.03, 0.4, 0, wornBlade);
      bx(0.1, 0.02, 0.02, 0, 0.57, 0, darkSteel);
    }

    // mao no cabo
    bx(0.08, 0.12, 0.09, 0, -0.02, 0.02, hand, { rx: -0.15 });
    bx(0.06, 0.06, 0.06, 0.03, -0.05, 0.04, hand);

    // pose diagonal (canto inferior direito), grande como nas referencias
    inner.rotation.set(0.12, -0.32, -0.62);
    inner.position.set(0.02, -0.06, 0);
    g.scale.setScalar(1.12);
    g.userData.tip = new THREE.Vector3(0, 0.6, 0);
    return g;
  }

  function buildViewModel(w) {
    const g = w.kind === 'gun' || w.kind === 'launcher' || w.kind === 'flame' ? buildGunVM(w) : buildMeleeVM(w);
    g.traverse((o) => { if (o.isMesh) { o.castShadow = false; o.frustumCulled = false; } });
    return g;
  }

  // Muzzle flash (plane aditivo)
  const muzzleTex = makeTexture('muzzle', 128, 128, (g, w, h) => {
    const gr = g.createRadialGradient(w / 2, h / 2, 2, w / 2, h / 2, w / 2);
    gr.addColorStop(0, 'rgba(255,255,235,1)');
    gr.addColorStop(0.25, 'rgba(255,220,150,.9)');
    gr.addColorStop(0.55, 'rgba(255,140,50,.35)');
    gr.addColorStop(1, 'rgba(255,100,20,0)');
    g.fillStyle = gr; g.fillRect(0, 0, w, h);
    g.fillStyle = 'rgba(255,255,230,.9)';
    for (let i = 0; i < 5; i++) {
      g.save(); g.translate(w / 2, h / 2); g.rotate(i / 5 * TAU);
      g.beginPath(); g.moveTo(0, 0); g.lineTo(w * 0.48, 3); g.lineTo(w * 0.48, -3); g.closePath(); g.fill();
      g.restore();
    }
  });
  const muzzleSprite = new THREE.Mesh(new THREE.PlaneGeometry(0.34, 0.34), new THREE.MeshBasicMaterial({ map: muzzleTex, transparent: true, blending: THREE.AdditiveBlending, depthWrite: false, side: THREE.DoubleSide }));
  muzzleSprite.visible = false;
  muzzleSprite.renderOrder = 9;
  weaponRoot.add(muzzleSprite);
  let muzzleT = 0;

  // arco visivel do golpe melee
  const swingArc = new THREE.Mesh(
    new THREE.RingGeometry(0.4, 0.9, 24, 1, -0.6, 1.7),
    new THREE.MeshBasicMaterial({ color: 0xffdada, transparent: true, opacity: 0, side: THREE.DoubleSide, depthWrite: false, blending: THREE.AdditiveBlending })
  );
  swingArc.position.set(0.18, -0.28, -0.85);
  swingArc.rotation.set(0.25, 0.1, -0.5);
  camera.add(swingArc);

  // ------------------------------------------------------------
  // Estado das armas
  // ------------------------------------------------------------
  let fireCd = 0;
  let triggerHeld = false;
  let recoil = 0;
  let swingT = -1;
  let swingHitDone = false;
  let reloadT = 0;
  let reloadTotal = 0;
  const projectiles = [];

  function currentWeapon() { return WEAPONS[state.weapon]; }

  function selectWeapon(idx) {
    const n = WEAPONS.length;
    state.weapon = ((idx % n) + n) % n;
    const w = currentWeapon();
    if (!vmCache[w.id]) vmCache[w.id] = buildViewModel(w);
    if (currentVM) weaponRoot.remove(currentVM);
    currentVM = vmCache[w.id];
    weaponRoot.add(currentVM);
    reloadT = 0;
    swingT = -1;
    if (muzzleSprite.parent) muzzleSprite.parent.remove(muzzleSprite);
    weaponRoot.add(muzzleSprite);
    const mz = currentVM.userData.muzzle;
    if (mz) muzzleSprite.position.copy(mz);
    else muzzleSprite.position.set(0, 0.2, -0.6);
    updateWeaponHUD();
    Sfx.shot('click');
  }

  function updateWeaponHUD() {
    const w = currentWeapon();
    const nameEl = $('#weapon-name');
    const ammoEl = $('#weapon-ammo');
    if (!nameEl || !ammoEl) return;
    nameEl.textContent = w.name;
    if (w.kind === 'melee') ammoEl.innerHTML = '∞ <small>melee</small>';
    else ammoEl.innerHTML = `${w.kind === 'flame' ? Math.ceil(ammo[w.id]) : ammo[w.id]} <small>/ ∞</small>`;
  }

  function startReload() {
    const w = currentWeapon();
    if (w.kind === 'melee' || reloadT > 0) return;
    if (ammo[w.id] >= w.mag) return;
    reloadT = reloadTotal = w.reload;
    Sfx.shot('reload');
    $('#reload-label').classList.remove('hidden');
  }

  function finishReload() {
    const w = currentWeapon();
    ammo[w.id] = w.mag;
    updateWeaponHUD();
    $('#reload-label').classList.add('hidden');
  }

  // ------------------------------------------------------------
  // Tiro / melee
  // ------------------------------------------------------------
  function getAimRay(dir, spread = 0) {
    camera.getWorldDirection(dir);
    if (spread > 0) {
      dir.x += rand(-spread, spread);
      dir.y += rand(-spread, spread);
      dir.z += rand(-spread, spread);
      dir.normalize();
    }
    return dir;
  }

  function shootTargets() {
    return [targetsGroup, debrisGroup, mapGroup].filter(Boolean);
  }

  function classifyHit(obj) {
    let o = obj;
    while (o) {
      if (o.userData.part) return { part: o.userData.part };
      if (o.userData.body) return { body: o.userData.body };
      o = o.parent;
    }
    return null;
  }

  function applyDebrisImpulse(body, point, dir, dmg) {
    body.vel.addScaledVector(dir, (2 + dmg * 2.4) / Math.max(0.35, body.mass * 0.5));
    body.vel.y += 1.2;
    body.angVel.x += rand(-5, 5); body.angVel.z += rand(-5, 5);
    body.bleed = Math.max(body.bleed, 0.8);
    bloodParticles.burst(point, dir.clone().negate(), 1, { count: 16, spread: 0.6 });
    if (floorBlood) floorBlood.splat(point, rand(0.1, 0.28), rand(0.4, 0.8));
    addBlood(0.15);
    Sfx.impact('flesh', 0.9);
  }

  function handleRayHit(hit, dir, w, distFactor = 1) {
    const info = classifyHit(hit.object);
    if (info && info.part) {
      const part = info.part;
      if (part.body) { applyDebrisImpulse(part.body, hit.point, dir, w.dmg); return; }
      const m = part.mannequin;
      if (!m) return;
      const dmg = w.dmg * distFactor * (w.pellets > 1 ? 1 : 1);
      m.hit(part, hit.point, dir, dmg, w);
      return;
    }
    if (info && info.body) { applyDebrisImpulse(info.body, hit.point, dir, w.dmg); return; }
    // cenario
    Sfx.impact(hit.object.material && hit.object.material.metalness > 0.5 ? 'metal' : 'concrete', 0.7);
    bloodParticles.spawn(hit.point, dir.clone().negate(), { speed: rand(1, 3), spread: 0.6, size: rand(0.02, 0.05), life: 0.3, color: 0x9a9a92 });
    splatterAt(hit.point, dir, 0.15, 0.5);
  }

  function fireWeapon() {
    const w = currentWeapon();
    if (reloadT > 0) return;
    if (w.kind === 'melee') { startSwing(); return; }
    if (fireCd > 0) return;
    if (ammo[w.id] <= 0) {
      Sfx.shot('click');
      startReload();
      return;
    }
    ammo[w.id]--;
    updateWeaponHUD();
    fireCd = w.rate;
    recoil = 1;
    state.shake = Math.min(1.2, state.shake + (w.dmg > 2 ? 0.28 : 0.12));
    Sfx.shot(w.sound);
    muzzleT = 0.05;
    muzzleSprite.visible = true;
    muzzleSprite.rotation.z = rand(0, TAU);
    muzzleSprite.scale.setScalar(rand(0.7, 1.3));

    if (w.kind === 'flame') {
      flameTick(w);
      return;
    }
    if (w.kind === 'launcher') {
      spawnProjectile();
      return;
    }

    const origin = camera.getWorldPosition(new THREE.Vector3());
    const dir = new THREE.Vector3();
    let anyHit = false;
    for (let i = 0; i < (w.pellets || 1); i++) {
      getAimRay(dir, w.spread);
      ray.set(origin, dir);
      ray.far = w.range;
      const hits = ray.intersectObjects(shootTargets(), true);
      if (hits.length) {
        const hit = hits[0];
        let distFactor = 1;
        if (w.falloff) distFactor = clamp(1 - hit.distance / w.range, 0.15, 1);
        handleRayHit(hit, dir.clone(), w, distFactor);
        anyHit = true;
      }
    }
    // assusta quem estiver perto
    const shotPos = origin.clone().addScaledVector(dir, 4);
    for (const m of mannequins) m.onShotNear && m.onShotNear(shotPos, anyHit);
    if (mannequins.length) for (const m of mannequins) {
      const d = m.root.position.distanceTo(player.pos);
      if (d < 16) {
        if (m.type === 'normal' && m.ai !== 'flee' && m.ai !== 'down' && !m.dead && chance(0.7)) { m.ai = 'flee'; m.aiT = 0; m.scream('fear', 0.8); }
        if (m.type === 'zombie' && m.ai !== 'down') m.ai = 'hunt';
      }
    }
    if (!anyHit) Sfx.impact('concrete', 0.4);
  }

  // chama do lanca-chamas: particulas + dano em cone
  function flameTick(w) {
    const origin = camera.getWorldPosition(new THREE.Vector3());
    const fwd = camera.getWorldDirection(new THREE.Vector3());
    const side = new THREE.Vector3(fwd.z, 0, -fwd.x).normalize();
    for (let i = 0; i < 6; i++) {
      const d = fwd.clone()
        .addScaledVector(side, rand(-0.18, 0.18))
        .add(new THREE.Vector3(0, rand(-0.08, 0.22), 0))
        .normalize();
      const c = chance(0.5) ? 0xff7a1a : chance(0.6) ? 0xffc23a : 0xff4010;
      bloodParticles.spawn(origin.clone().addScaledVector(fwd, 0.9), d, {
        speed: rand(5, 10), spread: 0.12, size: rand(0.08, 0.2), life: rand(0.25, 0.55), color: c,
      });
    }
    // dano por cone
    ray.set(origin, fwd);
    ray.far = w.range;
    const hits = ray.intersectObjects(shootTargets(), true);
    if (hits.length) {
      const info = classifyHit(hits[0].object);
      if (info && info.part && !info.part.body && info.part.mannequin) {
        info.part.mannequin.hit(info.part, hits[0].point, fwd, w.dmg, w);
        info.part.mannequin.burning = 1.2;
      }
    }
    // fumaca
    if (chance(0.4)) bloodParticles.spawn(origin.clone().addScaledVector(fwd, 2.6), new THREE.Vector3(0, 1, 0), { speed: rand(0.2, 1), spread: 0.8, size: rand(0.15, 0.3), life: rand(0.5, 1.1), color: 0x333333 });
  }

  function spawnProjectile() {
    const origin = camera.getWorldPosition(new THREE.Vector3());
    const dir = new THREE.Vector3();
    camera.getWorldDirection(dir);
    const mesh = new THREE.Mesh(new THREE.SphereGeometry(0.09, 8, 6), new THREE.MeshStandardMaterial({ color: 0x6b0c12, roughness: 0.3, metalness: 0.2, emissive: 0x3a0407, emissiveIntensity: 0.6 }));
    mesh.position.copy(origin).addScaledVector(dir, 0.8);
    scene.add(mesh);
    projectiles.push({ mesh, vel: dir.clone().multiplyScalar(24), life: 6, armed: 0.12 });
  }

  function updateProjectiles(dt) {
    const half = (MAPS[state.mapId] || MAPS.room).half;
    for (let i = projectiles.length - 1; i >= 0; i--) {
      const p = projectiles[i];
      p.life -= dt; p.armed -= dt;
      p.vel.y -= 9 * dt;
      p.mesh.position.addScaledVector(p.vel, dt);
      let boom = false;
      if (p.mesh.position.y < 0.1) boom = true;
      if (Math.abs(p.mesh.position.x) > half - 0.3 || Math.abs(p.mesh.position.z) > half - 0.3) boom = true;
      if (p.armed <= 0) {
        for (const m of mannequins) {
          for (const part of m.parts) {
            if (part.detached) continue;
            if (part.mesh.getWorldPosition(tmpV).distanceTo(p.mesh.position) < 0.9) { boom = true; break; }
          }
          if (boom) break;
        }
      }
      if (boom || p.life <= 0) {
        if (boom) explodeAt(p.mesh.position);
        scene.remove(p.mesh);
        p.mesh.geometry.dispose();
        p.mesh.material.dispose();
        projectiles.splice(i, 1);
      }
    }
  }

  function explodeAt(pos) {
    Sfx.shot('boom');
    shake(0.9);
    bloodParticles.burst(pos, UP, 3, { count: 80, spread: 1.2 });
    splatterAt(pos, new THREE.Vector3(rand(-1, 1), 0, rand(-1, 1)).normalize(), 3, 2);
    for (let i = 0; i < 6; i++) spawnOrgan(pos, new THREE.Vector3(rand(-1, 1), rand(0.3, 1), rand(-1, 1)), pick(['gore', 'intestine', 'liver']));
    for (const m of mannequins) {
      for (const part of [...m.parts]) {
        if (part.detached) continue;
        const d = part.mesh.getWorldPosition(new THREE.Vector3()).distanceTo(pos);
        if (d < 5.5) {
          m.hit(part, part.mesh.getWorldPosition(new THREE.Vector3()), part.mesh.getWorldPosition(new THREE.Vector3()).sub(pos).normalize(), 6 * (1 - d / 6), { cut: 1.4, dmg: 6 });
        }
      }
      m.knockDown(new THREE.Vector3(1, 0, 0), true);
    }
    addBlood(3);
  }

  // ---------------- melee ----------------

  function startSwing() {
    const w = currentWeapon();
    if (fireCd > 0) return;
    fireCd = w.rate;
    swingT = 0;
    swingHitDone = false;
    Sfx.shot(w.sound);
  }

  function doMeleeHit() {
    const w = currentWeapon();
    const origin = camera.getWorldPosition(new THREE.Vector3());
    const fwd = camera.getWorldDirection(new THREE.Vector3());
    let best = null, bestD = 1e9;
    for (const m of mannequins) {
      for (const part of m.parts) {
        if (part.detached) continue;
        const p = part.mesh.getWorldPosition(new THREE.Vector3());
        const v = p.clone().sub(origin);
        const d = v.length();
        if (d > w.range + part.radius) continue;
        if (v.normalize().dot(fwd) < 0.35) continue;
        if (d < bestD) { bestD = d; best = { m, part, point: p }; }
      }
    }
    if (!best) {
      for (const b of debris) {
        const v = b.mesh.position.clone().sub(origin);
        const d = v.length();
        if (d < w.range + 0.3 && v.normalize().dot(fwd) > 0.35 && d < bestD) { bestD = d; best = { body: b, point: b.mesh.position.clone() }; }
      }
    }
    if (best) {
      hitstop(0.04);
      if (best.part) {
        best.m.hit(best.part, best.point, fwd, w.dmg, w);
      } else if (best.body) {
        applyDebrisImpulse(best.body, best.point, fwd, w.dmg);
      }
      $('#crosshair').classList.add('hit');
      setTimeout(() => $('#crosshair').classList.remove('hit'), 100);
    }
  }

  // ------------------------------------------------------------
  // Jogador: movimento, camera (1a/3a pessoa)
  // ------------------------------------------------------------
  const keys = {};
  let mouseSensitivity = 0.0022;

  // Passos e respiracao do jogador (procedurais)
  function footstepSound(theme) {
    if (theme === 'desert') Sfx.noise(0.09, { type: 'lowpass', freq: 750, gain: 0.08, decay: 0.07 });
    else if (theme === 'lab') { Sfx.noise(0.06, { type: 'highpass', freq: 1200, gain: 0.07 }); Sfx.tone(160, 110, 0.05, { type: 'triangle', gain: 0.03 }); }
    else if (theme === 'room') Sfx.noise(0.08, { type: 'lowpass', freq: 480, gain: 0.1, decay: 0.06 });
    else Sfx.noise(0.07, { type: 'bandpass', freq: 520, q: 1.2, gain: 0.09, decay: 0.05 });
    Sfx.tone(rand(85, 110), 55, 0.06, { type: 'sine', gain: 0.045 });
  }

  function updatePlayer(dt) {
    const half = (MAPS[state.mapId] || MAPS.room).half;
    let fwd = 0, strafe = 0;
    if (keys['KeyW'] || keys['ArrowUp']) fwd += 1;
    if (keys['KeyS'] || keys['ArrowDown']) fwd -= 1;
    if (keys['KeyD'] || keys['ArrowRight']) strafe += 1;
    if (keys['KeyA'] || keys['ArrowLeft']) strafe -= 1;
    const moving = fwd !== 0 || strafe !== 0;
    player.moving = moving;
    if (moving) {
      const len = Math.hypot(fwd, strafe);
      fwd /= len; strafe /= len;
      const speed = (keys['ShiftLeft'] || keys['ShiftRight']) ? 7.2 : 4.6;
      const sin = Math.sin(player.yaw), cos = Math.cos(player.yaw);
      const dx = (-sin * fwd + cos * strafe) * speed * dt;
      const dz = (-cos * fwd - sin * strafe) * speed * dt;
      const res = resolveCircle(player.pos.x + dx, player.pos.z + dz, 0.4, mapColliders, half);
      player.pos.x = res.x;
      player.pos.z = res.z;
      player.bob += dt * speed * 1.7;

      // passos por superficie
      player.stepAcc = (player.stepAcc || 0) + dt * speed;
      if (player.stepAcc > 1.9) {
        player.stepAcc = 0;
        footstepSound((MAPS[state.mapId] || MAPS.room).theme);
      }
      // respiracao cansada ao correr
      if (keys['ShiftLeft'] || keys['ShiftRight']) {
        player.breathAcc = (player.breathAcc || 0) + dt;
        if (player.breathAcc > 1.6) {
          player.breathAcc = 0;
          Sfx.noise(0.22, { type: 'bandpass', freq: 850, q: 1.6, gain: 0.035, attack: 0.05, decay: 0.2 });
        }
      }
    }
  }

  function updateCamera(dt) {
    if (state.mode === 'menu') {
      // camera do menu: ponto de vista do mapa com leve balanco
      const def = MAPS[state.mapId] || MAPS.room;
      const t = state.time;
      const base = def.thumb;
      camera.position.set(
        base.pos[0] + Math.sin(t * 0.12) * 0.7,
        base.pos[1] + Math.sin(t * 0.17) * 0.25,
        base.pos[2] + Math.cos(t * 0.12) * 0.7
      );
      camera.lookAt(base.look[0], base.look[1], base.look[2]);
      camera.rotation.order = 'YXZ';
      weaponRoot.visible = false;
      if (surgery.toolRoot) surgery.toolRoot.visible = false;
      if (playerBodyGroup) playerBodyGroup.visible = false;
      return;
    }
    if (state.mode === 'surgery') {
      camera.position.set(surgery.camPos.x, surgery.camPos.y, surgery.camPos.z);
      camera.rotation.set(
        clamp(surgery.basePitch + surgery.pitchOff, -1.35, -0.1),
        surgery.baseYaw + surgery.yawOff,
        0
      );
      return;
    }

    // jogo
    const bobY = player.moving && state.locked ? Math.sin(player.bob) * 0.035 : 0;
    const recoilPitch = recoil * 0.018;
    if (state.camMode === 'fp') {
      camera.position.set(player.pos.x, EYE + bobY, player.pos.z);
      camera.rotation.set(player.pitch + recoilPitch + state.shake * rand(-0.004, 0.004), player.yaw + state.shake * rand(-0.004, 0.004), 0);
    } else {
      // terceira pessoa: orbita atras do jogador
      const dist = 3.3;
      const dir = new THREE.Vector3(
        Math.sin(player.yaw) * Math.cos(player.pitch),
        -Math.sin(player.pitch),
        Math.cos(player.yaw) * Math.cos(player.pitch)
      );
      const target = new THREE.Vector3(player.pos.x, EYE - 0.15, player.pos.z);
      const camPos = target.clone().addScaledVector(dir, dist);
      const half = (MAPS[state.mapId] || MAPS.room).half;
      camPos.x = clamp(camPos.x, -half + 0.4, half - 0.4);
      camPos.z = clamp(camPos.z, -half + 0.4, half - 0.4);
      camPos.y = clamp(camPos.y, 0.5, 12);
      camera.position.copy(camPos);
      camera.lookAt(target);
      camera.rotation.order = 'YXZ';
    }

    if (playerBodyGroup) {
      playerBodyGroup.visible = state.camMode === 'tp';
      playerBodyGroup.position.set(player.pos.x, 0, player.pos.z);
      playerBodyGroup.rotation.y = player.yaw;
    }
    weaponRoot.visible = state.camMode === 'fp';
  }

  // Corpo do jogador (3a pessoa)
  let playerBodyGroup = null;
  let playerBodyParts = {};
  function buildPlayerBody() {
    const g = new THREE.Group();
    const skin = new THREE.MeshStandardMaterial({ color: 0xb08a68, roughness: 0.7 });
    const shirt = new THREE.MeshStandardMaterial({ color: 0x2f4a6b, roughness: 0.9 });
    const pants = new THREE.MeshStandardMaterial({ color: 0x2b3138, roughness: 0.95 });
    const dark = new THREE.MeshStandardMaterial({ color: 0x17191c, roughness: 0.8 });
    playerBodyParts = {};
    // torso
    addBox(g, 0.42, 0.55, 0.24, 0, 1.18, 0, shirt);
    addSphere(g, 0.15, 0, 1.64, 0, skin, { sy: 1.08 });
    // cabelo
    addSphere(g, 0.155, 0, 1.69, -0.02, dark, { sy: 0.6, seg: 10 });
    // olhos
    const eye = new THREE.MeshBasicMaterial({ color: 0x111 });
    addSphere(g, 0.02, -0.055, 1.66, 0.135, eye, { cast: false });
    addSphere(g, 0.02, 0.055, 1.66, 0.135, eye, { cast: false });
    // bracos
    playerBodyParts.armL = addBox(g, 0.13, 0.55, 0.13, -0.29, 1.16, 0, shirt);
    playerBodyParts.armR = addBox(g, 0.13, 0.55, 0.13, 0.29, 1.16, 0, shirt);
    playerBodyParts.foreL = addBox(g, 0.11, 0.4, 0.11, -0.3, 0.72, 0.03, skin);
    playerBodyParts.foreR = addBox(g, 0.11, 0.4, 0.11, 0.3, 0.72, 0.03, skin);
    // pernas
    playerBodyParts.legL = addBox(g, 0.15, 0.62, 0.15, -0.12, 0.55, 0, pants);
    playerBodyParts.legR = addBox(g, 0.15, 0.62, 0.15, 0.12, 0.55, 0, pants);
    playerBodyParts.shinL = addBox(g, 0.12, 0.4, 0.12, -0.12, 0.2, 0, pants);
    playerBodyParts.shinR = addBox(g, 0.12, 0.4, 0.12, 0.12, 0.2, 0, pants);
    // arma na mao direita
    playerBodyParts.weaponProp = addBox(g, 0.06, 0.06, 0.3, 0.33, 0.9, 0.16, new THREE.MeshStandardMaterial({ color: 0x30343a, metalness: 0.7, roughness: 0.3 }));
    g.traverse((o) => { if (o.isMesh) { o.castShadow = true; } });
    scene.add(g);
    playerBodyGroup = g;
  }

  function animatePlayerBody(dt) {
    if (!playerBodyGroup || !playerBodyGroup.visible) return;
    const t = state.time;
    const walk = player.moving ? Math.sin(t * 10) : 0;
    if (playerBodyParts.armL) playerBodyParts.armL.rotation.x = walk * 0.5;
    if (playerBodyParts.armR) playerBodyParts.armR.rotation.x = -walk * 0.5;
    if (playerBodyParts.legL) playerBodyParts.legL.rotation.x = -walk * 0.5;
    if (playerBodyParts.legR) playerBodyParts.legR.rotation.x = walk * 0.5;
    if (playerBodyParts.shinL) playerBodyParts.shinL.rotation.x = Math.max(0, walk) * 0.4;
    if (playerBodyParts.shinR) playerBodyParts.shinR.rotation.x = Math.max(0, -walk) * 0.4;
    playerBodyGroup.position.y = player.moving ? Math.abs(Math.sin(t * 10)) * 0.03 : 0;
  }

  // ------------------------------------------------------------
  // Atualizacao das armas / mira
  // ------------------------------------------------------------
  let aimScanT = 0;
  function updateWeapons(dt) {
    fireCd = Math.max(0, fireCd - dt);
    recoil = Math.max(0, recoil - dt * 6);
    if (muzzleT > 0) { muzzleT -= dt; if (muzzleT <= 0) muzzleSprite.visible = false; }
    if (reloadT > 0) {
      reloadT -= dt;
      if (reloadT <= 0) finishReload();
    }
    const w = currentWeapon();
    // disparo automatico
    if (triggerHeld && state.locked && w.auto && state.mode === 'play') fireWeapon();

    // animacao do viewmodel (idle, recuo, recarga, golpe, motosserra)
    if (currentVM) {
      let px = Math.sin(state.time * 1.15) * 0.006;
      let py = Math.sin(state.time * 1.7) * 0.0045;
      let pz = 0, rx = 0, rz = 0;

      if (w.kind === 'melee') {
        if (swingT >= 0) {
          swingT += dt;
          const dur = Math.min(0.32, w.rate);
          const t = clamp(swingT / dur, 0, 1);
          const arc = Math.sin(t * Math.PI);
          rx = -0.45 - arc * 1.5;
          rz = arc * 0.9;
          pz = -arc * 0.3;
          swingArc.material.opacity = arc * 0.4;
          swingArc.rotation.z = -0.5 - arc * 1.2;
          swingArc.scale.setScalar(1 + arc * 0.25);
          if (t > 0.3 && !swingHitDone) { swingHitDone = true; doMeleeHit(); }
          if (t >= 1) swingT = -1;
        } else {
          swingArc.material.opacity = Math.max(0, swingArc.material.opacity - dt * 5);
        }
        // motosserra: corrente girando + vibracao
        if (w.id === 'chainsaw' && currentVM.userData.chainTeeth) {
          const teeth = currentVM.userData.chainTeeth;
          const top = currentVM.userData.chainTop;
          const span = currentVM.userData.chainSpan;
          const speed = triggerHeld ? 2.2 : 0.35;
          for (const tooth of teeth) {
            tooth.position.y += dt * speed;
            if (tooth.position.y > top + span) tooth.position.y = top;
          }
          if (triggerHeld) {
            px += Math.sin(state.time * 90) * 0.004;
            py += Math.cos(state.time * 77) * 0.003;
            rz += Math.sin(state.time * 66) * 0.02;
          }
        }
      } else {
        pz = recoil * 0.09;
        rx = recoil * 0.14;
      }

      // recarga: abaixa e gira a arma
      if (reloadT > 0) {
        const t = 1 - reloadT / Math.max(0.001, reloadTotal);
        const dip = Math.sin(clamp(t, 0, 1) * Math.PI);
        py -= dip * 0.22;
        rx += dip * 0.6;
        rz += dip * 0.3;
      }

      currentVM.position.set(px, py, pz);
      currentVM.rotation.set(rx, 0, rz);
      weaponRoot.position.x = 0.4 + Math.sin(player.bob) * 0.008;
      weaponRoot.position.y = -0.36 + Math.cos(player.bob * 2) * 0.006;
      weaponRoot.position.z = -0.72;
    }

    // motosserra tem dano continuo
    if (triggerHeld && w.id === 'chainsaw' && fireCd <= 0) startSwing();

    // chama continua e combustivel
    if (w.kind === 'flame' && triggerHeld && state.locked) {
      if (ammo[w.id] > 0) {
        ammo[w.id] = Math.max(0, ammo[w.id] - dt * 8);
        updateWeaponHUD();
        if (fireCd <= 0) { fireCd = 0.06; flameTick(w); Sfx.noise(0.12, { type: 'bandpass', freq: 700, q: 0.6, gain: 0.12 }); }
      }
      if (ammo[w.id] <= 0) startReload();
    }

    // deteccao de "arma apontada" (throttle 0.2 s)
    aimScanT += dt;
    if (aimScanT > 0.2 && state.mode === 'play') {
      aimScanT = 0;
      const origin = camera.getWorldPosition(new THREE.Vector3());
      const dir = camera.getWorldDirection(new THREE.Vector3());
      ray.set(origin, dir);
      ray.far = 60;
      const hits = ray.intersectObjects([targetsGroup], true);
      let aimed = null;
      if (hits.length) { const info = classifyHit(hits[0].object); if (info && info.part) aimed = info.part.mannequin; }
      for (const m of mannequins) {
        if (m === aimed) m.aimTime += 0.2;
        else m.aimTime = Math.max(0, m.aimTime - 0.12);
      }
    }
  }

  // ------------------------------------------------------------
  // Entrada
  // ------------------------------------------------------------
  function requestLock() {
    const el = renderer.domElement;
    if (document.pointerLockElement === el) return;
    try {
      if (el.requestPointerLock) {
        const p = el.requestPointerLock();
        if (p && p.catch) p.catch(() => {});
      }
    } catch (e) { /* headless / sem gesto: segue sem travar o mouse */ }
  }

  document.addEventListener('pointerlockchange', () => {
    state.locked = document.pointerLockElement === renderer.domElement;
    if (!state.locked && state.mode === 'play') showPause();
    if (state.locked) hidePause();
  });

  document.addEventListener('mousemove', (e) => {
    if (!state.locked) return;
    if (state.mode === 'surgery') {
      surgery.yawOff = clamp(surgery.yawOff - e.movementX * mouseSensitivity * 0.5, -0.85, 0.85);
      surgery.pitchOff = clamp(surgery.pitchOff - e.movementY * mouseSensitivity * 0.5, -0.6, 0.6);
      return;
    }
    player.yaw -= e.movementX * mouseSensitivity;
    player.pitch = clamp(player.pitch - e.movementY * mouseSensitivity, -1.45, 1.45);
  });

  document.addEventListener('mousedown', (e) => {
    if (e.button === 2) { e.preventDefault(); return; }
    if (e.button !== 0) return;
    if (state.mode === 'menu') return;
    if (!state.locked) { requestLock(); return; }
    if (state.mode === 'surgery') { triggerHeld = true; surgeryClick(); return; }
    triggerHeld = true;
    if (!currentWeapon().auto || currentWeapon().kind === 'melee') fireWeapon();
    else fireWeapon();
  });
  document.addEventListener('mouseup', (e) => { if (e.button === 0) triggerHeld = false; });
  document.addEventListener('contextmenu', (e) => e.preventDefault());

  document.addEventListener('wheel', (e) => {
    if (state.mode !== 'play' || !state.locked) return;
    selectWeapon(state.weapon + (e.deltaY > 0 ? 1 : -1));
  }, { passive: true });

  document.addEventListener('keydown', (e) => {
    keys[e.code] = true;
    if (e.code === 'KeyR' && state.mode === 'play') startReload();
    if (e.code === 'KeyV' && state.mode === 'play') {
      state.camMode = state.camMode === 'fp' ? 'tp' : 'fp';
      toast(state.camMode === 'fp' ? '1ª PESSOA' : '3ª PESSOA');
    }
    if (e.code === 'KeyM') {
      if (state.mode === 'surgery') exitSurgery();
      else if (state.mode === 'play') enterSurgery();
    }
    if (e.code === 'KeyF' && state.mode === 'play') resetArena();
    if (e.code === 'KeyT' && state.mode === 'play') spawnMannequin({ x: player.pos.x + rand(-3, 3), z: player.pos.z - rand(3, 6), type: 'normal' });
    if (e.code === 'KeyG' && state.mode === 'play') spawnMannequin({ x: player.pos.x + rand(-3, 3), z: player.pos.z - rand(3, 6), type: 'zombie' });
    if (e.code === 'KeyN') toggleMute();
    if (e.code === 'KeyH' && state.mode === 'surgery') $('#surgery-help-body').classList.toggle('hidden');
    if (state.mode === 'play' && /^Digit[1-9]$/.test(e.code)) selectWeapon(parseInt(e.code.slice(5)) - 1);
    if (state.mode === 'surgery' && /^Digit[1-5]$/.test(e.code)) selectTool(parseInt(e.code.slice(5)) - 1);
  });
  document.addEventListener('keyup', (e) => { keys[e.code] = false; });

  renderer.domElement.addEventListener('click', () => {
    if (state.mode !== 'menu' && !state.locked) requestLock();
  });

  // ============================================================
  // MODO CIRURGIA
  // ============================================================
  const TOOLS = [
    { id: 'scalpel', name: 'Bisturi', desc: 'corta e abre' },
    { id: 'forceps', name: 'Pinça', desc: 'puxa órgãos e ossos' },
    { id: 'needle', name: 'Agulha', desc: 'costura feridas' },
    { id: 'saw', name: 'Serra óssea', desc: 'corta osso' },
    { id: 'retractor', name: 'Afastador', desc: 'escancara a cavidade' },
  ];

  const surgery = {
    active: false,
    built: false,
    tool: 'scalpel',
    setGroup: null,
    camPos: new THREE.Vector3(0, 2.02, 1.3),
    baseYaw: 0, basePitch: -0.65, yawOff: 0, pitchOff: 0,
    open: false, flapT: 0, flapPivot: null,
    organs: [], organGroup: null, pickables: [], interactables: [],
    wounds: [], bones: { ribs: [], skull: null, femur: null },
    tray: null,
    vitals: { bpm: 82, bp: 118, o2: 98, blood: 5.0, alive: true, deadT: 0 },
    sutureWound: null,
    toolRoot: null, toolVMs: {},
    patient: null,
    promptTarget: null,
    heartPhase: 0,
  };

  // ------------------------------------------------------------
  // Texturas de órgãos (canvas procedural)
  // ------------------------------------------------------------
  function organTexture(key, base, drawExtra) {
    return makeTexture('organ-' + key, 128, 128, (g, w, h) => {
      g.fillStyle = base;
      g.fillRect(0, 0, w, h);
      drawExtra(g, w, h);
      speckle(g, w, h, 500, ['#000', '#fff', base], 0.4, 1.6, 0.12);
    });
  }

  const ORGAN_TEX = {
    heart: () => organTexture('heart', '#7a1018', (g, w, h) => {
      g.strokeStyle = 'rgba(40,0,4,.5)'; g.lineWidth = 1.6;
      for (let i = 0; i < 14; i++) {
        g.beginPath();
        let x = rand(0, w), y = rand(0, h);
        g.moveTo(x, y);
        for (let k = 0; k < 4; k++) { x += rand(-14, 14); y += rand(4, 16); g.lineTo(x, y); }
        g.stroke();
      }
      g.fillStyle = 'rgba(220,120,120,.18)';
      for (let i = 0; i < 8; i++) { g.beginPath(); g.ellipse(rand(0, w), rand(0, h), rand(3, 10), rand(2, 6), rand(0, TAU), 0, TAU); g.fill(); }
    }),
    lung: () => organTexture('lung', '#a2606a', (g, w, h) => {
      g.fillStyle = 'rgba(40,10,16,.25)';
      for (let i = 0; i < 30; i++) { g.beginPath(); g.arc(rand(0, w), rand(0, h), rand(2, 7), 0, TAU); g.fill(); }
      g.strokeStyle = 'rgba(60,20,28,.45)'; g.lineWidth = 1.4;
      for (let i = 0; i < 10; i++) { g.beginPath(); g.moveTo(rand(0, w), rand(0, h)); g.lineTo(rand(0, w), rand(0, h)); g.stroke(); }
    }),
    liver: () => organTexture('liver', '#5c2a20', (g, w, h) => {
      g.fillStyle = 'rgba(20,6,4,.3)';
      for (let i = 0; i < 26; i++) { g.beginPath(); g.arc(rand(0, w), rand(0, h), rand(3, 9), 0, TAU); g.fill(); }
      g.strokeStyle = 'rgba(150,90,80,.25)'; g.lineWidth = 1.2;
      for (let i = 0; i < 8; i++) { g.beginPath(); g.moveTo(rand(0, w), rand(0, h)); g.quadraticCurveTo(rand(0, w), rand(0, h), rand(0, w), rand(0, h)); g.stroke(); }
    }),
    intestine: () => organTexture('intestine', '#b06a62', (g, w, h) => {
      g.strokeStyle = 'rgba(80,20,24,.4)'; g.lineWidth = 2;
      for (let y = 8; y < h; y += 16) { g.beginPath(); g.moveTo(0, y); g.bezierCurveTo(w * 0.3, y + 6, w * 0.7, y - 6, w, y); g.stroke(); }
      g.fillStyle = 'rgba(230,160,150,.2)';
      for (let i = 0; i < 20; i++) { g.beginPath(); g.arc(rand(0, w), rand(0, h), rand(2, 6), 0, TAU); g.fill(); }
    }),
    kidney: () => organTexture('kidney', '#6e2a28', (g, w, h) => {
      g.fillStyle = 'rgba(30,6,6,.3)';
      for (let i = 0; i < 20; i++) { g.beginPath(); g.arc(rand(0, w), rand(0, h), rand(2, 8), 0, TAU); g.fill(); }
    }),
    brain: () => organTexture('brain', '#c98a92', (g, w, h) => {
      g.strokeStyle = 'rgba(110,40,50,.55)'; g.lineWidth = 2.2;
      for (let i = 0; i < 16; i++) {
        g.beginPath();
        let x = rand(0, w), y = rand(0, h);
        g.moveTo(x, y);
        for (let k = 0; k < 5; k++) { x += rand(-18, 18); y += rand(-8, 12); g.quadraticCurveTo(x + rand(-6, 6), y + rand(-6, 6), x, y); }
        g.stroke();
      }
    }),
  };

  const wetMat = (opts) => new THREE.MeshPhysicalMaterial(Object.assign({
    roughness: 0.3, metalness: 0.03, clearcoat: 0.65, clearcoatRoughness: 0.25,
    sheen: 0.4, sheenColor: new THREE.Color(0xff8090), sheenRoughness: 0.6,
  }, opts));

  // ------------------------------------------------------------
  // Órgãos anatômicos low-poly
  // ------------------------------------------------------------
  function buildHeart() {
    const g = new THREE.Group();
    const mat = wetMat({ color: 0xffffff, map: ORGAN_TEX.heart() });
    const matDark = wetMat({ color: 0x8a1520, roughness: 0.35 });
    // ventriculos (dois lobos)
    const v1 = new THREE.Mesh(new THREE.SphereGeometry(0.052, 10, 8), mat);
    v1.scale.set(1, 1.25, 0.9); v1.position.set(-0.018, -0.02, 0);
    const v2 = new THREE.Mesh(new THREE.SphereGeometry(0.046, 10, 8), mat);
    v2.scale.set(0.95, 1.15, 0.85); v2.position.set(0.024, -0.012, 0.01);
    // atrios
    const a1 = new THREE.Mesh(new THREE.SphereGeometry(0.03, 8, 6), mat);
    a1.position.set(-0.03, 0.045, 0.005);
    const a2 = a1.clone(); a2.position.set(0.03, 0.04, -0.005);
    // aorta (tubo curvo)
    const aorta = new THREE.Mesh(new THREE.TorusGeometry(0.032, 0.011, 6, 10, Math.PI * 1.1), matDark);
    aorta.position.set(0.006, 0.075, -0.01);
    aorta.rotation.set(0.5, 0.2, -0.4);
    // veias
    const vp = new THREE.Mesh(new THREE.CylinderGeometry(0.008, 0.009, 0.05, 5), matDark);
    vp.position.set(-0.02, 0.083, 0.02); vp.rotation.z = 0.4;
    g.add(v1, v2, a1, a2, aorta, vp);
    g.userData.detail = [aorta, vp, a1, a2];
    g.userData.pulse = true;
    return g;
  }

  function buildLung(side) {
    const g = new THREE.Group();
    const mat = wetMat({ color: 0xffffff, map: ORGAN_TEX.lung(), roughness: 0.4, sheen: 0.5 });
    const lobe1 = new THREE.Mesh(new THREE.SphereGeometry(0.05, 10, 8), mat);
    lobe1.scale.set(0.85, 1.5, 0.7); lobe1.position.set(side * 0.02, -0.01, 0);
    const lobe2 = new THREE.Mesh(new THREE.SphereGeometry(0.04, 9, 7), mat);
    lobe2.scale.set(0.8, 1.1, 0.7); lobe2.position.set(side * 0.03, -0.075, 0.008);
    // bronquios
    const bronchiMat = wetMat({ color: 0xb98f8a, roughness: 0.45 });
    const trunk = new THREE.Mesh(new THREE.CylinderGeometry(0.01, 0.012, 0.06, 6), bronchiMat);
    trunk.position.set(0, 0.09, 0);
    const br = [];
    for (let i = 0; i < 3; i++) {
      const b = new THREE.Mesh(new THREE.CylinderGeometry(0.004, 0.006, 0.05, 5), bronchiMat);
      b.position.set(side * rand(0.005, 0.02), 0.05 - i * 0.012, rand(-0.01, 0.01));
      b.rotation.z = rand(-0.9, 0.9) + side * 0.4;
      br.push(b);
    }
    g.add(lobe1, lobe2, trunk, ...br);
    g.userData.detail = [trunk, ...br];
    g.userData.breathe = true;
    return g;
  }

  function buildLiver() {
    const g = new THREE.Group();
    const mat = wetMat({ color: 0xffffff, map: ORGAN_TEX.liver(), roughness: 0.32 });
    const lobeL = new THREE.Mesh(new THREE.SphereGeometry(0.055, 9, 7), mat);
    lobeL.scale.set(1.1, 0.6, 0.9);
    const lobeR = new THREE.Mesh(new THREE.SphereGeometry(0.045, 9, 7), mat);
    lobeR.scale.set(0.9, 0.55, 0.8); lobeR.position.set(0.05, -0.008, 0.01);
    g.add(lobeL, lobeR);
    return g;
  }

  function buildIntestines() {
    const g = new THREE.Group();
    const mat = wetMat({ color: 0xffffff, map: ORGAN_TEX.intestine(), roughness: 0.38 });
    const curve = new THREE.CatmullRomCurve3([
      new THREE.Vector3(-0.07, 0, -0.02),
      new THREE.Vector3(-0.01, 0.012, 0.03),
      new THREE.Vector3(0.06, -0.006, -0.02),
      new THREE.Vector3(0.0, 0.01, -0.05),
      new THREE.Vector3(-0.06, -0.005, 0.02),
      new THREE.Vector3(0.02, 0.008, 0.045),
      new THREE.Vector3(0.08, 0, 0.0),
    ]);
    const tube = new THREE.Mesh(new THREE.TubeGeometry(curve, 40, 0.014, 6, false), mat);
    g.add(tube);
    g.userData.wiggle = true;
    return g;
  }

  function buildKidney(side) {
    const g = new THREE.Group();
    const mat = wetMat({ color: 0xffffff, map: ORGAN_TEX.kidney(), roughness: 0.34 });
    const bean = new THREE.Mesh(new THREE.SphereGeometry(0.032, 8, 6), mat);
    bean.scale.set(0.7, 1.2, 0.8);
    bean.rotation.z = side * 0.25;
    const notch = new THREE.Mesh(new THREE.SphereGeometry(0.018, 6, 5), wetMat({ color: 0x531414 }));
    notch.position.set(-side * 0.016, 0, 0.012);
    g.add(bean, notch);
    return g;
  }

  function buildBrain() {
    const g = new THREE.Group();
    const mat = wetMat({ color: 0xffffff, map: ORGAN_TEX.brain(), roughness: 0.34, sheen: 0.6 });
    const hemiL = new THREE.Mesh(new THREE.SphereGeometry(0.05, 10, 8), mat);
    hemiL.scale.set(0.7, 0.9, 1.1); hemiL.position.x = -0.03;
    const hemiR = hemiL.clone(); hemiR.position.x = 0.03;
    const cereb = new THREE.Mesh(new THREE.SphereGeometry(0.032, 8, 6), mat);
    cereb.scale.set(0.9, 0.7, 0.8); cereb.position.set(0, -0.035, -0.03);
    g.add(hemiL, hemiR, cereb);
    return g;
  }

  // ------------------------------------------------------------
  // Ferramentas cirúrgicas (viewmodel)
  // ------------------------------------------------------------
  function buildToolVM(tool) {
    const g = new THREE.Group();
    const steel = vmMat(0xc9d0d6, { metalness: 0.9, roughness: 0.18 });
    const dark = vmMat(0x2a2e33, { metalness: 0.5, roughness: 0.45 });
    const gold = vmMat(0x9a7a3a, { metalness: 0.7, roughness: 0.35 });
    if (tool === 'scalpel') {
      vmBox(g, 0.025, 0.025, 0.16, 0, 0, 0, dark);
      vmBox(g, 0.006, 0.03, 0.07, 0, 0.005, -0.11, steel);
    } else if (tool === 'forceps') {
      vmBox(g, 0.012, 0.012, 0.16, -0.012, 0, 0, steel, { rz: 0.06 });
      vmBox(g, 0.012, 0.012, 0.16, 0.012, 0, 0, steel, { rz: -0.06 });
      vmBox(g, 0.03, 0.02, 0.03, 0, 0, 0.075, dark);
    } else if (tool === 'needle') {
      vmBox(g, 0.02, 0.02, 0.12, 0, 0, 0, gold);
      const arc = new THREE.Mesh(new THREE.TorusGeometry(0.035, 0.0035, 5, 12, Math.PI * 1.3), steel);
      arc.position.set(0, 0.01, -0.08); arc.rotation.set(Math.PI / 2, 0, 0.4);
      g.add(arc);
      const thread = new THREE.Mesh(new THREE.CylinderGeometry(0.0015, 0.0015, 0.16, 4), vmMat(0xd8d4c8, { roughness: 0.8 }));
      thread.position.set(0.03, -0.06, 0.02); thread.rotation.z = 0.6;
      g.add(thread);
    } else if (tool === 'saw') {
      vmBox(g, 0.02, 0.04, 0.12, 0, 0, 0.04, dark);
      vmBox(g, 0.008, 0.05, 0.2, 0, 0.005, -0.08, steel);
      for (let i = 0; i < 8; i++) vmBox(g, 0.012, 0.012, 0.012, 0, 0.035, -0.17 + i * 0.024, steel);
    } else if (tool === 'retractor') {
      vmBox(g, 0.024, 0.024, 0.17, 0, 0, 0, dark);
      vmBox(g, 0.1, 0.012, 0.012, 0, 0, -0.09, steel);
      vmBox(g, 0.012, 0.04, 0.012, -0.05, -0.02, -0.09, steel);
      vmBox(g, 0.012, 0.04, 0.012, 0.05, -0.02, -0.09, steel);
    }
    g.position.set(0.3, -0.25, -0.5);
    g.rotation.set(0.15, -0.35, 0.08);
    g.traverse((o) => { if (o.isMesh) o.frustumCulled = false; });
    return g;
  }

  // ------------------------------------------------------------
  // Montagem da mesa / paciente
  // ------------------------------------------------------------
  function buildSurgerySet() {
    if (surgery.built) return;
    surgery.built = true;
    const g = new THREE.Group();
    surgery.setGroup = g;
    scene.add(g);

    // luz cirúrgica
    const lampMat = matStd({ color: 0xd8dde0, roughness: 0.4, metalness: 0.5 });
    addCyl(g, 0.02, 0.02, 2.2, 6, 0, 2.0, -0.9, lampMat);
    addCyl(g, 0.16, 0.22, 0.1, 12, 0, 3.05, -0.9, lampMat);
    const lamp = new THREE.SpotLight(0xf2f6ff, 2.4, 9, 0.85, 0.55, 1.6);
    lamp.position.set(0, 2.9, -0.55);
    lamp.target.position.set(0, 1.0, 0);
    g.add(lamp, lamp.target);

    // mesa
    const tableMat = matStd({ color: 0x7b838a, roughness: 0.35, metalness: 0.65, envMap, envMapIntensity: 0.5 });
    addBox(g, 1.3, 0.07, 2.3, 0, 0.9, 0, tableMat);
    addBox(g, 1.2, 0.05, 2.2, 0, 0.94, 0, matStd({ color: 0xcfd6d8, roughness: 0.5 }));
    for (const sx of [-0.55, 0.55]) for (const sz of [-1.0, 1.0]) addBox(g, 0.07, 0.9, 0.07, sx, 0.45, sz, tableMat);
    addBox(g, 1.3, 0.05, 0.06, 0, 0.86, 0, tableMat);
    // campo cirurgico (pano escuro para contraste)
    addBox(g, 1.05, 0.012, 1.9, 0, 0.985, 0, matStd({ color: 0x2e4a4f, roughness: 0.95 }), { cast: false });

    // paciente (deitado, de barriga para cima)
    const patient = new THREE.Group();
    surgery.patient = patient;
    const skin = new THREE.MeshStandardMaterial({ color: 0xa8aeb4, roughness: 0.58, metalness: 0.05 });
    const gown = new THREE.MeshStandardMaterial({ color: 0x8f9aa3, roughness: 0.85 });
    // tronco: base fechada + rebordo aberto no topo (cavidade visivel)
    addBox(patient, 0.54, 0.14, 0.78, 0, 1.0, 0, gown);
    addBox(patient, 0.46, 0.07, 0.66, 0, 1.045, 0, new THREE.MeshStandardMaterial({ color: 0x2a0508, roughness: 0.55, emissive: 0x140103, emissiveIntensity: 0.5 }));
    const cavityGlow = new THREE.PointLight(0xc02030, 0.55, 1.8, 2);
    cavityGlow.position.set(0, 1.4, 0);
    patient.add(cavityGlow);
    // rebordo de pele em volta da abertura
    addBox(patient, 0.6, 0.07, 0.07, 0, 1.1, -0.39, skin);
    addBox(patient, 0.6, 0.07, 0.07, 0, 1.1, 0.39, skin);
    addBox(patient, 0.07, 0.07, 0.78, -0.27, 1.1, 0, skin);
    addBox(patient, 0.07, 0.07, 0.78, 0.27, 1.1, 0, skin);
    // cabeca
    addSphere(patient, 0.14, 0, 1.16, -0.56, skin, { sy: 1.05 });
    // cabelo curto
    addSphere(patient, 0.145, 0, 1.2, -0.58, new THREE.MeshStandardMaterial({ color: 0x2a2018, roughness: 0.95 }), { sy: 0.55 });
    // rostinho
    const eyeM = new THREE.MeshBasicMaterial({ color: 0x141414 });
    addSphere(patient, 0.015, -0.05, 1.18, -0.435, eyeM, { cast: false, seg: 6, seg2: 4 });
    addSphere(patient, 0.015, 0.05, 1.18, -0.435, eyeM, { cast: false, seg: 6, seg2: 4 });
    addBox(patient, 0.05, 0.008, 0.008, 0, 1.13, -0.437, eyeM, { cast: false });
    // pescoco
    addCyl(patient, 0.07, 0.08, 0.16, 8, 0, 1.11, -0.42, skin, { rx: Math.PI / 2 });
    // bracos deitados ao lado
    for (const s of [-1, 1]) {
      addCyl(patient, 0.05, 0.042, 0.52, 8, s * 0.35, 1.04, -0.1, skin, { rx: Math.PI / 2 });
      addSphere(patient, 0.05, s * 0.35, 1.04, 0.18, skin, { seg: 8, seg2: 6 });
      addCyl(patient, 0.062, 0.05, 0.62, 8, s * 0.16, 1.0, 0.66, skin, { rx: Math.PI / 2 });
      addBox(patient, 0.1, 0.08, 0.2, s * 0.16, 0.98, 1.0, skin);
    }
    g.add(patient);

    // "tampa" de pele que cobre a cavidade e abre
    const flapPivot = new THREE.Group();
    flapPivot.position.set(-0.27, 1.205, 0.02);
    patient.add(flapPivot);
    surgery.flapPivot = flapPivot;
    const flap = addBox(flapPivot, 0.54, 0.03, 0.74, 0.27, 0, 0, skin);
    flap.castShadow = true;
    // linha da incisao na tampa
    addBox(flapPivot, 0.46, 0.008, 0.02, 0.27, 0.017, 0.02, new THREE.MeshStandardMaterial({ color: 0x7a1218, roughness: 0.3 }), { cast: false });

    // grupo dos orgaos (so visivel com o tronco aberto)
    const organGroup = new THREE.Group();
    surgery.organGroup = organGroup;
    organGroup.visible = false;
    patient.add(organGroup);

    // gordura amarela ao redor da cavidade
    const fatMat = wetMat({ color: 0xd8b84a, roughness: 0.5, sheen: 0.4 });
    for (let i = 0; i < 14; i++) {
      const fat = new THREE.Mesh(new THREE.SphereGeometry(rand(0.012, 0.028), 6, 5), fatMat);
      fat.position.set(rand(-0.22, 0.22), 1.09, rand(-0.27, 0.3));
      fat.scale.y = 0.5;
      organGroup.add(fat);
    }

    const defs = [
      { id: 'heart', label: 'Coração', build: buildHeart, pos: [-0.07, 1.1, -0.12], critical: true },
      { id: 'lungL', label: 'Pulmão esq.', build: () => buildLung(-1), pos: [-0.16, 1.09, -0.1] },
      { id: 'lungR', label: 'Pulmão dir.', build: () => buildLung(1), pos: [0.16, 1.09, -0.1] },
      { id: 'liver', label: 'Fígado', build: buildLiver, pos: [0.13, 1.08, 0.1] },
      { id: 'intestines', label: 'Intestinos', build: buildIntestines, pos: [0, 1.07, 0.22] },
      { id: 'kidneyL', label: 'Rim esq.', build: () => buildKidney(-1), pos: [-0.16, 1.06, 0.24] },
      { id: 'kidneyR', label: 'Rim dir.', build: () => buildKidney(1), pos: [0.16, 1.06, 0.24] },
    ];
    for (const d of defs) {
      const org = d.build();
      org.position.set(...d.pos);
      org.scale.setScalar(1.15);
      org.userData.organId = d.id;
      org.userData.label = d.label;
      org.userData.home = new THREE.Vector3(...d.pos);
      org.traverse((o) => {
        if (o.isMesh) {
          o.userData.surg = { kind: 'organ', organId: d.id };
          surgery.pickables.push(o);
        }
      });
      organGroup.add(org);
      surgery.organs.push({ id: d.id, label: d.label, group: org, attached: true, critical: !!d.critical });
    }

    // cranio (escondido ate cortar a cabeca)
    const skull = addSphere(patient, 0.085, 0, 1.3, -0.56, new THREE.MeshStandardMaterial({ color: 0xe8ddc4, roughness: 0.5 }), { seg: 12, seg2: 8 });
    skull.visible = false;
    skull.userData.surg = { kind: 'skull' };
    surgery.bones.skull = skull;
    surgery.pickables.push(skull);
    // mandibula
    const jaw = addBox(patient, 0.16, 0.045, 0.1, 0, 1.0, -0.45, new THREE.MeshStandardMaterial({ color: 0xe0d5bc, roughness: 0.55 }));
    jaw.visible = false;
    jaw.userData.surg = { kind: 'jaw' };
    surgery.bones.jaw = jaw;

    // femur (escondido ate cortar a perna)
    const femur = addCyl(patient, 0.035, 0.045, 0.4, 7, 0.16, 1.07, 0.55, new THREE.MeshStandardMaterial({ color: 0xe8ddc4, roughness: 0.5 }), { rx: Math.PI / 2 });
    femur.visible = false;
    femur.userData.surg = { kind: 'femur' };
    surgery.bones.femur = femur;
    surgery.pickables.push(femur);

    // costelas em arco sobre a cavidade
    const ribMat = new THREE.MeshStandardMaterial({ color: 0xe8ddc4, roughness: 0.5 });
    for (let i = 0; i < 4; i++) {
      const rib = new THREE.Mesh(new THREE.TorusGeometry(0.2, 0.012, 6, 12, Math.PI), ribMat);
      rib.rotation.set(0, 0, 0);
      rib.rotation.x = -Math.PI / 2;
      rib.position.set(0, 1.18, -0.19 + i * 0.12);
      rib.userData.surg = { kind: 'rib', ribIndex: i };
      patient.add(rib);
      surgery.bones.ribs.push(rib);
      surgery.pickables.push(rib);
    }
    // costela fraturada com osso pra fora
    const shard = addCyl(patient, 0.008, 0.02, 0.1, 5, 0.12, 1.24, -0.07, ribMat, { rz: 0.5 });
    shard.userData.surg = { kind: 'ribShard' };
    surgery.pickables.push(shard);

    // bandeja de orgaos intactos
    const trayMat = matStd({ color: 0xb9c2c6, roughness: 0.28, metalness: 0.75 });
    addBox(g, 0.46, 0.05, 0.34, 0.66, 0.97, 0.35, trayMat);
    addBox(g, 0.42, 0.02, 0.3, 0.66, 0.995, 0.35, new THREE.MeshStandardMaterial({ color: 0x6b1a1e, roughness: 0.4 }));
    const spareHeart = buildHeart();
    spareHeart.position.set(0.58, 1.03, 0.32); spareHeart.scale.setScalar(0.9);
    const spareLung = buildLung(-1);
    spareLung.position.set(0.74, 1.03, 0.4); spareLung.scale.setScalar(0.9);
    for (const sp of [spareHeart, spareLung]) {
      sp.traverse((o) => { if (o.isMesh) { o.userData.surg = { kind: 'spare' }; surgery.pickables.push(o); } });
      g.add(sp);
    }
    surgery.tray = { heart: spareHeart, lungL: spareLung };

    // feridas iniciais (a central so existe apos cortar)
    const woundDefs = [
      { id: 'head', pos: [0, 1.3, -0.54], rx: 0.075, rz: 0.055, bleed: 0.014 },
      { id: 'leg', pos: [0.16, 1.07, 0.66], rx: 0.06, rz: 0.1, bleed: 0.016 },
    ];
    for (const wd of woundDefs) {
      const wound = makeWound(wd.id, wd.pos, wd.rx, wd.rz, wd.bleed);
      wound.mesh.visible = false;
      wound.closed = true;
      surgery.wounds.push(wound);
    }

    // ferramentas na cena
    surgery.toolRoot = new THREE.Group();
    surgery.toolRoot.visible = false;
    camera.add(surgery.toolRoot);
    for (const t of TOOLS) surgery.toolVMs[t.id] = buildToolVM(t.id);
    surgery.toolRoot.add(surgery.toolVMs[surgery.tool]);

    g.visible = false;
  }

  // ------------------------------------------------------------
  // Feridas / sutura
  // ------------------------------------------------------------
  function makeWound(id, pos, rx, rz, bleed) {
    const mesh = new THREE.Mesh(
      new THREE.CircleGeometry(1, 20),
      new THREE.MeshStandardMaterial({ color: 0x8a1018, roughness: 0.3, transparent: true, opacity: 0.95, side: THREE.DoubleSide, emissive: 0x2a0205, emissiveIntensity: 0.4 })
    );
    mesh.scale.set(rx, rz, 1);
    mesh.rotation.x = -Math.PI / 2;
    mesh.position.set(pos[0], pos[1], pos[2]);
    const stitches = new THREE.Group();
    mesh.add(stitches);
    surgery.patient.add(mesh);
    const wound = {
      id, mesh, stitches, progress: 0, closed: false, bleed,
      rx, rz, stitchCount: 0,
    };
    mesh.userData.surg = { kind: 'wound', woundId: id };
    surgery.pickables.push(mesh);
    return wound;
  }

  function woundById(id) { return surgery.wounds.find((w) => w.id === id) || null; }

  function addStitch(wound) {
    if (wound.stitchCount > 12) return;
    const s = new THREE.Mesh(
      new THREE.BoxGeometry(0.008, 0.002, 0.032),
      new THREE.MeshStandardMaterial({ color: 0xe8e2d0, roughness: 0.8 })
    );
    const t = wound.stitchCount / 12;
    s.position.set(Math.cos(t * 18) * 0.7, Math.sin(t * 18) * 0.7, 0.002);
    s.rotation.z = t * 18;
    wound.stitches.add(s);
    wound.stitchCount++;
  }

  // ------------------------------------------------------------
  // Ações da cirurgia
  // ------------------------------------------------------------
  function openTorso() {
    if (surgery.open) return;
    surgery.open = true;
    surgery.organGroup.visible = true;
    surgery.flapTarget = 1;
    Sfx.impact('flesh', 1.2);
    Sfx.shot('slice');
    bloodParticles.burst(new THREE.Vector3(0, 1.2, 0), UP, 1.1, { count: 26, spread: 0.9 });
    if (floorBlood) { floorBlood.splat(new THREE.Vector3(0, 0.02, 0.3), 0.5, 0.9); floorBlood.puddle(new THREE.Vector3(0, 0.02, 0.2), 0.8); }
    const central = makeWound('central', [0.2, 1.215, 0.26], 0.12, 0.07, 0.03);
    surgery.wounds.push(central);
    toast('CAVIDADE ABERTA', true);
    shake(0.35);
    hitstop(0.05);
  }

  function cutHead() {
    if (surgery.headCut) return;
    surgery.headCut = true;
    surgery.bones.skull.visible = true;
    surgery.bones.jaw.visible = true;
    const w = woundById('head');
    if (w) { w.mesh.visible = true; w.closed = false; }
    bloodParticles.burst(new THREE.Vector3(0, 1.22, -0.54), UP, 1.6, { count: 40, spread: 0.6 });
    Sfx.impact('bone', 1);
    toast('CRÂNIO EXPOSTO', true);
    addBloodStat(0.4);
  }

  function cutLeg() {
    if (surgery.legCut) return;
    surgery.legCut = true;
    surgery.bones.femur.visible = true;
    const w = woundById('leg');
    if (w) { w.mesh.visible = true; w.closed = false; }
    bloodParticles.burst(new THREE.Vector3(0.16, 1.08, 0.62), UP, 1.4, { count: 36, spread: 0.6 });
    Sfx.impact('bone', 0.8);
    toast('FÊMUR EXPOSTO', true);
  }

  function removeOrgan(org) {
    if (!org.attached) return;
    org.attached = false;
    org.group.visible = false;
    const p = new THREE.Vector3();
    org.group.getWorldPosition(p);
    const debrisMesh = org.group.clone(true);
    debrisMesh.position.copy(p);
    debrisMesh.visible = true;
    debrisMesh.traverse((o) => {
      if (o.isMesh) {
        o.userData.surg = { kind: 'organLoose', organId: org.id };
        surgery.pickables.push(o);
      }
    });
    surgery.organGroup.add(debrisMesh);
    org.looseMesh = debrisMesh;
    bloodParticles.burst(p, UP, 1.8, { count: 40, spread: 0.7 });
    Sfx.impact('flesh', 1.2);
    Sfx.scream(org.id === 'heart' ? 'pain' : 'pain', 1.1);
    if (org.id === 'heart') { toast('CORAÇÃO REMOVIDO!', true); shake(0.6); }
    else toast(org.label.toUpperCase() + ' REMOVIDO', true);
    addBloodStat(0.6);
  }

  function reinsertOrgan(orgId, looseGroup) {
    const org = surgery.organs.find((o) => o.id === orgId);
    if (!org) return;
    if (org.attached) {
      // troca: o antigo sai
      removeOrgan(org);
    }
    org.attached = true;
    org.group.visible = true;
    if (looseGroup) {
      if (org.looseMesh) { surgery.organGroup.remove(org.looseMesh); }
      org.looseMesh = null;
      const idx = surgery.pickables.indexOf(looseGroup);
    }
    toast(org.label.toUpperCase() + ' TRANSPLANTADO', false);
    Sfx.impact('flesh', 1);
    bloodParticles.burst(new THREE.Vector3(0, 1.15, 0), UP, 0.8, { count: 20, spread: 0.5 });
  }

  function cutRib(rib) {
    if (!rib.visible) return;
    rib.visible = false;
    bloodParticles.burst(rib.position.clone().add(new THREE.Vector3(0, 1.2, 0)), UP, 1.2, { count: 30, spread: 0.5 });
    spawnBoneShard(rib.position.clone().add(new THREE.Vector3(0, 1.24, 0)), UP);
    Sfx.impact('bone', 1);
    addBloodStat(0.35);
    const w = woundById('central');
    if (w) w.bleed += 0.008;
    toast('COSTELA SERRADA', true);
  }

  function surgeryTargets() {
    const inScene = (o) => {
      let p = o;
      while (p) { if (p === surgery.setGroup) return true; p = p.parent; }
      return false;
    };
    return surgery.pickables.filter(inScene);
  }

  function aimSurgery() {
    const origin = camera.getWorldPosition(new THREE.Vector3());
    const dir = camera.getWorldDirection(new THREE.Vector3());
    ray.set(origin, dir);
    ray.far = 6;
    const hits = ray.intersectObjects(surgeryTargets(), true);
    for (const h of hits) {
      let o = h.object;
      while (o) {
        if (o.userData.surg) return { ...o.userData.surg, point: h.point, object: o };
        o = o.parent;
      }
    }
    return null;
  }

  function selectTool(i) {
    const t = TOOLS[clamp(i, 0, TOOLS.length - 1)];
    surgery.tool = t.id;
    for (const el of $$('.tool')) el.classList.toggle('selected', el.dataset.tool === t.id);
    if (surgery.toolRoot) {
      surgery.toolRoot.clear();
      surgery.toolRoot.add(surgery.toolVMs[t.id]);
    }
    Sfx.shot('click');
  }

  function surgeryClick() {
    if (!surgery.vitals.alive) return;
    const aim = aimSurgery();
    if (!aim) return;
    const tool = surgery.tool;

    if (tool === 'scalpel') {
      if (aim.kind === 'wound' || aim.kind === 'organ' || aim.kind === 'rib') return;
      if (aim.kind === 'skull') { cutHead(); return; }
      if (aim.kind === 'femur') { cutLeg(); return; }
      openTorso();
      if (surgery.open) {
        bloodParticles.burst(aim.point, UP, 1.4, { count: 30, spread: 0.6 });
        Sfx.impact('flesh', 0.9);
      }
    } else if (tool === 'forceps') {
      if (aim.kind === 'organ') {
        const org = surgery.organs.find((o) => o.id === aim.organId);
        if (org) removeOrgan(org);
      } else if (aim.kind === 'organLoose') {
        reinsertOrgan(aim.organId, aim.object);
      } else if (aim.kind === 'spare') {
        toast('USE A PINÇA NO ÓRGÃO DA BANDEJA', false);
      } else if (aim.kind === 'ribShard') {
        aim.object.visible = false;
        spawnBoneShard(aim.point, UP);
        Sfx.impact('bone', 0.8);
      }
    } else if (tool === 'needle') {
      // a costura acontece no update (segurar)
    } else if (tool === 'saw') {
      if (aim.kind === 'rib') {
        cutRib(surgery.bones.ribs[aim.ribIndex]);
      } else if (aim.kind === 'femur') {
        surgery.bones.femur.visible = false;
        bloodParticles.burst(aim.point, UP, 1.8, { count: 40, spread: 0.6 });
        spawnBoneShard(aim.point, UP);
        Sfx.impact('bone', 1.2);
        const w = woundById('leg');
        if (w) w.bleed += 0.02;
        toast('FÊMUR SERRADO', true);
      } else if (aim.kind === 'skull') {
        bloodParticles.burst(aim.point, UP, 1.2, { count: 26, spread: 0.5 });
        Sfx.impact('bone', 1);
        toast('CRÂNIO ABERTO', true);
        const brain = buildBrain();
        brain.position.set(0, 1.19, -0.56);
        brain.scale.setScalar(0.8);
        surgery.patient.add(brain);
      }
    } else if (tool === 'retractor') {
      if (surgery.open) {
        surgery.flapTarget = 1.25;
        toast('CAVIDADE ESCANCARADA', false);
        Sfx.impact('flesh', 0.6);
      } else {
        openTorso();
      }
    }
  }

  // ------------------------------------------------------------
  // Entrar / sair
  // ------------------------------------------------------------
  function enterSurgery() {
    if (state.mode !== 'play') return;
    buildSurgerySet();
    resetSurgeryPatient();
    state.mode = 'surgery';
    surgery.active = true;
    surgery.setGroup.visible = true;
    targetsGroup.visible = false;
    $('#surgery-hud').classList.remove('hidden');
    $('#hud').classList.add('hidden');
    weaponRoot.visible = false;
    if (surgery.toolRoot) surgery.toolRoot.visible = true;
    $('#pause').classList.add('hidden');

    camera.position.copy(surgery.camPos);
    camera.lookAt(0, 1.08, -0.05);
    surgery.baseYaw = camera.rotation.y;
    surgery.basePitch = camera.rotation.x;
    surgery.yawOff = 0; surgery.pitchOff = 0;
    selectTool(TOOLS.findIndex((t) => t.id === surgery.tool));
    updateVitalsHUD();
    Sfx.shot('click');
    toast('MODO CIRURGIA');
  }

  function exitSurgery() {
    if (state.mode !== 'surgery') return;
    state.mode = 'play';
    surgery.active = false;
    if (surgery.setGroup) surgery.setGroup.visible = false;
    if (surgery.toolRoot) surgery.toolRoot.visible = false;
    targetsGroup.visible = true;
    $('#surgery-hud').classList.add('hidden');
    $('#hud').classList.remove('hidden');
    player.yaw = 0; player.pitch = -0.06;
    selectWeapon(state.weapon);
    toast('DE VOLTA À ARENA');
  }

  function resetSurgeryPatient() {
    surgery.open = false;
    surgery.headCut = false;
    surgery.legCut = false;
    surgery.flapTarget = 0;
    surgery.flapT = 0;
    if (surgery.flapPivot) surgery.flapPivot.rotation.z = 0;
    if (surgery.organGroup) surgery.organGroup.visible = false;
    for (const o of surgery.organs) {
      o.attached = true;
      o.group.visible = true;
      if (o.looseMesh) { surgery.organGroup.remove(o.looseMesh); o.looseMesh = null; }
    }
    for (const w of surgery.wounds) {
      w.progress = 0; w.closed = true; w.stitchCount = 0;
      while (w.stitches.children.length) w.stitches.remove(w.stitches.children[0]);
      w.mesh.visible = false;
    }
    // ferida central é recriada a cada abertura do tronco
    for (let i = surgery.wounds.length - 1; i >= 0; i--) {
      if (surgery.wounds[i].id === 'central') {
        if (surgery.wounds[i].mesh.parent) surgery.wounds[i].mesh.parent.remove(surgery.wounds[i].mesh);
        surgery.wounds.splice(i, 1);
      }
    }
    if (surgery.bones.skull) surgery.bones.skull.visible = false;
    if (surgery.bones.jaw) surgery.bones.jaw.visible = false;
    if (surgery.bones.femur) surgery.bones.femur.visible = false;
    for (const r of surgery.bones.ribs) r.visible = true;
    surgery.vitals = { bpm: 82, bp: 118, o2: 98, blood: 5.0, alive: true, deadT: 0 };
    surgery.sutureWound = null;
    updateVitalsHUD();
  }

  // ------------------------------------------------------------
  // Update da cirurgia (animações, sinais vitais, sutura)
  // ------------------------------------------------------------
  function updateSurgery(dt) {
    if (state.mode !== 'surgery') return;
    const t = state.time;
    const v = surgery.vitals;

    // flap abrindo (animacao suave)
    surgery.flapT = damp(surgery.flapT, surgery.flapTarget, 4, dt);
    if (surgery.flapPivot) surgery.flapPivot.rotation.z = -surgery.flapT * 1.9;

    // animacoes dos orgaos (somente com o tronco aberto)
    if (surgery.open) {
      for (const o of surgery.organs) {
        if (!o.attached) continue;
        const gr = o.group;
        if (o.id === 'heart') {
          const pulse = 1 + Math.sin(t * (v.bpm / 60) * TAU) * 0.055;
          gr.scale.setScalar(1.15 * pulse);
        } else if (o.id === 'lungL' || o.id === 'lungR') {
          const br = 1 + Math.sin(t * 1.6) * 0.06;
          gr.scale.set(1.15 * br, 1.15 * br * 1.02, 1.15 * br);
        } else if (o.id === 'intestines') {
          gr.rotation.y = Math.sin(t * 1.3) * 0.05;
          gr.position.y = 1.12 + Math.sin(t * 2.1) * 0.004;
        }
      }
      // LOD: detalhes só quando perto
      const camDist = camera.position.distanceTo(new THREE.Vector3(0, 1.1, 0));
      for (const o of surgery.organs) {
        if (!o.group.userData.detail) continue;
        const show = camDist < 3.2;
        for (const d of o.group.userData.detail) d.visible = show;
      }
    }

    // sangramento e sinais vitais
    if (v.alive) {
      let bleed = 0;
      for (const w of surgery.wounds) if (!w.closed && w.mesh.visible) bleed += w.bleed;
      for (const o of surgery.organs) {
        if (o.attached) continue;
        if (o.id === 'heart') bleed += 0.25;
        else if (o.id === 'liver') bleed += 0.04;
        else if (o.id === 'intestines') bleed += 0.025;
        else bleed += 0.012;
      }
      v.blood = clamp(v.blood - bleed * dt, 0, 5);
      const heartOut = surgery.organs.find((o) => o.id === 'heart' && !o.attached);
      const lungsOut = surgery.organs.filter((o) => (o.id === 'lungL' || o.id === 'lungR') && !o.attached).length;
      const targetBpm = heartOut ? 0 : 78 + (5 - v.blood) * 16;
      v.bpm = damp(v.bpm, targetBpm, heartOut ? 0.8 : 1.5, dt);
      v.bp = clamp(118 * (v.blood / 5), 12, 140);
      const targetO2 = 98 - lungsOut * 30 - (v.blood < 2 ? 30 : 0);
      v.o2 = damp(v.o2, Math.max(0, targetO2), 1.2, dt);
      if (v.blood <= 0.15 || v.o2 <= 4 || (heartOut && v.blood < 0.8 && v.bpm < 20)) {
        surgeryDie();
      }
    }

    // sutura (segurar o clique com a agulha)
    if (surgery.tool === 'needle') {
      const aim = aimSurgery();
      const aimedWound = aim && aim.kind === 'wound' ? woundById(aim.woundId) : null;
      if (triggerHeld) {
        if (aimedWound && !aimedWound.closed) {
          surgery.sutureWound = aimedWound;
          aimedWound.progress = clamp(aimedWound.progress + dt * 0.5, 0, 1);
          if (Math.floor(aimedWound.progress * 14) > aimedWound.stitchCount) {
            addStitch(aimedWound);
            Sfx.stitch();
          }
          if (aimedWound.progress >= 1) {
            aimedWound.closed = true;
            aimedWound.bleed = 0;
            Sfx.impact('flesh', 0.5);
            toast('FERIDA SUTURADA', false);
          }
        } else if (surgery.sutureWound && !surgery.sutureWound.closed) {
          // costurou fora: puxa o fio e sangra mais
          const w = surgery.sutureWound;
          w.progress = clamp(w.progress - dt * 0.35, 0, 1);
          w.bleed += dt * 0.01;
          if (chance(dt * 4)) {
            bloodParticles.burst(new THREE.Vector3(0, 1.22, 0.2), UP, 0.4, { count: 6, spread: 0.5 });
            Sfx.impact('flesh', 0.3);
          }
        }
      }
    }

    // HUD de sutura
    const sw = surgery.sutureWound;
    if (sw && !sw.closed && surgery.tool === 'needle') {
      $('#suture').classList.remove('hidden');
      $('#suture-fill').style.width = (sw.progress * 100).toFixed(1) + '%';
      $('#suture-pct').textContent = Math.round(sw.progress * 100) + '%';
    } else {
      $('#suture').classList.add('hidden');
    }

    // prompt de mira
    const aim = aimSurgery();
    surgery.promptTarget = aim;
    updateSurgeryPrompt(aim);

    // viewmodel da ferramenta
    const vm = surgery.toolVMs[surgery.tool];
    if (vm) {
      vm.position.x = 0.3 + Math.sin(t * 1.4) * 0.006;
      vm.position.y = -0.25 + Math.cos(t * 1.7) * 0.005;
      vm.rotation.z = 0.08 + Math.sin(t * 1.1) * 0.02;
    }

    updateVitalsHUD();
  }

  function updateSurgeryPrompt(aim) {
    const el = $('#surgery-prompt');
    if (!el) return;
    let text = '';
    if (aim) {
      const tool = surgery.tool;
      if (tool === 'scalpel') {
        if (aim.kind === 'skull') text = 'Bisturi · cortar cabeça';
        else if (aim.kind === 'femur') text = 'Bisturi · cortar perna';
        else if (!surgery.open) text = 'Bisturi · abrir o tronco';
        else text = 'Bisturi · cortar';
      } else if (tool === 'forceps') {
        if (aim.kind === 'organ') text = 'Pinça · puxar órgão';
        else if (aim.kind === 'organLoose') text = 'Pinça · transplantar de volta';
        else if (aim.kind === 'ribShard') text = 'Pinça · reposicionar osso';
      } else if (tool === 'needle') {
        if (aim.kind === 'wound') text = 'Agulha · segure para costurar';
      } else if (tool === 'saw') {
        if (aim.kind === 'rib') text = 'Serra · cortar costela';
        else if (aim.kind === 'femur') text = 'Serra · cortar fêmur';
        else if (aim.kind === 'skull') text = 'Serra · abrir crânio';
      } else if (tool === 'retractor') {
        text = surgery.open ? 'Afastador · escancarar' : 'Afastador · abrir o tronco';
      }
    }
    el.textContent = text;
    el.classList.toggle('show', !!text);
  }

  function surgeryDie() {
    const v = surgery.vitals;
    if (!v.alive) return;
    v.alive = false;
    v.bpm = 0; v.bp = 0; v.o2 = 0; v.blood = 0;
    toast('ÓBITO', true);
    Sfx.scream('rattle', 1.3);
    bloodParticles.burst(new THREE.Vector3(0, 1.15, 0), UP, 2.6, { count: 70, spread: 1.1 });
    for (let i = 0; i < 5; i++) spawnOrgan(new THREE.Vector3(0, 1.2, 0), new THREE.Vector3(rand(-1, 1), 1, rand(-1, 1)), pick(['heart', 'liver', 'intestine', 'brain']));
    $('#vit-status').textContent = 'ÓBITO';
    $('#vit-status').classList.add('dead');
  }

  function updateVitalsHUD() {
    const v = surgery.vitals;
    $('#vit-bpm').textContent = Math.round(v.bpm);
    $('#vit-bp').textContent = Math.round(v.bp);
    $('#vit-o2').textContent = Math.round(v.o2);
    $('#vit-blood').textContent = v.blood.toFixed(1);
    $('#bar-bpm').style.width = clamp(v.bpm / 160 * 100, 0, 100) + '%';
    $('#bar-bp').style.width = clamp(v.bp / 160 * 100, 0, 100) + '%';
    $('#bar-o2').style.width = clamp(v.o2, 0, 100) + '%';
    $('#bar-blood').style.width = clamp(v.blood / 5 * 100, 0, 100) + '%';
    const st = $('#vit-status');
    if (v.alive) {
      st.textContent = v.blood < 2 ? 'CRÍTICO' : v.o2 < 85 ? 'INSTÁVEL' : 'ESTÁVEL';
      st.classList.toggle('dead', v.blood < 2);
    }
  }

  // ============================================================
  // MAPA ATUAL / RESET
  // ============================================================
  let mapGroup = null;
  let mapLightsGroup = null;

  function loadMap(id) {
    const def = MAPS[id] || MAPS.room;
    state.mapId = def.id;
    if (mapGroup) scene.remove(mapGroup);
    if (mapLightsGroup) scene.remove(mapLightsGroup);
    mapGroup = new THREE.Group();
    mapColliders = [];
    buildMapGeometry(def, mapGroup, { colliders: mapColliders });
    scene.add(mapGroup);
    mapLightsGroup = buildMapLights(def);
    scene.add(mapLightsGroup);
    scene.background = new THREE.Color(def.sky);
    scene.fog = def.fog ? new THREE.Fog(def.fog.color, def.fog.near, def.fog.far) : null;

    createBloodSurfaces(def);

    player.pos.set(0, 0, Math.min(def.half - 2.5, 10));
    player.yaw = 0;
    player.pitch = -0.08;

    clearMannequins();
    clearDebris();
    for (const d of def.dummies) spawnMannequin({ x: d.x, z: d.z, type: d.type, ry: d.ry || 0 });

    updateMenuSelection();
  }

  function resetArena() {
    clearMannequins();
    clearDebris();
    for (let i = projectiles.length - 1; i >= 0; i--) {
      scene.remove(projectiles[i].mesh);
      projectiles[i].mesh.geometry.dispose();
      projectiles[i].mesh.material.dispose();
      projectiles.splice(i, 1);
    }
    for (const w of WEAPONS) if (w.kind !== 'melee') ammo[w.id] = w.mag;
    state.stats = { blood: 0, limbs: 0, heads: 0 };
    state.hitstop = 0;
    clearBloodSurfaces();
    const def = MAPS[state.mapId];
    for (const d of def.dummies) spawnMannequin({ x: d.x, z: d.z, type: d.type, ry: d.ry || 0 });
    player.hp = 100;
    player.pos.set(0, 0, Math.min(def.half - 2.5, 10));
    updateStatsHUD();
    updateWeaponHUD();
    toast('ARENA REINICIADA');
  }

  // ============================================================
  // HUD
  // ============================================================
  let toastTimer = 0;
  function toast(text, gore = false) {
    const el = $('#toast');
    if (!el) return;
    el.textContent = text;
    el.classList.remove('show');
    void el.offsetWidth;
    el.classList.add('show');
    el.classList.toggle('gore', !!gore);
  }

  function updateStatsHUD() {
    const b = $('#stat-blood');
    if (!b) return;
    b.textContent = state.stats.blood.toFixed(1) + ' L';
    $('#stat-limbs').textContent = state.stats.limbs + (state.stats.limbs === 1 ? ' membro' : ' membros');
    $('#stat-heads').textContent = state.stats.heads + ' headshots';
    $('#stat-dummies').textContent = mannequins.length + ' alvos';
  }

  function updateHurtUI() {
    const el = $('#hurt-flash');
    if (!el) return;
    el.classList.toggle('show', state.hurt > 0.55);
  }

  let fpsAcc = 0, fpsFrames = 0;
  function updateFPS(dt) {
    fpsAcc += dt; fpsFrames++;
    if (fpsAcc >= 0.4) {
      state.fps = Math.round(fpsFrames / fpsAcc);
      const el = $('#fps');
      if (el) el.textContent = state.fps + ' FPS';
      fpsAcc = 0; fpsFrames = 0;
    }
  }

  // ============================================================
  // MENU / PAUSA
  // ============================================================
  const thumbs = {};

  function renderThumbnails() {
    if (debug.nothumbs) return;
    let tr;
    try {
      tr = new THREE.WebGLRenderer({ antialias: true, preserveDrawingBuffer: true });
      tr.setSize(320, 180);
      tr.outputEncoding = THREE.sRGBEncoding;
      tr.toneMapping = THREE.ACESFilmicToneMapping;
    } catch (e) {
      return;
    }
    for (const def of MAP_LIST) {
      try {
        const ts = new THREE.Scene();
        ts.background = new THREE.Color(def.sky);
        if (def.fog) ts.fog = new THREE.Fog(def.fog.color, def.fog.near, def.fog.far);
        const cam = new THREE.PerspectiveCamera(55, 16 / 9, 0.1, 400);
        cam.position.set(...def.thumb.pos);
        cam.lookAt(...def.thumb.look);
        const tg = new THREE.Group();
        buildMapGeometry(def, tg, { colliders: [] });
        ts.add(tg);
        ts.add(buildMapLights(def));
        tr.render(ts, cam);
        thumbs[def.id] = tr.domElement.toDataURL('image/jpeg', 0.82);
      } catch (e) { /* miniatura opcional */ }
    }
    tr.dispose();
  }

  function buildMenuCards() {
    const mapGrid = $('#map-grid');
    if (!mapGrid) return;
    mapGrid.innerHTML = '';
    for (const def of MAP_LIST) {
      const btn = document.createElement('button');
      btn.className = 'map-card';
      btn.dataset.map = def.id;
      btn.innerHTML = `<img alt="${def.name}" src="${thumbs[def.id] || ''}"><div class="map-info"><strong>${def.name}</strong><small>${def.dummies.length} alvos · ${def.theme}</small></div>`;
      btn.addEventListener('click', () => {
        loadMap(def.id);
        Sfx.shot('click');
      });
      mapGrid.appendChild(btn);
    }

    const wg = $('#weapon-grid');
    if (!wg) return;
    wg.innerHTML = '';
    for (const w of WEAPONS) {
      const btn = document.createElement('button');
      btn.className = 'weapon-card';
      btn.dataset.weapon = w.id;
      const power = w.kind === 'melee' ? (w.dmg / 5) : (w.dmg * (w.pellets || 1) / 8);
      const bars = Math.round(clamp(power, 0.15, 1) * 5);
      btn.innerHTML = `<strong>${w.name}</strong><small>${w.cat}${w.kind === 'melee' ? ' · corte' : ' · ' + w.mag + ' tiros'}</small><div class="mini-stats">${[1, 2, 3, 4, 5].map((i) => `<i class="${i <= bars ? 'on' : ''}"></i>`).join('')}</div>`;
      btn.addEventListener('click', () => {
        selectWeapon(WEAPONS.indexOf(w));
        updateMenuSelection();
        Sfx.shot('click');
      });
      wg.appendChild(btn);
    }
  }

  function updateMenuSelection() {
    const def = MAPS[state.mapId];
    if (!def) return;
    $$('.map-card').forEach((el) => el.classList.toggle('selected', el.dataset.map === state.mapId));
    $$('.weapon-card').forEach((el) => el.classList.toggle('selected', WEAPONS[state.weapon] && el.dataset.weapon === WEAPONS[state.weapon].id));
    const p = $('#play-map-name');
    if (p) p.textContent = def.name;
    const tag = $('#menu-map-tag');
    if (tag) tag.textContent = def.name;
    const prev = $('#menu-preview');
    if (prev) {
      prev.dataset.label = def.name;
      prev.style.backgroundImage = thumbs[def.id] ? `url(${thumbs[def.id]})` : 'none';
    }
  }

  function togglePanel(id) {
    const el = $('#' + id);
    if (!el) return;
    const wasOpen = !el.classList.contains('hidden');
    for (const p of ['panel-maps', 'panel-weapons', 'panel-sound']) {
      const q = $('#' + p);
      if (q) q.classList.add('hidden');
    }
    if (!wasOpen) el.classList.remove('hidden');
  }

  function updateSoundButtons() {
    const label = state.muted ? 'Som: mudo' : 'Som: ligado';
    for (const id of ['btn-sound', 'btn-pause-sound']) {
      const el = $('#' + id);
      if (el) el.textContent = label;
    }
    const mute = $('#btn-mute');
    if (mute) mute.textContent = state.muted ? 'Ativar som' : 'Mudo';
  }

  function toggleMute() {
    state.muted = Sfx.toggleMute();
    updateSoundButtons();
    try { localStorage.setItem('opengore-mute', state.muted ? '1' : '0'); } catch (e) {}
  }

  function startGame() {
    Sfx.init();
    Sfx.resume();
    startAmbient(MAPS[state.mapId].theme);
    state.mode = 'play';
    $('#menu').classList.add('hidden');
    $('#pause').classList.add('hidden');
    $('#hud').classList.remove('hidden');
    resetArena();
    selectWeapon(state.weapon);
    updateMenuSelection();
    requestLock();
  }

  function showPause() {
    if (state.mode !== 'play') return;
    $('#pause').classList.remove('hidden');
    $('#hud').classList.add('hidden');
  }

  function hidePause() {
    $('#pause').classList.add('hidden');
    if (state.mode === 'play') $('#hud').classList.remove('hidden');
  }

  function toMenu() {
    state.mode = 'menu';
    if (document.exitPointerLock) document.exitPointerLock();
    $('#pause').classList.add('hidden');
    $('#hud').classList.add('hidden');
    $('#surgery-hud').classList.add('hidden');
    $('#menu').classList.remove('hidden');
    if (surgery.active) exitSurgery();
    surgery.active = false;
    if (surgery.setGroup) surgery.setGroup.visible = false;
    targetsGroup.visible = true;
    stopAmbient();
    startMenuPad();
  }

  function bindUI() {
    $('#btn-play').addEventListener('click', startGame);
    $('#btn-maps').addEventListener('click', () => togglePanel('panel-maps'));
    $('#btn-weapons').addEventListener('click', () => togglePanel('panel-weapons'));
    $('#btn-sound').addEventListener('click', () => togglePanel('panel-sound'));
    $$('.close-panel').forEach((b) => b.addEventListener('click', () => {
      for (const p of ['panel-maps', 'panel-weapons', 'panel-sound']) {
        const q = $('#' + p);
        if (q) q.classList.add('hidden');
      }
    }));
    $('#btn-mute').addEventListener('click', toggleMute);
    $('#volume').addEventListener('input', (e) => {
      state.volume = parseFloat(e.target.value);
      Sfx.setVolume(state.volume);
    });
    $('#vol-sfx').addEventListener('input', (e) => { Sfx.cat.sfx = parseFloat(e.target.value); });
    $('#vol-voice').addEventListener('input', (e) => { Sfx.cat.voice = parseFloat(e.target.value); });
    $('#vol-amb').addEventListener('input', (e) => { Sfx.cat.ambient = parseFloat(e.target.value); });
    $('#btn-resume').addEventListener('click', () => { hidePause(); requestLock(); });
    $('#btn-restart').addEventListener('click', () => { resetArena(); hidePause(); requestLock(); });
    $('#btn-pause-map').addEventListener('click', () => { toMenu(); togglePanel('panel-maps'); });
    $('#btn-pause-sound').addEventListener('click', toggleMute);
    $('#btn-surgery-help').addEventListener('click', () => $('#surgery-help-body').classList.toggle('hidden'));

    // barra de ferramentas da cirurgia
    const bar = $('#tool-bar');
    bar.innerHTML = '';
    TOOLS.forEach((t, i) => {
      const b = document.createElement('button');
      b.className = 'tool';
      b.dataset.tool = t.id;
      b.innerHTML = `<kbd>${i + 1}</kbd><strong>${t.name}</strong>${t.desc}`;
      b.addEventListener('click', () => selectTool(i));
      bar.appendChild(b);
    });

    // som persistido
    try {
      if (localStorage.getItem('opengore-mute') === '1') { state.muted = true; Sfx.muted = true; }
    } catch (e) {}
    updateSoundButtons();
  }

  // ============================================================
  // POEIRA NO AR
  // ============================================================
  let dust = null;
  const dustSeeds = [];
  function buildDust() {
    const n = 160;
    const positions = new Float32Array(n * 3);
    for (let i = 0; i < n; i++) {
      dustSeeds.push({
        x: rand(-22, 22), y: rand(0.3, 6), z: rand(-22, 22),
        p: rand(0, 10), s: rand(0.2, 0.8), r: rand(0.4, 1.2),
      });
    }
    const geo = new THREE.BufferGeometry();
    geo.setAttribute('position', new THREE.BufferAttribute(positions, 3).setUsage(THREE.DynamicDrawUsage));
    const dot = makeTexture('dust', 32, 32, (g, w, h) => {
      const gr = g.createRadialGradient(w / 2, h / 2, 0, w / 2, h / 2, w / 2);
      gr.addColorStop(0, 'rgba(255,255,255,.9)');
      gr.addColorStop(1, 'rgba(255,255,255,0)');
      g.fillStyle = gr; g.fillRect(0, 0, w, h);
    });
    const mat = new THREE.PointsMaterial({ size: 0.05, map: dot, transparent: true, opacity: 0.3, depthWrite: false, color: 0xfff1d8 });
    dust = new THREE.Points(geo, mat);
    dust.frustumCulled = false;
    scene.add(dust);
  }

  function updateDust(dt) {
    if (!dust) return;
    const half = (MAPS[state.mapId] || MAPS.room).half;
    const arr = dust.geometry.attributes.position.array;
    for (let i = 0; i < dustSeeds.length; i++) {
      const d = dustSeeds[i];
      d.p += dt * d.s;
      arr[i * 3] = clamp(Math.sin(d.p * 0.4 + d.x) * 2 + d.x, -half + 0.5, half - 0.5);
      arr[i * 3 + 1] = d.y + Math.sin(d.p * 0.7 + d.z) * 0.35;
      arr[i * 3 + 2] = clamp(Math.cos(d.p * 0.33 + d.z) * 2 + d.z, -half + 0.5, half - 0.5);
    }
    dust.geometry.attributes.position.needsUpdate = true;
  }

  // ============================================================
  // AMBIENTE SONORO / PAD DO MENU
  // ============================================================
  function startAmbient(theme) {
    Sfx.init();
    if (!Sfx.ctx) return;
    stopAmbient();
    const ctx = Sfx.ctx;
    const g = ctx.createGain();
    g.gain.value = 0.0;
    g.connect(Sfx.master);
    const src = ctx.createBufferSource();
    src.buffer = Sfx._noise;
    src.loop = true;
    const f = ctx.createBiquadFilter();
    f.type = 'lowpass';
    f.frequency.value = theme === 'desert' ? 620 : theme === 'city' || theme === 'alley' ? 420 : 260;
    f.Q.value = 0.6;
    src.connect(f); f.connect(g);
    const lfo = ctx.createOscillator();
    lfo.frequency.value = 0.08;
    const lg = ctx.createGain();
    lg.gain.value = 160;
    lfo.connect(lg); lg.connect(f.frequency);
    const osc = ctx.createOscillator();
    osc.type = 'sine';
    osc.frequency.value = theme === 'lab' ? 62 : 48;
    const og = ctx.createGain();
    og.gain.value = 0.012;
    osc.connect(og); og.connect(g);
    src.start(); lfo.start(); osc.start();
    g.gain.linearRampToValueAtTime(0.16, ctx.currentTime + 2.5);
    Sfx._amb = { src, lfo, osc, g };
  }

  function stopAmbient() {
    if (!Sfx._amb || !Sfx.ctx) return;
    try {
      const t = Sfx.ctx.currentTime;
      Sfx._amb.g.gain.cancelScheduledValues(t);
      Sfx._amb.g.gain.linearRampToValueAtTime(0, t + 0.4);
      Sfx._amb.src.stop(t + 0.5);
      Sfx._amb.lfo.stop(t + 0.5);
      Sfx._amb.osc.stop(t + 0.5);
    } catch (e) {}
    Sfx._amb = null;
  }

  function startMenuPad() {
    Sfx.init();
    if (!Sfx.ctx || Sfx._pad) return;
    const ctx = Sfx.ctx;
    const g = ctx.createGain();
    g.gain.value = 0;
    g.connect(Sfx.master);
    const oscs = [];
    for (const [f, type] of [[110, 'sine'], [164.8, 'sine'], [220, 'triangle'], [277.2, 'sine']]) {
      const o = ctx.createOscillator();
      o.type = type; o.frequency.value = f; o.detune.value = rand(-6, 6);
      const og = ctx.createGain(); og.gain.value = 0.035;
      o.connect(og); og.connect(g); o.start();
      oscs.push(o);
    }
    const lfo = ctx.createOscillator();
    lfo.frequency.value = 0.06;
    const lg = ctx.createGain(); lg.gain.value = 0.02;
    lfo.connect(lg); lg.connect(g.gain);
    lfo.start();
    g.gain.linearRampToValueAtTime(0.5, ctx.currentTime + 3);
    Sfx._pad = { g, oscs, lfo };
  }

  function stopMenuPad() {
    if (!Sfx._pad || !Sfx.ctx) return;
    try {
      const t = Sfx.ctx.currentTime;
      Sfx._pad.g.gain.cancelScheduledValues(t);
      Sfx._pad.g.gain.linearRampToValueAtTime(0, t + 0.5);
      for (const o of Sfx._pad.oscs) o.stop(t + 0.6);
      Sfx._pad.lfo.stop(t + 0.6);
    } catch (e) {}
    Sfx._pad = null;
  }

  // ============================================================
  // LOOP PRINCIPAL
  // ============================================================
  function animate() {
    requestAnimationFrame(animate);
    const rawDt = Math.min(clock.getDelta(), 0.05);
    let dt = rawDt;
    if (state.hitstop > 0) {
      state.hitstop -= rawDt;
      dt = rawDt * 0.15;
    }
    state.time += dt;

    if (state.mode === 'play') {
      updatePlayer(dt);
      updateWeapons(dt);
      updateMannequins(dt);
      updateProjectiles(dt);
      updateDebris(dt);
      animatePlayerBody(dt);
    } else if (state.mode === 'surgery') {
      updateSurgery(dt);
      updateDebris(dt);
    }

    bloodParticles.update(dt);
    flashes.update(dt);
    updateBloodSurfaces(dt);
    updateDust(dt);

    updateCamera(dt);
    state.shake = Math.max(0, state.shake - dt * 1.8);
    state.hurt = Math.max(0, state.hurt - dt * 1.2);
    // sangue do jogador: recupera devagar e escurece a visao quando baixo
    player.blood = Math.min(5, player.blood + dt * 0.03);
    updateBodyHUD(dt);
    state.goreEdge = Math.max(0, (state.goreEdge || 0) - dt * 0.9);
    const bloodEdges = $('#blood-edges');
    if (bloodEdges) bloodEdges.style.opacity = (state.goreEdge * 0.55).toFixed(2);

    updateHurtUI();
    updateFPS(rawDt);

    renderer.render(scene, camera);
  }

  // ============================================================
  // DEBUG / VALIDACAO HEADLESS
  // ============================================================
  function debugChop() {
    // manequim na frente da camera + cortes parciais
    const def = MAPS[state.mapId];
    const m = spawnMannequin({ x: 0, z: Math.max(1, player.pos.z - 4.2), type: 'normal' });
    if (!m) return;
    setTimeout(() => {
      m.root.updateMatrixWorld(true);
      const head = m.byId.head;
      const hp = head.mesh.getWorldPosition(new THREE.Vector3());
      m.slicePart(head, hp.clone().add(new THREE.Vector3(0, 0.16, 0.02)), new THREE.Vector3(0, 1, 0.2).normalize(), { cut: 1.4, dmg: 2.2 });
      m.slicePart(head, hp.clone().add(new THREE.Vector3(0, 0.06, 0.04)), new THREE.Vector3(0.2, 1, 0).normalize(), { cut: 1.4, dmg: 1.8 });
      const arm = m.byId.forearmL;
      const ap = arm.mesh.getWorldPosition(new THREE.Vector3());
      m.slicePart(arm, ap.clone().add(new THREE.Vector3(0, 0.02, 0)), new THREE.Vector3(0.4, -1, 0).normalize(), { cut: 1.3, dmg: 2 });
      m.stagger(new THREE.Vector3(1, 0, 0), 2);
      m.knockDown(new THREE.Vector3(0.4, 0, 1), true);
    }, 400);
  }

  function debugRagdoll() {
    const m = spawnMannequin({ x: 0, z: Math.max(1, player.pos.z - 4), type: 'normal' });
    if (!m) return;
    setTimeout(() => m.knockDown(new THREE.Vector3(0.4, 0, 1), true), 400);
  }

  function applyDebug() {
    if (debug.third) {
      state.camMode = 'tp';
    }
    if (debug.zombie) {
      spawnMannequin({ x: 2.2, z: Math.max(1, player.pos.z - 3.6), type: 'zombie' });
    }
    if (params.get('hurt') === '1') {
      player.blood = 2.1;
      player.damage = { head: 0.35, torso: 0.82, armL: 0.5, armR: 0.2, legL: 0.62, legR: 0.1 };
    }
    if (params.get('soldier') === '1') {
      spawnMannequin({ x: -2.2, z: Math.max(1, player.pos.z - 4.5), type: 'normal', look: 'soldier' });
    }
    if (params.get('saw') === '1') {
      selectWeapon(WEAPONS.findIndex((w) => w.id === 'chainsaw'));
      triggerHeld = true;
      setInterval(() => startSwing(), 260);
    }
    if (debug.surgery) {
      setTimeout(() => {
        enterSurgery();
        if (debug.open) {
          openTorso();
          setTimeout(() => {
            const w = woundById('central');
            if (w && debug.suture > 0) {
              w.progress = debug.suture;
              w.stitchCount = Math.floor(debug.suture * 14);
              for (let i = 0; i < w.stitchCount; i++) addStitch(w);
              surgery.sutureWound = w;
            }
            selectTool(2);
          }, 250);
        }
      }, 350);
    }
  }

  // ============================================================
  // BOOT
  // ============================================================
  function buildGrain() {
    const c = document.createElement('canvas');
    c.width = c.height = 128;
    const g = c.getContext('2d');
    const img = g.createImageData(128, 128);
    for (let i = 0; i < img.data.length; i += 4) {
      const v = Math.random() * 255;
      img.data[i] = img.data[i + 1] = img.data[i + 2] = v;
      img.data[i + 3] = 46;
    }
    g.putImageData(img, 0, 0);
    const el = $('#grain');
    if (el) el.style.backgroundImage = `url(${c.toDataURL()})`;
  }

  function boot() {
    buildMenuCards();
    renderThumbnails();
    // refaz os cards agora que as miniaturas existem
    buildMenuCards();
    buildDust();
    buildGrain();
    buildPlayerBody();
    selectWeapon(0);
    loadMap(state.mapId);
    bindUI();
    updateMenuSelection();
    const panel = params.get('panel');
    if (panel) setTimeout(() => togglePanel('panel-' + panel), 150);
    window.addEventListener('resize', () => {
      camera.aspect = innerWidth / innerHeight;
      camera.updateProjectionMatrix();
      renderer.setSize(innerWidth, innerHeight);
    });

    if (debug.auto) {
      startGame();
      applyDebug();
      if (debug.demo) setTimeout(() => { selectWeapon(2); fireWeapon(); }, 500);
      if (params.get('chop') === '1') debugChop();
      if (params.get('ragdoll') === '1') debugRagdoll();
    }

    // API de debug
    window.__gore = {
      state, surgery, mannequins, spawnMannequin, resetArena, enterSurgery, exitSurgery,
      openTorso, selectTool, selectWeapon, fireWeapon,
    };

    animate();
  }

  boot();

})();

