// node tools/portraits/render.js : SVG -> 256px PNG, plus contact sheet (sheet.png) if --sheet
const { chromium } = require('playwright'); const fs = require('fs'); const path = require('path');
const dir = path.join(__dirname, '..', '..', 'assets', 'portraits');
(async () => {
  const b = await chromium.launch(); const p = await b.newPage({ viewport: { width: 256, height: 256 } });
  const files = fs.readdirSync(dir).filter(f => f.endsWith('.svg'));
  for (const f of files) {
    await p.setContent(`<body style="margin:0">${fs.readFileSync(path.join(dir, f), 'utf8')}</body>`);
    await p.screenshot({ path: path.join(dir, f.replace('.svg', '.png')) });
  }
  const ids = [...new Set(files.map(f => f.replace(/_(neutral|happy|angry)\.svg$/, '')))];
  const cell = f => `<div style="display:inline-block;margin:4px;text-align:center;color:#e9c46a;font:14px serif"><img src="data:image/svg+xml;base64,${Buffer.from(fs.readFileSync(path.join(dir, f))).toString('base64')}" width=128><br>${f.replace('.svg','')}</div>`;
  const html = '<body style="margin:0;background:#1d120b;width:1560px">' + ids.map(i => cell(i + '_neutral.svg') + cell(i + '_happy.svg') + cell(i + '_angry.svg')).join('') + '</body>';
  const p2 = await b.newPage({ viewport: { width: 1560, height: 900 } });
  await p2.setContent(html); await p2.screenshot({ path: process.argv[2] || '/tmp/sheet.png', fullPage: true });
  await b.close(); console.log(files.length, 'pngs');
})();
