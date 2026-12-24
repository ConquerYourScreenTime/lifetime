// Today's army (handoff 160, Matthew 2026-12-22): one drawn soldier per soldier, in up to ten companies of 100, each under
// a banner with the player's own crest and color. Plain 2D canvas. Designer's source: Design/today army mock/march.js.
//
// The soldiers are drawn once into a picture ("still"); after the march only the ten banners move, from 60 ready-made cloth
// pictures, about 30 times a second. Nothing is drawn while Today is covered, scrolled away or in the background.
//   Army.place(slot)      puts the picture into the page (the page is rebuilt often; the picture is kept)
//   Army.empty()          the empty ridge, while soldiers are being counted
//   Army.march(n, on)     marches n soldiers in; on.start(), on.count(n), on.halt(last), on.done()
//   Army.stand(n)         n soldiers standing; a change in number fades quietly
//   Army.crest(id, art, cloth)   art() makes the crest picture; the cloth's two colors
window.Army = (() => {
  const W = 393, H = 470, S = 3, CW = 36, CH = 60, FRAMES = 60, TURN = Math.PI * 2, FADE = 900;
  const cl = x => Math.max(0, Math.min(1, x)), sm = x => (x = cl(x)) * x * (3 - 2 * x);
  const canvas = (w, h) => { const c = document.createElement('canvas'); c.width = Math.ceil(w); c.height = Math.ceil(h); return c; };
  const load = src => new Promise((ok, no) => { const i = new Image(); i.onload = () => ok(i); i.onerror = () => no(Error('picture')); i.src = src; });
  const calm = () => !!(window.matchMedia && matchMedia('(prefers-reduced-motion: reduce)').matches);

  // Where the companies stand, in the order they fill: front row from the middle out, second row, the last one at the back.
  const F = i => ({x:196.5 + i * 76, y:392 - Math.abs(i) * 2.5, k:1, rank:0}), M = i => ({x:196.5 + i * 74, y:350 - Math.abs(i) * 1.5, k:.8, rank:1});
  const POSTS = [F(0), F(-1), F(1), F(-2), F(2), M(-.5), M(.5), M(-1.5), M(1.5), {x:196.5, y:323, k:.64, rank:2}];
  const companies = n => POSTS.map((o, i) => ({...o, i, n:cl((n - i * 100) / 100) * 100,
    t0:.22 + o.rank * .2 + Math.abs(o.x - 196.5) / 76 * .05, d:1.5 - o.rank * .12})).filter(o => o.n > 0);
  const byDepth = l => l.slice().sort((a, b) => a.y - b.y || a.x - b.x);

  let el = null, cv = null, c = null, bg = null, em = null, cloth = ['#8f2434', '#561019'], crestId = '', crestArt = null, ready = null;
  let mode = '', count = 0, still = null, old = null, fadeAt = 0, men = null;   // men: the companies on the march, with their rows drawn
  let t = 0, last = 0, on = {}, begun = false, halted = 0, timer = 0, dead = false, flat = [], waves = [], shade = null;

  // One soldier. The random numbers come from the soldier's own company and row, so nobody else moves when one is lost.
  let sd = 1; const R = () => (sd = (sd * 16807) % 2147483647) / 2147483647;
  function man(c, x, y, r, wx, dye = cloth){
    const l = Math.exp(-(((wx - 196.5) / 155) ** 2)), far = 1 - r / 9, h = (13.2 - far * 2) * (1 + (R() - .5) * .1), w = 4.7 - far * .7, lean = (R() - .5) * 1.5, sl = h * (1.75 + R() * .34), sx = x + w * .6;
    let g = c.createLinearGradient(0, y - sl, 0, y - h * .4); g.addColorStop(0, `rgba(${196 + 40 * l | 0},${146 + 34 * l | 0},${84 + 26 * l | 0},.95)`); g.addColorStop(.55, 'rgba(120,84,48,.7)'); g.addColorStop(1, 'rgba(20,14,10,.5)');
    c.strokeStyle = g; c.lineWidth = .42; c.beginPath(); c.moveTo(sx, y - h * .2); c.lineTo(sx + lean, y - sl); c.stroke();
    c.fillStyle = `rgba(255,${206 + 16 * l | 0},${140 + 30 * l | 0},${.55 + .45 * R()})`; c.beginPath(); c.moveTo(sx + lean - .62, y - sl + .4); c.lineTo(sx + lean * 1.08, y - sl - 2.6); c.lineTo(sx + lean + .62, y - sl + .4); c.fill();
    g = c.createLinearGradient(x - w * .6, y - h, x + w * .5, y); g.addColorStop(0, '#2b2219'); g.addColorStop(.5, '#15110e'); g.addColorStop(1, '#080706'); c.fillStyle = g;
    c.beginPath(); c.moveTo(x - w * .52, y); c.lineTo(x - w * .6, y - h * .5); c.quadraticCurveTo(x - w * .52, y - h * .7, x - w * .16, y - h * .72); c.lineTo(x + w * .16, y - h * .72); c.quadraticCurveTo(x + w * .52, y - h * .7, x + w * .6, y - h * .5); c.lineTo(x + w * .5, y); c.fill();
    c.beginPath(); c.moveTo(x - w * .27, y - h * .68); c.lineTo(x - w * .27, y - h * .86); c.quadraticCurveTo(x - w * .22, y - h * .99, x, y - h * 1.05); c.quadraticCurveTo(x + w * .22, y - h * .99, x + w * .27, y - h * .86); c.lineTo(x + w * .27, y - h * .68); c.closePath(); c.fill();
    c.strokeStyle = `rgba(240,186,104,${(.3 + .6 * l) * (.65 + .35 * R())})`; c.lineWidth = .55; c.lineCap = 'round'; c.beginPath(); c.moveTo(x - w * .27, y - h * .82); c.quadraticCurveTo(x - w * .22, y - h * .99, x, y - h * 1.05); c.quadraticCurveTo(x + w * .22, y - h * .99, x + w * .27, y - h * .82); c.stroke();
    c.globalAlpha = .2; c.beginPath(); c.moveTo(x - w * .58, y - h * .52); c.quadraticCurveTo(x - w * .5, y - h * .7, x - w * .24, y - h * .71); c.moveTo(x + w * .24, y - h * .71); c.quadraticCurveTo(x + w * .5, y - h * .7, x + w * .58, y - h * .52); c.stroke(); c.globalAlpha = 1;
    if (r === 9) { const a = w * .5, yy = y - h * .56; g = c.createLinearGradient(x - a, yy, x + a, y); g.addColorStop(0, dye[0]); g.addColorStop(1, dye[2] || '#2a070c'); c.fillStyle = g; c.strokeStyle = 'rgba(222,176,96,.9)'; c.lineWidth = .5;
      c.beginPath(); c.moveTo(x - a, yy); c.quadraticCurveTo(x, yy - .9, x + a, yy); c.lineTo(x + a, yy + h * .28); c.quadraticCurveTo(x + a * .7, yy + h * .5, x, yy + h * .62); c.quadraticCurveTo(x - a * .7, yy + h * .5, x - a, yy + h * .28); c.closePath(); c.fill(); c.stroke(); }
  }
  // A company's rows of ten, front row first, each drawn once.
  const SW = 96, SH = 48;
  function rows(o){
    const out = []; let left = Math.round(o.n);
    for (let r = 9; r >= 0 && left > 0; r--) { const m = Math.min(10, left); left -= m;
      const s = canvas(SW * S * o.k, SH * S * o.k), x = s.getContext('2d'), l = []; x.scale(S * o.k, S * o.k); sd = 7919 * (o.i + 1) + 104729 * (r + 1);
      for (let i = 0; i < m; i++) l.push({x:(i - (m - 1) / 2 + (r % 2 ? .25 : -.25)) * (6.3 + r * .1) + (R() - .5) * 1.5, y:(R() - .5) * (r === 9 ? .4 : 1.3)});
      l.sort((a, b) => a.y - b.y).forEach(v => man(x, SW / 2 + v.x, SH - 6 + v.y, r, o.x + v.x)); out.unshift({r, s}); }
    return out;
  }
  // The banner: the cloth with its folds at one moment (flat), then the same cloth waving (wave). They repeat, so 60 do for good.
  const step = p => ((Math.round(p / TURN * FRAMES) % FRAMES) + FRAMES) % FRAMES;
  const flatCloth = f => flat[f] || (flat[f] = paintCloth(canvas(34 * S, 54 * S), f, cloth, crestArt));
  function paintCloth(s, f, cloth, crestArt){   // s: a canvas 34 x 54 at any size
    const bw = 34, bh = 54, ph = f / FRAMES * TURN, q = s.getContext('2d'), z = s.width / bw; q.setTransform(z, 0, 0, z, 0, 0);
    let g = q.createLinearGradient(0, 0, 0, bh); g.addColorStop(0, cloth[0]); g.addColorStop(1, cloth[1]); q.fillStyle = g;
    q.beginPath(); q.moveTo(0, 0); q.lineTo(bw, 0); q.lineTo(bw, bh); q.lineTo(bw / 2, bh * .86); q.lineTo(0, bh); q.closePath(); q.fill(); q.save(); q.clip();
    const p = 2.2; q.strokeStyle = '#c9a54a'; q.lineWidth = 1.1; q.beginPath(); q.moveTo(p, p); q.lineTo(bw - p, p); q.lineTo(bw - p, bh - p * 1.9); q.lineTo(bw / 2, bh * .86 - p * 1.5); q.lineTo(p, bh - p * 1.9); q.closePath(); q.stroke();
    if (crestArt) { const ew = bw * .74; q.drawImage(crestArt, (bw - ew) / 2, bh * .12, ew, ew * crestArt.height / crestArt.width); }
    for (let i = 0; i < 62; i++) { const u = i / 62, v = Math.sin(u * 9.4 + ph) * .5 + Math.sin(u * 17 + ph * 2) * .25; q.fillStyle = v > 0 ? `rgba(255,214,150,${v * .2})` : `rgba(0,0,0,${-v * .62})`; q.fillRect(u * bw, 0, bw / 62 + .1, bh); }
    g = q.createLinearGradient(0, 0, 0, bh); g.addColorStop(0, 'rgba(0,0,0,.34)'); g.addColorStop(.16, 'rgba(0,0,0,0)'); g.addColorStop(1, 'rgba(255,170,80,.16)'); q.fillStyle = g; q.fillRect(0, 0, bw, bh); q.restore();
    return s;
  }
  const wave = (c, f, swing, x, y) => bend(c, flatCloth(f), f, swing, x, y);
  function bend(c, s, f, swing, x, y){   // the cloth, bent, with its top left at x, y
    const n = s.width, z = n / 34, ph = f / FRAMES * TURN;
    for (let i = 0; i < n; i += 2) c.drawImage(s, i, 0, 2, s.height, x + i / z, y + Math.sin(i / n * 5.2 + 1.86 + ph) * 1.188 * swing, 2 / z, 54);
  }
  function waveCloth(f){
    if (waves[f]) return waves[f];
    const s = waves[f] = canvas(CW * S, CH * S), q = s.getContext('2d'); q.scale(S, S); wave(q, f, 1, 1, 3); flat[f] = null; return s;
  }
  function clothShadow(){
    if (shade) return shade;
    shade = canvas(66 * S, 86 * S); const q = shade.getContext('2d'); q.scale(S, S); q.shadowColor = 'rgba(0,0,0,.55)'; q.shadowBlur = 9; q.shadowOffsetX = 200 * S; q.shadowOffsetY = 6;
    q.fillStyle = '#000'; q.beginPath(); q.moveTo(-184, 16); q.lineTo(-150, 16); q.lineTo(-150, 70); q.lineTo(-167, 62); q.lineTo(-184, 70); q.fill(); return shade;
  }
  function pole(c, o){
    const k = o.k, px = o.x, base = o.y - 6 * k, top = o.y - 104 * k, g = c.createLinearGradient(px - 1.2 * k, 0, px + 1.2 * k, 0);
    g.addColorStop(0, '#f0d487'); g.addColorStop(.5, '#b98e3c'); g.addColorStop(1, '#5d431a'); c.fillStyle = g; c.fillRect(px - .9 * k, top - 3 * k, 1.8 * k, base - top + 3 * k);
    c.beginPath(); c.moveTo(px, top - 12 * k); c.lineTo(px + 2.6 * k, top - 6 * k); c.lineTo(px, top - 2 * k); c.lineTo(px - 2.6 * k, top - 6 * k); c.fill();
    c.drawImage(clothShadow(), px - 33 * k, top - 14.8 * k, 66 * k, 86 * k);
  }
  function bar(c, o){
    const k = o.k, px = o.x, top = o.y - 104 * k, bw = 34 * k, g = c.createLinearGradient(0, top - .4 * k, 0, top + 1.8 * k);
    g.addColorStop(0, '#ffe9ae'); g.addColorStop(.45, '#c79b45'); g.addColorStop(1, '#5a4018'); c.fillStyle = g; c.fillRect(px - bw / 2 - 2.5 * k, top - .4 * k, bw + 5 * k, 2.1 * k);
    c.beginPath(); c.arc(px - bw / 2 - 3 * k, top + .6 * k, 1.7 * k, 0, 7); c.arc(px + bw / 2 + 3 * k, top + .6 * k, 1.7 * k, 0, 7); c.fill();
  }
  function flag(c, o, now, swing){
    const f = step(o.i * 1.7 - now * 2.1), k = o.k, top = o.y - 102.8 * k;
    if (Math.abs(swing - 1) < .04) c.drawImage(waveCloth(f), o.x - 18 * k, top - 3 * k, CW * k, CH * k);
    else { c.save(); c.translate(o.x - 17 * k, top); c.scale(k, k); wave(c, f, swing, 0, 0); c.restore(); }
    bar(c, o);
  }
  const foot = (c, o) => { c.fillStyle = 'rgba(0,0,0,.42)'; c.beginPath(); c.ellipse(o.x, o.y, 40 * o.k, 7 * o.k, 0, 0, 7); c.fill(); };
  const row = (c, o, w, x, y) => c.drawImage(w.s, x - SW / 2 * o.k, y - (SH - 6) * o.k, SW * o.k, SH * o.k);

  // Everything but the moving cloth, in one picture.
  function bake(n, list){
    const s = canvas(W * S, H * S), x = s.getContext('2d'), l = byDepth(list || companies(n)); x.scale(S, S); x.drawImage(bg, 0, 0, W, H);
    for (const o of l) { foot(x, o); let p = false; for (const w of o.rows || rows(o)) { if (!p && w.r >= 5) { p = true; pole(x, o); } row(x, o, w, o.x, o.y - 29 * o.k + w.r * 3.25 * o.k); } if (!p) pole(x, o); }
    return {n, pic:s, list:l.map(o => ({x:o.x, y:o.y, k:o.k, i:o.i}))};
  }
  function drawStill(now){
    const a = old ? cl((performance.now() - fadeAt) / FADE) : 1, fade = sm(a);
    c.globalAlpha = 1; if (old) c.drawImage(old.pic, 0, 0, W, H); if (fade > 0) { c.globalAlpha = fade; c.drawImage(still.pic, 0, 0, W, H); }
    for (const o of old && old.list.length > still.list.length ? old.list : still.list) {
      const was = !old || old.list.some(q => q.i === o.i), is = still.list.some(q => q.i === o.i); c.globalAlpha = was && is ? 1 : is ? fade : 1 - fade; if (c.globalAlpha > .01) flag(c, o, now, 1); }
    c.globalAlpha = 1; if (a >= 1) old = null;
  }
  // The march, about two seconds: the sky lights up, the front companies set off first, then a gleam crosses the spears.
  const lightUp = t => { c.globalAlpha = 1; c.drawImage(bg, 0, 0, W, H); const d = .8 * (1 - sm((t + .05) / 1.25)); if (d > .003) { c.fillStyle = `rgba(13,13,15,${d})`; c.fillRect(0, 0, W, H); } };
  function drawMarch(t, end){
    lightUp(t);
    const now = byDepth(men.map(o => { const u = cl((t - o.t0) / o.d), e = u < .72 ? u * 1.12 : .8064 + .1936 * (1 - Math.pow(1 - (u - .72) / .28, 1.62)), p = Math.pow(e, 1.25), z = .4 + .6 * p;
      return {...o, u, x:196.5 + (o.x - 196.5) * (.5 + .5 * e), y:334 + (o.y - 334) * p, k:o.k * z, a:sm(u / .16), move:u > 0 && u < 1 ? 1 - sm((u - .86) / .14) : 0}; }).filter(o => o.u > 0));
    for (const o of now) { const k = o.k, beat = t * Math.PI * 2.1 + o.i, sway = Math.sin(beat) * .2 * k * o.move, s = t - o.t0 - o.d, halt = o.u >= 1 ? Math.exp(-s * 4.2) * Math.sin(s * 13) : 0;
      c.globalAlpha = o.a; foot(c, o); let p = false;
      const carry = () => { p = true; c.save(); c.translate(o.x, o.y - 6 * k); c.rotate(Math.sin(beat) * .022 * o.move + halt * .028); c.translate(-o.x, -(o.y - 6 * k) - Math.abs(Math.sin(beat)) * 1.5 * k * o.move); pole(c, o); flag(c, o, t, 1 + o.move * .9 + Math.abs(halt) * .8); c.restore(); };
      const gleam = Math.exp(-Math.pow((o.x + 60 - (t - end - .02) * 760) / 62, 2)) * .9;
      for (const w of o.rows) { if (!p && w.r >= 5) carry(); const y = o.y - 29 * k + w.r * 3.25 * k - Math.abs(Math.sin(t * Math.PI * 2.1 + w.r * .55)) * 1.25 * k * o.move;
        row(c, o, w, o.x + sway, y); if (gleam > .02) { c.globalCompositeOperation = 'lighter'; c.globalAlpha = gleam * o.a; row(c, o, w, o.x + sway, y); c.globalCompositeOperation = 'source-over'; c.globalAlpha = o.a; } }
      if (!p) carry(); }
    c.globalAlpha = 1;
  }

  const covered = () => document.hidden || !el || !el.isConnected || !!document.querySelector('#page,#sheet,#dawn,.reveal,.overlay') || el.getBoundingClientRect().bottom <= 0;
  const ends = () => Math.max(.4, ...men.map(o => o.t0 + o.d));
  const marched = t => { let s = 0; for (const o of men) s += o.n * sm((t - o.t0 - .12) / (o.d - .12)); return s; };
  function frame(){
    timer = 0; if (dead || !bg || !mode) return;
    const now = performance.now();
    if (covered()) { last = 0; if (mode === 'march' && begun) { begun = false; } return; }   // a march that gets covered (the 8 AM results) starts over when Today is seen again
    if (mode === 'empty') { lightUp(-.05); return; }
    if (mode === 'march') {
      if (!crestId) { wake(100); return; }
      if (!men) men = companies(count).map(o => ({...o, rows:rows(o)}));
      if (!begun) { begun = true; t = -.15; halted = 0; last = 0; if (on.start) on.start(); }
      t += last ? Math.min(.05, (now - last) / 1000) : 0; last = now;
      const end = ends(); drawMarch(t, end); if (on.count) on.count(t >= end ? count : Math.min(count, Math.round(marched(t) / 10) * 10));
      const stops = [...new Set(men.map(o => o.rank))].map(r => Math.max(...men.filter(o => o.rank === r).map(o => o.t0 + o.d))).sort((a, b) => a - b);
      while (halted < stops.length && t >= stops[halted]) { halted++; if (on.halt) on.halt(halted === stops.length); }
      if (t > end + .85) { still = bake(count, men); men = null; old = null; mode = 'stand'; begun = false; const d = on.done; on = {}; if (d) d(); }
      timer = requestAnimationFrame(frame); return;
    }
    if (!crestId) { wake(100); return; }
    if (!still || still.n !== count) { old = still && !calm() ? still : null; fadeAt = now; still = bake(count); }
    if (calm()) { old = null; drawStill(0); return; }
    drawStill(now / 1000); wake(33);
  }
  let sleep = 0;
  function wake(ms){ if (sleep) return; if (ms) { sleep = setTimeout(() => { sleep = 0; if (!timer) timer = requestAnimationFrame(frame); }, ms); return; } if (!timer) timer = requestAnimationFrame(frame); }
  function begin(){
    el = document.createElement('div'); el.id = 'army'; el.setAttribute('aria-hidden', 'true'); cv = canvas(W * S, H * S); el.appendChild(cv); c = cv.getContext('2d'); c.scale(S, S);
    load('today/ridge.webp').then(i => { bg = i; wake(); }).catch(() => { dead = true; if (on.done) on.done(); });
    addEventListener('scroll', () => wake(), {passive:true}); document.addEventListener('visibilitychange', () => wake());
    new MutationObserver(() => wake()).observe(document.body, {childList:true});
  }
  return {
    place(slot){ if (!slot) return; if (!el) begin(); slot.replaceWith(el); wake(); },
    crest(id, art, colors){
      if (id === crestId || id === em) return; em = id;
      ready = art().then(pic => { crestArt = pic; }).catch(() => { crestArt = null; })
        .then(() => { if (em !== id) return; crestId = id; cloth = colors; flat = []; waves = []; still = old = null; wake(); });
    },
    empty(){ if (mode === 'empty') return; mode = 'empty'; still = old = men = null; wake(); },
    march(n, h){ if (mode === 'march') return; if (dead) { h.done && h.done(); return; } mode = 'march'; count = n; on = h || {}; begun = false; men = still = old = null; wake(); },
    stand(n){ if (mode === 'march') return; mode = 'stand'; count = n; wake(); },
    // For the salute (today/salute.js): the same soldiers and the same cloth, in anyone's colors and crest.
    draw:{canvas, load, paintCloth, bend, soldiers(c, cloth, seed, list){ sd = seed; for (const v of list) man(c, v.x, v.y, v.r, v.wx, cloth); }},
    get ready(){ return ready; },   // settles when the crest asked for last is on the banners
    // The army with n soldiers as one still picture, for the widgets; null until this crest is ready.
    shot(id, n){ if (!bg || crestId !== id) return null; const b = bake(n), x = b.pic.getContext('2d'); for (const o of b.list) flag(x, o, 0, 1); return b.pic; },
    // Seconds into the march, for the page's own entrance; null when nothing is marching.
    time(){ return mode !== 'march' ? null : begun ? t : -.15; },
    get state(){ return {mode, count, t, dead, moving: !!(timer || sleep)}; }
  };
})();
