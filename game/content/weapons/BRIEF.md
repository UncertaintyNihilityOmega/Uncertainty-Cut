# BRIEF: Weapons area (throwables + infusions)

Gold units: `units/kunai.gd` (throwable), `units/solar.gd` (infusion). Read both whole first.

## Scope
18 throwables and 6 infusions, unlocked one or two at a time over levels 1–48 (see plan.json `level`
= the unit's `unlock_level`; use exactly that number). The player equips 3 throwables + 1 infusion; an
infusion changes every throw, so each infusion must work with every throwable (test with the kunai
and with one odd weapon, e.g. a bomb or boomerang, if it exists).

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
  floor ~1.5 m before the aimed point. To land exactly on the aimed point add
  `p.vel.y += 0.5 * p.gravity / Engine.physics_ticks_per_second` in on_throw (see seedbomb).
- (REVIEW P1-P4) Infusion extras that deal damage per hit (chains, bursts, shatters) scale with
  `h.damage` or skip children (`p.data["child"]`), so bees, darts and splits do not multiply them.
  Every child projectile sets `p.data["child"] = true` in its on_throw.
