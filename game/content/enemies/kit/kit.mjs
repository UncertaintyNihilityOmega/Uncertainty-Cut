// Area kit (a read-only copy lives in every area's kit/; edit engine/kit/kit.mjs and run `node engine/sync.mjs`).
// Run from the area folder:  node kit/kit.mjs <command>
//   status                      packages, reviews, next step per role
//   claim <Pn>                  take a package (refused when 8 packages wait for review)
//   release <Pn>                give a claimed package back
//   check [unit-id]             run the Godot checker for this area (or one unit)
//   done "<STEP>" "<summary>"   finish a step: "LEAD", "WRITE Pn", "FIX Pn", "REVIEW Pa-Pd", "READER <batch>", "REVIEW FINAL"
//                               WRITE/FIX run the checker on the package's units first; a failure blocks done.
import { readFileSync, writeFileSync, existsSync } from "node:fs";
import { spawnSync } from "node:child_process";
import { join, dirname } from "node:path";
import { fileURLToPath } from "node:url";

const KIT = dirname(fileURLToPath(import.meta.url));
const AREA_DIR = join(KIT, "..");
const cfg = JSON.parse(readFileSync(join(KIT, "config.json"), "utf8"));
const MAX_UNREVIEWED = 8;
const planPath = join(AREA_DIR, "plan.json");
const statusPath = join(AREA_DIR, "status.json");
const plan = existsSync(planPath) ? JSON.parse(readFileSync(planPath, "utf8")) : { units: [], packages: [] };
const st = existsSync(statusPath) ? JSON.parse(readFileSync(statusPath, "utf8")) : { packages: {}, reviews: [], log: [] };
const now = () => new Date().toISOString().slice(0, 16).replace("T", " ");
const [cmd, a1, a2] = process.argv.slice(2);

function save() {
  writeFileSync(statusPath, JSON.stringify(st, null, 2));
  const lines = [`# STATUS (${cfg.area}) — written by the kit, never by hand`, "", "| Package | Units | State | When |", "|---|---|---|---|"];
  for (const p of plan.packages) {
    const s = st.packages[p.id] || {};
    lines.push(`| ${p.id} | ${p.units.join(", ")} | ${s.state || "open"} | ${s.when || ""} |`);
  }
  lines.push("", "## Reviews", ...st.reviews.map((r) => `- ${r.when}: ${r.step} — ${r.summary}`), "", "## Log", ...st.log.slice(-30).map((l) => `- ${l}`));
  writeFileSync(join(AREA_DIR, "STATUS.md"), lines.join("\n") + "\n");
}
const reviewed = () => new Set(st.reviews.flatMap((r) => r.packages || []));
const written = () => plan.packages.filter((p) => ["written", "fixed"].includes((st.packages[p.id] || {}).state)).map((p) => p.id);
const unreviewed = () => written().filter((id) => !reviewed().has(id));

function runCheck(unit) {
  const args = [join(cfg.root, "engine", "check.mjs"), "--area", cfg.area, "--no-import", "--data"];
  if (unit) args.push("--unit", unit);
  const r = spawnSync(process.execPath, args, { encoding: "utf8", timeout: 900000 });
  const out = (r.stdout || "") + (r.stderr || "");
  return { ok: r.status === 0, out: out.trim() };
}

switch (cmd) {
  case "status": {
    console.log(`${cfg.area}: ${plan.units.length} units in ${plan.packages.length} packages`);
    for (const p of plan.packages) console.log(`  ${p.id.padEnd(4)} ${((st.packages[p.id] || {}).state || "open").padEnd(8)} ${p.units.join(", ")}`);
    const open = plan.packages.filter((p) => !st.packages[p.id]);
    const un = unreviewed();
    console.log(`waiting for review: ${un.join(", ") || "none"}`);
    console.log(`next WRITE: ${open[0] ? open[0].id : "none"}${un.length >= MAX_UNREVIEWED ? " (blocked: review first)" : ""}`);
    console.log(`next REVIEW: ${un.length >= 4 || (un.length && !open.length) ? un.slice(0, 4).join(", ") : "not yet (needs 4 written)"}`);
    const fixes = existsSync(join(AREA_DIR, "REVIEW.md")) ? (readFileSync(join(AREA_DIR, "REVIEW.md"), "utf8").match(/^- \[ \]/gm) || []).length : 0;
    console.log(`open review items: ${fixes}`);
    break;
  }
  case "claim": {
    const p = plan.packages.find((x) => x.id === a1);
    if (!p) { console.log(`no package ${a1} in plan.json`); process.exit(1); }
    const s = st.packages[a1];
    if (s && s.state !== "open") { console.log(`${a1} is already ${s.state} (${s.when})`); process.exit(1); }
    if (unreviewed().length >= MAX_UNREVIEWED) { console.log(`refused: ${unreviewed().length} packages wait for review`); process.exit(1); }
    st.packages[a1] = { state: "claimed", when: now() };
    st.log.push(`${now()} claim ${a1}`);
    save();
    console.log(`claimed ${a1}: ${p.units.join(", ")}`);
    break;
  }
  case "release": {
    if (st.packages[a1]) { delete st.packages[a1]; st.log.push(`${now()} release ${a1}`); save(); }
    console.log(`released ${a1}`);
    break;
  }
  case "check": {
    const r = runCheck(a1);
    console.log(r.out.split(/\r?\n/).filter((l) => !/^NOTE .*no unit check script/.test(l)).slice(-40).join("\n"));
    process.exit(r.ok ? 0 : 1);
  }
  case "done": {
    const step = a1 || "";
    const summary = a2 || "";
    const m = step.match(/^(WRITE|FIX) (P\d+)$/);
    if (m) {
      const p = plan.packages.find((x) => x.id === m[2]);
      if (!p) { console.log(`no package ${m[2]}`); process.exit(1); }
      for (const u of p.units) {
        const r = runCheck(u);
        if (!r.ok) { console.log(`check failed for ${u}; not done:\n` + r.out.split(/\r?\n/).filter((l) => /^(FAIL|ENGINE|check:)/.test(l)).join("\n")); process.exit(1); }
      }
      st.packages[m[2]] = { state: m[1] === "WRITE" ? "written" : "fixed", when: now(), summary };
    }
    const rv = step.match(/^REVIEW (P\d+)(?:-(P\d+))?$/);
    if (rv) {
      const ids = plan.packages.map((x) => x.id);
      const i0 = ids.indexOf(rv[1]), i1 = rv[2] ? ids.indexOf(rv[2]) : i0;
      st.reviews.push({ when: now(), step, summary, packages: ids.slice(i0, i1 + 1) });
    }
    if (step === "REVIEW FINAL") st.reviews.push({ when: now(), step, summary, packages: plan.packages.map((x) => x.id) });
    st.log.push(`${now()} done ${step}: ${summary}`);
    save();
    console.log(`done: ${step}`);
    break;
  }
  default:
    console.log("commands: status | claim Pn | release Pn | check [id] | done \"STEP\" \"summary\"");
}
