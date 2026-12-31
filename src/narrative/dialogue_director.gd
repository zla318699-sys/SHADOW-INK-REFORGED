class_name DialogueDirector
extends Node

var _shown_beats: Dictionary = {}
var _queued_beats: Array[String] = []


func _ready() -> void:
	var eb: Node = get_node_or_null("/root/EventBus")
	if eb != null:
		if eb.has_signal("realm_loaded") and not eb.is_connected("realm_loaded", Callable(self, "_on_realm_loaded")):
			eb.connect("realm_loaded", Callable(self, "_on_realm_loaded"))
		if eb.has_signal("boss_encounter_started") and not eb.is_connected("boss_encounter_started", Callable(self, "_on_boss_encounter_started")):
			eb.connect("boss_encounter_started", Callable(self, "_on_boss_encounter_started"))
		if eb.has_signal("boss_healed") and not eb.is_connected("boss_healed", Callable(self, "_on_boss_healed")):
			eb.connect("boss_healed", Callable(self, "_on_boss_healed"))


func play_beat(beat_id: String, force: bool = false) -> bool:
	if beat_id.is_empty():
		return false
	if not force and _shown_beats.has(beat_id):
		return false

	var lang: String = _get_lang()
	var beat: Dictionary = StoryDatabase.get_beat(beat_id, lang)
	var lines: Array = beat.get("lines", []) as Array
	if lines.is_empty():
		return false

	_shown_beats[beat_id] = true

	var mem_id: String = String(beat.get("memory_id", ""))
	if not mem_id.is_empty():
		_unlock_memory_in_save(mem_id)

	var speaker: String = String(beat.get("speaker", beat.get("speaker_ar", "")))
	var eb: Node = get_node_or_null("/root/EventBus")
	if eb != null and eb.has_signal("dialogue_requested"):
		eb.emit_signal("dialogue_requested", lines, speaker)
		return true
	return false


func play_guardian_pre_fight(realm_id: String, force: bool = false) -> bool:
	return play_beat("pre_%s" % realm_id, force)


func play_guardian_post_heal(realm_id: String, force: bool = false) -> bool:
	if realm_id == "nihilor":
		return play_beat("post_nihilor_dragon", force)
	return play_beat("post_%s" % realm_id, force)


func play_opening_sequence(force: bool = false) -> bool:
	if not force and _shown_beats.has("opening_awakening"):
		return false
	_queued_beats.append("teacher_guidance")
	return play_beat("opening_awakening", force)


func play_final_bridge_sequence() -> bool:
	return play_beat("nihilor_final_bridge", true)


func play_teacher_unmask_sequence() -> bool:
	return play_beat("nihilor_teacher_unmask", true)


func play_ending_sequence() -> bool:
	return play_beat("nihilor_ending_victory", true)


func notify_dialogue_finished() -> void:
	if _queued_beats.is_empty():
		return
	var next_id: String = _queued_beats.pop_front()
	play_beat(next_id, false)


func unlock_village_memory(memory_id: String) -> bool:
	if memory_id.is_empty():
		return false
	_unlock_memory_in_save(memory_id)
	var lang: String = _get_lang()
	var entry: Dictionary = StoryDatabase.get_memory_entry(memory_id, lang)
	if entry.is_empty():
		return false
	var eb: Node = get_node_or_null("/root/EventBus")
	if eb != null and eb.has_signal("dialogue_requested"):
		var lines: Array[String] = [String(entry.get("text", ""))]
		eb.emit_signal("dialogue_requested", lines, String(entry.get("title", "")))
		return true
	return false


func has_shown(beat_id: String) -> bool:
	return _shown_beats.has(beat_id)


func reset_shown_beats() -> void:
	_shown_beats.clear()
	_queued_beats.clear()


func _on_realm_loaded(realm_id: String, _display_name_ar: String, is_healed: bool) -> void:
	if is_healed:
		return
	var p: Node = get_parent()
	if p != null and p.has_method("is_in_gameplay") and not bool(p.call("is_in_gameplay")):
		return
	if realm_id == "teravin" and not _shown_beats.has("opening_awakening"):
		play_opening_sequence(false)
	elif realm_id == "noxil" and not _shown_beats.has("masked_watcher_noxil"):
		play_beat("masked_watcher_noxil", false)
	elif realm_id == "anivora" and not _shown_beats.has("masked_watcher_anivora"):
		play_beat("masked_watcher_anivora", false)


func _on_boss_encounter_started(boss_id: String, _display_name_ar: String, _max_hp: float) -> void:
	if boss_id == "unmasked_teacher":
		play_beat("nihilor_teacher_unmask", false)
		return
	for rid: String in RealmRegistry.REALM_ORDER:
		var meta: Dictionary = RealmRegistry.get_realm_meta(rid)
		if String(meta.get("boss_id", "")) == boss_id:
			play_guardian_pre_fight(rid, false)
			return


func _on_boss_healed(_boss_id: String, realm_id: String, _unlocked_ability: String) -> void:
	play_guardian_post_heal(realm_id, false)


func _unlock_memory_in_save(memory_id: String) -> void:
	var sm: Node = get_node_or_null("/root/SaveManager")
	if sm != null and sm.has_method("unlock_memory"):
		sm.call("unlock_memory", memory_id)


func _get_lang() -> String:
	var lm: Node = get_node_or_null("/root/LocalizationManager")
	if lm != null and lm.has_method("get_lang"):
		return String(lm.call("get_lang"))
	return "ar"
