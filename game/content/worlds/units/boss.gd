extends EncounterDef
## Boss Arena (special, forced on the last station of every 10th level). The boss of the level
## stands at the back centre of the platform inside a glowing ring, with one or two Sprocket
## Scouts as guards. A gong sounds and the boss music starts when the station starts. Which boss:
## the one with the highest min_level <= the level; past the last boss's level the bosses repeat
## in order (level / 10). With no boss in the game yet it falls back to a double-budget wave.

const GUARD_ID := "scout"
const RING := Color("ffd34d")
const DARK := Color("3d3a33")
const POST_H := 1.1


func _init() -> void:
	id = "boss"
	display_name = "Boss Arena"
	description = "The last station of every 10th level: the boss waits inside a glowing ring with a guard or two."
	min_level = 10
	weight = 0.0              # never rolled: only forced by `every`
	every = 10
	banner = "BOSS"
	allow_first = false


func setup(st: Station, gen: LevelGen) -> void:
	if not st.is_last:
		super.setup(st, gen)                  # test levels force this encounter on every station
		return
	var r := gen.rng
	var boss_id := _boss_for(gen.n)
	st.data["boss"] = {"started": false, "id": boss_id, "champions": boss_id == ""}
	if boss_id == "":
		# no boss exists yet: double-budget wave of champions
		var picks := gen.pick_enemies(st.budget * 2.0)
		for i in picks.size():
			st.spawn_robot(picks[i], st.spawn_point(i, picks.size(), r))
		return
	var hx := st.size.x * 0.5
	var hz := st.size.z * 0.5
	var spot := Vector3(0.0, 0.0, -st.size.z * 0.25)
	st.spawn_robot(boss_id, st.to_world(spot))
	# one or two scouts stand in front of the boss, off its centre line
	var guards := 1 if st.budget < 6.0 else 2
	var guard_id := GUARD_ID if Registry.enemies.has(GUARD_ID) else ""
	if guard_id == "":
		var alt := gen.pick_enemies(1.5)
		guard_id = alt[0] if not alt.is_empty() else ""
	for i in guards:
		var gid := guard_id
		if gen.n >= 20:
			var gp := gen.pick_enemies(st.budget * 0.3)    # tougher guards deeper in
			if not gp.is_empty():
				gid = gp[0]
		if gid == "":
			break
		var gx := (-1.0 if i % 2 == 0 else 1.0) * 2.6
		gx = clampf(gx, -hx + 1.4, hx - 1.4)
		st.spawn_robot(gid, st.to_world(Vector3(gx, 0.0, -hz * 0.1 - r.randf_range(0.0, 0.5))))
	# arena dressing: a glowing ring under the boss, low pylons in the back corners (deco only)
	gen.add_deco(Mk.torus(1.9, 2.1, RING, spot + Vector3.UP * 0.03, Vector3.ZERO, 1.4, 0.4, 0.2), st)
	gen.add_deco(Mk.cyl(1.9, 0.02, Color(RING.r, RING.g, RING.b), spot + Vector3.UP * 0.012, Vector3.ZERO, -1.0, 20, 0.35, 0.6), st)
	for sx in [-1.0, 1.0]:
		var p := Vector3(sx * (hx - 0.7), 0.0, -hz + 0.7)
		gen.add_deco(Mk.cyl(0.22, POST_H, DARK, p + Vector3.UP * POST_H * 0.5, Vector3.ZERO, 0.16, 8, 0.0, 0.5, 0.5), st)
		gen.add_deco(Mk.sphere(0.2, RING, p + Vector3.UP * (POST_H + 0.15), 8, 2.0), st)
		gen.add_deco(Mk.torus(0.3, 0.38, RING, p + Vector3.UP * 0.05, Vector3.ZERO, 1.0, 0.4, 0.2), st)
	# hazard chevrons painted across the back of the deck
	for k in 5:
		var x := (k - 2) * 1.5
		gen.add_deco(Mk.box(Vector3(0.7, 0.015, 0.14), Color(RING.r, RING.g, RING.b), Vector3(x, 0.01, -hz + 0.45), Vector3(0, 28 if k % 2 == 0 else -28, 0), 0.5, 0.6), st)


func tick(st: Station, _dt: float) -> void:
	if not st.data.has("boss"):
		return
	var d: Dictionary = st.data["boss"]
	if d["started"]:
		return
	d["started"] = true
	Audio.play("gong", st.center)
	Audio.music("music_boss")
	Fx.shake(0.3)
	if d["champions"]:
		Game.banner("CHAMPIONS")


## The boss id for level n ("" when no boss exists for it).
func _boss_for(n: int) -> String:
	var list: Array = []
	for id in Registry.enemies:
		var info: Dictionary = Registry.enemies[id]
		if info.boss:
			list.append(info)
	if list.is_empty():
		return ""
	list.sort_custom(func(a, b): return a.min_level < b.min_level or (a.min_level == b.min_level and a.id < b.id))
	var last_min: int = list[list.size() - 1].min_level
	if n >= last_min + 10:
		return list[((n / 10) - 1) % list.size()].id
	var pick := ""
	for info in list:
		if info.min_level <= n:
			pick = info.id
	return pick
