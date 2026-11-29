# BRIEF: Weapons area (throwables + infusions)

Gold units: `units/kunai.gd` (throwable), `units/solar.gd` (infusion). Read both whole first.

## Scope
20 weapons (18 throwables + 2 melee: the Prism Shard sword and the Solarpunk Scythe) and 10 infusions,
unlocked over levels 1–52 (plan.json `level` = the unit's `unlock_level`; use exactly that number). The
player equips 3 weapons + 1 infusion; an infusion changes every throw, so each infusion must work with
every throwable (test with the kunai and with one odd weapon, e.g. a bomb or boomerang).
**v0.6: every weapon has a skill** (a combo or charge, shown in purple). Infusions have no skill.

## Feel and tone
- Solarpunk: things made of reed, bamboo, seeds, river stone, brass gears, sun-amber, glass. Bright,
  hopeful, a little silly. Never guns, never gore. Robots break into scrap, nothing bleeds.
- Names: two words, nature + craft ("Gear Saw", "Moss Anchor"). Descriptions: 1–2 player-facing
  sentences that say what is special (what to use it for), 60–160 characters, no numbers.
- Every throwable must have one clear trick the kunai does not have (pierce, arc, bounce, return,
  area, crowd control, ring-outs, homing...). If two items feel the same, the later one is wrong.

## Look
- Mesh along -Z, 0.35–0.9 m long overall (the checker fails outside 0.15–2.2 m). 4–12 Mk parts.
  Main colour from the item's material (reed green, brass `f2b33d`, river grey, sun-amber `ffb13b`,
  glass cyan), one accent. Spinning items set `spin` + `spin_axis` (discs spin around Y when
  align_to_velocity is true; tumbling items around X).
- Infusions: `decorate()` adds a glow to the projectile (≤ 3 glowing parts) in the infusion colour;
  each infusion has a distinct colour: solar amber, storm violet `b48cff`, frost cyan `9be8ff`,
  vine green `7ee06a`, echo pink `ff8ad8`, gale white-teal `c8fff0`.

## Balance table (kunai = reference)
| Stat | Kunai | Allowed range | Notes |
|---|---|---|---|
| damage | 1.5 | 0.6–6 | Scout hp 3; weak spot x2 |
| cooldown | 0.26 s | 0.14–1.2 s | real seconds; slow-mo multiplies throws |
| dps (damage/cooldown) | 5.8 | 3.5–8 single target | area/pierce/crowd items sit at the low end |
| speed | 40 | 18–55 | lobbed items 18–28 with gravity 9–16 |
| knockback | 4 | 1–16 | ≥10 only for blunt/heavy items (ring-outs) |
- Damage per second against one robot must stay within 0.6–1.4x of the kunai unless the item's
  trick is crowd-only (then ≤ 1.0x single-target).
- Status durations ≤ 3 s; root/freeze ≤ 2 s. Explosion radius ≤ 3.5 m (comet up to 4).
- Child projectiles (bees, splits): ≤ 6 per throw, each with lifetime ≤ 3 s.

## Skills (v0.6, gold: units/kunai.gd "Clean Streak" + checks/kunai.gd)
- Set `skill_name` (2 words) and `skill_text` (one sentence, player-facing, may use numbers: "every 6th
  hive…", "after 6 robots…") in `_init()`.
- Counters ONLY through `Skills.count(id, key)`, `Skills.add(id, key, n)`, `Skills.put(id, key, v)`, never
  in def vars (the def is shared, and counters must reset per Open World run but persist in Islands; the
  engine picks the store). The engine already counts `"throws"` (every throw or swing of the item) and
  `"kills"` (robots it scrapped, its bees / splashes / child pieces included) before your hooks run.
- Hooks: `skill_progress()` 0..1 for the purple HUD ring (1 = the next use is special; -1 = no ring);
  `on_skill_throw(t, shots, target)` after each throw (change the shots, or add more with
  `t.launch(self, from, velocity)`); `on_any_kill(r, by)` for every scrapped robot while the item is in a
  slot (held or not; `by` = id of the item that scrapped it); melee: `swing_shape()` and `on_swing(t, hits)`.
- "Every Nth throw": `Skills.every(Skills.count(id, "throws"), N)` inside on_skill_throw. Charged states
  that wait for the next throw: a counter key `"charged"` 0/1.
- Angles of extra blades are measured from `t.facing()` at the moment they spawn (where the player faces
  NOW), never from the first throw's direction (user rule).
- Projectiles a skill adds set `p.data["child"] = true` (infusion extras skip them) and `p.data["skill"] = true`.
- A charged/special use glows purple (`Mk.glow(Color("a46bff"), 2.0)` as material_overlay on the shot's meshes,
  see kunai) or in the colour the skill text names (rainbow, purple…), plus `Audio.play("charge")`.
- Balance: the special use may break the dps ceiling, but averaged over one full cycle (N throws) the item
  stays ≤ 1.3x its own normal dps. Caps still apply: ≤ 12 projectiles from one throw, statuses ≤ 3 s,
  explosion radius ≤ 4 m, splash areas ≤ 3.5 m and ≤ 8 s.
- Every skill gets a test in the item's check: `Save.data.skills = {}` first, trigger the skill by real
  throws (or `Skills.put` to just below the threshold, then one throw), assert the special effect with
  numbers, and `Save.data.skills = {}` at the end.
- Melee items (`melee = true`): left mouse swings (`reach`, `arc_deg`, `swing_time`, `cooldown` = time
  between swings); the Thrower hits robots in the arc; dps rule: damage / cooldown within 0.8–1.6x kunai
  (melee is risky, so it may hit harder). `build_mesh()` is the item in the hand (blade along -Z).
- Lingering ground areas (honey, pollen splash, caltrops): one Node3D under `Game.level.shots_root` with a
  flat glowing disc, ticking with a Timer or `_process`, freed when done; slow = `r.add_status("slow", t,
  {"factor": 0.5})`; damage = `r.take_hit({...})` with `"weapon": id` so kills count for the item.

## Code rules
- `extends WeaponDef` / `extends ElementDef`, stats in `_init()`, no `class_name`.
- Behaviour goes in the hooks (`on_tick`, `on_hit`, `on_world_hit`, `on_expire`). Keep per-projectile
  state in `p.data`, never in the def (one def instance is shared by every projectile).
- Use `Game.level` for robots; always check `is_instance_valid(r) and not r.dead` before using one.
- Sounds only from CLAUDE.md's list. `sound_throw`: light items `throw_light`, heavy `throw_heavy`,
  spinning `whirr`; a distinct hit sound via `sound_hit` when it helps.
- A unit check (`checks/<id>.gd`) proves the trick works (e.g. leafrang returns within 2 m of the
  player; mallet pushes a scout ≥ 2 m; storm damages a second robot that was not hit directly).

## Rules from review
- (REVIEW P1-P4) Single-target dps (damage / cooldown) is counted for ONE throw at ONE robot 12–15 m
  from the perch, using only the hits that really land there: a boomerang's second pass, the extra
  darts of a fan and bees that may miss do not count. That number must be ≥ 3.5 (area and crowd
  items included); the "everything lands" number must stay ≤ 1.4x kunai (8.1). Leafrang and seed bomb
  were both under 3.5.
- (REVIEW P1-P4) Root and freeze from a per-hit effect must not lock a robot forever: add_status
  refreshes the timer, so any weapon faster than the duration keeps it pinned. Give every per-hit
  root/freeze a per-robot break (robot meta with `r.age`, see frost `frost_free_until`, vine
  `vine_root_ready`) of ≥ 1 s, and halve it on bosses. Frost and vine both locked robots.
- (REVIEW P1-P4) Lobbed items that burst or land on the floor (bombs, hives, anything with gravity ≥ 9
  that ends on contact) use `hit_radius` 0 (a ray) or ≤ 0.05, and act at `res.position`, not
  `p.global_position` (the projectile is still at the start of the tick). A 0.2 m sphere touched the
  floor ~1.5 m before the aimed point. The Thrower compensates the gravity step since 2026-11-28: do not add a lift in on_throw.
- (REVIEW P1-P4) Infusion extras that deal damage per hit (chains, bursts, shatters) scale with
  `h.damage` or skip children (`p.data["child"]`), so bees, darts and splits do not multiply them.
  Every child projectile sets `p.data["child"] = true` in its on_throw.
- (REVIEW P5-P8) Skill-cycle balance (≤ 1.3x) is measured like single-target dps: one robot at 12–15 m,
  only the hits that really land there, over one full cycle. Rate skills (faster throws, storms) count
  fully; extra blades/darts/pods that go sideways count only on a crowd and may reach 1.35x there.
  Sunstar (rate) was 1.36x, bamboo darts (crowd) 1.33x.
- (REVIEW P5-P8) Unit checks never hang on one throw landing: give target robots low hp or retry up
  to 3 throws, and lay a flat slab for long-range tests (magnet bola and riverstone checks were flaky).
- (REVIEW P5-P8) Lingering ground areas (splash, honey, caltrops, spores) do not stack damage: a robot
  takes an item's area damage at most once per tick time however many areas overlap (robot meta with
  `r.age`, see seedbomb `seed_splash_ready`). Statuses (slow) may refresh.
