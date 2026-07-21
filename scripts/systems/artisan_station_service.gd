class_name ArtisanStationService
extends RefCounted

const EMPTY_STATE := {
	"input_item": "",
	"output_item": "",
	"ready": false,
	"days_remaining": 0,
}

static func recipe_for_input(definition: Dictionary, input_item: String) -> Dictionary:
	for raw_recipe in definition.get("recipes", []):
		if typeof(raw_recipe) != TYPE_DICTIONARY:
			continue
		var recipe: Dictionary = raw_recipe
		if (recipe.get("inputs", []) as Array).has(input_item):
			return recipe
	return {}

static func product_definition(definitions: Dictionary, output_item: String) -> Dictionary:
	for raw_definition in definitions.values():
		var definition: Dictionary = raw_definition
		if str(definition.get("output_item", "")) == output_item:
			return {
				"item_id": output_item,
				"name_zh": str(definition.get("output_zh", output_item)),
				"name_en": str(definition.get("output_en", output_item)),
				"sell_price": int(definition.get("sell_price", 0)),
			}
		for raw_recipe in definition.get("recipes", []):
			if typeof(raw_recipe) != TYPE_DICTIONARY:
				continue
			var recipe: Dictionary = raw_recipe
			if str(recipe.get("output_item", "")) == output_item:
				return {
					"item_id": output_item,
					"name_zh": str(recipe.get("output_zh", output_item)),
					"name_en": str(recipe.get("output_en", output_item)),
					"sell_price": int(recipe.get("sell_price", 0)),
				}
	return {}

static func product_ids(definitions: Dictionary) -> Array[String]:
	var ids: Array[String] = []
	for raw_definition in definitions.values():
		var definition: Dictionary = raw_definition
		var legacy_id := str(definition.get("output_item", ""))
		if not legacy_id.is_empty() and not ids.has(legacy_id):
			ids.append(legacy_id)
		for raw_recipe in definition.get("recipes", []):
			if typeof(raw_recipe) != TYPE_DICTIONARY:
				continue
			var output_item := str((raw_recipe as Dictionary).get("output_item", ""))
			if not output_item.is_empty() and not ids.has(output_item):
				ids.append(output_item)
	return ids

static func default_states(definitions: Dictionary) -> Dictionary:
	var states := {}
	for station_id in definitions.keys():
		states[str(station_id)] = EMPTY_STATE.duplicate(true)
	return states

static func normalize_states(raw_states: Variant, definitions: Dictionary) -> Dictionary:
	var states := default_states(definitions)
	if typeof(raw_states) != TYPE_DICTIONARY:
		return states
	for station_id in definitions.keys():
		var raw_state: Variant = (raw_states as Dictionary).get(station_id, {})
		if typeof(raw_state) != TYPE_DICTIONARY:
			continue
		var definition: Dictionary = definitions[station_id]
		var state: Dictionary = raw_state
		var input_item := str(state.get("input_item", ""))
		var output_item := str(state.get("output_item", ""))
		var valid_inputs: Array = definition.get("inputs", [])
		if not input_item.is_empty() and not valid_inputs.has(input_item):
			input_item = ""
		if not output_item.is_empty() and product_definition({station_id: definition}, output_item).is_empty():
			output_item = ""
		var ready := bool(state.get("ready", false)) and not output_item.is_empty()
		var recipe := recipe_for_input(definition, input_item)
		var default_days := int(recipe.get("days", 1)) if not recipe.is_empty() else 1
		var days_remaining := 0 if ready or input_item.is_empty() else clampi(int(state.get("days_remaining", default_days)), 1, maxi(default_days, 1))
		states[str(station_id)] = {
			"input_item": input_item,
			"output_item": output_item,
			"ready": ready,
			"days_remaining": days_remaining,
		}
	return states

static func advance_day(states: Dictionary, definitions: Dictionary) -> int:
	var completed := 0
	for station_id in definitions.keys():
		var state: Dictionary = states.get(station_id, EMPTY_STATE).duplicate(true)
		if bool(state.get("ready", false)) or str(state.get("input_item", "")).is_empty():
			continue
		var definition: Dictionary = definitions[station_id]
		var recipe := recipe_for_input(definition, str(state.get("input_item", "")))
		var days_remaining := maxi(int(state.get("days_remaining", int(recipe.get("days", 1)))), 1) - 1
		state["days_remaining"] = days_remaining
		if days_remaining > 0:
			states[str(station_id)] = state
			continue
		state["output_item"] = str(recipe.get("output_item", definition.get("output_item", "")))
		state["ready"] = not str(state["output_item"]).is_empty()
		states[str(station_id)] = state
		completed += 1
	return completed

static func first_available_input(definition: Dictionary, inventory_count: Callable) -> String:
	for item_id in definition.get("inputs", []):
		if int(inventory_count.call(str(item_id))) > 0:
			return str(item_id)
	return ""

static func station_cell(definition: Dictionary) -> Vector2i:
	var raw_cell: Array = definition.get("cell", [])
	if raw_cell.size() < 2:
		return Vector2i(-9999, -9999)
	return Vector2i(int(raw_cell[0]), int(raw_cell[1]))
