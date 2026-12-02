// Runs the Godot headless checker and turns engine errors into failures.
// Usage: node engine/check.mjs [--area weapons|enemies|worlds] [--unit id] [--quick] [--no-import]
// Writes the full log to .run/last-check.log and prints a short summary.
import { spawnSync } from "node:child_process";
import { readFileSync, writeFileSync, mkdirSync, existsSync, openSync, closeSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const ROOT = join(dirname(fileURLToPath(import.meta.url)), "..");
const cfg = JSON.parse(readFileSync(join(ROOT, "engine", "config.json"), "utf8"));
const GODOT = process.env.GODOT || cfg.godot;
const GAME = join(ROOT, "game");
const args = process.argv.slice(2);
const noImport = args.includes("--no-import");
const pass = args.filter((a) => a !== "--no-import");

function run(extra, timeout) {
  // stdout and stderr go to ONE file so errors stay where they happened. Until run 8 stderr was glued after
  // stdout, so every SCRIPT ERROR raised during a test looked like a shutdown error and was only a NOTE.
  mkdirSync(join(ROOT, ".run"), { recursive: true });
  const tmp = join(ROOT, ".run", `godot-out-${process.pid}.txt`);
  const fd = openSync(tmp, "w");
  const r = spawnSync(GODOT, ["--headless", "--audio-driver", "Dummy", "--path", GAME, ...extra], { stdio: ["ignore", fd, fd], timeout });
  closeSync(fd);
  return { code: r.status, out: readFileSync(tmp, "utf8"), err: r.error };
}
// Engine-internal errors with no script backtrace, root cause still open (docs/ROADMAP.md Known problems):
// counted and shown as one NOTE, not as ENGINE failures.
const KNOWN = /must be normalized|Condition "!v\.is_finite\(\)" is true|Lambda capture at index \d+ was freed/;

mkdirSync(join(ROOT, ".run"), { recursive: true });
const ai = args.indexOf("--area");
const LOG = join(ROOT, ".run", `last-check-${ai >= 0 ? args[ai + 1] : "all"}.log`);
let log = "";
if (!noImport) {
  const imp = run(["--import"], 300000);
  log += imp.out;
  const bad = imp.out.split(/\r?\n/).filter((l) => /SCRIPT ERROR|Parse Error|Failed to load script/i.test(l));
  if (bad.length) {
    writeFileSync(LOG, log);
    console.log(bad.slice(0, 30).join("\n"));
    console.log(`check: ${bad.length} script errors during import (see ${LOG})`);
    process.exit(1);
  }
}
// a parse error in the checker itself would leave Godot open with nothing to run: test it first
const pre = run(["--check-only", "-s", "res://tools/check.gd"], 60000);
// (autoloads are not loaded with --check-only, so only parse errors count here)
if (/Parse Error/.test(pre.out)) {
  writeFileSync(LOG, log + pre.out);
  console.log(pre.out.split(/\r?\n/).filter((l) => /SCRIPT ERROR|Parse Error|at: GDScript/.test(l)).slice(0, 10).join("\n"));
  console.log(`check: the checker script does not compile (see ${LOG})`);
  process.exit(1);
}
const t0 = Date.now();
const r = run(["--fixed-fps", "60", "res://tools/check.tscn", "--", ...pass], 900000);
log += r.out;
writeFileSync(LOG, log);
const lines = r.out.split(/\r?\n/);
const engineErrors = [];
const quitErrors = [];
const knownErrors = [];
const resultAt = lines.findIndex((l) => l.startsWith("RESULT "));
for (let i = 0; i < lines.length; i++) {
  const l = lines[i];
  // errors printed while Godot shuts down (after RESULT, every test world already freed) are
  // reported apart: they do not come from a unit under test (known problem in docs/ROADMAP.md)
  if (resultAt >= 0 && i > resultAt && /^(SCRIPT ERROR|ERROR):/.test(l)) {
    if (!/ObjectDB instances leaked|resources still in use at exit|Pages in use exist at exit/.test(l)) quitErrors.push(l.trim());
    continue;
  }
  if (/^(SCRIPT ERROR|ERROR):/.test(l) || /Parse Error/.test(l)) {
    if (/ObjectDB instances leaked|resources still in use at exit|Pages in use exist at exit/.test(l)) continue;
    if (KNOWN.test(l)) { knownErrors.push(l.trim()); continue; }
    const where = (lines[i + 1] || "").trim();
    engineErrors.push(l.trim() + (where.startsWith("at:") ? "  " + where : ""));
  }
}
const fails = lines.filter((l) => l.startsWith("FAIL "));
const notes = lines.filter((l) => l.startsWith("NOTE "));
const passes = lines.filter((l) => l.startsWith("PASS "));
const result = lines.find((l) => l.startsWith("RESULT "));
const uniq = [...new Set(engineErrors)];
for (const f of fails) console.log(f);
for (const e of uniq.slice(0, 25)) console.log("ENGINE " + e);
if (args.includes("--notes") || fails.length + uniq.length === 0) for (const n of notes) console.log(n);
if (args.includes("--data")) for (const d of lines.filter((l) => l.startsWith("DATA "))) console.log(d);
const secs = ((Date.now() - t0) / 1000).toFixed(0);
if (!result) {
  console.log(`check: the checker did not finish (exit ${r.code}${r.err ? ", " + r.err.message : ""}). See ${LOG}`);
  process.exit(1);
}
if (quitErrors.length) console.log(`NOTE quit: ${quitErrors.length} engine error lines while Godot shut down, after all tests (${[...new Set(quitErrors)].join(" | ").slice(0, 160)})`);
if (knownErrors.length) console.log(`NOTE known: ${knownErrors.length} known engine error lines during tests (${[...new Set(knownErrors)].join(" | ").slice(0, 160)})`);
const total = fails.length + uniq.length;
console.log(`check: ${passes.length} passed, ${fails.length} failed, ${uniq.length} engine errors, ${notes.length} notes (${secs}s)`);
process.exit(total > 0 ? 1 : 0);
