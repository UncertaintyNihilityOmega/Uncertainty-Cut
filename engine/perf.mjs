// Performance tour in a real window: node engine/perf.mjs [--label name] [--only place] [--set key=value]
// Opens the game for ~60 s, measures 9 places (tools/perf.gd) and appends a table to shots/perf.md
// (one section per run, newest last). --label names the run ("baseline", "step1 previews", ...).
import { spawnSync } from "node:child_process";
import { readFileSync, appendFileSync, mkdirSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";
const ROOT = join(dirname(fileURLToPath(import.meta.url)), "..");
const cfg = JSON.parse(readFileSync(join(ROOT, "engine", "config.json"), "utf8"));
const args = process.argv.slice(2);
let label = "run";
const pass = [];
for (let i = 0; i < args.length; i++) {
  if (args[i] === "--label") label = args[++i];
  else pass.push(args[i]);
}
mkdirSync(join(ROOT, "shots"), { recursive: true });
const r = spawnSync(cfg.godot, ["--path", join(ROOT, "game"), "--resolution", "1600x900", "res://tools/perf.tscn", "--", ...pass], { encoding: "utf8", timeout: 300000 });
const lines = ((r.stdout || "") + (r.stderr || "")).split(/\r?\n/);
const rows = [];
for (const l of lines) {
  if (/SCRIPT ERROR|^ERROR|^PROF/.test(l)) console.log(l);
  const m = l.match(/^PERF (\S+) (.*)$/);
  if (!m) continue;
  const kv = Object.fromEntries(m[2].split(" ").map((p) => p.split("=")));
  rows.push([m[1], kv]);
}
const cols = ["fps", "gpu_ms", "cpu_ms", "proc_ms", "phys_ms", "draws", "prims", "objs", "vmem", "tex", "buf", "static", "nodes", "subviewports", "chunks", "load_s", "robots", "worst_frame_ms", "swing_ms_avg", "swings", "breakables", "scrap"];
let md = `\n## ${label} (${new Date().toISOString().slice(0, 16).replace("T", " ")})\n\n| place | ${cols.join(" | ")} |\n|---|${cols.map(() => "---").join("|")}|\n`;
for (const [p, kv] of rows) md += `| ${p} | ${cols.map((c) => kv[c] ?? "").join(" | ")} |\n`;
appendFileSync(join(ROOT, "shots", "perf.md"), md);
console.log(md);
if (!lines.some((l) => l.startsWith("PERF_DONE"))) console.log("WARNING: the tour did not finish (exit " + r.status + ")");
