# REQUESTS (worlds)


## Organizer edits (v0.1, 2026-11-28, user request)
- EncounterDef: `description` (shown in the Library); every encounter unit got one sentence.

## REVIEW P5-P9 (2026-12-02)
- game/tools/check.gd `_check_floor`: skips flyers only when `st.robots[0].flying`; since robot.gd (2026-12-02
  08:33) spawns flyers higher, every mixed group with a flyer after index 0 fails "no floor under". Skip per
  robot instead: `for r in st.robots: if r.flying: continue`.
- [x] (Organizer 2026-12-02) greenhouse sets st.data.indoor before spawning, so Station.spawn_robot leaves its flyers under the glass (flyers elsewhere spawn 1.5 m above the island top).

## REVIEW P10 (2026-12-02)
- game/tools/check.gd: a SCRIPT ERROR raised inside a unit's `checks/<id>.gd` aborts its `run()` and the unit still
  counts as passed (the errors only show as one NOTE at Godot shutdown). Count script errors logged while a unit's
  check runs as a FAIL for that unit (checks/urban.gd hid a crash this way).

## LEAD v0.7 worlds: P11 volcano, P12 clockwork (2026-12-02)
Both units are written and checked without these; they show up in the Open World only after them.
Hook signatures: exactly as in worlds/BRIEF.md "Open World parts" (BiomeDef defaults return {} / null / nothing).
- BiomeDef `var islands := true`: LevelGen.pick_biome, the Islands biome picker and the Library's Islands list skip
  biomes with `islands == false` (forced_biome still builds them, for the checker). volcano sets it false (until
  then its min_level is 999).
- P11/P12 Open World hook (game/core/biome_def.gd + game/world/world_gen.gd + landmarks.gd + open_world.gd):
  - BiomeDef `func world_entry() -> Dictionary: return {}` (a method, not a var: units already override it and a
    var would clash with theirs; a WorldGen.BIOMES entry, same keys, plus optional "liquid", "plant",
    "plants_per_square", "landmark", "feature_chance", "feature_radius", "metal", "no_flora"). WorldGen.BIOMES
    becomes the built-in list + every Registry biome whose world_entry() is not empty, inserted before Ocean; OCEAN and
    URBAN indices looked up by id. "no_flora": inside it (weight > 0.45) only its own props, like URBAN now.
  - `world_meshes() -> {part: {"mesh", "mat": "mat"|"glossy"|"lit", "fade"}}` merged into shared_props / FADE.
  - `_add_prop` calls `biome.world_prop(put: Callable, shapes: Array, kind, at, yaw, s, rng)` for kinds it does
    not know (worker thread; put(part, Transform3D, Color) = WorldGen._put on the chunk's dict).
  - Landmarks: BY_BIOME/NAMES take world_entry().landmark for these biomes; Landmarks.build calls
    `biome.build_world_landmark(root, body, rng, lm)` for them (plinth and Pod stay engine-side).
  - Features: `WorldGen.feature_in_square(cx, cz)` per 512 m square whose centre is a biome with
    world_entry().feature_chance > 0: seeded roll; the flattest of 8 spots whose drop under `feature_radius` is <= 15 m;
    returns {pos (highest ground under the hall + tunnel footprint: a 30 m circle + a 6 x 70 m strip along yaw),
    foot (drop to the lowest ground under the radius), yaw, id}. Props, small structures, landmarks and plants
    keep out of feature_radius + 8 m. OpenWorld builds `biome.build_world_feature(f, rng)` (it returns a Node3D
    with its own StaticBody3D) while the player is within render distance + 300 m, frees it beyond. Volcano:
    chance 0.2, radius 95.
- Lava (volcano): the liquid plane turns to lava where the biome under the player has world_entry().liquid == "lava"
  (albedo ff5a1a, emission ff6a20 x 1.6, opaque, roughness 0.6; blended in like the sky). Lava hurts: feet below
  SEA + 0.05 in a lava biome, or inside any Area3D in group "lava" -> hurt_player(1) at once and every 1.0 s,
  Audio "sizzle" + Fx.sparks; robots there get burn {dps 1}. Skipped while the Amber Glowcap buff is on (v0.8:
  also the Lava Scythe rule of appendix E). The group "lava" also serves the v0.8 Lava Scythe splashes.
- BuffPlant.KINDS "amber": "Amber Glowcap", colour ffb13b, default effect (the user may change it): "3 minutes:
  lava does not hurt you and your hits set robots burning (1 per second, 3 s)", where "Volcano Fields (at least
  two in each)". WorldGen: PLANT_OF volcano = amber with `plants_per_square` 2 (guaranteed_plant returns that
  many, each tried at its own seeded spot).
- Metallic ground (clockwork, optional): chunks whose centre has a biome with world_entry().metal > 0 at weight > 0.5 use
  a ground material with metallic = metal, roughness 0.4 (vertex colours as now). Until then: colour only.

## Organizer answers (run 8, 2026-12-02)
- [x] Script errors inside a unit check: engine/check.mjs now keeps Godot's stdout and stderr in order, so a SCRIPT
  ERROR during any check is an ENGINE failure (it used to land after RESULT as a shutdown NOTE).
- [x] BiomeDef `var islands := true` + the five Open World hook defaults (exact BRIEF signatures) are in
  game/core/biome_def.gd; LevelGen.pick_biome, the Islands biome picker and the Library honour `islands`.
- [ ] Open World hook wiring (world_gen BIOMES from units, world_meshes / world_prop / landmarks / features), lava,
  Amber Glowcap, metallic ground: next usage window (Organizer or an Opus engine agent).
- [x] `_check_floor` per-robot flyer skip: already done (each robot gets 3 m when flying).
- [x] (Organizer run 8) volcano.gd: min_level 999 -> 24 and `islands = false` now that BiomeDef has the flag (the Library shows "Open World only").
