// Sova's drawings for marketing images: the same owl, papers and flowers as in
// the app (OwlMark.swift, SceneKit.swift), as SVG strings.
const C = { navy: '#0A1C38', yellow: '#FFD23F', orange: '#FF6B4A', pink: '#FFB1D0', lilac: '#A5A3FF', cyan: '#4DB3FF',
  mint: '#34C77F', lime: '#B8E550', violet: '#5456DA', night: '#1E4FA8', ice: '#E6F3FE', owl: '#FFE94D', eye: '#2B1677' };
const ICONS = {
  run: 'M13 4a2 2 0 1 0 0-.1M10 21l2-6-3-3 1-5 4 1 2 3h3M9 7l-4 3v3', drop: 'M12 3s6 7 6 11a6 6 0 0 1-12 0c0-4 6-11 6-11z',
  book: 'M12 7C9 5 6 4.500 3 5v13c3-.500 6 0 9 2 3-2 6-2.500 9-2V5c-3-.500-6 0-9 2zM12 7v13'.replace(/\.500/g, '.5'),
  moon: 'M19 14A8 8 0 1 1 10 5a7 7 0 0 0 9 9z', leaf: 'M5 19C5 9 11 5 20 4c0 10-5 15-13 13', check: 'M5 13l5 5L20 7',
  flag: 'M6 21V4M6 5c5-3 7 3 13 0v9c-6 3-8-3-13 0',
};
const icon = (n, s, c = C.navy) => `<svg width="${s}" height="${s}" viewBox="0 0 24 24"><path d="${ICONS[n]}" fill="${n === 'drop' || n === 'moon' ? c : 'none'}" stroke="${c}" stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round"/></svg>`;

/** The owl. mode: open, happy. look: where the pupils point, -1…1. */
function owl(w, { mode = 'open', look = [0.4, 0], crown = false } = {}) {
  const eye = x => `<circle cx="${x}" cy="47" r="17" fill="${C.eye}"/>` + (mode === 'happy'
    ? `<path d="M${x - 9} 51Q${x} 39 ${x + 9} 51" fill="none" stroke="${C.owl}" stroke-width="5.500" stroke-linecap="round"/>`.replace('.500', '.5')
    : `<circle cx="${x + look[0] * 4}" cy="${48 + look[1] * 4}" r="9.4" fill="${C.owl}"/><circle cx="${x + 3.4 + look[0] * 4}" cy="${44.6 + look[1] * 4}" r="3.1" fill="${C.eye}"/>`);
  return `<svg width="${w}" height="${w * 1.36}" viewBox="-14 -30 128 174" style="display:block;overflow:visible;margin-top:${-w * 0.2}px">`
    + `<ellipse cx="38" cy="119" rx="9" ry="5" fill="#FFA03A"/><ellipse cx="62" cy="119" rx="9" ry="5" fill="#FFA03A"/>`
    + `<path d="M-6 66Q-12 92 8 104Q4 84 6 66ZM106 66Q112 92 92 104Q96 84 94 66Z" fill="${C.owl}"/>`
    + `<path d="M10 0Q30 21.6 50 18.4Q70 21.6 90 0C110 45.4 104 116 50 116C-4 116 -10 45.4 10 0Z" fill="${C.owl}"/>`
    + `<ellipse cx="50" cy="90" rx="25" ry="22" fill="#FFF4A8"/><path d="M40 84Q45 88 50 84Q55 88 60 84M43 95Q46.5 98.5 50 95Q53.5 98.5 57 95" fill="none" stroke="${C.owl}" stroke-width="2.4" stroke-linecap="round"/>`
    + `<circle cx="14" cy="63" r="6.4" fill="#FF7BA0"/><circle cx="86" cy="63" r="6.4" fill="#FF7BA0"/><path d="M44 62H56L50 72Z" fill="#FFA03A"/>${eye(30)}${eye(70)}`
    + (crown ? `<g transform="translate(50 13) rotate(-6)"><path d="M-24 8L-28 -20L-13 -8L0 -26L13 -8L28 -20L24 8Z" fill="${C.yellow}"/><rect x="-24" y="3" width="48" height="8" rx="2.5" fill="#E29A00"/><circle cx="-28" cy="-21" r="4" fill="#FF5C93"/><circle cy="-27" r="4.6" fill="${C.cyan}"/><circle cx="28" cy="-21" r="4" fill="#FF5C93"/></g>` : '') + '</svg>';
}
/** A task: a torn paper slip. */
const slip = w => `<svg width="${w}" height="${w * 1.3}" viewBox="0 0 100 130" style="display:block"><path d="M6 10L15 3L24 10L33 3L42 10L50 3L58 10L67 3L76 10L85 3L94 10V130H6Z" fill="#fff"/><path d="M20 32H62" stroke="${C.navy}" stroke-width="9" stroke-linecap="round"/><path d="M20 54H80M20 71H80M20 88H56" stroke="#A9BBD6" stroke-width="5" stroke-linecap="round"/></svg>`;
/** A ritual or goal: a card in its color. */
const card = (w, name, tone) => `<div style="width:${w}px;height:${w * 1.3}px;border-radius:${w * 0.2}px;background:${C[tone] || tone};padding-top:${w * 0.17}px;display:flex;flex-direction:column;align-items:center;gap:${w * 0.1}px">${icon(name, w * 0.48)}<i style="width:${w * 0.56}px;height:${w * 0.08}px;border-radius:9px;background:rgba(255,255,255,.9)"></i></div>`;
const flower = (h, petal, middle = C.navy) => `<svg width="${h * 0.62}" height="${h}" viewBox="0 0 62 100" style="display:block"><path d="M31 40V100" stroke="#12804F" stroke-width="6"/><path d="M31 84Q12 84 11 66Q29 66 31 84ZM31 74Q50 74 51 56Q33 56 31 74Z" fill="#12804F"/>${[0, 60, 120, 180, 240, 300].map(a => `<circle cx="${31 + 15 * Math.cos(a * Math.PI / 180)}" cy="${28 + 15 * Math.sin(a * Math.PI / 180)}" r="11" fill="${petal}"/>`).join('')}<circle cx="31" cy="28" r="9.500" fill="${middle}"/></svg>`.replace('9.500', '9.5');
const cloud = w => `<svg width="${w}" height="${w * 0.6}" viewBox="0 0 80 48" style="display:block"><path d="M12 44a12 12 0 0 1 0-24h3a15 15 0 0 1 22-10a19 19 0 0 1 29 12h2a11 11 0 0 1 0 22z" fill="#fff"/></svg>`;
const star = (w, c = C.yellow) => `<svg width="${w}" height="${w}" viewBox="-10 -10 20 20" style="display:block"><path d="M0-10C1.100-2.800 2.800-1.100 10 0C2.800 1.100 1.100 2.800 0 10C-1.100 2.800-2.800 1.100-10 0C-2.800-1.100-1.100-2.800 0-10Z" fill="${c}"/></svg>`.replace(/(\d)\.(\d)00/g, '$1.$2');
module.exports = { C, icon, owl, slip, card, flower, cloud, star };
