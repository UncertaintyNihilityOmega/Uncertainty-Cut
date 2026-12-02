extends RefCounted
## Robot scaling (user rules 2026-12-02, docs/PLAN.md Part 1 section 3). Level.add_robot calls apply()
## before the robot enters the tree. Buffs add on the base like every buff in the game.
##
## Islands, every 100 levels (k = level / 100): HP +50% x k (no limit); move speed, attack speed and
##   damage +10% x k (up to +50%); seeds +50% x k. From level 600 every robot is an Elite.
## Open World, every 10 minutes (m = marks passed): move speed, attack speed and damage +5% x m (up to
##   +50%); HP +10% x m (no limit). One Elite every 5 minutes, one boss every 10 minutes (it spawns with
##   the buffs of the marks before it). After 2 hours every non-boss robot is an Elite; after 4 hours
##   every robot is a boss.
## Elite: 3x HP, 1.25x size, +25% damage, purple eyes and a purple Z box.

const ELITE_HP := 3.0
const ELITE_SIZE := 1.25
const ELITE_DMG := 0.25


static func islands_k(level_n: int) -> int:
	return maxi(0, level_n / 100)


static func open_marks(seconds: float) -> int:
	return maxi(0, int(seconds / 600.0))


## {hp, rate, dmg}: multipliers on the robot's base stats for this level / run time.
static func scale_for(lvl: Level, r: Robot = null) -> Dictionary:
	if lvl is OpenWorld:
		# the boss of a 10-minute mark spawns with the buffs of the marks before it (meta "diff_time")
		var t := float(r.get_meta("diff_time")) if r != null and r.has_meta("diff_time") else float(lvl.stats.time)
		var m := open_marks(t)
		return {"hp": 1.0 + 0.1 * m, "rate": 1.0 + minf(0.05 * m, 0.5), "dmg": 1.0 + minf(0.05 * m, 0.5)}
	var k := islands_k(lvl.n)
	return {"hp": 1.0 + 0.5 * k, "rate": 1.0 + minf(0.1 * k, 0.5), "dmg": 1.0 + minf(0.1 * k, 0.5)}


static func seeds_mult(level_n: int) -> float:
	return 1.0 + 0.5 * islands_k(level_n)


static func apply(r: Robot, lvl: Level) -> void:
	if r.is_projectile or not r.counts_as_kill:
		return
	var s := scale_for(lvl, r)
	if not r.boss:
		if lvl is OpenWorld:
			if float(lvl.stats.time) >= 7200.0 or r.get_meta("elite", false):
				make_elite(r)
		elif lvl.n >= 600:
			make_elite(r)
	# Stats page challenge buffs add on the same base
	r.max_hp *= float(s.hp) + float(Settings.v("ch_robot_hp"))
	r.speed *= float(s.rate) + float(Settings.v("ch_robot_speed"))
	r.attack_cooldown /= float(s.rate) + float(Settings.v("ch_robot_attack"))
	r.dmg_mult += float(s.dmg) - 1.0 + float(Settings.v("ch_robot_damage"))


static func make_elite(r: Robot) -> void:
	if r.elite:
		return
	r.elite = true
	r.max_hp *= ELITE_HP
	r.scale_factor *= ELITE_SIZE
	r.dmg_mult += ELITE_DMG
	r.accent = Color("c07bff")
