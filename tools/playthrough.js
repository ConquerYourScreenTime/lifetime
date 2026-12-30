// Plays through every screen of friends/index.html before an upload to Apple (Matthew 2026-12-21).
// For each kind of player it opens every tab and taps every button, then every button on what that opened (two taps deep;
// three on small screens), looking for script errors, blank pages, dead buttons, broken text and screens with no way back.
//   node tools/playthrough.js [outDir] [part/parts]      PT_MS=30000 looks longer in each tab; PT_ONLY='name|name' picks players.
// The whole run, 14 at a time (about 3 minutes): for i in $(seq 0 13); do node tools/playthrough.js /tmp/playthrough $i/14 & done; wait
// Runs in Chromium with the app's pretend Screen Time and a pretend server. Test tools are hidden, as in the store build.
// Not covered: anything only an iPhone runs (Screen Time counts, Apple's pickers, shields, purchases, notifications, widgets).
const {chromium} = require('playwright'), fs = require('fs'), path = require('path');
const out = process.argv[2] || '/tmp/playthrough', [part, parts] = (process.argv[3] || '0/1').split('/').map(Number);
const FILE = 'file://' + path.resolve(__dirname, '../friends/index.html');

// A player: when it is, their rivals [name, days since the first battle, daily margins (their score = mine - margin)], invites waiting, extras.
const W = '2026-12-23T14:00', wins = [40, -30, 60, 25, 0, 80, -15], P = [];
const add = (name, o) => P.push({name, at:W, rivals:[], waiting:0, dynasty:false, seen:true, ...o});
for (const dyn of [false, true]) {
  const t = dyn ? 'Dynasty, ' : '';
  add(t + 'no rivals, no invites', {dynasty:dyn});
  add(t + 'no rivals, one invite waiting', {dynasty:dyn, waiting:1});
  add(t + 'one rival, first day', {dynasty:dyn, rivals:[['Katie', 0, wins]]});
  add(t + 'one rival', {dynasty:dyn, rivals:[['Katie', 20, wins]]});
  add(t + 'three rivals, one new, one invite', {dynasty:dyn, waiting:1, rivals:[['Katie', 20, wins], ['Your friend', 0, wins], ['Pat', 9, [-50, -20]]]});
  add(t + 'three rivals, before 8 AM', {dynasty:dyn, at:'2026-12-23T06:30', rivals:[['Katie', 20, wins], ['Sam', 3, wins], ['Pat', 9, [-50, -20]]]});
  add(t + 'one rival, before 8 AM Monday', {dynasty:dyn, at:'2026-12-21T06:30', rivals:[['Katie', 20, wins]]});
  add(t + 'one rival, Monday', {dynasty:dyn, at:'2026-12-21T09:00', rivals:[['Katie', 20, wins]]});
  add(t + 'full ranks', {dynasty:dyn, rivals:Array.from({length: dyn ? 12 : 6}, (_, i) => ['Rival ' + (i + 1), 5 + i, [30 - i * 10, 20]])});
  add(t + 'New Year, two rivals', {dynasty:dyn, at:'2027-01-01T10:00', rivals:[['Katie', 25, wins], ['Sam', 12, [10, -90]]]});
}
add('no rivals, New Year', {at:'2027-01-02T10:00'});
add('rival whose results are late', {rivals:[['Katie', 9, wins]], late:true});
add('a rivalry that ended', {rivals:[['Katie', 9, wins], ['Sam', 9, wins]], ended:1});
add('the only rivalry ended', {rivals:[['Katie', 9, wins]], ended:1});
add('Dynasty ended with nine rivals', {rivals:Array.from({length:9}, (_, i) => ['Rival ' + (i + 1), 12, [20 - i * 8]]), paid:true});
add('full ranks, one rival and five waiting', {waiting:5, rivals:[['Katie', 20, wins]]});
add('full ranks, free week over', {weekOver:true, rivals:Array.from({length:6}, (_, i) => ['Rival ' + (i + 1), 12, [20 - i * 8]])});
add('full ranks, six waiting', {waiting:6});
add('free week running', {rivals:Array.from({length:5}, (_, i) => ['Rival ' + (i + 1), 12, [20 - i * 8]]), grant:true});
add('very long names', {rivals:[['Bartholomewthegreat1', 9, wins], ['Wwwwwwwwwwwwwwwwwwww', 0, wins]]});
add('one rival, all weapons on', {dynasty:true, rivals:[['Katie', 20, wins]], weapons:true});
add('yearly subscriber', {dynasty:true, paying:true, rivals:[['Katie', 20, wins]]});
// The first days after setup (handoff 171): the first orders, one after the other, and the first morning without the friend.
add('first orders, nothing done', {orders:{}, day:0});
add('first orders, challenge sent', {orders:{}, day:0, waiting:1});
add('first orders, challenge sent, Dynasty', {orders:{}, day:0, waiting:1, dynasty:true});
add('first orders, joined a friend', {orders:{}, day:0, rivals:[['Your friend', 0, wins]]});
add('first orders, no notifications', {orders:{challenge:1, sentry:1, heard:'off'}, day:0, waiting:1});
add('first orders, results waiting', {orders:{challenge:1}, seen:false, rivals:[['Katie', 1, wins]]});
add('first orders, late in the evening', {orders:{challenge:1, sentry:1, heard:1}, day:0, waiting:1, at:'2026-12-23T22:30'});
add('first morning, friend not here yet', {orders:{challenge:1, heard:1}, day:1, waiting:1, at:'2026-12-23T08:10'});
add('first morning, three waiting, very long name', {day:1, waiting:3, long:true});
// The morning results, shown the moment the app opens.
for (const [n, m] of [['win', [60]], ['loss', [-60]], ['tie', [0]], ['both unbroken', 'perfect']]) {
  add('8 AM results, one rival, ' + n, {seen:false, rivals:[['Katie', 9, m]]});
  add('8 AM results, three rivals, ' + n, {seen:false, rivals:[['Katie', 9, m], ['Sam', 9, m], ['Pat', 9, m === 'perfect' ? m : [15]]]});
}
add('8 AM Monday results', {seen:false, at:'2026-12-21T08:05', rivals:[['Katie', 20, wins], ['Sam', 20, [-40]]], dynasty:true});
add('first of the month results', {seen:false, at:'2026-12-01T08:05', rivals:[['Katie', 35, wins]], dynasty:true});
add('January 1 results', {seen:false, at:'2027-01-01T08:05', rivals:[['Katie', 35, wins]], dynasty:true});
for (const [n, o] of [['one rival', {rivals:[['Katie', 9, wins]]}], ['one rival, unbroken', {rivals:[['Katie', 9, 'perfect']]}], ['twelve rivals', {rivals:Array.from({length:12}, (_, i) => ['Rival ' + (i + 1), 12, [20 - i * 8]]), dynasty:true}],
  ['Monday', {at:'2026-12-21T08:05', rivals:[['Katie', 20, wins], ['Sam', 20, [-40]]]}], ['first of the month', {at:'2026-12-01T08:05', rivals:[['Katie', 35, wins]], dynasty:true}]]) add('8 AM results without 3D, ' + n, {seen:false, flat:true, ...o});
add('several days missed', {seen:4, rivals:[['Katie', 20, wins], ['Sam', 20, [-40, 20]]]});
// Setup, each step.
add('setup welcome without 3D', {step:'welcome', flat:true}); add('setup welcome, code box', {step:'welcome', typed:true}); add('setup ready, invite not sent', {step:'ready', waiting:1, unsent:true});
for (const s of ['welcome', 'invited', 'wake', 'turn', 'connect', 'tiers', 'ready']) for (const inv of [false, true]) add(`setup ${s}${inv ? ', invited' : ''}`, {step:s, rivals: inv && s !== 'invited' && s !== 'welcome' ? [['Your friend', 0, wins]] : [], code: s === 'invited'});

// Runs inside the page: builds the player's save.
function seed(o){
  S = {}; migrate(); S.crests = {}; S.res = {}; S.sentTo = {}; S.mine = {}; S.matches = []; S.nAnswered = true; S.age = {status:'not-required'};
  S.me = {uid:'me', token:'t', refresh:'r', exp:Date.now() + 36e8};
  const d = fakeST._d(); d.auth = true; d.ready = true; d.since = addDays(today(), -40); d.tiers = {red:2, orange:2};
  if (o.step) { S.setup = false; S.setupStep = o.step; if (o.code) S.pendingCode = 'JOINME'; if (o.typed) S.showCode = true; } else { S.setup = true; S.setupAt = nowSec() - 40 * 86400; }
  const unbroken = o.rivals.some(r => r[2] === 'perfect');
  for (let i = 1; i <= 40; i++) { const day = addDays(today(), -i), red = unbroken && i === 1 ? 0 : 15 * (3 + i * 7 % 6), orange = unbroken && i === 1 ? 0 : 30; d.min[day] = {red, orange}; S.mine[day] = points({red, orange}); }
  d.min[today()] = {red:45, orange:30};
  window.DOCS = {};
  o.rivals.forEach(([name, days, m], k) => {
    const code = 'RIVAL' + 'ABCDEFGHJKLM'[k], x = {code, name, role: k % 2 ? 'b' : 'a', other:'u' + k, active:true, startDay:addDays(today(), -days), made:addDays(today(), -days), checked:today()};
    S.matches.push(x); const r = S.res[code] = {}, sent = S.sentTo[code] = {};
    for (let i = 1; i <= Math.min(days, 40); i++) { const day = addDays(today(), -i); sent[day] = true; if (o.late && i < 3) continue; r[day] = m === 'perfect' ? (i === 1 ? 1000 : 700) : Math.max(0, Math.min(1000, S.mine[day] - m[i % m.length])); }
    if (o.ended && k === 0) { x.ended = true; x.active = false; }
    DOCS['matches/' + code] = {fields:{a:{stringValue:'me'}, b:{stringValue:'u' + k}, startDay:{stringValue:x.startDay}, ended:{booleanValue:!!x.ended}}};
  });
  if (o.day != null) { d.since = addDays(today(), -o.day); S.setupAt = nowSec() - o.day * 86400 - 1800; d.min[today()] = {red:0, orange:15}; }
  if (o.orders) S.orders = o.orders;
  for (let i = 0; i < o.waiting; i++) { S.matches.push({code:'WAITS' + 'ABCDEF'[i], name: o.long && !i ? 'Bartholomewthegreat1' : 'Lee', role:'a', active:false, startDay:'', made:addDays(today(), -1)}); DOCS['matches/WAITS' + 'ABCDEF'[i]] = {fields:{a:{stringValue:'me'}, b:{stringValue:''}, startDay:{stringValue:''}, ended:{booleanValue:false}}}; }
  DOCS['matches/JOINME'] = {fields:{a:{stringValue:'friend'}, b:{stringValue:''}, startDay:{stringValue:''}, ended:{booleanValue:false}}};
  if (o.dynasty) { d.dyn = S.dyn = {active:true, plan:'year', expires:Date.now() + 3e10, since:Date.now() - 30 * 864e5}; S.dynastySince = addDays(today(), -30); S.everPaid = true; S.dynWas = true; }
  if (o.paying) d.dyn = S.dyn = {active:true, plan:'year', expires:Date.now() + 7e9, since:Date.now() - 864e5, sub:{renews:true}};
  if (o.paid) { S.everPaid = true; S.dynastySince = addDays(today(), -30); }
  if (o.grant) { S.grantClaimed = today(); S.grant = {start:Date.now() - 2 * 864e5, end:Date.now() + 5 * 864e5}; }
  if (o.weekOver) { S.grantClaimed = addDays(today(), -9); S.grant = {start:Date.now() - 9 * 864e5, end:Date.now() - 2 * 864e5}; }
  if (o.weapons) { const w = fakeST._w(); d.wlist = {apps:4, cats:1, webs:1, open:2, max:50}; w.sentry = {mode:'all', apps:3, since:today()}; w.banish = nowSec() + 36e3; w.cease = [{name:'Evening', on:true, start:1200, end:1320, days:'all'}]; w.treasury = w.treasuryNow = 60; w.herald = true; d.wall = nowSec() + 5400; }
  if (o.unsent) S.matches.forEach(m => m.unsent = true);
  S.seen = o.seen === true ? resultDay() : addDays(resultDay(), -(o.seen || 1));
  save(); localStorage.setItem('ptdocs', JSON.stringify(DOCS));
}
// Runs inside the page: goes back to the saved player, follows a path of taps, and reports what is on screen.
function tools(){
  testMode = () => false; demoTools = () => ''; window.DOCS = JSON.parse(localStorage.getItem('ptdocs') || '{}');
  const real = window.fetch;
  window.fetch = async (u, o = {}) => { u = String(u); const ok = j => new Response(JSON.stringify(j), {status:200});
    if (/identitytoolkit/.test(u)) return ok({localId:'me', refreshToken:'r', idToken:'t', expiresIn:'3600'});
    if (/securetoken/.test(u)) return ok({id_token:'t', refresh_token:'r', expires_in:'3600'});
    if (/firestore/.test(u)) { const k = decodeURIComponent(u.split('/documents/')[1] || '').split('?')[0], m = o.method || 'GET';
      if (m === 'PATCH') { const f = JSON.parse(o.body || '{}').fields || {}; DOCS[k] = {fields:{...((DOCS[k] || {}).fields || {}), ...f}}; return ok(DOCS[k]); }
      if (m === 'DELETE') { delete DOCS[k]; return ok({}); }
      return DOCS[k] ? ok(DOCS[k]) : /\/(days|salutes)$/.test(k) ? ok({documents:[]}) : new Response('{}', {status:404}); }
    return real(u, o); };
  window.LEFT = 0; navigator.share = async () => { LEFT++; }; try { Object.defineProperty(navigator, 'clipboard', {value:{readText:async () => '', writeText:async () => {}}}); } catch(e) {}
  window.open = () => { LEFT++; return null; }; document.addEventListener('click', e => { const a = e.target.closest && e.target.closest('a[href]'); if (a) { e.preventDefault(); LEFT++; } });
  const vis = e => { const r = e.getBoundingClientRect(), c = getComputedStyle(e); return r.width > 0 && r.height > 0 && c.visibility !== 'hidden' && +c.opacity > .05; };
  const top = () => $('#sheet') || $('#reveal') || [...document.querySelectorAll('.reveal,.overlay')].pop() || $('#page') || $('#app');
  window.PT = {
    errs:[], base:'',
    snap(){ this.base = JSON.stringify(S); this.docs = JSON.stringify(DOCS); this.kc = {...localStorage}; },
    reset(){ document.querySelectorAll('.toast,.overlay,.reveal,#sheet,#reveal,#page').forEach(e => e.remove()); S = JSON.parse(this.base); DOCS = JSON.parse(this.docs); localStorage.clear(); for (const k in this.kc) localStorage.setItem(k, this.kc[k]);
      for (const k of Object.keys(pageState)) delete pageState[k]; Object.assign(pageState, {tab:'week', rival:null}); crestDraft = null; busy = false; setupTier = 0; render(); scrollTo(0, 0); this.errs.length = 0; },
    top, taps(){ const t = top(), all = [...t.querySelectorAll('button,a,[onclick],select,input[type=checkbox],input[type=range]')].filter(e => vis(e) && !e.disabled && !e.closest('button button')); return all; },
    label(e){ return ((e.innerText || '').trim().replace(/\s+/g, ' ') || e.getAttribute('aria-label') || e.id || e.className || e.tagName).slice(0, 44); },
    state(){ const t = top(); return t.innerHTML.replace(/<svg[\s\S]*?<\/svg>/g, '').replace(/\d+/g, '#') + document.querySelectorAll('.toast').length + '|' + document.querySelectorAll('.on').length + '|' + JSON.stringify(S).length + '|' + LEFT; },
    sig(){ return (top().id || top().className) + ':' + (top().innerText || '').replace(/\d+/g, '#').replace(/\s+/g, ' ').slice(0, 400); },
    check(){ const t = top(), x = t.innerText || '', p = []; const bad = x.match(/.{0,20}(undefined|NaN|\[object|\bnull\b|Infinity|\$\{).{0,20}/); if (bad) p.push('broken text: ' + bad[0]); const tag = x.match(/<\/?(span|b|div|i|br|button|svg)\b.{0,30}/); if (tag) p.push('code showing as text: ' + tag[0]);
      if (x.replace(/\s/g, '').length < 25 && !t.querySelector('canvas,img')) p.push('nearly empty: "' + x.trim().slice(0, 40) + '"');
      for (const e of this.taps()) { const r = e.getBoundingClientRect(); if (r.bottom <= innerHeight + 2) continue;   // below the screen is fine only if something scrolls to it
        let q = e, ok = false; while ((q = q.parentElement)) { const c = getComputedStyle(q); if (q === document.documentElement || (/auto|scroll/.test(c.overflowY) && q.scrollHeight > q.clientHeight)) { ok = true; break; } if (c.position === 'fixed') break; }
        if (!ok) { p.push('out of reach below the screen: ' + this.label(e)); break; } }
      if (!this.taps().length && !$('#tabbar')) p.push('no way back');
      for (const e of t.querySelectorAll('h1,h2,p,b,button,div.d,.lbl,.card')) { if (!vis(e)) continue; const r = e.getBoundingClientRect(); if ((r.right > innerWidth + 2 || r.left < -2) && !e.closest('[aria-hidden]') && r.width < 1000) { let q = e, clip = false; while ((q = q.parentElement) && q !== document.body) if (/auto|scroll|hidden|clip/.test(getComputedStyle(q).overflowX) && q !== t) { clip = true; break; } if (!clip) { p.push('off the side: ' + this.label(e)); break; } } }
      const w = document.createTreeWalker(t, 4), rg = document.createRange();
      while (w.nextNode()) { const n = w.currentNode, e = n.parentElement; if (!n.data.trim() || !e || e.closest('svg,canvas,style,script') || !vis(e)) continue;
        const c = getComputedStyle(e), short = c.textOverflow === 'ellipsis' && e.scrollWidth > e.clientWidth + 1 && !/^(Bartholomew|Wwww)/.test(n.data);
        if (short) { p.push('text cut short: ' + n.data.trim().slice(0, 40)); break; } if (c.textOverflow === 'ellipsis') continue;
        const box = e.closest('button,.card,.row') || t, a = box.getBoundingClientRect(); rg.selectNodeContents(n); const q = rg.getBoundingClientRect();
        if (q.right > a.right + 2 || q.left < a.left - 2) { p.push('text outside its box: ' + n.data.trim().slice(0, 40)); break; } }
      return p; },
  };
  addEventListener('error', e => PT.errs.push(e.message)); addEventListener('unhandledrejection', e => PT.errs.push('promise: ' + (e.reason && e.reason.message || e.reason)));
}
async function crawl([size, tab]){   // breadth first, two taps from each tab
  const wait = ms => new Promise(r => setTimeout(r, ms)), found = [], seen = new Set(), stop = Date.now() + size.ms; let taps = 0, left = 0; const shots = [];
  const roots = [[tab]];
  const queue = roots.map(r => ({path:r, names:[r[0] || (S.setup ? 'today' : 'setup')]}));
  const goTo = async path => { PT.reset(); if (path[0]) { goTab(path[0]); await wait(15); } for (const i of path.slice(1)) { const e = PT.taps()[i]; if (!e) return false; e.click(); await wait(45); } return true; };
  while (queue.length) {
    if (Date.now() > stop) { left = queue.length; break; }
    const {path, names} = queue.shift(); if (!await goTo(path)) continue;
    const sig = PT.sig(); if (seen.has(sig)) continue; seen.add(sig); shots.push({path, names});
    for (const p of [...PT.check(), ...PT.errs]) found.push(names.join(' > ') + ': ' + p);
    if (path.length > 2) continue;
    const n = PT.taps().length, did = new Set();
    for (let i = 0; i < n; i++) {
      if (Date.now() > stop) { left++; continue; }
      if (!await goTo(path)) break;
      const e = PT.taps()[i]; if (!e) continue; const nm = PT.label(e), kind = nm.replace(/(Rival )?\d[\d,]*/g, '#') + e.className; if (did.has(kind) || (path.length > 1 && e.closest('#tabbar'))) continue; did.add(kind); const before = PT.state(), on = e.classList.contains('on'); let moved = 0;
      const mo = new MutationObserver(() => moved++); mo.observe(document.body, {childList:true, subtree:true, attributes:true, characterData:true});
      try { e.click(); } catch(x) { PT.errs.push('tap: ' + x.message); } taps++; await wait(45); if (!moved && before === PT.state()) await wait(400); mo.disconnect();   // a slow answer is not a dead button
      const who = [...names, nm].join(' > ');
      for (const p of [...PT.check(), ...PT.errs]) found.push(who + ': ' + p);
      if (!moved && before === PT.state() && !on && e.tagName !== 'A' && !/^input|select/i.test(e.tagName)) found.push(who + ': nothing happened');
      if (!seen.has(PT.sig())) queue.push({path:[...path, i], names:[...names, nm]});
    }
  }
  return {found:[...new Set(found)], screens:seen.size, taps, left, shots};
}
(async () => {
  fs.mkdirSync(out, {recursive:true}); let bad = 0;
  // These let the 8 AM reveal's 3D scene load from a file and draw without a graphics card.
  const b = await chromium.launch({args:['--allow-file-access-from-files', '--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader']});
  const only = process.env.PT_ONLY && new RegExp('^(' + process.env.PT_ONLY + ')$'), list = P.map((o, k) => ({o, k})).filter(x => !only || only.test(x.o.name));
  for (let i = part; i < list.length; i += parts) {
    const {o, k} = list[i], small = k % 3 === 2, ctx = await b.newContext({viewport: small ? {width:375, height:667} : {width:402, height:874}, reducedMotion:'reduce'}), p = await ctx.newPage(), early = [];
    p.on('pageerror', e => early.push(e.message)); await p.route(/^https?:/, r => r.abort());
    await p.addInitScript(at => { const D = Date, off = new D(at + ':00').getTime() - D.now(); window.Date = class extends D { constructor(...a){ a.length ? super(...a) : super(D.now() + off); } static now(){ return D.now() + off; } }; }, o.at);
    await p.goto(FILE); await p.waitForTimeout(150); await p.evaluate(seed, o);
    // Opened again as this player, the way a phone would, then checked as it stands (the results, a page or setup).
    await p.reload(); await p.evaluate(tools); if (o.flat) await p.evaluate(() => { if (sceneOn) sceneOn.fail(Error('no 3D')); else { sceneBad = true; render(); } }); await p.waitForTimeout(600);
    const settled = () => p.waitForFunction(() => !sceneOn || sceneOn.built && !sceneOn.busy, null, {timeout:15000}).catch(() => {});   // the next picture is drawn
    await settled();
    const file = path.join(out, String(k).padStart(2, '0') + ' ' + o.name.replace(/[^\w, ]/g, ''));
    await p.screenshot({path:file + ' - 0 open.png'});
    const found = (await p.evaluate(() => PT.check())).filter(x => !/Pretend/.test(x)).map(x => 'on opening: ' + x);
    if (o.seen !== true && !o.step) {   // the results: tap through to the end
      for (let i = 0; i < 14 && await p.evaluate(() => !!document.querySelector('.reveal')); i++) {
        const t = await p.evaluate(() => { const l = PT.taps(), e = l.find(x => x.id === 'sealbtn') || l.find(x => /^(Done|Continue|Next)/.test(PT.label(x))) || l[l.length - 1]; if (!e) return ''; const n = PT.label(e); e.click(); return n; });
        await p.waitForTimeout(t === 'Break the seal' ? 1700 : 500); await settled(); await p.waitForTimeout(300);
        found.push(...(await p.evaluate(() => PT.check())).map(x => `results after "${t}": ` + x)); await p.screenshot({path:`${file} - r${i + 1}.png`});
        if (!t) { found.push('results: nothing to tap'); break; }
      }
      if (await p.evaluate(() => !!document.querySelector('.reveal'))) found.push('results: never closed');
      await p.evaluate(() => { S.seen = resultDay(); save(); });
    }
    await p.evaluate(() => PT.snap());
    const r = {screens:0, taps:0, left:0, found:[]};
    for (const tab of o.step ? [''] : ['', 'matches', 'armory', 'settings']) { const x = await p.evaluate(crawl, [{ms:Number(process.env.PT_MS || 8000)}, tab]); r.screens += x.screens; r.taps += x.taps; r.left += x.left; r.found.push(...x.found); }
    // Pictures of the main tabs, full length, to look at.
    if (!o.step) for (const t of ['', 'matches', 'armory', 'settings']) { await p.evaluate(t => { PT.reset(); if (t) goTab(t); }, t); await p.waitForTimeout(450);
      const h = await p.evaluate(() => { const a = document.querySelector('#page') || document.documentElement; return Math.min(4000, a.scrollHeight); }); await p.setViewportSize({width: small ? 375 : 402, height:Math.max(h, 600)}); await p.screenshot({path:`${file} - ${t || 'today'}.png`}); await p.setViewportSize({width: small ? 375 : 402, height: small ? 667 : 874}); }
    const all = [...new Set([...early.map(x => 'script error: ' + x), ...found, ...r.found])]; bad += all.length;
    console.log(`${all.length ? 'LOOK' : 'ok  '} ${o.name}: ${r.screens} screens, ${r.taps} taps${r.left ? ', ' + r.left + ' not reached' : ''}`); all.slice(0, 12).forEach(x => console.log('       ' + x));
    await ctx.close();
  }
  console.log(`part ${part}: ${bad} things to look at`); await b.close();
})();
