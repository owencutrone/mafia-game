// node tools/portraits/render.js : SVG -> 256px PNG, plus contact sheet (sheet.png) if --sheet
const { chromium } = require('playwright'); const fs = require('fs'); const path = require('path');
const dir = path.join(__dirname, '..', '..', 'assets', 'portraits');
(async () => {
  const b = await chromium.launch(); const p = await b.newPage({ viewport: { width: 192, height: 256 } });
  const files = fs.readdirSync(dir).filter(f => f.endsWith('.svg'));
  for (const f of files) {
    await p.setContent(`<body style="margin:0;background:transparent">${fs.readFileSync(path.join(dir, f), 'utf8')}</body>`);
    await p.screenshot({ path: path.join(dir, f.replace('.svg', '_hi.png')), omitBackground: true });
  }
  await b.close(); console.log(files.length, 'hi-res renders');
})();
