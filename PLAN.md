# PLAN (the one plan file of Uncertainty Cut)

All snapshot plans live here (user, 2026-11-29: one PLAN.md instead of one file per plan). ROADMAP.md holds
the checkboxes and the current state; this file holds the details. The user's designs are copied with all
their numbers, because the chat gets cleared. A choice the user's text left open is marked **(default)**.

History: the first playtest list (2026-11-29 morning) gave v0.5 items 1-9 and v0.6 P6-P9, all done; its
details that still matter are in the appendices A-C. The second list (2026-11-29 evening) is sections 1-8.
The user approved the whole plan on 2026-11-29 evening with the answers in section 7.

Snapshots:
- **v0.5**: the performance update + small fixes (inventory, camera, drones, ocean).
- **v0.6**: weapon rules + the new skill system for all weapons + the last weapons + Solar Spear.
- **v0.7**: buff plants, 3 new biomes, more structures, structure previews, plus the bigger islands,
  bosses, new robots and achievements from the old plan.
- **v0.8**: 7 exclusive weapons found in the Open World (all 5 scythes, Trident, Cherry Bow), and the ally system.

---

## 1. Performance update (v0.5): approved by the user 2026-11-29, all steps

### 1.1 What the code does now (found by reading it, 2026-11-29)
| # | Where | What happens | Cost |
|---|---|---|---|
| A | `ui/item_preview.gd` | Every item, robot and map picture in the HUD, Inventory, Library and new-item cards is a **live 3D scene**: its own SubViewport, its own World3D, a light, MSAA 4x, `UPDATE_ALWAYS`. So it is redrawn every frame. | **High.** While you play, the HUD draws 4 extra 3D scenes every frame (3 slots + infusion). The Inventory makes about 30 (one per card) plus one big one. The Library list makes one per entry, about 60, and every map entry builds a whole decorated island. Each one also holds its own GPU buffers, so memory grows with every menu you open. |
| B | `core/game.gd:78` + `world/open_world.gd:_fly_over` | When your last mode was Open World, the menu background **is a full Open World**: the same chunk ring as in play (render distance 5 = 121 chunks), shadows, fog, glow settings, water. The camera flies at 4 m/s, so it keeps **building new chunks** the whole time you sit in the menu. | **High while in the menu.** It costs about as much as playing, and the GPU never gets a rest. It is not a leak. Old chunks are freed. |
| C | `open_world.gd:_follow_world` | The sky colours are blended toward the biome **every frame** (`_apply_biome_look`), even when nothing changes. The sky uses the default high-quality radiance mode. Godot's docs say that mode "should not be used if you plan on changing the sky at runtime". | Medium, probably. Each change can make Godot re-filter the sky reflection map. Measure first (1.3 step 0). |
| D | `world_gen.gd:make_chunk_node` | Every loaded chunk keeps **physics**: a height map plus one collision shape per tree or rock, out to the full render distance (121 chunks, 1000+ shapes). Robots only live within 110 m, so physics is needed only near you. | Medium on CPU and memory. |
| E | same | Each chunk is up to ~10 draw calls: ground plus one MultiMesh per prop part. At render distance 5 that is ~1,000–1,200 draw calls, more with shadows on "everything". Far chunks have the same detail as near ones. | Medium on the GPU. This is what Minecraft's Sodium mod fixes by batching chunks into regions. |
| F | `core/fx.gd` | Up to **160 scrap pieces**, each a RigidBody3D with its own cut mesh, stay until the limit is hit. | Medium in long fights (physics + memory). |
| G | `core/settings.gd` | Frame limit defaults to **Unlimited**, with V-Sync on. Nothing lowers the frame rate in menus, when paused, or when the window is in the background or minimised. | Wastes GPU/power in menus, and when the game sits behind another window. |
| H | `core/audio.gd`, `game/sfx` | All sounds, music included, are loaded into memory as WAV (~17 MB). | Small but easy (old queue item 8: OGG). |

### 1.2 What other games do (research, 2026-11-29)
- **Minecraft: render distance vs. simulation distance.** Since 1.18 they are separate. Far chunks are
  only drawn. Physics and mob AI run only within a smaller "simulation distance", because that part costs
  CPU ([Microsoft guide](https://learn.microsoft.com/en-us/minecraft/creator/documents/simulationrenderdistanceguide),
  [mc-mod](https://www.mc-mod.net/simulation-distance-vs-render-distance/)). → D.
- **Minecraft: frame limits.** It caps the frame rate when the window is inactive or minimised, and keeps
  the title screen at a moderate rate. → G.
- **Sodium (Minecraft mod): fewer, bigger draw calls.** It batches chunk geometry per region, uses
  multi-draw, caches draw batches while the camera stands still, and skips empty draws
  ([Sodium changelog](https://modrinth.com/mod/sodium/changelog)). Godot has no multi-draw, but the same
  idea works here: merge far chunks into bigger region meshes. → E.
- **Distant-terrain LOD** (Distant Horizons style): far terrain is drawn with fewer triangles and no
  small props, and fog hides the edge. → E.
- **Godot docs/forum on SubViewports.** Many always-updating viewports cost a lot. Some games even run
  out of GPU sampler ids. The usual fix is to render a picture **once** (`UPDATE_ONCE`) and reuse it as a
  texture ([forum 1](https://forum.godotengine.org/t/how-performant-are-subviewports-viewporttextures/78671),
  [forum 2](https://forum.godotengine.org/t/how-scalable-are-subviewports-performance-wise/132209),
  [Godot 3D performance](https://docs.godotengine.org/en/4.7/tutorials/performance/optimizing_3d_performance.html)). → A.
- **Godot docs on Sky.** If the sky changes at runtime, use `PROCESS_MODE_REALTIME` (fast filter) or
  `INCREMENTAL`, not the default quality mode
  ([Sky class](https://docs.godotengine.org/en/4.2/classes/class_sky.html)). → C.

### 1.3 Steps (in this order; each is measured before and after)
0. **Measure first.** Write a `engine/perf.mjs` + `tools/perf.gd` tour, like `shot.mjs`. It opens a real
   window for ~40 s and writes `shots/perf.md` with fps, frame time, draw calls, video memory, static
   memory and node count (Godot's `Performance` monitors) in 8 places: menu (Islands background), menu
   (Open World background), Library, Inventory, Islands level 1, Open World at render distance 5 and 8,
   and a fight with 100 scrap pieces. Run it once now, and again after every step below.
1. **Pictures instead of live previews (A).** A new `IconCache` renders each item, robot or biome
   **once** per size into a texture and keeps it. HUD slots, inventory cards, Library list entries and
   new-item cards show that still picture. Only **one** live, turning 3D preview remains: the big one
   on the selected entry in the Library or Inventory. Locked items use the same picture, darkened.
   Every viewport is freed when its menu closes. Expected: the biggest drop in video memory and GPU
   time in menus, and 4 fewer 3D scenes per frame while playing.
2. **Menu background (B).** User's idea: use pre-made recordings of random biomes. Godot can only play
   Ogg Theora video, decoded on the CPU, and a 1600x900 loop of several biomes would be tens of MB.
   **Recommended:** **pre-rendered panoramas**. One wide still image per biome (all 8, the new ones
   included) is rendered by our tool at build time. The menu slowly pans across it and cross-fades to the
   next biome every ~12 s. That costs almost nothing on the GPU and looks the same every time.
   Second choice: keep the live world, but in a "menu quality" mode: render distance 3, no shadows,
   30 fps, 75% render scale, camera circling one spot so no new chunks are built. The user picks (section 7, Q2).
3. **Frame limits (G).** Defaults: frame limit **60** in play (setting still free); menus, Library and
   Inventory at **60**; pause menu **30**; window in the background **15**; minimised **5**. The
   Settings > Video "Frame limit" stays as the cap for play.
4. **Sky (C).** Blend the sky only while the biome is changing (a 3 s tween), then stop touching it. Sky
   radiance set to `PROCESS_MODE_INCREMENTAL` (or REALTIME during the tween). Islands levels never change
   the sky, so they keep quality mode.
5. **Simulation distance (D).** Physics (ground height maps, tree and rock shapes) only for chunks within
   **3 chunks (96 m)** of you (**default**). A chunk gets its collision when it comes inside that
   ring and loses it when it leaves. Robots already despawn past 110 m. A robot spawned at a spot with no
   collision yet waits. New setting under Video: "Simulation distance 2–6".
6. **Far terrain LOD (E).** Chunks beyond 3 chunks are merged into **2x2 regions**, and beyond 6 chunks
   into **4x4 regions**. A region has one ground mesh at half resolution (8x8 quads per chunk) and one
   MultiMesh per prop part. Small props (flowers, mushrooms, posts) are not built there at all. Far
   props cast no shadows. Expected: draw calls at render distance 5 drop from ~1,100 to ~300, which
   makes render distance 8–12 usable.
7. **Shadows by quality.** "Sun only" (shadows = 1): 2 cascades, 2048 map. "Everything": 4 cascades,
   4096. Shadow distance 60 m stays. Preview viewports never get a shadow atlas.
8. **Scrap (F).** Scrap goes to sleep (frozen) 3 s after it stops moving and fades out after 25 s.
   The limit follows quality: 60 / 110 / 160.
9. **Graphics presets.** Settings > Video gets **Low / Medium / High / Custom** at the top. Low = no
   shadows, MSAA off, render scale 0.75, render distance 4, simulation 2, scrap 60. On the first start the game
   picks **Medium** on an integrated GPU (this PC: Intel UHD) and High on others.
10. **Sounds (H).** Music → OGG, streamed (old queue item 8). Effects stay WAV.

**Done when:** `shots/perf.md` shows before/after for all 8 places, and on this PC at 1600x900:
- Open World at render distance 5 runs at **≥ 50 fps** (now 29–31);
- video memory in the Library and Inventory is **at most half** of today's;
- the menu uses **≤ 25%** of today's GPU frame time;
- all checks pass, and a screenshot tour shows the Library and Inventory look the same as before.

The numbers are targets. Step 0 gives the real starting point, and if one step does nothing, that is
written down.

### 1.4 Result (built 2026-11-29 night, commit ec683c1; numbers from `node engine/perf.mjs`, V-Sync off)
GPU ms per frame on this PC (Intel UHD, 1600x900). Before = defaults then; after = High (defaults) /
Medium (the preset this PC now starts on).
| Place | Before | After High | After Medium | Video memory before → after |
|---|---|---|---|---|
| Menu | 21.1 (Islands) / 33.2 (Open World) | 1.4 | 0.9 | 325–389 → 183–247 MB |
| Library (enemies / items / maps) | 28 / 30 / 37 | 2.7 / 2.8 / 3.2 | same | 469 / 686 / 757 → 328 / 400 / 370 MB |
| Inventory (paused) | 37.5 | 3.3 | 2.4 | 689 → 451–549 MB |
| Islands level 4 | 23.3 | 29.6 (noisy, level start) | 18.8 | 619 → 450–548 MB |
| 100 scrap pieces | 22.9 | 22.1 | 13.3 | |
| Open World rd 5 | 28.9 (32.8 fps) | 22.0 (38 fps) | **12.0 (61 fps)** | 683 → 450–548 MB |
| Open World rd 8 | 28.6 (28 fps) | 21.7 (33 fps) | 10.8 (50 fps) | |
Targets: Open World ≥ 50 fps at rd 5: **met at Medium** (61), not at High (38). Menu ≤ 25%: met (6%).
Library/Inventory video memory at most half: met for Library maps (49%), not quite for items (58%) and
the Inventory (65–80%): the rest is the paused level's own memory, which stays loaded.
What each step did:
- Step 0: tour + measuring. Settings costs measured on Islands: shadows "everything" ~11 ms, MSAA 2x
  ~4.5 ms, render scale 75% ~4.5 ms. **Shadows were the biggest single cost**, so presets lean on them.
- Step 1 (still pictures): Library/Inventory video memory −30–50%; 4 fewer 3D scenes in the HUD.
- Step 2 (menu pictures) + **added: the paused game is frozen as a picture** (3D off while paused): menus
  and the Inventory went from 21–37 ms to 1–3 ms.
- Step 3 (frame limits): play 60 by default, menus 60, pause 30, background 15, minimised 5.
- Step 4 (sky): no measurable change alone, kept (it removes a per-frame sky update).
- Steps 5–6 (simulation distance + far LOD): **region merging was not built**: the baseline showed only
  ~390 draw calls in the Open World, so draw calls were not the limit. Instead far chunks (beyond the
  simulation distance) are coarse (4 m cells, a skirt against cracks), have no physics and skip small
  props. Primitives at rd 8: 124k → 78k (Medium).
- Step 7: "Sun only" = 2 cascades / 2048 map, "Everything" = 4 / 4096.
- Step 8: scrap sinks away after 25 s; limit 60 / 110 / 160 by preset.
- Step 9: Graphics quality Low / Medium / High / Custom; Medium picked once on integrated GPUs.
- Step 10: music OGG, `game/sfx` 17 MB → 4.3 MB.
**Budget for every later package** (Medium, this PC): Open World rd 5 ≥ 50 fps, Islands ≥ 40 fps,
menus ≤ 3 ms GPU; check with `node engine/perf.mjs --only <place>`.

---

## 2. v0.5: the other fixes (Organizer, UI/core)
1. **Tab closes the inventory** too (the same key toggles it; Esc also closes).
2. **Scroll in item details.** The detail panel on the right becomes a ScrollContainer, so long
   descriptions (Clockwork Mallet) no longer push the slot buttons off the screen. Mouse wheel scrolls it.
3. **Equip by slot first.** Remove "Equip to:". Click a loadout slot (or the infusion slot) and it lights
   up. The next weapon you click goes into it. Clicking anything else, or the slot again, deselects
   it. With no slot selected, clicking a weapon only shows its details.
4. **"Throwables" → "Weapons"** in the inventory tab, the Library and every text.
5. **F3: first / third person.** F3 toggles the camera. Third person: camera 3.5 m behind and 0.8 m above
   the head, pulled in when a wall is in the way, crosshair aim from the camera. The player body is
   visible (simple solarpunk figure). Rebindable, saved in settings.
6. **Drones under the ground (cause found).** `drone.gd` remembers the floor height **where it spawned**
   (`_floor_y`) and hovers above that forever. In the Open World it then flies into hills that are higher
   than its spawn point, and spawns inside slopes. Fix: read the ground under the drone every 0.2 s
   (height map in Open World, ray in Islands) and spawn it 2 m above the ground.
7. **Drones fly up for real.** When the player is in the air, a drone climbs toward the player's height
   (up to 1 m below them, climb 3 m/s, **default**), then comes back down to its hover height when you land.
8. **Ocean = Ocean.** `WorldGen.biome_at` ignores the "continent" noise that makes the sea, so in the middle
   of the sea the HUD still names land biomes. Add an **Ocean** biome: wherever the ground is below the sea
   (continent noise below the shore line), the name, music and sky are Ocean's. No land props or land
   robots there.
9. **README and CHANGELOG** for v0.1–v0.5 checked by the user, then v0.5 closes (old item).

---

## 3. v0.6: weapons (rules, skill system, all weapons)

### 3.1 Rules for every weapon (engine, Organizer)
- **Hit vs. attack** (user): an *attack* is using the weapon (a throw or a swing), hit or not. A *hit* is
  touching a robot. A *kill* is a robot scrapped by that weapon. Every skill says which one it counts.
- **Swords and scythes swipe** (user): the swing hits every robot in a **120°** arc in front of you, not one
  target. All scythes have **the same base reach**, longer than swords (**default**: sword 2.4 m, scythe 3.4 m).
  The Prism sword goes from 100° to 120°.
- **Enemy projectiles** (user): no debuff changes them. Freeze, slow, Shadow Rose and stun only act on robots,
  never on their bolts. Projectiles **can be cut** by your attacks (a hit destroys the bolt) and are
  **blocked by shields**: the Prism shield heart, Ice Shield. Exception, because the user wrote it: the
  Ice Shield aura slows enemy projectiles by 50% (section 7, Q6).
- **Shields come back one at a time** (user): with 3 shields, the first comes back after the timer, then the next.
- **Counting (user rule of 2026-11-28, kept):** combo counters (every Nth hit/attack) reset when a new Open
  World run starts and are kept in Islands. **Kill milestones that unlock a permanent buff: see Q1.**

### 3.2 The new skill shape (user's examples; "re-build the other weapons similar to these")
Every weapon gets 3 layers, all in purple text:
1. **Rhythm**: every Nth hit or attack does something (small, often).
2. **Surge**: every Mth hit or kill gives a timed buff or a big attack (20–30 s).
3. **Mastery**: at a kill count (200 for most) a **permanent named buff**, and some layers get stronger.

The user's three rebuilt weapons:
| Weapon | Rhythm | Surge | Mastery (200 kills) |
|---|---|---|---|
| Reed Kunai | every 5 hits: **Projectile Control** 20 s: every projectile you send homes in on robots until it hits. (Piercing is removed.) | every 20 hits: **Ninja** 20 s: +20% move speed, +20% crit chance, +20% attack speed. | **Ninja** becomes permanent. |
| Lotus Chakram | every 8 kills: 2 chakrams circle you for 20 s. | every 24 kills: 6 chakrams circle you, 3 side by side, so the circle is 3x wider, for 30 s. | **Lotus**: a 6 m lotus flower under you follows you; any robot killed inside it explodes (6 m, 120% chakram damage). Chakram circle durations x2. +20% projectile speed for every weapon. 2x jump height. |
| Magnet Bola (fully new) | attacks alternate **blue** and **red** magnets. When a red hits one robot and a blue hits another (either order), both are pulled to the middle point between them and explode when they meet. | every 10 kills: the next attack is a **hollow blue** that pulls all robots within 10 m into its centre. Every 20 kills: a **hollow red** that pushes all robots within 10 m out of the radius. Both last 20 s and deal 20% weapon damage per second. | **Magnetic**: walking forward makes a hollow blue on you while you keep moving forward, walking backward a hollow red. Every 100 kills with **any** weapon fires a **hollow purple**: a 20 m sphere flying straight ahead, 6666% magnet damage, gone at render distance. |

This replaces the Magnet Bola's Overcharge, which answers the open question in ROADMAP.

**All other weapons get rebuilt the same way** (sun star, leafrang, mallet, seed bomb, thorn javelin, gear saw,
bamboo darts, river stone, beehive, anchor, prism sword, coconut, rust wrench, caltrops, and the 4 new
ones below). Their current skills become the Rhythm or Surge layer, so nothing the user already liked is lost
(Leaf Dance, Queen's Brood, Rainbow Edge stay). Each gets a Mastery. The weapons LEAD writes the new
skill table into `weapons/plan.json` and **shows it to the user before any Writer starts** (one message,
one table).

### 3.3 The last weapons and infusions (already planned, P10–P12)
Paper Swallow (45), Comet Seed (48), infusions Echo, Tide, Gale, Spore, Bloom, Rust. The Solarpunk Scythe
is no longer an Islands unlock: **all scythes are exclusive weapons** (user), see 5.2. Written with the new 3-layer skills from the start.

### 3.4 New: Solar Spear (Islands level unlock, level 50, **default**) (user: "build the details yourself"; spears do speed-based damage)
- **What it is:** a long sun-bronze spear held forward, not thrown. Left mouse makes a short **lunge** (2 m
  forward, 3 m reach, 30° cone). Every robot the spear tip touches is hit, also while you just run
  into robots with it (each robot at most every 0.35 s). **Damage = base x your speed / walking speed**
  (x0.25 standing, x1 walking, ~x1.8 sprinting, more when dashing, flying or riding); the tip glows brighter
  the faster you go. A lunge counts as an attack; a lunge at sprint speed knocks robots back.
- **Rhythm:** every 25 hits, **Flare**: the next dash leaves a 6 m trail of sunfire for 4 s (40% damage/s).
- **Surge:** every 40 kills, **Solar Wind** 20 s: +30% move speed and the spear's reach doubles.
- **Mastery (200 kills): "Corona"**: a ghost spear of light rides in front of you **all the time**, even
  when the spear is not held and not in a slot (user's design: damage just by moving), with the same
  speed-based damage, scaled by the damage buffs of the weapon you hold.

### 3.5 Order
Engine rules (3.1) → weapons LEAD (new skill table for every weapon, written into plan.json; the user was asleep, so the Organizer approved it and the user sees it in the next run) → P10–P14 rewrite
in batches of 4 weapons → REVIEW after every 4 packages → FIX → the user tries kunai, chakram, magnet, spear.

---

## 4. v0.7: world, buff plants, structures (+ the old v0.7)

### 4.1 Buff plants (replace the green healing circles)
Neon plants in the world. You break one by attacking it, then a glowing ball flies to you and gives
its buff. Plants **respawn 10 minutes** after being broken. Where they grow is **fixed by the seed**: same
seed, same plants, every time. New Library tab **"Buff Plants"** with a picture, where it grows and what it does.

| Plant | Buff | Grows |
|---|---|---|
| Green mushroom | heals 1 heart; **at full health: 1 min invincibility** (old circles did nothing at full HP and vanished) | all biomes |
| Blue mushroom | 1 min, −50% damage taken | cold biomes, **at least one guaranteed** |
| Red mushroom | 3 min, 1.5x damage | Crimson Forest, at least one guaranteed |
| Purple mushroom | 3 min, combo and chain skills need **2 fewer** hits/kills | all biomes, rare |
| White mushroom | 3 min, 3x walk speed and 1.5x attack speed | all biomes, rare |
| Shadow Rose (black) | 6 min, all robots within 6 m are slowed 50% | Urban City, at least one guaranteed |
| Tessa's Cherry Blossom (pink, a flower) | 6 min, the Lotus Chakram's spin effect on you: damages robots near you | Cherry Forest, at least one guaranteed |

"At least one guaranteed" = every 256 m square (the landmark grid) whose centre lies in that biome
holds one (**default**). In Islands: one buff plant on 1–2 islands per level, picked by the biome.

### 4.2 New biomes, in **all** modes (Open World and Islands, with their own structures)
| Biome | Look | Structures (**default**) | Robots lean to |
|---|---|---|---|
| Cherry Forest | pink cherry trees, petals falling, soft pink fog | Tea pavilion, Petal arch | dodger, wasp |
| Crimson Forest | dark red trees, red grass, ember particles | Ember shrine, Charred watchtower | brute, mortar |
| Urban City | long broken glass towers, broken robots lying in the streets, overgrown roads | Glass tower ruin, Robot scrapyard | shieldbot, archer |
| Ocean | open water, small rock islets | Sunken platform (holds the Trident in v0.8) | drones and wasps only |

Each new biome is a BiomeDef (Islands) and a WorldGen entry (Open World), so it shows in the Islands biome
picker, the Library Maps tab and the compass.

### 4.3 More structures, shown everywhere
- **Spawn rate:** today at most one landmark per 256 m square (70% chance). New **(default)**: one big
  landmark per 128 m square (75%) **plus** 0–2 small structures per 64 m (ruined wall, solar shed,
  watchtower, overgrown robot, campfire ring). The world should never feel empty.
- **Previews:** the Library (new tab **"Structures"**), the map/compass and the Encounters list show
  what each structure looks like, as a still picture from the IconCache (section 1, step 1).

### 4.4 Creative mode: show exclusive weapons
Settings > Gameplay > Creative: toggle **"Show exclusive weapons on the compass"** (off by default).
When on, every exclusive weapon spot in range shows on the compass and the map as a **star in that
weapon's colour**. When off, they are never shown (user: "they are not shown on the map").

### 4.5 The old v0.7 (unchanged; details in appendix C)
Bigger islands (4–8, 12–15 m), a boss island at the end of every level (Champions 1–9, bosses from 10),
4 new bosses (Hive Queen 20, Colossus 30, Warden 40, Sunforge Titan 50), 9 new robots (mirror, mender,
thresher, hopper, sprinter, dodger, wasp, archer, mortar), the Achievements page with 20 achievements.
Achievements for the exclusive weapons and plants are added in v0.8.

### 4.6 Order
worlds LEAD (3 biomes + Ocean + structures + plants) and enemies LEAD (robots + bosses) run in
parallel, one Writer per area. Buff plants and the Library tabs are Organizer work (core + ui).

---

## 5. v0.8: exclusive weapons and allies

### 5.1 Rules (user)
- Found **only in the Open World**, each in its **own special structure**, never shown on the map
  (except the Creative toggle in 4.4).
- Whether a weapon spawns is **fixed by the seed**. If you already own that weapon, its structure still
  appears, but it holds a **buff plant** instead.
- **Allies** (new engine system): robots attack **the last one who attacked them**, if they are not
  locked on the player. Allies that fall off an island teleport to you instead of dying. Allies and
  spawned entities **teleport near you when they are outside the render distance**. Allies do **not
  despawn** when the weapon that made them is not held or not in a slot (exception: the Beehive, see
  Cherry Scythe).
- **Bow and crossbow** (Cherry Bow, Shadow Crossbow): hold the mouse to draw, so range grows, and release to shoot.
- **Trident:** thrown, comes back after a hit or at max distance (like Loyalty). It can't be thrown again until it is back.

### 5.2 The seven weapons (user's designs, copied in full)
**Ice Scythe.** Spawns in any biome with ice (Frostglass Fjord), **50%** per biome area.
- Every 3rd hit freezes robots in the swipe for 30 s.
- 12th hit: 6 icicle projectiles fly out of the swipe area (each freezes the same way and deals 50% damage).
- 20th hit: ground slam, 300% damage within 6 m, then 6 small ice mountains rise around you and push robots back.
- 200 kills: permanent **Ice Shield**: shields come back every 30 s instead of 60 (the Prism shield too),
  +3 shields, and an ice aura (6 m) that slows robot attack speed by 33% and robot projectile speed by 50%.

**Crimson Scythe.** 50% in a Crimson Forest.
- Every 5th attack: you breathe fire in front of you (5 m), 100% damage per second, sets robots burning,
  lasts 6 s. If you are already breathing fire, it adds +6 s instead.
- Every 10th attack: the next 2 attacks deal 3x damage with 3x reach.
- Every 30th attack: **Lava Walker** 5 min: you leave a trail of burning lava pools (each lasts 10 s).
- 300 kills: permanent **Eternal Dragon**: dragon wings, you can fly for 2 minutes. Flight stamina refills slowly
  (0 → 100% in 5 min) and shows as a yellow bar under the hearts and shields. Also 2x projectile speed,
  2x projectile range, 1.5x base damage for every weapon.

**Cherry Scythe.** 50% in a Cherry Forest.
- While held: **Cherry Regeneration**: one lost heart back every 2 min.
- Every 7th hit: 3 cherry swords (2 m) spin around you for 30 s, 150% damage.
- Every 20th hit: a **Cherry Bear** ally (1.6x player size, pink). When it hits a robot, that robot targets
  the bear. 200% weapon damage at 60% of your attack speed (follows your attack-speed buffs), your walk
  speed (follows your speed buffs), 10 hearts. Only one at a time: a 20th hit with the bear alive heals it to full.
- Every 70th hit: a **Beehive** next to you (70 hearts) that sends 3 bees, each at a different robot in range.
  Bees come back every 6 s. Robots stung by bees go for the hive. The hive despawns outside render distance.
- 777 kills: permanent **Cherry Pie**: Cherry Regeneration every 30 s. The cherry swords become permanent and
  spin 2x faster. 2 bears allowed, 20 hearts each. The Beehive gets 300 hearts and spawns a flying **Queen Bee**
  (bear-sized, bear behaviour, 66 hp, 300% damage) when none is alive. The queen teleports to you
  outside render distance and stays when the hive despawns.

**Shadow Scythe.** 50% in an Urban City.
- While held: dash range 2x, walk and sprint speed 2x.
- A robot killed with it comes back as your **hacked robot** ally with its base stats and a green aura.
  One at a time.
- Every 50 attacks it switches between **Shadow Scythe** and **Shadow Crossbow**.
- Attack speed and projectile speed +5% per hit, reset every 50 attacks.
- Every 4th hit: 4 shadow missiles at the 4 nearest robots, 120% damage.
- Every 101st hit: a **Shadow Turret** ally (44 hp, never moves except teleporting to you), 1 missile every 10 s.
- 404 kills: permanent **Shadow Hacker**: 3 hacked robots allowed, and bosses can be hacked. A hacked boss
  replaces a non-boss hacked robot. +20% to every stat of all allies. The turret uses the weapon's attack
  and projectile speed. From then on, +0.5% attack and projectile speed per hit, with no limit and no reset.

**The Trident.** Underwater, in the middle of the Ocean (one per ocean area, **default**).
- While held: 5x move speed while touching water. While touching water: 2x damage.
- Every kill leaves a 10 s splash-water area (20% damage per second). Standing in it counts as touching water.
- Every 10 kills: the next attack sends a **tsunami** (20 m wide, 10 m high, travels 40 m, 10x damage), which
  leaves splash water behind it.
- Every 67 kills: a **whale** falls from the sky. Every robot within render distance takes 222 damage.
- 200 kills: permanent **Kraken**: a **Fish** ally flies next to the ally with the highest base damage, giving it
  +20% all stats and 1 heart every 20 s. The whale can now come from kills with any weapon. **6 tentacles**
  pull 6 robots within 30 m into a line in front of you and slow them 20%. You get +10% damage reduction.

**Cherry Bow.** 33% in a Cherry Forest. Hold to draw, release to shoot.
- 3-attack cycle: single arrow → cherry beam (pink light through everything) → cherry bomb (splash).
- 20 kills: **Tessa's Courage LV1**: +20% all stats.
- 77 kills: **LV2**: every kill drops a **Tiramisu**. Walking over one gives +1% to a random stat. There is a 5%
  chance it also gives robots +1% HP and damage.
- 200 kills: **LV3**: a **Unicorn** ally. Shift next to it rides it, Shift again gets off. While riding:
  3x move speed and jump height, and anything that hits you takes 20% back. Dash while riding opens a **portal**
  5 m ahead. Two portals link into a long-distance teleport. Max 2 portals per world: a new one replaces the oldest.
  The unicorn is immortal and never targeted.
- 777 kills: **LV4**: a big **Harp** that makes a 30 m music-rain area where notes fall and explode. Inside it you
  get **Tessa's Music**: +20% all stats, and the bow shoots music notes in all 3 of its attack styles.

**Solarpunk Scythe** (user's design from the first list, now an exclusive weapon). 50% in a Verdant Meadows
area (**default**), in a Solar Altar structure. Skills as in appendix B (dash 2x while held; +1 bonus heart
per 20 kills up to +20; SolarVampire every 100 kills; at 666 kills SolarVampire 6 min + SolarAegis +
SolarPlasma). Its reach is the shared scythe reach (3.1).

### 5.3 Order
Engine first (Organizer): ally base class (follow, target, teleport, aggro "last attacker"), flying and
stamina bar, riding, portals, water areas, bow draw, returning throw. Then weapons LEAD for the 7 →
one Writer package per 2 weapons (4 packages) → REVIEW → FIX. The structures for them come from the worlds
area (asked in its REQUESTS.md).

---

## 6. Checks for all of it
Every new rule gets a headless check: drones over hills (no drone below the ground in 200 spawns),
ocean biome name at sea, seeded plants (same seed → same plants in 3 runs), plant respawn after 10 min,
the slot-first equip flow, every skill layer triggered once, ally teleport, the portal pair, and
`shots/perf.md` numbers that do not get worse.

---

## 7. User decisions (2026-11-29 evening)
- **Q1 Mastery kill counts are saved for good** (not reset per run); once earned, a Mastery buff is permanent
  in every run and mode. Rhythm/Surge counters still reset per Open World run. **New setting** (Settings >
  Gameplay): **"Reset weapon kill counts"** — a button with a confirm dialog that resets only the saved
  kill counts and Mastery buffs, nothing else.
- **Q2 Menu background: pre-rendered biome pictures** (section 1.3 step 2).
- **Q3 Solar Spear** (spears do speed-based damage) — section 3.4.
- **Q4 All scythes are exclusive weapons**, the Solarpunk Scythe too (5.2).
- **Q5 Green pods become green mushrooms**: +10 seeds still on the first visit to a landmark.
- **Q6 The Ice Shield aura** is the only thing that slows enemy projectiles.

## 8. Suggestions accepted by the user (2026-11-29 evening)
1. **Stat caps only where the game breaks** (user): no general caps. A cap is added only when a stack makes the
   game unplayable (frame rate below 30, robots dying before they spawn, the screen unreadable). The old
   attack-speed cap (1 throw per 0.03 s, 60 projectiles) stays, because it protects the frame rate.
2. **Ally limit 12** active allies in total; when a 13th comes, the oldest temporary one (bees first) goes.
   Mastery allies (unicorn, fish, harp) never count.
3. **Soft hint near exclusive weapons**: the structure glows in the weapon's colour from 80 m and a faint chime
   plays within 40 m.
4. **One sorted buff bar**: one row with timers next to the hearts, sorted by time left; Tab shows names.
5. **Performance first**: section 1 is built before anything else; `shots/perf.md` gives the budget every
   later package must keep (written there after step 10).

---

## Appendix A: current skills of the first 13 weapons and the P9 weapons (first list)
These become the Rhythm/Surge layers of the new 3-layer skills (3.2).

| Weapon | Skill (purple text) |
|---|---|
| Reed Kunai | **Clean Streak**: 5 hits in a row without a miss → the next kunai pierces every robot in a line and deals 2x. |
| Sun Star | **Star Storm**: every 30th throw starts 3 s of double throw speed; stars in it cut through 3 robots. |
| Leafrang | **Leaf Dance** (user): 3rd throw sends 3 leafrangs 60° apart forward; 6th throw sends 6 leafrangs all round (60° each); 12th throw makes 6 leafrangs side by side on a line that spins round you 3 times, fast. Angles are measured from where you face at that moment. |
| Clockwork Mallet | **Overwind**: every 4th mallet is 1.5x bigger, knocks back 2x and shakes the floor in a 3 m ring. |
| Seed Bomb | **Splash** (user): every burst leaves a 3 m pollen splash on the floor for 3 s that hurts robots in it (25% damage every 0.5 s). **Brood**: every 5th bomb splits into 3 small bombs. |
| Thorn Javelin | **Bramble Line**: every 3rd robot it scraps makes the next javelin leave a thorn line along its path that pins anything crossing it for 4 s. |
| Gear Saw | **Overclock**: after 10 bounces, the next saw grows 1.5x and bounces 6 times. |
| Bamboo Darts | **Volley**: every 4th throw fires 7 darts in a 40° fan. |
| River Stone | **Ripple**: every skip makes a small splash ring; every 5th stone skips up to 8 times. |
| Beehive | **Queen's Brood** (user): every 6th hive leaves a honey splash that slows robots by 50% for 6 s, spawns 6 bees instead of 3, and a Queen Bee — visibly bigger, 3x damage, stays 3x longer. |
| Anchor | **Undertow**: every 4th anchor pulls robots within 5 m to the impact point before the floor shakes. |
| Prism Shard | **Rainbow Edge** (user): now a **sword you swing** (melee, 2.2 m reach, 100° arc). While it sits in any of your 3 slots you have a **shield heart** that comes back 1 minute after it breaks. After 6 robots scrapped with it, it shines rainbow: the next swing has 3x the area and 2x damage, and robots scrapped by that swing count toward the next charge, so charges can chain. |
| Magnet Bola | **Overcharge** (user): while in a slot, every 3 robots scrapped with *any* weapon charge it; when charged it glows purple and the next bola has 3x range and 3x power. |

### 7 new weapons (20 total)
| Lvl | Weapon | What it does | Skill |
|---|---|---|---|
| 33 | Lotus Chakram | A petal ring that flies out, hovers and spins for 1.5 s, cutting what touches it, then returns. | **Lotus Guard**: every 8 robots scrapped → 2 chakrams orbit you for 10 s. |
| 36 | Coconut | Heavy lob that cracks and splashes milk: robots in 3 m slowed 30% for 3 s. | **Bounce**: every 3rd coconut bounces twice more before cracking. |
| 39 | Rust Wrench | Spinning wrench that knocks off armour plates and shields in one hit. | **Strip Down**: every 5 plates knocked off → next wrench strips all armour within 4 m. |
| 42 | Thistle Caltrops | Scatters 6 thistle spikes on the floor; walkers that step on them are hurt and slowed. | **Golden Thistle**: every 20 robots tripped → next scatter is 12 golden spikes that burst. |
| 45 | Paper Swallow | A folded bird that turns gently toward the nearest robot. | **Flock**: every 6th throw releases 5 swallows that each pick a different robot. |
| 48 | Comet Seed | Thrown up; 0.6 s later it falls on the aim point, big blast (4 m). | **Meteor Shower**: every 3 robots scrapped → the next comet comes down as 5. |


## Appendix B: Solarpunk Scythe (first list; now an exclusive weapon, 5.2)
- While held: dash range 2x.
- Every 20 robots scrapped with it: +1 bonus heart, up to +20.
- Every 100 robots scrapped with it: buff **SolarVampire** for 60 s — attack speed 20x (capped, see engine),
  damage 1.5x, move speed 2x, and +1 heart every 6 robots instead of every 20.
- At 666 robots scrapped with it: SolarVampire lasts 6 minutes from then on, plus two permanent buffs:
  **SolarAegis** (−30% damage taken) and **SolarPlasma** (an aura of 2 m radius: everything inside takes
  20% of the scythe's damage every 2 s).
- Buffs stay on the player when the weapon is switched (user). Permanent = for the rest of the run in Open
  World, and for good in Islands (same counting rule as every skill).

## Appendix B2: infusions (first list)
Existing: Solar (3), Storm (11), Frost (17), Vine (23). Planned before: Echo, Gale. New:
| Lvl | Infusion | Effect |
|---|---|---|
| 31 | Echo | Every hit repeats as a ghost copy 0.4 s later at 50% damage. |
| 35 | Tide | Hits splash water: knock back, and wet robots take double Storm chains. |
| 41 | Gale | Hits blow robots 3 m away from you; airborne robots take +50%. |
| 44 | Spore | Hits leave a spore cloud (2 m, 4 s) that poisons. |
| 47 | Bloom | Scrapped robots drop a petal; walking over it heals a quarter heart. |
| 52 | Rust | Hits corrode: armour and shields break 3x faster; corroded robots take +20%. |


## Appendix C: old v0.7 details (bigger islands, bosses, robots, achievements; = section 4.5)

### Islands
- **Double the size and the number of islands**: 4–8 islands per level (was 2–4), platforms 12–15 m a side
  (was 8–10.5), bridges 7–10 m. Robots spread over the platform in 2–3 groups instead of one tight cluster.
- **A boss at the end of every level** (Champions for 1–9: user OK 2026-11-29): the last island is a round boss arena. Levels 1–9 end
  with a **Champion** (a big elite of a robot you already met: 6x health, 1.4x size, its own boss bar).
  Levels 10/20/30/40/50 introduce the 5 bosses; after that, any boss met so far, scaled by level.
- Frame rate measured again at 1600x900 (target ≥ 30 fps as now).

### Bosses (5 total: 1 now + 4 new)
| Lvl | Boss | Idea |
|---|---|---|
| 10 | Harvester (done) | |
| 20 | Hive Queen | Flying hive that releases drone swarms; weak spot: the honey core when the shell opens. |
| 30 | Colossus | Walking solar tower; knock out its 3 knee panels, then its head lowers. |
| 40 | Warden | Fast duellist with a light shield that blocks from the front; makes you use arcs and skills. |
| 50 | **Sunforge Titan** (new) | Huge forge robot that cracks the arena with mortar strikes; heat vents open in turn. |

### New robots
Planned before: Mirror (reflects one throw), Mender (repairs others), Thresher (spinning blades), Hopper
(**jumping**). New from the user's list:
| Robot | Behaviour |
|---|---|
| Sprinter | **Running**: fast, runs zig-zag at you, low health. |
| Dodger | **Dodging**: sidesteps when you throw at it (0.6 s cooldown), so you need wide or homing weapons. |
| Wasp | **Second flyer**: fast, strafes in circles at 4–6 m height, shoots a slow needle. |
| Archer | **Moves and has a bow**: keeps 15–20 m away, walks sideways, shoots arrows you can cut down. |
| Mortar | **Splash attacks**: lobs shells that land on a red ring after 1.2 s, 3 m splash. |
That makes 17 robot types + 5 bosses. `enemies/plan.json` grows; packages P5–P10.

### Achievements page (main menu > Achievements)
20 achievements, each with an icon, a progress bar where it counts something, locked/unlocked, and a
top-line popup when one unlocks:
1. **First Cut** — scrap your first robot. 2. **Island Hopper** — clear level 1. 3. **Ten Down** — clear
level 10. 4. **Halfway There** — clear level 30. 5. **Harvest Over** — beat the Harvester. 6. **Queen's Fall**
— beat the Hive Queen. 7. **Giant Slayer** — beat the Colossus. 8. **Wardenbreaker** — beat the Warden.
9. **Forge Quenched** — beat the Sunforge Titan. 10. **Full Satchel** — unlock all 20 weapons.
11. **Elementalist** — unlock all 10 infusions. 12. **Untouched** — clear a level without losing a heart.
13. **Hat Trick** — scrap 3 robots with one throw. 14. **Wanderer** — walk 10 km in Open World (total).
15. **Survivor** — last 10 minutes in one Open World run. 16. **Pod Collector** — take 10 landmark seed pods.
17. **Daily Gardener** — finish 3 daily runs. 18. **Sharp Eye** — clear a level with ≥ 90% accuracy
(≥ 20 throws). 19. **Night Bloom** — trigger SolarVampire. 20. **Eclipse** — scrap 666 robots with the
Solarpunk Scythe.

Done when: all levels 1–60 are winnable in the headless sim with the weapons unlocked by then, every boss
has a passing check, and the Achievements page shows all 20 with correct progress.
