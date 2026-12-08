const { chromium } = require('playwright');
const fs = require('fs');
(async () => {
  const b = await chromium.launch();
  const p = await b.newPage({ deviceScaleFactor: 2, viewport: { width: 700, height: 420 } });
  for (const a of process.argv.slice(2)) {
    const [src, out] = a.split('=');
    await p.setContent('<body style="margin:0;background:#888">' + fs.readFileSync(src, 'utf8') + '</body>', { waitUntil: 'commit' });
    await p.waitForTimeout(500);
    await p.screenshot({ path: out, timeout: 60000 });
  }
  await b.close();
})();
