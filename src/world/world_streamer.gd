class_name WorldStreamer
extends Node3D

var _current_realm_id: String = ""
var _current_realm_root: Node3D = null
var _current_realm_data: Dictionary = {}
var _active_anchors: Array = []
var _active_forbidden_zones: Array = []
var _active_enemies: Array = []
var _active_boss: Node3D = null
var _active_checkpoints: Array = []
var _active_interactables: Array = []
var _active_portals: Array = []
var _active_side_quest_nodes: Array = []
var _side_quest_progress: Dictionary = {}
var _final_bridge_activated: bool = false


func load_realm(realm_id: String, player_ref: Node3D, ink_caster_ref: Node3D) -> Dictionary:
	unload_current_realm()

	if ink_caster_ref != null:
		if ink_caster_ref.has_method("clear_all"):
			ink_caster_ref.call("clear_all")
		elif ink_caster_ref.has_method("clear_constructs"):
			ink_caster_ref.call("clear_constructs")

	var canonical_id: String = realm_id if RealmRegistry.has_realm(realm_id) else "teravin"
	var sm: Node = get_node_or_null("/root/SaveManager")
	var is_healed: bool = false
	if sm != null and sm.has_method("is_realm_healed"):
		is_healed = bool(sm.call("is_realm_healed", canonical_id))

	var data: Dictionary = RealmBuilder.build_realm(canonical_id, is_healed, player_ref, ink_caster_ref)
	var root_node: Node3D = data.get("root", null) as Node3D
	if root_node != null:
		add_child(root_node)

	_current_realm_id = canonical_id
	_current_realm_root = root_node
	_current_realm_data = data
	_active_anchors = data.get("anchors", []) as Array
	_active_forbidden_zones = data.get("forbidden_zones", []) as Array
	_active_enemies = data.get("enemies", []) as Array
	_active_boss = data.get("boss", null) as Node3D
	_active_checkpoints = data.get("checkpoints", []) as Array
	_active_interactables = data.get("interactables", []) as Array
	_active_portals = data.get("portals", []) as Array
	_active_side_quest_nodes = data.get("side_quest_nodes", []) as Array
	_side_quest_progress.clear()
	_final_bridge_activated = false

	_restore_side_quest_visuals(sm, data.get("meta", {}) as Dictionary)

	var meta: Dictionary = data.get("meta", {}) as Dictionary
	if player_ref != null and player_ref.has_method("set_ice_traction"):
		player_ref.call("set_ice_traction", bool(meta.get("has_ice_slip", false)))

	var audio: Node = get_node_or_null("/root/ProceduralAudio")
	if audio != null and audio.has_method("set_realm_ambient"):
		audio.call("set_realm_ambient", canonical_id)

	var eb: Node = get_node_or_null("/root/EventBus")
	if eb != null and eb.has_signal("realm_loaded"):
		eb.emit_signal("realm_loaded", canonical_id, String(meta.get("name_ar", canonical_id)), is_healed)

	return data


func unload_current_realm() -> void:
	_active_anchors = []
	_active_forbidden_zones = []
	_active_enemies = []
	_active_boss = null
	_active_checkpoints = []
	_active_interactables = []
	_active_portals = []
	_active_side_quest_nodes = []
	_side_quest_progress.clear()
	_current_realm_data = {}
	_current_realm_id = ""
	_final_bridge_activated = false

	if _current_realm_root != null and is_instance_valid(_current_realm_root):
		if _current_realm_root.get_parent() == self:
			remove_child(_current_realm_root)
		_current_realm_root.queue_free()
	_current_realm_root = null


func get_current_realm_id() -> String:
	return _current_realm_id


func get_current_realm_data() -> Dictionary:
	return _current_realm_data


func get_active_anchors() -> Array:
	return _active_anchors


func get_active_forbidden_zones() -> Array:
	return _active_forbidden_zones


func get_active_enemies() -> Array:
	var live: Array = []
	for e: Variant in _active_enemies:
		if e is Node3D and is_instance_valid(e):
			live.append(e)
	_active_enemies = live
	return _active_enemies


func get_active_boss() -> Node3D:
	if _active_boss != null and is_instance_valid(_active_boss):
		return _active_boss
	return null


func get_active_portals() -> Array:
	return _active_portals


func get_active_side_quest_nodes() -> Array:
	return _active_side_quest_nodes


func spawn_nihilor_teacher_stage(player_ref: Node3D, ink_caster_ref: Node3D) -> Node3D:
	if _current_realm_id != "nihilor" or _current_realm_root == null or not is_instance_valid(_current_realm_root):
		return null
	var boss_container: Node3D = _current_realm_root.get_node_or_null("Bosses") as Node3D
	if boss_container == null:
		boss_container = _current_realm_root
	var shrine_center: Vector3 = _current_realm_data.get("final_shrine_center", Vector3(0.0, 0.2, -78.0)) as Vector3
	var teacher: Node3D = RealmBuilder.spawn_unmasked_teacher(boss_container, shrine_center, player_ref, ink_caster_ref)
	if teacher != null:
		_active_boss = teacher
		_current_realm_data["boss"] = teacher
	return teacher


func get_nearest_interact_prompt(world_pos: Vector3, max_dist: float = 3.8) -> String:
	var target: Node3D = _find_nearest_interactable(world_pos, max_dist)
	if target == null:
		return ""
	var is_ar: bool = InkUiTheme.is_arabic()
	var key: String = "prompt_ar" if is_ar else "prompt_en"
	return String(target.get_meta(key, ""))


func try_interact_near(world_pos: Vector3) -> String:
	var target: Node3D = _find_nearest_interactable(world_pos, 3.8)
	if target == null:
		return ""

	var kind: String = String(target.get_meta("interact_kind", ""))
	var eb: Node = get_node_or_null("/root/EventBus")
	var sm: Node = get_node_or_null("/root/SaveManager")

	if kind == "side_quest":
		if bool(target.get_meta("activated", false)):
			return "side_quest_already_done"
		target.set_meta("activated", true)
		var quest_id: String = String(target.get_meta("quest_id", ""))
		var target_count: int = int(target.get_meta("quest_target", 3))
		var memory_id: String = String(target.get_meta("memory_id", ""))
		var cur_prog: int = int(_side_quest_progress.get(quest_id, 0)) + 1
		_side_quest_progress[quest_id] = cur_prog
		var completed: bool = cur_prog >= target_count

		_mark_beacon_activated(target)

		if eb != null:
			if eb.has_signal("sfx_requested"):
				eb.emit_signal("sfx_requested", "heal_chime", target.global_position)
			if eb.has_signal("side_quest_updated"):
				eb.emit_signal("side_quest_updated", quest_id, cur_prog, target_count, completed)
			if eb.has_signal("status_toast"):
				var q_name: String = String(target.get_meta("prompt_ar", "مهمة جانبية"))
				var toast_msg: String = "%s (%d/%d)" % [q_name, cur_prog, target_count]
				if completed:
					toast_msg = "اكتملت: %s" % q_name
				eb.emit_signal("status_toast", toast_msg, 2.8)

		if completed and sm != null:
			if sm.has_method("complete_side_quest"):
				sm.call("complete_side_quest", quest_id)
			if not memory_id.is_empty() and sm.has_method("unlock_memory"):
				sm.call("unlock_memory", memory_id)
			if sm.has_method("save_game"):
				sm.call("save_game")
			return "side_quest_completed:%s" % quest_id
		return "side_quest:%s" % quest_id

	if kind == "portal":
		if eb != null and eb.has_signal("sfx_requested"):
			eb.emit_signal("sfx_requested", "ui_tap", target.global_position)
		return "world_map"

	if kind == "checkpoint":
		var cp_id: String = String(target.get_meta("checkpoint_id", "entry"))
		var rid: String = String(target.get_meta("realm_id", _current_realm_id))
		var cp_spawn: Vector3 = target.global_position + Vector3(0.0, 0.25, 0.0)
		if sm != null:
			if sm.has_method("set_checkpoint"):
				sm.call("set_checkpoint", rid, cp_id, cp_spawn)
			else:
				var st: Variant = sm.get("state")
				if st is Dictionary:
					var state_dict: Dictionary = st
					state_dict["current_realm"] = rid
					state_dict["checkpoint_id"] = cp_id
					state_dict["checkpoint_pos"] = [cp_spawn.x, cp_spawn.y, cp_spawn.z]
			if sm.has_method("save_game"):
				sm.call("save_game")
		if eb != null:
			if eb.has_signal("checkpoint_reached"):
				eb.emit_signal("checkpoint_reached", rid, cp_id, target.global_position)
			if eb.has_signal("sfx_requested"):
				eb.emit_signal("sfx_requested", "heal_chime", target.global_position)
			if eb.has_signal("status_toast"):
				eb.emit_signal("status_toast", "تم حفظ نقطة العبور", 2.2)
		return "checkpoint:%s" % cp_id

	if kind == "final_bridge":
		if _final_bridge_activated:
			return "final_bridge_ready"
		_final_bridge_activated = true
		if sm != null:
			if sm.has_method("set_shadow_lost"):
				sm.call("set_shadow_lost", true)
			else:
				var st2: Variant = sm.get("state")
				if st2 is Dictionary:
					var state_dict2: Dictionary = st2
					state_dict2["shadow_lost"] = true
			if sm.has_method("save_game"):
				sm.call("save_game")
		if eb != null:
			if eb.has_signal("shadow_state_changed"):
				eb.emit_signal("shadow_state_changed", "sacrificed")
			if eb.has_signal("sfx_requested"):
				eb.emit_signal("sfx_requested", "ink_solidify", target.global_position)
			if eb.has_signal("status_toast"):
				eb.emit_signal("status_toast", "تجمّد الظلّ ليصبح الجسر الأخير...", 3.5)
		return "final_bridge"

	return ""


func _find_nearest_interactable(world_pos: Vector3, max_dist: float) -> Node3D:
	var best: Node3D = null
	var best_d: float = max_dist
	for item: Variant in _active_interactables:
		if not (item is Node3D) or not is_instance_valid(item):
			continue
		var node: Node3D = item as Node3D
		if String(node.get_meta("interact_kind", "")) == "side_quest" and bool(node.get_meta("activated", false)):
			continue
		var d: float = node.global_position.distance_to(world_pos)
		if d < best_d:
			best_d = d
			best = node
	return best


func _mark_beacon_activated(target: Node3D) -> void:
	var beacon: Variant = target.get_meta("beacon_node", null)
	if beacon is MeshInstance3D and is_instance_valid(beacon):
		var mi: MeshInstance3D = beacon as MeshInstance3D
		mi.material_override = InkMeshBuilder.make_seal_material(Color("#4d7c70"))
		mi.scale = Vector3(1.25, 1.25, 1.25)


func _restore_side_quest_visuals(sm: Node, meta: Dictionary) -> void:
	if sm == null:
		return
	var st: Variant = sm.get("state")
	if not (st is Dictionary):
		return
	var state_dict: Dictionary = st
	var completed_list: Array = state_dict.get("completed_side_quests", []) as Array
	var quest_id: String = String(meta.get("side_quest_id", ""))
	if quest_id.is_empty() or not completed_list.has(quest_id):
		return
	_side_quest_progress[quest_id] = int(meta.get("side_quest_target", 3))
	for node_v: Variant in _active_side_quest_nodes:
		if node_v is Node3D and is_instance_valid(node_v):
			var n: Node3D = node_v as Node3D
			n.set_meta("activated", true)
			_mark_beacon_activated(n)
