extends Node

## Mobile-first haptic feedback manager with cooldown throttling and SaveManager gating.
## Calls Input.vibrate_handheld() exclusively on mobile platforms while returning triggered ms.

const COOLDOWN_SEC: float = 0.08
const PATTERNS: Dictionary = {
	"parry": 35,
	"heavy_impact": 55,
	"damage": 70,
	"shadow_activate": 25,
	"blovin_tremor": 45,
	"boss_intro": 80,
	"ink_draw": 15,
}

var _last_trigger_sec: float = -10.0


func _ready() -> void:
	var bus: Node = get_node_or_null("/root/EventBus")
	if bus != null and bus.has_signal("haptic_requested"):
		var cb: Callable = Callable(self, "_on_haptic_requested")
		if not bus.is_connected("haptic_requested", cb):
			bus.connect("haptic_requested", cb)


func trigger(pattern_id: String) -> int:
	if not is_haptics_enabled():
		return 0
	if not PATTERNS.has(pattern_id):
		return 0
	var duration_ms: int = int(PATTERNS[pattern_id])
	if duration_ms <= 0:
		return 0

	var now_sec: float = float(Time.get_ticks_usec()) / 1000000.0
	if (now_sec - _last_trigger_sec) < COOLDOWN_SEC:
		return 0
	_last_trigger_sec = now_sec

	if _is_mobile_platform():
		Input.vibrate_handheld(duration_ms)
	return duration_ms


func is_haptics_enabled() -> bool:
	var sm: Node = get_node_or_null("/root/SaveManager")
	if sm != null and sm.has_method("get_setting"):
		var enabled_var: Variant = sm.call("get_setting", "haptics", true)
		return bool(enabled_var)
	return true


func get_pattern_ms(pattern_id: String) -> int:
	if PATTERNS.has(pattern_id):
		return int(PATTERNS[pattern_id])
	return 0


func reset_cooldown() -> void:
	_last_trigger_sec = -10.0


func _is_mobile_platform() -> bool:
	var os_name: String = OS.get_name()
	return os_name == "Android" or os_name == "iOS" or OS.has_feature("mobile")


func _on_haptic_requested(pattern_id: String) -> void:
	trigger(pattern_id)
