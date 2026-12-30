extends Node

## 100% original, zero-music procedural 16-bit mono 22050 Hz PCM audio synthesizer.
## Always populates `streams` (even in headless/Dummy audio mode for inspection & QA).

const SAMPLE_RATE: int = 22050
const SFX_POOL_SIZE: int = 8

const REALM_AMBIENT_MAP: Dictionary = {
	"teravin": "wind_loop",
	"drazora": "wind_loop",
	"noxil": "rain_loop",
	"silora": "water_loop",
	"ignar": "wind_loop",
	"blovin": "wind_loop",
	"anivora": "water_loop",
	"mekavor": "wind_loop",
	"nihilor": "wind_loop",
}

var streams: Dictionary = {}
var _sfx_pool: Array[AudioStreamPlayer] = []
var _ambient_player: AudioStreamPlayer = null
var _next_pool_idx: int = 0
var _active_ambient_cue: String = ""
var _audio_enabled: bool = true
var _sfx_volume_linear: float = 0.85


func _ready() -> void:
	_audio_enabled = _detect_audio_output_available()
	_ensure_streams_generated()
	_setup_players()
	_refresh_volume_from_save()

	var bus: Node = get_node_or_null("/root/EventBus")
	if bus != null:
		if bus.has_signal("sfx_requested"):
			var sfx_cb: Callable = Callable(self, "_on_sfx_requested")
			if not bus.is_connected("sfx_requested", sfx_cb):
				bus.connect("sfx_requested", sfx_cb)
		if bus.has_signal("settings_changed"):
			var set_cb: Callable = Callable(self, "_on_settings_changed")
			if not bus.is_connected("settings_changed", set_cb):
				bus.connect("settings_changed", set_cb)


func get_stream_names() -> PackedStringArray:
	_ensure_streams_generated()
	var names: PackedStringArray = PackedStringArray()
	for k_var: Variant in streams.keys():
		names.append(String(k_var))
	return names


func get_stream(cue_id: String) -> AudioStreamWAV:
	_ensure_streams_generated()
	var raw: Variant = streams.get(cue_id, null)
	if raw is AudioStreamWAV:
		return raw as AudioStreamWAV
	return null


func is_audio_output_enabled() -> bool:
	return _audio_enabled


func play_sfx(cue_id: String) -> void:
	_ensure_streams_generated()
	if not _audio_enabled:
		return
	if _sfx_pool.is_empty():
		return
	var wav: AudioStreamWAV = get_stream(cue_id)
	if wav == null:
		return

	var chosen: AudioStreamPlayer = null
	for i: int in range(_sfx_pool.size()):
		var idx: int = (_next_pool_idx + i) % _sfx_pool.size()
		var candidate: AudioStreamPlayer = _sfx_pool[idx]
		if not candidate.playing:
			chosen = candidate
			_next_pool_idx = (idx + 1) % _sfx_pool.size()
			break
	if chosen == null:
		chosen = _sfx_pool[_next_pool_idx]
		_next_pool_idx = (_next_pool_idx + 1) % _sfx_pool.size()

	chosen.stream = wav
	chosen.volume_db = _linear_to_safe_db(_sfx_volume_linear)
	chosen.pitch_scale = 1.0
	chosen.play()


func set_realm_ambient(realm_id: String) -> void:
	_ensure_streams_generated()
	var cue_id: String = ""
	if streams.has(realm_id):
		cue_id = realm_id
	elif REALM_AMBIENT_MAP.has(realm_id):
		cue_id = String(REALM_AMBIENT_MAP[realm_id])

	if cue_id.is_empty():
		stop_ambient()
		return

	_active_ambient_cue = cue_id
	if not _audio_enabled or _ambient_player == null:
		return

	var wav: AudioStreamWAV = get_stream(cue_id)
	if wav == null:
		return
	if _ambient_player.stream == wav and _ambient_player.playing:
		return
	_ambient_player.stream = wav
	_ambient_player.volume_db = _linear_to_safe_db(_sfx_volume_linear * 0.42)
	_ambient_player.play()


func stop_ambient() -> void:
	_active_ambient_cue = ""
	if _ambient_player != null and _ambient_player.playing:
		_ambient_player.stop()


func get_active_ambient_cue() -> String:
	return _active_ambient_cue


func _detect_audio_output_available() -> bool:
	var driver: String = AudioServer.get_driver_name()
	if driver == "Dummy" or driver.is_empty():
		return false
	if DisplayServer.get_name() == "headless":
		return false
	return true


func _setup_players() -> void:
	if not _sfx_pool.is_empty():
		return
	for i: int in range(SFX_POOL_SIZE):
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		p.name = "SfxPlayer_%d" % i
		add_child(p)
		_sfx_pool.append(p)
	_ambient_player = AudioStreamPlayer.new()
	_ambient_player.name = "AmbientLoopPlayer"
	add_child(_ambient_player)


func _refresh_volume_from_save() -> void:
	var sm: Node = get_node_or_null("/root/SaveManager")
	if sm != null and sm.has_method("get_setting"):
		var vol_var: Variant = sm.call("get_setting", "sfx_volume", 0.85)
		_sfx_volume_linear = clampf(float(vol_var), 0.0, 1.0)
	var sfx_db: float = _linear_to_safe_db(_sfx_volume_linear)
	for p: AudioStreamPlayer in _sfx_pool:
		p.volume_db = sfx_db
	if _ambient_player != null:
		_ambient_player.volume_db = _linear_to_safe_db(_sfx_volume_linear * 0.42)


func _linear_to_safe_db(lin: float) -> float:
	if lin <= 0.001:
		return -80.0
	return linear_to_db(clampf(lin, 0.001, 1.0))


func _on_sfx_requested(cue_id: String, _world_pos: Vector3) -> void:
	play_sfx(cue_id)


func _on_settings_changed() -> void:
	_refresh_volume_from_save()


func _ensure_streams_generated() -> void:
	if not streams.is_empty():
		return
	streams["wind_loop"] = _synth_wind_loop()
	streams["water_loop"] = _synth_water_loop()
	streams["rain_loop"] = _synth_rain_loop()
	streams["footstep"] = _synth_footstep()
	streams["brush_draw"] = _synth_brush_draw()
	streams["ink_solidify"] = _synth_ink_solidify()
	streams["sword_light"] = _synth_sword_light()
	streams["sword_heavy"] = _synth_sword_heavy()
	streams["parry_clang"] = _synth_parry_clang()
	streams["player_hurt"] = _synth_player_hurt()
	streams["dragon_rumble"] = _synth_dragon_rumble()
	streams["heal_chime"] = _synth_heal_chime()
	streams["ui_tap"] = _synth_ui_tap()
	streams["blovin_tremor"] = _synth_blovin_tremor()


func _build_wav(samples: PackedFloat32Array, is_loop: bool) -> AudioStreamWAV:
	var count: int = samples.size()
	if is_loop and count > 256:
		var fade_len: int = mini(int(float(count) * 0.1), 2205)
		for i: int in range(fade_len):
			var t: float = float(i) / float(fade_len)
			var tail_idx: int = count - fade_len + i
			var blended: float = samples[i] * t + samples[tail_idx] * (1.0 - t)
			samples[i] = blended
		samples.resize(count - fade_len)
		count = samples.size()

	var pcm: PackedByteArray = PackedByteArray()
	pcm.resize(count * 2)
	for i: int in range(count):
		var s: float = clampf(samples[i], -0.95, 0.95)
		var v: int = clampi(int(round(s * 32767.0)), -32768, 32767)
		pcm.encode_s16(i * 2, v)

	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = pcm
	if is_loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = count
	else:
		wav.loop_mode = AudioStreamWAV.LOOP_DISABLED
	return wav


func _synth_wind_loop() -> AudioStreamWAV:
	var dur: float = 1.4
	var count: int = int(dur * float(SAMPLE_RATE))
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(count)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 1011
	var lp1: float = 0.0
	var lp2: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(SAMPLE_RATE)
		var gust: float = 0.55 + 0.35 * sin(TAU * t / dur) + 0.1 * sin(TAU * 2.0 * t / dur)
		var white: float = rng.randf_range(-1.0, 1.0)
		var cutoff: float = 0.045 + 0.03 * gust
		lp1 += (white - lp1) * cutoff
		lp2 += (lp1 - lp2) * (cutoff * 0.8)
		out[i] = lp2 * 1.4 * gust
	return _build_wav(out, true)


func _synth_water_loop() -> AudioStreamWAV:
	var dur: float = 1.4
	var count: int = int(dur * float(SAMPLE_RATE))
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(count)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 2022
	var lp: float = 0.0
	var hp_prev: float = 0.0
	var drop_phase: float = 0.0
	var drop_env: float = 0.0
	var drop_freq: float = 700.0
	for i: int in range(count):
		var t: float = float(i) / float(SAMPLE_RATE)
		var white: float = rng.randf_range(-1.0, 1.0)
		lp += (white - lp) * 0.14
		var bp: float = lp - hp_prev
		hp_prev += (lp - hp_prev) * 0.035
		if rng.randf() < 0.00045 and drop_env < 0.02:
			drop_env = 0.25
			drop_freq = rng.randf_range(520.0, 1180.0)
			drop_phase = 0.0
		var drop: float = 0.0
		if drop_env > 0.001:
			drop_phase += TAU * drop_freq / float(SAMPLE_RATE)
			drop_freq *= 1.00035
			drop = sin(drop_phase) * drop_env
			drop_env *= 0.994
		var sway: float = 0.78 + 0.22 * sin(TAU * t / dur)
		out[i] = (bp * 0.85 * sway) + drop
	return _build_wav(out, true)


func _synth_rain_loop() -> AudioStreamWAV:
	var dur: float = 1.4
	var count: int = int(dur * float(SAMPLE_RATE))
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(count)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 3033
	var lp: float = 0.0
	var prev_w: float = 0.0
	var tick_env: float = 0.0
	for i: int in range(count):
		var white: float = rng.randf_range(-1.0, 1.0)
		var hp: float = white - prev_w * 0.65
		prev_w = white
		lp += (hp - lp) * 0.32
		if rng.randf() < 0.0022:
			tick_env = rng.randf_range(0.18, 0.38)
		var tick: float = rng.randf_range(-1.0, 1.0) * tick_env
		tick_env *= 0.92
		out[i] = lp * 0.28 + tick * 0.45
	return _build_wav(out, true)


func _synth_footstep() -> AudioStreamWAV:
	var dur: float = 0.12
	var count: int = int(dur * float(SAMPLE_RATE))
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(count)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 4044
	var phase: float = 0.0
	var grit: float = 0.0
	for i: int in range(count):
		var u: float = float(i) / float(count)
		var freq: float = lerpf(98.0, 44.0, u)
		phase += TAU * freq / float(SAMPLE_RATE)
		var env: float = exp(-u * 9.5) * minf(1.0, u * 18.0)
		var n: float = rng.randf_range(-1.0, 1.0)
		grit += (n - grit) * 0.28
		var scuff: float = grit * exp(-u * 14.0) * 0.35
		out[i] = (sin(phase) * 0.55 * env) + scuff
	return _build_wav(out, false)


func _synth_brush_draw() -> AudioStreamWAV:
	var dur: float = 0.24
	var count: int = int(dur * float(SAMPLE_RATE))
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(count)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 5055
	var lp: float = 0.0
	var hp_state: float = 0.0
	for i: int in range(count):
		var u: float = float(i) / float(count)
		var env: float = sin(PI * u) * (0.7 + 0.3 * sin(PI * 3.0 * u))
		var white: float = rng.randf_range(-1.0, 1.0)
		var alpha: float = lerpf(0.22, 0.09, u)
		lp += (white - lp) * alpha
		hp_state += (lp - hp_state) * 0.04
		var bristle: float = lp - hp_state
		out[i] = bristle * env * 1.15
	return _build_wav(out, false)


func _synth_ink_solidify() -> AudioStreamWAV:
	var dur: float = 0.30
	var count: int = int(dur * float(SAMPLE_RATE))
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(count)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 6066
	var p1: float = 0.0
	var p2: float = 0.0
	var lp: float = 0.0
	for i: int in range(count):
		var u: float = float(i) / float(count)
		var f1: float = lerpf(255.0, 88.0, pow(u, 0.65))
		var f2: float = lerpf(510.0, 176.0, pow(u, 0.65))
		p1 += TAU * f1 / float(SAMPLE_RATE)
		p2 += TAU * f2 / float(SAMPLE_RATE)
		var env: float = exp(-u * 6.5) * minf(1.0, u * 35.0)
		var n: float = rng.randf_range(-1.0, 1.0)
		lp += (n - lp) * 0.35
		var snap: float = lp * exp(-u * 26.0) * 0.45
		out[i] = (sin(p1) * 0.55 + sin(p2) * 0.22) * env + snap
	return _build_wav(out, false)


func _synth_sword_light() -> AudioStreamWAV:
	var dur: float = 0.16
	var count: int = int(dur * float(SAMPLE_RATE))
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(count)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 7077
	var lp: float = 0.0
	var hp_state: float = 0.0
	var edge_p: float = 0.0
	for i: int in range(count):
		var u: float = float(i) / float(count)
		var env: float = sin(PI * pow(u, 0.7))
		var n: float = rng.randf_range(-1.0, 1.0)
		var cutoff: float = lerpf(0.42, 0.12, u)
		lp += (n - lp) * cutoff
		hp_state += (lp - hp_state) * 0.08
		var whoosh: float = (lp - hp_state) * 1.4
		edge_p += TAU * lerpf(1180.0, 420.0, u) / float(SAMPLE_RATE)
		var edge: float = sin(edge_p) * exp(-u * 14.0) * 0.14
		out[i] = (whoosh + edge) * env
	return _build_wav(out, false)


func _synth_sword_heavy() -> AudioStreamWAV:
	var dur: float = 0.28
	var count: int = int(dur * float(SAMPLE_RATE))
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(count)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 8088
	var lp: float = 0.0
	var sub_p: float = 0.0
	for i: int in range(count):
		var u: float = float(i) / float(count)
		var env: float = sin(PI * pow(u, 0.6))
		var n: float = rng.randf_range(-1.0, 1.0)
		lp += (n - lp) * lerpf(0.24, 0.06, u)
		sub_p += TAU * lerpf(150.0, 50.0, u) / float(SAMPLE_RATE)
		var thud: float = sin(sub_p) * exp(-u * 6.0) * 0.52
		out[i] = (lp * 1.15 * env) + thud
	return _build_wav(out, false)


func _synth_parry_clang() -> AudioStreamWAV:
	var dur: float = 0.38
	var count: int = int(dur * float(SAMPLE_RATE))
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(count)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 9099
	var freqs: PackedFloat32Array = PackedFloat32Array([1420.0, 2190.0, 3110.0, 4380.0])
	var amps: PackedFloat32Array = PackedFloat32Array([0.34, 0.26, 0.18, 0.12])
	var decays: PackedFloat32Array = PackedFloat32Array([6.5, 8.2, 10.5, 13.0])
	for i: int in range(count):
		var t: float = float(i) / float(SAMPLE_RATE)
		var u: float = float(i) / float(count)
		var ring: float = 0.0
		for k: int in range(freqs.size()):
			ring += sin(TAU * freqs[k] * t) * amps[k] * exp(-u * decays[k])
		var impact: float = rng.randf_range(-1.0, 1.0) * exp(-u * 45.0) * 0.5
		out[i] = (ring + impact) * minf(1.0, u * 120.0)
	return _build_wav(out, false)


func _synth_player_hurt() -> AudioStreamWAV:
	var dur: float = 0.22
	var count: int = int(dur * float(SAMPLE_RATE))
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(count)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 1111
	var phase: float = 0.0
	var lp: float = 0.0
	for i: int in range(count):
		var u: float = float(i) / float(count)
		phase += TAU * lerpf(122.0, 40.0, u) / float(SAMPLE_RATE)
		var n: float = rng.randf_range(-1.0, 1.0)
		lp += (n - lp) * 0.18
		var env: float = exp(-u * 8.5) * minf(1.0, u * 40.0)
		out[i] = (sin(phase) * 0.65 + lp * 0.55) * env
	return _build_wav(out, false)


func _synth_dragon_rumble() -> AudioStreamWAV:
	var dur: float = 0.65
	var count: int = int(dur * float(SAMPLE_RATE))
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(count)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 1212
	var lp: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(SAMPLE_RATE)
		var u: float = float(i) / float(count)
		var env: float = sin(PI * u) * (0.75 + 0.25 * sin(TAU * 4.0 * t))
		var sub: float = sin(TAU * 54.0 * t) * 0.42 + sin(TAU * 81.0 * t) * 0.24
		var n: float = rng.randf_range(-1.0, 1.0)
		lp += (n - lp) * 0.08
		out[i] = (sub + lp * 0.9) * env
	return _build_wav(out, false)


func _synth_heal_chime() -> AudioStreamWAV:
	var dur: float = 0.55
	var count: int = int(dur * float(SAMPLE_RATE))
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(count)
	for i: int in range(count):
		var t: float = float(i) / float(SAMPLE_RATE)
		var u: float = float(i) / float(count)
		var attack: float = minf(1.0, u * 28.0)
		var fundamental: float = sin(TAU * 528.0 * t) * 0.44 * exp(-u * 4.2)
		var overtone: float = sin(TAU * 1056.0 * t) * 0.20 * exp(-u * 6.8)
		var shimmer: float = sin(TAU * 1584.0 * t) * 0.08 * exp(-u * 9.5)
		out[i] = (fundamental + overtone + shimmer) * attack
	return _build_wav(out, false)


func _synth_ui_tap() -> AudioStreamWAV:
	var dur: float = 0.06
	var count: int = int(dur * float(SAMPLE_RATE))
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(count)
	var phase: float = 0.0
	for i: int in range(count):
		var u: float = float(i) / float(count)
		phase += TAU * lerpf(660.0, 280.0, u) / float(SAMPLE_RATE)
		var env: float = exp(-u * 12.0) * minf(1.0, u * 30.0)
		out[i] = sin(phase) * 0.45 * env
	return _build_wav(out, false)


func _synth_blovin_tremor() -> AudioStreamWAV:
	var dur: float = 0.55
	var count: int = int(dur * float(SAMPLE_RATE))
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(count)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 1414
	var lp: float = 0.0
	var crack_env: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(SAMPLE_RATE)
		var u: float = float(i) / float(count)
		var env: float = sin(PI * pow(u, 0.75))
		var quake: float = sin(TAU * 42.0 * t) * 0.45 + sin(TAU * 63.0 * t) * 0.25
		var n: float = rng.randf_range(-1.0, 1.0)
		lp += (n - lp) * 0.065
		if rng.randf() < 0.0028:
			crack_env = 0.35
		var crack: float = n * crack_env
		crack_env *= 0.88
		out[i] = (quake + lp * 0.7) * env + crack * env
	return _build_wav(out, false)
