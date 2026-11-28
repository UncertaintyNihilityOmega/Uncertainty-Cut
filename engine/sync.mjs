// Regenerates every area's CLAUDE.md and kit/ from the engine templates.
// Areas are read from the folders in game/content/ (never a typed list).
// Do not run while agents are working: they use the kit copies.
import { readFileSync, writeFileSync, mkdirSync, readdirSync, existsSync, copyFileSync } from "node:fs";
import { join, dirname } from "node:path";
import { fileURLToPath } from "node:url";

const ROOT = join(dirname(fileURLToPath(import.meta.url)), "..");
const cfg = JSON.parse(readFileSync(join(ROOT, "engine", "config.json"), "utf8"));
const CONTENT = join(ROOT, "game", "content");
const tpl = readFileSync(join(ROOT, "engine", "templates", "area-CLAUDE.md"), "utf8");
const META = {
  weapons: { title: "Weapons", kinds: "throwable (WeaponDef) and infusion (ElementDef)", gold: "kunai" },
  enemies: { title: "Enemies", kinds: "robot (Robot) and boss", gold: "scout" },
  worlds: { title: "Worlds", kinds: "biome (BiomeDef) and encounter (EncounterDef)", gold: "verdant" },
};
const sounds = readdirSync(join(ROOT, "game", "sfx")).filter((f) => f.endsWith(".wav")).map((f) => f.replace(".wav", ""));
const soundText = sounds.filter((s) => !s.startsWith("music_")).join(", ") + "\nMusic: " + sounds.filter((s) => s.startsWith("music_")).join(", ");
let n = 0;
for (const area of readdirSync(CONTENT, { withFileTypes: true }).filter((d) => d.isDirectory()).map((d) => d.name)) {
  const dir = join(CONTENT, area);
  const m = META[area] || { title: area, kinds: "content", gold: "" };
  mkdirSync(join(dir, "kit"), { recursive: true });
  for (const sub of ["units", "checks", "packages"]) mkdirSync(join(dir, sub), { recursive: true });
  copyFileSync(join(ROOT, "engine", "kit", "kit.mjs"), join(dir, "kit", "kit.mjs"));
  writeFileSync(join(dir, "kit", "config.json"), JSON.stringify({ root: ROOT.split("\\").join("/"), area, godot: cfg.godot }, null, 2));
  const text = tpl.split("{{AREA_TITLE}}").join(m.title).split("{{AREA_DIR}}").join(`game/content/${area}`)
    .split("{{KINDS}}").join(m.kinds).split("{{GOLD}}").join(m.gold).split("{{SOUNDS}}").join(soundText);
  writeFileSync(join(dir, "CLAUDE.md"), text);
  for (const f of ["REVIEW.md", "REQUESTS.md", "READER.md"]) {
    if (!existsSync(join(dir, f))) writeFileSync(join(dir, f), `# ${f.replace(".md", "")} (${area})\n\n`);
  }
  n++;
}
console.log(`sync: ${n} areas updated`);
