class_name FishingTuningService
extends RefCounted

# 钓鱼调参服务只处理配置文件、字段校验和历史记录；游戏内反馈仍由 FarmScene 负责。
const OVERRIDE_PATH := "res://data/fishing_tuning_overrides.json"
const HISTORY_PATH := "res://reports/economy/fishing_tuning_history.md"
const HISTORY_DATA_PATH := "res://reports/economy/fishing_tuning_history.json"
const ORDERED_FIELDS := ["difficulty", "speed", "pause", "burst", "reverse", "bias", "price", "intensity", "weight", "level_weight", "treasure", "trash"]
const FIELD_RANGES := {
	"price": Vector2(1, 999),
	"difficulty": Vector2(0.25, 2.5),
	"intensity": Vector2(0.45, 1.8),
	"speed": Vector2(0.45, 1.8),
	"pause": Vector2(0.0, 0.9),
	"burst": Vector2(0.0, 0.75),
	"bias": Vector2(-0.55, 0.55),
	"reverse": Vector2(0.0, 0.75),
	"weight": Vector2(0, 80),
	"level_weight": Vector2(0, 20),
	"treasure": Vector2(-12, 20),
	"trash": Vector2(-12, 24),
}

static func default_value(field: String) -> Variant:
	match field:
		"price", "weight", "level_weight", "treasure", "trash":
			return 0
		"difficulty", "intensity", "speed":
			return 1.0
		"pause":
			return 0.28
		"burst":
			return 0.18
		"reverse":
			return 0.22
		"bias":
			return 0.0
		_:
			return 0

static func format_value(field: String, value: Variant) -> String:
	if field in ["price", "weight", "level_weight", "treasure", "trash"]:
		return str(int(value))
	return "%.2f" % float(value)

static func sanitize_value(field: String, value: Variant) -> Variant:
	var range: Vector2 = FIELD_RANGES.get(field, Vector2(0, 1))
	var clamped := clampf(float(value), range.x, range.y)
	if field in ["price", "weight", "level_weight", "treasure", "trash"]:
		return int(round(clamped))
	return snappedf(clamped, 0.01)

static func validated_patch(raw_patch: Dictionary) -> Dictionary:
	var patch := {}
	for key in raw_patch.keys():
		var field := str(key)
		if FIELD_RANGES.has(field):
			patch[field] = sanitize_value(field, raw_patch[key])
	return patch

static func sanitize_config(raw_config: Dictionary) -> Dictionary:
	var result := {}
	for fish_id in raw_config.keys():
		var raw_entry: Variant = raw_config.get(fish_id)
		if typeof(raw_entry) != TYPE_DICTIONARY:
			continue
		var entry := validated_patch(raw_entry as Dictionary)
		if not entry.is_empty():
			result[str(fish_id)] = entry
	return result

static func read_override_config() -> Dictionary:
	if not FileAccess.file_exists(OVERRIDE_PATH):
		return {"ok": true, "config": {}}
	var file := FileAccess.open(OVERRIDE_PATH, FileAccess.READ)
	if file == null:
		return {"ok": false, "config": {}}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return {"ok": false, "config": {}}
	return {"ok": true, "config": sanitize_config(parsed as Dictionary)}

static func write_override_file(config: Dictionary) -> bool:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://data"))
	var file := FileAccess.open(OVERRIDE_PATH, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(sanitize_config(config), "\t", false))
	return true

static func load_overrides() -> Dictionary:
	var read_result := read_override_config()
	if not bool(read_result.get("ok", false)):
		return {"ok": false, "overrides": {}}
	return {"ok": true, "overrides": read_result.get("config", {})}

static func change_rows(before_tuning: Dictionary, patch: Dictionary) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for field in ORDERED_FIELDS:
		if not patch.has(field):
			continue
		var before_value: Variant = before_tuning.get(field, default_value(field))
		var after_value: Variant = sanitize_value(field, patch[field])
		var before_text := format_value(field, before_value)
		var after_text := format_value(field, after_value)
		if before_text == after_text:
			continue
		rows.append({"field": field, "before": before_text, "after": after_text})
	return rows

static func change_rows_from_tuning(before_tuning: Dictionary, after_tuning: Dictionary) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for field in ORDERED_FIELDS:
		if not before_tuning.has(field) and not after_tuning.has(field):
			continue
		var before_value: Variant = before_tuning.get(field, default_value(field))
		var after_value: Variant = after_tuning.get(field, default_value(field))
		var before_text := format_value(field, before_value)
		var after_text := format_value(field, after_value)
		if before_text == after_text:
			continue
		rows.append({"field": field, "before": before_text, "after": after_text})
	return rows

static func preview_lines(current_tuning: Dictionary, patch: Dictionary) -> Array[String]:
	var lines: Array[String] = []
	for change in change_rows(current_tuning, patch):
		lines.append("%s: %s -> %s" % [str(change.get("field", "")), str(change.get("before", "")), str(change.get("after", ""))])
	return lines

static func append_history(summary: Dictionary, fish_id: String, fish_name: String, before_tuning: Dictionary, after_tuning: Dictionary, config_before: Dictionary, config_after: Dictionary) -> void:
	var changes := change_rows_from_tuning(before_tuning, after_tuning)
	if changes.is_empty():
		return
	var lines := history_lines(summary, fish_id, fish_name, changes)
	if lines.is_empty():
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://reports/economy"))
	var file_exists := FileAccess.file_exists(HISTORY_PATH)
	var file := FileAccess.open(HISTORY_PATH, FileAccess.READ_WRITE if file_exists else FileAccess.WRITE)
	if file == null:
		return
	if file_exists:
		file.seek_end()
	else:
		file.store_line("# Fishing Tuning History")
		file.store_line("")
	for line in lines:
		file.store_line(line)
	append_history_data(summary, fish_id, fish_name, changes, config_before, config_after)

static func history_lines(summary: Dictionary, fish_id: String, fish_name: String, changes: Array[Dictionary]) -> Array[String]:
	var lines: Array[String] = []
	if changes.is_empty():
		return lines
	lines.append("## %s - %s" % [Time.get_datetime_string_from_system(false, true), fish_name])
	lines.append("")
	lines.append("- Fish ID: `%s`" % fish_id)
	lines.append("- Samples: %d" % int(summary.get("attempts", 0)))
	lines.append("- Real Success: %.1f%%" % (float(summary.get("success_rate", 0.0)) * 100.0))
	lines.append("- Sim Success: %.1f%%" % (float(summary.get("sim_success_rate", 0.0)) * 100.0))
	lines.append("- Delta: %+.1f%%" % (float(summary.get("success_delta", 0.0)) * 100.0))
	lines.append("- Perfect: %.1f%%" % (float(summary.get("perfect_rate", 0.0)) * 100.0))
	lines.append("- G/Cast: %.1f" % float(summary.get("gold_per_attempt", 0.0)))
	lines.append("- Suggestion: %s" % str(summary.get("suggestion", "")))
	lines.append("")
	lines.append("| Field | Before | After |")
	lines.append("| --- | ---: | ---: |")
	for change in changes:
		lines.append("| %s | %s | %s |" % [str(change.get("field", "")), str(change.get("before", "")), str(change.get("after", ""))])
	lines.append("")
	return lines

static func append_history_data(summary: Dictionary, fish_id: String, fish_name: String, changes: Array[Dictionary], config_before: Dictionary, config_after: Dictionary) -> void:
	var records := read_history_records()
	records.push_front({
		"timestamp": Time.get_datetime_string_from_system(false, true),
		"fish_id": fish_id,
		"fish_name": fish_name,
		"attempts": int(summary.get("attempts", 0)),
		"success_rate": float(summary.get("success_rate", 0.0)),
		"sim_success_rate": float(summary.get("sim_success_rate", 0.0)),
		"success_delta": float(summary.get("success_delta", 0.0)),
		"perfect_rate": float(summary.get("perfect_rate", 0.0)),
		"gold_per_attempt": float(summary.get("gold_per_attempt", 0.0)),
		"suggestion": str(summary.get("suggestion", "")),
		"changes": changes,
		"config_before": config_before.duplicate(true),
		"config_after": config_after.duplicate(true),
	})
	while records.size() > 30:
		records.pop_back()
	write_history_records(records)

static func read_history_records() -> Array[Dictionary]:
	if not FileAccess.file_exists(HISTORY_DATA_PATH):
		return []
	var file := FileAccess.open(HISTORY_DATA_PATH, FileAccess.READ)
	if file == null:
		return []
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_ARRAY:
		return []
	var records: Array[Dictionary] = []
	for raw_record in parsed as Array:
		if typeof(raw_record) == TYPE_DICTIONARY:
			records.append((raw_record as Dictionary).duplicate(true))
	return records

static func write_history_records(records: Array[Dictionary]) -> bool:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://reports/economy"))
	var file := FileAccess.open(HISTORY_DATA_PATH, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(records, "\t", false))
	return true

static func config_entries(overrides: Dictionary, fish_names: Dictionary) -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	for fish_id in overrides.keys():
		var entry: Dictionary = overrides.get(fish_id, {})
		var field_parts: Array[String] = []
		for field in ORDERED_FIELDS:
			if entry.has(field):
				field_parts.append("%s=%s" % [field, format_value(field, entry.get(field))])
		entries.append({
			"fish_id": str(fish_id),
			"fish_name": str(fish_names.get(str(fish_id), str(fish_id))),
			"fields": ", ".join(field_parts),
		})
	entries.sort_custom(func(left: Dictionary, right: Dictionary) -> bool:
		return str(left.get("fish_name", "")) < str(right.get("fish_name", ""))
	)
	return entries
