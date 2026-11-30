const { chromium } = require('playwright');
(async () => {
  const t0 = Date.now();
  const b = await chromium.launch();
  const t1 = Date.now();
  const p = await b.newPage({ viewport: { width: 1080, height: 1920 } });
  await p.setContent('<body style="margin:0;background:#05070A"><h1 style="color:#C4FF3F;font:700 90px sans-serif;padding:120px">WZ TEST</h1></body>');
  const t2 = Date.now();
  for (let i = 0; i < 30; i++) {
    await p.evaluate((i) => { document.querySelector('h1').style.transform = `translateX(${i*10}px)`; }, i);
    await p.screenshot({ path: `/workspaces/f_${String(i).padStart(3,'0')}.png` });
  }
  const t3 = Date.now();
  await p.screenshot({ path: '/workspaces/pw_still.png' });
  await b.close();
  console.log(JSON.stringify({ launch_ms: t1-t0, page_ms: t2-t1, frames30_ms: t3-t2, per_frame_ms: Math.round((t3-t2)/30) }));
})();
