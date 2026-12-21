const { chromium } = require('playwright');
(async () => {
  const b = await chromium.launch();
  const mk = async (u) => { const c = await b.newContext({httpCredentials:{username:u,password:'pw'}, viewport:{width:390,height:800}}); return c.newPage(); };
  const ann = await mk('ann'), bob = await mk('bob');
  const url = 'http://localhost:8099/edit/team/onboarding.md';
  await ann.goto(url); await bob.goto(url);
  await ann.waitForFunction(() => document.getElementById('status').textContent.includes('2 editing'));
  // ann types at the start, bob at the end, at the same time
  await ann.click('#src'); await ann.keyboard.press('Control+End');
  await bob.click('#src'); await bob.keyboard.press('Control+End');
  await Promise.all([ann.keyboard.type('Ann was here. ', {delay: 15}), bob.keyboard.type('\nBob adds a line 🙂', {delay: 15})]);
  await ann.waitForTimeout(500);
  const a = await ann.inputValue('#src'), bb = await bob.inputValue('#src');
  console.log('converged:', a === bb, '| starts:', JSON.stringify(a.slice(0,30)), '| ends:', JSON.stringify(a.slice(-22)));
  await ann.screenshot({path:'ann.png'});
  await b.close(); return;  await bob.waitForFunction(() => document.getElementById('pubmsg').textContent.length > 0);
  console.log('publish:', await bob.textContent('#pubmsg'));
  await b.close();
})();
