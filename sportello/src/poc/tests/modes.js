// The same page outside a sportello server: as a claude.ai artifact (window.claude mocked with
// the `comments` capability's shape) and as a plain file (notes kept, copied for a chat).
//   node tests/modes.js seed/demo.html
const { chromium, devices } = require('playwright');
const path = require('path');
const url = 'file://' + path.resolve(process.argv[2]);
const ok = (c, what) => { if (!c) { console.log('✗ ' + what); process.exit(1); } console.log('✓ ' + what); };
(async () => {
  const browser = await chromium.launch();
  // 1. claude.ai artifact
  let ctx = await browser.newContext({ ...devices['iPhone 13'] });
  await ctx.addInitScript(() => {
    window.sent = []; window.composer = 0;
    const comments = {
      canSendToClaude: async () => 'available',
      anchorFor: async el => ({ path: el.dataset.spId || el.tagName, x: 1, y: 2 }),
      sendToClaude: async o => { window.sent.push(o); return { threadId: 't1', commentId: 'c1' }; },
      create: async o => ({ threadId: 't2', commentId: 'c2' }),
      openComposer: async t => { window.composer++; return { opened: true }; } };
    window.claude = { use: name => new Promise(r => setTimeout(() => r(name === 'comments' ? comments : null), 300)) };
  });
  let page = await ctx.newPage();
  page.on('pageerror', e => console.log('page error:', e.message));
  await page.goto(url);
  await page.waitForSelector('.sp-dock-btn:text("Talking to Claude")');
  ok(true, 'artifact: comments capability found');
  await page.fill('.sp-decide[data-sp-id="version"] textarea', 'feedback first');
  await page.click('.sp-decide[data-sp-id="version"] .sp-opt[data-choice="0.9.0"]');
  await page.waitForSelector('.sp-decide[data-sp-id="version"] .sp-status:text("Sent to Claude")');
  const sent = await page.evaluate(() => window.sent);
  ok(sent.length === 1 && sent[0].anchor.path === 'version' && sent[0].text.includes('0.9.0') &&
     sent[0].text.includes('feedback first'), 'artifact: a tap is sendToClaude, anchored on its card, with choice and reason');
  await page.evaluate(() => {
    const p = [...document.querySelectorAll('main p')].find(p => p.textContent.includes('NimYAML'));
    const r = document.createRange(); r.selectNodeContents(p); getSelection().removeAllRanges(); getSelection().addRange(r);
  });
  await page.click('.sp-ask-sel');
  ok(await page.evaluate(() => window.composer) === 1, "artifact: selected words open the shell's own composer");
  await ctx.close();
  // 2. a plain file
  ctx = await browser.newContext({ ...devices['iPhone 13'], permissions: ['clipboard-read', 'clipboard-write'] });
  page = await ctx.newPage();
  await page.goto(url);
  await page.waitForTimeout(500);
  await page.click('.sp-decide[data-sp-id="announce"] .sp-opt[data-choice="forum"]');
  await page.fill('.sp-ask textarea', 'thank the alias bug reporter');
  await page.click('.sp-ask button');
  await page.waitForSelector('.sp-dock-btn:text("Copy 2 for chat")');
  ok(true, 'file: two notes kept');
  await page.reload();
  await page.waitForSelector('.sp-dock-btn:text("Copy 2 for chat")');
  ok(true, 'file: notes survive a reload');
  await page.click('.sp-dock-btn');
  const text = await page.inputValue('.sp-panel textarea');
  ok(text.includes('Decision on “Where should the agent announce it?” (announce): forum') && text.includes('```yaml'),
     'file: one message to paste, readable and with a YAML block');
  if (process.argv[3]) await page.screenshot({ path: process.argv[3] });
  await browser.close();
})();
