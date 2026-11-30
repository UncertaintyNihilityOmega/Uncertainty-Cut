extends Node
## Game speed. Owns Engine.time_scale; nothing else may set it.
## Slow-mo skill: a toggle. While it is ON, time slows only while the player is
## throwing (throw button held, or within slowmo_linger real seconds of the last
## throw) and runs at normal speed otherwise. Also: hit-stop and dramatic
## slow-downs (level end). Physics ticks are raised while slowed so motion
## stays smooth.

signal toggled(on: bool)

var enabled := false
var slowness := 0.0          # 0 = normal, 1 = fully slowed (smoothed)
var real_dt := 0.016         # unscaled frame time, for UI and cooldowns
var _prev := 0.0
var _last_throw := -100.0
var _hitstop_until := 0.0
var _dramatic_until := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = -100
	_prev = real_now()
	enabled = bool(Settings.v("slowmo_start_on"))


func real_now() -> float:
	return Time.get_ticks_usec() / 1000000.0


func toggle() -> void:
	set_enabled(not enabled)


func set_enabled(on: bool) -> void:
	enabled = on
	Audio.ui("slowmo_on" if on else "slowmo_off")
	toggled.emit(on)


func notify_throw() -> void:
	_last_throw = real_now()


func is_throwing() -> bool:
	return Input.is_action_pressed("throw") or real_now() - _last_throw < float(Settings.v("slowmo_linger"))


func hitstop(seconds: float) -> void:
	_hitstop_until = maxf(_hitstop_until, real_now() + seconds)


func dramatic(seconds: float) -> void:
	_dramatic_until = maxf(_dramatic_until, real_now() + seconds)


func reset() -> void:
	slowness = 0.0
	_hitstop_until = 0.0
	_dramatic_until = 0.0
	_apply(1.0)


func _process(_delta: float) -> void:
	var now := real_now()
	real_dt = clampf(now - _prev, 0.0, 0.1)
	_prev = now
	var want := 0.0
	var playing: bool = Game.is_playing()
	if enabled and playing and is_throwing():
		want = 1.0
	var dramatic_on := now < _dramatic_until
	if dramatic_on:
		want = 1.0
	var rate := 7.0 if want > slowness else 3.5
	slowness = move_toward(slowness, want, real_dt * rate)
	var low: float = 0.2 if dramatic_on else float(Settings.v("slowmo_scale"))
	var scale := lerpf(1.0, low, slowness)
	if now < _hitstop_until:
		scale = minf(scale, 0.06)
	_apply(scale)
	Audio.set_slowness(slowness)


func _apply(scale: float) -> void:
	Engine.time_scale = scale
	Engine.physics_ticks_per_second = clampi(int(round(60.0 / maxf(scale, 0.01))), 60, 240)
	# catch-up steps after a slow frame: at most ~3 frames' worth (was 8), so a heavy frame cannot
	# snowball into ever more physics work (run 6: big crowds); the game slows a little instead
	Engine.max_physics_steps_per_frame = 3 * maxi(1, Engine.physics_ticks_per_second / 60)
