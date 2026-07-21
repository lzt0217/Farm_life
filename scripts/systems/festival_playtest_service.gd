class_name FestivalPlaytestService
extends RefCounted

const LOG_PATH := "user://festival_minigame_playtest_log.csv"
const BACKUP_DIR := "user://festival_playtest_backups"
const MODEL_DATA_PATH := "res://reports/economy/festival_minigame_balance.json"
const GAME_ORDER := ["spring_petals", "summer_ring_toss", "autumn_sorting", "winter_lantern_order"]
const HIGH_REWARD_SCORE := {
	"spring_petals": 18,
	"summer_ring_toss": 16,
	"autumn_sorting": 25,
	"winter_lantern_order": 17,
}
const GAME_DURATION := {
	"spring_petals": 18.0,
	"summer_ring_toss": 28.0,
	"autumn_sorting": 32.0,
	"winter_lantern_order": 26.0,
}

static func read_rows() -> Array[Dictionary]:
	if not FileAccess.file_exists(LOG_PATH):
		return []
	var file := FileAccess.open(LOG_PATH, FileAccess.READ)
	if file == null or file.eof_reached():
		return []
	var headers := _parse_csv_line(file.get_line())
	var rows: Array[Dictionary] = []
	while not file.eof_reached():
		var line := file.get_line()
		if line.strip_edges().is_empty():
			continue
		var values := _parse_csv_line(line)
		var row := {}
		for index in range(headers.size()):
			row[str(headers[index])] = values[index] if index < values.size() else ""
		if GAME_ORDER.has(str(row.get("game_id", ""))):
			rows.append(row)
	return rows

static func read_model_rows() -> Array[Dictionary]:
	if not FileAccess.file_exists(MODEL_DATA_PATH):
		return []
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(MODEL_DATA_PATH))
	if typeof(parsed) != TYPE_DICTIONARY:
		return []
	var rows: Array[Dictionary] = []
	for raw_row in (parsed as Dictionary).get("rows", []):
		if typeof(raw_row) == TYPE_DICTIONARY:
			rows.append((raw_row as Dictionary).duplicate(true))
	return rows

static func summarize(rows: Array[Dictionary], model_rows: Array[Dictionary]) -> Dictionary:
	var buckets := {}
	for row in rows:
		var game_id := str(row.get("game_id", ""))
		if not GAME_ORDER.has(game_id):
			continue
		if not buckets.has(game_id):
			buckets[game_id] = {"samples": 0, "score": 0.0, "duration": 0.0, "mistakes": 0.0}
		var bucket: Dictionary = buckets[game_id]
		bucket["samples"] = int(bucket.get("samples", 0)) + 1
		bucket["score"] = float(bucket.get("score", 0.0)) + _csv_float(row.get("score", 0.0))
		bucket["duration"] = float(bucket.get("duration", 0.0)) + _csv_float(row.get("duration_seconds", 0.0))
		bucket["mistakes"] = float(bucket.get("mistakes", 0.0)) + _csv_float(row.get("mistakes", 0.0))
		buckets[game_id] = bucket
	var summaries := {}
	for game_id in GAME_ORDER:
		if not buckets.has(game_id):
			continue
		var bucket: Dictionary = buckets[game_id]
		var samples := maxi(int(bucket.get("samples", 0)), 1)
		var score_mean := float(bucket.get("score", 0.0)) / float(samples)
		var duration_mean := float(bucket.get("duration", 0.0)) / float(samples)
		var closest := _closest_model_row(str(game_id), score_mean, duration_mean, model_rows)
		summaries[game_id] = {
			"samples": samples,
			"score_mean": score_mean,
			"duration_mean": duration_mean,
			"mistakes_mean": float(bucket.get("mistakes", 0.0)) / float(samples),
			"closest_profile": str(closest.get("profile", "")),
			"closest_profile_name": str(closest.get("profile_name", "")),
		}
	return summaries

static func export_backup() -> Dictionary:
	if not FileAccess.file_exists(LOG_PATH) or read_rows().is_empty():
		return {"ok": false, "reason": "no_samples", "path": ""}
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(BACKUP_DIR))
	var timestamp := _timestamp_for_file_name()
	var backup_path := "%s/festival_playtest_%s.csv" % [BACKUP_DIR, timestamp]
	var suffix := 2
	while FileAccess.file_exists(backup_path):
		backup_path = "%s/festival_playtest_%s_%d.csv" % [BACKUP_DIR, timestamp, suffix]
		suffix += 1
	var error := DirAccess.copy_absolute(ProjectSettings.globalize_path(LOG_PATH), ProjectSettings.globalize_path(backup_path))
	return {"ok": error == OK, "reason": "" if error == OK else "copy_failed", "path": backup_path}

static func clear_current_batch() -> Dictionary:
	if not FileAccess.file_exists(LOG_PATH):
		return {"ok": false, "reason": "no_samples"}
	var error := DirAccess.remove_absolute(ProjectSettings.globalize_path(LOG_PATH))
	return {"ok": error == OK, "reason": "" if error == OK else "remove_failed"}

static func _closest_model_row(game_id: String, score_mean: float, duration_mean: float, model_rows: Array[Dictionary]) -> Dictionary:
	var closest := {}
	var closest_distance := INF
	for row in model_rows:
		if str(row.get("game", "")) != game_id:
			continue
		var score_distance := absf(score_mean - float(row.get("score_mean", 0.0))) / maxf(float(HIGH_REWARD_SCORE.get(game_id, 1)), 1.0)
		var duration_distance := absf(duration_mean - float(row.get("duration_mean", 0.0))) / maxf(float(GAME_DURATION.get(game_id, 1.0)), 1.0)
		var distance := score_distance + duration_distance
		if distance < closest_distance:
			closest_distance = distance
			closest = row
	return closest

static func _timestamp_for_file_name() -> String:
	var now := Time.get_datetime_dict_from_system()
	return "%04d%02d%02d_%02d%02d%02d" % [int(now.year), int(now.month), int(now.day), int(now.hour), int(now.minute), int(now.second)]

static func _parse_csv_line(line: String) -> Array[String]:
	var values: Array[String] = []
	var current := ""
	var in_quotes := false
	var index := 0
	while index < line.length():
		var character := line[index]
		if character == "\"":
			if in_quotes and index + 1 < line.length() and line[index + 1] == "\"":
				current += "\""
				index += 1
			else:
				in_quotes = not in_quotes
		elif character == "," and not in_quotes:
			values.append(current)
			current = ""
		else:
			current += character
		index += 1
	values.append(current)
	return values

static func _csv_float(value: Variant) -> float:
	return 0.0 if str(value).strip_edges().is_empty() else float(value)
