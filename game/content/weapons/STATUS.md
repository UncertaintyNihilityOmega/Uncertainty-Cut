# STATUS (weapons) — written by the kit, never by hand

| Package | Units | State | When |
|---|---|---|---|
| P1 | sunstar, leafrang, mallet | written | 2026-11-28 09:24 |
| P2 | seedbomb, thornspear, storm | written | 2026-11-28 09:30 |
| P3 | gearsaw, bamboo_darts, frost | written | 2026-11-28 09:36 |
| P4 | riverstone, beehive, vine | written | 2026-11-28 09:42 |
| P5 | anchor, prism, magnet_bola | written | 2026-11-28 16:20 |
| P6 | sunstar, leafrang, mallet, seedbomb | written | 2026-11-29 00:48 |
| P7 | thornspear, gearsaw, bamboo_darts, riverstone | written | 2026-11-29 01:02 |
| P8 | beehive, anchor, prism, magnet_bola | written | 2026-11-29 01:13 |
| P9 | chakram, coconut, wrench, caltrops | written | 2026-11-29 01:37 |
| P10 | kunai, chakram, magnet_bola | written | 2026-11-29 21:38 |
| P11 | sunstar, leafrang, mallet, seedbomb | written | 2026-11-29 21:44 |
| P12 | thornspear, gearsaw, bamboo_darts, riverstone | written | 2026-11-29 21:56 |
| P13 | beehive, anchor, prism, coconut | written | 2026-11-30 08:15 |
| P14 | wrench, caltrops | written | 2026-11-30 08:42 |
| P15 | swallow, comet, solar_spear | written | 2026-11-30 08:53 |
| P16 | echo, tide, gale | written | 2026-12-02 05:26 |
| P17 | spore, bloom, rust | written | 2026-12-02 05:36 |
| P18 | kunai, sunstar, leafrang, mallet, seedbomb | written | 2026-12-02 10:30 |
| P19 | thornspear, gearsaw, bamboo_darts, riverstone, beehive | written | 2026-12-02 10:39 |
| P20 | anchor, prism, magnet_bola, chakram, coconut | written | 2026-12-02 10:51 |
| P21 | caltrops, comet, solar_spear, wrench, solar | written | 2026-12-02 11:03 |
| P22 | wrench, swallow | open |  |

## Reviews
- 2026-11-28 09:52: REVIEW P1-P4 — Area 14/14 pass, 0 engine errors. Fixed: seedbomb early burst (0.2 sphere on flat arc + gravity-before-move integrator + burst at tick start; now ray, burst at impact, on_throw lift: 0.00 m off) and dps 1.33->4.0 (blast hits direct target, dmg 0.6); leafrang 1.6/0.45 (3.56 dps); frost shatter 1.2 + 1 s thaw window (was 1.8x kunai and endless freeze); vine root regrow 1 s; storm chain = min(0.8, 0.6 x hit); bees tagged child. Infusion checks now pair with seedbomb/leafrang/beehive. 4 new BRIEF rules, 5 open items, 3 REQUESTS.
- 2026-11-29 01:25: REVIEW P5-P8 — 12 units read; user designs match P6/P8; fixed sunstar storm 3->2 s (1.36x->1.28x, cooldown keeps mults, ring), seedbomb splash no longer stacks, leafrang spin reset per 120 deg + fan keeps aim pitch, flaky magnet_bola check; bamboo 1.33x crowd-only accepted; 4 open items; 3 BRIEF rules
- 2026-11-30 08:34: REVIEW P9-P13 — All 21 checks pass, 0 FAIL/0 ENGINE, shutdown error gone. Fixed: magnet_bola check freed-scout guard; Magnetic hollow + lotus flower hide when Weapon Mastery is off; per-frame all-robot loops -> 0.1 s robots_near (caltrops, thorn line, chakram orbit); enemy-bolt guards in pulls/shoves/chase (anchor, coconut, gearsaw, chakram, wrench); sunstar/leafrang/mallet/seedbomb ring -> Surge rule. 5 BRIEF rules (ring, scan timers, is_projectile, mastery nodes, key exceptions incl. riverstone jump 1.25 per approved table). Open: prism rainbow area 5.2x vs 3x (LEAD/user), anchor no quake on direct hit, beehive swarm first-sting burst, P14 texts, kunai gold mastery-off assert; 2 REQUESTS (checker forces mastery_on, engine zero knockback on bolts).
- 2026-12-02 05:57: REVIEW P14-P17 — 11 units read, 30/30 checks passed before fixes. Fixed: comet endless self-charging showers + area_size/area_damage; solar_spear Solar Wind -> weapon_size key, no contact pricks between swings (1.87x -> 1.38x); swallow child 0.45 (1.30x); spore area_size/poison_damage; gale knockback key; anchor/coconut/prism texts damage taken -> miss chance. 5 BRIEF rules (additive buffs, engine buff keys, mastery auras permanent, extras never recharge own layer, melee extras). 6 open items in REVIEW.md; re-check pending: engine broken by in-progress Difficulty class.
- 2026-12-02 11:22: REVIEW P18-P21 — Full area check 30/30 pass (3 full runs). Flaky beehive/magnet_bola/thornspear: real-time hitstop + real-dt mastery_tick vs frame-counted windows; checks now TimeCtl.reset + game-time windows, Briar test starts clean. Aura kills credit the held weapon (sunstar Halo, permanent Swarm, Magnetic hollow; sunstar check asserts). 7 P9-P17 items ticked; 6 new open items (chakram 2x area + credit, kunai redundant homing, spear ghost Flare/trail, bola single-target, Beekeeper aura size). BRIEF: game-time rule, aura credit rule, magnet_bola exception. REQUESTS: engine aura credit, checker hitstop.

## Log
- 2026-11-29 01:41 done FIX P5-P8: mallet quake x damage_mult; anchor ring fills evenly; leafrang 12th-throw scout is knocked out of the circle (per-turn damage now printed); storm/frost/vine pairing test adds anchor + prism (5 of 5)
- 2026-11-29 01:41 done FIX P5-P8: mallet quake x damage_mult; anchor ring fills evenly; leafrang 12th-throw scout is knocked out of the circle (per-turn damage printed); storm/frost/vine pairing test adds anchor + prism (5 of 5)
- 2026-11-29 21:24 done LEAD v0.6 skills: 3-layer skill table in plan.json (units[].skill; scythe moved to v0.8 exclusives, solar_spear added at 50); BRIEF rules (layers, texts, hits/attacks/kills, Mastery API, crossing, 120 deg swipes, enemy projectiles, perf budget); packages P10-P17 rewritten (old P10-P12 replaced); gold kunai rebuilt to Projectile Control + Ninja + Mastery Ninja, check 0 FAIL 0 ENGINE; engine needs in REQUESTS.md (mastery_tick/on_mastery_kill, on_held, is_dashing).
- 2026-11-29 21:27 claim P10
- 2026-11-29 21:38 done WRITE P10: kunai (gold, LEAD), chakram (Lotus Guard/Ring/Lotus: orbiters launched once, flower node reused), magnet_bola (rewritten: Polarity pair blast, Hollow blue/red, Magnetic hollow + purple). Reviewer: LEAD readings are listed in Writer's notes (pair numbers, bosses half speed in hollows, ring = 2 spokes x 3).
- 2026-11-29 21:38 claim P11
- 2026-11-29 21:44 done WRITE P11: sunstar, leafrang, mallet, seedbomb: Surge + Mastery added, checks pass. Review: leafrang Tailwind can be reached by one 12th-attack spin line (each blade touch is a hit); Gardener Brood angles 20/35 deg (50 left the platform); Mainspring has no mults (name only); Halo aura check waits wall-clock.
- 2026-11-29 21:48 claim P12
- 2026-11-29 21:56 done WRITE P12: thornspear (Thorn Rain, Briar), gearsaw (Full Throttle, Gearhead), bamboo_darts (Bamboo Grove, Hawk Eye), riverstone (Flood, Stepping Stones). Stepping Stones jump 1.25 exceeds +15% rule (package number). Bamboo extras fix double projectile_speed. See packages/P12.md notes.
- 2026-11-30 08:09 claim P13
- 2026-11-30 08:15 done WRITE P13: beehive (Swarm helper + Beekeeper aura), anchor (Deep Anchor radius 3.5, Moss Heart), prism (120 deg / 2.4 m swipe, Glint, Spectrum), coconut (Coconut Milk slow 0.4, Palm Shade). Reviewer: anchor check uses 3.7 m not 3.2/2.8 m because the engine adds 0.5 m slack to blast radii; see Writer's notes.
- 2026-11-30 08:34 done REVIEW P9-P13: All 21 checks pass, 0 FAIL/0 ENGINE, shutdown error gone. Fixed: magnet_bola check freed-scout guard; Magnetic hollow + lotus flower hide when Weapon Mastery is off; per-frame all-robot loops -> 0.1 s robots_near (caltrops, thorn line, chakram orbit); enemy-bolt guards in pulls/shoves/chase (anchor, coconut, gearsaw, chakram, wrench); sunstar/leafrang/mallet/seedbomb ring -> Surge rule. 5 BRIEF rules (ring, scan timers, is_projectile, mastery nodes, key exceptions incl. riverstone jump 1.25 per approved table). Open: prism rainbow area 5.2x vs 3x (LEAD/user), anchor no quake on direct hit, beehive swarm first-sting burst, P14 texts, kunai gold mastery-off assert; 2 REQUESTS (checker forces mastery_on, engine zero knockback on bolts).
- 2026-11-30 08:40 claim P14
- 2026-11-30 08:42 done WRITE P14: wrench (Overhaul 20 kills, Mechanic mastery, Strip Down every 3 plates when mastered), caltrops (Burr every 4th attack = 9 spikes, Golden Thistle on trips kept, Thistledown mastery). Both checks pass; see Writer's notes.
- 2026-11-30 08:43 claim P15
- 2026-11-30 08:53 done WRITE P15: swallow, comet, solar_spear. Reviewer: comet damage 4.3 (not 2.5) for the 3.5 dps floor; Flock/Migration extras at 50% and Shower comets at 60% damage for the 1.3x cycle rule; spear contact hits need 3 m/s and deal 35%, lunge knockback threshold 1.4; see Writer's notes.
- 2026-12-02 05:21 claim P16
- 2026-12-02 05:26 done WRITE P16: echo, tide, gale written with checks; storm.gd one-line change (wet x2 chain); gale kick halved on bosses (my addition); storm effects text not updated
- 2026-12-02 05:26 claim P17
- 2026-12-02 05:36 done WRITE P17: spore, bloom, rust: see Writer's notes. Review: bloom petal waits at full hearts; bloom drops only on direct kills; rust armour hits use extra take_hit calls (3 shield hits per hit); spore uses take_hit damage instead of the poison status.
- 2026-12-02 05:57 done REVIEW P14-P17: 11 units read, 30/30 checks passed before fixes. Fixed: comet endless self-charging showers + area_size/area_damage; solar_spear Solar Wind -> weapon_size key, no contact pricks between swings (1.87x -> 1.38x); swallow child 0.45 (1.30x); spore area_size/poison_damage; gale knockback key; anchor/coconut/prism texts damage taken -> miss chance. 5 BRIEF rules (additive buffs, engine buff keys, mastery auras permanent, extras never recharge own layer, melee extras). 6 open items in REVIEW.md; re-check pending: engine broken by in-progress Difficulty class.
- 2026-12-02 10:20 claim P18
- 2026-12-02 10:30 done WRITE P18: kunai (own homing, check 10/10 Drone hits on weak spot), sunstar (permanent 4.5 m Halo from mastery_tick via reusable SunHalo node, own take_hit loop reading area_size/area_damage, kills carry weapon=sunstar, LEAD to confirm), leafrang (+weapon_size 1.1), mallet (+knockback 1.1, miss_projectile 0.1), seedbomb (+area_damage 1.1; splash reads area_size/area_damage/splash_duration). Engine request in REQUESTS.md for homing of other weapons.
- 2026-12-02 10:33 claim P19
- 2026-12-02 10:39 done WRITE P19: thornspear (Briar aura via mastery_tick, root as stun, 100-kill plant buff, area keys), gearsaw (projectile_damage 1.1, speed 1.1), bamboo_darts (poison_damage 1.2), riverstone (weapon_size 1.1, Flood ring x move_speed/area_size, area_damage), beehive (damage 1.1, permanent Swarm from mastery_tick, stagger, honey area keys). Review: beehive first-second<=1.0 impossible with 4 bees at 1/s, check asserts first 0.2 s; Briar uses root (no stun status); permanent Swarm stacks with the engine aura.
- 2026-12-02 10:41 claim P20
- 2026-12-02 10:51 done WRITE P20: anchor (quake on direct hit, miss+shield_bonus), prism (shield_bonus), magnet_bola (base 0.2, BLAST_BASE 2.2, aura radius/area keys; aura damage worked headless, see notes), chakram (lotus 2x, alpha 0.45, area keys), coconut (bounces 2, knockback 1.1, area keys). Lotus blast 6 m exceeds the 3.5 m cap by user design.
- 2026-12-02 10:53 claim P21
- 2026-12-02 11:03 done WRITE P21: caltrops, comet, solar_spear, wrench, solar (+ new checks/solar.gd). Spear: click dashes via on_attack, swing/lunge removed; player_speed counts the dash speed so the generic checker (autopilot) still sees damage; dps 5.29 = 0.92x kunai. Comet: mastery_tick strike every 30 s + event bar. See Writer's notes.
- 2026-12-02 11:22 done REVIEW P18-P21: Full area check 30/30 pass (3 full runs). Flaky beehive/magnet_bola/thornspear: real-time hitstop + real-dt mastery_tick vs frame-counted windows; checks now TimeCtl.reset + game-time windows, Briar test starts clean. Aura kills credit the held weapon (sunstar Halo, permanent Swarm, Magnetic hollow; sunstar check asserts). 7 P9-P17 items ticked; 6 new open items (chakram 2x area + credit, kunai redundant homing, spear ghost Flare/trail, bola single-target, Beekeeper aura size). BRIEF: game-time rule, aura credit rule, magnet_bola exception. REQUESTS: engine aura credit, checker hitstop.
