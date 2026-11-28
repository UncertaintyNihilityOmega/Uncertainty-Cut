# Uncertainty Cut

A free 3D game for Windows about cutting rogue robots down to scrap. You walk across floating solarpunk gardens and
throw blades, boomerangs, mallets, seed bombs and more at the machines that came to wreck them. Levels are made
at random from a seed, so every level is new but the same level is always the same when you retry it. In Open World you walk an endless seeded land of five biomes while
robots close in from all sides. A slow-mo
switch slows time while you throw, items unlock as you go, and robots break into physical pieces you can watch
tumble off the edge. It needs no internet and no account.

**Play it:** the first release (v1) will be a Windows download on the
[Releases page](https://github.com/UncertaintyNihilityOmega/Uncertainty-Cut/releases). Until then, run it from the
source (below).

**From the source:** download the repository, install [Godot 4.6.1](https://godotengine.org/download) and open
`game/project.godot`, then press Play. There is nothing else to install and nothing to build.

> **Written by Claude.** This whole project (the game code, the robots, the items, the worlds, the sounds, the
> tools and these documents) is written by Claude, Anthropic's AI. Claude can make mistakes. If you find one (a
> robot that gets stuck, an item that does not do what its card says, a broken screen), I would be happy if you
> tell me: open an issue with the level number, the item or robot, and what is wrong.

## What is in it

| Part | State |
| --- | --- |
| Islands mode: seeded random levels of 2–4 robot platforms joined by bridges, biome picker | working |
| Throwing with the mouse, 3 loadout slots, slow-mo switch | working |
| Throwables (10) and infusions (4): blades, boomerang, mallet, darts, saw, stone, seed bomb, spear, beehive; sun, frost, storm, vine | working; more in the content track |
| Robots (8) and the Grand Harvester boss every 10 levels | working; more in the content track |
| Worlds: 2 biomes (Verdant Terraces, Mistwood Canopy) and 7 encounters (wave, rush, greenhouse, scrap tower, barrels, boss arena, lift) | working; more in the content track |
| Satchel (inventory) with live 3D previews, full stats, sharp / blunt | v0.1 |
| Library: every robot, item and world in tabs | v0.1 |
| Settings: audio, video, gameplay, key rebinding | working |
| Walking (WASD, jump, mouse look), Creative Mode flying, robot highlight (Z), railed bridges, robots that stay on their island | v0.2 |
| Clean cuts: sharp items slice robots along the last hit; poison | v0.3 |
| Open World: a seeded endless world, 5 blended biomes, landmarks with seed pods, render distance, robots all around you | v0.4–v0.5 |
| Compass strip (robots, next island, landmarks), new-robot cards, dash and sprint, daily seed | v0.5 |
| Windows download | planned for v1 |

The build queue and what is next: `ROADMAP.md`. What changed: `CHANGELOG.md`.

## Controls

| Key | Does |
| --- | --- |
| W A S D | walk |
| E | dash (tap; once more in the air), sprint (hold) |
| Space | jump (fly up in Creative Mode) |
| Shift | fly down (Creative Mode) |
| Mouse | look and aim (the throw goes to the centre of the screen) |
| Left mouse | throw (hold to keep throwing) |
| Q or right mouse | slow-mo switch |
| 1 2 3 or the wheel | switch item |
| Z | neon boxes around every robot, with its distance in metres |
| L | open the Library at the robot you just met |
| Tab | satchel (inventory) |
| Esc | pause and settings |

Every key except the mouse buttons can be changed in Settings > Controls.

## How it works

The game is built in [Godot](https://godotengine.org) 4.6 entirely from code: every robot, item, platform and
sound is made by a script, with no imported models or recordings. Content lives in three areas under
`game/content/`: `weapons` (throwables and infusions), `enemies` (robots and bosses) and `worlds` (biomes and
encounters). Each item, robot or world is one file in its area's `units/` folder; the game finds them by scanning
the folders, so adding one means adding a file. A level is built by `game/levels/level_gen.gd` from the level
number, which is also its seed.

## Run and test

Requirements: Godot 4.6.1 (the path is set in `engine/config.json`). For the tools: Node 18 or newer.

| Command | Does |
| --- | --- |
| open `game/project.godot` in Godot | runs the game |
| `node engine/check.mjs` | headless check of every unit: items hit, robots fight and break, worlds build, levels 1–60 build, three levels are played by an auto-player |
| `node engine/check.mjs --area weapons --unit kunai` | the same for one area or one unit |
| `node engine/shot.mjs` | opens a real window and saves screenshots of every screen into `shots/` |
| `node engine/status.mjs` | one progress line per content area |
| `node engine/sfx.mjs` | regenerates every sound and music loop into `game/sfx/` |
| `powershell -ExecutionPolicy Bypass -File engine/make_launcher.ps1` | makes the `Uncertainty Cut.lnk` shortcut with the game icon |

## Repository

| Path | What |
| --- | --- |
| `game/project.godot`, `game/main.gd` | the Godot project and its entry scene |
| `game/core/` | the engine: registry, settings, save, audio, effects, time control, projectiles, robots, unit base classes |
| `game/levels/` | the level generator, stations and the running level |
| `game/world/` | Open World: seeded terrain, biomes and props (`world_gen.gd`), the running world (`open_world.gd`) |
| `game/player/` | the player on foot and the throwing arm |
| `game/ui/` | every screen: menu, HUD, satchel, library, settings, pause, results |
| `game/content/` | the three content areas (units, checks, briefs, packages, reviews) |
| `game/tools/` | the headless checker, the screenshot tour, the icon maker |
| `game/sfx/` | generated sounds and music |
| `engine/` | Node tools around the project: checker runner, screenshots, sound synth, area kits |
| `ORGANIZER.md`, `ROADMAP.md`, `AGENT-RUN.md`, `PROMPTS.md`, `FACTS.md` | how the project is run and maintained |

## How it is made

The project is written by Claude in short sessions, one step each. Every step passes a headless check before it
counts: every unit loads, every item is thrown at real robots, every robot fights an auto-player and breaks into
scrap, every world builds and is checked for blocked views and missing floors, and whole levels are played to
the end. The first unit of each kind (the "gold unit") is built in full and approved before the others follow it,
and every four packages of an area get a review. All state is in files, so any session can continue from where
the last one stopped. Work is grouped in snapshots (v0.1, v0.2, …) that are notes only; full versions (v1, v2, …)
are released here.

## Licence

Free to use, copy, change, share and sell, with credit: "Uncertainty Cut by UncertaintyNihilityOmega" and a link to
this repository. Content (sounds, music, icon, images, documents and in-game texts) is under CC BY 4.0; code is
under the MIT License. Details: `LICENSE`.
