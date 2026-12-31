extends Node

## Arabic-first RTL + English localization manager with safe NotoSansArabic font loading.
## Strictly offline; syncs with SaveManager and EventBus when present.

const FONT_PATH: String = "res://assets/fonts/NotoSansArabic.ttf"

var arabic_font: FontFile = null
var current_lang: String = "ar"
var _syncing_lang: bool = false

var _strings: Dictionary = {
	"ar": {
		# Title & Main Menu
		"app_title": "ظلّ الحبر",
		"app_subtitle": "ملحمة المحارب والظل عبر العوالم التسعة",
		"menu_new_game": "رحلة جديدة",
		"menu_continue": "متابعة الرحلة",
		"menu_world_map": "خريطة العوالم",
		"menu_settings": "الإعدادات",
		"menu_credits": "فريق العمل والمصادر",
		"menu_quit": "خروج",
		"menu_resume": "استئناف",
		"menu_save_now": "حفظ الآن",
		"menu_return_title": "العودة للقائمة الرئيسية",
		"menu_back": "رجوع",
		"menu_close": "إغلاق",
		"menu_retry": "المحاولة مجدداً",
		"menu_next": "التالي",
		"menu_skip": "تخطي",
		"menu_travel": "ارتحال",
		"menu_play": "ابدأ",
		"menu_paused": "اللعبة متوقفة مؤقتاً",

		# HUD & Status
		"hud_health": "الصحة",
		"hud_ink": "طاقة الحبر",
		"hud_stamina": "التحمّل",
		"hud_shadow": "الظل",
		"hud_shadow_following": "الظل: ملازم",
		"hud_shadow_anchoring": "الظل: يثبّت الحبر",
		"hud_shadow_attacking": "الظل: ينقضّ",
		"hud_shadow_suppressed": "الظل: مقيّد بالكسوف",
		"hud_shadow_sacrificed": "الظل: خُلد في الجسر الأخير",
		"hud_construct_bridge": "جسر الحبر",
		"hud_construct_barrier": "حاجز الحبر",
		"hud_pause": "إيقاف",
		"hud_map": "العوالم",
		"hud_abilities": "القدرات",
		"hud_quest": "المهمة الجانبية",
		"hud_phase": "المرحلة",
		"hud_healed": "مُعافى",
		"hud_locked": "مغلق",
		"hud_active": "نشط",
		"hud_unlocked": "مفتوح",
		"hud_checkpoint": "نقطة حفظ",
		"hud_fps": "إطار/ث",
		"hud_progress": "التقدّم",
		"hud_healed_count": "العوالم المعافاة",
		"hud_memories": "ذكريات القرية",

		# Controls & Touch HUD
		"ctrl_light_attack": "ضربة",
		"ctrl_heavy_attack": "ضربة ثقيلة",
		"ctrl_dodge": "مراوغة",
		"ctrl_guard": "صد",
		"ctrl_parry": "صد متقن",
		"ctrl_jump": "قفز",
		"ctrl_shadow": "الظل",
		"ctrl_lock_on": "تركيز",
		"ctrl_interact": "تفاعل",
		"ctrl_ink_draw": "رسم الحبر",
		"ctrl_ink_draw_hint": "اسحب بالإصبع لرسم جسر أو حاجز حبر",

		# Settings
		"settings_title": "الإعدادات",
		"settings_quality": "جودة الرسوم",
		"settings_quality_low": "منخفضة",
		"settings_quality_medium": "متوسطة",
		"settings_quality_high": "عالية",
		"settings_fps_cap": "حد الإطارات",
		"settings_lang": "اللغة",
		"settings_lang_ar": "العربية",
		"settings_lang_en": "English",
		"settings_left_handed": "تخطيط اليد اليسرى",
		"settings_button_scale": "حجم أزرار اللمس",
		"settings_camera_sens": "حساسية الكاميرا",
		"settings_reduce_shake": "تقليل اهتزاز الشاشة",
		"settings_haptics": "الاهتزاز اللمسي",
		"settings_sfx_volume": "مستوى المؤثرات الصوتية",
		"settings_on": "مفعّل",
		"settings_off": "معطّل",
		"settings_saved": "تم حفظ التقدّم بنجاح",

		# Combat & Ink Toasts
		"toast_saved": "تم حفظ الرحلة في السجل",
		"toast_checkpoint": "تم تفعيل نقطة الراحة والحفظ",
		"toast_parry": "صدٌّ متقن! فرصة هجوم مضاد",
		"toast_heavy_break": "انكسر دفاع الخصم!",
		"toast_ink_too_short": "خط الحبر قصير جداً",
		"toast_ink_too_long": "خط الحبر أطول من المدى المتاح",
		"toast_ink_steep": "المنحدر شديد لتثبيت الحبر",
		"toast_ink_forbidden": "لا يمكن تثبيت الحبر في هذه البقعة",
		"toast_ink_no_energy": "طاقة الحبر غير كافية",
		"toast_ink_cooldown": "انتظر لحظة قبل الرسم مجدداً",
		"toast_ink_shadow_suppressed": "الظل مقيّد بالكسوف ولا يستطيع تثبيت الحبر",
		"toast_ink_shadow_lost": "غاب الظل… لم يبقَ إلا نصلُك",
		"toast_bridge_formed": "ثبّت الظل جسر الحبر",
		"toast_barrier_formed": "ارتفع حاجز الحبر",
		"toast_guardian_healed": "تطهّر الجرح وعاد الحارس إلى سكينته",
		"toast_realm_unlocked": "انفتح الطريق إلى عالم جديد",
		"toast_quest_complete": "اكتملت المهمة الجانبية",
		"toast_memory_unlocked": "استعدتَ ذكرى من القرية المفقودة",
		"toast_shadow_sacrificed": "تحوّل الظل إلى الجسر الأخير… ولن يعود",
		"toast_blovin_tremor": "اهتزّت قمم بلوڤين تحت قدميك",

		# Death, Victory & Credits
		"death_title": "تبدّد الحبر",
		"death_subtitle": "نهوضك يبدأ من آخر نقطة سكون",
		"victory_title": "انكشف القناع واكتملت الصفحة",
		"victory_subtitle": "هزمتَ المعلّم بنصلك وحدك بعد أن خُلد ظلّك في الجسر الأخير",
		"credits_title": "ظلّ الحبر — المصادر والترخيص",
		"credits_body": "محرك Godot 4.8 (MIT) • خط Noto Sans Arabic (SIL OFL-1.1) • مجسم المحارب الأصلي • مؤثرات صوتية ومظلّلات حبر إجرائية 100% دون موسيقى أو اتصال بالشبكة.",

		# Abilities (8 Guardian Rewards)
		"ability_barrier_parry": "حاجز الصدّ الحبري",
		"ability_barrier_parry_desc": "تشكيل حاجز حبر سريع يعترض القذائف ويعزّز نافذة الصدّ.",
		"ability_extended_bridge": "الجسر الممتد",
		"ability_extended_bridge_desc": "يضاعف مدى جسور الحبر لعبور الهوّات الواسعة.",
		"ability_shadow_lunge": "انقضاضة الظل",
		"ability_shadow_lunge_desc": "ينفصل الظل ليندفع نحو الأعداء ويكسر توازنهم.",
		"ability_shadow_step": "خطوة الظل",
		"ability_shadow_step_desc": "مراوغة أبعد وأسرع بوميض الحبر عبر العواصف.",
		"ability_heavy_cleave": "الضربة القاصمة",
		"ability_heavy_cleave_desc": "ضربة ثقيلة مشبعة بالحبر تحطّم الدروع والحراس المدرّعين.",
		"ability_frost_anchor": "مرساة الصقيع",
		"ability_frost_anchor_desc": "يثبّت الحبر خطواتك فوق الجليد والهزّات الأرضية.",
		"ability_blade_shadow_union": "اتحاد النصل والظل",
		"ability_blade_shadow_union_desc": "تتناغم ضربات السيف والظل بضرر مضاعف واستعادة أسرع للحبر.",
		"ability_dual_construct": "التشكيل المزدوج",
		"ability_dual_construct_desc": "الحفاظ على جسر حبر وحاجز حبر معاً في الوقت نفسه.",

		# 9 Canonical Realms
		"realm_teravin": "تيراڤين",
		"realm_drazora": "درازورا",
		"realm_noxil": "نوكسيل",
		"realm_silora": "سيلورا",
		"realm_ignar": "إجنار",
		"realm_blovin": "بلوڤين",
		"realm_anivora": "أنيڤورا",
		"realm_mekavor": "ميكاڤور",
		"realm_nihilor": "نيهيلور",
		"teravin": "تيراڤين",
		"drazora": "درازورا",
		"noxil": "نوكسيل",
		"silora": "سيلورا",
		"ignar": "إجنار",
		"blovin": "بلوڤين",
		"anivora": "أنيڤورا",
		"mekavor": "ميكاڤور",
		"nihilor": "نيهيلور",

		# Realm Subtitles
		"realm_teravin_sub": "مرتفعات الصنوبر والريح الهادئة",
		"realm_drazora_sub": "أجراف الجسور المقطوعة",
		"realm_noxil_sub": "غابة الخيزران والكسوف الصامت",
		"realm_silora_sub": "مدرّجات اللوتس وعاصفة القصب",
		"realm_ignar_sub": "فوّهة الرماد والحدادة المشتعلة",
		"realm_blovin_sub": "قمم الصقيع وارتعاش الجليد",
		"realm_anivora_sub": "أطلال القرية والذكرى المحفورة",
		"realm_mekavor_sub": "مدرّجات الأختام والتروس السماوية",
		"realm_nihilor_sub": "الصفحة البيضاء… آخر العوالم",

		# Bosses & Guardians
		"boss_arvan": "أرفان — حارس الريح",
		"boss_valzar": "ڤالزار — عملاق الجرف",
		"boss_nothir": "نوثير — ناسج الكسوف",
		"boss_ilarion": "إيلاريون — عاصفة القصب",
		"boss_kalith": "كاليث — حدّاد الرماد",
		"boss_morvan": "مورڤان — حارس الصقيع",
		"boss_anivora_warden": "حارس أطلال أنيڤورا",
		"boss_arkos": "أركوس — مهندس التروس",
		"boss_ink_dragon": "التنين الحبري",
		"boss_unmasked_teacher": "المعلّم بلا قناع",
	},
	"en": {
		# Title & Main Menu
		"app_title": "SHADOW INK",
		"app_subtitle": "A Sumi-e Journey of Warrior and Shadow Across Nine Realms",
		"menu_new_game": "New Journey",
		"menu_continue": "Continue",
		"menu_world_map": "World Map",
		"menu_settings": "Settings",
		"menu_credits": "Credits & Licenses",
		"menu_quit": "Quit",
		"menu_resume": "Resume",
		"menu_save_now": "Save Now",
		"menu_return_title": "Return to Title",
		"menu_back": "Back",
		"menu_close": "Close",
		"menu_retry": "Try Again",
		"menu_next": "Next",
		"menu_skip": "Skip",
		"menu_travel": "Travel",
		"menu_play": "Play",
		"menu_paused": "Paused",

		# HUD & Status
		"hud_health": "Health",
		"hud_ink": "Ink Energy",
		"hud_stamina": "Stamina",
		"hud_shadow": "Shadow",
		"hud_shadow_following": "Shadow: Following",
		"hud_shadow_anchoring": "Shadow: Anchoring Ink",
		"hud_shadow_attacking": "Shadow: Lunging",
		"hud_shadow_suppressed": "Shadow: Eclipse-Bound",
		"hud_shadow_sacrificed": "Shadow: Eternal Final Bridge",
		"hud_construct_bridge": "Ink Bridge",
		"hud_construct_barrier": "Ink Barrier",
		"hud_pause": "Pause",
		"hud_map": "Realms",
		"hud_abilities": "Abilities",
		"hud_quest": "Side Quest",
		"hud_phase": "Phase",
		"hud_healed": "Healed",
		"hud_locked": "Locked",
		"hud_active": "Active",
		"hud_unlocked": "Unlocked",
		"hud_checkpoint": "Checkpoint",
		"hud_fps": "FPS",
		"hud_progress": "Progress",
		"hud_healed_count": "Healed Realms",
		"hud_memories": "Village Memories",

		# Controls & Touch HUD
		"ctrl_light_attack": "Strike",
		"ctrl_heavy_attack": "Heavy",
		"ctrl_dodge": "Dodge",
		"ctrl_guard": "Guard",
		"ctrl_parry": "Parry",
		"ctrl_jump": "Jump",
		"ctrl_shadow": "Shadow",
		"ctrl_lock_on": "Lock",
		"ctrl_interact": "Interact",
		"ctrl_ink_draw": "Draw Ink",
		"ctrl_ink_draw_hint": "Drag finger to draw an Ink Bridge or Barrier",

		# Settings
		"settings_title": "Settings",
		"settings_quality": "Graphics Preset",
		"settings_quality_low": "Low",
		"settings_quality_medium": "Medium",
		"settings_quality_high": "High",
		"settings_fps_cap": "FPS Cap",
		"settings_lang": "Language",
		"settings_lang_ar": "العربية",
		"settings_lang_en": "English",
		"settings_left_handed": "Left-Handed Layout",
		"settings_button_scale": "Touch Button Scale",
		"settings_camera_sens": "Camera Sensitivity",
		"settings_reduce_shake": "Reduce Screen Shake",
		"settings_haptics": "Haptic Feedback",
		"settings_sfx_volume": "SFX Volume",
		"settings_on": "On",
		"settings_off": "Off",
		"settings_saved": "Progress saved",

		# Combat & Ink Toasts
		"toast_saved": "Journey saved",
		"toast_checkpoint": "Sanctuary checkpoint reached",
		"toast_parry": "Perfect Parry! Counter window open",
		"toast_heavy_break": "Enemy guard shattered!",
		"toast_ink_too_short": "Ink stroke is too short",
		"toast_ink_too_long": "Ink stroke exceeds maximum reach",
		"toast_ink_steep": "Slope is too steep to anchor ink",
		"toast_ink_forbidden": "Ink cannot anchor in this zone",
		"toast_ink_no_energy": "Insufficient ink energy",
		"toast_ink_cooldown": "Ink is settling — wait a moment",
		"toast_ink_shadow_suppressed": "Shadow is suppressed by the eclipse",
		"toast_ink_shadow_lost": "The Shadow is gone — only your blade remains",
		"toast_bridge_formed": "Shadow anchored an Ink Bridge",
		"toast_barrier_formed": "Ink Barrier raised",
		"toast_guardian_healed": "Wound cleansed — the Guardian is restored",
		"toast_realm_unlocked": "Path opened to a new realm",
		"toast_quest_complete": "Side quest completed",
		"toast_memory_unlocked": "Village memory recovered",
		"toast_shadow_sacrificed": "The Shadow became the Final Bridge — forever",
		"toast_blovin_tremor": "Blovin's frozen peaks tremble beneath you",

		# Death, Victory & Credits
		"death_title": "Ink Dispersed",
		"death_subtitle": "Rise again from your last sanctuary",
		"victory_title": "The Mask Falls — The Page Is Complete",
		"victory_subtitle": "You defeated the Teacher by blade alone after the Shadow became the Final Bridge",
		"credits_title": "SHADOW INK — Credits & Licenses",
		"credits_body": "Godot 4.8 (MIT) • Noto Sans Arabic (SIL OFL-1.1) • Original Warrior Rig • 100% original procedural Sumi-e shaders & SFX, zero music, 100% offline.",

		# Abilities
		"ability_barrier_parry": "Ink Barrier Parry",
		"ability_barrier_parry_desc": "Shape quick ink barriers to block projectiles and empower timed parries.",
		"ability_extended_bridge": "Extended Ink Bridge",
		"ability_extended_bridge_desc": "Extends maximum ink bridge span across wide chasms.",
		"ability_shadow_lunge": "Shadow Lunge",
		"ability_shadow_lunge_desc": "Detaches the Shadow to strike foes and stagger their stance.",
		"ability_shadow_step": "Shadow Step",
		"ability_shadow_step_desc": "Longer, swifter ink-dash evasion through gale hazards.",
		"ability_heavy_cleave": "Ash-Breaker Cleave",
		"ability_heavy_cleave_desc": "Heavy ink-charged cleave that shatters armored guards.",
		"ability_frost_anchor": "Frost Anchor",
		"ability_frost_anchor_desc": "Steadies footing across ice sheets and seismic tremors.",
		"ability_blade_shadow_union": "Blade & Shadow Union",
		"ability_blade_shadow_union_desc": "Harmonizes sword and Shadow strikes for boosted damage and ink recovery.",
		"ability_dual_construct": "Dual Ink Construct",
		"ability_dual_construct_desc": "Maintain one Ink Bridge and one Ink Barrier simultaneously.",

		# 9 Canonical Realms
		"realm_teravin": "Teravin",
		"realm_drazora": "Drazora",
		"realm_noxil": "Noxil",
		"realm_silora": "Silora",
		"realm_ignar": "Ignar",
		"realm_blovin": "Blovin",
		"realm_anivora": "Anivora",
		"realm_mekavor": "Mekavor",
		"realm_nihilor": "Nihilor",
		"teravin": "Teravin",
		"drazora": "Drazora",
		"noxil": "Noxil",
		"silora": "Silora",
		"ignar": "Ignar",
		"blovin": "Blovin",
		"anivora": "Anivora",
		"mekavor": "Mekavor",
		"nihilor": "Nihilor",

		# Realm Subtitles
		"realm_teravin_sub": "Pine Highlands & Quiet Wind",
		"realm_drazora_sub": "Cliffs of Broken Spans",
		"realm_noxil_sub": "Bamboo Hollow & Silent Eclipse",
		"realm_silora_sub": "Lotus Terraces & Reed Gale",
		"realm_ignar_sub": "Scorched Caldera & Ash Forge",
		"realm_blovin_sub": "Frost Peaks & Trembling Ice",
		"realm_anivora_sub": "Childhood Ruins & Carved Memory",
		"realm_mekavor_sub": "Seal Terraces & Celestial Gears",
		"realm_nihilor_sub": "The White Page — Final Realm",

		# Bosses & Guardians
		"boss_arvan": "Arvan — Wind Guardian",
		"boss_valzar": "Valzar — Cliff Colossus",
		"boss_nothir": "Nothir — Eclipse Weaver",
		"boss_ilarion": "Ilarion — Reed Squall",
		"boss_kalith": "Kalith — Ash Smith",
		"boss_morvan": "Morvan — Frost Warden",
		"boss_anivora_warden": "Anivora Ruins Warden",
		"boss_arkos": "Arkos — Seal Architect",
		"boss_ink_dragon": "The Ink Dragon",
		"boss_unmasked_teacher": "The Unmasked Teacher",
	},
}


func _ready() -> void:
	_load_arabic_font()
	var sm: Node = get_node_or_null("/root/SaveManager")
	if sm != null and sm.has_method("get_setting"):
		var saved_lang: Variant = sm.call("get_setting", "lang", "ar")
		current_lang = _normalize_lang(String(saved_lang))
	var bus: Node = get_node_or_null("/root/EventBus")
	if bus != null and bus.has_signal("settings_changed"):
		var cb: Callable = Callable(self, "_on_settings_changed")
		if not bus.is_connected("settings_changed", cb):
			bus.connect("settings_changed", cb)


func get_font() -> FontFile:
	if arabic_font == null:
		_load_arabic_font()
	return arabic_font


func get_lang() -> String:
	return current_lang


func is_rtl() -> bool:
	return current_lang == "ar"


func set_lang(code: String) -> void:
	var normalized: String = _normalize_lang(code)
	if normalized == current_lang:
		return
	current_lang = normalized
	_syncing_lang = true
	var sm: Node = get_node_or_null("/root/SaveManager")
	if sm != null and sm.has_method("set_setting"):
		sm.call("set_setting", "lang", current_lang)
	else:
		var bus: Node = get_node_or_null("/root/EventBus")
		if bus != null and bus.has_signal("settings_changed"):
			bus.emit_signal("settings_changed")
	_syncing_lang = false


func tr_key(key: String) -> String:
	if key.is_empty():
		return ""
	var active_table: Variant = _strings.get(current_lang, null)
	if active_table is Dictionary and (active_table as Dictionary).has(key):
		return String((active_table as Dictionary)[key])
	var ar_table: Variant = _strings.get("ar", null)
	if ar_table is Dictionary and (ar_table as Dictionary).has(key):
		return String((ar_table as Dictionary)[key])
	var en_table: Variant = _strings.get("en", null)
	if en_table is Dictionary and (en_table as Dictionary).has(key):
		return String((en_table as Dictionary)[key])
	return key


func apply_rtl(ctrl: Control) -> void:
	if ctrl == null:
		return
	if arabic_font == null:
		_load_arabic_font()
	var rtl: bool = (current_lang == "ar")
	var layout_dir: Control.LayoutDirection = Control.LAYOUT_DIRECTION_RTL if rtl else Control.LAYOUT_DIRECTION_LTR
	var text_dir: Control.TextDirection = Control.TEXT_DIRECTION_RTL if rtl else Control.TEXT_DIRECTION_LTR
	_apply_rtl_recursive(ctrl, layout_dir, text_dir)


func _apply_rtl_recursive(ctrl: Control, layout_dir: Control.LayoutDirection, text_dir: Control.TextDirection) -> void:
	var force_ltr: bool = bool(ctrl.get_meta("force_ltr", false))
	ctrl.layout_direction = Control.LAYOUT_DIRECTION_LTR if force_ltr else layout_dir
	if "text_direction" in ctrl:
		ctrl.set("text_direction", Control.TEXT_DIRECTION_LTR if force_ltr else text_dir)
	if arabic_font != null:
		ctrl.add_theme_font_override(&"font", arabic_font)
		if ctrl is RichTextLabel:
			ctrl.add_theme_font_override(&"normal_font", arabic_font)
			ctrl.add_theme_font_override(&"bold_font", arabic_font)
			ctrl.add_theme_font_override(&"italics_font", arabic_font)
	for child: Node in ctrl.get_children():
		if child is Control:
			_apply_rtl_recursive(child as Control, layout_dir, text_dir)


func _load_arabic_font() -> void:
	if arabic_font != null:
		return
	if ResourceLoader.exists(FONT_PATH):
		var res: Resource = ResourceLoader.load(FONT_PATH)
		if res is FontFile:
			arabic_font = res as FontFile
			return
	if FileAccess.file_exists(FONT_PATH):
		var ff: FontFile = FontFile.new()
		var err: Error = ff.load_dynamic_font(FONT_PATH)
		if err == OK:
			arabic_font = ff


func _normalize_lang(code: String) -> String:
	var cleaned: String = code.strip_edges().to_lower()
	if cleaned == "en":
		return "en"
	return "ar"


func _on_settings_changed() -> void:
	if _syncing_lang:
		return
	var sm: Node = get_node_or_null("/root/SaveManager")
	if sm != null and sm.has_method("get_setting"):
		var saved_lang: Variant = sm.call("get_setting", "lang", "ar")
		current_lang = _normalize_lang(String(saved_lang))
