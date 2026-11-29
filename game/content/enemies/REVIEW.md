# REVIEW (enemies)

## Organizer notes for the next review (2026-11-28)
- [x] boss_harvester: threat 99 instead of 0. Decided: 99 is the rule for bosses; BRIEF.md table updated.
- [x] boss_harvester: phase-2 plates only hide; make them drop as Scrap. Done in review (`_drop_as_scrap`, check now counts plates no longer in `parts`).
- [x] bomber: self-blast 1 heart (BRIEF allows 2). Confirmed: keep 1 (fairer on foot; 2 is only the upper limit).

## REVIEW P1-P4 (2026-11-29, Specialist)
All 9 checks pass (0 FAIL, 0 ENGINE) before and after the fixes. Stats of all 8 units are inside the
balance table (threat ≈ hp/3: brute 2.6/8 hp, shieldbot 2.0/4 hp + shield, stilt 1.8/5, bomber 1.4/2,
spitter 1.6/3 ranged, mite 0.4/1, drone 1.2/2 flying). Windups: melee 0.6-1.2 s, ranged 0.9 s (≥ 0.8).

Fixed directly (serious):
- brute, shieldbot, mite, stilt, bomber, boss_harvester: `attack_player()` hurt the player with no
  reach check, so stepping back during the telegraph never helped. Now `_player_in_reach(0.9)` like
  the base class. Rule added to BRIEF.md.
- drone: the dive always hurt on arrival even if the player had sidestepped (or was above DIVE_UP).
  Now hurts only if the body ends within 1.3 m of the player's eye; a miss gives small sparks.
- spitter: charged and fired at any distance (attack_range 30 was unused); now only within range.
  Cancelling a charge by hitting the nozzle left the nozzle/tank glowing; now reset.
- boss_harvester: phase-2 plates break off as Scrap (Organizer note).

Open items (Writers):
- [x] spitter: SeedBolt is a flying robot and passes through platforms and scenery, so a bolt can hit a player standing behind cover. In SeedBolt.think() cast a ray (layer 1) from the last to the new position each frame and `_vanish()` with sparks on a hit. DONE: SeedBolt now ray-casts (layer 1) last->new position and vanishes with sparks on cover.
- [x] mite: 9 mites at the first station (threat 0.4) each bite for 1 heart; on foot that swarm can take several hearts at once. Raise threat to 0.5 (≈ 7 mites) or give a bite only every other windup (`attack_cooldown` 1.2 -> 1.8); measure `swarm_at_first_station` and keep clear_s < 25. DONE: threat 0.4 -> 0.5 and attack_cooldown 1.2 -> 1.8; swarm_at_first_station still 9 (set by the station budget, not the threat), clear_s 18.6.
- [x] boss_harvester: scouts drop 2.3 m to each side of the hopper; near a platform edge they fall off at once. Before `station.spawn_robot`, ray down (layer 1, 5 m) at `pos` and move the spawn toward the boss until the ray hits the floor. DONE: _spawn_on_floor() rays down 5 m (layer 1) and pulls the spawn toward the boss until it finds floor.
- [x] boss_harvester: the harvest pause (1 s) is the only warning before 2 scouts; add `Audio.play("alarm", ...)` at harvest start in phase 2 so a player on foot looking at the scouts hears the next one coming. DONE: alarm (-4 dB) plays at harvest start in phase 2.
- [x] bomber: a beetle killed next to the player explodes without hurting the player, but one that reaches the player costs a heart; the description says "blows up". Add to the description "Its own fuse hurts you; a shot one only hurts robots." (or make the death blast hurt the player within 1.5 m; pick one and say it). DONE: description now says "Its own fuse hurts you; a shot one only hurts robots."
- [x] stilt: after toppling, `attack_range` 1.5 with the body on the floor; the warning is the same red flash at ankle height, easy to miss. During windup while `toppled`, raise `_upper.position.y` by 0.25 m so the lunge is visible. DONE: raised _upper by 0.25 m during the toppled windup.
- [x] shieldbot, stilt, boss_harvester: replace the copied scrap code with `Robot.break_off()` once the engine adds it (REQUESTS.md). DONE: all three now call Robot.break_off(); copied scrap code removed.
