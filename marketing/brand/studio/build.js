// Builds the brand kit, wallpapers and social images from the same drawings as
// the app:  node marketing/brand/studio/build.js [part of a file name]
// Needs Node, Playwright, Python with fontTools (pip install fonttools), and zip.
const { chromium } = require('playwright');
const fs = require('fs'), path = require('path'), os = require('os'), url = require('url');
const { execFileSync } = require('child_process');
const { C, icon, owl, slip, card, flower, cloud, star } = require('../../app-store/studio/art');
const BRAND = path.join(__dirname, '..'), ROOT = path.join(BRAND, '../..'), KIT = path.join(BRAND, 'kit'), SOCIAL = path.join(BRAND, '../social'), only = process.argv[2];
const W = JSON.parse(execFileSync('python3', [path.join(__dirname, 'glyphs.py')], { encoding: 'utf8' }));
const face = [['Medium', 500], ['Bold', 700], ['ExtraBold', 800]].map(([n, w]) => `@font-face{font-family:Allo;font-weight:${w};src:url(${url.pathToFileURL(path.join(ROOT, `Shared/Fonts/Allo-${n}.otf`)).href})}`).join('');
const css = `${face}*{box-sizing:border-box;margin:0}body{font-family:Allo;font-weight:800;color:${C.navy}}`;
const save = (f, data) => { fs.mkdirSync(path.dirname(f), { recursive: true }); fs.writeFileSync(f, data); };
const at = (x, y, inner, r = 0) => `<div style="position:absolute;left:${x}px;top:${y}px;transform:rotate(${r}deg)">${inner}</div>`;
const page = (w, h, bg, body) => `<!doctype html><meta charset="utf-8"><style>${css}body{width:${w}px;height:${h}px;background:${bg};position:relative;overflow:hidden}</style>${body}`;
const say = (x, y, s, size, c = C.navy) => at(x, y, `<div style="font-size:${size}px;line-height:.98;letter-spacing:-.047em;color:${c};white-space:nowrap">${s}</div>`);
const small = (x, y, s, size, c = C.navy) => at(x, y, `<div style="font-weight:700;font-size:${size}px;line-height:1.35;letter-spacing:-.015em;color:${c};white-space:nowrap">${s}</div>`);
const sheet = (y, c = C.ice, r = 70) => `<div style="position:absolute;left:0;right:0;top:${y}px;bottom:0;background:${c};border-radius:${r}px ${r}px 0 0"></div>`;
const disc = (x, y, d, c) => at(x, y, `<div style="width:${d}px;height:${d}px;border-radius:50%;background:${c}"></div>`);

// ---------- Logos and drawings, as SVG
const inner = s => s.replace(/^<svg[^>]*>|<\/svg>$/g, '');
const iconArt = fs.readFileSync(path.join(BRAND, 'icons/Default.svg'), 'utf8').replace(/^[\s\S]*?<svg[^>]*>|<\/svg>\s*$/g, '');
const iconAt = (x, y, s) => `<svg x="${x}" y="${y}" width="${s}" height="${s}" viewBox="0 0 1024 1024"><clipPath id="r"><rect width="1024" height="1024" rx="230"/></clipPath><g clip-path="url(#r)">${iconArt}</g></svg>`;
const svg = (x, y, w, h, body) => `<svg xmlns="http://www.w3.org/2000/svg" viewBox="${[x, y, w, h].map(v => +v.toFixed(1)).join(' ')}">${body}</svg>\n`;
const LOGO = {}, DRAW = {};
for (const [tone, c] of [['navy', C.navy], ['white', '#FFFFFF']]) {
  const [x0, y0, x1, y1] = W.Sova.box, w = x1 - x0, h = y1 - y0, word = (dx, dy) => `<path transform="translate(${dx - x0} ${dy - y0})" d="${W.Sova.d}" fill="${c}"/>`;
  LOGO[`wordmark-${tone}`] = svg(0, 0, w, h, word(0, 0));
  LOGO[`logo-horizontal-${tone}`] = svg(0, 0, 1000 + 230 + w, 1000, iconAt(0, 0, 1000) + word(1230, (1000 - h) / 2));
  const W2 = Math.max(w, 1100); LOGO[`logo-stacked-${tone}`] = svg(0, 0, W2, 1100 + 220 + h, iconAt((W2 - 1100) / 2, 0, 1100) + word((W2 - w) / 2, 1320));
}
LOGO.icon = svg(0, 0, 1024, 1024, iconAt(0, 0, 1024));
const bird = o => svg(-16, o.crown ? -36 : -4, 132, o.crown ? 162 : 130, inner(owl(100, o)));
Object.assign(DRAW, { 'owl': bird({ look: [0, 0] }), 'owl-looking': bird({ look: [-0.8, -0.5] }), 'owl-happy': bird({ mode: 'happy' }), 'owl-crown': bird({ crown: true, mode: 'happy' }),
  'owl-asleep': bird({ mode: 'happy' }).replace(/ 51Q(\S+) 39 (\S+) 51/g, ' 45Q$1 57 $2 45'),
  'task': svg(0, 0, 100, 133, inner(slip(100))), 'cloud': svg(-2, 2, 84, 46, inner(cloud(80))), 'star': svg(-10, -10, 20, 20, inner(star(20))) });
for (const [n, p, m] of [['pink', C.pink], ['orange', C.orange], ['white', '#FFFFFF', C.yellow], ['yellow', C.yellow]]) DRAW[`flower-${n}`] = svg(0, 0, 62, 100, inner(flower(100, p, m)));
for (const [n, i, t] of [['walk', 'run', 'orange'], ['water', 'drop', 'cyan'], ['read', 'book', 'pink'], ['rest', 'moon', 'lilac'], ['goal', 'flag', 'yellow'], ['done', 'check', 'mint']])
  DRAW[`card-${n}`] = svg(0, 0, 100, 130, `<rect width="100" height="130" rx="20" fill="${C[t]}"/><svg x="26" y="17" width="48" height="48" viewBox="0 0 24 24">${inner(icon(i, 24))}</svg><rect x="22" y="78" width="56" height="8" rx="4" fill="#fff" opacity=".9"/>`);

// ---------- Colors
const PALETTE = [['Navy', C.navy, 'Words, buttons, night'], ['Sky', C.cyan, 'Day, and our first choice'], ['Coral', C.orange, 'Evening, adding a task'], ['Pink', C.pink, 'Dawn, goals'], ['Sunshine', C.yellow, 'Up next, highlights'], ['Leaf', C.mint, 'Rituals, done'], ['Lime', C.lime, 'Search, small accents'], ['Lilac', C.lilac, 'Plus, small accents'], ['Violet', C.violet, 'The icon, all done'], ['Night', C.night, 'Late evening'], ['Ice', C.ice, 'Sheets and backgrounds'], ['Owl', C.owl, 'Only the owl']];

// ---------- Social images: posters with no app screens, so nothing goes out of date
const row = (x, y, w, on, name, ic, tone) => at(x, y, `<div style="width:${w}px;height:${w * 0.175}px;background:#fff;border-radius:${w * 0.058}px;display:flex;align-items:center;gap:${w * 0.035}px;padding:0 ${w * 0.035}px;font-size:${w * 0.064}px;letter-spacing:-.04em;white-space:nowrap">`
  + `<svg width="${w * 0.08}" height="${w * 0.08}" viewBox="0 0 32 32" style="flex:none">${on ? `<circle cx="16" cy="16" r="16" fill="${C.navy}"/><path d="M9.5 16.5l4.5 4.5L23 11.5" fill="none" stroke="#fff" stroke-width="3.6" stroke-linecap="round" stroke-linejoin="round"/>` : `<circle cx="16" cy="16" r="14" fill="none" stroke="${C.navy}" stroke-width="3"/>`}</svg>`
  + `<span style="flex:1;${on ? 'text-decoration:line-through;color:#5F6F87' : ''}">${name}</span><span style="background:${C[tone]};width:${w * 0.105}px;height:${w * 0.105}px;border-radius:${w * 0.034}px;display:grid;place-items:center">${icon(ic, w * 0.06)}</span></div>`);
const DAY = [['Morning walk', 'run', 'orange'], ['Drink water', 'drop', 'lime'], ['Call Mom', 'check', 'cyan']];
const write = (x, y, w) => at(x, y, `<div style="width:${w}px;background:#fff;border-radius:${w * 0.066}px;padding:${w * 0.05}px ${w * 0.055}px ${w * 0.055}px"><div style="font-weight:700;font-size:${w * 0.04}px;color:#48586F">New task</div><div style="font-size:${w * 0.093}px;line-height:1.18;letter-spacing:-.04em;margin:${w * 0.01}px 0 ${w * 0.035}px">Call Mom <span style="background:${C.yellow}">tomorrow 6pm</span> <span style="background:${C.pink}">!!</span></div>${['Tomorrow, 6 PM', 'Medium'].map(t => `<span style="display:inline-block;background:${C.navy};color:#fff;border-radius:99px;font-size:${w * 0.044}px;padding:${w * 0.018}px ${w * 0.035}px ${w * 0.022}px;margin-right:${w * 0.012}px">${t}</span>`).join('')}</div>`);
const mountain = (x, y, w) => at(x, y, `<svg width="${w}" height="${w}" viewBox="0 0 1080 1080" style="overflow:visible;display:block"><path d="M-300 1500L60 800Q100 730 140 800L500 1500Z" fill="#EE6AA2"/><path d="M-140 1500L510 320Q560 230 610 320L1260 1500Z" fill="${C.violet}"/><path d="M444 440L510 320Q560 230 610 320L676 440L632 412L598 452L560 414L520 454L486 418Z" fill="#fff"/><path d="M300 1040L830 900L420 700L690 500L590 300" fill="none" stroke="#fff" stroke-width="10" stroke-linecap="round" stroke-dasharray="0.1 28"/></svg>`);
const badge = (x, y, s) => at(x, y, `<svg width="${s}" height="${s}" viewBox="0 0 1024 1024" style="border-radius:${s * 0.23}px;display:block">${iconArt}</svg>`);

const S = {
  'sova-x-cover-1500x500.png': [1500, 500, C.cyan, () => at(80, 60, cloud(150)) + at(1290, 40, cloud(170)) + say(400, 120, 'Your day,<br>beautifully done.', 86) + small(405, 312, 'Tasks, habits and goals, with a little owl.', 31) + at(1060, 272, card(130, 'run', 'orange'), -7) + at(1160, 190, owl(250, { look: [-0.8, -0.3] })) + at(1380, 292, card(120, 'drop', 'lime'), 9) + sheet(436, C.ice, 50)],
  'sova-x-intro-post.png': [1600, 900, C.cyan, () => at(700, 90, cloud(200)) + at(1330, 60, cloud(210)) + badge(100, 110, 120) + say(96, 280, 'Meet<br>Sova.', 230) + small(106, 760, 'On iPhone, iPad and Apple Watch', 42) + at(830, 560, slip(190), -9) + at(975, 500, card(190, 'run', 'orange'), -2) + at(1060, 345, owl(430, { look: [-0.8, -0.2] })) + at(1390, 540, card(180, 'drop', 'lime'), 9) + sheet(836, C.ice, 60), 2],
  'sova-linkedin-banner-1584x396.png': [1584, 396, C.orange, () => say(480, 92, 'Your day,<br>beautifully done.', 84) + at(1130, 205, card(110, 'run', 'yellow'), -7) + at(1210, 120, owl(215, { look: [-0.8, -0.3] })) + at(1410, 215, card(110, 'drop', 'lime'), 9) + sheet(345, C.ice, 44)],
  'sova-youtube-thumbnail-1280x720.png': [1280, 720, C.pink, () => disc(600, 200, 900, '#FFC9DF') + say(70, 90, 'Meet<br>Sova.', 220) + badge(76, 540, 90) + at(650, 430, slip(170), -9) + at(745, 130, owl(470, { look: [-0.7, -0.2] })) + at(1090, 430, card(160, 'check', 'mint'), 8) + sheet(660, C.ice, 50)],
  'sova-link-card-1200x630.png': [1200, 630, C.cyan, () => at(560, 50, cloud(140)) + badge(70, 70, 88) + say(66, 195, 'Your day,<br>beautifully<br>done.', 104) + at(630, 400, slip(140), -9) + at(720, 350, card(140, 'run', 'orange'), -2) + at(790, 250, owl(300, { look: [-0.8, -0.2] })) + at(1030, 390, card(130, 'drop', 'lime'), 9) + sheet(575, C.ice, 46)],
  'sova-profile-1080.png': [1080, 1080, C.violet, () => disc(60, 330, 960, '#7577EE') + at(185, 310, owl(710, { look: [0, 0] }))],
};
const POSTS = [
  ['meet', C.cyan, 'Meet<br>Sova.', '', () => at(70, 610, cloud(190)) + at(830, 520, cloud(200)) + at(90, 860, slip(230), -9) + at(230, 520, owl(620, { look: [0, -0.3] })) + at(800, 850, card(210, 'run', 'orange'), 8) + sheet(1220)],
  ['type', C.orange, 'Just type it.<br>Sova gets it.', '', () => write(75, 480, 930) + at(200, 1010, slip(250), -7) + at(590, 930, owl(330, { look: [-0.4, -1] })) + sheet(1240)],
  ['habits', C.mint, 'Habits<br>that bloom.', 'Keep them all and today gets a flower.', () => `<div style="position:absolute;left:-110px;right:-110px;top:1140px;height:400px;background:#12804F;border-radius:50% 50% 0 0/90px 90px 0 0"></div>` + at(90, 750, flower(420, C.pink)) + at(330, 910, flower(260, '#fff', C.yellow)) + at(470, 600, flower(570, C.yellow)) + at(790, 885, owl(250, { mode: 'happy' }))],
  ['goals', C.pink, 'Big goals,<br>small steps.', '', () => mountain(20, 370, 1080) + at(470, 512, owl(210, { mode: 'happy' })) + at(110, 560, cloud(200))],
  ['done', C.violet, 'All done.', 'What’s finished tidies itself away.', () => DAY.map((d, i) => row(75, 500 + i * 178, 930, i < 2, ...d)).join('') + at(395, 1000, owl(290, { look: [0, -1] })) + sheet(1250), '#fff', 'One<br>to go.'],
];
POSTS.forEach(([n, bg, head, sub, art, c = C.navy, alt], i) => { S[`posts/${i + 1}-${n}-1080x1350.png`] = [1080, 1350, bg, () => say(72, 90, alt || head, 158, c) + (sub ? small(80, 412, sub, 36, c) : '') + art()]; });
S['sova-story-1080x1920.png'] = [1080, 1920, C.cyan, () => at(80, 1120, cloud(210)) + at(800, 960, cloud(220)) + badge(84, 270, 150) + say(78, 470, 'Your day,<br>beautifully<br>done.', 176) + at(60, 1420, slip(250), -9) + at(230, 1360, card(230, 'run', 'orange'), -3) + at(290, 1030, owl(560, { look: [0, -0.5] })) + at(815, 1400, card(230, 'drop', 'lime'), 8) + sheet(1700)];

// ---------- Wallpapers: calm at the top, where the clock goes
const wall = (w, h) => {
  const k = w / 1320, e = h, wide = w > 2000, u = wide ? w / 2000 : k, m = w / 2, big = 820 * u;
  return {
    'Day': [C.cyan, () => at(m - 620 * u, e - 1250 * u, cloud(300 * u)) + at(m + 260 * u, e - 1400 * u, cloud(360 * u)) + at(m - big / 2, e - 940 * u, owl(big, { look: [0, -0.6] })) + sheet(e - 190 * u, C.ice, 110 * u)],
    'Dawn': [C.pink, () => disc(m - 520 * u, e - 1040 * u, 1040 * u, '#fff') + at(m - 330 * u, e - 800 * u, owl(660 * u, { look: [0.7, -0.5] })) + sheet(e - 190 * u, C.orange, 110 * u)],
    'Night': [C.night, () => [[-420, 1500, 60], [380, 1650, 44], [-180, 1250, 36], [470, 1180, 70], [-520, 980, 40], [120, 1420, 30]].map(([x, y, s], i) => at(m + x * u, e - y * u, star(s * u, i % 2 ? '#fff' : C.yellow))).join('') + at(m - 330 * u, e - 800 * u, owl(660 * u, { mode: 'happy' }).replace(/ 51Q(\S+) 39 (\S+) 51/g, ' 45Q$1 57 $2 45')) + sheet(e - 190 * u, C.navy, 110 * u)],
    'Garden': [C.mint, () => `<div style="position:absolute;left:${-w * 0.15}px;width:${w * 1.3}px;top:${e - 330 * u}px;height:${500 * u}px;background:#12804F;border-radius:50% 50% 0 0/${130 * u}px ${130 * u}px 0 0"></div>` + [[-560, 700, C.pink], [-300, 480, '#fff', C.yellow], [-90, 980, C.yellow], [250, 620, C.orange], [470, 820, C.lilac]].map(([x, s, p, c]) => at(m + x * u, e - (s + 270) * u, flower(s * u, p, c))).join('')],
    'Summit': [C.pink, () => mountain(m - 760 * u, e - 1320 * u, 1500 * u) + at(m - 120 * u, e - 1215 * u, owl(270 * u, { look: [-0.6, -0.4] })) + at(m - 600 * u, e - 1200 * u, cloud(260 * u))],
    'Eyes': [C.owl, () => { const d = 560 * u, y = e - 1150 * u, one = (x, s) => disc(x, y, d, C.eye) + disc(x + d * 0.24 + s, y + d * 0.24, d * 0.56, C.owl) + disc(x + d * 0.5 + s, y + d * 0.3, d * 0.19, C.eye); return one(m - d * 1.09, 10 * u) + one(m + d * 0.09, 10 * u) + at(m - 100 * u, y + d * 0.98, `<svg width="${200 * u}" height="${170 * u}" viewBox="0 0 12 10"><path d="M0 0H12L6 10Z" fill="#FFA03A"/></svg>`) + disc(m - d * 1.35, y + d * 1.05, 190 * u, '#FF7BA0') + disc(m + d * 1.35 - 190 * u, y + d * 1.05, 190 * u, '#FF7BA0'); }],
  };
};

const JOBS = [];
for (const f in S) { const [w, h, bg, body, scale = 1] = S[f]; JOBS.push({ file: path.join(SOCIAL, f), w, h, scale, html: () => page(w, h, bg, body()) }); }
for (const [dir, w, h] of [['iphone', 1320, 2868], ['ipad', 2752, 2752]]) Object.entries(wall(w, h)).forEach(([n, [bg, body]], i) => JOBS.push({ file: path.join(BRAND, 'wallpapers', dir, `Sova-${i + 1}-${n}-${dir}.png`), w, h, html: () => page(w, h, bg, body()) }));
for (const [set, dir, px] of [[LOGO, 'logo', 1024], [DRAW, 'illustrations', 1024]]) for (const n in set) {
  save(path.join(KIT, dir, 'svg', n + '.svg'), set[n]);
  const [, , w, h] = set[n].match(/viewBox="([^"]+)"/)[1].split(' ').map(Number), k = px / Math.max(w, h);
  JOBS.push({ file: path.join(KIT, dir, 'png', n + '.png'), w: Math.round(w * k), h: Math.round(h * k), clear: true, html: () => `<!doctype html><style>*{margin:0}svg{display:block;width:${Math.round(w * k)}px}</style>${set[n]}` });
}
module.exports = { C, W, LOGO, DRAW, PALETTE, css, save, KIT, ROOT, BRAND, SOCIAL, page, at, say, small, sheet, icon, owl, slip, card, flower, cloud, star };

if (require.main === module) (async () => {
  save(path.join(KIT, 'colors/colors.css'), `:root {\n${PALETTE.map(([n, h]) => `  --sova-${n.toLowerCase()}: ${h};`).join('\n')}\n}\n`);
  save(path.join(KIT, 'colors/colors.json'), JSON.stringify(PALETTE.map(([name, hex, use]) => ({ name, hex, rgb: [1, 3, 5].map(i => parseInt(hex.slice(i, i + 2), 16)), use })), null, 2) + '\n');
  for (const n of ['Medium', 'Bold', 'ExtraBold']) save(path.join(KIT, 'fonts', `Allo-${n}.otf`), fs.readFileSync(path.join(ROOT, `Shared/Fonts/Allo-${n}.otf`)));
  save(path.join(KIT, 'fonts/Allo-OFL.txt'), fs.readFileSync(path.join(ROOT, 'Shared/Fonts/Allo-OFL.txt')));
  const browser = await chromium.launch(), todo = JOBS.filter(j => !only || j.file.includes(only)), count = todo.length, tmp = fs.mkdtempSync(path.join(os.tmpdir(), 'sova-kit-'));
  await Promise.all([0, 1, 2, 3].map(async i => { while (todo.length) {
    const j = todo.shift(), p = await browser.newPage({ viewport: { width: j.w, height: j.h }, deviceScaleFactor: j.scale || 1 }), f = path.join(tmp, `${i}.html`);
    fs.writeFileSync(f, j.html()); fs.mkdirSync(path.dirname(j.file), { recursive: true });
    await p.goto(url.pathToFileURL(f).href); await p.evaluate(() => document.fonts.ready); await p.screenshot({ path: j.file, omitBackground: !!j.clear }); await p.close();
  } }));
  console.log(count, 'images built.');
  if (!only || only === 'guide') {
    const c = await browser.newPage({ viewport: { width: 1600, height: 900 }, deviceScaleFactor: 0.5 }), g = path.join(tmp, 'cover.html'); fs.writeFileSync(g, require('./guide')());
    await c.goto(url.pathToFileURL(g).href); await c.evaluate(() => document.fonts.ready); await c.screenshot({ path: path.join(ROOT, 'docs/assets/press/brand-kit.png') });
    const p = await browser.newPage(), f = path.join(tmp, 'guide.html'); fs.writeFileSync(f, require('./guide')());
    await p.goto(url.pathToFileURL(f).href); await p.evaluate(() => document.fonts.ready);
    await p.pdf({ path: path.join(KIT, 'Sova-Brand-Guidelines.pdf'), width: '1600px', height: '900px', printBackground: true });
  }
  await browser.close();
  if (!only || only === 'guide') { const z = path.join(BRAND, 'Sova-Brand-Kit.zip'); fs.rmSync(z, { force: true }); execFileSync('zip', ['-qrX', z, '.'], { cwd: KIT }); fs.copyFileSync(z, path.join(ROOT, 'docs/assets/press/Sova-Brand-Kit.zip')); console.log('Sova-Brand-Kit.zip', Math.round(fs.statSync(z).size / 1024) + ' KB'); }
})();
