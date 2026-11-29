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
- [ ] magnet_bola check: checks/magnet_bola.gd:90 `_kill` calls Projectile.chest on a robot that was already freed (SCRIPT ERROR at checker shutdown, after all tests passed). Guard with is_instance_valid.
- [ ] chakram: Lotus mastery "no explosion off the flower" was checked, but confirm a robot killed INSIDE the flower explodes (6 m, 120% chakram damage) in the check.
- [ ] leafrang: one 12th-attack spin line can trigger Tailwind alone (every blade touch is a hit). Decide if that is fine.
