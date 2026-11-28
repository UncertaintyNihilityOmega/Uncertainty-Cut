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
