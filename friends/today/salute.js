// The salute (handoff 186, Matthew 2026-12-24): two hosts face you, yours on the left, each under a big banner with its own crest
// and color. A banner is lowered in salute. The soldiers and the cloth are today/army.js's own. Designer's source:
// Design/salute v3 mock/sal2.js.
//   Salute.scene({me, them, crowns, small, lowered})   resolves with {el, lower(side), stop()}
//       me, them: {cloth, crest}; crowns: [left, right] pictures or null; lowered: [left, right] already down
window.Salute = (() => {
  const W = 402, H = 540, Q = 3, POLE = 300, REST = 1.25, A = () => Army.draw;
  const ease = x => (x = Math.max(0, Math.min(1, x))) * x * (3 - 2 * x);
  // How far down a banner is, u seconds after it sets off: 0 stands, 1 is lowered, with a small settle at the end.
  const down = u => u <= 0 ? 0 : ease(u / REST) + (u > REST ? -.035 * Math.exp(-(u - REST) * 4) * Math.sin((u - REST) * 9) : 0);
  const sheet = (w, h, q = Q) => { const c = A().canvas(w * q, h * q), g = c.getContext('2d'); g.scale(q, q); return [c, g]; };
  // Rows from..to of one host; dir -1 = left, 1 = right.
  function host(g, side, dir, from, to){
    const z = 1.95; g.save(); g.scale(z, z);
    for (let r = from; r <= to; r++) { const l = [];
      for (let i = 0; i < 16; i++) { const x = (dir < 0 ? 12 : W - 12) - dir * i * 12.5 + (r % 2 ? 3 : -3), y = 402 + r * 6.6;
        l.push({x:x / z + Math.sin(i * 7.3 + r * 3.1) * .7, y:y / z + Math.sin(i * 4.1 + r) * .5, r, wx:x * 393 / W}); }
      A().soldiers(g, side.cloth, 7919 * (dir + 3) + 104729 * (r + 1), l); }
    g.restore();
  }
  let shade = null;   // the cloth's soft shadow, drawn once
  function shadow(){
    if (shade) return shade;
    const [c, g] = sheet(74, 94, 4); shade = c; g.shadowColor = 'rgba(0,0,0,.6)'; g.shadowBlur = 30; g.shadowOffsetX = 800; g.shadowOffsetY = 12;
    g.beginPath(); g.moveTo(-178.6, 21.4); g.lineTo(-147.4, 21.4); g.lineTo(-147.4, 68); g.lineTo(-163, 62); g.lineTo(-178.6, 68); g.fill(); return c;
  }
  // The pole tips toward you and a little inward; the cloth keeps hanging straight. t: seconds, for the waving.
  function banner(g, side, base, dir, dip, t, crown, pole = POLE){
    const f = dip * 49 * Math.PI / 180, n = dip * 7.5 * Math.PI / 180, z = 2.95 + dip * .16, by = 446, tx = base - dir * pole * Math.sin(n), ty = by - pole * Math.cos(f) * Math.cos(n);
    const len = Math.hypot(tx - base, by - ty); let q = g.createLinearGradient(-3, 0, 3, 0); q.addColorStop(0, '#f0d487'); q.addColorStop(.5, '#b98e3c'); q.addColorStop(1, '#5d431a');
    g.save(); g.translate(base, by); g.rotate(Math.atan2(tx - base, by - ty)); g.fillStyle = q; const w = 2.1 + dip * .9;
    g.beginPath(); g.moveTo(-2.1, 0); g.lineTo(-w, -len - 8); g.lineTo(w, -len - 8); g.lineTo(2.1, 0); g.fill();
    if (!crown) { g.translate(0, -len - 6); g.scale(1 + dip * .1, 1 + dip * .1); g.beginPath(); g.moveTo(0, -30); g.lineTo(6.5, -13); g.lineTo(0, 0); g.lineTo(-6.5, -13); g.fill();
      g.fillStyle = 'rgba(60,38,10,.45)'; g.beginPath(); g.moveTo(0, -30); g.lineTo(6.5, -13); g.lineTo(0, 0); g.fill(); }
    g.restore();
    const bw = 34 * z, top = ty + 14, x0 = tx - bw / 2;
    g.strokeStyle = '#c79b45'; g.lineWidth = 1.3; g.beginPath(); g.moveTo(x0 + 3, top); g.lineTo(tx, ty - 3); g.lineTo(x0 + bw - 3, top); g.stroke();
    g.drawImage(shadow(), tx - 37 * z, top - 20 * z, 74 * z, 94 * z);
    const beat = (t * 1.6 + dir) / (Math.PI * 2) * 60;
    side.pic = A().paintCloth(side.pic || A().canvas(34 * 8, 54 * 8), beat, side.cloth, side.crest);
    g.save(); g.translate(x0, top + 1); g.scale(z, z); A().bend(g, side.pic, beat, 1, 0, 0); g.restore();
    q = g.createLinearGradient(0, top - 3, 0, top + 4); q.addColorStop(0, '#ffe9ae'); q.addColorStop(.45, '#c79b45'); q.addColorStop(1, '#5a4018'); g.fillStyle = q; g.fillRect(x0 - 7, top - 3, bw + 14, 6);
    for (const x of [x0 - 8, x0 + bw + 8]) { q = g.createRadialGradient(x - 1.5, top - 2, .5, x, top, 5); q.addColorStop(0, '#fff2c8'); q.addColorStop(.5, '#d0a24a'); q.addColorStop(1, '#5a4018'); g.fillStyle = q; g.beginPath(); g.arc(x, top, 5, 0, 7); g.fill(); }
    if (crown) { const h = 62 * crown.height / crown.width; g.drawImage(crown, tx - 31, ty - h + 3, 62, h); }
  }
  async function scene({me, them, crowns, small, lowered}){
    const bg = await A().load('today/ridge.webp'), still = matchMedia('(prefers-reduced-motion: reduce)').matches, pole = small ? 262 : POLE;
    const [back, b] = sheet(W, H), [front, f] = sheet(W, H), [el, g] = sheet(W, H);
    b.drawImage(bg, 0, 60, W, 470 * W / 393); host(b, me, -1, 0, 4); host(b, them, 1, 0, 4); host(f, me, -1, 5, 9); host(f, them, 1, 5, 9);
    const born = performance.now(), off = lowered.map(l => l ? -1e6 : Infinity), sec = () => (performance.now() - born) / 1000;   // off: when each banner set off
    let last = 0, over = false;
    function paint(){
      const t = still ? .6 : sec(), dip = i => still ? +(off[i] < Infinity) : down(t - off[i]);
      g.drawImage(back, 0, 0, W, H); banner(g, me, 84, -1, dip(0), t, crowns[0], pole); banner(g, them, 318, 1, dip(1), t, crowns[1], pole); g.drawImage(front, 0, 0, W, H);
    }
    function tick(now){   // 30 times a second is plenty for cloth; a banner on its way down gets every frame
      if (over || !el.isConnected) return;
      if (now - last > 30 || off.some(o => sec() - o > 0 && sec() - o < 2.5)) { last = now; paint(); }
      requestAnimationFrame(tick);
    }
    el.setAttribute('aria-hidden', 'true'); paint();
    return {el, start(){ if (!still) requestAnimationFrame(tick); }, stop(){ over = true; },
      lower(i, wait = 0){ off[i] = sec() + wait; if (still) paint(); }};   // i: 0 = the left banner, 1 = the right one
  }
  return {REST, scene};
})();
