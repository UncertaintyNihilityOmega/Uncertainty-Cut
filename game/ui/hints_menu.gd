
extends Control
## The one place that explains the game (user 2026-12-02): opened from the main menu, the pause menu
## and the Satchel. No other screen repeats these texts. Keys are read from the player's bindings.

const SECTIONS := [
	["Controls", "keys"],
	["Weapons and the Satchel", "Open the Satchel with %TAB%. To equip a weapon: click a loadout slot at the top (it lights up), then click the weapon. To infuse: click the ✦ slot, then an infusion. %SLOTS% switch between the 3 slots. Clicking an item without a slot picked only shows its details."],
	["Throwing and slow-mo", "Left mouse throws at the centre of the screen (hold to keep throwing); swords, scythes and the spear swing or lunge instead. %SLOWMO% turns slow-mo on or off: while it is on, time slows only while you are throwing."],
	["Skills: Rhythm, Surge, Mastery", "Every weapon has three skills in purple. Rhythm: every few hits or throws. Surge: a bigger timed effect. Mastery: a lasting buff after a number of kills with that weapon (most need 200). Kills are kept for good. Kills by auras, allies and hacked robots count for the weapon in your hand. A Mastery aura stays even without the weapon. In the Satchel, a purple star on a mastered weapon turns its Mastery on or off. In Open World a new run starts Rhythm and Surge counts from zero; in Islands they are kept."],
	["Buffs, hearts and misses", "Every robot hit costs one heart, so buffs never lower damage: they give a miss chance instead (physical for melee and blasts, projectile for bolts). Buffs add on the base: +25% and x2 make x2.25. Gold hearts are bonus hearts, cyan ones are shields; both are lost before your own hearts. Buffs show next to your hearts, sorted by time left."],
	["Islands", "Each level is a seed: floating islands joined by bridges. Clear every island to finish the level. Falling off costs a heart. Levels 1-9 end with a Champion, then every 10th level with a boss, and beating it unlocks a new weapon. If you lose all hearts you play the same level again. From level 100 you can start any level with PLAY LV N without changing your highest level. Every 100 levels robots get +50% HP and +10% speed, attack speed and damage (up to +50%), and seeds give +50%. From level 600 every robot is an Elite."],
	["Open World", "An endless world made from the seed: the same seed always builds the same land. Robots come from all around and get stronger every 10 minutes (+5% speed, attack speed and damage up to +50%, +10% HP). An Elite comes every 5 minutes and a boss every 10. After 2 hours every robot is an Elite, after 4 hours every robot is a boss. Pause > SAVE WORLD keeps one world to continue later; dying loses it. Exclusive weapons hide in special buildings: look for a glow in the weapon's colour and listen for a chime."],
	["Robots, Elites and bosses", "%HIGHLIGHT% draws a box around every robot with its distance: blue robots, purple Elites, red bosses. Elites have 3x HP and are bigger. Hit the glowing weak spots for more damage. %LIBRARY% opens the Library at the robot you just met."],
	["Buff plants", "Neon Glowcaps grow in the worlds. Break one with an attack and its light flies to you with a buff. In the Open World they regrow after 10 minutes; in Islands a level has a 10% chance of one plant. The Library's Buff Plants tab lists them all."],
]


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(UiKit.dim(0.6))
	var p := UiKit.panel(Vector2(980, 700))
	add_child(UiKit.center(p))
	var v := UiKit.vbox(10)
	p.add_child(v)
	var top := UiKit.hbox(16)
	v.add_child(top)
	var t := UiKit.title("HINTS", 46, UiKit.SUN)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(t)
	top.add_child(UiKit.small_button("✕  Close", func(): (get_parent().get_parent() as UiRoot).back(), UiKit.CLAY))
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(940, 600)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	var body := UiKit.vbox(14)
	body.custom_minimum_size.x = 900
	sc.add_child(body)
	for s in SECTIONS:
		body.add_child(UiKit.title(s[0], 26, UiKit.CLAY))
		var text := _keys_text() if s[1] == "keys" else _fill(String(s[1]))
		var l := UiKit.label(text, 17)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 880
		body.add_child(l)


static func _k(action: String) -> String:
	return Settings.key_name(int(Settings.v("key_" + action))) if Settings.v("key_" + action) != null else action


func _fill(text: String) -> String:
	return text.replace("%TAB%", _k("inventory")).replace("%SLOWMO%", "%s / right mouse" % _k("slowmo")) \
		.replace("%HIGHLIGHT%", _k("highlight")).replace("%LIBRARY%", _k("library")).replace("%SLOTS%", "1 2 3 / the wheel")


func _keys_text() -> String:
	var rows := [
		["%s %s %s %s" % [_k("forward"), _k("left"), _k("back"), _k("right")], "walk"],
		[_k("dash"), "dash (tap, once more in the air), sprint (hold)"],
		[_k("jump"), "jump (fly up in Creative Mode)"],
		["Mouse", "look and aim; left mouse attacks"],
		["%s / right mouse" % _k("slowmo"), "slow-mo on / off"],
		["1 2 3 / wheel", "switch weapon"],
		[_k("highlight"), "boxes around robots (blue, Elites purple, bosses red)"],
		[_k("allies"), "boxes around allies (green, immortal pink, special gray)"],
		[_k("inventory"), "Satchel"],
		[_k("library"), "Library at the robot you just met"],
		[_k("camera_view"), "first / third person"],
		["Esc", "pause"],
	]
	var out := PackedStringArray()
	for r in rows:
		out.append("%s  —  %s" % r)
	return "\n".join(out) + "\nEvery key except the mouse buttons can be changed in Settings > Controls."
