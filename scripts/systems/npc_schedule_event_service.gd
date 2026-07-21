class_name NpcScheduleEventService
extends RefCounted

# Pure NPC schedule and one-shot relation-event rules. Scene/node updates stay in FarmScene.

static func schedule_for_now(npc_id: String, context: Dictionary) -> Dictionary:
	var schedule := special_day_schedule(npc_id, context)
	if not schedule.is_empty():
		return schedule
	schedule = story_progress_schedule(npc_id, context)
	if not schedule.is_empty():
		return schedule
	schedule = community_hall_schedule(npc_id, context)
	if not schedule.is_empty():
		return schedule
	schedule = outdoor_visit_schedule(npc_id, context)
	if not schedule.is_empty():
		return schedule
	return base_schedule(npc_id, context)

static func special_day_schedule(npc_id: String, context: Dictionary) -> Dictionary:
	if bool(context.get("rainy", false)):
		return {}
	if bool(context.get("has_festival", false)):
		return festival_schedule(npc_id, context)
	if bool(context.get("birthday", false)):
		return birthday_schedule(npc_id, context)
	return {}

static func story_progress_schedule(npc_id: String, context: Dictionary) -> Dictionary:
	if bool(context.get("rainy", false)) or bool(context.get("has_festival", false)) or bool(context.get("birthday", false)):
		return {}
	var minutes := int(context.get("minutes", 0))
	var day_in_season := int(context.get("day_in_season", 1))
	var season_index := int(context.get("season_index", 0))
	var flags: Dictionary = context.get("story_flags", {})
	var cells: Dictionary = context.get("cells", {})
	var locations: Dictionary = context.get("locations", {})
	if bool(flags.get("hall_common_table", false)) and day_in_season % 7 == 0 and minutes >= 10 * 60 and minutes < 12 * 60:
		if npc_id == "mira" or npc_id == "orin":
			var offset: Vector2i = Vector2i(-1, 0) if npc_id == "mira" else Vector2i(1, 0)
			return _entry(cells.get("hall_6", Vector2i(15, 7)) + offset, str(locations.get("town", "town")), "%s：在会馆公共桌整理新记录" % str(context.get("npc_name_zh", npc_id)), "%s: updating records at the hall's common table" % str(context.get("npc_name_en", npc_id.capitalize())), false)
	if bool(flags.get("tide_measurement", false)) and [1, 2].has(season_index) and day_in_season % 7 == 6 and minutes >= 15 * 60 and minutes < 18 * 60:
		if npc_id == "finn" or npc_id == "lina":
			var offset: Vector2i = Vector2i.ZERO if npc_id == "finn" else Vector2i(2, 0)
			return _entry(cells.get("beach_tidepool", Vector2i(12, 14)) + offset, str(locations.get("beach", "beach")), "%s：在潮池核对潮线和花期" % str(context.get("npc_name_zh", npc_id)), "%s: comparing tide and bloom notes at the tidepool" % str(context.get("npc_name_en", npc_id.capitalize())), false)
	if bool(flags.get("forest_field_notes", false)) and season_index != 3 and day_in_season % 7 == 4 and minutes >= 10 * 60 and minutes < 13 * 60:
		if npc_id == "lina" or npc_id == "orin":
			var cell: Vector2i = cells.get("forest_stump", Vector2i(20, 10)) if npc_id == "lina" else cells.get("forest_old_trail", Vector2i(30, 8))
			return _entry(cell, str(locations.get("forest", "forest")), "%s：沿旧路复查采集边界" % str(context.get("npc_name_zh", npc_id)), "%s: checking the forage boundary along the old trail" % str(context.get("npc_name_en", npc_id.capitalize())), false)
	if bool(flags.get("square_crate_argument", false)) and day_in_season % 7 == 2 and minutes >= 15 * 60 and minutes < 17 * 60:
		if npc_id == "mira" or npc_id == "toma":
			var cell: Vector2i = Vector2i(14, 10) if npc_id == "mira" else Vector2i(17, 10)
			return _entry(cell, str(locations.get("town", "town")), "%s：在广场清点修桥木料" % str(context.get("npc_name_zh", npc_id)), "%s: sorting bridge timber in the square" % str(context.get("npc_name_en", npc_id.capitalize())), false)
	return {}

static func outdoor_visit_schedule(npc_id: String, context: Dictionary) -> Dictionary:
	if not is_outdoor_visit_day(npc_id, context):
		return {}
	var minutes := int(context.get("minutes", 0))
	var cells: Dictionary = context.get("cells", {})
	var locations: Dictionary = context.get("locations", {})
	match npc_id:
		"lina":
			if minutes >= 11 * 60 and minutes < 14 * 60:
				return _entry(cells.get("forest_stump", Vector2i.ZERO), str(locations.get("forest", "forest")), "莉娜：在老树桩旁记录草药", "Lina: noting herbs by the old stump", false)
		"orin":
			if minutes >= 10 * 60 and minutes < 13 * 60:
				return _entry(cells.get("forest_old_trail", Vector2i.ZERO), str(locations.get("forest", "forest")), "奥林：沿旧山路看路标", "Orin: checking the old trail marker", false)
		"finn":
			if minutes >= 14 * 60 and minutes < 17 * 60:
				return _entry(cells.get("beach_tidepool", Vector2i.ZERO), str(locations.get("beach", "beach")), "芬恩：在潮池旁看水线", "Finn: reading the tidepool line", false)
	return {}

static func is_outdoor_visit_day(npc_id: String, context: Dictionary) -> bool:
	if bool(context.get("rainy", false)) or bool(context.get("has_festival", false)) or bool(context.get("birthday", false)):
		return false
	var season_index := int(context.get("season_index", 0))
	var day_in_season := int(context.get("day_in_season", 1))
	match npc_id:
		"lina":
			return season_index == 0 and day_in_season % 3 == 0
		"orin":
			return season_index == 2 and day_in_season % 4 == 3
		"finn":
			return season_index == 1 and day_in_season % 4 == 3
	return false

static func community_hall_schedule(npc_id: String, context: Dictionary) -> Dictionary:
	var minutes := int(context.get("minutes", 0))
	var milestone := int(context.get("hall_milestone", 0))
	if bool(context.get("rainy", false)) or minutes < 10 * 60 or minutes >= 16 * 60:
		return {}
	if milestone <= 0 or npc_id != hall_milestone_npc_id(milestone):
		return {}
	var cells: Dictionary = context.get("cells", {})
	var locations: Dictionary = context.get("locations", {})
	var name_zh := str(context.get("npc_name_zh", npc_id))
	var name_en := str(context.get("npc_name_en", npc_id.capitalize()))
	var labels := hall_milestone_labels(name_zh, name_en, milestone)
	return _entry(cells.get("hall_%d" % milestone, Vector2i(15, 10)), str(locations.get("town", "town")), str(labels.get("zh", "")), str(labels.get("en", "")), false)

static func hall_milestone(completed_count: int) -> int:
	if completed_count >= 6:
		return 6
	if completed_count >= 4:
		return 4
	if completed_count >= 2:
		return 2
	return 0

static func hall_milestone_npc_id(milestone: int) -> String:
	match milestone:
		2:
			return "toma"
		4:
			return "lina"
		6:
			return "orin"
	return ""

static func hall_milestone_labels(name_zh: String, name_en: String, milestone: int) -> Dictionary:
	match milestone:
		2:
			return {"zh": "%s：查看旧会馆的新修复角" % name_zh, "en": "%s: checking the old hall's restored corner" % name_en}
		4:
			return {"zh": "%s：在旧会馆旁记录镇民留言" % name_zh, "en": "%s: noting town comments by the old hall" % name_en}
		6:
			return {"zh": "%s：在旧会馆前看灯光" % name_zh, "en": "%s: watching the old hall lights" % name_en}
	return {"zh": "", "en": ""}

static func festival_schedule(npc_id: String, context: Dictionary) -> Dictionary:
	var minutes := int(context.get("minutes", 0))
	var close_minutes := int(context.get("shop_close_minutes", 17 * 60))
	var festival: Dictionary = context.get("festival", {})
	var title_zh := str(festival.get("title_zh", ""))
	var title_en := str(festival.get("title_en", ""))
	var town := str((context.get("locations", {}) as Dictionary).get("town", "town"))
	match npc_id:
		"mira":
			if minutes >= close_minutes and minutes < 21 * 60:
				return _entry(Vector2i(14, 9), town, "米拉：关店后参加%s" % title_zh, "Mira: joining %s after closing shop" % title_en, false)
		"toma":
			if minutes >= 10 * 60 and minutes < 20 * 60:
				return _entry(Vector2i(13, 8), town, "托马：在%s帮忙摆摊" % title_zh, "Toma: helping set up %s" % title_en, false)
		"lina":
			if minutes >= 10 * 60 and minutes < 20 * 60:
				return _entry(Vector2i(15, 9), town, "莉娜：为%s准备草药茶" % title_zh, "Lina: preparing herb tea for %s" % title_en, false)
		"orin":
			if minutes >= 10 * 60 and minutes < 20 * 60:
				return _entry(Vector2i(15, 8), town, "奥林：在%s旁讲旧故事" % title_zh, "Orin: telling old stories at %s" % title_en, false)
	return {}

static func birthday_schedule(npc_id: String, context: Dictionary) -> Dictionary:
	var minutes := int(context.get("minutes", 0))
	if minutes < 9 * 60 or minutes >= 20 * 60:
		return {}
	var close_minutes := int(context.get("shop_close_minutes", 17 * 60))
	var town := str((context.get("locations", {}) as Dictionary).get("town", "town"))
	match npc_id:
		"mira":
			if minutes >= close_minutes:
				return _entry(Vector2i(14, 9), town, "米拉：收店后在广场过生日", "Mira: spending her birthday evening in the square", false)
		"toma":
			return _entry(Vector2i(14, 9), town, "托马：生日当天在广场休息", "Toma: taking his birthday break in the square", false)
		"lina":
			return _entry(Vector2i(15, 9), town, "莉娜：生日当天在广场晒太阳", "Lina: enjoying birthday sun in the square", false)
		"orin":
			return _entry(Vector2i(15, 8), town, "奥林：生日当天在公告牌旁等人聊天", "Orin: waiting by the board for birthday chats", false)
	return {}

static func base_schedule(npc_id: String, context: Dictionary) -> Dictionary:
	match npc_id:
		"mira":
			return _mira_schedule(context)
		"toma":
			return _toma_schedule(context)
		"lina":
			return _lina_schedule(context)
		"orin":
			return _orin_schedule(context)
		"finn":
			return _finn_schedule(context)
	return _entry(Vector2i(15, 10), str((context.get("locations", {}) as Dictionary).get("town", "town")), "", "", false)

static func available_relation_event(definitions: Dictionary, npc_id: String, friendship: int, seen_events: Dictionary, context: Dictionary = {}) -> Dictionary:
	for event_id in definitions.keys():
		var event_data: Dictionary = definitions[event_id]
		if str(event_data.get("npc_id", "")) != npc_id:
			continue
		if bool(seen_events.get(str(event_id), false)) or friendship < int(event_data.get("friendship", 0)):
			continue
		var required_event := str(event_data.get("required_event", ""))
		if not required_event.is_empty() and not bool(seen_events.get(required_event, false)):
			continue
		if int(context.get("day", 1)) < int(event_data.get("min_day", 1)):
			continue
		if event_data.has("season") and int(context.get("season_index", 0)) != int(event_data.get("season", -1)):
			continue
		var result := event_data.duplicate(true)
		result["id"] = str(event_id)
		return result
	return {}

static func _mira_schedule(context: Dictionary) -> Dictionary:
	var minutes := int(context.get("minutes", 0))
	var cells: Dictionary = context.get("cells", {})
	var farm := str((context.get("locations", {}) as Dictionary).get("farm", "farm"))
	var home: Vector2i = cells.get("mira_home", Vector2i(30, 7))
	if bool(context.get("rainy", false)):
		return _entry(home, farm, "米拉：雨天在屋内整理种子" if minutes < 12 * 60 else "米拉：雨天在屋内记账休息", "Mira: sorting seeds indoors" if minutes < 12 * 60 else "Mira: rainy-day bookkeeping indoors", true)
	if minutes < 8 * 60:
		return _entry(home, farm, "米拉：在家准备开店", "Mira: preparing at home", true)
	if minutes < int(context.get("shop_open_minutes", 9 * 60)):
		return _entry(cells.get("mira_shop", Vector2i(27, 9)), farm, "米拉：准备开门营业", "Mira: preparing to open shop", false)
	if minutes < 11 * 60:
		return _entry(cells.get("mira_shop", Vector2i(27, 9)), farm, "米拉：在商店门口看店", "Mira: tending the shop", false)
	if minutes < 14 * 60:
		return _entry(cells.get("mira_field", Vector2i(24, 12)), farm, "米拉：在农田边查看作物", "Mira: checking crops by the field", false)
	if minutes < int(context.get("shop_close_minutes", 17 * 60)):
		return _entry(cells.get("mira_shop", Vector2i(27, 9)), farm, "米拉：回到商店处理订单", "Mira: back at the shop handling orders", false)
	if minutes < 20 * 60:
		return _entry(cells.get("mira_sell_box", Vector2i(26, 18)), farm, "米拉：在出售箱附近记账", "Mira: tallying by the sell box", false)
	return _entry(home, farm, "米拉：已经回屋休息", "Mira: resting at home", true)

static func _toma_schedule(context: Dictionary) -> Dictionary:
	var minutes := int(context.get("minutes", 0))
	var town := str((context.get("locations", {}) as Dictionary).get("town", "town"))
	if bool(context.get("rainy", false)):
		return _entry(Vector2i(21, 6), town, "托马：在铁匠铺里修工具", "Toma: repairing tools inside", true)
	if minutes < 9 * 60:
		return _entry(Vector2i(21, 7), town, "托马：清点铁匠铺材料", "Toma: checking smithy materials", false)
	if minutes < 14 * 60:
		return _entry(Vector2i(15, 10), town, "托马：在广场等矿石订单", "Toma: waiting for ore orders in the square", false)
	if minutes < 18 * 60:
		return _entry(Vector2i(13, 8), town, "托马：检查公告牌", "Toma: checking the notice board", false)
	return _entry(Vector2i(21, 6), town, "托马：回铁匠铺收工", "Toma: closing the smithy", true)

static func _lina_schedule(context: Dictionary) -> Dictionary:
	var minutes := int(context.get("minutes", 0))
	var town := str((context.get("locations", {}) as Dictionary).get("town", "town"))
	if bool(context.get("rainy", false)):
		return _entry(Vector2i(9, 14), town, "莉娜：雨天在诊所整理草药", "Lina: sorting herbs in the clinic", true)
	if minutes < 10 * 60:
		return _entry(Vector2i(6, 16), town, "莉娜：在花坛采集样本", "Lina: collecting samples by the flowers", false)
	if minutes < 15 * 60:
		return _entry(Vector2i(15, 9), town, "莉娜：在广场晒草药", "Lina: drying herbs in the square", false)
	if minutes < 19 * 60:
		return _entry(Vector2i(9, 15), town, "莉娜：回诊所记录天气", "Lina: recording weather at the clinic", false)
	return _entry(Vector2i(9, 14), town, "莉娜：诊所已经熄灯", "Lina: the clinic is closed", true)

static func _orin_schedule(context: Dictionary) -> Dictionary:
	var minutes := int(context.get("minutes", 0))
	var town := str((context.get("locations", {}) as Dictionary).get("town", "town"))
	if bool(context.get("rainy", false)):
		return _entry(Vector2i(24, 15), town, "奥林：雨天在家修旧家具", "Orin: fixing old furniture indoors", true)
	if minutes < 11 * 60:
		return _entry(Vector2i(25, 9), town, "奥林：沿着河边散步", "Orin: walking by the pond", false)
	if minutes < 16 * 60:
		return _entry(Vector2i(15, 8), town, "奥林：在公告牌旁看镇上消息", "Orin: reading town notices", false)
	if minutes < 20 * 60:
		return _entry(Vector2i(24, 16), town, "奥林：坐在家门口休息", "Orin: resting by his porch", false)
	return _entry(Vector2i(24, 15), town, "奥林：回家休息", "Orin: resting at home", true)

static func _finn_schedule(context: Dictionary) -> Dictionary:
	var minutes := int(context.get("minutes", 0))
	var town := str((context.get("locations", {}) as Dictionary).get("town", "town"))
	if bool(context.get("rainy", false)):
		return _entry(Vector2i(8, 6), town, "芬恩：雨天在池塘边看水纹", "Finn: reading ripples by the pond", false)
	if minutes < 8 * 60:
		return _entry(Vector2i(7, 7), town, "芬恩：整理钓竿和鱼饵", "Finn: sorting rods and bait", false)
	if minutes < 17 * 60:
		return _entry(Vector2i(8, 7), town, "芬恩：在池塘旁开钓具摊", "Finn: running the pondside tackle stall", false)
	if minutes < 21 * 60:
		return _entry(Vector2i(5, 7), town, "芬恩：傍晚试钓", "Finn: evening test casting", false)
	return _entry(Vector2i(8, 7), town, "芬恩：钓具摊已经收起", "Finn: the tackle stall is closed", true)

static func _entry(cell: Variant, location: String, label_zh: String, label_en: String, indoors: bool) -> Dictionary:
	return {"cell": Vector2i(cell), "location": location, "label_zh": label_zh, "label_en": label_en, "indoors": indoors}
