// Writes the 10 icon candidates to game/tools/icons/icon_NN.svg and a gallery page
// game/tools/icons/gallery.html (each design at 256, 64 and 32 px).
// Run: node engine/icons.mjs
// The chosen design is rasterised by game/tools/make_icon.gd (Godot loads SVG).
import { writeFileSync, mkdirSync } from "node:fs";
import { join, dirname } from "node:path";
import { fileURLToPath } from "node:url";

const root = join(dirname(fileURLToPath(import.meta.url)), "..");
const out = join(root, "game", "tools", "icons");
mkdirSync(out, { recursive: true });

const MOSS = "#1f3427";
const CREAM = "#f4ecd6";
const LEAF = "#4f9f5c";
const LEAF_HI = "#7cc46a";
const SUN = "#f2b33d";
const TEAL = "#5fd3e6";
const RUST = "#c9673a";

// --- pieces ------------------------------------------------------------------

// Square robot head centred on (cx, cy), w x h, with a leaf antenna.
function head({ cx = 128, cy = 136, w = 120, h = 92, body = "#e8d9ae", eye = TEAL, ink = MOSS, leaf = LEAF, ears = SUN } = {}) {
  const x = cx - w / 2, y = cy - h / 2;
  const ex = w * 0.23, ey = cy - h * 0.1, er = h * 0.16;
  return `
  <rect x="${x - 12}" y="${cy - 14}" width="16" height="30" rx="5" fill="${ears}" stroke="${ink}" stroke-width="5"/>
  <rect x="${x + w - 4}" y="${cy - 14}" width="16" height="30" rx="5" fill="${ears}" stroke="${ink}" stroke-width="5"/>
  <line x1="${cx}" y1="${y}" x2="${cx}" y2="${y - 22}" stroke="${ink}" stroke-width="6" stroke-linecap="round"/>
  <path d="M${cx} ${y - 20} C ${cx + 4} ${y - 44}, ${cx + 26} ${y - 46}, ${cx + 30} ${y - 40} C ${cx + 26} ${y - 22}, ${cx + 8} ${y - 18}, ${cx} ${y - 20} Z" fill="${leaf}" stroke="${ink}" stroke-width="4"/>
  <rect x="${x}" y="${y}" width="${w}" height="${h}" rx="18" fill="${body}" stroke="${ink}" stroke-width="6"/>
  <circle cx="${cx - ex}" cy="${ey}" r="${er}" fill="${eye}" stroke="${ink}" stroke-width="5"/>
  <circle cx="${cx + ex}" cy="${ey}" r="${er}" fill="${eye}" stroke="${ink}" stroke-width="5"/>
  <circle cx="${cx - ex - er * 0.3}" cy="${ey - er * 0.35}" r="${er * 0.3}" fill="#ffffff"/>
  <circle cx="${cx + ex - er * 0.3}" cy="${ey - er * 0.35}" r="${er * 0.3}" fill="#ffffff"/>
  <rect x="${cx - w * 0.22}" y="${cy + h * 0.18}" width="${w * 0.44}" height="${h * 0.16}" rx="4" fill="${ink}"/>
  ${[0, 1, 2, 3].map(i => `<rect x="${cx - w * 0.18 + i * w * 0.1}" y="${cy + h * 0.2}" width="${w * 0.05}" height="${h * 0.12}" fill="${body}"/>`).join("")}`;
}

// Round robot head (dome), for variety.
function domeHead({ cx = 128, cy = 136, r = 62, body = "#e8d9ae", eye = TEAL, ink = MOSS, leaf = LEAF } = {}) {
  return `
  <line x1="${cx}" y1="${cy - r}" x2="${cx}" y2="${cy - r - 20}" stroke="${ink}" stroke-width="6" stroke-linecap="round"/>
  <path d="M${cx} ${cy - r - 18} C ${cx - 4} ${cy - r - 42}, ${cx - 26} ${cy - r - 44}, ${cx - 30} ${cy - r - 38} C ${cx - 26} ${cy - r - 20}, ${cx - 8} ${cy - r - 16}, ${cx} ${cy - r - 18} Z" fill="${leaf}" stroke="${ink}" stroke-width="4"/>
  <circle cx="${cx}" cy="${cy}" r="${r}" fill="${body}" stroke="${ink}" stroke-width="6"/>
  <rect x="${cx - r * 0.7}" y="${cy - r * 0.32}" width="${r * 1.4}" height="${r * 0.5}" rx="${r * 0.25}" fill="${ink}"/>
  <circle cx="${cx - r * 0.32}" cy="${cy - r * 0.07}" r="${r * 0.15}" fill="${eye}"/>
  <circle cx="${cx + r * 0.32}" cy="${cy - r * 0.07}" r="${r * 0.15}" fill="${eye}"/>
  <path d="M${cx - r * 0.35} ${cy + r * 0.45} Q ${cx} ${cy + r * 0.62} ${cx + r * 0.35} ${cy + r * 0.45}" fill="none" stroke="${ink}" stroke-width="5" stroke-linecap="round"/>`;
}

// Cuts `inner` in two along a line through (cx, cy) at `deg` (0 = horizontal, + = rising to the right)
// and pushes the halves `gap` px apart. Adds the glowing slash on top.
let clipN = 0;
function cut(inner, { cx = 128, cy = 136, deg = 37, gap = 10, slash = "#eaffc8", glow = LEAF_HI, len = 230, width = 7 } = {}) {
  const a = (-deg * Math.PI) / 180;              // svg y points down
  const dx = Math.cos(a), dy = Math.sin(a);
  const nx = -dy, ny = dx;                         // normal (lower side for deg > 0 is +n)
  const F = 400;
  const p1 = [cx - dx * F, cy - dy * F], p2 = [cx + dx * F, cy + dy * F];
  const side = s => [p1, p2, [p2[0] + nx * F * s, p2[1] + ny * F * s], [p1[0] + nx * F * s, p1[1] + ny * F * s]]
    .map(p => p.map(v => v.toFixed(1)).join(",")).join(" ");
  const id = `c${clipN++}`;
  const L = len / 2;
  const s1 = [cx - dx * L, cy - dy * L], s2 = [cx + dx * L, cy + dy * L];
  return `
  <clipPath id="${id}a"><polygon points="${side(-1)}"/></clipPath>
  <clipPath id="${id}b"><polygon points="${side(1)}"/></clipPath>
  <g clip-path="url(#${id}a)" transform="translate(${(-nx * gap).toFixed(1)} ${(-ny * gap).toFixed(1)})">${inner}</g>
  <g clip-path="url(#${id}b)" transform="translate(${(nx * gap).toFixed(1)} ${(ny * gap).toFixed(1)})">${inner}</g>
  <line x1="${s1[0].toFixed(1)}" y1="${s1[1].toFixed(1)}" x2="${s2[0].toFixed(1)}" y2="${s2[1].toFixed(1)}" stroke="${glow}" stroke-width="${width + 8}" stroke-linecap="round" opacity="0.45"/>
  <line x1="${s1[0].toFixed(1)}" y1="${s1[1].toFixed(1)}" x2="${s2[0].toFixed(1)}" y2="${s2[1].toFixed(1)}" stroke="${slash}" stroke-width="${width}" stroke-linecap="round"/>`;
}

function rays(cx, cy, n, color, r = 190, opacity = 0.18) {
  let s = "";
  for (let i = 0; i < n; i++) {
    const a0 = (i / n) * Math.PI * 2, a1 = a0 + Math.PI / n;
    s += `<path d="M${cx} ${cy} L${(cx + Math.cos(a0) * r).toFixed(1)} ${(cy + Math.sin(a0) * r).toFixed(1)} L${(cx + Math.cos(a1) * r).toFixed(1)} ${(cy + Math.sin(a1) * r).toFixed(1)} Z" fill="${color}" opacity="${opacity}"/>`;
  }
  return s;
}

function sparks(list, color = SUN) {
  return list.map(([x, y, r]) => `<path d="M${x} ${y - r} L${x + r * 0.3} ${y - r * 0.3} L${x + r} ${y} L${x + r * 0.3} ${y + r * 0.3} L${x} ${y + r} L${x - r * 0.3} ${y + r * 0.3} L${x - r} ${y} L${x - r * 0.3} ${y - r * 0.3} Z" fill="${color}"/>`).join("");
}

const svg = (body, title) => `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 256 256" width="256" height="256"><title>${title}</title>${body}</svg>\n`;
const badge = (fill, stroke = MOSS, rx = 46) => `<rect x="10" y="10" width="236" height="236" rx="${rx}" fill="${fill}" stroke="${stroke}" stroke-width="8"/>`;

// --- the 10 designs ------------------------------------------------------------
const designs = [
  ["Sunray badge", "Today's icon, cleaned up: green badge, sun rays, square robot cut on a diagonal.",
    () => badge("#3d7a4a") + `<clipPath id="bg1"><rect x="14" y="14" width="228" height="228" rx="42"/></clipPath><g clip-path="url(#bg1)">${rays(128, 136, 16, "#ffffff", 220, 0.08)}</g>` + cut(head())],

  ["Sun disc", "A big sun behind the robot; the halves slide apart along the cut.",
    () => badge("#2b4f39") + `<circle cx="128" cy="128" r="96" fill="${SUN}"/><circle cx="128" cy="128" r="96" fill="none" stroke="#ffd77a" stroke-width="6" stroke-dasharray="10 14"/>` + cut(head({ body: CREAM }), { gap: 9 })],

  ["Leaf frame", "The robot sits inside a large leaf; the cut runs along the leaf's middle vein.",
    () => badge(CREAM, MOSS) + `<path d="M40 216 C 30 120, 90 40, 216 40 C 226 136, 166 216, 40 216 Z" fill="${LEAF}" stroke="${MOSS}" stroke-width="7"/>` + cut(head({ cy: 132, w: 104, h: 80, body: "#f2e6c0" }), { deg: 45, cx: 128, cy: 128, len: 250, slash: "#fffbe8" })],

  ["Night slash", "Dark moss background, bright neon cut, sparks flying off the robot.",
    () => badge("#13221a", "#0b140f") + cut(head({ body: "#d9d2bd", eye: "#8af7ff" }), { slash: "#ffffff", glow: "#8af7ff", width: 8 }) + sparks([[200, 70, 12], [218, 104, 7], [52, 196, 9]], "#8af7ff")],

  ["Round bot", "A round dome robot with a visor, cut almost flat; softer and friendlier.",
    () => badge("#6fb36a") + `<circle cx="128" cy="128" r="104" fill="#ffffff" opacity="0.15"/>` + cut(domeHead({ cy: 140 }), { deg: 20, cy: 140, len: 236 })],

  ["Solar hex", "Hexagon of solar-panel cells behind the robot, gold slash.",
    () => {
      const hex = (cx, cy, r) => Array.from({ length: 6 }, (_, i) => { const a = Math.PI / 6 + i * Math.PI / 3; return `${(cx + Math.cos(a) * r).toFixed(1)},${(cy + Math.sin(a) * r).toFixed(1)}`; }).join(" ");
      let cells = "";
      for (const [x, y] of [[128, 128], [128, 60], [128, 196], [69, 94], [187, 94], [69, 162], [187, 162]]) cells += `<polygon points="${hex(x, y, 36)}" fill="#245a7a" stroke="#9fd8ef" stroke-width="3"/>`;
      return `<polygon points="${hex(128, 128, 120)}" fill="${MOSS}"/>` + cells + cut(head(), { slash: "#fff3c4", glow: SUN });
    }],

  ["Big eye", "Close-up of a single robot eye, split clean in two. Reads well at 16 px.",
    () => badge("#2f6b45") + cut(`<circle cx="128" cy="128" r="84" fill="#d9cfb2" stroke="${MOSS}" stroke-width="8"/><circle cx="128" cy="128" r="56" fill="${MOSS}"/><circle cx="128" cy="128" r="38" fill="${TEAL}"/><circle cx="114" cy="114" r="12" fill="#ffffff"/>${[0, 1, 2, 3, 4, 5, 6, 7].map(i => { const a = i * Math.PI / 4; return `<circle cx="${(128 + Math.cos(a) * 70).toFixed(1)}" cy="${(128 + Math.sin(a) * 70).toFixed(1)}" r="5" fill="${SUN}"/>`; }).join("")}`, { cy: 128, deg: 35, gap: 8, len: 240 })],

  ["Crest", "A shield crest with a kunai crossing the robot: the cut is a real blade.",
    () => `<path d="M128 14 L226 46 L226 120 C 226 180, 184 222, 128 244 C 72 222, 30 180, 30 120 L30 46 Z" fill="${LEAF}" stroke="${MOSS}" stroke-width="8"/>` + cut(head({ cy: 140, w: 108, h: 84 }), { deg: 40, cy: 140, slash: "#ffffff", width: 5, len: 160 }) +
      `<g transform="rotate(-40 128 140)"><path d="M214 140 L190 130 L190 150 Z" fill="#d8e3e8" stroke="${MOSS}" stroke-width="4"/><rect x="36" y="134" width="26" height="12" rx="3" fill="${RUST}" stroke="${MOSS}" stroke-width="4"/><circle cx="30" cy="140" r="7" fill="none" stroke="${MOSS}" stroke-width="4"/></g>`],

  ["Sticker", "Flat sticker style: thick white outline, no frame, robot halves tilted apart.",
    () => {
      const h = head({ body: "#f6e7b8", ears: RUST });
      return `<circle cx="128" cy="128" r="116" fill="#ffffff"/><circle cx="128" cy="128" r="106" fill="${LEAF_HI}"/>` + cut(h, { deg: 30, gap: 11, slash: "#ffffff", glow: "#ffffff", width: 6 });
    }],

  ["Moon and sun", "Half day, half night: the cut also splits the sky behind the robot.",
    () => {
      return `<clipPath id="bgm"><rect x="10" y="10" width="236" height="236" rx="46"/></clipPath><g clip-path="url(#bgm)"><rect x="0" y="0" width="256" height="256" fill="#1d3a52"/><polygon points="0,256 0,40 256,232 256,256" fill="#e6b54a" transform="rotate(0)"/><polygon points="-40,330 330,52 330,330" fill="#e6b54a"/></g><rect x="10" y="10" width="236" height="236" rx="46" fill="none" stroke="${MOSS}" stroke-width="8"/><circle cx="62" cy="62" r="18" fill="#f4ecd6"/><circle cx="70" cy="56" r="16" fill="#1d3a52"/><circle cx="204" cy="206" r="20" fill="#fff1b8"/>` + cut(head(), { deg: 37 });
    }],
];

let gallery = `<!doctype html><html><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Icon candidates</title>
<style>body{font-family:system-ui,sans-serif;background:#eef0ea;color:#1f3427;margin:24px}h1{font-size:20px}
.g{display:grid;grid-template-columns:repeat(auto-fill,minmax(300px,1fr));gap:16px}.c{background:#fff;border-radius:12px;padding:14px}
.c h2{font-size:16px;margin:0 0 4px}.c p{font-size:13px;margin:0 0 10px;color:#4a5a50}.row{display:flex;align-items:flex-end;gap:14px}
.dark{background:#202020;padding:6px;border-radius:6px;display:flex;gap:8px;align-items:center}</style></head><body>
<h1>Uncertainty Cut: icon candidates (pick a number)</h1><div class="g">`;
designs.forEach(([name, note, draw], i) => {
  clipN = 0;
  const n = String(i + 1).padStart(2, "0");
  const file = `icon_${n}.svg`;
  writeFileSync(join(out, file), svg(draw(), name));
  gallery += `<div class="c"><h2>${i + 1}. ${name}</h2><p>${note}</p><div class="row"><img src="${file}" width="160" height="160"><img src="${file}" width="64" height="64"><img src="${file}" width="32" height="32"><span class="dark"><img src="${file}" width="32" height="32"><img src="${file}" width="16" height="16"></span></div></div>`;
});
gallery += `</div></body></html>\n`;
writeFileSync(join(out, "gallery.html"), gallery);
console.log(`wrote ${designs.length} icons + gallery.html to ${out}`);

// --- round 2: 10 variants of the user's pick (#6 Solar hex) -> hex_NN.svg --------------
const hexPts = (cx, cy, r, rot = Math.PI / 6) => Array.from({ length: 6 }, (_, i) => {
  const a = rot + i * Math.PI / 3;
  return `${(cx + Math.cos(a) * r).toFixed(1)},${(cy + Math.sin(a) * r).toFixed(1)}`;
}).join(" ");
// Centres of a hex grid (pointy-top cells of radius r) inside radius R of (cx, cy).
function hexGrid(cx, cy, r, R) {
  const out = [], w = Math.sqrt(3) * r, h = 1.5 * r;
  for (let row = -8; row <= 8; row++) for (let col = -8; col <= 8; col++) {
    const x = cx + col * w + (row % 2 ? w / 2 : 0), y = cy + row * h;
    if (Math.hypot(x - cx, y - cy) <= R) out.push([x, y]);
  }
  return out;
}
const SEVEN = [[128, 128], [128, 60], [128, 196], [69, 94], [187, 94], [69, 162], [187, 162]];
const cells = (list, r, fill, stroke, sw = 3) => list.map(([x, y], i) =>
  `<polygon points="${hexPts(x, y, r)}" fill="${typeof fill === "function" ? fill(i, x, y) : fill}" stroke="${stroke}" stroke-width="${sw}"/>`).join("");
const panelLines = (list, r, color) => list.map(([x, y]) =>
  `<line x1="${x - r * 0.55}" y1="${y}" x2="${x + r * 0.55}" y2="${y}" stroke="${color}" stroke-width="2" opacity="0.6"/><line x1="${x}" y1="${y - r * 0.6}" x2="${x}" y2="${y + r * 0.6}" stroke="${color}" stroke-width="2" opacity="0.6"/>`).join("");

const hexDesigns = [
  ["Original, polished", "Your pick with a gold rim, panel lines in each cell and a wider cut.",
    () => `<polygon points="${hexPts(128, 128, 122)}" fill="${SUN}"/><polygon points="${hexPts(128, 128, 112)}" fill="${MOSS}"/>` + cells(SEVEN, 34, "#245a7a", "#9fd8ef") + panelLines(SEVEN, 34, "#9fd8ef") + cut(head(), { slash: "#fff3c4", glow: SUN, gap: 11 })],

  ["Leaf cells", "The cells are green leaf-glass instead of blue: more solarpunk, less tech.",
    () => `<polygon points="${hexPts(128, 128, 120)}" fill="${MOSS}"/>` + cells(SEVEN, 36, (i) => i % 2 ? "#3f8f4e" : "#4fa35c", "#bfeaa0") + panelLines(SEVEN, 36, "#d8f5c0") + cut(head({ body: CREAM }), { slash: "#fffbe0", glow: LEAF_HI, gap: 11 })],

  ["Honey sun", "Warm amber honeycomb cells, like a sun hive; teal eyes pop against it.",
    () => `<polygon points="${hexPts(128, 128, 120)}" fill="#5a3410"/>` + cells(SEVEN, 36, (i) => i === 0 ? "#ffd36b" : "#f2a93b", "#fff0b8") + cut(head({ body: "#fff4d6", ears: RUST }), { slash: "#ffffff", glow: "#fff0b8", gap: 11 })],

  ["Night panel", "Dark cells with glowing teal edges and a neon cut, for dark taskbars.",
    () => `<polygon points="${hexPts(128, 128, 120)}" fill="#0b1712"/>` + cells(SEVEN, 35, "#11283a", "#5fe8ff", 3.5) + cut(head({ body: "#d9d2bd", eye: "#8af7ff" }), { slash: "#ffffff", glow: "#8af7ff", gap: 11 }) + sparks([[208, 58, 10], [40, 200, 8]], "#8af7ff")],

  ["Rounded badge", "The hex cells fill a rounded square, so it lines up with other app icons.",
    () => {
      const g = hexGrid(128, 128, 26, 175);
      return `<clipPath id="hb5"><rect x="10" y="10" width="236" height="236" rx="46"/></clipPath><rect x="10" y="10" width="236" height="236" rx="46" fill="${MOSS}"/><g clip-path="url(#hb5)">${cells(g, 25, (i, x, y) => Math.hypot(x - 128, y - 128) < 70 ? "#2d6d93" : "#245a7a", "#9fd8ef", 2.5)}</g><rect x="10" y="10" width="236" height="236" rx="46" fill="none" stroke="${MOSS}" stroke-width="8"/>` + cut(head(), { slash: "#fff3c4", glow: SUN, gap: 11 });
    }],

  ["Fine grid", "One big hexagon made of 19 small cells: reads as a real solar panel.",
    () => {
      const g = hexGrid(128, 128, 22, 92);
      return `<polygon points="${hexPts(128, 128, 122)}" fill="${MOSS}"/>` + cells(g, 21, "#245a7a", "#9fd8ef", 2.5) + cut(head(), { slash: "#fff3c4", glow: SUN, gap: 11 });
    }],

  ["Sun rays", "Gold sun rays burst out from behind the hexagon.",
    () => `<g>${rays(128, 128, 12, SUN, 128, 0.9)}</g><polygon points="${hexPts(128, 128, 104)}" fill="${MOSS}"/>` + cells(SEVEN.map(([x, y]) => [128 + (x - 128) * 0.86, 128 + (y - 128) * 0.86]), 30, "#245a7a", "#9fd8ef") + cut(head({ w: 108, h: 84 }), { slash: "#fff3c4", glow: SUN, gap: 11, len: 210 })],

  ["Flat bold", "Flat two-tone, no outlines on the cells, a thick cut with the halves far apart.",
    () => `<polygon points="${hexPts(128, 128, 120)}" fill="#1e4d6b"/>` + cells(SEVEN, 33, "#2f7aa6", "none", 0) + cut(head({ eye: "#ffffff", ears: SUN }), { slash: SUN, glow: SUN, gap: 16, width: 10 })],

  ["Sticker", "Sticker style: thick cream outline around the hexagon, sparks off the cut.",
    () => `<polygon points="${hexPts(128, 128, 124)}" fill="#ffffff" stroke="${MOSS}" stroke-width="5"/><polygon points="${hexPts(128, 128, 108)}" fill="${MOSS}"/>` + cells(SEVEN.map(([x, y]) => [128 + (x - 128) * 0.92, 128 + (y - 128) * 0.92]), 32, "#245a7a", "#9fd8ef") + cut(head(), { slash: "#ffffff", glow: SUN, gap: 12 }) + sparks([[214, 66, 11], [196, 40, 6], [44, 198, 8]], SUN)],

  ["Charging", "Some cells lit gold as if charging in the sun, with a vine growing round the frame.",
    () => {
      const lit = new Set([1, 4, 0]);
      const vine = `<path d="M40 190 C 20 140, 30 80, 70 40" fill="none" stroke="${LEAF}" stroke-width="7" stroke-linecap="round"/>` +
        [[30, 150], [34, 110], [50, 72]].map(([x, y], i) => `<path d="M${x} ${y} c ${i % 2 ? 16 : -16} -6, ${i % 2 ? 22 : -22} -18, ${i % 2 ? 18 : -18} -24 c ${i % 2 ? -12 : 12} 2, ${i % 2 ? -18 : 18} 12, ${i % 2 ? -18 : 18} 24 Z" fill="${LEAF_HI}" stroke="${MOSS}" stroke-width="3"/>`).join("");
      return `<polygon points="${hexPts(128, 128, 120)}" fill="${MOSS}"/>` + cells(SEVEN, 34, (i) => lit.has(i) ? "#f2b33d" : "#245a7a", "#9fd8ef") + vine + cut(head(), { slash: "#fff3c4", glow: SUN, gap: 11 });
    }],
];

let hexGallery = gallery.split('<div class="g">')[0].replace("icon candidates (pick a number)", "Solar hex variants (pick a number)") + '<div class="g">';
hexDesigns.forEach(([name, note, draw], i) => {
  clipN = 0;
  const file = `hex_${String(i + 1).padStart(2, "0")}.svg`;
  writeFileSync(join(out, file), svg(draw(), name));
  hexGallery += `<div class="c"><h2>${i + 1}. ${name}</h2><p>${note}</p><div class="row"><img src="${file}" width="160" height="160"><img src="${file}" width="64" height="64"><img src="${file}" width="32" height="32"><span class="dark"><img src="${file}" width="32" height="32"><img src="${file}" width="16" height="16"></span></div></div>`;
});
writeFileSync(join(out, "hex_gallery.html"), hexGallery + `</div></body></html>\n`);
console.log(`wrote ${hexDesigns.length} hex variants + hex_gallery.html`);
