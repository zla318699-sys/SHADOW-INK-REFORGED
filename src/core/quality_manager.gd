extends Node

## Graphics quality preset & FPS cap manager for desktop iGPU (512 MB VRAM) and mobile GPUs.
## Supports Low / Balanced (with "Medium" alias for backward compatibility) / High.
## Controls Viewport.scaling_3d_scale, mesh_lod_threshold, grain, particles, shadows, and Engine.max_fps.

const PRESETS: Dictionary = {
	"Low": {
		"name": "Low",
		"scale": 0.75,
		"fps": 30,
		"grain": false,
		"particle_mult": 0.4,
		"lod_bias": 0.7,
		"shadows": false,
		"shadow_distance": 18.0,
		"shadow_mode": DirectionalLight3D.SHADOW_ORTHOGONAL,
	},
	"Balanced": {
		"name": "Balanced",
		"scale": 0.90,
		"fps": 30,
		"grain": true,
		"particle_mult": 0.75,
		"lod_bias": 1.0,
		"shadows": true,
		"shadow_distance": 36.0,
		"shadow_mode": DirectionalLight3D.SHADOW_ORTHOGONAL,
	},
	"Medium": {
		"name": "Balanced",
		"scale": 0.90,
		"fps": 30,
		"grain": true,
		"particle_mult": 0.75,
		"lod_bias": 1.0,
		"shadows": true,
		"shadow_distance": 36.0,
		"shadow_mode": DirectionalLight3D.SHADOW_ORTHOGONAL,
	},
	"High": {
		"name": "High",
		"scale": 1.0,
		"fps": 60,
		"grain": true,
		"particle_mult": 1.0,
		"lod_bias": 1.35,
		"shadows": true,
		"shadow_distance": 58.0,
		"shadow_mode": DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS,
	},
}

var current_preset: String = "Balanced"
var current_fps_cap: int = 30
var _syncing_settings: bool = false


func _ready() -> void:
	var saved_preset: String = "Balanced"
	var saved_fps: int = 30
	var sm: Node = get_node_or_null("/root/SaveManager")
	if sm != null and sm.has_method("get_setting"):
		saved_preset = String(sm.call("get_setting", "quality", "Balanced"))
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
	var raw: Variant = PRESETS.get(current_preset, PRESETS["Balanced"])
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
	var cfg: Dictionary = PRESETS.get(current_preset, PRESETS["Balanced"]) as Dictionary
	return bool(cfg["grain"])


func is_shadows_enabled() -> bool:
	var cfg: Dictionary = PRESETS.get(current_preset, PRESETS["Balanced"]) as Dictionary
	return bool(cfg.get("shadows", true))


func get_shadow_distance() -> float:
	var cfg: Dictionary = PRESETS.get(current_preset, PRESETS["Balanced"]) as Dictionary
	return float(cfg.get("shadow_distance", 36.0))


func get_particle_multiplier() -> float:
	var cfg: Dictionary = PRESETS.get(current_preset, PRESETS["Balanced"]) as Dictionary
	return float(cfg["particle_mult"])


func get_lod_bias() -> float:
	var cfg: Dictionary = PRESETS.get(current_preset, PRESETS["Balanced"]) as Dictionary
	return float(cfg["lod_bias"])


func apply_shadow_settings_to_tree(root_node: Node = null) -> void:
	if not is_inside_tree():
		return
	var target: Node = root_node if root_node != null else get_tree().current_scene
	if target == null:
		return
	var cfg: Dictionary = PRESETS.get(current_preset, PRESETS["Balanced"]) as Dictionary
	var enabled: bool = bool(cfg.get("shadows", true))
	var max_dist: float = float(cfg.get("shadow_distance", 36.0))
	var mode: int = int(cfg.get("shadow_mode", DirectionalLight3D.SHADOW_ORTHOGONAL))
	_update_directional_lights_recursive(target, enabled, max_dist, mode)


func _update_directional_lights_recursive(node: Node, enabled: bool, max_dist: float, mode: int) -> void:
	if node is DirectionalLight3D:
		var dl: DirectionalLight3D = node as DirectionalLight3D
		dl.shadow_enabled = enabled
		dl.directional_shadow_max_distance = max_dist
		dl.directional_shadow_mode = mode as DirectionalLight3D.ShadowMode
	for ch: Node in node.get_children():
		_update_directional_lights_recursive(ch, enabled, max_dist, mode)


func _apply_preset_internal(preset_name: String, persist: bool) -> void:
	var normalized: String = _normalize_preset(preset_name)
	current_preset = normalized
	var cfg: Dictionary = PRESETS[current_preset] as Dictionary

	var scale_val: float = clampf(float(cfg["scale"]), 0.5, 1.0)
	var lod_bias: float = maxf(float(cfg["lod_bias"]), 0.25)
	_apply_viewport_quality(scale_val, lod_bias)
	apply_shadow_settings_to_tree()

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
		"balanced", "medium", "med":
			return "Balanced"
		_:
			return "Balanced"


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
