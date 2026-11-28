class_name ElementDef
extends RefCounted
## An infusion: equipped in the loadout's infusion slot, it changes every throw.
## One unit file in content/weapons/units/ = one subclass (id must not clash with
## a weapon id).

var id := ""
var display_name := ""
var description := ""
var unlock_level := 1
var color := Color(1, 0.8, 0.3)
var damage_mult := 1.0
var speed_mult := 1.0
var cooldown_mult := 1.0


## Adds the infusion's look to a projectile's visual (default: a glow halo).
func decorate(visual: Node3D) -> void:
	var halo := Mk.glowing(Mk.sphere(0.16, color), Color(color, 0.35), 1.5)
	visual.add_child(halo)


## Called after a robot took the hit (same h as WeaponDef.on_hit).
func on_hit(_p: Projectile, _h: Dictionary) -> void:
	pass


## Called when the projectile touches level geometry.
func on_world_hit(_p: Projectile, _res: Dictionary) -> void:
	pass


func on_tick(_p: Projectile, _dt: float) -> void:
	pass
