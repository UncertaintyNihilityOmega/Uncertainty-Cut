// Screenshot tour in a real window: node engine/shot.mjs [--level n] [--only name]
// PNGs land in shots/ (git-ignored). Open only the ones you need to judge.
import { spawnSync } from "node:child_process";
import { readFileSync, mkdirSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";
const ROOT = join(dirname(fileURLToPath(import.meta.url)), "..");
const cfg = JSON.parse(readFileSync(join(ROOT, "engine", "config.json"), "utf8"));
const out = join(ROOT, "shots").split("\\").join("/");
mkdirSync(out, { recursive: true });
const r = spawnSync(cfg.godot, ["--path", join(ROOT, "game"), "--resolution", "1600x900", "res://tools/shot.tscn", "--", "--out", out, ...process.argv.slice(2)], { encoding: "utf8", timeout: 240000 });
const lines = ((r.stdout || "") + (r.stderr || "")).split(/\r?\n/);
for (const l of lines) if (/^SHOT |^DATA |SCRIPT ERROR|^ERROR/.test(l)) console.log(l);
