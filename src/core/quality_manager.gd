extends Node

## Graphics quality preset & FPS cap manager for desktop and mobile GPUs.
## Applies Viewport.scaling_3d_scale safely inside SceneTree and Engine.max_fps.

const PRESETS: Dictionary = {
	"Low": {
		"name": "Low",
		"scale": 0.75,
		"fps": 30,
		"grain": false,
		"particle_mult": 0.4,
		"lod_bias": 0.7,
	},
	"Medium": {
		"name": "Medium",
		"scale": 0.90,
		"fps": 30,
		"grain": true,
		"particle_mult": 0.75,
		"lod_bias": 1.0,
	},
	"High": {
		"name": "High",
		"scale": 1.0,
		"fps": 60,
		"grain": true,
		"particle_mult": 1.0,
		"lod_bias": 1.35,
	},
}

var current_preset: String = "Medium"
var current_fps_cap: int = 30
var _syncing_settings: bool = false


func _ready() -> void:
	var saved_preset: String = "Medium"
	var saved_fps: int = 30
	var sm: Node = get_node_or_null("/root/SaveManager")
	if sm != null and sm.has_method("get_setting"):
		saved_preset = String(sm.call("get_setting", "quality", "Medium"))
		saved_fps = int(round(float(sm.call("get_setting", "fps_cap", 30))))

	_apply_preset_internal(saved_preset, false)
	_apply_fps_internal(saved_fps, false)

	var bus: Node = get_node_or_null("/root/EventBus")
	if bus != null and bus.has_signal("settings_changed"):
		var cb: Callable = Callable(self, "_on_settings_changed")
		if not bus.is_connected("settings_changed", cb):
			bus.connect("settings_changed", cb)


func apply_preset(preset_name: String) -> void:
	_apply_preset_internal(preset_name, true)


func get_preset_config() -> Dictionary:
	var raw: Variant = PRESETS.get(current_preset, PRESETS["Medium"])
	var cfg: Dictionary = (raw as Dictionary).duplicate(true)
	cfg["fps"] = current_fps_cap
	return cfg


func get_preset_name() -> String:
	return current_preset


func get_fps_cap() -> int:
	return current_fps_cap


func set_fps_cap(cap: int) -> void:
	_apply_fps_internal(cap, true)


func is_grain_enabled() -> bool:
	var cfg: Dictionary = PRESETS[current_preset] as Dictionary
	return bool(cfg["grain"])


func get_particle_multiplier() -> float:
	var cfg: Dictionary = PRESETS[current_preset] as Dictionary
	return float(cfg["particle_mult"])


func get_lod_bias() -> float:
	var cfg: Dictionary = PRESETS[current_preset] as Dictionary
	return float(cfg["lod_bias"])


func _apply_preset_internal(preset_name: String, persist: bool) -> void:
	var normalized: String = _normalize_preset(preset_name)
	current_preset = normalized
	var cfg: Dictionary = PRESETS[current_preset] as Dictionary

	var scale_val: float = clampf(float(cfg["scale"]), 0.5, 1.0)
	var lod_bias: float = maxf(float(cfg["lod_bias"]), 0.25)
	_apply_viewport_quality(scale_val, lod_bias)

	var preset_fps: int = int(cfg["fps"])
	current_fps_cap = preset_fps
	Engine.max_fps = current_fps_cap

	if persist:
		_syncing_settings = true
		var sm: Node = get_node_or_null("/root/SaveManager")
		if sm != null and sm.has_method("set_setting"):
			sm.call("set_setting", "quality", current_preset)
			sm.call("set_setting", "fps_cap", current_fps_cap)
		_syncing_settings = false


func _apply_fps_internal(cap: int, persist: bool) -> void:
	var sanitized: int = 0 if cap <= 0 else clampi(cap, 15, 120)
	current_fps_cap = sanitized
	Engine.max_fps = current_fps_cap

	if persist:
		_syncing_settings = true
		var sm: Node = get_node_or_null("/root/SaveManager")
		if sm != null and sm.has_method("set_setting"):
			sm.call("set_setting", "fps_cap", current_fps_cap)
		_syncing_settings = false


func _apply_viewport_quality(scale_val: float, lod_bias: float) -> void:
	if not is_inside_tree():
		return
	var vp: Viewport = get_viewport()
	if vp == null:
		return
	vp.scaling_3d_scale = scale_val
	vp.mesh_lod_threshold = clampf(1.0 / lod_bias, 0.25, 4.0)


func _normalize_preset(preset_name: String) -> String:
	var cleaned: String = preset_name.strip_edges().to_lower()
	match cleaned:
		"low":
			return "Low"
		"high":
			return "High"
		_:
			return "Medium"


func _on_settings_changed() -> void:
	if _syncing_settings:
		return
	var sm: Node = get_node_or_null("/root/SaveManager")
	if sm == null or not sm.has_method("get_setting"):
		return
	var saved_preset: String = _normalize_preset(String(sm.call("get_setting", "quality", current_preset)))
	var saved_fps: int = int(round(float(sm.call("get_setting", "fps_cap", current_fps_cap))))
	if saved_preset != current_preset:
		_apply_preset_internal(saved_preset, false)
	if saved_fps != current_fps_cap:
		_apply_fps_internal(saved_fps, false)
