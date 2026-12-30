class_name StoryDatabase
extends RefCounted

static var _beats: Dictionary = {}
static var _memories: Dictionary = {}


static func _ensure_data() -> void:
	if not _beats.is_empty():
		return

	_beats = {
		"opening_awakening": {
			"speaker_ar": "صوت الورق",
			"speaker_en": "Voice of the Page",
			"memory_id": "",
			"lines_ar": [
				"نهضتَ من رماد قريةٍ لم يبقَ منها سوى أثر الحبر على الورق.",
				"ظلّك لا يتبعك وحسب... إنّه شظيةٌ حيّة من التنين، وهو ما أبقاك حيّاً ليلة الحريق.",
				"كل ضربةٍ بسيفك تترك خطاً رطباً؛ إن أراد ظلّك، أمسكه لحظةً فصار جسراً أو حاجزاً."
			],
			"lines_en": [
				"You wake from the ashes of a village reduced to ink stains on pale paper.",
				"Your shadow does not merely follow... it is a living fragment of the Dragon, the reason you survived that night.",
				"Every slash leaves wet ink; when your shadow wills it, it anchors briefly into a bridge or barrier."
			],
		},
		"teacher_guidance": {
			"speaker_ar": "المعلّم",
			"speaker_en": "The Teacher",
			"memory_id": "",
			"lines_ar": [
				"لا تطلب الانتقام وحدك يا بنيّ؛ الحبر الذي يشتعل بالغضب يمحو صاحبه أولاً.",
				"أمامك تسعة عوالم مجروحة، ولكل عالمٍ حارسٌ تاه في جرحه. شفهم بالسيف والحبر، ولا تقتلهم.",
				"ابدأ من تيراڤين؛ اصغِ للريح قبل أن ترفع نصلك."
			],
			"lines_en": [
				"Do not seek vengeance blindly; ink set aflame by rage erases its bearer first.",
				"Nine wounded realms lie ahead, each bound to a straying Guardian. Heal them through blade and ink, do not slay them.",
				"Begin in Teravin; listen to the wind before raising your steel."
			],
		},
		"masked_watcher_teravin": {
			"speaker_ar": "المراقب المتلثّم",
			"speaker_en": "The Masked Watcher",
			"memory_id": "",
			"lines_ar": [
				"خطواتك أثقل مما كانت عليه حين أيقظتك.",
				"ظلّك يسبق السيف أحياناً... تذكّر أنّه لم يولد منك، بل استقرّ فيك.",
				"سأراك حين تتعلّم كيف تقف بلا ظل."
			],
			"lines_en": [
				"Your steps are steadier than the hour you awoke.",
				"Your shadow sometimes moves ahead of your blade... remember it was not born from you, only lodged within you.",
				"We will meet again when you learn to stand without it."
			],
		},
		"masked_watcher_noxil": {
			"speaker_ar": "المراقب المتلثّم",
			"speaker_en": "The Masked Watcher",
			"memory_id": "",
			"lines_ar": [
				"في نوكسيل ينطفئ الظل تحت مسلّة الكسوف.",
				"إن كان كل ما تملكه هو قوة التنين داخلك، فسوف تسقط هنا. أرني ما تعلّمته يداك وحدها."
			],
			"lines_en": [
				"In Noxil, shadows are pinned beneath the eclipse obelisk.",
				"If all you possess is the Dragon's borrowed strength, you will fall here. Show me what your own hands know."
			],
		},
		"masked_watcher_anivora": {
			"speaker_ar": "المراقب المتلثّم",
			"speaker_en": "The Masked Watcher",
			"memory_id": "mem_anivora_truth",
			"lines_ar": [
				"عدتَ أخيراً إلى أنيڤورا... القرية التي ظننتَ أنك تطارد قاتلها.",
				"انظر فوقك؛ التنين لا يطاردك بدافع الكراهية، بل يبحث عن الشظية التي التصقت بظلك ليلة نجاتك.",
				"الثأر لم يعد يكفي. ما تبحث عنه هو استعادة ما ضاع، لا محو العالم."
			],
			"lines_en": [
				"At last you return to Anivora... the village whose destroyer you swore to hunt.",
				"Look overhead; the Dragon does not circle out of hatred, it hunts the fragment bound to your shadow the night you survived.",
				"Revenge is no longer enough. You walk now to recover what was lost, not to unwrite the world."
			],
		},
		"pre_teravin": {
			"speaker_ar": "أرفان — حارس الريح",
			"speaker_en": "Arvan, Wind Warden",
			"memory_id": "",
			"lines_ar": [
				"من يدخل معبد الصنوبر بحبرٍ أسود كثيف؟",
				"رياح تيراڤين تمزّقت منذ مرّ التنين... إن لم تصدّ عصفها بحاجزك، ابتلعتك!"
			],
			"lines_en": [
				"Who enters the Pine Sanctuary bearing dense black ink?",
				"Teravin's winds tore apart since the Dragon passed... raise an Ink Barrier against the gale, or be swept away!"
			],
		},
		"post_teravin": {
			"speaker_ar": "أرفان — حارس الريح",
			"speaker_en": "Arvan, Wind Warden",
			"memory_id": "mem_village_1",
			"lines_ar": [
				"هدأت الأجراس... لم يكن سيفك يحمل غضباً، بل توازناً.",
				"حاجزك ردّ جرح الريح إليّ فشُفيت. خذ مهارة الصدّ بالحاجز، وامضِ نحو أجراف درازورا."
			],
			"lines_en": [
				"The wind bells settle... your blade carried balance, not malice.",
				"Your barrier returned the wind's cadence and healed me. Take the Barrier Parry mastery, and walk toward Drazora's cliffs."
			],
		},
		"pre_drazora": {
			"speaker_ar": "ڤالزار — عملاق الجرف",
			"speaker_en": "Valzar, Cliff Colossus",
			"memory_id": "",
			"lines_ar": [
				"تقطّعت الجسور وبقيتُ وحدي فوق الصخر المكسور.",
				"إن كنتَ عاجزاً عن وصل الهاوية بحبرك، فلن تصل إلى نصلي أبداً!"
			],
			"lines_en": [
				"Every bridge fell, leaving me alone upon broken cliffs.",
				"If your ink cannot span the chasm, you will never reach my stance!"
			],
		},
		"post_drazora": {
			"speaker_ar": "ڤالزار — عملاق الجرف",
			"speaker_en": "Valzar, Cliff Colossus",
			"memory_id": "mem_village_2",
			"lines_ar": [
				"عبرتَ الفجوة ووصلتَ ما قطعه الخوف.",
				"درازورا تتنفس من جديد. خذ امتداد الجسر الحبري، وحاذر كسوف نوكسيل."
			],
			"lines_en": [
				"You crossed the chasm and mended what fear severed.",
				"Drazora breathes again. Take Extended Ink Bridge, and beware Noxil's eclipse."
			],
		},
		"pre_noxil": {
			"speaker_ar": "نوثير — ناسج الكسوف",
			"speaker_en": "Nothir, Eclipse Weaver",
			"memory_id": "",
			"lines_ar": [
				"أرى شظية التنين ترتجف خلف قدميك!",
				"هنا نُقيّد الظلال في مسلّة الكسوف... أرني من تكون حين تصبح وحيداً!"
			],
			"lines_en": [
				"I see the Dragon's shard trembling behind your heels!",
				"Here, shadows are nailed to the eclipse obelisk... show me who you are when you stand alone!"
			],
		},
		"post_noxil": {
			"speaker_ar": "نوثير — ناسج الكسوف",
			"speaker_en": "Nothir, Eclipse Weaver",
			"memory_id": "mem_village_3",
			"lines_ar": [
				"انكسر الكسوف... لم تهزمك الوحدة، ولم يبتلعك الظل.",
				"أعدتَ لنوكسيل صمتها الصافي. خذ اندفاع الظل، واتجه إلى مياه سيلورا."
			],
			"lines_en": [
				"The eclipse shatters... solitude did not break you, nor did the shadow swallow you.",
				"You returned clear stillness to Noxil. Take Shadow Lunge, and walk to Silora's waters."
			],
		},
		"pre_silora": {
			"speaker_ar": "إيلاريون — عاصفة القصب",
			"speaker_en": "Ilarion, Reed Tempest",
			"memory_id": "",
			"lines_ar": [
				"العاصفة تجرف كل من يركض في العراء!",
				"احتمِ بأعمدة الحجر وحواجز الحبر، واقترب إن استطعت!"
			],
			"lines_en": [
				"The razor squall cuts down all who charge across open water!",
				"Shelter behind stone pillars and Ink Barriers, and advance if you can!"
			],
		},
		"post_silora": {
			"speaker_ar": "إيلاريون — عاصفة القصب",
			"speaker_en": "Ilarion, Reed Tempest",
			"memory_id": "mem_village_4",
			"lines_ar": [
				"سكنت زهرة اللوتس على صفحة الماء.",
				"أتممتَ العوالم الأربعة الأولى بصبرٍ وحكمة. خذ خطوة الظل، فما وراء الأفق أشدّ وطأة."
			],
			"lines_en": [
				"The lotus settles upon calm water.",
				"You have healed the first four realms with patience. Take Shadow Step—what lies beyond the horizon is heavier still."
			],
		},
		"pre_ignar": {
			"speaker_ar": "كاليث — حداد الرماد",
			"speaker_en": "Kalith, Ash Forger",
			"memory_id": "",
			"lines_ar": [
				"الرماد يحفظ الجمر كما تحفظ أنت جرح قريتك!",
				"اقفز فوق نيران الكور واكسر درعي إن كنتَ تحمل عزماً صادقاً."
			],
			"lines_en": [
				"Ash guards embers just as you guard your village's scar!",
				"Leap the kiln waves and shatter my guard if your resolve is true."
			],
		},
		"post_ignar": {
			"speaker_ar": "كاليث — حداد الرماد",
			"speaker_en": "Kalith, Ash Forger",
			"memory_id": "mem_ignar_ash",
			"lines_ar": [
				"برد الجمر وعاد النحاس نقيّاً.",
				"ضربتك الثقيلة حرّرت الفوّهة من اختناقها. خذ شقّ الحبر الثقيل وتقدّم نحو ثلوج بلوڤين."
			],
			"lines_en": [
				"The embers cool and the metal turns clear again.",
				"Your Heavy Cleave freed the caldera. Take its mastery and ascend to Blovin's snows."
			],
		},
		"pre_blovin": {
			"speaker_ar": "مورڤان — حارس الصقيع",
			"speaker_en": "Morvan, Frost Warden",
			"memory_id": "",
			"lines_ar": [
				"الجليد يرتجف تحت خطاك، وكل زلّةٍ تسقطك في البياض.",
				"ثبّت جسورك في الصخر، واصمد أمام ارتجاف القمم!"
			],
			"lines_en": [
				"The ice trembles beneath your steps, and one slip casts you into white.",
				"Anchor your ink bridges to stone, and endure the mountain's tremor!"
			],
		},
		"post_blovin": {
			"speaker_ar": "مورڤان — حارس الصقيع",
			"speaker_en": "Morvan, Frost Warden",
			"memory_id": "mem_blovin_winter",
			"lines_ar": [
				"سكن ارتجاف القمة، وبات الثلج طريقاً لا فخّاً.",
				"خذ مرساة الصقيع؛ أمامك أطلال أنيڤورا حيث بدأ كل شيء."
			],
			"lines_en": [
				"The ridge grows still; the snow is a path again, not a snare.",
				"Take Frost Anchor. Ahead lie the ruins of Anivora, where everything began."
			],
		},
		"pre_anivora": {
			"speaker_ar": "حارس أطلال أنيڤورا",
			"speaker_en": "Anivora Ruin Warden",
			"memory_id": "",
			"lines_ar": [
				"هذه الديار لم تعد تنتظر ثأراً... بل وداعاً وشفاءً!",
				"التنين يحلّق فوقنا، فهل تقاتل لتدمّر أم لتستعيد ما بقي من القرية؟"
			],
			"lines_en": [
				"These ruins do not ask for vengeance... they ask for remembrance and healing!",
				"The Dragon circles above—do you fight to destroy, or to recover what remains?"
			],
		},
		"post_anivora": {
			"speaker_ar": "حارس أطلال أنيڤورا",
			"speaker_en": "Anivora Ruin Warden",
			"memory_id": "mem_anivora_truth",
			"lines_ar": [
				"توقف رماد القرية عن الاحتراق.",
				"أخيراً صار سيفك وظلّك في وئام. خذ اتحاد النصل والظل، واعبر إلى تروس ميكاڤور."
			],
			"lines_en": [
				"The village ash finally stops smoldering.",
				"At last your blade and shadow move as one. Take Blade-Shadow Union, and cross into Mekavor."
			],
		},
		"pre_mekavor": {
			"speaker_ar": "أركوس — مهندس التروس",
			"speaker_en": "Arkos, Seal Machinist",
			"memory_id": "",
			"lines_ar": [
				"تروس ميكاڤور علقت في لحظة الكارثة ولا تعرف التوقف!",
				"لن يكفي جسرٌ وحده ولا حاجزٌ وحده... اصنع الاثنين معاً لتحرّر الزمن!"
			],
			"lines_en": [
				"Mekavor's gears jammed at the hour of ruin and refuse to rest!",
				"Neither a bridge alone nor a barrier alone will suffice—weave both to free the seals!"
			],
		},
		"post_mekavor": {
			"speaker_ar": "أركوس — مهندس التروس",
			"speaker_en": "Arkos, Seal Machinist",
			"memory_id": "mem_mekavor_seal",
			"lines_ar": [
				"دارت الحلقات بسكونٍ من جديد.",
				"الآن تملك إتقان البناء المزدوج، والطريق مفتوح نحو نيهيلور... الصفحة البيضاء الأخيرة."
			],
			"lines_en": [
				"The celestial rings turn smoothly once more.",
				"Dual Ink Construct is yours. The road opens to Nihilor—the final raw white page."
			],
		},
		"pre_nihilor": {
			"speaker_ar": "صدى التنين الحبري",
			"speaker_en": "Echo of the Ink Dragon",
			"memory_id": "",
			"lines_ar": [
				"ها قد وصلتَ إلى الصفحة البيضاء حيث تمّحى حدود العوالم الثمانية.",
				"التنين يمسح الورق نفسه ليبتلع الشظية العالقة بك... قاتل حتى يستقرّ الحبر!"
			],
			"lines_en": [
				"You stand upon the raw white page where fragments of all eight realms drift.",
				"The Dragon sweeps away the page itself to reclaim its shard... fight until the ink settles!"
			],
		},
		"post_nihilor_dragon": {
			"speaker_ar": "همس الصفحة",
			"speaker_en": "Whisper of the Page",
			"memory_id": "",
			"lines_ar": [
				"تبدّد التنين الحبري، لكن الهاوية أمام المعبد الأخير أوسع من أي خطٍ عابر.",
				"ظلّك ينظر إليك بصمتٍ طويل... ثم يخطو وحده نحو حافة البياض."
			],
			"lines_en": [
				"The Ink Dragon dissolves, yet the abyss before the final shrine is wider than any fleeting stroke.",
				"Your shadow watches you in long silence... then steps alone toward the edge of the white void."
			],
		},
		"nihilor_final_bridge": {
			"speaker_ar": "صمت الظل",
			"speaker_en": "Silence of the Shadow",
			"memory_id": "mem_nihilor_bridge",
			"lines_ar": [
				"لم ينطق الظل كلمةً واحدة... امتدّ بجسده الأسود الكثيف من حافةٍ إلى حافة، وتصلّب للأبد.",
				"للمرة الأولى منذ ليلة القرية، تمشي على صفحةٍ بيضاء ولا ظلّ يتبع قدميك.",
				"اعبر الجسر الأخير؛ من صنع هذه الرحلة ينتظرك في الجهة الأخرى."
			],
			"lines_en": [
				"The shadow speaks no word... it stretches its dense black body from edge to edge, and hardens forever.",
				"For the first time since the night of the village, you walk across white paper with no shadow behind your feet.",
				"Cross the Final Bridge; the one who set this journey in motion waits on the other side."
			],
		},
		"nihilor_teacher_unmask": {
			"speaker_ar": "المعلّم بلا قناع",
			"speaker_en": "The Unmasked Teacher",
			"memory_id": "",
			"lines_ar": [
				"يسقط القناع على الورق الأبيض... نعم، أنا المراقب الذي تبعك في كل عالم، وأنا من أيقظك.",
				"جعلتك تشفي الحرّاس الثمانية لا لأنّك بطلُ أسطورة، بل لتصير جديراً بالوقوف حين يغيب عنك ظلّ التنين.",
				"الآن لا ظلّ يحميك ولا جسر ينقذك. ارفع سيفك يا تلميذي؛ هذا هو الاختبار الأخير!"
			],
			"lines_en": [
				"The mask falls onto the white page... yes, I was the Watcher who followed you across every realm, and I awakened you.",
				"I led you to heal the eight Guardians not to crown a legend, but so you could stand when the Dragon's shadow left you.",
				"Now no shadow shields you. Raise your sword, student—this is the final test!"
			],
		},
		"nihilor_ending_victory": {
			"speaker_ar": "المعلّم",
			"speaker_en": "The Teacher",
			"memory_id": "",
			"lines_ar": [
				"أحسنتَ... نصلك اليوم خالٍ من الغضب، ثابتٌ بلا ظلٍ يستعير قوته.",
				"العوالم الثمانية شُفيت، وقرية أنيڤورا استراحت ذكراها في السلام، وظلّك باقٍ جسراً لا ينكسر.",
				"جفّ الحبر... وبدأت صفحةٌ جديدة."
			],
			"lines_en": [
				"Well fought... your blade is free of rage, steady without a borrowed shadow.",
				"The eight realms are healed, Anivora rests in peace, and your shadow endures as an unbroken bridge.",
				"The ink has dried... and a new page begins."
			],
		},
	}

	_memories = {
		"mem_village_1": {
			"title_ar": "الذكرى الأولى: فجر القرية",
			"title_en": "Memory I: Village Dawn",
			"text_ar": "صوت أجراس الصنوبر يذكّرك بصوت الساحة قبل الليلة السوداء؛ لم تكن تحمل سيفاً يومها، بل ريشةً صغيرة.",
			"text_en": "The pine wind bells recall the quiet square before the dark night; back then you held a small brush, not a blade.",
		},
		"mem_village_2": {
			"title_ar": "الذكرى الثانية: درس المعلّم",
			"title_en": "Memory II: The Teacher's Blade",
			"text_ar": "علمك المعلّم أن خط الحبر يفضح ارتجاف اليد؛ من يتسرّع في الضربة يقطع الجسر قبل أن يعبره.",
			"text_en": "The Teacher warned that an ink stroke reveals a trembling hand; strike in haste and you sever the bridge before crossing.",
		},
		"mem_village_3": {
			"title_ar": "الذكرى الثالثة: السماء المشتعلة",
			"title_en": "Memory III: The Burning Sky",
			"text_ar": "حين انشقّت السماء فوق أنيڤورا وهبط التنين، سقطت شظيةٌ سوداء أمامك والتفّت حول جسدك كدرعٍ صامت.",
			"text_en": "When the sky split over Anivora and the Dragon descended, a black shard fell before you and wrapped around you like a silent shield.",
		},
		"mem_village_4": {
			"title_ar": "الذكرى الرابعة: عهد الظل",
			"title_en": "Memory IV: Pact of the Shadow",
			"text_ar": "لم تسأله أن ينقذك، ولم يطلب منك ثمناً؛ بقي ملازماً لخطاك ينتظر اللحظة التي يعيد فيها الدَين كاملاً.",
			"text_en": "You never asked it to save you, and it asked no price; it stayed beside your heels waiting for the hour to give its all.",
		},
		"mem_ignar_ash": {
			"title_ar": "ذكرى الرماد",
			"title_en": "Memory of Ash",
			"text_ar": "الحرارة لا تصنع السلاح وحده، بل التبريد البطيء هو ما يمنع النصل من الانكسار.",
			"text_en": "Heat alone does not forge a blade; patient cooling keeps steel from shattering.",
		},
		"mem_blovin_winter": {
			"title_ar": "ذكرى الصقيع",
			"title_en": "Memory of Frost",
			"text_ar": "على الثلج الأبيض، لا يختبئ أثر قدمٍ ولا أثر حبر.",
			"text_en": "Upon white snow, neither a footstep nor a drop of ink can hide.",
		},
		"mem_anivora_truth": {
			"title_ar": "حقيقة أنيڤورا",
			"title_en": "Truth of Anivora",
			"text_ar": "لم تنجُ لتنتقم؛ نجوتَ لأن شظيةً من العاصفة اختارت أن تحفظك حتى تعيد للعوالم ما سُلِب منها.",
			"text_en": "You did not survive for revenge; a shard of the storm kept you alive to restore what was taken from the realms.",
		},
		"mem_mekavor_seal": {
			"title_ar": "ذكرى الأختام",
			"title_en": "Memory of the Seals",
			"text_ar": "المعلّم كان يراقب منذ اللحظة الأولى... كل بوابة فُتحت بيده لا بالمصادفة.",
			"text_en": "The Teacher watched from the very first breath... every gate opened by his design, never by chance.",
		},
		"mem_nihilor_bridge": {
			"title_ar": "الجسر الأخير",
			"title_en": "The Final Bridge",
			"text_ar": "ذهب الظل وبقي أثره طريقاً ثابتاً فوق البياض؛ بعض التضحيات لا تحتاج كلمات.",
			"text_en": "The shadow is gone, leaving a permanent crossing over white void; some sacrifices need no words.",
		},
	}


static func get_beat(beat_id: String, lang: String = "ar") -> Dictionary:
	_ensure_data()
	var is_en: bool = (lang == "en")
	if not _beats.has(beat_id):
		var empty_lines: Array[String] = []
		return {
			"id": beat_id,
			"speaker": "",
			"speaker_ar": "",
			"speaker_en": "",
			"lines": empty_lines,
			"memory_id": "",
		}
	var raw: Dictionary = _beats[beat_id]
	var speaker_ar: String = String(raw.get("speaker_ar", ""))
	var speaker_en: String = String(raw.get("speaker_en", speaker_ar))
	var src_lines: Array = raw.get("lines_en" if is_en else "lines_ar", []) as Array
	var typed_lines: Array[String] = []
	for line_v: Variant in src_lines:
		typed_lines.append(String(line_v))
	return {
		"id": beat_id,
		"speaker": speaker_en if is_en else speaker_ar,
		"speaker_ar": speaker_ar,
		"speaker_en": speaker_en,
		"lines": typed_lines,
		"memory_id": String(raw.get("memory_id", "")),
	}


static func get_guardian_pre_fight(realm_id: String, lang: String = "ar") -> Dictionary:
	return get_beat("pre_%s" % realm_id, lang)


static func get_guardian_post_heal(realm_id: String, lang: String = "ar") -> Dictionary:
	if realm_id == "nihilor":
		return get_beat("post_nihilor_dragon", lang)
	return get_beat("post_%s" % realm_id, lang)


static func get_memory_entry(memory_id: String, lang: String = "ar") -> Dictionary:
	_ensure_data()
	if not _memories.has(memory_id):
		return {}
	var raw: Dictionary = _memories[memory_id]
	var is_en: bool = (lang == "en")
	return {
		"id": memory_id,
		"title": String(raw.get("title_en" if is_en else "title_ar", "")),
		"text": String(raw.get("text_en" if is_en else "text_ar", "")),
		"title_ar": String(raw.get("title_ar", "")),
		"title_en": String(raw.get("title_en", "")),
	}


static func get_all_memory_ids() -> Array[String]:
	_ensure_data()
	var ids: Array[String] = [
		"mem_village_1",
		"mem_village_2",
		"mem_village_3",
		"mem_village_4",
		"mem_ignar_ash",
		"mem_blovin_winter",
		"mem_anivora_truth",
		"mem_mekavor_seal",
		"mem_nihilor_bridge",
	]
	return ids


static func get_credits_lines(lang: String = "ar") -> Array[String]:
	if lang == "en":
		return [
			"SHADOW INK — ظلّ الحبر",
			"A Full 3D Stylized Ink-Wash Action Adventure",
			"Nine Realms · Eight Healed Guardians · The Ink Dragon · The Unmasked Teacher",
			"Engine: Godot 4.8-stable (MIT) — 100% Offline, Zero Music, Pure Nature Audio",
			"Typography: Noto Sans Arabic (SIL OFL-1.1)",
			"Hero Asset: Shadow_Ink_Warrior_Phase0 (Original Project Asset)",
			"Shaders, Meshes, Procedural Audio & Narrative: Original Sumi-e Craft",
			"Thank you for walking across the white page.",
		]
	return [
		"ظلّ الحبر — SHADOW INK",
		"مغامرة أكشن ثلاثية الأبعاد بأسلوب الحبر الصيني (سومي-إي)",
		"تسعة عوالم · ثمانية حرّاس مُعافون · التنين الحبري · المعلّم بلا قناع",
		"المحرك: Godot 4.8-stable — دون إنترنت وبلا موسيقى، بأصوات الطبيعة وحدها",
		"الخط العربي: Noto Sans Arabic (SIL OFL-1.1)",
		"مجسم المحارب الأصلي: Shadow_Ink_Warrior_Phase0",
		"المظلّلات والمجسمات والأصوات الإجرائية والسرد: أعمال أصلية خالصة",
		"شكراً لعبورك الصفحة البيضاء حتى الجسر الأخير.",
	]
