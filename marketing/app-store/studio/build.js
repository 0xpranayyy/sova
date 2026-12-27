// Builds every App Store, press and website image from the app's screens.
//
//   node marketing/app-store/studio/build.js          (needs Playwright)
//
// Screens come from captures/<iphone|ipad|watch>/<name>.png, and until a
// capture exists, from stand-ins/. The end of the run lists what is still a
// stand-in: those images must not be uploaded to App Store Connect.
const { chromium } = require('playwright');
const fs = require('fs'), path = require('path'), url = require('url');
const { C, owl, slip, card, flower, cloud, star } = require('./art');
const STORE = path.join(__dirname, '..'), ROOT = path.join(STORE, '../..'), only = process.argv[2];

const missing = new Set();
function screen(device, name) {
  const real = path.join(__dirname, 'captures', device, name + '.png');
  if (fs.existsSync(real)) return url.pathToFileURL(real).href;
  missing.add(`${device}/${name}.png`);
  return url.pathToFileURL(path.join(__dirname, 'stand-ins', device, name + '.png')).href;
}
const face = [['SemiBold', 600], ['Bold', 700], ['ExtraBold', 800], ['Black', 900]]
  .map(([n, w]) => `@font-face{font-family:Allo;font-weight:${w};src:url(${url.pathToFileURL(path.join(ROOT, `Shared/Fonts/Allo-${n}.otf`)).href})}`).join('');
const page = (w, h, bg, body) => `<!doctype html><meta charset="utf-8"><style>${face}*{box-sizing:border-box;margin:0}body{width:${w}px;height:${h}px;background:${bg};color:${C.navy};font-family:Allo;font-weight:800;position:relative;overflow:hidden}img{display:block}</style>${body}`;
const at = (x, y, inner, st = '') => `<div style="position:absolute;left:${x}px;top:${y}px;${st}">${inner}</div>`;
const lean = d => `transform:rotate(${d}deg)`;

/** An iPhone, drawn flat: a navy body around the screen. */
function phone(name, w) {
  const b = w * 0.028, r = w * 0.155;
  return `<div style="width:${w}px;padding:${b}px;background:${C.navy};border-radius:${r}px"><img src="${screen('iphone', name)}" style="width:100%;height:${(w - 2 * b) * 2.168}px;object-fit:cover;object-position:top;border-radius:${r - b}px"></div>`;
}
const tablet = (name, w) => `<div style="width:${w}px;padding:${w * 0.02}px;background:${C.navy};border-radius:${w * 0.05}px"><img src="${screen('ipad', name)}" style="width:100%;height:${w * 0.96 * 4 / 3}px;object-fit:cover;object-position:top;border-radius:${w * 0.031}px"></div>`;
const head = (text, s, c = C.navy) => `<div style="font-size:${s}px;line-height:${s * 0.98}px;letter-spacing:${-s * 0.047}px;color:${c};white-space:nowrap">${text}</div>`;

// What each picture says, the color behind it, and what peeks out from behind the device.
const SHOTS = {
  today: { bg: C.pink, head: 'Your day,<br>beautifully<br>done.', line: 'Tasks, habits<br>and goals.' },
  capture: { bg: C.cyan, head: 'Just type it.<br>Sova gets it.', line: '“Call Mom tomorrow 6pm !!” is enough.' },
  rituals: { bg: C.lilac, head: 'Habits<br>that bloom.', line: 'Keep them all and today gets a flower.' },
  tasks: { bg: C.mint, head: 'Every task<br>has a day.', line: 'See your week, and move what can wait.' },
  goals: { bg: C.orange, head: 'Big goals,<br>small steps.', line: 'Each step takes you up the mountain.' },
  insights: { bg: C.lime, head: 'See how far<br>you’ve come.', line: 'Your week, your streaks, your badges.' },
};
/** What stands behind the device's top edge. The edge is at y = 0; x runs over its width. */
const PEEK = {
  today: w => at(w * 0.52, -w * 0.345, owl(w * 0.42, { look: [-0.7, -0.6] })),
  capture: w => at(w * 0.2, -w * 0.15, slip(w * 0.21), lean(-8)) + at(w * 0.62, -w * 0.18, slip(w * 0.21), lean(7)),
  rituals: w => at(w * 0.1, -w * 0.24, flower(w * 0.32, C.orange)) + at(w * 0.37, -w * 0.17, flower(w * 0.26, '#fff', C.yellow)) + at(w * 0.62, -w * 0.255, flower(w * 0.34, C.pink)),
  tasks: w => at(w * 0.08, -w * 0.12, slip(w * 0.19), lean(-7)) + at(w * 0.26, -w * 0.18, card(w * 0.2, 'run', 'orange'), lean(5)) + at(w * 0.6, -w * 0.235, owl(w * 0.29, { look: [-0.8, 0.3] })),
  goals: w => at(w * 0.14, -w * 0.19, card(w * 0.22, 'flag', 'yellow'), lean(-8)) + at(w * 0.62, -w * 0.2, card(w * 0.22, 'book', 'pink'), lean(7)),
  insights: w => at(w * 0.06, -w * 0.21, star(w * 0.13, C.violet)) + at(w * 0.29, -w * 0.13, star(w * 0.08, '#fff')) + at(w * 0.6, -w * 0.25, owl(w * 0.31, { mode: 'happy' })),
};
function poster(name, W, H, device) {
  const s = SHOTS[name], pad = device === 'ipad', u = pad ? W * 0.7 : W;
  const size = u * (pad ? 0.125 : 0.148), w = W * (pad ? 0.82 : 0.84), x = (W - w) / 2, side = pad ? x : u * 0.075;
  const lines = s.head.split('<br>').length, top = H * (pad ? 0.05 : 0.055), textEnd = top + lines * size * 0.98 + u * 0.1;
  const y = pad ? H * 0.34 : H * 0.345;
  return page(W, H, s.bg, at(side, top, head(s.head, size) + `<div style="font-weight:700;font-size:${u * 0.044}px;letter-spacing:${-u * 0.001}px;margin-top:${u * 0.032}px;white-space:nowrap">${s.line}</div>`)
    + at(x, y, PEEK[name](pad ? w * 0.62 : w), pad ? `margin-left:${w * 0.36}px` : '') + at(x, y, pad ? tablet(name, w) : phone(name, w)));
}

/** The launch banner: name and promise on the left, three phones on the right. */
function banner(W, H) {
  const u = Math.min(W / 1920, H / 1008);
  const p = (n, x, y, w, d) => at(x * u, y * u, phone(n, w * u), lean(d));
  return page(W, H, C.pink, at(110 * u, 150 * u, `<img src="${url.pathToFileURL(path.join(ROOT, 'Sova/Assets.xcassets/AppIcon.appiconset/AppIcon.png')).href}" style="width:${132 * u}px;border-radius:${31 * u}px">`)
    + at(104 * u, 300 * u, head('Your day,<br>beautifully<br>done.', 158 * u)) + at(112 * u, 800 * u, `<div style="font-weight:700;font-size:${38 * u}px">Tasks, habits and goals for iPhone.<br>With a little owl.</div>`)
    + p('rituals', 960, 330, 370, -6) + p('goals', 1500, 330, 370, 6) + at(1260 * u, 24 * u, owl(280 * u, { look: [-0.8, 0.3] })) + p('today', 1195, 210, 420, 0));
}
/** App Store header art: no words, the owl over a sheet with the day around it. */
function scene(W, H, k) {
  const u = Math.min(W / 3840, H / 1646) * k, mid = W / 2, edge = H * 0.72, o = 1180 * u;
  const t = (x, dy, inner, d) => at(mid + x * u, edge - dy * u, inner, lean(d));
  return page(W, H, C.cyan, at(mid - 1650 * u, edge - 960 * u, cloud(420 * u)) + at(mid + 1180 * u, edge - 1060 * u, cloud(520 * u))
    + t(-1500, 380, slip(330 * u), -8) + t(-1130, 470, card(360 * u, 'run', 'orange'), 6) + t(820, 440, card(350 * u, 'drop', 'lime'), -5) + t(1210, 400, slip(320 * u), 8)
    + at(mid - o / 2, edge - o * 0.79, owl(o, { look: [0, 0.1] }))
    + `<div style="position:absolute;left:0;right:0;top:${edge}px;bottom:0;background:${C.ice};border-radius:${190 * u}px ${190 * u}px 0 0"></div>`);
}
/** Promotional art for the three Plus products: no words, 1024 square. */
const PLUS = {
  monthly: () => page(1024, 1024, C.mint, at(120, 330, slip(260), lean(-8)) + at(330, 270, card(280, 'moon', 'lilac'), lean(5)) + at(470, 235, owl(500, { crown: true })) + sheet(700)),
  yearly: () => page(1024, 1024, C.pink, at(70, 420, flower(400, C.orange)) + at(720, 400, flower(420, '#fff', C.yellow)) + at(212, 160, owl(600, { crown: true, look: [0, 0] })) + sheet(720)),
  lifetime: () => page(1024, 1024, C.violet, at(110, 170, star(130)) + at(800, 120, star(90, '#fff')) + at(850, 400, star(60)) + at(172, 190, owl(680, { crown: true, mode: 'happy' })) + sheet(790)),
};
const sheet = y => `<div style="position:absolute;left:0;right:0;top:${y}px;bottom:0;background:${C.ice};border-radius:90px 90px 0 0"></div>`;

const JOBS = [], add = (file, w, h, html) => JOBS.push({ file, w, h, html });
const ORDER = ['today', 'capture', 'rituals', 'tasks', 'goals', 'insights'];
for (const [dir, w, h] of [['6.9-inch', 1320, 2868], ['6.7-inch', 1290, 2796], ['6.3-inch', 1206, 2622]])
  ORDER.forEach((n, i) => add(path.join(STORE, dir, `${i + 1}-${n}.png`), w, h, () => poster(n, w, h)));
['today', 'rituals', 'tasks', 'goals', 'insights'].forEach((n, i) => add(path.join(STORE, '13-inch-iPad', `${i + 1}-${n}.png`), 2064, 2752, () => poster(n, 2064, 2752, 'ipad')));
['today', 'rituals', 'water', 'tasks', 'done'].forEach((n, i) => add(path.join(STORE, 'apple-watch', `${i + 1}-${n}.png`), 422, 514,
  () => page(422, 514, '#000', `<img src="${screen('watch', n)}" style="width:422px;height:514px;object-fit:cover">`)));
for (const [w, h] of [[1920, 1080], [3840, 2160]]) add(path.join(STORE, `banner-${w}x${h}.png`), w, h, () => banner(w, h));
const HEAD = path.join(STORE, 'header-and-search');
add(path.join(HEAD, 'Sova-Product-Page-Header-3840x1646.png'), 3840, 1646, () => scene(3840, 1646, 1));
add(path.join(HEAD, 'Sova-Search-Results-3840x2560.png'), 3840, 2560, () => scene(3840, 2560, 1.05));
add(path.join(HEAD, 'Sova-Universal-5244x2950.png'), 5244, 2950, () => scene(5244, 2950, 0.8));
for (const n in PLUS) add(path.join(STORE, 'in-app-purchases', `sova-plus-${n}.png`), 1024, 1024, PLUS[n]);

// The website and press kit use the same pictures.
const DOCS = path.join(ROOT, 'docs/assets'), ICON = path.join(ROOT, 'Sova/Assets.xcassets/AppIcon.appiconset/AppIcon.png');
const iconAt = s => () => page(s, s, C.violet, `<img src="${url.pathToFileURL(ICON).href}" style="width:${s}px">`);
add(path.join(DOCS, 'og.jpg'), 1200, 630, () => banner(1200, 630));
add(path.join(DOCS, 'press/sova-banner-1920x1080.png'), 1920, 1080, () => banner(1920, 1080));
ORDER.forEach((n, i) => add(path.join(DOCS, `press/screenshot-${i + 1}-${n}.png`), 1320, 2868, () => poster(n, 1320, 2868)));
for (const [f, s] of [['icon.png', 512], ['apple-touch-icon.png', 180], ['favicon.png', 64], ['press/sova-icon-1024.png', 1024]]) add(path.join(DOCS, f), s, s, iconAt(s));
add(path.join(STORE, 'app-icon-1024.png'), 1024, 1024, iconAt(1024));
for (const n of ['today', 'dawn', 'evening', 'dark', 'capture', 'tasks', 'rituals', 'goals', 'insights', 'done'])
  add(path.join(DOCS, 'screens', n + '.webp'), 760, 1648, () => page(760, 1648, C.navy, `<img src="${screen('iphone', n)}" style="width:760px;height:1648px;object-fit:cover;object-position:top">`));
for (const n of ['today', 'water', 'done']) add(path.join(DOCS, 'screens', `watch-${n}.webp`), 422, 514, () => page(422, 514, '#000', `<img src="${screen('watch', n)}" style="width:422px;height:514px;object-fit:cover">`));

(async () => {
  const todo = JOBS.filter(j => !only || j.file.includes(only)), browser = await chromium.launch(), tmp = fs.mkdtempSync(path.join(require('os').tmpdir(), 'sova-'));
  let next = 0;
  await Promise.all([0, 1, 2].map(async worker => {
    const p = await browser.newPage();
    while (next < todo.length) {
      const j = todo[next++], f = path.join(tmp, worker + '.html');
      fs.writeFileSync(f, j.html());
      await p.setViewportSize({ width: j.w, height: j.h });
      await p.goto(url.pathToFileURL(f).href, { waitUntil: 'load' });
      await p.evaluate(() => document.fonts.ready);
      fs.mkdirSync(path.dirname(j.file), { recursive: true });
      const webp = j.file.endsWith('.webp'), shot = await p.screenshot(j.file.endsWith('.jpg') ? { type: 'jpeg', quality: 88 } : {});
      // Chromium screenshots can't be WebP, so a canvas makes those.
      fs.writeFileSync(j.file, !webp ? shot : Buffer.from(await p.evaluate(async src => {
        const i = new Image(); i.src = src; await i.decode();
        const c = document.createElement('canvas'); c.width = i.width; c.height = i.height; c.getContext('2d').drawImage(i, 0, 0);
        return c.toDataURL('image/webp', 0.9).split(',')[1];
      }, 'data:image/png;base64,' + shot.toString('base64')), 'base64'));
    }
  }));
  await browser.close();
  console.log(`${todo.length} images built.`);
  if (missing.size) console.log(`\nSTILL STAND-INS, not real app screens. Don't upload images that use them:\n  ${[...missing].sort().join('\n  ')}`);
})();
