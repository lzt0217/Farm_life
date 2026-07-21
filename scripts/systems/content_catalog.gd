class_name ContentCatalog
extends RefCounted

const CONTENT_DIRECTORY := "res://data/content"
const CATALOG_FILES := {
	"crops": {"path": CONTENT_DIRECTORY + "/crops.json", "type": TYPE_DICTIONARY},
	"fish": {"path": CONTENT_DIRECTORY + "/fish.json", "type": TYPE_DICTIONARY},
	"npcs": {"path": CONTENT_DIRECTORY + "/npcs.json", "type": TYPE_DICTIONARY},
	"npc_relation_events": {"path": CONTENT_DIRECTORY + "/npc_relation_events.json", "type": TYPE_DICTIONARY},
	"festivals": {"path": CONTENT_DIRECTORY + "/festivals.json", "type": TYPE_ARRAY},
	"cooking_recipes": {"path": CONTENT_DIRECTORY + "/cooking_recipes.json", "type": TYPE_ARRAY},
	"quests": {"path": CONTENT_DIRECTORY + "/quests.json", "type": TYPE_ARRAY},
	"board_quest_templates": {"path": CONTENT_DIRECTORY + "/board_quest_templates.json", "type": TYPE_ARRAY},
	"crafting_recipes": {"path": CONTENT_DIRECTORY + "/crafting_recipes.json", "type": TYPE_ARRAY},
	"artisan_stations": {"path": CONTENT_DIRECTORY + "/artisan_stations.json", "type": TYPE_DICTIONARY},
	"npc_group_events": {"path": CONTENT_DIRECTORY + "/npc_group_events.json", "type": TYPE_ARRAY},
}
const REQUIRED_FIELDS := {
	"crops": ["zh", "en", "seed_item", "crop_item", "seed_price", "sell_price", "growth_days", "seasons"],
	"fish": ["zh", "en", "price", "seasons", "weather", "start", "end", "locations"],
	"npcs": ["name_zh", "name_en", "birthday", "loved_gifts", "liked_gifts", "disliked_gifts", "body", "accent", "hair"],
	"npc_relation_events": ["npc_id", "friendship", "title_zh", "title_en", "text_zh", "text_en", "portrait_emotion", "portrait_event"],
	"festivals": ["season", "day", "title_zh", "title_en", "summary_zh", "summary_en", "submit_requires", "submit_reward"],
	"cooking_recipes": ["id", "zh", "en", "cost", "stamina_restore", "effect_zh", "effect_en", "source"],
	"quests": ["id", "giver", "title_zh", "title_en", "description_zh", "description_en", "dialogue_zh", "dialogue_en", "complete_dialogue_zh", "complete_dialogue_en", "requires", "rewards", "prerequisites"],
	"board_quest_templates": ["id", "title_zh", "title_en", "description_zh", "description_en", "requires", "rewards"],
	"crafting_recipes": ["id", "zh", "en", "cost"],
	"artisan_stations": ["name_zh", "name_en", "output_item", "output_zh", "output_en", "sell_price", "inputs", "unlock", "cell"],
	"npc_group_events": ["id", "title_zh", "title_en", "location", "min_day", "min_hall_bundles", "required_events", "required_group_event", "participants", "observer_cell", "stage_cells", "lines", "schedule_unlock"],
}

static func load_catalog() -> Dictionary:
	var result := {"ok": true, "errors": []}
	for category in CATALOG_FILES:
		var file_data: Dictionary = CATALOG_FILES[category]
		var read_result := _read_json(str(file_data.get("path", "")), int(file_data.get("type", TYPE_NIL)))
		result[category] = read_result.get("value", _empty_value(int(file_data.get("type", TYPE_NIL))))
		for error in read_result.get("errors", []):
			result["errors"].append(error)
	_validate_catalog(result)
	result["ok"] = (result["errors"] as Array).is_empty()
	return result

static func _read_json(path: String, expected_type: int) -> Dictionary:
	var errors: Array[String] = []
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {"value": _empty_value(expected_type), "errors": ["Cannot read content file: %s" % path]}
	var parser := JSON.new()
	var parse_error := parser.parse(file.get_as_text())
	if parse_error != OK:
		errors.append("Invalid JSON in %s at line %d: %s" % [path, parser.get_error_line(), parser.get_error_message()])
		return {"value": _empty_value(expected_type), "errors": errors}
	var value: Variant = _normalize_json_numbers(parser.data)
	if typeof(value) != expected_type:
		errors.append("Content file %s has type %s, expected %s" % [path, type_string(typeof(value)), type_string(expected_type)])
		return {"value": _empty_value(expected_type), "errors": errors}
	return {"value": value, "errors": errors}

static func _validate_catalog(catalog: Dictionary) -> void:
	var errors: Array = catalog.get("errors", [])
	for category in REQUIRED_FIELDS:
		var entries: Variant = catalog.get(category, {})
		if typeof(entries) == TYPE_DICTIONARY:
			for entry_id in (entries as Dictionary).keys():
				_validate_entry(category, str(entry_id), (entries as Dictionary)[entry_id], errors)
		elif typeof(entries) == TYPE_ARRAY:
			for index in range((entries as Array).size()):
				var entry: Variant = (entries as Array)[index]
				var entry_id := str(index)
				if typeof(entry) == TYPE_DICTIONARY and (entry as Dictionary).has("id"):
					entry_id = str((entry as Dictionary).get("id", index))
				_validate_entry(category, entry_id, entry, errors)
	_validate_unique_ids("cooking_recipes", catalog.get("cooking_recipes", []), errors)
	_validate_unique_ids("quests", catalog.get("quests", []), errors)
	_validate_unique_ids("board_quest_templates", catalog.get("board_quest_templates", []), errors)
	_validate_unique_ids("crafting_recipes", catalog.get("crafting_recipes", []), errors)
	_validate_unique_ids("npc_group_events", catalog.get("npc_group_events", []), errors)
	_validate_artisan_recipes(catalog.get("artisan_stations", {}), errors)

static func _validate_artisan_recipes(raw_stations: Variant, errors: Array) -> void:
	if typeof(raw_stations) != TYPE_DICTIONARY:
		return
	for station_id in (raw_stations as Dictionary).keys():
		var station: Dictionary = (raw_stations as Dictionary)[station_id]
		var station_inputs: Array = station.get("inputs", [])
		for raw_recipe in station.get("recipes", []):
			if typeof(raw_recipe) != TYPE_DICTIONARY:
				errors.append("artisan_stations.%s recipe must be an object" % station_id)
				continue
			var recipe: Dictionary = raw_recipe
			var output_item := str(recipe.get("output_item", ""))
			if output_item.is_empty() or not recipe.has("output_zh") or not recipe.has("output_en") or int(recipe.get("sell_price", 0)) <= 0 or int(recipe.get("days", 0)) <= 0:
				errors.append("artisan_stations.%s has an incomplete recipe" % station_id)
			for input_item in recipe.get("inputs", []):
				if not station_inputs.has(input_item):
					errors.append("artisan_stations.%s recipe input '%s' is not declared" % [station_id, input_item])

static func _validate_entry(category: String, entry_id: String, raw_entry: Variant, errors: Array) -> void:
	if typeof(raw_entry) != TYPE_DICTIONARY:
		errors.append("%s.%s must be an object" % [category, entry_id])
		return
	var entry: Dictionary = raw_entry
	for field in REQUIRED_FIELDS.get(category, []):
		if not entry.has(field):
			errors.append("%s.%s is missing field '%s'" % [category, entry_id, field])

static func _validate_unique_ids(category: String, raw_entries: Variant, errors: Array) -> void:
	if typeof(raw_entries) != TYPE_ARRAY:
		return
	var seen: Dictionary = {}
	for raw_entry in raw_entries as Array:
		if typeof(raw_entry) != TYPE_DICTIONARY:
			continue
		var entry_id := str((raw_entry as Dictionary).get("id", ""))
		if entry_id.is_empty():
			continue
		if seen.has(entry_id):
			errors.append("Duplicate %s id: %s" % [category, entry_id])
		seen[entry_id] = true

static func _empty_value(expected_type: int) -> Variant:
	return [] if expected_type == TYPE_ARRAY else {}

static func _normalize_json_numbers(value: Variant) -> Variant:
	match typeof(value):
		TYPE_FLOAT:
			var number := float(value)
			return int(number) if is_equal_approx(number, round(number)) else number
		TYPE_ARRAY:
			var normalized_array: Array = []
			for item in value as Array:
				normalized_array.append(_normalize_json_numbers(item))
			return normalized_array
		TYPE_DICTIONARY:
			var normalized_dictionary: Dictionary = {}
			for key in (value as Dictionary).keys():
				normalized_dictionary[key] = _normalize_json_numbers((value as Dictionary)[key])
			return normalized_dictionary
		_:
			return value
