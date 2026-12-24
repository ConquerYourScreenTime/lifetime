// The Armory's stage: how each weapon moves when it is turned on (handoff 162, Matthew 2026-12-22; film: Design/armory weapons turning on v2).
// Every motion is a function of u, the seconds since the weapon came on, so a frame can be drawn at any moment, on any canvas.
// Pictures are 72-unit squares, 184 points wide in the film; frame() scales that to the phone. No ctx.filter: WebKit doesn't have it.
const WeaponStage = (() => {
  const S1 = 184, U = S1 / 72;
  const cl = (v, a = 0, b = 1) => Math.min(b, Math.max(a, v)), seg = (t, a, b) => cl((t - a) / (b - a));
  const eo = x => 1 - Math.pow(1 - x, 3), ei = x => x * x * x, io = x => x < .5 ? 4 * x * x * x : 1 - Math.pow(-2 * x + 2, 3) / 2;
  const bounce = x => x <= 0 ? 0 : x >= 1 ? 1 : x < .62 ? ei(x / .62) : 1 - .055 * Math.sin((x - .62) / .38 * Math.PI) * (1 - (x - .62) / .38 * .35);

  // hit: when the stage turns gold. end: when nothing moves any more (the flag never stops; calm: when it only waves). feel: haptics, [when, kind].
  const SHOW = {
    fortress:{hit:1.18, end:2.4, feel:[[.15, 'tap'], [.35, 'tap'], [.55, 'tap'], [.75, 'tap'], [.95, 'tap'], [1.18, 'heavy']]},
    banish:{hit:.52, end:1.5, feel:[[.42, 'heavy'], [.6, 'light']]},
    sentry:{hit:1.05, end:2, feel:[[.34, 'light'], [.56, 'light'], [.78, 'light']]},
    ceasefire:{hit:.25, calm:1.1, end:Infinity, feel:[[.25, 'light']]},
    treasury:{hit:.6, end:1.6, feel:[[.6, 'heavy']]},
    herald:{hit:.45, end:2.8, feel:[[.45, 'light'], [.75, 'light'], [1.05, 'light']]},
    advisor:{hit:.62, end:2.6, feel:[[.92, 'light']]},
  };
  const FILES = {
    fortress:{full:'fortress-576', body:'turn/fortress-body', part:'turn/fortress-bridge', off:'turn/fortress-off'},
    banish:{full:'banish-576', body:'turn/banish-body', part:'turn/banish-bars'},
    sentry:{full:'sentry-576', arrow:'turn/arrow'},
    ceasefire:{full:'ceasefire-576'},
    treasury:{full:'treasury-576', body:'turn/treasury-body', part:'turn/treasury-coin'},
    herald:{full:'herald-576'},
    advisor:{full:'advisor-576', body:'turn/advisor-body', part:'turn/advisor-quill', open:'turn/advisor-open', on:'turn/advisor-on'},
  };
  const pics = {};
  function load(){
    for (const id in FILES) if (!pics[id]) { pics[id] = {}; for (const k in FILES[id]) { const i = new Image(); i.src = `weapons/${FILES[id][k]}.webp`; pics[id][k] = i; } }
  }
  const ready = id => !!pics[id] && Object.values(pics[id]).every(i => i.complete && i.naturalWidth);

  const off = document.createElement('canvas'), O = off.getContext('2d');      // the flag, and the light that crosses the metal
  const tmp = document.createElement('canvas'), T = tmp.getContext('2d');      // a picture on its own, to darken it
  const mir = document.createElement('canvas'), R = mir.getContext('2d');      // the reflection
  const size = (c, w, h) => { w = Math.ceil(w); h = Math.ceil(h); if (c.width !== w || c.height !== h) { c.width = w; c.height = h; } };

  // One frame. cv: the canvas. id, u: which weapon, when. g: {px: canvas pixels for one film point, floor: the floor's height
  // in film points, foot: where the picture meets the floor, rise: how far it floats, bare: only the weapon, with no floor}.
  // Returns {lit, bump}: how gold the stage is (0 to 1), and the flare at the hit.
  function frame(cv, id, u, g){
    const X = cv.getContext('2d'), sc = g.px, W = cv.width / sc, H = cv.height / sc, FL = g.floor, mid = W / 2, im = pics[id];
    const X0 = mid - S1 / 2, top = FL - S1 * g.foot - (g.rise || 0), px = x => X0 + (x + 4) * U, py = y => top + (y + 1) * U;
    const hit = SHOW[id].hit, lit = u < hit ? 0 : eo(seg(u, hit, hit + .55)), bump = u < hit ? 0 : Math.exp(-(u - hit) * 3.2);
    const img = (i, a = 1) => { X.globalAlpha = a; X.drawImage(i, X0, top, S1, S1); X.globalAlpha = 1; };
    const flash = (x, y, r, a) => { if (a <= 0) return; const q = X.createRadialGradient(x, y, 0, x, y, r); q.addColorStop(0, `rgba(255,236,200,${a})`); q.addColorStop(1, 'rgba(255,236,200,0)'); X.fillStyle = q; X.fillRect(x - r, y - r, 2 * r, 2 * r); };
    // Part of a picture, darkened by a.
    const dark = (i, sx, sy, sw, sh, x, y, w, h, a) => {
      if (w < .3) return;
      size(tmp, w * sc, h * sc); T.globalCompositeOperation = 'source-over'; T.clearRect(0, 0, tmp.width, tmp.height); T.drawImage(i, sx, sy, sw, sh, 0, 0, tmp.width, tmp.height);
      T.globalCompositeOperation = 'source-atop'; T.fillStyle = `rgba(0,0,0,${a})`; T.fillRect(0, 0, tmp.width, tmp.height); X.drawImage(tmp, x, y, w, h); };
    X.setTransform(1, 0, 0, 1, 0, 0); X.clearRect(0, 0, cv.width, cv.height); X.setTransform(sc, 0, 0, sc, 0, 0);
    if ((id === 'fortress' || id === 'banish') && u > hit) X.translate(0, Math.sin((u - hit) * 70) * 1.5 * Math.exp(-(u - hit) * 11));
    const mix = seg(u, hit + .25, hit + .45);   // the pieces give way to the finished picture

    if (id === 'fortress') {   // the bridge lies open toward you; two chains haul it up, then it slams home
      if (u < hit + .45) fortress(X, im, u, hit, {img, px, py, sc});
      if (mix > 0) img(im.full, mix);
    } else if (id === 'banish') {   // the bars drop, then the lock
      if (u < hit + .45) {
        img(im.body); const a = bounce(seg(u, .06, hit + .10)), cx = px(32), r = 17.4 * U;
        X.save(); X.beginPath(); X.moveTo(cx - r, py(67.4)); X.lineTo(cx - r, py(31)); X.arc(cx, py(31), r, Math.PI, 0); X.lineTo(cx + r, py(67.4)); X.closePath(); X.clip();
        X.translate(0, -(1 - a) * 52 * U); img(im.part); X.restore();
      }
      if (mix > 0) img(im.full, mix);
    } else if (id === 'treasury') {   // the coin falls, lands on the stack and rocks to rest
      if (u < hit + .45) {
        img(im.body); const a = seg(u, .05, hit);
        if (u > .05) { const y = u < hit ? -(1 - ei(a)) * 150 : 0, rk = u < hit ? (1 - a) * -.35 : Math.sin((u - hit) * 20) * .05 * Math.exp(-(u - hit) * 7);
          X.save(); X.translate(px(33), py(43)); X.rotate(rk); X.translate(-px(33), -py(43) + y); img(im.part, seg(a, 0, .35)); X.restore(); }
      }
      if (mix > 0) img(im.full, mix);
    } else if (id === 'advisor') advisor(X, im, u, {px, py, top, sc, dark});
    else if (id === 'ceasefire') {   // wind fills the flag and keeps it moving gently
      const amp = u < 0 ? 0 : (3.6 * Math.exp(-Math.max(0, u - .5) * 1.6) + 1.15) * seg(u, 0, .35), n = Math.round(S1 * sc), i = im.full, w = i.naturalWidth / n, k = n / S1;
      const fold = c => cl((c / n * 72 - 18.4) / 46);
      size(off, n, n); O.globalCompositeOperation = 'source-over'; O.clearRect(0, 0, n, n);
      for (let c = 0; c < n; c++) { const q = fold(c), dy = q > 0 ? amp * k * Math.pow(q, .8) * Math.sin(q * 5.2 - u * 6.2) * .9 : 0; O.drawImage(i, c * w, 0, Math.min(w * 1.35, i.naturalWidth - c * w), i.naturalHeight, c, dy, 1.35, n); }
      O.globalCompositeOperation = 'source-atop';   // shade the folds as they travel
      for (let c = 0; c < n; c += 2) { const q = fold(c); if (q <= 0) continue; const s = Math.cos(q * 5.2 - u * 6.2) * amp * .045; O.fillStyle = s > 0 ? `rgba(0,0,0,${Math.min(.35, s * 2)})` : `rgba(255,250,235,${Math.min(.22, -s * 1.4)})`; O.fillRect(c, 0, 2, n); }
      O.globalCompositeOperation = 'source-over'; img(off);
    } else if (id === 'herald') {   // raised, three calls
      const calls = [.45, .75, 1.05], up = eo(seg(u, .02, .4)) * (1 - io(seg(u, 1.45, 1.95))), call = calls.reduce((s, c) => s + (u > c ? Math.exp(-(u - c) * 9) : 0), 0);
      for (const c of calls) { const q = seg(u, c, c + .7); if (q <= 0 || q >= 1) continue;
        X.save(); X.translate(px(66), py(11)); X.rotate(-.18 - .22 * up); X.strokeStyle = `rgba(236,210,131,${.6 * (1 - q)})`; X.lineWidth = 2.2 * (1 - q) + .5; X.beginPath(); X.ellipse(4 + 34 * q, 0, 6 + 13 * q, 12 + 30 * q, 0, -1.2, 1.2); X.stroke(); X.restore(); }
      X.save(); X.translate(px(14), py(30)); X.rotate(-.20 * up - .022 * call); X.translate(-px(14), -py(30)); img(im.full); X.restore();
    } else sentry(X, im, u, hit, {img, px, py, mid, flash});

    if (id !== 'advisor') {   // a band of light crosses the metal once
      const s0 = id === 'herald' ? 1.95 : hit + .05, s = seg(u, s0, s0 + .8);
      if (s > 0 && s < 1) {
        if (id !== 'ceasefire') { size(off, S1 * sc, S1 * sc); O.globalCompositeOperation = 'source-over'; O.clearRect(0, 0, off.width, off.height); O.drawImage(im.full, 0, 0, off.width, off.height); }
        const n = off.width, cx = -n * .4 + s * n * 1.8, q = O.createLinearGradient(cx - n * .16, 0, cx + n * .16, n * .12);
        q.addColorStop(0, 'rgba(255,240,205,0)'); q.addColorStop(.5, `rgba(255,240,205,${.42 * Math.sin(s * Math.PI)})`); q.addColorStop(1, 'rgba(255,240,205,0)');
        O.globalCompositeOperation = 'source-in'; O.fillStyle = q; O.fillRect(0, 0, n, n); O.globalCompositeOperation = 'source-over';
        X.globalCompositeOperation = 'lighter'; img(off); X.globalCompositeOperation = 'source-over';
      }
    }
    if (g.bare) return {lit, bump};
    if ((id === 'fortress' || id === 'banish') && u > hit) {   // dust
      const q = seg(u, hit, hit + .9); if (q < 1) for (let i = 0; i < 16; i++) { const d = (i % 2 ? 1 : -1) * (14 + i * 5.4) * eo(q); X.fillStyle = `rgba(200,180,140,${.16 * (1 - q)})`; X.beginPath(); X.arc(mid + d * (1 + .25 * Math.sin(i * 7)), FL - 3 - 9 * eo(q) * Math.abs(Math.sin(i * 3.1)), 3 + 9 * q, 0, 7); X.fill(); }
    }
    // The floor's reflection: the strip above the floor, upside down, fading out (the page's .shine does the same for a still picture).
    const f = Math.round(FL * sc), hh = Math.round(Math.min(26 * g.dpr, H * sc - f)); size(mir, cv.width, hh);
    R.setTransform(1, 0, 0, 1, 0, 0); R.globalCompositeOperation = 'source-over'; R.clearRect(0, 0, cv.width, hh); R.setTransform(1, 0, 0, -1, 0, hh); R.drawImage(cv, 0, f - hh, cv.width, hh, 0, 0, cv.width, hh); R.setTransform(1, 0, 0, 1, 0, 0);
    R.globalCompositeOperation = 'destination-in'; const q = R.createLinearGradient(0, 0, 0, hh); q.addColorStop(0, 'rgba(0,0,0,.3)'); q.addColorStop(1, 'rgba(0,0,0,0)'); R.fillStyle = q; R.fillRect(0, 0, cv.width, hh);
    X.setTransform(1, 0, 0, 1, 0, 0); X.drawImage(mir, 0, f + Math.round(g.dpr));
    return {lit, bump};
  }

  function fortress(X, im, u, hit, {img, px, py, sc}){
    img(im.body);
    const r = seg(u, .10, hit), e = r <= 0 ? 0 : r >= 1 ? 1 : .72 * io(r) + .28 * r * r * r + .012 * Math.sin(r * 40) * (1 - r);
    const back = u > hit ? .03 * Math.sin((u - hit) * 26) * Math.exp(-(u - hit) * 10) : 0, th = cl(e) * Math.PI / 2 - Math.abs(back), c = Math.cos(th), s = Math.sin(th);
    const L = 27.8, pt = (x, v) => { const y = 66.8 - L * v * s * .955 + L * v * c * .295, k = 1 + .30 * v * c; return [px(32 + (x - 32) * k), py(y)]; };
    const path = p => { X.beginPath(); p.forEach((q, i) => i ? X.lineTo(q[0], q[1]) : X.moveTo(q[0], q[1])); X.closePath(); };
    if (c > .05) {   // its soft shadow on the floor: drawn off the canvas, so only the shadow shows
      const a = pt(23.5, 0), b = pt(40.5, 0), d = pt(41, 1), f = pt(23, 1), far = 4000;
      X.save(); X.shadowColor = `rgba(0,0,0,${.55 * c})`; X.shadowBlur = 5 * sc; X.shadowOffsetX = far * sc; X.fillStyle = '#000';
      path([[a[0] - far, a[1]], [b[0] - far, b[1]], [d[0] + 4 - far, d[1] + 7 * c], [f[0] - 4 - far, f[1] + 7 * c]]); X.fill(); X.restore();
    }
    const I = im.part, q = I.naturalWidth / 72, N = 120;   // the bridge, a thin strip at a time
    for (let n = 0; n < N; n++) { const v = (n + 1) / N, A = pt(23, n / N), B = pt(41, n / N), C = pt(23, v); X.drawImage(I, 27 * q, (67.8 - L * v) * q, 18 * q, L / N * q, A[0], Math.min(A[1], C[1]) - .15, B[0] - A[0], Math.max(.35, Math.abs(A[1] - C[1])) + .45); }
    if (s < .99 && c > .05) { X.fillStyle = `rgba(0,0,0,${.15 * (1 - s)})`; path([pt(23.4, 0), pt(40.6, 0), pt(40.6, 1), pt(23.4, 1)]); X.fill(); }
    const link = (x, y, a, side, w) => {
      X.save(); X.translate(x, y); X.rotate(a); X.scale(w, w); X.beginPath();
      if (side) { X.ellipse(0, 0, 3.3, 2.1, 0, 0, 7); X.strokeStyle = '#1b1813'; X.lineWidth = 2.6; X.stroke(); const m = X.createLinearGradient(0, -3, 0, 3); m.addColorStop(0, '#f4ecd6'); m.addColorStop(1, '#8b8069'); X.strokeStyle = m; X.lineWidth = 1.5; X.stroke(); }
      else { X.lineCap = 'round'; X.moveTo(-2.4, 0); X.lineTo(2.4, 0); X.strokeStyle = '#1b1813'; X.lineWidth = 2.8; X.stroke(); X.strokeStyle = '#d8cdb2'; X.lineWidth = 1.5; X.stroke(); }
      X.restore(); };
    for (const side of [-1, 1]) {   // the chains, from the wall to the bridge
      const A = [px(32 + side * 11), py(36)], E = pt(32 + side * 6.9, .66), dx = E[0] - A[0], dy = E[1] - A[1], D = Math.hypot(dx, dy), an = Math.atan2(dy, dx);
      X.fillStyle = '#0c0b0a'; X.beginPath(); X.arc(A[0], A[1], 2.9, 0, 7); X.fill(); X.strokeStyle = '#cfc4a8'; X.lineWidth = 1.1; X.stroke();
      for (let k = 0, l = D; l > 1.5; l -= 4.4, k++) { const f = l / D; link(A[0] + dx * f, A[1] + dy * f, an, k % 2 === 0, 1 + .18 * f * c); }
    }
  }

  // The quill lifts, the cover opens, and the week is written on the page. The book stays open.
  function advisor(X, im, u, {px, py, top, sc, dark}){
    const z = io(seg(u, .02, .42)), op = io(seg(u, .28, .92)), k = 1 - .26 * z;   // the closed book shrinks so the open one fits
    X.save(); X.translate(0, 8.2 * U * z);
    const bx = x => px(7.4 + (32 - 7.4) * z) + (x - 7.4) * U * k, by = y => py(35.8) + (y - 35.8) * U * k;
    if (op <= 0) X.drawImage(im.body, bx(-4), by(-1), S1 * k, S1 * k);
    else {
      const P = im.open, n = P.naturalWidth, half = n / 2, c = Math.cos(op * Math.PI);
      X.drawImage(P, half, 0, half, n, px(32), top, 36 * U, S1);   // the right page lies underneath
      if (c > 0) { const B = im.body, q = B.naturalWidth / 72; dark(B, 11 * q, 0, 45.6 * q, 64.4 * q, px(32), by(-1) - 3 * (1 - c), 45.6 * U * k * c, 64.4 * U * k + 6 * (1 - c), .45 * (1 - c)); }
      else { const w = 36 * U * -c; dark(P, 0, 0, half, n, px(32) - w, top - 3 * (1 + c), w, S1 + 6 * (1 + c), .45 * (1 + c)); }
    }
    const LINES = [[37, 60, 20.6], [37, 60, 27.4], [37, 54, 34.2]], T0 = 1.02, LT = .40, GP = .10, WORDS = [0, .13, .17, .36, .40, .52, .56, .79, .83, 1];
    const ink = (l, p) => {   // line l, written as far as p; returns where the nib is
      const [a, b, y] = LINES[l]; let e = [a, y], pen = false; X.beginPath();
      for (let i = 0; i <= 260 * p; i++) {
        const t = i / 260; let w = -1; for (let m = 0; m < WORDS.length; m += 2) if (t >= WORDS[m] && t <= WORDS[m + 1]) w = m;
        const ph = i * .62 + l * 2, tall = Math.max(0, Math.sin(i * .137 + l * 1.7 + w) - .55) * 2, x = a + (b - a) * t + Math.cos(ph) * .16, yy = y - (.5 + tall) * Math.max(0, Math.sin(ph)) * 1.05 + .28 * Math.min(0, Math.sin(ph));
        e = [a + (b - a) * t, y]; if (w < 0) pen = false; else { if (pen) X.lineTo(px(x), py(yy)); else X.moveTo(px(x), py(yy)); pen = true; }
      }
      X.strokeStyle = '#33241a'; X.lineWidth = .8; X.lineCap = X.lineJoin = 'round'; X.stroke(); return e; };
    let nib = null; for (let l = 0; l < 3; l++) { const s = T0 + l * (LT + GP), p = seg(u, s, s + LT * (l === 2 ? .8 : 1)); if (p > 0) nib = ink(l, p); }
    const cur = u < T0 ? 0 : Math.min(2, Math.floor((u - T0) / (LT + GP))), gap = u >= T0 ? seg(u - T0 - cur * (LT + GP), LT, LT + GP) : 0;
    if (nib && cur < 2 && gap > 0) { const e = io(gap), a = LINES[cur + 1]; nib = [nib[0] + (a[0] - nib[0]) * e, nib[1] + (a[2] - nib[1]) * e - 1.5 * Math.sin(e * Math.PI)]; }
    // The quill: from its rest on the cover, up and away while the cover turns, then onto the page.
    const lift = io(seg(u, 0, .35)), dn = io(seg(u, .72, T0)); let nx, ny;
    if (nib) { nx = px(nib[0]); ny = py(nib[1]); }
    else { const ax = bx(20) + (px(46) - bx(20)) * lift, ay = by(62) + (py(12) - by(62)) * lift; nx = ax + (px(LINES[0][0]) - ax) * dn; ny = ay + (py(LINES[0][2]) - ay) * dn; }
    const air = nib ? .12 : lift * (1 - .88 * dn), rot = u < 0 ? 0 : -.16 * lift + (nib && u < T0 + 3 * (LT + GP) - .15 ? .035 * Math.sin(u * 46) : 0), K = U * k * (1 + .10 * air), h = sc / 2;
    X.translate(nx, ny); X.rotate(rot); X.shadowColor = 'rgba(0,0,0,.45)'; X.shadowBlur = (4 + 14 * air) * h; X.shadowOffsetX = (3 + 16 * air) * h; X.shadowOffsetY = (5 + 22 * air) * h;
    X.drawImage(im.part, -24 * K, -63 * K, 72 * K, 72 * K); X.restore();
  }

  // Three arrows strike and hold; the light throws them off.
  function sentry(X, im, u, hit, {img, px, py, mid, flash}){
    const ARROWS = [[.34, 23.2, 25.5, -2.52, .60], [.56, 43.6, 39.5, -.42, .66], [.78, 27.5, 47.5, 2.72, .56]];   // when, x, y, which way the tail points, how much shows
    let kx = 0, ky = 0, kr = 0; for (const a of ARROWS) if (u > a[0]) { const k = Math.exp(-(u - a[0]) * 13); kx -= Math.cos(a[3]) * 4.2 * k; ky -= Math.sin(a[3]) * 3.2 * k; kr += (a[1] - 32) * .0022 * k; }
    X.save(); X.translate(mid + kx, py(35) + ky); X.rotate(kr); X.translate(-mid, -py(35)); img(im.full);
    ARROWS.forEach(([T, x, y, d, ln], i) => {
      const fl = u - T; if (fl < -.16) return;
      const I = im.arrow, q = I.naturalWidth / 72, K = U * .92; let ox = px(x), oy = py(y), rot = d, al = 1, away = 0, head = false;
      if (fl < 0) { const k = -fl / .16; away = k * 260; al = 1 - k * .5; head = true; } else rot += Math.sin(fl * 62) * .075 * Math.exp(-fl * 7.5);
      const f = u - (hit + .02 + i * .03); if (f > 0) { ox += Math.cos(d) * 26 * f; oy += -26 * f + 210 * f * f; rot += (i === 1 ? 1 : -1) * 2.4 * f; al *= 1 - seg(f, .34, .62); head = true; }
      if (al <= 0) return;
      X.save(); X.globalAlpha = al; X.translate(ox + Math.cos(d) * away, oy + Math.sin(d) * away);
      if (fl >= 0 && f <= 0) {   // stuck: a soft shadow on the shield, and the hole
        X.save(); X.rotate(rot + .16 * (Math.cos(d) > 0 ? 1 : -1));
        for (const w of [1.6, 3.2, 5]) { const n = X.createLinearGradient(0, 0, 60 * K * ln, 0); n.addColorStop(0, 'rgba(0,0,0,.34)'); n.addColorStop(1, 'rgba(0,0,0,.05)'); X.fillStyle = n; X.fillRect(0, -w / 2, 46 * K * ln, w); }
        X.restore(); X.fillStyle = 'rgba(0,0,0,.8)'; X.beginPath(); X.ellipse(0, 0, 2.8, 2.2, rot, 0, 7); X.fill();
      }
      const s0 = head ? -3.2 : 7, sw = 65.5 - s0; X.rotate(rot); X.scale(ln + .12, 1); X.drawImage(I, (s0 + 4) * q, 30 * q, sw * q, 12 * q, head ? -3.2 * K : 0, -6 * K, sw * K, 12 * K); X.restore();
      if (fl > 0 && fl < .2) { X.globalCompositeOperation = 'lighter'; flash(px(x), py(y), 26, .75 * (1 - fl / .2)); X.globalCompositeOperation = 'source-over'; }
    });
    X.restore();
  }
  return {SHOW, load, ready, frame};
})();
