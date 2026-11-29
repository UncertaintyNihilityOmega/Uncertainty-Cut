extends Node
## Sound: buses (Master, Music, SFX, UI), every res://sfx/*.wav by name, pooled
## 3D and 2D players, music with cross-fade, and the slow-mo treatment (lower
## pitch for new sounds, muffled music).
## Use: Audio.play("hit_metal", world_pos)  Audio.ui("click")  Audio.music("music_verdant")

const SFX_DIR := "res://sfx"
const BUSES := ["Music", "SFX", "UI"]

var streams := {}
var _pool3d: Array[AudioStreamPlayer3D] = []
var _pool2d: Array[AudioStreamPlayer] = []
var _music_a: AudioStreamPlayer
var _music_b: AudioStreamPlayer
var _music_name := ""
var _slowness := 0.0
var _lowpass: AudioEffectLowPassFilter
var _last_play := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for b in BUSES:
		if AudioServer.get_bus_index(b) == -1:
			AudioServer.add_bus()
			var i := AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, b)
			AudioServer.set_bus_send(i, "Master")
	_lowpass = AudioEffectLowPassFilter.new()
	_lowpass.cutoff_hz = 20000.0
	AudioServer.add_bus_effect(AudioServer.get_bus_index("Music"), _lowpass)
	_load_streams()
	for i in 24:
		var p := AudioStreamPlayer3D.new()
		p.bus = "SFX"
		p.unit_size = 8.0
		p.max_distance = 120.0
		p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		add_child(p)
		_pool3d.append(p)
	for i in 12:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_pool2d.append(p)
	_music_a = AudioStreamPlayer.new()
	_music_b = AudioStreamPlayer.new()
	for m in [_music_a, _music_b]:
		m.bus = "Music"
		m.volume_db = -80.0
		add_child(m)


func _load_streams() -> void:
	if not DirAccess.dir_exists_absolute(SFX_DIR):
		return
	for f in DirAccess.get_files_at(SFX_DIR):
		var file := f.trim_suffix(".import").trim_suffix(".remap")
		if file.ends_with(".wav") or file.ends_with(".ogg"):
			var key := file.get_basename()
			if streams.has(key):
				continue
			var s = load(SFX_DIR + "/" + file)
			if s is AudioStream:
				if file.ends_with(".wav") and key.begins_with("music_"):
					(s as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
					(s as AudioStreamWAV).loop_end = (s as AudioStreamWAV).data.size() / 2
				elif s is AudioStreamOggVorbis and key.begins_with("music_"):
					(s as AudioStreamOggVorbis).loop = true   # music is OGG since v0.5 (streamed, small)
				streams[key] = s


func has_sound(sound: String) -> bool:
	return streams.has(sound)


## Plays a sound. pos = world position for 3D sound, or null for flat 2D sound.
func play(sound: String, pos: Variant = null, volume_db := 0.0, pitch_var := 0.08) -> void:
	if not streams.has(sound):
		return
	var now := Time.get_ticks_msec()
	if now - int(_last_play.get(sound, -1000)) < 25:
		return  # the same sound twice in one frame only adds noise
	_last_play[sound] = now
	var pitch := randf_range(1.0 - pitch_var, 1.0 + pitch_var) * lerpf(1.0, 0.72, _slowness)
	if pos is Vector3:
		var p := _free3d()
		p.stream = streams[sound]
		p.global_position = pos
		p.volume_db = volume_db
		p.pitch_scale = pitch
		p.play()
	else:
		var p2 := _free2d()
		p2.bus = "SFX"
		p2.stream = streams[sound]
		p2.volume_db = volume_db
		p2.pitch_scale = pitch
		p2.play()


func ui(sound: String, volume_db := 0.0) -> void:
	if not streams.has(sound):
		return
	var p := _free2d()
	p.bus = "UI"
	p.stream = streams[sound]
	p.volume_db = volume_db
	p.pitch_scale = 1.0
	p.play()


func _free3d() -> AudioStreamPlayer3D:
	for p in _pool3d:
		if not p.playing:
			return p
	return _pool3d[randi() % _pool3d.size()]


func _free2d() -> AudioStreamPlayer:
	for p in _pool2d:
		if not p.playing:
			return p
	return _pool2d[randi() % _pool2d.size()]


func music(track: String) -> void:
	if track == _music_name or not streams.has(track):
		return
	_music_name = track
	var old := _music_a
	_music_a = _music_b
	_music_b = old
	_music_a.stream = streams[track]
	_music_a.volume_db = -40.0
	_music_a.play()
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(_music_a, "volume_db", 0.0, 1.5)
	tw.tween_property(_music_b, "volume_db", -80.0, 1.5)
	tw.chain().tween_callback(_music_b.stop)


func stop_music() -> void:
	_music_name = ""
	var tw := create_tween()
	tw.tween_property(_music_a, "volume_db", -80.0, 1.0)


func set_slowness(s: float) -> void:
	_slowness = s
	_lowpass.cutoff_hz = lerpf(20000.0, 700.0, s)
	_music_a.pitch_scale = lerpf(1.0, 0.85, s)


## Bus volume from a 0..1 slider value.
func set_bus_volume(key: String, linear: float) -> void:
	var bus_name: String = {"master": "Master", "music": "Music", "sfx": "SFX", "ui": "UI"}.get(key, "Master")
	var i := AudioServer.get_bus_index(bus_name)
	if i < 0:
		return
	AudioServer.set_bus_volume_db(i, linear_to_db(maxf(linear, 0.0001)))
	AudioServer.set_bus_mute(i, linear <= 0.001)
