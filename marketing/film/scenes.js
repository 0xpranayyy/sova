// The launch film, drawn frame by frame: frame(cut, t, W, H) returns the whole
// picture at t seconds as HTML. Eight solid posters, each sliding up over the
// last. Works portrait (words above, picture below) and landscape (side by side).
// Everything lands on a 120 BPM beat; EVENTS lists what the score plays.
(() => {
  const clamp = (x, a = 0, b = 1) => Math.min(b, Math.max(a, x));
  const spring = (t, k = 9, w = 11) => t <= 0 ? 0 : 1 - Math.exp(-k * t) * (Math.cos(w * t) + k / w * Math.sin(w * t));
  const glide = (t, k = 13) => t <= 0 ? 0 : 1 - (1 + k * t) * Math.exp(-k * t);
  const mix = (a, b, p) => a + (b - a) * p;
  const hex = c => [1, 3, 5].map(i => parseInt(c.slice(i, i + 2), 16));
  const blend = (a, b, p) => `rgb(${hex(a).map((v, i) => Math.round(mix(v, hex(b)[i], clamp(p)))).join(',')})`;
  const at = (x, y, inner, { r = 0, s = 1, o = 1, from = '0 0' } = {}) =>
    `<div style="position:absolute;left:0;top:0;transform:translate(${x.toFixed(2)}px,${y.toFixed(2)}px) rotate(${r.toFixed(2)}deg) scale(${s.toFixed(4)});transform-origin:${from};opacity:${o}">${inner}</div>`;
  const box = (w, h, bg, r, inner = '', st = '') => `<div style="width:${w}px;height:${h}px;background:${bg};border-radius:${r}px;${st}">${inner}</div>`;
  const words = (s, size, c = C.navy, st = '') => `<div style="font-weight:800;font-size:${size}px;line-height:1.05;letter-spacing:-.045em;color:${c};white-space:nowrap;${st}">${s}</div>`;

  // The owl with lids, so it can blink and doze.
  const bird = (w, o = {}) => {
    const { shut = 0, ...rest } = o;
    if (shut < 0.9) {
      if (!shut) return owl(w, rest);
      return owl(w, rest).replace(/<circle cx="[\d.]+" cy="[\d.]+" r="9\.4"[^>]*><circle[^>]*>/g, m => {
        const cy = +m.match(/cy="([\d.]+)"/)[1];
        return `<g transform="translate(0 ${cy}) scale(1 ${1 - shut}) translate(0 ${-cy})">${m}</g>`;
      });
    }
    return owl(w, { ...rest, mode: 'happy' }).replace(/ 51Q(\S+) 39 (\S+) 51/g, ' 45Q$1 57 $2 45');
  };
  const blink = (t, ...when) => Math.max(0, ...when.map(b => 1 - Math.abs(t - b) / 0.09));

  const paper = (title, sub, w = 330, bg = '#fff') => `<div style="width:${w}px;height:${w * 1.5}px;background:${bg};padding:${w * 0.15}px ${w * 0.1}px;clip-path:polygon(0 3%,7% 0,14% 3%,21% 0,29% 3%,36% 0,43% 3%,50% 0,57% 3%,64% 0,71% 3%,79% 0,86% 3%,93% 0,100% 3%,100% 100%,0 100%)">`
    + `<div style="font-weight:800;font-size:${w * 0.16}px;line-height:1.05;letter-spacing:-.04em;color:${C.navy}">${title}</div>${sub ? `<div style="font-weight:700;font-size:${w * 0.09}px;margin-top:${w * 0.05}px;color:#48586F">${sub}</div>` : ''}</div>`;
  const tick = (size, on, c = C.navy) => `<svg width="${size}" height="${size}" viewBox="0 0 32 32" style="display:block"><circle cx="16" cy="16" r="14" fill="none" stroke="${c}" stroke-width="3" opacity="${on ? 0 : 1}"/><circle cx="16" cy="16" r="${15.5 * clamp(on, 0, 1.15)}" fill="${c}"/><path d="M9.500 16.500l4.500 4.500L23 11.500" fill="none" stroke="#fff" stroke-width="3.6" stroke-linecap="round" stroke-linejoin="round" stroke-dasharray="22" stroke-dashoffset="${22 * (1 - clamp(on))}"/></svg>`.replace(/\.500/g, '.5');
  const burst = (x, y, t, reach, n = 9) => t <= 0 || t > 1 ? '' : Array.from({ length: n }, (_, i) => {
    const a = i / n * 2 * Math.PI - 1.5, d = reach * glide(t, 7), s = 64 * (1 - t) * (i % 2 ? 0.7 : 1);
    return at(x + Math.cos(a) * d - s / 2, y + Math.sin(a) * d - s / 2, star(s, ['#fff', C.yellow, C.pink][i % 3]));
  }).join('');

  /** Where words and picture go. Pictures are drawn on a 1080 × 1100 board whose bottom is the edge. */
  function stage(W, H) {
    const tall = H > W, k = tall ? 1 : H / 1100, X = tall ? 0 : W - 1080 * k - 20, Y = tall ? H - 1100 : 0;
    return {
      W, H, tall, size: tall ? 172 : 148,
      board: inner => at(X, Y, inner, { s: k }),
      floor: y => Y + y * k,
      /** Lines rise out of their own row; with `out`, they leave upward. */
      say(lines, t, { c = C.navy, out = Infinity, size, delay = 0.12, sub } = {}) {
        const s = size || this.size, x = tall ? 84 : 120, row = s * 1.12, h = lines.length * row;
        const y = tall ? 250 : (H - h) / 2 - (sub ? 40 : 0);
        return lines.map((l, i) => {
          const p = glide(t - delay * i, 12), q = glide(t - out - 0.05 * i, 12);
          return at(x, y + i * row * 0.9, `<div style="height:${row * 1.12}px;position:relative;overflow:hidden;padding-right:40px">${at(0, mix(row * 1.25, 0, p) - q * row * 1.3, words(l, s, c, 'line-height:1.12'))}<div style="visibility:hidden">${words(l, s, c)}</div></div>`);
        }).join('') + (sub ? at(x + 4, y + h * 0.93 + 26, `<div style="font-weight:700;font-size:${tall ? 50 : 42}px;letter-spacing:-.02em;white-space:nowrap;color:${c}">${sub}</div>`, { o: clamp((t - 0.45) * 5) }) : '');
      },
      sheet: (y, c = C.ice) => at(0, this_y(y), box(W, H, c, 90)),
    };
    function this_y(y) { return Y + y * k; }
  }

  const HEAP = [['Pay rent', 60, 90, -7], ['Call Mom', 640, 60, 6], ['Gym, 7am', 340, 180, 3], ['Book dentist', 20, 360, 5], ['Buy milk', 700, 330, -6], ['Passport!', 380, 430, -4], ['Water plants', 90, 620, -5], ['Send invoice', 690, 600, 7], ['Read more', 390, 700, 2]];
  const TYPED = 'Call Mom tomorrow 6pm !!';
  const DAY = [['Morning walk', 'run', 'orange'], ['Send the invoice', 'check', 'cyan'], ['Drink water', 'drop', 'lime'], ['Call Mom', 'book', 'pink']];

  const SCENES = {
    heap: { dur: 3, bg: C.yellow, events: HEAP.map((_, i) => [0.35 + i * 0.25, 'paper', i]),
      draw: (t, s) => s.say(['So much', 'to do.'], t + 0.3)
        + s.board(HEAP.map(([name, x, y, r], i) => { const p = spring(t - 0.3 - i * 0.25, 8, 9); return at(x, mix(1250, y, p), paper(name, '', 340, ['#fff', C.pink, C.cyan, C.lime, '#fff', C.orange, C.lilac, C.mint, '#fff'][i]), { r: r * p }); }).join('')) },

    meet: { dur: 2.5, bg: C.cyan, events: [[0.35, 'hoot'], [1.5, 'pop', 2]],
      draw: (t, s) => at(mix(-300, s.W * (s.tall ? 0.08 : 0.3), glide(t, 2)) + t * 14, s.floor(s.tall ? 330 : 120), cloud(300)) + at(s.W * (s.tall ? 0.74 : 0.86) - t * 16, s.floor(s.tall ? 110 : 60), cloud(230))
        + s.say(['Meet', 'Sova.'], t - 0.1)
        + s.board(at(110, mix(1250, 250, spring(t - 0.25, 7, 8)), bird(860, { look: [t < 1.2 ? -0.9 : t < 1.9 ? 0.9 : 0, 0], shut: blink(t, 1.2, 1.95) }))) },

    type: { dur: 4.5, bg: C.orange,
      events: [...TYPED].map((_, i) => [0.55 + i * 0.075, 'key', i]).concat([[2.0, 'pop', 1], [2.25, 'pop', 3], [2.5, 'pop', 5], [3.0, 'send']]),
      draw: (t, s) => {
        const n = clamp(Math.floor((t - 0.55) / 0.075) + 1, 0, TYPED.length), txt = TYPED.slice(0, n), sent = glide(t - 3, 10);
        const hl = (a, b, c, t0) => { const p = clamp((t - t0) * 7), seg = txt.slice(a, b); return seg && `<span style="background:linear-gradient(${c},${c}) 0 0/${p * 100}% 100% no-repeat">${seg}</span>`; };
        const chip = (l, x, t0) => at(x, 0, `<div style="background:${C.navy};color:#fff;font-weight:800;font-size:42px;letter-spacing:-.03em;padding:20px 34px 24px;border-radius:50px;white-space:nowrap">${l}</div>`, { s: Math.max(0, spring(t - t0)), from: '50% 50%' });
        const cardIn = glide(t - 0.05, 10);
        return s.say(['Just', 'type it.'], t, { out: 2.4 }) + s.say(['Sova', 'gets it.'], t - 2.5)
          + s.board(
            at(250, mix(1300, 250, spring(t - 3.1, 7, 8)), paper('Call Mom', 'Tomorrow, 6 PM', 620), { r: 5 })
            + at(60 + sent * 1300, mix(1200, 60, cardIn), box(960, 480, '#fff', 64,
              at(56, 48, `<div style="font-weight:700;font-size:38px;color:#48586F">New task</div>`)
              + at(56, 112, `<div style="width:850px;font-weight:800;font-size:92px;line-height:1.16;letter-spacing:-.04em;color:${C.navy};opacity:${1 - clamp((t - 3) * 8)}">${txt.slice(0, 9)}${hl(9, 21, C.yellow, 2)}${txt.slice(21, 22)}${hl(22, 24, C.pink, 2.25)}<span style="display:inline-block;width:7px;height:86px;margin:0 0 -14px 6px;background:${C.orange};opacity:${Math.floor(t * 2.2) % 2 && t > 2.4 ? 0 : 1}"></span></div>`)
              + `<div style="opacity:${1 - clamp((t - 3) * 8)}">${at(56, 356, chip('Tomorrow, 6 PM', 0, 2) + chip('Medium', 392, 2.25))}</div>`
              + at(816, 336, box(104, 104, C.navy, 52, `<svg width="104" height="104" viewBox="-10 -10 44 44"><path d="M12 19V5M6 11l6-6 6 6" fill="none" stroke="#fff" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"/></svg>`), { s: 1 - 0.16 * Math.max(0, 1 - Math.abs(t - 3) / 0.12), from: '50% 50%' })), { r: sent * 8 }));
      } },

    bloom: { dur: 4, bg: C.mint, events: [[1, 'tick', 0], [1.5, 'tick', 1], [2, 'tick', 2], [2.5, 'tick', 3], [2.6, 'bloom']],
      draw: (t, s) => {
        const done = [1, 1.5, 2, 2.5].map(b => spring(t - b, 9, 9)), grow = done.reduce((a, b) => a + b, 0) / 4, open = Math.max(0, spring(t - 2.55, 6, 9));
        const plant = (x, g, b, petal, mid = C.navy) => at(x - 105, 940 - 430 * g, `<svg width="210" height="${440 * g + 6}" viewBox="0 0 62 ${130 * g + 2}" style="overflow:visible;display:block"><path d="M31 30V${132 * g}" stroke="#0B5E39" stroke-width="6"/><g transform="translate(31 ${96 * g}) scale(${clamp(g * 1.1)})"><path d="M0 0Q-21 0-22-20Q-2-20 0 0ZM0-10Q21-10 22-30Q2-30 0-10Z" fill="#0B5E39"/></g><g transform="translate(31 28) scale(${b})">${[0, 60, 120, 180, 240, 300].map(a => `<circle cx="${15 * Math.cos(a * Math.PI / 180)}" cy="${15 * Math.sin(a * Math.PI / 180)}" r="11" fill="${petal}"/>`).join('')}<circle r="9.5" fill="${mid}"/></g></svg>`);
        const habit = (i, name, ic, tone) => at(30 + i * 258, mix(1200, 50, spring(t - 0.15 - i * 0.07, 8, 7)), box(244, 300, C[tone], 48,
          at(26, mix(118, 34, done[i]), icon(ic, 96)) + at(168, 26, tick(52, done[i])) + at(0, 176, box(244, 124, '#fff', 40, `<div style="padding:32px 24px;font-weight:800;font-size:38px;letter-spacing:-.04em;color:${C.navy};white-space:nowrap">${name}</div>`)), 'overflow:hidden'));
        return s.say(['Habits', 'that bloom.'], t)
          + at(-s.W * 0.1, s.floor(900), `<div style="width:${s.W * 1.2}px;height:600px;background:#12804F;border-radius:50% 50% 0 0/90px 90px 0 0"></div>`)
          + s.board([['Walk', 'run', 'orange'], ['Water', 'drop', 'cyan'], ['Read', 'book', 'pink'], ['Rest', 'moon', 'lilac']].map((h, i) => habit(i, ...h)).join('')
            + plant(130, 0.8, 0.9, C.pink) + plant(330, 0.55, 0.6, '#fff', C.yellow) + plant(560, 0.2 + 0.85 * grow, 0.25 + 0.95 * open, C.yellow) + burst(560, 590, t - 2.6, 330)
            + at(740, 610 - 26 * Math.max(0, Math.sin((t - 2.6) * 9)) * (t > 2.6 && t < 3.6 ? 1 : 0), bird(300, { mode: t > 2.6 ? 'happy' : 'open', look: [-0.9, -0.2], shut: t > 2.6 ? 0 : blink(t, 0.9) })));
      } },

    climb: { dur: 4, bg: C.pink, events: [[1, 'tick', 0], [2, 'tick', 2], [3, 'tick', 4], [3.1, 'bloom']],
      draw: (t, s) => {
        const legs = [1, 2, 3].map(b => glide(t - b + 0.05, 11)), p = 0.25 + legs.reduce((a, b) => a + b, 0) * 0.25;
        const track = [[300, 1040], [830, 900], [420, 700], [690, 500], [560, 262]], q = p * 4, i = Math.min(3, Math.floor(q)), f = q - i;
        const x = mix(track[i][0], track[i + 1][0], f), y = mix(track[i][1], track[i + 1][1], f), hop = Math.abs(Math.sin(f * Math.PI)) * 60;
        const line = `M${track.map(a => a.join(' ')).join('L')}`, pct = Math.round(p * 100), top = spring(t - 3.05, 7, 9);
        return s.say(['Big goals,', 'small steps.'], t)
          + at(s.W * (s.tall ? 0.76 : 0.86) - t * 10, s.floor(s.tall ? 330 : 280), cloud(210))
          + s.board(`<svg width="1080" height="1100" viewBox="0 0 1080 1100" style="position:absolute;overflow:visible"><path d="M-300 1500L60 800Q100 730 140 800L500 1500Z" fill="#EE6AA2"/><path d="M-140 1500L510 320Q560 230 610 320L1260 1500Z" fill="${C.violet}"/><path d="M444 440L510 320Q560 230 610 320L676 440L632 412L598 452L560 414L520 454L486 418Z" fill="#fff"/><path d="${line}" fill="none" stroke="#fff" stroke-width="10" stroke-linecap="round" stroke-dasharray="0.1 28"/></svg>`
            + (top > 0 ? at(662, 352, `<svg width="150" height="200" viewBox="0 0 75 100" style="overflow:visible;display:block"><path d="M3 0V-88" stroke="${C.navy}" stroke-width="7" stroke-linecap="round"/><path d="M4 -90L62 -68L4 -44Z" fill="${C.yellow}"/></svg>`, { s: Math.max(0, top) }) : '') + burst(560, 150, t - 3.1, 340)
            + at(x - 105, y - 238 - hop, bird(210, { mode: t > 3.1 ? 'happy' : 'open', look: [track[i + 1][0] > track[i][0] ? 0.9 : -0.9, -0.5] }))
            + at(mix(-600, 40, spring(t - 0.2, 8, 8)), 130, box(390, 270, C.orange, 56, at(38, 34, words('Half marathon', 44)) + at(36, 92, words(pct + '<span style="font-size:.5em">%</span>', 150)))));
      } },

    hours: { dur: 4, bg: C.pink, events: [[0.05, 'chime', 0], [1, 'chime', 2], [2, 'chime', 4], [3, 'chime', 7]],
      draw: (t, s) => {
        const part = clamp(Math.floor(t + 0.02), 0, 3), l = t - part, tones = [C.pink, C.cyan, C.orange, C.night], names = ['Morning.', 'Afternoon.', 'Evening.', 'Good night.'];
        const bg = blend(tones[Math.max(0, part - 1)], tones[part], l * 10), night = glide(t - 3, 8), ink = part === 3 ? '#fff' : C.navy;
        const a = mix(-0.15, 1.12, t / 4) * Math.PI, sx = 540 - Math.cos(a) * 470, sy = 640 - Math.sin(a) * (s.tall ? 560 : 430);
        return at(0, 0, box(s.W, s.H, bg, 0))
          + names.map((n, i) => i === part || (i === part - 1 && l < 0.5) ? s.say([n], t - i + (i ? 0 : 0.1), { c: i === part ? ink : (part === 3 ? '#fff' : C.navy), out: i === part ? Infinity : 0.98, size: s.tall ? 186 : 168, sub: i === part && part === 0 ? '' : '' }) : '').join('')
          + s.board((part === 3 ? [[300, 60, 60], [860, 60, 44], [940, 420, 56], [980, 660, 40], [620, 40, 34]].map(([x, y, w], i) => at(x, y, star(w, i % 2 ? '#fff' : C.yellow), { s: Math.max(0, spring(l - i * 0.06)), from: '50% 50%' })).join('') + at(mix(200, 640, night), mix(700, 90, night), `<svg width="230" height="230" viewBox="0 0 24 24"><path d="M19 14A8 8 0 1 1 10 5a7 7 0 0 0 9 9z" fill="#fff"/></svg>`)
            : at(sx - 150, sy - 150, box(300, 300, part === 2 ? C.yellow : part === 0 ? '#fff' : C.yellow, 150)))
            + [['slip', 70, -8], ['run', 240, 6], ['drop', 830, 8]].map(([k, x, r], i) => { const gone = glide(t - 1 - i, 9); return at(x, mix(690, 1150, gone), k === 'slip' ? slip(210) : card(200, k, k === 'run' ? 'lime' : 'yellow'), { r }); }).join('')
            + at(270, 450, bird(540, { look: [Math.cos(a) * -0.9, -0.5], shut: part === 3 ? clamp((t - 3.1) * 5) : blink(t, 0.95, 1.95) })))
          + s.sheet(960, blend(C.ice, C.navy, (t - 3) * 5));
      } },

    done: { dur: 4, bg: C.violet, events: [[0.5, 'tick', 0], [1, 'tick', 1], [1.5, 'tick', 2], [2, 'tick', 4], [2.1, 'finish']],
      draw: (t, s) => {
        const B = [0.5, 1, 1.5, 2], left = B.filter(b => t < b).length, over = t - 2.05;
        const say = left ? s.say([`${left} to go.`], t < 0.5 ? t : 1, { c: '#fff', size: s.tall ? 200 : 168 }) : s.say(['All', 'done.'], over, { c: '#fff', size: s.tall ? 250 : 210 });
        const gone = B.map(b => glide(t - b - 0.32, 11)), rise = spring(over - 0.1, 7, 9);
        const rows = DAY.map(([n, ic, tone], i) => {
          const y = 90 + i * 190 - gone.slice(0, i).reduce((a, b) => a + b, 0) * 190, on = spring(t - B[i], 9, 9);
          return at(50 + gone[i] * 1200, mix(1200, y, spring(t - 0.05 - i * 0.05, 8, 6)), box(980, 170, '#fff', 56, at(36, 45, tick(80, on)) + at(146, 46, words(n, 62, on > 0.5 ? '#7F8DA3' : C.navy, on > 0.5 ? 'text-decoration:line-through;text-decoration-thickness:6px' : '')) + at(846, 35, box(100, 100, C[tone], 32, at(22, 22, icon(ic, 56))))));
        }).join('');
        return say + s.board(rows + at(-60 + 600 - 720, mix(1150, 440, rise) , box(1440, 1440, '#7577EE', 720))
          + at(80, mix(1300, 640, spring(over - 0.25)), slip(230), { r: -9 }) + at(800, mix(1300, 650, spring(over - 0.32)), card(220, 'check', 'mint'), { r: 8 })
          + at(250, mix(1300, 330, rise) - (over > 0.9 ? Math.abs(Math.sin((over - 0.9) * 8)) * 34 * clamp(2 - over) : 0), bird(580, { mode: 'happy' })) + burst(540, 500, over - 0.25, 520, 12)) + s.sheet(1010);
      } },

    end: { dur: 4, bg: C.cyan, events: [[0.15, 'pop', 0], [0.4, 'hoot'], [0.5, 'final']],
      draw: (t, s) => at(s.W * (s.tall ? 0.05 : 0.4) + t * 10, s.floor(s.tall ? 240 : 150), cloud(230)) + at(s.W * (s.tall ? 0.72 : 0.8) - t * 10, s.floor(s.tall ? 90 : 60), cloud(280))
        + at(s.tall ? 84 : 120, s.tall ? 210 : 190, `<svg width="170" height="170" viewBox="0 0 1024 1024" style="border-radius:40px;display:block">${ICON}</svg>`, { s: Math.max(0, spring(t - 0.12)), from: '50% 50%' })
        + at(0, s.tall ? 170 : 30, s.say(['Sova.'], t - 0.3, { size: s.tall ? 300 : 250, sub: '<b style="font-weight:800">Your day, beautifully done.</b>' }))
        + s.board(at(70, mix(1300, 690, spring(t - 0.75)), slip(250), { r: -9 }) + at(236, mix(1300, 600, spring(t - 0.85)), card(230, 'run', 'orange'), { r: -3 }) + at(830, mix(1300, 670, spring(t - 0.95)), card(230, 'drop', 'lime'), { r: 8 })
          + at(330, mix(1300, 520, spring(t - 0.4, 7, 8)), bird(560, { look: [t < 2.2 ? 0 : -0.7, t < 2.2 ? 0 : -0.6], shut: blink(t, 1.6, 2.2, 3.4) })))
        + s.sheet(1000, C.navy) + at(0, s.H - (s.tall ? 66 : 74), `<div style="width:${s.W}px;text-align:center;font-weight:700;font-size:${s.tall ? 40 : 36}px;color:#fff;opacity:${clamp((t - 1) * 4)}">For iPhone, iPad and Apple Watch</div>`) },
  };

  const CUTS = { film: ['heap', 'meet', 'type', 'bloom', 'climb', 'hours', 'done', 'end'], teaser: ['meet', 'type', 'done', 'end'] };
  const SLIDE = 0.12; // the next poster starts moving this much before its beat
  const plan = cut => { let t = 0; return CUTS[cut].map(n => { const start = t; t += SCENES[n].dur; return { n, start, end: t }; }); };
  window.FILM = {
    length: cut => plan(cut).at(-1).end,
    events: cut => plan(cut).flatMap(({ n, start }) => [...(start ? [[start - SLIDE, 'slide']] : []), ...SCENES[n].events.map(([t, ...e]) => [start + t, ...e])]).sort((a, b) => a[0] - b[0]),
    frame(cut, t, W, H) {
      const s = stage(W, H);
      return plan(cut).filter(p => t >= p.start - (p.start ? SLIDE : 0) && t < p.end + 0.6).map(p => {
        const y = p.start ? mix(H + 20, 0, glide(t - p.start + SLIDE, 11)) : 0, r = Math.min(110, y * 0.6 + 0) || 0;
        const local = Math.min(t - p.start, SCENES[p.n].dur + 0.6);
        return `<div style="position:absolute;inset:0;overflow:hidden;background:${SCENES[p.n].bg};transform:translateY(${y.toFixed(2)}px);border-radius:${r.toFixed(1)}px ${r.toFixed(1)}px 0 0">${SCENES[p.n].draw(local, s)}</div>`;
      }).join('');
    },
  };
})();
