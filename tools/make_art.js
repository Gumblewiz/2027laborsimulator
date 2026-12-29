// Draws the goblins, benches, tower and everything else, and saves them under art/.
// Run it from the project folder with: node tools/make_art.js   (needs Playwright)
// One tile is 100 units wide. Change a drawing here, or just paint over the PNG files by hand.
const { chromium } = require('playwright');
const fs = require('fs');
const path = require('path');
const ART = path.join(__dirname, '..', 'art');

const INK = '#1b1511';
const o = (w = 3.5) => `stroke="${INK}" stroke-width="${w}" stroke-linejoin="round" stroke-linecap="round"`;
const g = (x, y, s, extra = '') => `<g transform="translate(${x} ${y}) ${extra}">${s}</g>`;
const shadow = (x, y, w, h, a = 0.28) => `<ellipse cx="${x}" cy="${y}" rx="${w}" ry="${h}" fill="#000" opacity="${a}"/>`;

// --- Goblins -----------------------------------------------------------------
const SKIN = '#7fb53c', SKIN2 = '#5f9130', LIGHT = '#a2d257';
const CLOTHES = [['#8a5a33', '#6b4426'], ['#a3472f', '#7d3422'], ['#3f6b8a', '#2e506a'], ['#7a5a92', '#5b4270']];

const limb = (d, w, c) => `<path d="${d}" fill="none" stroke="${INK}" stroke-width="${w + 6}" stroke-linecap="round" stroke-linejoin="round"/><path d="${d}" fill="none" stroke="${c}" stroke-width="${w}" stroke-linecap="round" stroke-linejoin="round"/>`;
const foot = (x, y, c = '#4a3222') => `<ellipse cx="${x}" cy="${y}" rx="8.5" ry="5.5" fill="${c}" ${o(3)}/>`;

function headFront(hat, back = false) {
  const ears = [-1, 1].map(s => `<path d="M${50 + s * 16} 38 Q${50 + s * 34} 22 ${50 + s * 45} 27 Q${50 + s * 38} 44 ${50 + s * 18} 52 Z" fill="${SKIN}" ${o()}/>` +
    (back ? '' : `<path d="M${50 + s * 22} 41 Q${50 + s * 33} 30 ${50 + s * 38} 31 Q${50 + s * 33} 41 ${50 + s * 22} 47 Z" fill="#c98a6a"/>`)).join('');
  const face = back ? `<path d="M34 50 Q50 60 66 50" fill="none" stroke="${SKIN2}" stroke-width="3"/>` :
    [-1, 1].map(s => `<ellipse cx="${50 + s * 9}" cy="43" rx="6.6" ry="7" fill="#ffe14a" ${o(2.5)}/><circle cx="${50 + s * 8}" cy="44" r="2.8" fill="${INK}"/>`).join('') +
    `<path d="M46 47 Q50 44 54 47 L53 55 Q50 58 47 55 Z" fill="${SKIN2}" ${o(2)}/><path d="M39 58 Q50 65 61 58" fill="none" ${o(2.5)}/><path d="M43 59.5 l2.5 -5 l2.5 6 Z" fill="#fff"/>`;
  return ears + `<ellipse cx="50" cy="46" rx="22" ry="18.5" fill="${SKIN}" ${o()}/><path d="M33 38 Q40 30 50 31" fill="none" stroke="${LIGHT}" stroke-width="4" stroke-linecap="round"/>` + face + (HATS[hat] ? HATS[hat](back) : '');
}
const HATS = {
  cap: () => `<path d="M29 40 Q30 22 50 22 Q70 22 71 40 Q50 32 29 40 Z" fill="#7a4e2c" ${o()}/>`,
  hood: () => `<path d="M28 41 Q32 24 46 21 Q58 8 70 12 Q64 18 66 26 Q72 33 72 41 Q50 31 28 41 Z" fill="#b33d2b" ${o()}/>`,
  band: () => `<path d="M29 39 Q50 28 71 39 L70 31 Q50 20 30 31 Z" fill="#3f7fb0" ${o()}/>`,
  tuft: () => `<path d="M42 29 Q38 16 44 14 Q47 20 48 22 Q50 10 56 10 Q55 20 55 23 Q62 16 65 20 Q60 26 59 30 Z" fill="#3a2a20" ${o(2.5)}/>`,
  candle: () => `<path d="M28 39 Q29 21 50 21 Q71 21 72 39 Q50 32 28 39 Z" fill="#c79a2c" ${o()}/><rect x="46" y="10" width="8" height="14" fill="#f3ead0" ${o(2.5)}/><path d="M50 -1 Q56 6 50 10 Q44 6 50 -1 Z" fill="#ff9a2e" ${o(1.5)}/>`,
  beret: () => `<path d="M27 34 Q26 18 50 19 Q78 20 74 33 Q50 26 27 34 Z" fill="#8f2f6b" ${o()}/><path d="M52 19 l4 -7" ${o(4)}/>`,
  chef: () => `<path d="M33 33 Q22 22 34 15 Q38 4 50 8 Q62 4 66 15 Q78 22 67 33 Q50 27 33 33 Z" fill="#f3ead8" ${o()}/>`,
  goggles: () => `<path d="M29 37 Q50 27 71 37 L70 30 Q50 20 30 30 Z" fill="#5a4632" ${o(3)}/><circle cx="41" cy="29" r="6.5" fill="#9fd8e8" ${o(3)}/><circle cx="59" cy="29" r="6.5" fill="#9fd8e8" ${o(3)}/>`,
  skull: () => `<path d="M34 34 Q28 8 50 7 Q72 8 66 34 Q50 27 34 34 Z" fill="#e9e2cf" ${o()}/><circle cx="43" cy="21" r="4.5" fill="${INK}"/><circle cx="57" cy="21" r="4.5" fill="${INK}"/><path d="M33 17 Q20 14 18 2 Q30 6 36 11 M67 17 Q80 14 82 2 Q70 6 64 11" fill="#e9e2cf" ${o(3)}/>`,
  pot: () => `<path d="M31 34 L34 16 Q50 11 66 16 L69 34 Q50 28 31 34 Z" fill="#7c8a90" ${o()}/><path d="M66 20 q10 -2 9 6" fill="none" ${o(3.5)}/>`,
};
function bodyFront([c, d], apron) {
  return `<path d="M36 60 Q50 56 64 60 L69 85 Q50 91 31 85 Z" fill="${c}" ${o()}/>` +
    (apron ? `<path d="M41 62 L59 62 L62 86 Q50 89 38 86 Z" fill="${apron}" ${o(2.5)}/>` : `<path d="M32.5 77 Q50 82 67.5 77" fill="none" stroke="${d}" stroke-width="6"/><rect x="46" y="76" width="8" height="7" fill="#e0b13a" ${o(1.5)}/>`);
}
const UP = s => limb(`M${50 + s * 15} 64 Q${50 + s * 30} 46 ${50 + s * 21} 20`, 6.5, SKIN);

function walker(v, view, f, carry) {
  const clothes = CLOTHES[v], hat = ['cap', 'hood', 'band', 'tuft'][v];
  const step = [7, 0, -7, 0][f], bob = f % 2 ? -3 : 0, swing = [6, 0, -6, 0][f];
  if (view === 1) { // Walking right.
    const legs = foot(50 - step * 1.5, 90 - (f === 1 ? 5 : 0), '#38261a') + foot(50 + step * 1.5, 90 - (f === 3 ? 5 : 0));
    const arm = carry ? limb('M49 64 Q62 48 56 20', 6.5, SKIN) : limb(`M49 64 Q${46 - swing} 74 ${52 - swing * 2} 78`, 6.5, SKIN);
    const far = carry ? limb('M52 63 Q46 44 45 20', 6.5, SKIN2) : '';
    const top = `<path d="M38 60 Q50 55 61 61 L64 85 Q50 91 35 85 Z" fill="${clothes[0]}" ${o()}/><path d="M36 77 Q50 82 63 77" fill="none" stroke="${clothes[1]}" stroke-width="6"/>` +
      `<path d="M66 44 Q84 45 86 51 Q76 57 66 54 Z" fill="${SKIN}" ${o()}/><ellipse cx="53" cy="46" rx="20" ry="18" fill="${SKIN}" ${o()}/><path d="M66 45.5 Q76 46 82 50 Q74 54 64 52 Z" fill="${SKIN}"/>` +
      `<ellipse cx="62" cy="42" rx="6" ry="6.8" fill="#ffe14a" ${o(2.5)}/><circle cx="64" cy="43" r="2.8" fill="${INK}"/><path d="M58 58 Q64 61 70 57" fill="none" ${o(2.5)}/><path d="M62 59 l2.5 -5 l2.5 5 Z" fill="#fff"/>` +
      g(3, 0, HATS[hat]()) + `<path d="M46 40 Q30 20 12 ${27 + (f % 2 ? 4 : 0)} Q22 48 44 54 Z" fill="${SKIN}" ${o()}/><path d="M40 43 Q29 30 20 31 Q28 44 40 49 Z" fill="#c98a6a"/>`;
    return shadow(50, 92, 20, 6) + legs + g(0, bob, far + top + arm);
  }
  const back = view === 2;
  const legs = foot(41, 90 - Math.max(0, step) * 0.8) + foot(59, 90 + Math.min(0, step) * 0.8);
  const arms = carry ? UP(-1) + UP(1) : limb(`M36 64 Q26 70 ${27 + swing * 0.5} ${78 + swing}`, 6.5, SKIN) + limb(`M64 64 Q74 70 ${73 + swing * 0.5} ${78 - swing}`, 6.5, SKIN);
  return shadow(50, 92, 20, 6) + legs + g(0, bob, (back ? arms : '') + bodyFront(clothes) + (back ? '' : arms) + headFront(hat, back));
}

// Workers stand still. Their right arm is a separate picture, so the game can swing it.
const WORKERS = [ // costume, clothes, apron
  ['candle', 0, null], ['cap', 2, '#c9a36a'], ['band', 1, '#8a6a48'], ['beret', 3, '#efe6d2'], ['chef', 2, '#efe6d2'], ['goggles', 0, '#6d4b32'], ['skull', 3, null], ['pot', 1, null],
];
const worker = i => shadow(50, 92, 22, 6) + foot(41, 90) + foot(59, 90) + bodyFront(CLOTHES[WORKERS[i][1]], WORKERS[i][2]) +
  limb('M36 64 Q24 70 32 77', 6.5, SKIN) + headFront(WORKERS[i][0]);

// Each arm hangs from the middle of its cell and points straight up when it is not turned.
const ARM = limb('M50 50 L50 28', 6.5, SKIN);
const wood = (x1, y1, x2, y2, w = 5) => limb(`M${x1} ${y1} L${x2} ${y2}`, w, '#a5743f');
const TOOLS = [
  wood(50, 34, 50, 2) + `<path d="M26 12 Q50 -6 74 12 Q50 6 26 12 Z" fill="#aab4b8" ${o(3)}/>` + ARM,
  `<path d="M46 26 L88 14 L88 24 L46 38 Z" fill="#c3ccd0" ${o(2.5)}/><path d="M50 38 l5 3 l3 -5 l5 3 l3 -5 l5 3 l3 -5 l5 3 l3 -5" fill="none" ${o(2)}/>` + `<rect x="40" y="22" width="12" height="16" rx="4" fill="#a5743f" ${o(3)}/>` + ARM,
  ARM,
  wood(50, 34, 50, 10, 4) + `<path d="M44 12 Q42 0 50 -8 Q58 0 56 12 Z" fill="#fff" ${o(2.5)}/>` + ARM,
  wood(50, 60, 50, -6) + `<path d="M43 60 h14 v22 q-7 6 -14 0 Z" fill="#a5743f" ${o(3)}/>`,
  wood(50, 34, 50, 6) + `<rect x="33" y="-4" width="34" height="17" rx="3" fill="#8b969b" ${o(3)}/><rect x="36" y="-2" width="28" height="5" fill="#c3ccd0"/>` + ARM,
  wood(50, 62, 50, 4) + `<path d="M50 -10 L60 2 L50 14 L40 2 Z" fill="#9be86a" ${o(3)}/>` + ARM,
  ARM,
];

// --- Furniture ---------------------------------------------------------------
const PROPS = { // each in a cell of 200 x 200, standing on y = 180
  table: `${shadow(100, 176, 62, 12)}<path d="M52 140 v36 M148 140 v36" ${o(14)}/><path d="M52 140 v35 M148 140 v35" stroke="#7a5230" stroke-width="7"/><rect x="38" y="118" width="124" height="34" rx="4" fill="#b98748" ${o(4)}/><path d="M40 146 h120" stroke="#8a5f30" stroke-width="8"/><path d="M50 127 h50 M112 131 h38" stroke="#9c6f39" stroke-width="3" stroke-linecap="round"/>`,
  vise: `${shadow(100, 176, 46, 10)}<path d="M66 150 v26 M134 150 v26" ${o(13)}/><path d="M66 150 v25 M134 150 v25" stroke="#7a5230" stroke-width="6"/><rect x="52" y="126" width="96" height="30" rx="4" fill="#b98748" ${o(4)}/><path d="M54 151 h92" stroke="#8a5f30" stroke-width="7"/>`,
  wheel: `${shadow(100, 174, 50, 12)}<path d="M100 150 v24" ${o(20)}/><path d="M100 150 v23" stroke="#7a5230" stroke-width="12"/><ellipse cx="100" cy="147" rx="50" ry="22" fill="#7a5a34" ${o(4)}/><ellipse cx="100" cy="138" rx="50" ry="22" fill="#c69a5c" ${o(4)}/><ellipse cx="100" cy="138" rx="36" ry="14" fill="none" stroke="#9c6f39" stroke-width="3"/>`,
  anvil: `${shadow(100, 176, 42, 11)}<path d="M76 150 h48 l6 26 h-60 Z" fill="#6b4a2c" ${o(4)}/><path d="M50 122 h92 q14 2 18 8 q-14 10 -34 10 l-6 12 h-40 l-6 -12 q-20 -2 -24 -18 Z" fill="#6f7a80" ${o(4)}/><path d="M56 126 h84" stroke="#a9b4b9" stroke-width="5" stroke-linecap="round"/>`,
  cauldron: `${shadow(100, 176, 60, 14)}<path d="M70 176 l14 -14 M130 176 l-14 -14 M100 180 v-14" ${o(10)}/><path d="M78 178 q8 -22 14 -4 q8 -24 16 0 q6 -16 14 4 Z" fill="#ff9a2e" stroke="#c43d17" stroke-width="3"/><path d="M42 112 Q34 168 100 168 Q166 168 158 112 Z" fill="#3b3f45" ${o(4)}/><path d="M54 126 Q56 152 82 158" fill="none" stroke="#6a727a" stroke-width="6" stroke-linecap="round"/><ellipse cx="100" cy="112" rx="62" ry="20" fill="#565e66" ${o(4)}/>`,
  pots: `${shadow(100, 174, 40, 10)}<path d="M66 146 h30 v26 q-15 6 -30 0 Z" fill="#8f9a9f" ${o(4)}/><path d="M104 150 h30 v24 q-15 6 -30 0 Z" fill="#a5743f" ${o(4)}/>`,
  crate: `${shadow(100, 176, 36, 9)}<rect x="68" y="136" width="64" height="40" rx="3" fill="#a5743f" ${o(4)}/><path d="M70 149 h60 M70 162 h60" stroke="#7a5230" stroke-width="4"/>`,
  stool: `${shadow(100, 176, 30, 8)}<path d="M80 150 l-5 25 M120 150 l5 25" ${o(10)}/><path d="M80 150 l-5 24 M120 150 l5 24" stroke="#7a5230" stroke-width="4"/><rect x="70" y="136" width="60" height="16" rx="4" fill="#b98748" ${o(4)}/>`,
  sign: `${shadow(104, 176, 18, 6)}<path d="M100 176 v-92" ${o(14)}/><path d="M100 175 v-91" stroke="#8a5f30" stroke-width="8"/><path d="M96 78 h44 l14 11 l-14 11 h-44 Z" fill="#c69a5c" ${o(4)}/><path d="M104 106 h-40 l-13 10 l13 10 h40 Z" fill="#b98748" ${o(4)}/><path d="M106 89 h28 M68 116 h26" stroke="#5c3f22" stroke-width="4" stroke-linecap="round"/>`,
  zip: `${shadow(100, 176, 40, 10)}<path d="M66 176 L96 76 M134 176 L104 76 M76 146 h48" ${o(13)}/><path d="M66 175 L96 77 M134 175 L104 77 M76 146 h48" stroke="#a5743f" stroke-width="7" stroke-linecap="round"/><circle cx="100" cy="76" r="13" fill="#8b969b" ${o(4)}/><circle cx="100" cy="76" r="4" fill="${INK}"/>`,
  slime: `${shadow(100, 174, 44, 11)}<path d="M54 172 Q46 122 78 108 Q100 96 124 110 Q154 124 146 172 Q100 184 54 172 Z" fill="#b25fd0" ${o(4)}/><path d="M68 132 Q76 116 92 114" fill="none" stroke="#e3b0f2" stroke-width="7" stroke-linecap="round"/><circle cx="82" cy="136" r="9" fill="#fff" ${o(3)}/><circle cx="118" cy="136" r="9" fill="#fff" ${o(3)}/><circle cx="84" cy="138" r="4" fill="${INK}"/><circle cx="116" cy="138" r="4" fill="${INK}"/><path d="M76 153 Q100 174 124 153 Q100 160 76 153 Z" fill="#5a1f6e" ${o(3)}/>`,
  runes: `<circle cx="100" cy="100" r="70" fill="#1f2a1c" opacity=".55"/><circle cx="100" cy="100" r="68" fill="none" stroke="#9be86a" stroke-width="4"/><circle cx="100" cy="100" r="50" fill="none" stroke="#9be86a" stroke-width="2.5"/><path d="M100 50 L143 125 L57 125 Z M100 150 L143 75 L57 75 Z" fill="none" stroke="#9be86a" stroke-width="3"/>` + [...Array(8)].map((_, i) => `<path transform="rotate(${i * 45} 100 100)" d="M100 35 v10 l5 -4 M96 38 h8" fill="none" stroke="#d3ffb0" stroke-width="2.5"/>`).join(''),
  wizard: `<path d="M58 182 Q60 128 100 122 Q140 128 142 182 Z" fill="#6b3fa0" ${o(4)}/><path d="M74 104 Q74 88 100 88 Q126 88 126 104 Q124 128 116 142 Q108 162 100 172 Q92 162 84 142 Q76 128 74 104 Z" fill="#eceaf2" ${o(4)}/><path d="M80 98 Q80 84 100 84 Q120 84 120 98 Q118 110 100 112 Q82 110 80 98 Z" fill="#e9b98e" ${o(3)}/><path d="M97 98 h6 l4 12 q-7 6 -13 0 Z" fill="#d99b74" ${o(2.5)}/><circle cx="90" cy="98" r="3.4" fill="${INK}"/><circle cx="110" cy="98" r="3.4" fill="${INK}"/><path d="M82 91 l13 3 M118 91 l-13 3" ${o(5)}/><path d="M82 114 Q92 108 100 115 Q108 108 118 114 Q110 124 100 119 Q90 124 82 114 Z" fill="#fff" ${o(2.5)}/><path d="M58 88 Q78 80 82 72 L104 14 Q120 10 128 22 Q116 24 114 34 L120 72 Q124 80 142 88 Q100 100 58 88 Z" fill="#6b3fa0" ${o(4)}/><path d="M79 78 Q100 88 121 78 L120 70 Q100 79 82 70 Z" fill="#e3b02c" ${o(2)}/><path d="M102 44 l3 7 l7 0 l-5 5 l2 7 l-7 -4 l-7 4 l2 -7 l-5 -5 l7 0 Z" fill="#ffd84a"/>`,
  bang: `<path d="M100 60 q26 0 26 28 q0 14 -12 22 l-14 18 l-14 -18 q-12 -8 -12 -22 q0 -28 26 -28 Z" fill="#e8452f" ${o(5)}/><path d="M100 72 v18" stroke="#fff" stroke-width="8" stroke-linecap="round"/><circle cx="100" cy="103" r="4.6" fill="#fff"/>`,
};
const PROP_NAMES = Object.keys(PROPS);

// --- Ground pieces -----------------------------------------------------------
function pathTile(mask) { // bits: right, down, left, up
  const boxes = (i) => [[i, i, 100 - i, 100 - i]].concat([[60, i, 101, 100 - i], [i, 60, 100 - i, 101], [-1, i, 40, 100 - i], [i, -1, 100 - i, 40]].filter((_, d) => mask >> d & 1));
  const lay = (i, r, c) => boxes(i).map(([a, b, x, y], k) => `<rect x="${a}" y="${b}" width="${x - a}" height="${y - b}" rx="${k ? 0 : r}" fill="${c}"/>`).join('');
  const stones = [[22, 30, 4], [70, 24, 3], [34, 72, 3.5], [76, 70, 4.5], [52, 48, 2.5]].map(([x, y, r]) => `<ellipse cx="${x}" cy="${y}" rx="${r * 1.3}" ry="${r}" fill="#8a6b42"/><ellipse cx="${x - .6}" cy="${y - 1}" rx="${r}" ry="${r * .6}" fill="#c9a671"/>`).join('');
  return lay(6, 22, '#4b3821') + lay(9, 20, '#83633a') + lay(14, 16, '#a9844f') + stones;
}
const feet = [[30, 40], [58, 40]].map(([x, y]) => `<ellipse cx="${x}" cy="${y}" rx="8" ry="4.5" fill="#6d5130"/><ellipse cx="${x + 14}" cy="${y + 20}" rx="8" ry="4.5" fill="#6d5130"/><circle cx="${x + 10}" cy="${y}" r="2" fill="#6d5130"/><circle cx="${x + 24}" cy="${y + 20}" r="2" fill="#6d5130"/>`).join('');
const arrow = `<path d="M36 28 L62 50 L36 72" fill="none" stroke="#1b1511" stroke-width="17" stroke-linecap="round" stroke-linejoin="round"/><path d="M36 28 L62 50 L36 72" fill="none" stroke="#ffe08a" stroke-width="9" stroke-linecap="round" stroke-linejoin="round"/>`;
const bridge = `<path d="M-1 18 h102 v66 h-102 Z" fill="${INK}"/><path d="M-1 22 h102 v52 h-102 Z" fill="#b98748"/>` + [0, 1, 2, 3, 4].map(i => `<path d="M${i * 20 + 9} 22 v52" stroke="#8a5f30" stroke-width="3"/>`).join('') +
  `<path d="M-1 74 h102 v7 h-102 Z" fill="#7a5230"/>` + [18, 80].map(y => `<path d="M-1 ${y} h102" ${o(9)}/><path d="M-1 ${y} h102" stroke="#d0a263" stroke-width="4"/>`).join('');
const raft = [0, 1, 2, 3].map(i => `<rect x="4" y="${6 + i * 22}" width="92" height="22" rx="10" fill="${i % 2 ? '#8a6238' : '#9c7142'}" ${o(4)}/>`).join('') + `<path d="M22 6 v88 M78 6 v88" stroke="#d9c9a0" stroke-width="6"/>`;

const FOOT = { // must match FOOTPRINTS in game/data.gd: cells, in, out, ink inputs, trim colour
  ext: [[[0, 0]], [], [[0, 0]], [], '#8a6a48'],
  void: [[[0, 0]], [], [], [], '#7b3f92'],
  cut: [[[0, 0], [0, 1]], [[0, 0]], [[0, 0], [0, 1]], [], '#d9a62e'],
  rot: [[[0, 0], [1, 0], [1, 1]], [[0, 0]], [[1, 1, 1]], [], '#c07f3f'],
  fuse: [[[0, -1], [0, 0], [0, 1], [1, 0]], [[0, -1], [0, 1]], [[1, 0]], [], '#8a63b8'],
  paint: [[[0, 0], [1, 0], [2, 0], [0, 1]], [[0, 0], [0, 1]], [[2, 0]], [1], '#c94f3d'],
  mix: [[[0, 0], [1, 0], [0, 1], [1, 1]], [[0, 0], [0, 1]], [[1, 0]], [0, 1], '#3f9c97'],
  evo: [[[0, 0], [1, 0], [1, 1], [2, 1]], [[0, 0]], [[2, 1]], [], '#6aa544'],
  stack: [[[0, 0], [1, 0], [2, 0], [0, -1]], [[0, 0], [0, -1]], [[2, 0]], [], '#4a86bd'],
};
const DX = [1, 0, -1, 0], DY = [0, 1, 0, -1];
function floor(id, dir) {
  const [cells, ins, outs, inks, trim] = FOOT[id];
  const at = ([f, r]) => { const q = (dir + 1) % 4; return [f * DX[dir] + r * DX[q], f * DY[dir] + r * DY[q]]; };
  const c = cells.map(at), x0 = Math.min(...c.map(p => p[0])), y0 = Math.min(...c.map(p => p[1]));
  const w = Math.max(...c.map(p => p[0])) - x0 + 1, h = Math.max(...c.map(p => p[1])) - y0 + 1;
  const has = (x, y) => c.some(p => p[0] === x && p[1] === y);
  const area = i => c.map(([x, y]) => {
    const X = (x - x0) * 100, Y = (y - y0) * 100;
    let s = `<rect x="${X + i}" y="${Y + i}" width="${100 - 2 * i}" height="${100 - 2 * i}" rx="${Math.max(2, 14 - i)}"/>`;
    if (has(x + 1, y)) s += `<rect x="${X + 50}" y="${Y + i}" width="100" height="${100 - 2 * i}"/>`;
    if (has(x, y + 1)) s += `<rect x="${X + i}" y="${Y + 50}" width="${100 - 2 * i}" height="100"/>`;
    if (has(x + 1, y) && has(x, y + 1) && has(x + 1, y + 1)) s += `<rect x="${X + 50}" y="${Y + 50}" width="100" height="100"/>`;
    return s;
  }).join('');
  let planks = '';
  for (let y = 0; y < h * 5; y++) planks += `<path d="M0 ${y * 20} h${w * 100}" stroke="#6f4d2b" stroke-width="2.5"/>` + [...Array(w * 2)].map((_, i) => `<path d="M${i * 50 + (y * 37) % 50} ${y * 20} v20" stroke="#6f4d2b" stroke-width="2"/>`).join('');
  const mark = (p, d, inward, col) => {
    const [x, y] = at(p); const cx = (x - x0) * 100 + 50 + DX[d] * 40, cy = (y - y0) * 100 + 50 + DY[d] * 40;
    return `<g transform="translate(${cx} ${cy}) rotate(${(inward ? d + 2 : d) * 90})"><path d="M-9 -15 L11 0 L-9 15 Z" fill="${col}" ${o(5)}/></g>`;
  };
  const back = (dir + 2) % 4;
  const marks = ins.map((p, i) => mark(p, back, true, inks.includes(i) ? '#59d6cb' : '#f6efdc')).join('') + outs.map(p => mark(p, (dir + (p[2] || 0)) % 4, false, '#ffcf3f')).join('');
  const ID = `${id}${dir}`;
  const pit = id === 'ext' ? `<ellipse cx="50" cy="54" rx="33" ry="29" fill="#2a1d12" ${o(4)}/><ellipse cx="50" cy="60" rx="26" ry="20" fill="#4a3520"/>` : '';
  const moss = id === 'void' ? `<ellipse cx="50" cy="60" rx="32" ry="24" fill="#4a2f52" ${o(3)}/>` : '';
  return [w * 100, h * 100, `<clipPath id="k${ID}">${area(13)}</clipPath><g fill="#000" opacity=".3" transform="translate(3 6)">${area(3)}</g><g fill="${INK}">${area(3)}</g><g fill="${trim}">${area(7)}</g><g fill="${INK}">${area(12)}</g>` +
    `<g clip-path="url(#k${ID})"><rect width="${w * 100}" height="${h * 100}" fill="#94693b"/>${planks}<rect width="${w * 100}" height="${h * 100}" fill="${trim}" opacity=".13"/></g>` + pit + moss + marks];
}

// --- Tower, terrain, lands, pictures -----------------------------------------
const plinth = `<rect x="4" y="4" width="292" height="292" rx="26" fill="${INK}"/><rect x="9" y="9" width="282" height="282" rx="22" fill="#6f6a7a"/><rect x="24" y="24" width="252" height="252" rx="14" fill="#8a8496"/>` +
  [0, 1, 2, 3].map(r => [0, 1, 2, 3].map(c => `<rect x="${28 + c * 62}" y="${28 + r * 62}" width="58" height="58" rx="5" fill="${(r * 3 + c) % 3 ? '#968fa3' : '#7f798c'}"/>`).join('')).join('') +
  `<circle cx="150" cy="150" r="112" fill="none" stroke="#c9a2ff" stroke-width="4" opacity=".6"/><circle cx="150" cy="150" r="124" fill="none" stroke="#c9a2ff" stroke-width="2" opacity=".5"/>`;
const bricks = [[96, 180, 24], [180, 200, 26], [100, 232, 26], [186, 252, 20], [92, 270, 22], [178, 152, 20]].map(([x, y, w]) => `<rect x="${x}" y="${y}" width="${w}" height="11" rx="3" fill="#8f879f"/>`).join('');
const win = (x, y) => `<path d="M${x - 9} ${y + 14} v-14 a9 9 0 0 1 18 0 v14 Z" fill="#ffd86a" ${o(4)}/><path d="M${x} ${y - 8} v21" ${o(2)}/>`;
const tower = shadow(150, 312, 104, 26, .4) +
  `<path d="M74 312 Q82 220 84 150 L216 150 Q218 220 226 312 Q150 336 74 312 Z" fill="#a9a1b8" ${o(5)}/><path d="M190 152 L214 152 Q216 220 223 310 Q206 318 186 321 Q194 230 190 152 Z" fill="#7f778f"/>` + bricks +
  `<path d="M126 322 v-34 a24 24 0 0 1 48 0 v34 Q150 326 126 322 Z" fill="#6b4426" ${o(5)}/><path d="M142 270 v53 M158 270 v53" ${o(2)}/><circle cx="166" cy="298" r="3.5" fill="#e3b02c"/>` + win(100, 206) + win(202, 212) +
  `<path d="M112 238 v-44 a38 38 0 0 1 76 0 v44 Z" fill="#2a1a3d" ${o(5)}/><path d="M118 236 v-42 a32 32 0 0 1 64 0 v42 Z" fill="#4a2d6e"/>` +
  `<path d="M58 158 Q88 120 104 84 Q122 44 156 -4 Q176 -14 190 4 Q176 6 176 20 Q184 60 200 92 Q214 126 242 158 Q150 188 58 158 Z" fill="#6b3fa0" ${o(5)}/><path d="M176 26 Q184 62 200 92 Q214 126 238 157 Q218 164 196 168 Q188 90 176 26 Z" fill="#4f2c7c"/><path d="M64 157 Q150 186 236 157 L230 146 Q150 172 72 146 Z" fill="#e3b02c" ${o(3)}/>` +
  [[128, 104, 1], [168, 78, .7], [150, 132, .8], [186, 132, .6]].map(([x, y, s]) => `<path transform="translate(${x} ${y}) scale(${s})" d="M0 -11 l3 8 l8 0 l-6 6 l2 8 l-7 -5 l-7 5 l2 -8 l-6 -6 l8 0 Z" fill="#ffd84a"/>`).join('');
const balcony = `<path d="M100 232 h100 v20 q-50 14 -100 0 Z" fill="#8f879f" ${o(5)}/><path d="M104 236 h92" stroke="#c4bdd2" stroke-width="5"/>` + [116, 138, 160, 182].map(x => `<path d="M${x} 242 v11" stroke="${INK}" stroke-width="4"/>`).join('');

function rnd(seed) { return () => (seed = (seed * 16807) % 2147483647) / 2147483647; }
function rock(x, y, r, col, lit, q) {
  const n = 7, p = [...Array(n)].map((_, i) => { const a = i / n * 6.28 + q() * .5, l = r * (.8 + q() * .3); return [x + Math.cos(a) * l * 1.15, y + Math.sin(a) * l * .85]; });
  return `<path d="M${p.map(k => k.map(v => v.toFixed(1)).join(' ')).join('L')}Z" fill="${col}" ${o(4)}/><path d="M${x - r * .6} ${y - r * .1} L${x - r * .1} ${y - r * .55} L${x + r * .5} ${y - r * .3} L${x} ${y} Z" fill="${lit}"/>`;
}
function boulders(i, col, lit, moss) {
  const q = rnd(99 + i * 77);
  return shadow(70, 108, 46, 14) + [[44, 88, 22], [94, 90, 20], [68, 98, 17], [66, 72, 24]].map(([x, y, r], k) => rock(x + q() * 8 - 4, y + q() * 6 - 3, r, col, lit, q) + (moss && k % 2 ? `<ellipse cx="${x}" cy="${y - r * .55}" rx="${r * .6}" ry="${r * .25}" fill="${moss}"/>` : '')).join('');
}
function oak(i) {
  const q = rnd(5 + i * 31); let s = shadow(70, 122, 40, 11) + `<path d="M58 122 Q64 96 60 76 L82 76 Q78 98 86 122 Q72 128 58 122 Z" fill="#6b4a2c" ${o(4)}/><path d="M66 112 Q69 96 67 84" fill="none" stroke="#4d341e" stroke-width="3"/>`;
  const b = [[44, 66, 26], [98, 66, 25], [70, 50, 32], [56, 34, 22], [86, 34, 22]].map(([x, y, r]) => [x + q() * 6 - 3, y + q() * 6 - 3, r]);
  s += b.map(([x, y, r]) => `<circle cx="${x}" cy="${y}" r="${r + 2}" fill="${INK}"/>`).join('') + b.map(([x, y, r], k) => `<circle cx="${x}" cy="${y}" r="${r - 1.5}" fill="${k < 2 ? '#35602c' : '#417436'}"/>`).join('');
  return s + b.map(([x, y, r]) => `<ellipse cx="${x - r * .25}" cy="${y - r * .35}" rx="${r * .42}" ry="${r * .28}" fill="#69a04a"/>`).join('');
}
const ruin = i => shadow(70, 120, 46, 12) + `<path d="M32 120 L${34 + i * 2} ${40 + i * 9} l12 6 l8 -${16 - i * 5} l14 10 l10 -8 l12 ${20 + i * 6} l12 -4 L108 120 Q70 132 32 120 Z" fill="#8b8297" ${o(4)}/><path d="M86 60 L104 62 L108 120 Q98 124 88 125 Z" fill="#645c70"/><path d="M60 98 v-12 a9 9 0 0 1 18 0 v12 Z" fill="${INK}"/>` +
  [[44, 72], [70, 62], [42, 104], [84, 108]].map(([x, y]) => `<rect x="${x}" y="${y}" width="14" height="7" rx="2" fill="#a79eb5"/>`).join('') + `<path d="M34 118 Q40 96 36 78 M36 100 q10 -4 12 -12" fill="none" stroke="#4c7a3c" stroke-width="5" stroke-linecap="round"/>`;

const land = (sky, body) => `<clipPath id="c"><circle cx="50" cy="50" r="42"/></clipPath><circle cx="50" cy="50" r="46" fill="${INK}"/><g clip-path="url(#c)"><rect width="100" height="100" fill="${sky}"/>${body}</g>`;
const LANDS = [
  land('#8fc4d8', `<path d="M0 66 Q30 40 60 62 T100 54 V100 H0 Z" fill="#5f8a3e" ${o(3)}/><path d="M56 60 v-14" ${o(7)}/><circle cx="56" cy="36" r="15" fill="#417436" ${o(3)}/><path d="M0 84 Q40 70 100 88 V100 H0 Z" fill="#2f6b5c"/>`),
  land('#3a1a16', `<path d="M8 100 L42 28 L58 28 L92 100 Z" fill="#5a4038" ${o(3)}/><path d="M42 28 Q50 36 58 28 L62 60 L54 54 L50 78 L44 52 L38 62 Z" fill="#ff7a1f"/><circle cx="50" cy="16" r="9" fill="#ffb03a" opacity=".6"/>`),
  land('#5f86a8', `<path d="M4 100 L38 22 L60 62 L70 46 L98 100 Z" fill="#a9c4d3" ${o(3)}/><path d="M38 22 L54 52 L44 48 L36 58 L28 46 Z" fill="#fff"/>`),
  land('#5b6b48', `<rect y="60" width="100" height="40" fill="#4a5f2c"/><path d="M40 70 V26 M40 44 L22 30 M40 38 L58 22" ${o(7)}/><ellipse cx="70" cy="74" rx="16" ry="5" fill="#a6c84e"/><circle cx="66" cy="50" r="4" fill="#d9ff8a"/><circle cx="78" cy="40" r="3" fill="#d9ff8a"/>`),
  land('#4a3a63', `<circle cx="70" cy="28" r="10" fill="#f3e9c0"/><path d="M26 100 V38 l8 5 V32 l10 6 l8 -8 l8 10 V100 Z" fill="#857b94" ${o(3)}/><path d="M40 72 v-12 a6 6 0 0 1 12 0 v12 Z" fill="${INK}"/><path d="M0 88 Q50 78 100 90 V100 H0 Z" fill="#2f2839"/>`),
];
const frame = (bg, body) => `<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="0 0 100 100"><rect width="100" height="100" fill="${bg}"/>${body}</svg>`;
const PORTRAITS = [
  frame('#3b2a5c', `<g transform="translate(-22 -12) scale(.72)">${PROPS.wizard}</g>`),
  frame('#2c3b45', `<path d="M8 84 Q26 76 30 62 L54 12 Q70 6 80 20 Q66 22 66 34 L72 62 Q76 76 94 84 Q50 98 8 84 Z" fill="#6b3fa0" ${o()}/><path d="M29 66 Q50 76 73 66 L71 57 Q50 66 33 57 Z" fill="#e3b02c" ${o(2.5)}/><path d="M42 40 q6 -6 11 0 M58 40 q5 -6 10 0" fill="none" ${o(3)}/><circle cx="48" cy="43" r="3" fill="#ffe14a"/><circle cx="63" cy="43" r="3" fill="#ffe14a"/><path d="M34 80 Q52 92 72 79 Q52 84 34 80 Z" fill="${INK}"/>`),
  frame('#4a4636', `<path d="M14 100 Q14 58 40 44 Q46 20 66 24 Q80 28 78 44 Q84 70 74 100 Z" fill="#2a2a38" ${o()}/><path d="M22 96 Q24 70 44 60 Q40 84 46 100" fill="#3d3d52"/><path d="M74 34 L98 44 L74 50 Q68 42 74 34 Z" fill="#d99a2e" ${o()}/><path d="M76 43 L92 44" ${o(2)}/><circle cx="64" cy="37" r="6.5" fill="#ffe14a" ${o(2.5)}/><circle cx="66" cy="37" r="2.8" fill="${INK}"/><path d="M46 28 l-8 -10 M52 24 l-4 -12" ${o(4)}/>`),
  frame('#4b2f2a', `<path d="M36 82 h28 l8 14 h-44 Z" fill="#a8791f" ${o()}/><ellipse cx="50" cy="46" rx="34" ry="42" fill="#e3b02c" ${o()}/><ellipse cx="50" cy="46" rx="26" ry="34" fill="#6fa9b8" ${o(3)}/><path d="M30 40 L50 16 M34 58 L66 20" stroke="#b9e2ea" stroke-width="4" opacity=".7"/><path d="M34 36 l12 4 M66 36 l-12 4" ${o(4)}/><ellipse cx="41" cy="46" rx="4" ry="5" fill="${INK}"/><ellipse cx="59" cy="46" rx="4" ry="5" fill="${INK}"/><path d="M38 64 Q50 58 62 64" fill="none" ${o(3.5)}/>`),
];
const bottle = c => `<path d="M42 16 h16 v16 q20 8 20 30 q0 24 -28 24 q-28 0 -28 -24 q0 -22 20 -30 Z" fill="#e6f1ee" ${o(6)}/><path d="M26.500 58 q12 -7 24 0 t23 0 q0 24 -23.500 24 q-23.500 0 -23.500 -24 Z" fill="${c}"/><path d="M34 50 q2 -8 10 -12" fill="none" stroke="#fff" stroke-width="5" stroke-linecap="round"/><rect x="39" y="8" width="22" height="13" rx="3" fill="#a5743f" ${o(5)}/>`;
const COLORS = { u: '#bdb8aa', r: '#ee3f38', y: '#ffd02e', b: '#2c7cf0', o: '#ff8b1c', p: '#9d4ce0', g: '#36b04c', w: '#ffffff' };

// The carving on each rune, four-fold so that quarters fit together however they are turned.
const turn4 = d => [0, 90, 180, 270].map(a => `<path transform="rotate(${a})" d="${d}"/>`).join('');
const CARVE = {
  C: turn4('M0 -7 V-26 M0 -18 L9 -25'), S: turn4('M0 -6 L15 -21 M6 -21 H21 V-10'), T: turn4('M0 -5 V-24 M-7 -15 L0 -24 L7 -15'),
  F: turn4('M7 -7 L18 -18 M18 -9 V-20 H9'), D: turn4('M0 -8 L10 -17 L0 -26'), X: turn4('M0 0 V-20'), O: turn4('M0 -6 V-25 M0 -15 L-9 -23 M0 -15 L9 -23'), E: turn4('M0 -5 L6 -13 H-6 L0 -22'),
};

async function main() {
  const browser = await chromium.launch();
  const page = await browser.newPage();
  async function save(file, w, h, body, scale = 0.96) {
    const W = Math.round(w * scale), H = Math.round(h * scale);
    await page.setViewportSize({ width: Math.max(W, 1), height: Math.max(H, 1) });
    await page.setContent(`<style>*{margin:0}body{background:transparent}svg{display:block}</style><svg width="${W}" height="${H}" viewBox="0 0 ${w} ${h}">${body}</svg>`);
    const to = path.join(ART, file);
    fs.mkdirSync(path.dirname(to), { recursive: true });
    await page.screenshot({ path: to, omitBackground: true, clip: { x: 0, y: 0, width: W, height: H } });
  }
  const cell = (x, y, s, size = 100) => `<svg x="${x}" y="${y}" width="${size}" height="${size}" viewBox="0 0 ${size} ${size}">${s}</svg>`;

  let s = '';
  for (let v = 0; v < 4; v++) for (let view = 0; view < 3; view++) for (let c = 0; c < 2; c++) for (let f = 0; f < 4; f++) s += cell((c * 4 + f) * 100, (v * 3 + view) * 100, walker(v, view, f, c));
  await save('goblins/walkers.png', 800, 1200, s);
  await save('goblins/workers.png', 800, 100, WORKERS.map((_, i) => cell(i * 100, 0, worker(i))).join(''));
  await save('goblins/arms.png', 800, 120, TOOLS.map((t, i) => `<svg x="${i * 100}" y="0" width="100" height="120" viewBox="0 -20 100 120">${t}</svg>`).join(''));
  await save('benches/props.png', PROP_NAMES.length * 200, 200, PROP_NAMES.map((n, i) => cell(i * 200, 0, PROPS[n], 200)).join(''));
  for (const id in FOOT) for (let d = 0; d < 4; d++) { const [w, h, b] = floor(id, d); await save(`benches/${id}_${d}.png`, w, h, b); }
  await save('paths/tiles.png', 1600, 100, [...Array(16)].map((_, m) => cell(m * 100, 0, pathTile(m))).join(''));
  await save('paths/feet.png', 100, 100, feet);
  await save('paths/arrow.png', 100, 100, arrow);
  await save('paths/bridge.png', 100, 100, bridge);
  await save('terrain/pontoon.png', 100, 100, raft);
  await save('tower/plinth.png', 300, 300, plinth, 1.28);
  await save('tower/tower.png', 300, 360, g(0, 22, tower), 1.28);
  await save('tower/balcony.png', 300, 360, g(0, 22, balcony), 1.28);
  for (let i = 0; i < 3; i++) {
    await save(`terrain/loose_0_${i}.png`, 140, 140, boulders(i, '#80867a', '#a5ab9b', '#6d9a48'));
    await save(`terrain/loose_4_${i}.png`, 140, 140, boulders(i + 5, '#7a7288', '#a097ae', ''));
    await save(`terrain/tall_0_${i}.png`, 140, 140, oak(i));
    await save(`terrain/tall_4_${i}.png`, 140, 140, ruin(i));
  }
  for (let i = 0; i < 5; i++) await save(`planets/${i}.png`, 100, 100, LANDS[i]);
  PORTRAITS.forEach((p, i) => fs.writeFileSync(path.join(ART, `portraits/${i}.svg`), p));
  await save('shapes/dyes.png', 800, 100, Object.values(COLORS).map((c, i) => cell(i * 100, 0, bottle(c))).join(''));
  await save('icon.png', 100, 100, `<rect x="2" y="2" width="96" height="96" rx="20" fill="#3b2a5c" ${o(4)}/><rect x="7" y="7" width="86" height="86" rx="15" fill="none" stroke="#e3b02c" stroke-width="3"/>` + g(-2, -1, headFront('hood'), 'scale(1.04 1.04)') + `<path d="M50 62 L72 78 L50 94 L28 78 Z" fill="#2c7cf0" ${o(4)}/><path d="M50 69 v18 M50 76 l7 -5 M50 80 l-7 -5" fill="none" stroke="#dff0ff" stroke-width="3.5" stroke-linecap="round"/>`, 2.56);
  await save('ui/hazard.png', 32, 6, `<rect width="32" height="6" fill="#2a1d12"/><path d="M0 5.500 H32 M0 .5 H32" stroke="#8a6a24"/><path d="M4 1.500 v3 M8 1.500 l3 3 M16 3 l3 -1.500 l0 3 M24 1.500 v3 l3 -3" stroke="#e3b02c" fill="none"/>`, 1);

  // Carve the plain pieces, which Tribute Factory drew. Runs only on uncarved ones, kept in tools/.
  const plain = 'data:image/png;base64,' + fs.readFileSync(path.join(__dirname, 'plain_pieces.png')).toString('base64');
  let cut = '';
  'CSTFDXOE'.split('').forEach((k, row) => [1, .56, .34, .18].forEach((size, depth) => Object.keys(COLORS).forEach((c, col) => {
    if (depth < 3) {
      const at = `translate(${col * 96 + 48} ${(row * 4 + depth) * 96 + 48}) scale(${size})`;
      const lines = (col_, w, dy) => `<g transform="${at} translate(0 ${dy})" fill="none" stroke="${col_}" stroke-width="${w}" stroke-linecap="round" stroke-linejoin="round">${CARVE[k]}</g>`;
      cut += lines('#ffffff', 5, 1.6).replace('<g ', `<g opacity="${c === 'w' ? 0 : .55}" `) + lines(c === 'u' ? '#4d4940' : c === 'w' ? '#8d86a8' : '#1b1511', 5, 0).replace('<g ', `<g opacity="${c === 'u' || c === 'w' ? 1 : .62}" `);
    }
  })));
  await save('shapes/pieces.png', 768, 3072, `<image href="${plain}" width="768" height="3072"/>${cut}`, 1);
  await browser.close();
}
main();
