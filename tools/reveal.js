// Pictures of the 8 AM reveal (reveal/scene.js) for every kind of result.   node tools/reveal.js [outDir] [names] [times]
//   names: "all" or a comma list from CASES;   times: seconds after the tap, or "end" (default), "seal"   SIZE=375x667  SCALE=1
const {chromium} = require('playwright'), fs = require('fs'), path = require('path');
const [out = '/tmp/reveal', names = 'all', times = 'end'] = process.argv.slice(2), [W, H] = (process.env.SIZE || '402x874').split('x').map(Number);
const src = fs.readFileSync(path.join(__dirname, 'playthrough.js'), 'utf8'), seedSrc = src.slice(src.indexOf('function seed(o){'), src.indexOf('// Runs inside the page: goes back'));
const FRI = '2026-12-18T08:05', MON = '2026-12-21T08:05', N = ['Katie', 'Sam', 'Jess', 'Alex', 'Ben', 'Priya', 'Marcus', 'Nina', 'Theo', 'Luis', 'Ivy', 'Omar'], many = (n, m, d = 20) => N.slice(0, n).map((x, i) => [x, d, m(i)]);
const CASES = {
  win:{rivals:[['Katie', 9, [-30, 161, 40]]]}, loss:{rivals:[['Katie', 9, [30, -135, 40]]]}, tie:{rivals:[['Katie', 9, [40, 0]]]}, unbroken:{rivals:[['Katie', 9, [60]]], mine:1000}, shared:{rivals:[['Katie', 9, 'perfect']]}, rivalUnbroken:{rivals:[['Katie', 9, [40]]], theirs:[1000]},
  two:{rivals:many(2, i => [[60, -40][i]])}, three:{rivals:many(3, i => [[60, 30, -40][i]])}, threeAll:{rivals:many(3, () => [50]), mine:1000}, threeSweep:{rivals:many(3, i => [40 + i * 15])}, threeNone:{rivals:many(3, i => [-20 - i * 20])}, threeTie:{rivals:many(3, i => [[60, 0, -40][i]])}, five:{rivals:many(5, i => [80 - i * 30])}, eight:{rivals:many(8, i => [95 - i * 20])}, twelve:{rivals:many(12, i => [120 - i * 16]), dynasty:true},
  long:{rivals:[['Bartholomewthegreat1', 9, [60]]]}, longLoss:{rivals:[['Wwwwwwwwwwwwwwwwwwww', 9, [-60]]]}, longThree:{rivals:[['Bartholomewthegreat1', 9, [60]], ['Wwwwwwwwwwwwwwwwwwww', 9, [-60]], ['Your friend', 9, [20]]]},
  week:{at:MON, then:1, rivals:[['Katie', 20, [60, 45, -30, 80, -20, 25, 40]]]}, weekLost:{at:MON, then:1, rivals:[['Katie', 20, [-60, -45, 30, -80, 20, 25, -40]]]}, weekTie:{at:MON, then:1, rivals:[['Katie', 20, [30, -30, 20, -20, 10, -10, 0]]]}, week3:{at:MON, then:1, rivals:many(3, i => [[60, 30, -40][i]])}, week5:{at:MON, then:1, rivals:many(5, i => [80 - i * 30])}, week12:{at:MON, then:1, rivals:many(12, i => [120 - i * 16]), dynasty:true}, weekNone:{at:MON, then:1, rivals:many(3, () => [-30])},
  month:{at:'2026-12-01T08:05', then:1, dynasty:true, rivals:[['Katie', 40, [60, -30, 45, 20]]]}, monthLost:{at:'2026-12-01T08:05', then:1, dynasty:true, rivals:[['Katie', 40, [-60, 30, -45, -20]]]}, month3:{at:'2026-12-01T08:05', then:1, dynasty:true, rivals:many(3, i => [[60, 30, -40][i]], 40)}, month5:{at:'2026-12-01T08:05', then:1, dynasty:true, rivals:many(5, i => [80 - i * 30], 40)}, month8:{at:'2026-12-01T08:05', then:1, dynasty:true, rivals:many(8, i => [95 - i * 20], 40)}, month12:{at:'2026-12-01T08:05', then:1, dynasty:true, rivals:many(12, i => [120 - i * 16], 40)}, monthFew:{at:'2026-12-01T08:05', then:1, dynasty:true, rivals:many(3, i => [[60, -30, -40][i]], 40)},
  champion:{then:1, rivals:[['Katie', 40, [60, -30, 45, 20]]]}, champion2:{then:1, rivals:many(3, i => [[60, 30, -40][i]], 40)},
};
(async () => {
  fs.mkdirSync(out, {recursive:true});
  const b = await chromium.launch({args:['--allow-file-access-from-files', '--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader']});
  const p = await b.newPage({viewport:{width:W, height:H}, deviceScaleFactor:+process.env.SCALE || 1});
  p.on('pageerror', e => console.log('ERROR', e.message)); p.on('console', m => /reveal scene|GL|error/i.test(m.text()) && !/ERR_FAILED|ReadPixels|swiftshader/i.test(m.text()) && console.log(m.text().slice(0, 300)));
  await p.route(/^https?:/, r => r.abort()); await p.addInitScript(() => { window.SCENE_KEEP = true; });
  for (const name of names === 'all' ? Object.keys(CASES) : names.split(',')) {
    const c = CASES[name], T = times.split(',');
    await p.clock.setFixedTime(new Date((c.at || FRI) + ':00')); await p.goto('file://' + path.resolve(__dirname, '../friends/index.html'));
    await p.evaluate(([s, o]) => { eval(s + ';window.seed = seed'); seed({seen:o.then ? true : false, ...o}); const d = resultDay();
      if (o.mine) S.mine[d] = o.mine; if (o.theirs) S.matches.forEach((m, i) => { S.res[m.code][d] = o.theirs[i]; });
      S.champ = {}; if (!/champ/.test(o.name)) S.matches.forEach(m => { S.champ[m.code] = {by:'me'}; }); S.seen = d; save(); }, [seedSrc, {...c, name}]);
    await p.reload(); await p.waitForTimeout(500);
    // Drawn by hand, one frame at a time: the app's own loop is held still.
    const t0 = Date.now();
    await p.evaluate(async then => { window.requestAnimationFrame = () => 0; const d = resultDay(), rs = rivals().filter(m => pair(m, d)); closeReveal();
      if (then) { revealDay = d; const q = sceneQueue(d, rs); sceneQ = q.slice(-1); sceneNext(); } else showReveal(d);
      for (let i = 0; i < 400 && !(sceneOn && sceneOn.built); i++) await new Promise(r => setTimeout(r, 50)); }, c.then);
    for (const t of T) {
      await p.evaluate(([t, per]) => { const len = PR.beats().len, x = t === 'seal' ? -5 : t === 'end' ? len + .6 : +t; PR.draw(per ? Math.max(0, x) : PR.TAP + x); }, [t, !!c.then]);
      await p.screenshot({path:`${out}/${name}${T.length > 1 ? '_' + t : ''}.png`}); }
    console.log(name, Date.now() - t0, 'ms');
  }
  await b.close();
})();
