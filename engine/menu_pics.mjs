// Renders the main-menu background pictures into game/ui/menu_bg/ (real window, ~1 min):
//   node engine/menu_pics.mjs
// Then run a full `node engine/check.mjs` (it imports the new JPGs).
import { spawnSync } from "node:child_process";
import { readFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";
const ROOT = join(dirname(fileURLToPath(import.meta.url)), "..");
const cfg = JSON.parse(readFileSync(join(ROOT, "engine", "config.json"), "utf8"));
const r = spawnSync(cfg.godot, ["--path", join(ROOT, "game"), "--resolution", "1920x1080", "res://tools/menu_pics.tscn"], { encoding: "utf8", timeout: 240000 });
for (const l of ((r.stdout || "") + (r.stderr || "")).split(/\r?\n/)) if (/^PIC|SCRIPT ERROR|^ERROR/.test(l)) console.log(l);
