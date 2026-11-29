class_name SkillRing
extends Control
## The purple ring on a HUD loadout slot (v0.6, user 2026-11-29): fills as the item's
## skill charges (WeaponDef.skill_progress), and pulses when the next use is special.

const PURPLE := Color("a46bff")

var weapon_id := ""


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_dt: float) -> void:
	queue_redraw()


func _draw() -> void:
	if weapon_id == "" or not Registry.weapons.has(weapon_id):
		return
	var p: float = Registry.weapons[weapon_id].skill_progress()
	if p < 0.0:
		return
	var c := size * 0.5
	var r := minf(size.x, size.y) * 0.5 - 4.0
	draw_arc(c, r, 0.0, TAU, 48, Color(PURPLE, 0.18), 5.0, true)
	if p >= 1.0:
		var pulse := 0.6 + 0.4 * sin(TimeCtl.real_now() * 6.0)
		draw_arc(c, r, 0.0, TAU, 48, Color(PURPLE, pulse), 6.0, true)
		draw_arc(c, r + 3.0, 0.0, TAU, 48, Color(PURPLE, 0.3 * pulse), 3.0, true)
	elif p > 0.0:
		draw_arc(c, r, -PI * 0.5, -PI * 0.5 + TAU * clampf(p, 0.0, 1.0), 48, PURPLE, 5.0, true)
