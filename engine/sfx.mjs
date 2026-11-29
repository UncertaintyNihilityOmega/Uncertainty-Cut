// Generates every sound effect and music loop as 16-bit mono WAV into game/sfx/.
// Usage: node engine/sfx.mjs [name ...]   (no names = all). Deterministic (seeded).
// Add a sound: add an entry to SOUNDS (name -> function returning Float32Array).
import { writeFileSync, mkdirSync, existsSync, unlinkSync } from "node:fs";
import { spawnSync } from "node:child_process";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const OUT = join(dirname(fileURLToPath(import.meta.url)), "..", "game", "sfx");
const SR = 44100;
const TAU = Math.PI * 2;

// ---------- tiny DSP kit ----------
let seed = 1;
const rnd = () => ((seed = (seed * 1664525 + 1013904223) >>> 0) / 4294967296);
const buf = (sec, sr = SR) => new Float32Array(Math.ceil(sec * sr));
const clamp = (x, a, b) => Math.max(a, Math.min(b, x));
const lerp = (a, b, t) => a + (b - a) * t;
const midi = (m) => 440 * Math.pow(2, (m - 69) / 12);

function osc(type, phase) {
  const p = phase - Math.floor(phase);
  switch (type) {
    case "sine": return Math.sin(TAU * p);
    case "tri": return 1 - 4 * Math.abs(p - 0.5);
    case "saw": return 2 * p - 1;
    case "square": return p < 0.5 ? 1 : -1;
    default: return rnd() * 2 - 1;
  }
}

// tone with pitch sweep f0->f1 (exp), attack/decay envelope
function tone(sec, { type = "sine", f0 = 440, f1 = f0, a = 0.005, d = sec, curve = 3, vol = 0.6, sr = SR } = {}) {
  const b = buf(sec, sr);
  let ph = 0;
  for (let i = 0; i < b.length; i++) {
    const t = i / sr;
    const k = t / sec;
    const f = f0 * Math.pow(f1 / f0, k);
    ph += f / sr;
    const env = t < a ? t / a : Math.pow(Math.max(0, 1 - (t - a) / Math.max(d - a, 1e-4)), curve);
    b[i] = osc(type, ph) * env * vol;
  }
  return b;
}

function noise(sec, { a = 0.002, d = sec, curve = 2, vol = 0.5, sr = SR } = {}) {
  const b = buf(sec, sr);
  for (let i = 0; i < b.length; i++) {
    const t = i / sr;
    const env = t < a ? t / a : Math.pow(Math.max(0, 1 - (t - a) / Math.max(d - a, 1e-4)), curve);
    b[i] = (rnd() * 2 - 1) * env * vol;
  }
  return b;
}

// one-pole low-pass; cutoff may be a function of k (0..1)
function lp(b, cut, sr = SR) {
  let y = 0;
  for (let i = 0; i < b.length; i++) {
    const c = typeof cut === "function" ? cut(i / b.length) : cut;
    const a = 1 - Math.exp(-TAU * c / sr);
    y += a * (b[i] - y);
    b[i] = y;
  }
  return b;
}
function hp(b, cut, sr = SR) {
  let y = 0, x0 = 0;
  const a = 1 / (1 + TAU * cut / sr);
  for (let i = 0; i < b.length; i++) {
    y = a * (y + b[i] - x0);
    x0 = b[i];
    b[i] = y;
  }
  return b;
}
// resonant band-pass (biquad), centre may sweep
function bp(b, f, q = 4, sr = SR) {
  let x1 = 0, x2 = 0, y1 = 0, y2 = 0;
  for (let i = 0; i < b.length; i++) {
    const fc = typeof f === "function" ? f(i / b.length) : f;
    const w = TAU * fc / sr, al = Math.sin(w) / (2 * q), cw = Math.cos(w);
    const b0 = al, b2 = -al, a0 = 1 + al, a1 = -2 * cw, a2 = 1 - al;
    const x = b[i];
    const y = (b0 * x + b2 * x2 - a1 * y1 - a2 * y2) / a0;
    x2 = x1; x1 = x; y2 = y1; y1 = y;
    b[i] = y;
  }
  return b;
}
function mix(len, ...parts) {
  const out = new Float32Array(len);
  for (const [b, at = 0, g = 1] of parts) {
    const off = Math.floor(at * SR);
    for (let i = 0; i < b.length && i + off < len; i++) out[i + off] += b[i] * g;
  }
  return out;
}
const sec = (b) => b.length / SR;
function cat(...parts) {
  const len = Math.max(...parts.map(([b, at = 0]) => Math.floor(at * SR) + b.length));
  return mix(len, ...parts);
}
function dist(b, drive = 2) { for (let i = 0; i < b.length; i++) b[i] = Math.tanh(b[i] * drive) / Math.tanh(drive); return b; }
function gain(b, g) { for (let i = 0; i < b.length; i++) b[i] *= g; return b; }
function fadeEnds(b, ms = 3) { const n = Math.floor(ms * SR / 1000); for (let i = 0; i < n && i < b.length; i++) { b[i] *= i / n; b[b.length - 1 - i] *= i / n; } return b; }
// metallic clank: inharmonic partials
function clank(sec, f, vol = 0.5) {
  const ratios = [1, 2.76, 5.4, 8.93, 13.3];
  return mix(buf(sec).length, ...ratios.map((r, i) => [tone(sec, { f0: f * r, d: sec / (1 + i * 0.7), curve: 4, vol: vol / (1 + i) })]));
}

// ---------- the sounds ----------
const SOUNDS = {
  throw_light: () => gain(bp(noise(0.22, { a: 0.05, d: 0.22, curve: 1.5, vol: 0.9 }), (k) => lerp(900, 3200, k), 1.5), 0.9),
  throw_heavy: () => cat([gain(bp(noise(0.35, { a: 0.08, d: 0.35, vol: 1 }), (k) => lerp(400, 1400, k), 1.2), 1.1)], [tone(0.25, { f0: 140, f1: 90, vol: 0.25 })]),
  whirr: () => { const b = noise(0.5, { a: 0.05, d: 0.5, curve: 1, vol: 0.8 }); bp(b, (k) => 1200 + 500 * Math.sin(k * 40), 3); return b; },
  hit_metal: () => cat([clank(0.35, 520 + rnd() * 80, 0.45)], [hp(noise(0.05, { vol: 0.6 }), 2000)]),
  stick: () => cat([lp(noise(0.12, { d: 0.12, curve: 3, vol: 0.9 }), 900)], [tone(0.12, { f0: 180, f1: 90, vol: 0.5 })], [clank(0.15, 900, 0.12)]),
  bounce: () => cat([tone(0.2, { type: "tri", f0: 1200, f1: 900, vol: 0.35, curve: 4 })], [clank(0.2, 1500, 0.15)]),
  robot_break: () => cat(
    [dist(lp(noise(0.6, { d: 0.6, curve: 2.5, vol: 1 }), (k) => lerp(4000, 500, k)), 1.5)],
    [clank(0.5, 330, 0.4)], [clank(0.4, 610, 0.3), 0.05], [clank(0.3, 880, 0.25), 0.12],
    [tone(0.3, { type: "square", f0: 900, f1: 120, vol: 0.12 })]),
  robot_attack: () => cat([gain(bp(noise(0.3, { a: 0.1, d: 0.3, vol: 1 }), (k) => lerp(600, 2400, k), 2), 0.8)], [tone(0.2, { type: "saw", f0: 220, f1: 330, vol: 0.12 })]),
  beep: () => cat([tone(0.08, { type: "square", f0: 1320, vol: 0.18, curve: 1 })], [tone(0.08, { type: "square", f0: 990, vol: 0.18, curve: 1 }), 0.1]),
  laser: () => lp(tone(0.3, { type: "saw", f0: 1800, f1: 300, vol: 0.35, curve: 2 }), 5000),
  charge: () => lp(tone(0.6, { type: "saw", f0: 200, f1: 900, a: 0.5, d: 0.6, curve: 0.5, vol: 0.25 }), 3000),
  player_hurt: () => cat([tone(0.4, { f0: 110, f1: 55, vol: 0.8, curve: 2 })], [lp(noise(0.25, { vol: 0.8 }), 600)], [tone(0.3, { type: "square", f0: 220, f1: 160, vol: 0.1 })]),
  explode: () => cat([dist(lp(noise(1.1, { d: 1.1, curve: 2.2, vol: 1 }), (k) => lerp(3000, 200, k)), 2)], [tone(0.6, { f0: 90, f1: 35, vol: 0.9 })]),
  sizzle: () => hp(noise(0.5, { a: 0.02, d: 0.5, curve: 1.5, vol: 0.35 }), 3000),
  zap: () => { const b = buf(0.35); for (let i = 0; i < b.length; i++) { const t = i / SR; b[i] = (rnd() < 0.15 ? (rnd() * 2 - 1) : 0) * Math.pow(1 - t / 0.35, 2) * 0.9; } return cat([bp(b, 2500, 1)], [tone(0.3, { type: "square", f0: 80, vol: 0.15, curve: 1 })]); },
  freeze: () => cat(...[0, 1, 2, 3, 4].map((i) => [tone(0.5, { f0: midi(88 + i * 3), vol: 0.15, curve: 3 }), i * 0.03]), [hp(noise(0.3, { vol: 0.3 }), 5000)]),
  shatter_glass: () => cat(...[0, 1, 2, 3, 4, 5, 6].map((i) => [clank(0.4, 1800 + rnd() * 2500, 0.12), rnd() * 0.12]), [hp(noise(0.4, { d: 0.4, vol: 0.5 }), 4000)]),
  vine: () => lp(bp(noise(0.5, { a: 0.1, d: 0.5, curve: 1, vol: 1 }), (k) => 500 + 600 * Math.sin(k * 25), 2), 2500),
  saw_spin: () => { const b = tone(0.5, { type: "saw", f0: 160, f1: 140, a: 0.05, curve: 1, vol: 0.2 }); return lp(b, 2000); },
  thud_heavy: () => cat([tone(0.4, { f0: 80, f1: 40, vol: 0.9 })], [lp(noise(0.2, { vol: 0.7 }), 400)]),
  station_clear: () => cat(...[72, 76, 79].map((m, i) => [tone(0.5, { type: "tri", f0: midi(m), vol: 0.25, curve: 3 }), i * 0.07])),
  level_complete: () => cat(...[67, 71, 74, 79, 83, 86].map((m, i) => [tone(0.9 - i * 0.05, { type: "tri", f0: midi(m), vol: 0.22, curve: 2.5 }), i * 0.09]),
    ...[79, 83, 86].map((m) => [tone(1.4, { f0: midi(m), vol: 0.12, curve: 2 }), 0.55])),
  level_fail: () => cat(...[64, 60, 57, 52].map((m, i) => [lp(tone(0.6, { type: "saw", f0: midi(m), f1: midi(m) * 0.98, vol: 0.18, curve: 2 }), 1500), i * 0.22])),
  banner: () => cat([tone(0.5, { f0: 70, f1: 45, vol: 0.9, curve: 2 })], [gain(bp(noise(0.4, { a: 0.15, d: 0.4, vol: 1 }), (k) => lerp(500, 3000, k), 1.2), 0.6)]),
  ui_alert: () => cat([tone(0.15, { type: "square", f0: midi(81), vol: 0.12, curve: 1 })], [tone(0.25, { type: "square", f0: midi(84), vol: 0.12, curve: 2 }), 0.14]),
  click: () => cat([tone(0.06, { type: "tri", f0: 900, f1: 600, vol: 0.35, curve: 3 })], [hp(noise(0.02, { vol: 0.2 }), 3000)]),
  hover: () => tone(0.05, { f0: 1500, f1: 1700, vol: 0.12, curve: 2 }),
  swap: () => cat([gain(bp(noise(0.12, { a: 0.03, d: 0.12, vol: 1 }), 2500, 2), 0.6)], [tone(0.08, { type: "tri", f0: 700, f1: 1000, vol: 0.2 }), 0.03]),
  equip: () => cat([clank(0.3, 700, 0.25)], [tone(0.25, { type: "tri", f0: midi(79), vol: 0.2 }), 0.05]),
  unlock: () => cat(...[72, 76, 79, 84, 88, 91].map((m, i) => [tone(0.7, { f0: midi(m), vol: 0.15, curve: 3 }), i * 0.06]), [hp(noise(0.8, { a: 0.2, d: 0.8, vol: 0.12 }), 6000)]),
  slowmo_on: () => cat([lp(tone(0.6, { type: "saw", f0: 400, f1: 70, vol: 0.35, curve: 1.2 }), 1200)], [tone(0.6, { f0: 220, f1: 55, vol: 0.4, curve: 1.5 })]),
  slowmo_off: () => cat([lp(tone(0.4, { type: "saw", f0: 90, f1: 500, vol: 0.3, curve: 1.5 }), 2000)], [tone(0.35, { f0: 110, f1: 330, vol: 0.3 })]),
  music_verdant: () => song({ bpm: 96, bars: 16, root: 62, seedv: 7, prog: [[0, 4, 7], [9, 12, 16], [5, 9, 12], [7, 11, 14]], drums: true }),
  music_canopy: () => song({ bpm: 88, bars: 16, root: 57, seedv: 11, prog: [[0, 3, 7], [8, 12, 15], [5, 8, 12], [7, 10, 14]], drums: true }),
  music_dunes: () => song({ bpm: 100, bars: 16, root: 64, seedv: 19, prog: [[0, 4, 7], [1, 5, 8], [0, 4, 7], [10, 14, 17]], drums: true }),
  music_fjord: () => song({ bpm: 80, bars: 16, root: 59, seedv: 23, prog: [[0, 3, 7, 10], [5, 8, 12], [3, 7, 10], [7, 10, 14]], drums: false }),
  music_city: () => song({ bpm: 104, bars: 16, root: 60, seedv: 31, prog: [[0, 4, 7, 11], [9, 12, 16], [2, 5, 9, 12], [7, 11, 14, 17]], drums: true }),
  music_reef: () => song({ bpm: 92, bars: 16, root: 65, seedv: 37, prog: [[0, 4, 7], [4, 7, 11], [9, 12, 16], [5, 9, 12]], drums: true }),
  music_foundry: () => song({ bpm: 110, bars: 16, root: 50, seedv: 41, prog: [[0, 3, 7], [0, 3, 7], [8, 12, 15], [7, 10, 14]], drums: true }),
  music_boss: () => song({ bpm: 128, bars: 8, root: 52, seedv: 43, prog: [[0, 3, 7], [1, 5, 8], [0, 3, 7], [10, 13, 17]], drums: true }),
  wood_break: () => cat([lp(noise(0.35, { d: 0.35, curve: 2.5, vol: 1 }), 1800)], [tone(0.2, { f0: 160, f1: 70, vol: 0.5 })], [lp(noise(0.15, { vol: 0.6 }), 900), 0.08]),
  gong: () => mix(buf(2.0).length, ...[1, 1.48, 2.1, 2.9].map((r, i) => [tone(2.0, { f0: 110 * r, d: 2.0 / (1 + i * 0.4), curve: 2, vol: 0.3 / (1 + i) })])),
  rumble: () => lp(noise(1.5, { a: 0.3, d: 1.5, curve: 1, vol: 0.9 }), 160),
  bee_buzz: () => { const b = tone(0.6, { type: "saw", f0: 210, f1: 240, a: 0.05, curve: 0.8, vol: 0.25 }); for (let i = 0; i < b.length; i++) b[i] *= 0.6 + 0.4 * Math.sin(i / SR * TAU * 32); return bp(b, 900, 1.5); },
  splash: () => cat([lp(noise(0.6, { a: 0.01, d: 0.6, curve: 2, vol: 0.9 }), (k) => lerp(5000, 800, k))], [tone(0.15, { f0: 600, f1: 1400, vol: 0.15 })]),
  crystal: () => cat(...[96, 100, 103].map((m, i) => [tone(0.8, { f0: midi(m), vol: 0.12, curve: 4 }), i * 0.04])),
  whoosh_big: () => gain(bp(noise(0.7, { a: 0.3, d: 0.7, curve: 1.2, vol: 1 }), (k) => lerp(300, 2000, Math.sin(k * Math.PI)), 1.2), 1.2),
  metal_heavy: () => cat([clank(0.9, 140, 0.6)], [tone(0.5, { f0: 70, f1: 40, vol: 0.6 })], [lp(noise(0.3, { vol: 0.5 }), 1200)]),
  power_down: () => lp(tone(0.9, { type: "square", f0: 600, f1: 40, curve: 1, vol: 0.2 }), 2500),
  alarm: () => cat(...[0, 1, 2].map((i) => [tone(0.22, { type: "square", f0: i % 2 ? 660 : 880, vol: 0.14, curve: 0.5 }), i * 0.25])),
  hiss: () => hp(noise(0.7, { a: 0.05, d: 0.7, curve: 1.2, vol: 0.4 }), 2500),
  heal: () => cat(...[76, 79, 83, 88].map((m, i) => [tone(0.4, { type: "tri", f0: midi(m), vol: 0.12, curve: 2 }), i * 0.05])),
  boing: () => tone(0.4, { type: "tri", f0: 180, f1: 520, vol: 0.4, curve: 2 }),
  music_menu: () => song({ bpm: 72, bars: 8, root: 57, seedv: 3, prog: [[0, 4, 7, 11], [5, 9, 12, 16], [2, 5, 9, 12], [7, 11, 14, 17]], drums: false }),
};

// ---------- music ----------
function song({ bpm, bars, root, seedv, prog, drums }) {
  seed = seedv * 7919;
  const beat = 60 / bpm, len = bars * 4 * beat;
  const msr = 22050;
  const out = new Float32Array(Math.round(len * msr));
  const add = (b, at, g = 1) => { const o = Math.round(at * msr); for (let i = 0; i < b.length; i++) out[(o + i) % out.length] += b[i] * g; }; // wraps = seamless loop
  const pent = [0, 2, 4, 7, 9, 12, 14, 16, 19, 21];
  for (let bar = 0; bar < bars; bar++) {
    const ch = prog[bar % prog.length];
    const t0 = bar * 4 * beat;
    // pad: detuned saws, low-passed, slow attack
    for (const n of ch) {
      for (const det of [-0.08, 0.08]) {
        const p = tone(4 * beat + 0.6, { type: "saw", f0: midi(root - 12 + n + det), a: 0.6, d: 4 * beat + 0.6, curve: 0.6, vol: 0.05, sr: msr });
        lp(p, 900, msr);
        add(p, t0);
      }
    }
    // bass
    add(lp(tone(2 * beat, { type: "tri", f0: midi(root - 24 + ch[0]), a: 0.01, curve: 1.5, vol: 0.22, sr: msr }), 400, msr), t0);
    add(lp(tone(2 * beat, { type: "tri", f0: midi(root - 24 + ch[0] + (bar % 2 ? 7 : 12)), a: 0.01, curve: 1.5, vol: 0.18, sr: msr }), 400, msr), t0 + 2 * beat);
    // kalimba melody (pentatonic, 8th notes, some rests)
    for (let s = 0; s < 8; s++) {
      if (rnd() < 0.38) continue;
      const deg = pent[Math.floor(rnd() * pent.length)];
      const f = midi(root + 12 + deg);
      const k1 = tone(0.9, { f0: f, a: 0.002, curve: 5, vol: 0.13, sr: msr });
      const k2 = tone(0.4, { f0: f * 3.01, a: 0.001, curve: 6, vol: 0.03, sr: msr });
      add(k1, t0 + s * beat * 0.5);
      add(k2, t0 + s * beat * 0.5);
    }
    if (drums) {
      for (let b = 0; b < 4; b++) {
        add(tone(0.25, { f0: 110, f1: 45, curve: 3, vol: 0.32, sr: msr }), t0 + b * beat); // soft kick
        const sh = noise(0.08, { vol: 0.08, curve: 3, sr: msr }); hp(sh, 4000, msr);
        add(sh, t0 + b * beat + beat * 0.5); // shaker
        if (b % 2 === 1) { const sn = noise(0.15, { vol: 0.09, curve: 2.5, sr: msr }); bp(sn, 1800, 1.5, msr); add(sn, t0 + b * beat); }
      }
    }
    // a bird chirp now and then
    if (rnd() < 0.45) {
      const at = t0 + rnd() * 4 * beat;
      for (let c = 0; c < 2 + Math.floor(rnd() * 3); c++) add(tone(0.07, { f0: 2800 + rnd() * 900, f1: 4200 + rnd() * 800, curve: 1.5, vol: 0.035, sr: msr }), at + c * 0.09);
    }
  }
  // normalise
  let pk = 0; for (const x of out) pk = Math.max(pk, Math.abs(x));
  gain(out, 0.8 / pk);
  out.sr = msr;
  return out;
}

// ---------- write ----------
function wav(path, data, sr) {
  const n = data.length, b = Buffer.alloc(44 + n * 2);
  b.write("RIFF", 0); b.writeUInt32LE(36 + n * 2, 4); b.write("WAVE", 8); b.write("fmt ", 12);
  b.writeUInt32LE(16, 16); b.writeUInt16LE(1, 20); b.writeUInt16LE(1, 22); b.writeUInt32LE(sr, 24);
  b.writeUInt32LE(sr * 2, 28); b.writeUInt16LE(2, 32); b.writeUInt16LE(16, 34); b.write("data", 36); b.writeUInt32LE(n * 2, 40);
  for (let i = 0; i < n; i++) b.writeInt16LE(Math.round(clamp(data[i], -1, 1) * 32767), 44 + i * 2);
  writeFileSync(path, b);
}

mkdirSync(OUT, { recursive: true });
const want = process.argv.slice(2);
let count = 0;
for (const [name, fn] of Object.entries(SOUNDS)) {
  if (want.length && !want.includes(name)) continue;
  seed = [...name].reduce((a, c) => a * 31 + c.charCodeAt(0), 7) >>> 0;
  const d = fn();
  const sr = d.sr || SR;
  if (!name.startsWith("music_")) { let pk = 0; for (const x of d) pk = Math.max(pk, Math.abs(x)); if (pk > 0.98) gain(d, 0.98 / pk); fadeEnds(d); }
  wav(join(OUT, name + ".wav"), d, sr);
  if (name.startsWith("music_")) toOgg(join(OUT, name));
  count++;
}

// Music is kept as OGG Vorbis (streamed, ~10x smaller than WAV in memory; PLAN 1.3 step 10).
function toOgg(base) {
  const r = spawnSync("ffmpeg", ["-y", "-loglevel", "error", "-i", base + ".wav", "-c:a", "libvorbis", "-q:a", "4", base + ".ogg"], { encoding: "utf8" });
  if (r.status !== 0) { console.log("ffmpeg failed for " + base + ": " + (r.stderr || r.error)); return; }
  for (const f of [base + ".wav", base + ".wav.import"]) if (existsSync(f)) unlinkSync(f);
}
console.log(`sfx: wrote ${count} files to game/sfx`);
