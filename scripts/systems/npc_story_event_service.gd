class_name NpcStoryEventService
extends RefCounted

static func available_group_event(definitions: Array, seen_events: Dictionary, context: Dictionary) -> Dictionary:
	var minutes := int(context.get("minutes", 12 * 60))
	if bool(context.get("rainy", false)) or minutes < 8 * 60 or minutes >= 20 * 60:
		return {}
	for raw_definition in definitions:
		if typeof(raw_definition) != TYPE_DICTIONARY:
			continue
		var definition: Dictionary = raw_definition
		var event_id := str(definition.get("id", ""))
		if event_id.is_empty() or bool(seen_events.get(event_id, false)):
			continue
		if str(definition.get("location", "")) != str(context.get("location", "")):
			continue
		if int(context.get("day", 1)) < int(definition.get("min_day", 1)):
			continue
		if int(context.get("hall_bundles", 0)) < int(definition.get("min_hall_bundles", 0)):
			continue
		if definition.has("season") and int(definition.get("season", -1)) != int(context.get("season_index", 0)):
			continue
		var required_group_event := str(definition.get("required_group_event", ""))
		if not required_group_event.is_empty() and not bool(seen_events.get(required_group_event, false)):
			continue
		var relation_events: Dictionary = context.get("relation_events", {})
		var requirements_met := true
		for required_event in definition.get("required_events", []):
			if not bool(relation_events.get(str(required_event), false)):
				requirements_met = false
				break
		if requirements_met:
			return definition.duplicate(true)
	return {}

static func cell_from_data(raw_cell: Variant, fallback := Vector2i.ZERO) -> Vector2i:
	if typeof(raw_cell) != TYPE_ARRAY or (raw_cell as Array).size() < 2:
		return fallback
	return Vector2i(int((raw_cell as Array)[0]), int((raw_cell as Array)[1]))
