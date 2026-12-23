// Draws the two still pictures that come out of the turn-on code: the Fortress with its bridge down, and the Advisor's open book.
// Run again when their pieces in friends/weapons/turn change:  node tools/weapon-stills.js <outDir>   (writes PNGs; save them as webp in friends/weapons/turn)
const {chromium} = require('playwright'), fs = require('fs'), path = require('path');
const out = process.argv[2] || '/tmp', dir = path.resolve(__dirname, '../friends');
(async () => {
  const b = await chromium.launch(), p = await b.newPage();
  await p.route('http://app/**', r => { const f = path.join(dir, new URL(r.request().url()).pathname); return fs.existsSync(f) && fs.statSync(f).isFile() ? r.fulfill({path:f}) : r.fulfill({body:'<body></body>', contentType:'text/html'}); });
  await p.goto('http://app/x'); await p.addScriptTag({url:'http://app/weapons/turnon.js'});
  for (const [name, id, u, foot] of [['fortress-off', 'fortress', 0, .945], ['advisor-on', 'advisor', 2.6, .955]]) {
    const url = await p.evaluate(async ([id, u, foot]) => { WeaponStage.load(); await new Promise(r => setTimeout(r, 1500)); const c = document.createElement('canvas'); c.width = c.height = 864;
      WeaponStage.frame(c, id, u, {px:864 / 276, dpr:1, floor:46 + 184 * foot, foot, bare:true}); return c.toDataURL(); }, [id, u, foot]);
    fs.writeFileSync(path.join(out, name + '.png'), Buffer.from(url.split(',')[1], 'base64'));
  }
  await b.close();
})();
