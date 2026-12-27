// The brand guidelines, one poster a page. Built into a PDF by build.js.
module.exports = () => {
  const { C, LOGO, DRAW, PALETTE, css, at, say, small, sheet, card, flower, cloud, slip, owl } = require('./build');
  const art = (n, w, set = DRAW) => `<div style="width:${w}px">${set[n].replace('<svg ', '<svg style="display:block" ')}</div>`;
  let uid = 0; const logo = (n, w) => art(n, w, { [n]: LOGO[n].replace(/id="r"/g, `id="r${++uid}"`).replace(/#r\)/g, `#r${uid})`) });
  const white = c => ['#0A1C38', '#5456DA', '#1E4FA8'].includes(c);
  const pages = [];
  const add = (bg, body) => pages.push(`<section style="background:${bg}">${body}</section>`);
  const text = (x, y, w, s, size = 27, c = C.navy) => at(x, y, `<div style="width:${w}px;font-weight:500;font-size:${size}px;line-height:1.45;letter-spacing:-.01em;color:${c}">${s}</div>`);
  const tile = (x, y, w, h, c, inner) => at(x, y, `<div style="width:${w}px;height:${h}px;border-radius:44px;background:${c};display:grid;place-items:center">${inner}</div>`);

  add(C.cyan, at(760, 90, cloud(190)) + at(1330, 70, cloud(200)) + say(90, 150, 'Sova<br>brand kit.', 190) + small(100, 560, 'Logos, colors, type and drawings, and how to use them.', 32) + at(960, 520, slip(180), -9) + at(1080, 460, card(180, 'run', 'orange'), -2) + at(1130, 330, owl(390, { look: [-0.8, -0.2] })) + at(1420, 500, card(165, 'drop', 'lime'), 8) + sheet(790));

  add(C.yellow, say(90, 90, 'Who we are.', 120) + text(98, 270, 640, 'Sova is a calm, playful home for your day: tasks, daily rituals and long goals, kept by a little owl.<br><br>Everything we make should feel like a stack of bright paper on a clean desk. Big, simple, warm, and quick to read.', 31)
    + [['Plain', '“2 to go.” Short words, one idea, and a full stop.'], ['Kind', 'Never guilt. A missed day is just a day.'], ['Playful', 'The owl has fun. The words stay clear.']].map(([h, t], i) => at(850, 110 + i * 232, `<div style="width:660px;height:208px;background:#fff;border-radius:44px;padding:38px 44px"><div style="font-size:50px;letter-spacing:-.04em">${h}</div><div style="font-weight:500;font-size:27px;margin-top:12px">${t}</div></div>`)).join(''));

  add(C.ice, say(90, 80, 'The logo.', 120) + tile(90, 260, 690, 360, '#fff', logo('logo-horizontal-navy', 470)) + tile(820, 260, 330, 360, C.violet, logo('logo-stacked-white', 190)) + tile(1190, 260, 320, 360, C.yellow, logo('wordmark-navy', 220))
    + text(98, 660, 440, '<b>Space.</b> Leave at least half the icon’s width clear on every side.', 25) + text(580, 660, 440, '<b>Size.</b> Keep the icon at 24 px or larger on screen, 8 mm in print.', 25) + text(1062, 660, 440, '<b>Color.</b> The word is navy or white. Pick whichever reads clearly.', 25));

  const no = (x, y, bg, inner, t) => tile(x, y, 450, 240, bg, inner) + small(x + 8, y + 256, t, 27);
  add(C.pink, say(90, 80, 'Please don’t.', 120)
    + no(90, 250, '#fff', `<div style="transform:scaleX(1.5)">${logo('logo-horizontal-navy', 210)}</div>`, 'Stretch or squash it')
    + no(575, 250, '#fff', `<div style="transform:rotate(-14deg)">${logo('logo-horizontal-navy', 300)}</div>`, 'Tilt it')
    + no(1060, 250, C.navy, logo('logo-horizontal-navy', 300), 'Lose the word in the background')
    + no(90, 560, '#fff', `<div style="filter:hue-rotate(120deg)">${logo('icon', 150)}</div>`, 'Change the owl’s colors')
    + no(575, 560, '#fff', `<div style="filter:drop-shadow(0 14px 12px #0009)">${logo('logo-horizontal-navy', 300)}</div>`, 'Add shadows, outlines or shine')
    + no(1060, 560, '#fff', `<div style="font-weight:500;font-size:84px;font-family:Georgia,serif">Sova</div>`, 'Retype the word'));

  add('#fff', PALETTE.map(([n, h, use], i) => at((i % 4) * 400, Math.floor(i / 4) * 300, `<div style="width:400px;height:300px;background:${h};color:${white(h) ? '#fff' : C.navy};padding:34px 36px"><div style="font-size:50px;letter-spacing:-.04em">${n}</div><div style="font-weight:700;font-size:25px;margin-top:6px">${h}</div><div style="font-weight:500;font-size:22px;margin-top:92px">${use}</div></div>`)).join(''));

  add(C.orange, say(90, 80, 'One color, all in.', 120) + text(98, 240, 1300, 'Fill the whole page with one color. Put navy words on it and a pale sheet at the bottom. White words belong only on navy, violet and night.', 29)
    + [[C.cyan, 'Day.', C.navy], [C.pink, 'Dawn.', C.navy], [C.mint, 'Rituals.', C.navy], [C.violet, 'All done.', '#fff'], [C.night, 'Night.', '#fff']].map(([bg, w, c], i) => at(90 + i * 289, 400, `<div style="width:264px;height:410px;border-radius:40px;background:${bg};position:relative;overflow:hidden"><div style="padding:30px;font-size:52px;letter-spacing:-.045em;color:${c}">${w}</div><div style="position:absolute;left:62px;bottom:52px">${art(i === 4 ? 'owl-asleep' : i === 3 ? 'owl-happy' : 'owl', 140)}</div><div style="position:absolute;left:0;right:0;bottom:0;height:62px;border-radius:26px 26px 0 0;background:${i === 4 ? C.navy : C.ice}"></div></div>`)).join(''));

  add(C.lilac, say(90, 80, 'Allo, big<br>and tight.', 170) + text(98, 470, 560, 'Allo is our only typeface. It is free under the Open Font License, and the files are in this kit.<br><br>Headlines end with a full stop. No all-caps labels, no italics.', 28)
    + at(850, 90, `<div style="width:660px;background:#fff;border-radius:44px;padding:44px 48px 50px"><div style="font-size:110px;letter-spacing:-.047em;line-height:1">Headline.</div><div style="font-weight:700;font-size:22px;color:#48586F;margin:10px 0 34px">ExtraBold 800, spacing −4.7%, line height 98%</div><div style="font-weight:700;font-size:42px;letter-spacing:-.02em">Names and buttons</div><div style="font-weight:700;font-size:22px;color:#48586F;margin:8px 0 34px">Bold 700, spacing −2%</div><div style="font-weight:500;font-size:29px;line-height:1.45">Everything people read: notes, details and longer lines like this one.</div><div style="font-weight:700;font-size:22px;color:#48586F;margin-top:8px">Medium 500, line height 145%</div><div style="font-size:39px;letter-spacing:-.02em;line-height:1.3;margin-top:36px;padding-top:32px;border-top:4px solid ${C.ice}">AaBbCcDdEeFfGgHhIiJj<br>0123456789 &amp;!?.</div></div>`));

  add(C.violet, say(90, 80, 'The owl.', 120, '#fff') + text(98, 230, 1300, 'Five moods. It looks at what matters on the page, celebrates when things are finished and sleeps at night. It never frowns or scolds.', 29, '#fff')
    + [['owl', 'Hello'], ['owl-looking', 'Look here'], ['owl-happy', 'Well done'], ['owl-crown', 'Sova Plus'], ['owl-asleep', 'Good night']].map(([n, l], i) => tile(90 + i * 289, 390, 264, 330, ['#7577EE', '#7577EE', '#7577EE', '#7577EE', C.night][i], art(n, 200)) + at(90 + i * 289, 742, `<div style="width:264px;text-align:center;font-weight:700;font-size:28px;color:#fff">${l}</div>`)).join(''));

  add(C.mint, say(90, 80, 'Paper and<br>flowers.', 150) + text(98, 430, 560, 'Tasks are torn slips. Rituals are cards. Kept days are flowers.<br><br>Shapes are flat: no gradients, shadows or outlines. Let them overlap, lean a little and peek from behind a sheet.', 28)
    + at(-100, 800, `<div style="width:1800px;height:300px;background:#12804F;border-radius:50% 50% 0 0/80px 80px 0 0"></div>`) + at(800, 110, slip(170), -7) + ['walk', 'water', 'read', 'rest'].map((n, i) => at(1000 + (i % 2) * 220, 90 + (i > 1 ? 262 : 0), art('card-' + n, 190), i % 2 ? 4 : -4)).join('') + at(800, 590, flower(260, C.pink)) + at(1430, 480, flower(380, C.yellow)) + at(940, 640, flower(200, '#fff', C.yellow)));

  add(C.navy, say(90, 90, 'What’s inside.', 120, '#fff')
    + [['logo', 'Icon, word and both together, navy or white'], ['colors', 'colors.css and colors.json'], ['fonts', 'Allo Medium, Bold and ExtraBold, with the license'], ['illustrations', 'The owl’s moods, slips, cards, flowers and more']].map(([h, t], i) => at(98, 290 + i * 122, `<div style="font-size:42px;letter-spacing:-.03em;color:${[C.cyan, C.yellow, C.pink, C.lime][i]}">${h}</div><div style="font-weight:500;font-size:26px;color:#fff;margin-top:4px;white-space:nowrap">${t}</div>`)).join('')
    + text(98, 800, 700, 'Every logo and drawing comes as SVG and PNG.', 24, '#fff') + at(980, 210, owl(500, { mode: 'happy' })) + sheet(845, C.ice, 60).replace('left:0;', 'left:900px;'));

  return `<!doctype html><meta charset="utf-8"><title>Sova brand guidelines</title><style>@page{size:1600px 900px;margin:0}${css}section{width:1600px;height:900px;position:relative;overflow:hidden;break-after:page;-webkit-print-color-adjust:exact}section:last-child{break-after:auto}b{font-weight:800}</style>${pages.join('')}`;
};
