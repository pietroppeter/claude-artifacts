const { chromium } = require('playwright');
(async () => {
  const b = await chromium.launch(); const p = await (await b.newContext({viewport:{width:390,height:800}})).newPage();
  p.on('pageerror', e => console.log('pageerror', e.message));
  await p.goto('http://localhost:8097/deploy.html');
  await p.click('text=Edit');
  await p.fill('#token', 'github_pat_TEST123'); await p.click('#load');
  await p.waitForFunction(() => document.getElementById('msg').textContent.startsWith('loaded'));
  await p.click('#src'); await p.keyboard.press('Control+End'); await p.keyboard.type('\nEdited on a phone, città 🙂');
  await p.click('#propose');
  await p.waitForFunction(() => document.getElementById('msg').textContent.includes('pull'));
  console.log('msg:', await p.textContent('#msg'));
  await p.screenshot({path:'static.png'});
  const r = await (await fetch('http://localhost:8098/_log')).json();
  console.log(r.log.join('\n')); for (const k in r.files) if (k.includes('@')) console.log(k, '→ ends with', JSON.stringify(r.files[k].slice(-30)));
  await b.close();
})();
