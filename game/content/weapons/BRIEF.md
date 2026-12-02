# BRIEF: Weapons area (throwables + infusions)

Gold units: `units/kunai.gd` (throwable), `units/solar.gd` (infusion). Read both whole first.

## Scope
20 weapons (18 throwables + 2 melee: the Prism Shard sword and the Solar Spear, level 50) and 10 infusions,
unlocked over levels 1–52 (plan.json `level` = the unit's `unlock_level`; use exactly that number). The
Solarpunk Scythe is NOT in this area any more: all scythes are v0.8 exclusive weapons (PLAN 5.2).
The player equips 3 weapons + 1 infusion; an infusion changes every throw, so each infusion must work with
every throwable (test with the kunai and with one odd weapon, e.g. a bomb or boomerang).
**v0.6: every weapon has a 3-layer skill** (Rhythm, Surge, Mastery; see "Skills v0.6" below; the table is
plan.json `units[].skill`). Infusions keep one effect, no skill, no mastery.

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

## Skills v0.6: three layers (gold: units/kunai.gd + checks/kunai.gd; table: plan.json units[].skill)
- **Rhythm**: every N hits or N attacks something small and often (a special throw, a short buff).
- **Surge**: every M hits or M kills a 20–30 s buff (`Skills.add_buff(name, secs, mults, color)`) or one big attack.
- **Mastery**: at `mastery_kills` (200 unless the table says otherwise) lifetime kills a permanent named buff,
  usually + one layer of this weapon gets stronger. Set `mastery_kills`, `mastery_name`, `mastery_text`;
  override `on_mastery()` and call `Skills.add_mastery_buff(mastery_name, mults, color)` there (once; saved
  for good). For "a layer gets stronger" read `Skills.has_mastery(id)` where the layer runs (never store it).
- **Words, exactly**: an *attack* = one use of the weapon, hit or not = `Skills.count(id, "throws")` (throw or
  swing). A *hit* = a robot touched by this item or its children = `"hits"` (the engine adds it BEFORE
  on_hit/on_swing run; one robot touched by a piercing shot = 1 hit each). A *kill* = a robot it scrapped =
  `"kills"` (before on_any_kill). All three reset per Open World run and are kept in Islands.
  `Skills.lifetime_kills(id)` never resets (Mastery only). Player text says "hits", "attacks" or "kills",
  never "throws in a row", "strikes" or "robots" for a count.
- **Texts**: `skill_name` = "<Rhythm name> + <Surge name>" (e.g. "Projectile Control + Ninja");
  `skill_text` = Rhythm then Surge, two short sentences ("Every 5 hits: …. Every 20 hits: …."), ≤ 200
  characters; `mastery_text` = the Mastery only, one short sentence, ≤ 90 characters (the card adds the
  name and the kill count). Purple text stays short: numbers yes, explanations no.
- **Ring**: `skill_progress()` shows the Surge's progress (kunai: hits % 20 / 20); when a Rhythm charges the
  NEXT attack, show the Rhythm instead (1.0 = the next attack is special).
- Buff mult keys (they ADD, see "Rules from review"): attack_speed, damage, move_speed, miss_physical/miss_projectile (sums; old damage_taken <1 = miss chance), projectile_speed, jump (height
  x), homing (> 1 = every projectile chases robots), crit_chance (adds up; a crit is x2), aura_damage +
  aura_radius + aura_every. Buffs are global (every weapon, kept when you switch). Buff names = the layer's
  name exactly as in skill_text (the buff bar shows them). Prefer a buff key over custom code.
- Masteries add ≤ +15% to any one key (the user's three designs excepted); several masteries stack, no caps
  (PLAN 8.1), the engine's attack-speed cap (0.03 s) and 60-projectile cap stay.
- Hooks for layers that live outside the weapon (Lotus flower, Magnetic, Corona) are `mastery_tick(lvl, dt)`
  and `on_mastery_kill(r, by)` (REQUESTS.md: the engine will call them for every mastered weapon, slotted or
  not). Until the engine has them, write them under exactly these names and call them from the check.
- **Melee swipes**: swords and scythes hit every robot in a **120°** arc (`arc_deg = 120`); sword reach 2.4 m.
- **Enemy projectiles** (`r.is_projectile`, e.g. the spitter's bolt): never give them a status, a pull, a
  push or a slow (the engine also refuses statuses on them); a hit on one never counts as a hit (the engine
  skips "hits"; your on_hit must return early: `if h.robot.is_projectile: return`). They can be cut by your
  attacks (PLAN 3.1; engine work).
- **Surge balance**: with the Surge up half of the time, single-target dps (BRIEF dps rule) ≤ 1.4x the item's
  own normal dps. Masteries and the user's three designs are exempt.
- **Several hits at once** (a swing, a pierce, a blast, a fan): `Skills.every` can step over the multiple.
  Test the crossing instead: `floor(n / N) > floor((n - added) / N)` (added = hits this attack).
- **Checks prove every layer**: Rhythm and Surge by `Skills.put(id, key, N-1)` then one real attack/hit/kill,
  assert the effect with numbers (buff mults via `Skills.mult`, area, damage); Mastery by
  `Save.data["kills_total"] = {id: mastery_kills - 1}` and one real kill, then assert `Skills.has_mastery(id)`,
  `Skills.buff_left(name) == INF` and the stronger layer. Clear `skills`, `kills_total`, `mastered`,
  `mastery_buffs` and `lvl.run_buffs` at start and end (see checks/kunai.gd `_clear`). Prove counters too: a
  miss adds an attack and no hit.
- **Performance budget** (PLAN 1.4): Open World render distance 5 ≥ 50 fps at Medium. A skill adds ≤ 12
  projectiles at once, and the whole game keeps ≤ ~60 live projectiles (Skills.MAX_SHOTS). Auras, orbiting
  chakrams/bees, flowers and hollows **reuse their nodes** (build once, move every frame, free at the end):
  never spawn a node, mesh or Fx every frame; Fx at most every 0.25 s per effect. Area checks use
  `Game.level.robots_near(pos, r)` at most every 0.1 s, not every robot every frame. Free everything you add
  under `shots_root` when it ends.

## Skills (v0.6 engine notes, kept)
- (old rule, replaced by "Texts" above: skill_name is now "<Rhythm> + <Surge>").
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
- (REVIEW P9-P13) The ring is `1.0` when the next attack is the Rhythm special (or while a Surge state that
  changes every attack runs), else the **Surge** counter `count % M / M`. Never the Rhythm's fill
  (`throws % N / (N - 1)`). Sunstar, leafrang, mallet and seed bomb all showed the Rhythm fill.
- (REVIEW P9-P13) Every node that looks for robots in `_process` / `_physics_process` (ground areas, lines,
  orbiters, auras) keeps its own `_scan` timer of 0.1 s (or every 6 physics frames) and uses
  `robots_near` around its centre. Caltrops fields, the thorn line and chakram orbiters looped over every
  robot every frame.
- (REVIEW P9-P13) Every loop over robots that pulls, pushes, shoves, slows or chases skips `r.is_projectile`
  (anchor Undertow, coconut splash, gear saw ricochet target, chakram hover pull missed it). Damage alone
  may hit enemy bolts.
- (REVIEW P9-P13) Mastery nodes that live outside the weapon (lotus flower, Magnetic hollow) hide and stop
  themselves while `Skills.has_mastery(id)` is false: with "Weapon Mastery" off the engine stops calling
  `mastery_tick`, and a node left behind kept pulling robots (magnet bola) or stayed on the floor (chakram).
- (REVIEW P9-P13) Mastery key exceptions from the user-approved table (2026-11-30): riverstone jump x1.25,
  chakram projectile speed x1.2 and jump x2.0, kunai Ninja. Everything else stays at ≤ +15% per key.
- (REVIEW P14-P17) **Buffs ADD on the base** (engine 2026-12-02): `Skills.mult(key) = 1 + sum of (m - 1)`, so a buff
  written `{"damage": 1.2}` is +20% and stacks with others by adding (+20% and x2 make x2.2). A buff written x20 is
  +1900% (intended). Write mults as before (1.2 = +20%); texts say "+20%", never "x1.2 on top of".
- (REVIEW P14-P17) **Use the engine buff keys, never a private copy of the same effect**: attack_speed, damage,
  move_speed, projectile_speed, jump, knockback, weapon_size (melee reach; the Thrower applies it to swings, your
  own reach/contact code multiplies by it too), area_size + area_damage (Fx.explode applies them; every OWN blast,
  splash, cloud or burst loop multiplies its radius by `Skills.mult("area_size")` and its damage by
  `Skills.mult("area_damage")`), poison_damage (poison status; own poison ticks multiply by it), splash_duration
  (own lingering areas multiply their life), homing; sums: crit_chance, miss_physical, miss_projectile, bounces,
  shield_bonus. "Less damage taken" does not exist (every hit costs a heart): write miss chance
  (`{"miss_physical": 0.1, "miss_projectile": 0.1}` = "+10% miss chance"), not `damage_taken`. Seen twice: Solar
  Wind doubled reach privately, the comet blast and spore cloud ignored area_size; anchor/coconut/prism texts
  said "damage taken".
- (REVIEW P14-P17) **Mastery auras are permanent without the weapon** (docs/PLAN.md Part 1 section 5): anything a
  Mastery adds that lives outside the throw (aura, ghost, flower, hollow, halo) runs from `mastery_tick` /
  `on_mastery_kill` whatever the loadout (held, slotted or not), and hides when `Skills.has_mastery(id)` is false.
  PLAN: kills by an aura count for the weapon in your hand and its Mastery: the aura's take_hit uses
  `"weapon": Skills.held().id` (own id only when nothing is held). (REVIEW P18-P21: sunstar Halo, beehive Swarm, magnet
  Magnetic credited themselves; fixed. A timed Surge buff aura keeps its own id.)
- (REVIEW P14-P17) **Skill extras never recharge the layer that made them**: shower comets, flock swallows and
  other skill children may count as hits for stats, but the Rhythm crossing that spawned them ignores their hits
  (`p.data["child"]`), or a crowd keeps the special running forever (comet: a 5-comet shower on 5 robots = 25
  hits = the next shower at once).
- (REVIEW P14-P17) Melee items with extra damage outside the swing (contact pricks, trails) block that extra on a
  robot until the next swing could land (`r.age + cooldown`), so swing-spam + extra stays inside the melee dps
  range (solar spear: sprint swings 8.0 + pricks 2.8 = 1.87x, now 1.38x).
- (REVIEW P18-P21) **Checks measure time in GAME time, never in frames**: a projectile kill starts `TimeCtl.hitstop`
  (time_scale 0.06 for 0.045 s REAL time), which under the load of the full area run eats a different number of physics
  frames each run. Before a timed window call `TimeCtl.reset()` and wait `while gt < secs: await c.frames(1); gt +=
  lvl.get_physics_process_delta_time()`. `mastery_tick` runs on real dt: a test that waits frames next to the player may
  find the engine already ran the Mastery on its robots; reset their statuses and metas first. Seen in beehive, magnet_bola
  and thornspear (each passed alone, failed in the full run).
- (REVIEW P18-P21) Balance exception (user design, PLAN C): magnet_bola base damage 0.2 (single target 0.33 dps, under the
  3.5 floor); the pair blasts (BLAST_BASE 2.2 x 1.5) are its damage.
