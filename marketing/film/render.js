// Renders the launch film. Needs Node, Playwright, Python with NumPy, and ffmpeg.
//   node marketing/film/render.js                 every version
//   node marketing/film/render.js film-9x16       one version
//   node marketing/film/render.js film-9x16 2.5   one still at 2.5 s, as PNG on disk
const { chromium } = require('playwright');
const fs = require('fs'), path = require('path'), os = require('os'), url = require('url');
const { spawn, execFileSync } = require('child_process');
const art = require('../app-store/studio/art'), HERE = __dirname, OUT = path.join(HERE, '..'), ROOT = path.join(OUT, '..'), FPS = 30;
const VERSIONS = {
  'film-9x16': { cut: 'film', W: 1080, H: 1920, file: 'Sova-Launch-Film.mp4' },
  'film-16x9': { cut: 'film', W: 1920, H: 1080, file: 'Sova-Launch-Film-16x9.mp4' },
  'teaser-9x16': { cut: 'teaser', W: 1080, H: 1920, file: 'Sova-Teaser.mp4' },
};
const icon = fs.readFileSync(path.join(OUT, 'brand/icons/Default.svg'), 'utf8').replace(/^[\s\S]*?<svg[^>]*>|<\/svg>\s*$/g, '');
const face = [['Bold', 700], ['ExtraBold', 800]].map(([n, w]) => `@font-face{font-family:Allo;font-weight:${w};src:url(${url.pathToFileURL(path.join(ROOT, `Shared/Fonts/Allo-${n}.otf`)).href})}`).join('');
async function open(browser, W, H) {
  const page = await browser.newPage({ viewport: { width: W, height: H } }), f = path.join(fs.mkdtempSync(path.join(os.tmpdir(), 'sova-film-')), 'p.html');
  const src = fs.readFileSync(require.resolve('../app-store/studio/art'), 'utf8').replace('module.exports =', 'window.ART =');
  fs.writeFileSync(f, `<!doctype html><meta charset="utf-8"><style>${face}*{box-sizing:border-box;margin:0}body{overflow:hidden;font-family:Allo;width:${W}px;height:${H}px;position:relative}</style><b style="font-weight:800">a</b><i style="font-weight:700">a</i><div id="f"></div><script>${src}\nconst ICON=${JSON.stringify(icon)};</script><script>${fs.readFileSync(path.join(HERE, 'scenes.js'), 'utf8')}</script>`);
  page.on('pageerror', e => { console.error(e.message); process.exitCode = 1; });
  await page.goto(url.pathToFileURL(f).href); await page.evaluate(() => document.fonts.ready);
  return page;
}
const shot = async (page, v, t, o) => { await page.evaluate(([c, t, W, H]) => { document.body.innerHTML = FILM.frame(c, t, W, H); }, [v.cut, t, v.W, v.H]); return page.screenshot(o); };
async function render(name, workers) {
  const v = VERSIONS[name], browser = await chromium.launch(), tmp = fs.mkdtempSync(path.join(os.tmpdir(), 'sova-render-'));
  const pages = await Promise.all(Array.from({ length: workers }, () => open(browser, v.W, v.H)));
  const [length, events] = await pages[0].evaluate(c => [FILM.length(c), FILM.events(c)], v.cut), total = Math.round(length * FPS);
  fs.writeFileSync(path.join(tmp, 'events.json'), JSON.stringify({ length, events }));
  execFileSync('python3', [path.join(HERE, 'score.py'), path.join(tmp, 'events.json'), path.join(tmp, 'score.wav')], { stdio: 'inherit' });
  const ff = spawn('ffmpeg', ['-v', 'error', '-y', '-f', 'image2pipe', '-framerate', FPS, '-c:v', 'mjpeg', '-i', '-', '-i', path.join(tmp, 'score.wav'), '-vf', 'scale=out_color_matrix=bt709:out_range=tv,format=yuv420p', '-c:v', 'libx264', '-preset', 'medium', '-crf', '17', '-colorspace', 'bt709', '-color_primaries', 'bt709', '-color_trc', 'bt709', '-c:a', 'aac', '-b:a', '192k', '-af', 'loudnorm=I=-15:TP=-1.5:LRA=9', '-ar', '48000', '-t', length, '-movflags', '+faststart', path.join(OUT, v.file)], { stdio: ['pipe', 'inherit', 'inherit'] });
  const closed = new Promise(r => ff.on('close', r)), ready = new Map(); let next = 0, write = 0;
  await Promise.all(pages.map(async page => { while (next < total) {
    const i = next++; ready.set(i, await shot(page, v, i / FPS, { type: 'jpeg', quality: 98 }));
    while (ready.has(write)) { const b = ready.get(write); ready.delete(write++); if (!ff.stdin.write(b)) await new Promise(r => ff.stdin.once('drain', r)); }
  } }));
  ff.stdin.end(); if (await closed) throw new Error('ffmpeg failed'); await browser.close(); console.log(v.file, length + ' s');
}
(async () => {
  const [name, time] = process.argv.slice(2);
  if (time) {
    const v = VERSIONS[name], b = await chromium.launch(), p = await open(b, v.W, v.H);
    for (const t of time.split(',')) { await shot(p, v, +t, { path: path.join(os.tmpdir(), `sova-${name}-${t}.png`) }); console.log(path.join(os.tmpdir(), `sova-${name}-${t}.png`)); }
    return b.close();
  }
  for (const n of name ? [name] : Object.keys(VERSIONS)) await render(n, Math.max(2, os.cpus().length));
})();
