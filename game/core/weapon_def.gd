class_name WeaponDef
extends RefCounted
## A throwable item. One unit file in content/weapons/units/ = one subclass.
## Set the stats in _init(); override build_mesh() and, when the weapon behaves
## differently from "fly, hit, stick", the hooks at the bottom.
## Convention: the mesh points along -Z (forward) and is about 0.4-0.8 m long.

var id := ""
var display_name := ""
var description := ""
var unlock_level := 1          # first level where the item is in the inventory
var category := "blade"        # blade | blunt | disc | explosive | special
var speed := 36.0              # m/s at launch
var gravity := 3.0             # m/s^2 pulling the projectile down
var damage := 2.0              # robot hp removed per hit (x2 on weak spots)
var knockback := 4.0           # impulse; divided by robot mass
var cooldown := 0.3            # real seconds between throws (slow-mo makes you faster)
var lifetime := 4.0            # seconds before an un-stuck projectile disappears
var stick := true              # sticks into what it hits (otherwise bounces off and drops)
var pierce := 0                # extra robots it passes through
var bounces := 0               # ricochets off the world before it stops
var bounce_keep := 0.6         # speed kept per ricochet
var count := 1                 # projectiles per throw
var spread_deg := 0.0          # fan angle between them
var spin := 0.0                # visual spin in rad/s around spin_axis (local)
var spin_axis := Vector3.RIGHT
var align_to_velocity := true  # point -Z along the flight path
var hit_radius := 0.0          # >0: sphere sweep radius, easier to hit with (discs, bombs)
var color := Color.WHITE       # main colour, used for the inventory card
var trail_color := Color(1, 1, 1, 0.55)
var sound_throw := "throw_light"
var sound_hit := ""            # optional extra sound on robot hit
var sharp := -1                # 1 sharp, 0 blunt, -1 = from category (blade, disc = sharp)
var effects: Array[String] = []  # special effects shown on the item card, one line each


## The visual. Must return a new node each call (it is used for the hand model,
## every projectile and the inventory preview).
func build_mesh() -> Node3D:
	return Mk.box(Vector3(0.08, 0.08, 0.5), color)


## Called once per projectile right after launch.
func on_throw(_p: Projectile) -> void:
	pass


## Called every physics tick before the projectile moves. Change p.vel to steer.
func on_tick(_p: Projectile, _dt: float) -> void:
	pass


## Called after a robot took the hit. h has: pos, dir, normal, damage, knockback,
## weakspot, part, robot, projectile, killed.
func on_hit(_p: Projectile, _h: Dictionary) -> void:
	pass


## Called when the projectile touches level geometry. Return true to say
## "handled" (the default stick/bounce/drop logic is then skipped).
func on_world_hit(_p: Projectile, _res: Dictionary) -> bool:
	return false


## The path the direction line draws (Settings > Gameplay, off by default): world points
## from start toward the aim point, spd = launch speed with the infusion. Default: the
## same arc throw_toward() gives (straight for weightless items, lobbed with gravity).
## Override for items that fly differently (the leafrang's loop).
func aim_path(start: Vector3, target: Vector3, spd: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	var to := target - start
	var t := maxf(to.length() / maxf(spd, 0.1), 0.02)
	var v := to / t
	v.y += 0.5 * gravity * t
	for i in 25:
		var s := t * i / 24.0
		out.append(start + v * s + Vector3.DOWN * 0.5 * gravity * s * s)
	return out


## Called when the projectile's lifetime ends (not when it sticks).
func on_expire(_p: Projectile) -> void:
	pass


func stats_line() -> String:
	var bits := ["DMG %s" % str(damage), "%.1f/s" % (1.0 / maxf(cooldown, 0.01))]
	if pierce > 0:
		bits.append("Pierce %d" % pierce)
	if bounces > 0:
		bits.append("Bounce %d" % bounces)
	if count > 1:
		bits.append("x%d" % count)
	return "  ".join(bits)


## True when the item cuts (robots it finishes are sliced); false = blunt (they burst).
func is_sharp() -> bool:
	if sharp >= 0:
		return sharp == 1
	return category in ["blade", "disc"]


## Every stat as a readable line, for the satchel and the library.
func stat_lines() -> Array[String]:
	var out: Array[String] = []
	out.append("Edge: %s" % ("SHARP (cuts robots apart)" if is_sharp() else "BLUNT (bursts robots into scrap)"))
	var per_hit := "Damage: %s per hit (x2 on weak spots)" % num(damage)
	if count > 1:
		per_hit = "Damage: %s per piece, %d pieces per throw (%s° apart)" % [num(damage), count, num(spread_deg)]
	out.append(per_hit)
	out.append("Throw rate: %.1f per second (cooldown %.2f s)" % [1.0 / maxf(cooldown, 0.01), cooldown])
	var arc := "straight" if gravity < 4.0 else ("low arc" if gravity < 9.0 else "high arc")
	out.append("Flight: %s m/s, %s" % [num(speed), arc])
	var push := knockback * knockback / 18.0
	var word := "light" if knockback < 3.0 else ("medium" if knockback < 7.0 else ("strong" if knockback < 11.0 else "huge"))
	out.append("Knockback: %s, %s (shoves a scout about %s m)" % [num(knockback), word, num(push)])
	if pierce >= 50:
		out.append("Pierce: passes through every robot in its path")
	elif pierce > 0:
		out.append("Pierce: passes through %d robot%s" % [pierce, "" if pierce == 1 else "s"])
	if bounces > 0:
		out.append("Ricochet: %d bounce%s, keeps %d%% speed each" % [bounces, "" if bounces == 1 else "s", int(bounce_keep * 100.0)])
	if hit_radius > 0.0:
		out.append("Hit size: %s m wide (easier to land)" % num(hit_radius * 2.0))
	out.append("Sticks where it lands" if stick else "Drops or flies on after a hit")
	for e in effects:
		out.append(e)
	return out


## A short number for cards: 2.0 -> "2", 1.25 -> "1.25", 9.389 -> "9.4".
static func num(x: float) -> String:
	var s := str(snappedf(x, 0.1 if absf(x) >= 5.0 else 0.01))
	return s.trim_suffix(".0")
