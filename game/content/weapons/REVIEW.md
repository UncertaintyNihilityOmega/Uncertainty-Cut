# REVIEW (weapons)

## Organizer notes for the next review (2026-11-28)
- [x] seedbomb: Writer reports it bursts ~2 m before the aimed floor point; find why (aim math in Thrower is exact for gravity) and fix or explain.
  Cause (measured 1.6–2.3 m short): (1) the 0.2 m hit sphere touches the floor 0.2 m above it, and on the flat arc from the low hand (vy ≈ -3 m/s at 22 m/s) that is ~1.3 m early; (2) the Thrower's formula is exact for continuous motion, but Projectile applies gravity before moving (semi-implicit Euler), so every lobbed throw lands g*dt*t/2 low (~0.07 m, ~0.4 m horizontally); (3) _burst exploded at p.global_position, the start of the tick (~0.37 m back). Fixed in the unit: hit_radius 0 (ray), burst at res.position / h.pos, on_throw lift of 0.5*g*dt. Measured now: 0.00 m off on two floor throws (check asserts < 0.8 m). Engine fix requested in REQUESTS.md.
- [x] storm: only tested with the kunai; test with seedbomb and leafrang.
  storm, frost and vine checks now also throw seedbomb, leafrang and beehive at a scout pair and at the floor: 0 engine errors, scouts hurt in 3/3 for each infusion.

## REVIEW P1-P4 (2026-11-28)
Read: all 12 units and checks in full, BRIEF.md, Writer's notes P1–P4, game/core/projectile.gd, game/player/thrower.gd, robot take_hit/add_status, level robots().
Recomputed (dps = damage / cooldown, kunai 5.77): sunstar 5.88 (1.02x), leafrang 2.18 single pass (was under 3.5), mallet 4.17, seedbomb 1.33 direct (was under 3.5), thornspear 4.84, gearsaw 3.56, bamboo darts 2.5 one dart / 7.5 all three, riverstone 4.0, beehive 4.38 if all bees land. Frost with the kunai: 1.27 / 1.91 / 4.91 per 3-hit cycle = 10.4 dps (1.8x) and an endless freeze (add_status refreshes, kunai 0.26 s < 1.6 s); vine root refreshed the same way (bosses too).
Fixed directly (checks re-run, area 14/14 pass, 0 engine errors):
- seedbomb: early burst (see above); balance: damage 1.0 -> 0.6 and the blast now also hits the robot struck directly -> single target (0.6 + 2.4) / 0.75 = 4.0 dps (0.69x); crowd unchanged. Check rewritten: aim accuracy + huddle.
- leafrang: damage 1.2 -> 1.6, cooldown 0.55 -> 0.45 -> 3.56 dps one pass, 7.1 if both passes land (1.23x).
- frost: SHATTER_DAMAGE 2.0 -> 1.2 and a 1.0 s thaw window after a shatter (meta frost_free_until on the robot) -> kunai cycle ≈ 6.6 dps (1.13x) and robots walk free between freezes. Check: threshold from the unit constant, asserts no refreeze right after the shatter.
- vine: per-hit root only once per root + 1.0 s regrow (meta vine_root_ready); poison still refreshes. Snares unchanged. Also skips p.data "child".
- storm: chain damage = min(0.8, 0.6 x hit damage), so 5 bees or 3 darts no longer chain 0.8 each (bee 0.45 -> 0.27 per jump); kunai unchanged at 0.8.
- beehive: bees also set p.data["child"] = true (shared marker for infusions / a future echo).
- storm, frost, vine checks: pairing test with seedbomb, leafrang, beehive.
Checked and fine: per-projectile state in p.data everywhere (beehive's bee_def is a shared stateless def), storm bolts freed by a level tween (60 -> 60 children), snares capped at 3 and free after 4 s, is_instance_valid + dead checks present, bee count 5 / lifetime 2.5 s within caps.

### Open items (Writers)
- [x] (v0.1, Organizer: replaced by the mirrored straight-out return; the outward flight is now straight) leafrang: an aimed throw at a scout ~15 m away (station local z -2) misses: the curve from 0.3 s drifts ~0.65 m sideways by 14.7 m. Start the bend at 0.42 s (CURVE_FROM) or pre-rotate the throw in on_throw by about -0.04 rad around UP so the path crosses the aim line at ~14 m; add a check with a scout at local z -2.0.
- [x] beehive: hit_radius 0.22 makes the hive burst ~1.5 m short on the floor (same cause as seedbomb). Set hit_radius 0.0, burst at res.position (already passed) and add the on_throw lift `p.vel.y += 0.5 * p.gravity / Engine.physics_ticks_per_second`.
  Fixed: hive hit_radius 0.22 -> 0.0 (ray); it already bursts at res.position. No on_throw lift: Thrower now adds the gravity step itself (REQUESTS), so a lift would overshoot. Check passes (5 bees, 3/3 scouts hurt).
- [x] thornspear: root 1.2 s on every hit with cooldown 0.62 pins a robot forever, bosses too. Keep it on normal robots (it is the item's promise) but use 0.6 s on bosses (r.boss) like vine/frost.
  Fixed: added BOSS_PIN_SECONDS 0.6 (bosses, r.boss); normal robots keep 1.2 s; effects line says so. Check asserts boss 0.60 s / normal 1.20 s.
- [x] bamboo_darts: the check only counts projectiles and fan width; add a test that two scouts standing 1.2 m apart at ~6 m are both hit by one throw. Balance: at 12–15 m only one dart lands on a scout (2.5 dps, under the 3.5 floor); LEAD to decide between spread 4 deg (2 darts land at 10 m) or damage 0.9 / cooldown 0.3 (3.0 one dart, 9.0 all three = 1.56x, needs an exception).
  Fixed: LEAD choice: spread_deg 7 -> 4 (fan 14 -> 8 deg, no exception needed; 2 darts land at 10 m). Check: fan 6-10 deg and new test that one throw hits both of two scouts 1.2 m apart at 6 m (2/2). dps unchanged (2.5 one dart, 7.5 all three).
- [x] sunstar: overlaps the kunai and thornspear on pierce; its own trick is the 0.17 s rhythm. Fine for level 2, but make the description lead with speed ("the fastest throw in the pack") so later piercers read differently.
  Fixed: description now leads with "The fastest throw in the pack" and names the 0.17 s rhythm.
- vine (no action): poison uses the "burn" status, so it glows orange like solar and hides the root green; engine request in REQUESTS.md.

## REVIEW P5-P8 (2026-11-29)
Read: all 12 units of P5-P8 and their checks, packages P5-P8 with Writer's notes, BRIEF "Skills", kunai gold, core/skills.gd, thrower swing/launch, projectile owner_id, robot kill attribution.
Verified: user designs match the package text (leafrang Leaf Dance 3/6/12 from t.facing(), beehive Queen's Brood 6 bees + queen 2x size / 3x dmg / 3x life + 3 m 6 s honey, prism sword reach 2.2 arc 100 dmg 3.0 cd 0.42 + shield heart 1/60 s + Rainbow Edge 6 kills -> x1.73 reach/arc, 2x dmg, charge reset at swing start, magnet_bola Overcharge any-item kills, seedbomb splash 3 m 3 s 25% every 0.5 s). Counters only in Skills; no shared def var changed at runtime (mallet/gearsaw use p.hit_radius, riverstone/bola stretch p.age). Caps fine (max 7 projectiles per throw, statuses <= 2 s, quakes 2.6-3 m, areas 3 m <= 6 s). Kills of bees, brood pods, extra blades, darts, beams, thorn line, ripples, quakes count for the item (owner_id / "weapon" / Fx.source_weapon). Every skill check triggers the skill by a real throw/swing/kill. Prism melee dps 7.14 (1.24x).
Cycle balance (vs the item's normal dps): sunstar 1.36x -> fixed 1.28x; bamboo_darts 1.33x only if all 7 darts land on a crowd, 1.0x single target -> accepted (rule added); beehive 1.09x; prism ~1.14x; magnet_bola ~1.29x with its own kills; the rest add crowd-only damage (1.0x single target).
Fixed directly (area check 17 pass, 0 FAIL, 0 ENGINE):
- sunstar: storm 3 s -> 2 s (1.28x), skill text says 2 s; storm halves the real cooldown (_next_ok) so infusion/buff multipliers are kept; ring full on the 29th throw (was 0.97 before the storm star).
- seedbomb: pollen splashes stacked (4 discs a cooldown apart = +4.8 dps on a rooted robot, total ~8.8 = 2.2x the bomb); now a robot takes pollen at most once per 0.45 s (meta seed_splash_ready), max +1.2 dps. Per-splash numbers unchanged (user design).
- leafrang: the spin reset was every 0.4 s = 360 deg, package says every 120 deg -> SPIN_TIME / SPIN_TURNS / 3; the 3rd/6th throw blades kept only flat speed (aim pitch lost, the facing blade could fly over a robot below the eye) -> they keep the throw's vertical speed.
- magnet_bola check: flaky (one kunai per scout, hp 1.0; a glancing hit left 2 of 3 kills) -> hp 0.3 and up to 3 kunai per scout.

### Open items (Writers)
- [x] mallet: the Overwind quake uses QUAKE_DAMAGE without the shot's infusion multiplier; use QUAKE_DAMAGE * p.damage_mult in _quake (as anchor does). DONE: _quake now uses QUAKE_DAMAGE * p.damage_mult.
- [x] anchor: skill_progress jumps 0 / 0.25 / 0.5 / 1.0; use (throws % CYCLE) / float(CYCLE - 1) like mallet and seedbomb so the ring fills evenly. DONE: skill_progress = (throws % CYCLE) / float(CYCLE - 1), fills evenly.
- [x] leafrang: the 12th-throw check reports the side scout took 4.80 (3 blade hits) although both ends of the line pass it each of the 3 turns; find out why (knockback pushing it out of the circle?) and print hits per turn in the DATA line. DONE: cause: the first blade hits knock the scout 3.9 m out of the circle (2 hits in turn 1, 1 in turn 2, none after); the DATA line now prints damage per turn and the push distance.
- [x] storm, frost, vine: add anchor (lobbed, quake) and prism (one swing, through the melee proxy) to the pairing test; P5 had no infusion pairing test. DONE: pairing test now covers anchor (quake) and prism (swing on a scout 1.5 m in front); 5 of 5 hurt in all three.
- anchor (no action): Undertow lead 0.45 s instead of the package's 0.15 s (6 m/s with knockback friction needs ~0.4 s to close 1.5 m); accepted.
- bamboo_darts (no action): Volley accepted at 7 darts every 4th throw (1.33x only on a crowd right in front; one robot at 12-15 m gets the middle dart only).
- magnet_bola (LEAD, no Writer action): Overcharge fills from kills with ANY item (user design), so a bola kept in slot 2 behind a strong weapon is charged almost every time it is thrown (~3x damage per bola). If that plays too strong, the lever is CHARGE_NEEDED, not the design.

## Organizer notes for the next review (2026-11-30)
- [x] magnet_bola check: checks/magnet_bola.gd:90 `_kill` calls Projectile.chest on a robot that was already freed (SCRIPT ERROR at checker shutdown, after all tests passed). Guard with is_instance_valid.
  Fixed (REVIEW P9-P13): _kill returns before each throw when the scout is already gone; area check has no shutdown error now.
- [x] chakram: Lotus mastery "no explosion off the flower" was checked, but confirm a robot killed INSIDE the flower explodes (6 m, 120% chakram damage) in the check.
  Already proven: the check scraps a scout on the flower and a 99-hp scout 2 m away loses 1.08 (= 1.2 x 0.9), 0.00 off the flower.
- [x] leafrang: one 12th-attack spin line can trigger Tailwind alone (every blade touch is a hit). Decide if that is fine.
  Decided fine (REVIEW P9-P13): Tailwind is speed only (no damage), the line comes every 12th attack and needs a crowd round you to land 30 touches; a reward, not a balance problem.

## REVIEW P9-P13 (2026-11-30)
Read: every unit of P9 (chakram, coconut, wrench, caltrops), P10 (chakram, magnet_bola; kunai is the LEAD's gold), P11 (sunstar, leafrang, mallet, seedbomb), P12 (thornspear, gearsaw, bamboo_darts, riverstone), P13 (beehive, anchor, prism, coconut), the Writer's notes, plan.json skill table (user-approved today), core/skills.gd (mastery_on setting), robot.take_hit, level.robots_near.
Mastery: every unit goes through `on_mastery()` + `Skills.add_mastery_buff` and reads `Skills.has_mastery(id)` where the layer runs; no unit touches Save.data. Texts match the table.
Recomputed (kunai 5.77): chakram 6.0 one robot (1.04x); coconut 2.9/0.8 = 3.63 (0.63x), Bounce cycle 1.17x, Coconut Milk x1.2 damage up half the time = 1.10x (inside the Surge rule; a dps test is not needed, `Skills.mult("damage") == 1.2` is asserted); wrench 3.6; caltrops (0.8 + 2 inner spikes 2.4) / 0.7 = 4.57, spikes capped by the 0.4 s trip gap (≤ 3 dps); magnet_bola 3.67 (pairs and hollows crowd only, user design); gearsaw 3.56, Full Throttle x1.3 half the time = 1.15x; bamboo_darts Grove: 5 darts only on a crowd (8° extras miss one robot at 12 m), 1.33x crowd; thornspear 4.84; riverstone 4.0; beehive Swarm +2 dps to robots within 3 m of you, ~1.25x; prism melee 7.14 (1.24x); anchor 4.5.
Fixed directly (area check 21 pass, 0 FAIL, 0 ENGINE; the shutdown SCRIPT ERROR is gone):
- magnet_bola: the Magnetic hollow kept pulling/hurting at its last spot when "Weapon Mastery" is switched off mid-run (mastery_tick stops); it now hides itself while `Skills.has_mastery` is false. Check: freed-scout guard in `_kill` (line 90).
- chakram: the lotus flower hides itself while the Mastery is off (inner class LotusFlower); orbiters listed every robot every physics frame -> `robots_near` every 6 frames; hover/orbit cuts give enemy bolts no pull/knockback.
- caltrops: each field looped over every robot every frame (up to ~14 fields) -> `robots_near(centre)` every 0.1 s; enemy bolts skipped.
- thornspear: ThornLine looped every robot every frame -> every 0.1 s; enemy bolts skipped.
- coconut: splash shoved enemy bolts -> skipped; a hit on a bolt no longer cracks/splashes.
- anchor: Undertow pulled enemy bolts -> skipped. gearsaw: the ricochet could chase an enemy bolt -> skipped. wrench: on_hit returns on enemy bolts.
- sunstar, leafrang, mallet, seedbomb: the ring showed the Rhythm fill; now 1.0 when the next attack is special (or storm/Mainspring runs), else the Surge counter (BRIEF "Ring").
Rules added to BRIEF (seen 2+ times): Ring formula, 0.1 s scan timers, is_projectile in moving/slowing loops, mastery nodes hide when the Mastery is off, mastery key exceptions (riverstone jump x1.25 is in the user-approved table, kept).
REQUESTS: checker should force the mastery_on setting during checks; optional engine-side zero knockback on enemy bolts (Fx.explode still shoves them).

### Open items (Writers / LEAD)
- [ ] prism (LEAD): Rainbow Edge scales reach AND arc by 1.73, so the area is 1.73^3 = 5.2x, not the table's "3x area". For exactly 3x either reach x1.73 with the arc kept at 120°, or both x1.44 (3.46 m, 173°). User design: confirm with the user before changing RAINBOW_SCALE.
- [x] anchor: a direct robot hit makes no shockwave (on_world_hit returns when the anchor is already spent after the robot hit), while the description says it "shakes the floor under its neighbours". Make on_hit start the quake at the robot's feet (exclude the hit robot, as now) and add a check: anchor hits scout A, scout B 2 m away loses QUAKE_DAMAGE.
  Done in P20 (on_hit starts the quake at the hit robot; check: scout B 2 m away lost 0.96).
- [ ] anchor (no action): with Deep Anchor the quake reaches 4.0 m because robots_near / Fx.explode add 0.5 m slack; nominal 3.5 m is inside the cap. Accepted.
- [x] wrench, caltrops (P14 Writer): skill_name / skill_text are still the old one-layer format; P14 adds Surge + Mastery, follow the new BRIEF Ring rule (wrench and caltrops rings show the Rhythm charge only today).
  Done in P14 (REVIEW P14-P17: layers match the table, rings follow the Ring rule).
- [x] beehive: the 4 Swarm bees all sting at once when a robot first comes in range (their timers wait at 0.1 s), so the first second deals 2.0 instead of 0.5 per 0.25 s; stagger them again on first contact (set `_stings[i] = i * 0.25` when `best == null`) so the DATA line reads ~4.5 in 2.2 s, not 5.5.
  Done in P19 (stagger while no target). The "first second <= 1.0" target was wrong (4 bees x 0.5 every 1 s = 2.0 in any second); the check asserts <= 1.0 in the first 0.2 s and ~4.5 in 2.2 s.
- [ ] kunai check (LEAD, gold): add one assert that with `Settings` mastery_on false `Skills.has_mastery("kunai")` is false and Ninja's buff is not in `Skills.all_buffs()`, so the gold shows Writers how to test the switch.

## REVIEW P14-P17 (2026-12-02)
Read: wrench, caltrops (P14), swallow, comet, solar_spear (P15), echo, tide, gale (P16), spore, bloom, rust (P17), their packages and Writer's notes; core/skills.gd (buffs ADD now, new keys), Thrower.swing, Projectile setup (bounces, projectile_speed), PLAN Part 1 sections 4-5 and Part 2 C. Area check before fixes: 30 pass, 0 FAIL, 0 ENGINE.
Recomputed (kunai 5.77): wrench 3.60, Overhaul +20%/+20% half the time 1.22x; caltrops 1.14 direct (trap item, accepted before); swallow 4.06, Flock on one robot (5 + 4 x 0.5)/6 = 1.33x -> fixed to 1.30x; comet 3.58, shower on one robot ~1.13x over 8 throws, Starfall 1.15x; solar_spear walking 5.3, sprint 8.0 (1.38x) but + contact pricks between swings 2.8 = 1.87x (over 1.8x) -> fixed; infusions: echo 0.9 x 1.5 / 1.1 = 1.23x, rust 1.14x on a corroded robot, gale 1.43x on flyers only, spore 0.85 + 0.8 dps cloud, tide 1.0, bloom 0.9.
Additive buffs: every unit's mults still make sense (all written as 1 + bonus; chakram jump 2.0 = +100%, riverstone 1.25 = +25%; Ninja buff and Ninja mastery share a name so they never double). damage_taken (anchor 0.7 / 0.9, coconut 0.9, prism 0.85) now works as miss chance of both kinds.
Fixed directly:
- comet: shower (child) comets no longer charge the next Meteor Shower (a 5-comet shower on a crowd re-charged itself every throw = endless showers, ~3.4x per robot); the blast and the red ring read `area_size`, the blast damage `area_damage` (engine keys, like Fx.explode).
- solar_spear: Solar Wind is now `{"move_speed": 1.3, "weapon_size": 2.0}` (engine key: the Thrower doubles the swing; contact reach multiplies by weapon_size) instead of a private reach x2; a swing blocks contact pricks on the robots it hit for cooldown + 0.05 s (no prick between swings).
- swallow: CHILD_DAMAGE 0.5 -> 0.45 (Flock on one robot 1.30x).
- spore: cloud radius x `area_size`, tick damage x `poison_damage` (Hawk Eye's +20% poison must reach it). gale: kick x `knockback` key.
- anchor, coconut, prism: player texts said "-X% damage taken" (does not exist any more) -> "+X% miss chance".
Rules added to BRIEF: buffs add; use the engine buff keys (no private copies, own area loops read area_size / area_damage, miss chance not damage taken); Mastery auras permanent without the weapon; skill extras never recharge their own layer; melee extras blocked until the next swing.

### Open items (Writers / LEAD)
- [x] anchor, coconut, prism: replace `{"damage_taken": x}` by `{"miss_physical": 1 - x, "miss_projectile": 1 - x}` (Deep Anchor 0.3, Moss Heart 0.1, Palm Shade 0.1, Spectrum 0.15) and assert `Skills.miss_chance(false)` / `(true)` in the checks instead of `Skills.mult("damage_taken")`. Saved Mastery buffs keep their old mults (both keys work).
  Done in P20 (miss keys; checks assert Skills.miss_chance).
- [x] Own area loops read the engine keys (BRIEF rule): radius x `Skills.mult("area_size")`, damage x `Skills.mult("area_damage")`, lingering life x `Skills.mult("splash_duration")`: caltrops (golden burst, field life), seedbomb (pollen splash), coconut (splash), beehive (honey), chakram (lotus blast), magnet_bola (blasts, hollow), riverstone (Flood), thornspear (rain), solar (burst), wrench (strip radius), solar_spear (sunfire trail life). Needed before the PLAN C Mastery additions (Gardener +10% splash damage, Comet +10% area, Thistledown +20% splash duration).
  Done in P18-P21 for all eleven units (seedbomb P18; beehive, riverstone, thornspear P19; coconut, chakram, magnet_bola P20; caltrops, wrench, solar, solar_spear P21).
- [x] comet: add a check that a shower (child) comet blast at hits 7 leaves `charged` at 0.
  Done in P21 (hits 7 + a child blast = hits 8, charged 0).
- [x] solar_spear (LEAD): Corona ghost kills count for "solar_spear"; PLAN Part 1 section 5 says aura kills count for the weapon in your hand. Decide (Skills.held().id) and say it in the text. Organizer 2026-12-02: decided per PLAN: the weapon in hand; done in P21.
- [x] LEAD: PLAN Part 2 C "Mastery additions" (Sunlit halo, Evergreen, Tick-Tock, Gardener, Briar, Gearhead, Hawk Eye, Stepping Stones, Beekeeper, Moss Heart shield, prism shield, magnet base 0.2, lotus 2x, coconut bounces, Thistledown jump, Paper Dragon, comet strike, spear dash) are not in any package yet; the Rust Wrench rework waits for the v0.8 ally engine. Organizer 2026-12-02: packages P18-P21 written (Paper Dragon waits for the ally engine with the wrench rework); the miss-key, area-key, comet-check, beehive-stagger and anchor-quake items are folded into them.
- [ ] LEAD: infusions have no balance row in BRIEF; echo is +23% dps on every weapon (0.9 x 1.5 / 1.1), gale +43% on flyers. Add a row (suggest 0.85-1.25x single target) or accept.
- caltrops, wrench (no action): P14 layers match the table; rings follow the Ring rule. wrench strip loops lvl.robots() once per throw (not per frame), fine.
- [x] Re-run `node kit/kit.mjs check` (whole area): after my last edits the engine failed to start (Organizer's in-progress core/difficulty.gd: "Identifier Difficulty not declared" in level.gd:367 / save.gd:121, autoloads fail, check hangs). comet, spore and solar_spear (Solar Wind) passed after their fixes; NOT yet re-checked: swallow (CHILD_DAMAGE 0.45), solar_spear (contact blocked cooldown + 0.05 s after a swing: the run-into test must not follow a swing on the same scout within 0.5 s), gale (kick x knockback), anchor/coconut/prism (text only).
  Re-run in REVIEW P18-P21: 30 pass, 0 FAIL, 0 ENGINE.

## REVIEW P18-P21 (2026-12-02)
Read: every unit of P18 (kunai, sunstar, leafrang, mallet, seedbomb), P19 (thornspear, gearsaw, bamboo_darts, riverstone, beehive), P20 (anchor, prism, magnet_bola, chakram, coconut), P21 (caltrops, comet, solar_spear, wrench, solar) with the Writer's notes against PLAN Part 2 v0.6 C; core/skills.gd (tick, held, aura), core/time_ctl.gd, core/projectile.gd (hitstop, homing), tools/check.gd (fresh save per unit; free_level resets TimeCtl). Texts: every mastery_text <= 90, skill_text <= 200, description 60-160.
Area check before fixes: beehive FAIL (permanent Swarm 2.0-3.0 in 2.2 s); on other runs also magnet_bola (hollow 0.44 instead of 0.88) and thornspear (Briar "far stun true"); each passes alone.
Cause: not Save state (the checker starts every unit from a fresh save) but TIME. A kill by a projectile starts `TimeCtl.hitstop(0.045)` in REAL seconds (Engine.time_scale 0.06, physics 240 ticks/s). The checks count PHYSICS FRAMES, so under the load of the full run the hitstop of the test kill just before ate part of the window (debug print: time_scale 0.06 at the start of the beehive window). Thornspear: `mastery_tick` runs on real dt, so while `_target` waited frames next to the player the engine's own Briar scan sometimes stunned the scout before the "far" test.
Fixed directly (area check: 30 pass, 0 FAIL, 0 ENGINE):
- checks/beehive.gd, checks/magnet_bola.gd: `TimeCtl.reset()`, then measure in GAME time (sum of physics delta), not frames; beehive range 4.0-6.0 (4.5 of stings + 1-2 Beekeeper engine-aura pulses of 0.5).
- checks/thornspear.gd: the Briar test starts both robots clean (root, briar_in, briar_next).
- Aura kills count for the weapon in your hand (PLAN Part 1 section 5; decided for the spear by the Organizer): sunstar's Sunlit Halo pulse, the permanent (Mastery) Beekeeper Swarm (the timed Swarm buff still stings for the hive) and magnet_bola's Magnetic hollow now credit `Skills.held().id`. sunstar check: a Halo kill with the kunai in hand counts kunai +1, sunstar +0.
Recomputed (kunai 5.77): solar_spear dash 2.4 x 2.8 x 0.35 = 2.35 per 0.45 s = 5.2 (0.91x; worst case a dash-speed prick every 0.35 s = 6.7, 1.16x, inside melee 0.8-1.6x); magnet_bola 0.2 / 0.6 = 0.33 single target (user design, PLAN "the pair is the point"; exception added to BRIEF); gearsaw, coconut, mallet, leafrang additions are buff keys only; seedbomb Gardener +10% on splash and blast.
Checked and fine: P18-P21 additions match PLAN C (Paper Dragon waits for the ally engine); every new key is asserted in its check; mastery nodes are one reused node each (SunHalo, Swarm, MagneticHollow, SpearGhost, lotus) and hide when the Mastery is off; scans every 0.1 s; enemy bolts skipped in pulls and stuns.

### Open items (Writers / LEAD)
- [ ] chakram (LEAD): PLAN says the lotus gets "2x its explosion area"; P20 doubled the blast RADIUS (3 -> 6 m = 4x area). For 2x area the blast radius is 3 x 1.41 = 4.24 m (the flower stays 6 m), or confirm 6 m with the user.
- [ ] chakram: the lotus blasts carry `"weapon": id`; by PLAN Part 1 section 5 Mastery effects credit the weapon in hand (as sunstar, beehive, magnet_bola, solar_spear now do): use `Skills.held().id` in the lotus take_hit (line ~392) and assert it in the check.
- [ ] kunai (LEAD, gold): the engine homing now locks real robots, aims at weak points and flies straight inside 2.5 m (core/projectile.gd _home_target / weak_point); the kunai's own copy (on_throw "kh", on_tick, _home_target, _aim_point, ~70 lines) is redundant. Drop it and keep the check (10/10 on a Drone's weak spot, bolt untouched).
- [ ] solar_spear: the Corona ghost's contact hits charge Flare and count as spear "hits" while another weapon is held; skip the Flare crossing for ghost hits (BRIEF: skill extras never recharge their layer). The SunTrail is added to `lvl`, not `lvl.shots_root` (BRIEF: free everything under shots_root); its tick damage ignores `area_damage`.
- [ ] magnet_bola (READER/LEAD): with base 0.2 a lone scout takes ~15 bolas (generic DATA: 44 throws, 27.8 s to clear level 3). Playtest whether a one-robot fight feels dead. The Writer could not reproduce "the aura does no damage" headless (it ticks 0.22 per 0.5 s only while walking forward/backward faster than 1 m/s).
- [ ] beehive (LEAD, no Writer action): a mastered Beekeeper has both the engine aura (0.5 / 4 m / 1.5 s) and the permanent Swarm (4 x 0.5 / 3 m / 1 s) = ~2.3 dps around you without the weapon. Allowed (PLAN 8.1, no caps), the largest aura of the area.
