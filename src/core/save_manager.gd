extends Node

## Atomic JSON save manager with SHA-256 integrity verification and .bak recovery.
## Strictly offline; supports isolated QA testing via override_path.

const SAVE_VERSION: int = 2
const DEFAULT_PATH: String = "user://shadow_ink_save_v2.json"
const REALM_ORDER: Array[String] = [
	"teravin",
	"drazora",
	"noxil",
	"silora",
	"ignar",
	"blovin",
	"anivora",
	"mekavor",
	"nihilor",
]

var override_path: String = ""
var state: Dictionary = {}


func _init() -> void:
	state = default_state()


func _ready() -> void:
	var target_path: String = get_save_path()
	if FileAccess.file_exists(target_path) or FileAccess.file_exists(target_path + ".bak"):
		load_game()


func default_state() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"current_realm": "teravin",
		"checkpoint_id": "entry",
		"checkpoint_pos": [0.0, 0.2, 8.0],
		"healed_realms": [],
		"defeated_bosses": [],
		"unlocked_abilities": [],
		"completed_side_quests": [],
		"unlocked_memories": [],
		"shadow_lost": false,
		"settings": {
			"lang": "ar",
			"quality": "Medium",
			"fps_cap": 30,
			"left_handed": false,
			"button_scale": 1.0,
			"camera_sens": 1.0,
			"reduce_shake": false,
			"haptics": true,
			"sfx_volume": 0.85,
		},
	}


func get_save_path() -> String:
	if not override_path.is_empty():
		return override_path
	return DEFAULT_PATH


func has_save() -> bool:
	var target_path: String = get_save_path()
	return FileAccess.file_exists(target_path)


func new_game() -> void:
	state = default_state()
	_emit_settings_changed()


func delete_save() -> void:
	var target_path: String = get_save_path()
	var paths: Array[String] = [target_path, target_path + ".tmp", target_path + ".bak"]
	for p: String in paths:
		var abs_p: String = ProjectSettings.globalize_path(p)
		if FileAccess.file_exists(abs_p):
			DirAccess.remove_absolute(abs_p)


func save_game() -> Error:
	var target_path: String = get_save_path()
	var tmp_path: String = target_path + ".tmp"
	var bak_path: String = target_path + ".bak"

	var abs_target: String = ProjectSettings.globalize_path(target_path)
	var abs_tmp: String = ProjectSettings.globalize_path(tmp_path)
	var abs_bak: String = ProjectSettings.globalize_path(bak_path)

	var parent_dir: String = abs_target.get_base_dir()
	if not parent_dir.is_empty():
		var mk_err: Error = DirAccess.make_dir_recursive_absolute(parent_dir)
		if mk_err != OK and mk_err != ERR_ALREADY_EXISTS:
			return mk_err

	var normalized: Dictionary = _normalize_state(state)
	state = normalized
	var digest: String = _compute_payload_sha256(normalized)
	var envelope: Dictionary = {
		"payload": normalized,
		"sha256": digest,
	}
	var serialized: String = JSON.stringify(envelope, "\t", true)

	var write_err: Error = _write_text_file(abs_tmp, serialized)
	if write_err != OK:
		return write_err

	if FileAccess.file_exists(abs_target):
		var existing: Dictionary = _try_read_valid_save(abs_target)
		if not existing.is_empty():
			var existing_text: String = FileAccess.get_file_as_string(abs_target)
			if not existing_text.is_empty():
				_write_text_file(abs_bak, existing_text)

	var rename_err: Error = DirAccess.rename_absolute(abs_tmp, abs_target)
	if rename_err != OK and FileAccess.file_exists(abs_target):
		DirAccess.remove_absolute(abs_target)
		rename_err = DirAccess.rename_absolute(abs_tmp, abs_target)

	if rename_err != OK:
		if FileAccess.file_exists(abs_tmp):
			DirAccess.remove_absolute(abs_tmp)
		return rename_err

	if not FileAccess.file_exists(abs_bak):
		_write_text_file(abs_bak, serialized)

	return OK


func load_game() -> bool:
	var target_path: String = get_save_path()
	var bak_path: String = target_path + ".bak"
	var abs_target: String = ProjectSettings.globalize_path(target_path)
	var abs_bak: String = ProjectSettings.globalize_path(bak_path)

	var loaded_primary: Dictionary = _try_read_valid_save(abs_target)
	if not loaded_primary.is_empty():
		state = loaded_primary
		_emit_settings_changed()
		return true

	var loaded_backup: Dictionary = _try_read_valid_save(abs_bak)
	if not loaded_backup.is_empty():
		state = loaded_backup
		_emit_settings_changed()
		return true

	return false


func set_setting(k: String, v: Variant) -> void:
	var settings_dict: Dictionary = _ensure_settings_dict()
	settings_dict[k] = v
	_emit_settings_changed()


func get_setting(k: String, default_val: Variant = null) -> Variant:
	var settings_dict: Dictionary = _ensure_settings_dict()
	if settings_dict.has(k):
		return settings_dict[k]
	return default_val


func unlock_ability(id: String) -> void:
	if id.is_empty():
		return
	var abilities: Array = _ensure_array("unlocked_abilities")
	if not abilities.has(id):
		abilities.append(id)


func has_ability(id: String) -> bool:
	if id.is_empty():
		return false
	var abilities: Array = _ensure_array("unlocked_abilities")
	return abilities.has(id)


func mark_realm_healed(realm_id: String, boss_id: String = "", ability_id: String = "") -> void:
	if not realm_id.is_empty():
		var healed: Array = _ensure_array("healed_realms")
		if not healed.has(realm_id):
			healed.append(realm_id)
	if not boss_id.is_empty():
		var bosses: Array = _ensure_array("defeated_bosses")
		if not bosses.has(boss_id):
			bosses.append(boss_id)
	if not ability_id.is_empty():
		unlock_ability(ability_id)


func is_realm_healed(realm_id: String) -> bool:
	if realm_id.is_empty():
		return false
	var healed: Array = _ensure_array("healed_realms")
	return healed.has(realm_id)


func is_realm_unlocked(realm_id: String) -> bool:
	var idx: int = REALM_ORDER.find(realm_id)
	if idx < 0:
		return false
	if idx == 0:
		return true
	if is_realm_healed(realm_id):
		return true
	var prev_realm: String = REALM_ORDER[idx - 1]
	return is_realm_healed(prev_realm)


func complete_side_quest(qid: String) -> void:
	if qid.is_empty():
		return
	var quests: Array = _ensure_array("completed_side_quests")
	if not quests.has(qid):
		quests.append(qid)


func is_side_quest_completed(qid: String) -> bool:
	if qid.is_empty():
		return false
	var quests: Array = _ensure_array("completed_side_quests")
	return quests.has(qid)


func unlock_memory(mid: String) -> void:
	if mid.is_empty():
		return
	var memories: Array = _ensure_array("unlocked_memories")
	if not memories.has(mid):
		memories.append(mid)


func has_memory(mid: String) -> bool:
	if mid.is_empty():
		return false
	var memories: Array = _ensure_array("unlocked_memories")
	return memories.has(mid)


func is_boss_defeated(boss_id: String) -> bool:
	if boss_id.is_empty():
		return false
	var bosses: Array = _ensure_array("defeated_bosses")
	return bosses.has(boss_id)


func set_checkpoint(realm_id: String, checkpoint_id: String, pos: Vector3) -> void:
	if not realm_id.is_empty():
		state["current_realm"] = realm_id
	if not checkpoint_id.is_empty():
		state["checkpoint_id"] = checkpoint_id
	state["checkpoint_pos"] = [pos.x, pos.y, pos.z]


func get_checkpoint_vector() -> Vector3:
	var raw: Variant = state.get("checkpoint_pos", [0.0, 0.2, 8.0])
	if raw is Array:
		var arr: Array = raw as Array
		if arr.size() >= 3:
			return Vector3(float(arr[0]), float(arr[1]), float(arr[2]))
	return Vector3(0.0, 0.2, 8.0)


func set_shadow_lost(lost: bool) -> void:
	state["shadow_lost"] = lost


func is_shadow_lost() -> bool:
	return bool(state.get("shadow_lost", false))


func get_realm_order() -> Array[String]:
	return REALM_ORDER.duplicate()


func _ensure_settings_dict() -> Dictionary:
	var raw: Variant = state.get("settings", null)
	if raw is Dictionary:
		return raw as Dictionary
	var def_all: Dictionary = default_state()
	var def_settings: Dictionary = (def_all["settings"] as Dictionary).duplicate(true)
	state["settings"] = def_settings
	return def_settings


func _ensure_array(key: String) -> Array:
	var raw: Variant = state.get(key, null)
	if raw is Array:
		return raw as Array
	var created: Array = []
	state[key] = created
	return created


func _emit_settings_changed() -> void:
	var bus: Node = get_node_or_null("/root/EventBus")
	if bus != null and bus.has_signal("settings_changed"):
		bus.emit_signal("settings_changed")


func _write_text_file(abs_path: String, text: String) -> Error:
	var f: FileAccess = FileAccess.open(abs_path, FileAccess.WRITE)
	if f == null:
		return FileAccess.get_open_error()
	f.store_string(text)
	f.flush()
	f.close()
	return OK


func _try_read_valid_save(abs_path: String) -> Dictionary:
	if not FileAccess.file_exists(abs_path):
		return {}
	var raw_text: String = FileAccess.get_file_as_string(abs_path)
	if raw_text.is_empty():
		return {}

	var parsed: Variant = JSON.parse_string(raw_text)
	if not (parsed is Dictionary):
		return {}
	var envelope: Dictionary = parsed as Dictionary
	if not envelope.has("payload") or not envelope.has("sha256"):
		return {}

	var payload_var: Variant = envelope.get("payload", null)
	var stored_hash_var: Variant = envelope.get("sha256", "")
	if not (payload_var is Dictionary) or not (stored_hash_var is String):
		return {}

	var payload: Dictionary = payload_var as Dictionary
	var stored_hash: String = String(stored_hash_var).strip_edges().to_lower()
	if stored_hash.length() != 64:
		return {}

	var ver_var: Variant = payload.get("version", -1)
	if not (ver_var is int or ver_var is float):
		return {}
	if int(round(float(ver_var))) != SAVE_VERSION:
		return {}

	var computed_hash: String = _compute_payload_sha256(payload)
	if computed_hash != stored_hash:
		return {}

	return _normalize_state(payload)


func _normalize_state(raw_state: Dictionary) -> Dictionary:
	var base: Dictionary = default_state()
	var merged: Dictionary = base.duplicate(true)

	merged["version"] = SAVE_VERSION
	merged["current_realm"] = String(raw_state.get("current_realm", base["current_realm"]))
	merged["checkpoint_id"] = String(raw_state.get("checkpoint_id", base["checkpoint_id"]))
	merged["shadow_lost"] = bool(raw_state.get("shadow_lost", false))

	var pos_raw: Variant = raw_state.get("checkpoint_pos", base["checkpoint_pos"])
	if pos_raw is Array and (pos_raw as Array).size() >= 3:
		var pos_arr: Array = pos_raw as Array
		merged["checkpoint_pos"] = [float(pos_arr[0]), float(pos_arr[1]), float(pos_arr[2])]

	var list_keys: Array[String] = [
		"healed_realms",
		"defeated_bosses",
		"unlocked_abilities",
		"completed_side_quests",
		"unlocked_memories",
	]
	for list_key: String in list_keys:
		var items_raw: Variant = raw_state.get(list_key, [])
		var clean_list: Array = []
		if items_raw is Array:
			for item: Variant in (items_raw as Array):
				var s: String = String(item)
				if not s.is_empty() and not clean_list.has(s):
					clean_list.append(s)
		merged[list_key] = clean_list

	var settings_base: Dictionary = (base["settings"] as Dictionary).duplicate(true)
	var settings_raw: Variant = raw_state.get("settings", null)
	if settings_raw is Dictionary:
		var src_settings: Dictionary = settings_raw as Dictionary
		for sk_var: Variant in src_settings.keys():
			var sk: String = String(sk_var)
			settings_base[sk] = src_settings[sk_var]
	settings_base["lang"] = String(settings_base.get("lang", "ar"))
	settings_base["quality"] = String(settings_base.get("quality", "Medium"))
	settings_base["fps_cap"] = int(round(float(settings_base.get("fps_cap", 30))))
	settings_base["left_handed"] = bool(settings_base.get("left_handed", false))
	settings_base["button_scale"] = float(settings_base.get("button_scale", 1.0))
	settings_base["camera_sens"] = float(settings_base.get("camera_sens", 1.0))
	settings_base["reduce_shake"] = bool(settings_base.get("reduce_shake", false))
	settings_base["haptics"] = bool(settings_base.get("haptics", true))
	settings_base["sfx_volume"] = float(settings_base.get("sfx_volume", 0.85))
	merged["settings"] = settings_base

	return merged


func _compute_payload_sha256(payload: Dictionary) -> String:
	var canonical: String = _canonical_json(payload)
	return canonical.sha256_text()


func _canonical_json(value: Variant) -> String:
	var t: int = typeof(value)
	match t:
		TYPE_NIL:
			return "null"
		TYPE_BOOL:
			return "true" if bool(value) else "false"
		TYPE_INT:
			return str(int(value))
		TYPE_FLOAT:
			var f: float = float(value)
			if is_nan(f) or is_inf(f):
				return "0"
			var rounded: float = round(f)
			if absf(f - rounded) < 0.000001 and absf(f) < 1000000000000.0:
				return str(int(rounded))
			return String.num(f, 6)
		TYPE_STRING, TYPE_STRING_NAME:
			return JSON.stringify(String(value))
		TYPE_ARRAY:
			var arr: Array = value as Array
			var parts: PackedStringArray = PackedStringArray()
			parts.resize(arr.size())
			for i: int in range(arr.size()):
				parts[i] = _canonical_json(arr[i])
			return "[" + ",".join(parts) + "]"
		TYPE_DICTIONARY:
			var dict: Dictionary = value as Dictionary
			var keys: Array[String] = []
			for k_var: Variant in dict.keys():
				keys.append(String(k_var))
			keys.sort()
			var pairs: PackedStringArray = PackedStringArray()
			pairs.resize(keys.size())
			for i: int in range(keys.size()):
				var k: String = keys[i]
				var v: Variant = dict[k] if dict.has(k) else null
				pairs[i] = JSON.stringify(k) + ":" + _canonical_json(v)
			return "{" + ",".join(pairs) + "}"
		_:
			return JSON.stringify(str(value))
