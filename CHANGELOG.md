# CHANGELOG

A summary of each snapshot. Snapshots (v0.1, v0.2, …) are notes, not releases; full versions (v1, v2, …) are
released on GitHub. The exact changes are in the git history.

## v0.6 — Weapon skills (in progress)
Every weapon got three skill layers in purple text: **Rhythm** (every Nth hit or throw), **Surge** (a timed buff or
big attack) and **Mastery** (a permanent named buff after 200 kills, saved for good, with a switch and a reset in
Settings > Gameplay). A purple ring on each HUD slot shows the charge. New: melee swings (Prism Shard, Solar
Spear), bonus hearts and shield hearts, one sorted buff bar, and the new weapons Lotus Chakram, Coconut, Rust
Wrench, Thistle Caltrops, Paper Swallow, Comet Seed and Solar Spear (damage from your speed). Fixes from the run-6
playtest: Mastery kills survive quitting, the blue screen after a pause-menu restart, lag after many levels
(meshes were never freed), and big fights cost about half as much (far robots update less often).

## v0.5 — Open World biomes, menu and performance (closed 2026-11-30)
A performance update roughly doubled the frame rate on integrated graphics (Open World ~60 fps on Medium):
still pictures instead of live 3D previews, a pre-rendered menu background, frozen world while paused, frame
limits, simulation distance with coarse far terrain, graphics presets, and music as OGG. The game now uses
Direct3D 12 (a Vulkan driver crash on Intel UHD) and glow is off by default (it drew moving bars). Added: dash
and sprint, a compass, new-robot cards, the daily seed, landmarks, buff plants, an Open Ocean biome, first/third
person (F3), the weapon direction line, and Islands biomes Sunglass Dunes, Frostglass Fjord, Sky Reef, Mossy
Foundry, Cherry Forest, Crimson Forest and Urban City with new encounters.

## v0.4 — Open World (2026-11-28)
A second mode: an endless seeded world built in 32 m chunks on worker threads, five blended biomes with their own
sky, music and robots, a render-distance setting, robots spawning around you, 5 hearts that slowly come back,
and an end screen with your time and best run. PLAY opens a picker for Islands (with a biome choice) or Open World.

## v0.3 — Clean cuts (2026-11-28)
Sharp weapons slice robots along the line of the hit into physical halves with glowing cut faces; blunt ones
burst them. A new mesh slicer makes the cuts (~6.6 ms per robot). Poison status added.

## v0.2 — On foot (2026-11-28)
The player walks, jumps and looks with the mouse; islands wake when you step on them, falling costs a heart,
bridges got posts, ropes and rails, robots stop at edges, Z highlights robots, and Creative Mode lets you fly.

## v0.1 — Frame and fixes (2026-11-28)
The window fits the screen, slider bars show, the Satchel and Library list every stat, the Leafrang returns on
the mirrored side, a new icon, a custom mouse cursor with a tail, the Library, LICENSE and README.

## v0.0 — Base game (2026-11-28)
The first playable loop: seeded levels of 2–4 robot platforms, mouse-aim throwing with 3 loadout slots, the
slow-mo switch, Reed Kunai and Solar Infusion, the Sprocket Scout that breaks into scrap, the Verdant Terraces
world, the Satchel, Settings, 54 generated sounds and 9 music loops.
