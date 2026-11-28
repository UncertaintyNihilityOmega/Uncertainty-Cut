// One line per area: units written / planned, packages, reviews behind, open review items, requests.
import { readFileSync, readdirSync, existsSync } from "node:fs";
import { join, dirname } from "node:path";
import { fileURLToPath } from "node:url";

const ROOT = join(dirname(fileURLToPath(import.meta.url)), "..");
const CONTENT = join(ROOT, "game", "content");
for (const area of readdirSync(CONTENT, { withFileTypes: true }).filter((d) => d.isDirectory()).map((d) => d.name)) {
  const dir = join(CONTENT, area);
  const read = (f, d) => (existsSync(join(dir, f)) ? JSON.parse(readFileSync(join(dir, f), "utf8")) : d);
  const plan = read("plan.json", { units: [], packages: [] });
  const st = read("status.json", { packages: {}, reviews: [] });
  const files = existsSync(join(dir, "units")) ? readdirSync(join(dir, "units")).filter((f) => f.endsWith(".gd")).length : 0;
  const done = plan.packages.filter((p) => ["written", "fixed"].includes((st.packages[p.id] || {}).state));
  const claimed = plan.packages.filter((p) => (st.packages[p.id] || {}).state === "claimed").map((p) => p.id);
  const reviewed = new Set(st.reviews.flatMap((r) => r.packages || []));
  const behind = done.filter((p) => !reviewed.has(p.id)).map((p) => p.id);
  const count = (f, re) => (existsSync(join(dir, f)) ? (readFileSync(join(dir, f), "utf8").match(re) || []).length : 0);
  const next = plan.packages.find((p) => !st.packages[p.id]);
  console.log(`${area.padEnd(8)} units ${files}/${plan.units.length}  packages ${done.length}/${plan.packages.length}` +
    `  claimed [${claimed.join(",")}]  unreviewed [${behind.join(",")}]  review-items ${count("REVIEW.md", /^- \[ \]/gm)}` +
    `  requests ${count("REQUESTS.md", /^- \[ \]/gm)}  next-write ${next ? next.id : "-"}`);
}
