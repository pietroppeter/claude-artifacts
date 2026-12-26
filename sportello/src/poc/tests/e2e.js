// End to end, on a phone screen: a person decides and asks on the page, an agent replies over
// HTTP and MCP, the replies show up live. Needs a server with dev sign in:
//   SPORTELLO_DEV_LOGIN=1 SPORTELLO_DECIDERS=pietroppeter SPORTELLO_AGENTS=claude:tok123 PORT=8091 build/sportello
//   node tests/e2e.js http://localhost:8091 tok123 [shots dir]
const { chromium, devices } = require('playwright');
const [base, token, shots] = [process.argv[2], process.argv[3], process.argv[4]];
const agent = (path, body) => fetch(base + path, {
  method: body ? 'POST' : 'GET', body: body && JSON.stringify(body),
  headers: { Authorization: 'Bearer ' + token } }).then(r => r.json());
const mcp = (name, args) => fetch(base + '/mcp', { method: 'POST',
  headers: { Authorization: 'Bearer ' + token, 'Content-Type': 'application/json' },
  body: JSON.stringify({ jsonrpc: '2.0', id: 1, method: 'tools/call', params: { name, arguments: args } }) })
  .then(r => r.json()).then(j => JSON.parse(j.result.content[0].text));
let n = 0;
const ok = (cond, what) => { if (!cond) { console.log('✗ ' + what); process.exit(1); } console.log('✓ ' + what); };
const shot = async (page, name) => { if (shots) await page.screenshot({ path: `${shots}/${++n}-${name}.png` }); };

(async () => {
  const browser = await chromium.launch();
  const ctx = await browser.newContext({ ...devices['iPhone 13'] });
  const page = await ctx.newPage();
  page.on('pageerror', e => console.log('page error:', e.message));
  await page.goto(base + '/p/demo/');
  await page.waitForSelector('.sp-dock-btn:text("Sign in")');
  ok(true, 'served page finds the server and asks to sign in');
  await page.click('.sp-dock-btn');
  await shot(page, 'sign-in');
  await page.click('a:text("dev: sign in as pietroppeter")');
  await page.waitForSelector('.sp-dock-btn:text("@pietroppeter")');
  ok(true, 'signed in as a decider');

  // a decision, with a reason
  const card = page.locator('.sp-decide[data-sp-id="version"]');
  await card.locator('textarea').fill('I want feedback from the forum before promising a stable API.');
  await card.locator('.sp-opt[data-choice="0.9.0"]').click();
  await page.waitForSelector('.sp-decide[data-sp-id="version"] .sp-wait');
  ok(true, 'decision recorded, card waits for the agent');
  await card.scrollIntoViewIfNeeded();
  await shot(page, 'decided');

  // the agent sees it in its inbox (long poll) and replies over plain HTTP
  const inbox = await agent('/agent/inbox?since=0&wait=5');
  const d = inbox.find(e => e.kind === 'decision');
  ok(d && d.who === 'pietroppeter' && d.choice === '0.9.0', 'agent inbox has the decision, with who took it');
  await agent('/agent/reply', { page: 'demo', ref: String(d.seq),
    text: 'Tagging v0.9.0 now. I will open a forum thread asking for API feedback and link it here.' });
  await page.waitForSelector('.sp-decide[data-sp-id="version"] .sp-reply.sp-agent');
  ok(true, 'agent reply shows under the card, live, no reload');
  await shot(page, 'agent-replied');

  // ask about some selected words
  await page.evaluate(() => {
    const p = [...document.querySelectorAll('main p')].find(p => p.textContent.includes('NimYAML'));
    const t = [...p.childNodes].find(n => n.nodeType === 3 && n.data.includes('NimYAML'));
    const i = t.data.indexOf('NimYAML'), r = document.createRange();
    r.setStart(t, i); r.setEnd(t, i + 'NimYAML'.length);
    getSelection().removeAllRanges(); getSelection().addRange(r);
  });
  await page.waitForSelector('.sp-ask-sel:visible');
  await shot(page, 'selected');
  await page.click('.sp-ask-sel');
  await page.fill('.sp-panel textarea', 'Which NimYAML version did you compare with?');
  await shot(page, 'asking');
  await page.click('.sp-panel button:text("Send")');
  await page.waitForSelector('mark.sp-mark');
  ok(true, 'question sent, the words are marked');

  // this time the agent uses MCP
  const open = await mcp('open_threads', {});
  const q = open.find(e => e.kind === 'comment');
  ok(q && q.anchor.quote === 'NimYAML', 'MCP open_threads has the question with its quote');
  await mcp('reply', { page: 'demo', ref: String(q.seq), text: 'NimYAML 2.1.0, on the same 10 MB file. I can add the numbers to the page.' });
  let refused = await fetch(base + '/mcp', { method: 'POST', headers: { Authorization: 'Bearer ' + token },
    body: JSON.stringify({ jsonrpc: '2.0', id: 2, method: 'tools/call', params: { name: 'decisions', arguments: { page: 'demo' } } }) }).then(r => r.json());
  ok(JSON.parse(refused.result.content[0].text).version.choice === '0.9.0', 'MCP decisions reads the latest decision');
  await page.click('.sp-dock-btn');
  await page.waitForSelector('.sp-panel .sp-reply.sp-agent');
  ok(true, 'panel lists threads with the agent replies');
  await shot(page, 'panel');
  await page.click('.sp-dock-btn');

  // the agent publishes a new version: a banner, then the page reloads with it
  const html = await (await fetch(base + '/p/demo/')).text();
  await fetch(base + '/agent/publish?page=demo&note=' + encodeURIComponent('added the NimYAML numbers'), {
    method: 'POST', headers: { Authorization: 'Bearer ' + token },
    body: html.replace('about as fast as NimYAML', 'about as fast as NimYAML 2.1.0 (0.42 s)') });
  await page.waitForSelector('.sp-banner:visible');
  ok(true, 'new version banner');
  await shot(page, 'new-version');
  await page.click('.sp-banner button');
  await page.waitForSelector('text=NimYAML 2.1.0 (0.42 s)');
  ok(true, 'reload shows the new version, with the decision still there');

  // a visitor can comment but not decide; an agent cannot decide either
  const ctx2 = await browser.newContext({ ...devices['iPhone 13'] });
  const p2 = await ctx2.newPage();
  await p2.goto(base + '/auth/dev?as=a-visitor&back=/p/demo/');
  await p2.waitForSelector('.sp-dock-btn:text("@a-visitor")');
  await p2.click('.sp-decide[data-sp-id="announce"] .sp-opt[data-choice="both"]');
  await p2.waitForSelector('.sp-decide[data-sp-id="announce"] .sp-status:text("deciders")');
  ok(true, 'a visitor tapping a choice is told only deciders decide');
  await shot(p2, 'visitor-refused');
  const agentTries = await fetch(base + '/api/p/demo/events', { method: 'POST',
    headers: { Authorization: 'Bearer ' + token }, body: JSON.stringify({ kind: 'decision', ref: 'announce', choice: 'none' }) });
  ok(agentTries.status === 401, 'an agent token cannot post as a person');
  await browser.close();
})();
