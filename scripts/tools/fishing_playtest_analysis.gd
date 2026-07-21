extends SceneTree

# 读取真实试玩 CSV，把实测成功率、耗时和收益与当次模拟估计并排汇总。
const LOG_PATH := "user://fishing_playtest_log.csv"
const REPORT_PATH := "res://reports/economy/fishing_playtest_analysis.md"

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var rows := _read_playtest_rows()
	var summaries := _summarize_rows(rows)
	var lines := _build_report(rows.size(), summaries)
	_write_report(lines)
	print("Fishing playtest analysis written to %s" % ProjectSettings.globalize_path(REPORT_PATH))
	quit(0)

func _read_playtest_rows() -> Array[Dictionary]:
	if not FileAccess.file_exists(LOG_PATH):
		return []
	var file := FileAccess.open(LOG_PATH, FileAccess.READ)
	if file == null:
		return []
	if file.eof_reached():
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
		rows.append(row)
	return rows

func _summarize_rows(rows: Array[Dictionary]) -> Array[Dictionary]:
	var buckets := {}
	for row in rows:
		var fish_id := str(row.get("fish_id", "unknown"))
		if not buckets.has(fish_id):
			buckets[fish_id] = _new_bucket(row)
		_add_row_to_bucket(buckets[fish_id], row)
	var summaries: Array[Dictionary] = []
	for fish_id in buckets.keys():
		summaries.append(_bucket_summary(str(fish_id), buckets[fish_id]))
	summaries.sort_custom(func(left: Dictionary, right: Dictionary) -> bool:
		if int(left.get("attempts", 0)) == int(right.get("attempts", 0)):
			return str(left.get("fish_name", "")) < str(right.get("fish_name", ""))
		return int(left.get("attempts", 0)) > int(right.get("attempts", 0))
	)
	return summaries

func _new_bucket(row: Dictionary) -> Dictionary:
	return {
		"fish_name": str(row.get("fish_name", row.get("fish_id", "unknown"))),
		"behavior": str(row.get("behavior", "")),
		"attempts": 0,
		"successes": 0,
		"perfects": 0,
		"treasures": 0,
		"elapsed_total": 0.0,
		"difficulty_total": 0.0,
		"sim_success_total": 0.0,
		"sim_value_total": 0.0,
		"sell_total": 0.0,
	}

func _add_row_to_bucket(bucket: Dictionary, row: Dictionary) -> void:
	var success := _csv_bool(row.get("success", false))
	var perfect := _csv_bool(row.get("perfect", false))
	var treasure := _csv_bool(row.get("treasure", false))
	bucket["attempts"] = int(bucket.get("attempts", 0)) + 1
	bucket["successes"] = int(bucket.get("successes", 0)) + (1 if success else 0)
	bucket["perfects"] = int(bucket.get("perfects", 0)) + (1 if perfect else 0)
	bucket["treasures"] = int(bucket.get("treasures", 0)) + (1 if treasure else 0)
	bucket["elapsed_total"] = float(bucket.get("elapsed_total", 0.0)) + _csv_float(row.get("elapsed_seconds", 0.0))
	bucket["difficulty_total"] = float(bucket.get("difficulty_total", 0.0)) + _csv_float(row.get("difficulty", 0.0))
	bucket["sim_success_total"] = float(bucket.get("sim_success_total", 0.0)) + _csv_float(row.get("estimated_success_rate", -1.0))
	bucket["sim_value_total"] = float(bucket.get("sim_value_total", 0.0)) + _csv_float(row.get("expected_value", 0.0))
	bucket["sell_total"] = float(bucket.get("sell_total", 0.0)) + _csv_float(row.get("sell_price", 0.0))

func _bucket_summary(fish_id: String, bucket: Dictionary) -> Dictionary:
	var attempts := maxi(int(bucket.get("attempts", 0)), 1)
	var successes := int(bucket.get("successes", 0))
	var actual_success := float(successes) / float(attempts)
	var sim_success := float(bucket.get("sim_success_total", 0.0)) / float(attempts)
	var actual_gold_per_attempt := float(bucket.get("sell_total", 0.0)) / float(attempts)
	var sim_value := float(bucket.get("sim_value_total", 0.0)) / float(attempts)
	var sim_gold_per_attempt := sim_value * maxf(sim_success, 0.0)
	return {
		"fish_id": fish_id,
		"fish_name": bucket.get("fish_name", fish_id),
		"behavior": bucket.get("behavior", ""),
		"attempts": attempts,
		"success_rate": actual_success,
		"sim_success_rate": sim_success,
		"success_delta": actual_success - sim_success,
		"perfect_rate": float(bucket.get("perfects", 0)) / float(attempts),
		"treasure_rate": float(bucket.get("treasures", 0)) / float(attempts),
		"avg_time": float(bucket.get("elapsed_total", 0.0)) / float(attempts),
		"avg_difficulty": float(bucket.get("difficulty_total", 0.0)) / float(attempts),
		"gold_per_attempt": actual_gold_per_attempt,
		"sim_gold_per_attempt": sim_gold_per_attempt,
		"gold_delta": actual_gold_per_attempt - sim_gold_per_attempt,
		"suggestion": _tuning_suggestion(attempts, str(bucket.get("behavior", "")), actual_success, sim_success, float(bucket.get("perfects", 0)) / float(attempts), actual_gold_per_attempt, sim_gold_per_attempt),
	}

func _build_report(sample_count: int, summaries: Array[Dictionary]) -> Array[String]:
	var lines: Array[String] = []
	lines.append("# Fishing Playtest Analysis")
	lines.append("")
	lines.append("Generated at: %s" % Time.get_datetime_string_from_system(false, true))
	lines.append("")
	lines.append("Source log: `%s`" % LOG_PATH)
	lines.append("")
	if sample_count <= 0:
		lines.append("No playtest samples found yet. Enable the fishing debug overlay with F3, finish a few fishing minigames, then run this script again.")
		return lines
	lines.append("Total samples: %d" % sample_count)
	lines.append("")
	lines.append("## Fish Summary")
	lines.append("")
	lines.append("| Fish | Behavior | Samples | Difficulty | Real Success | Sim Success | Delta | Perfect | Avg Time | Real G/Cast | Sim G/Cast | Delta | Suggestion |")
	lines.append("| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | --- |")
	for summary in summaries:
		lines.append("| %s | %s | %d | %.2f | %.1f%% | %.1f%% | %+0.1f%% | %.1f%% | %.2fs | %.1f | %.1f | %+0.1f | %s |" % [
			str(summary.get("fish_name", "")),
			str(summary.get("behavior", "")),
			int(summary.get("attempts", 0)),
			float(summary.get("avg_difficulty", 0.0)),
			float(summary.get("success_rate", 0.0)) * 100.0,
			float(summary.get("sim_success_rate", 0.0)) * 100.0,
			float(summary.get("success_delta", 0.0)) * 100.0,
			float(summary.get("perfect_rate", 0.0)) * 100.0,
			float(summary.get("avg_time", 0.0)),
			float(summary.get("gold_per_attempt", 0.0)),
			float(summary.get("sim_gold_per_attempt", 0.0)),
			float(summary.get("gold_delta", 0.0)),
			str(summary.get("suggestion", "")),
		])
	lines.append("")
	lines.append("## Notes")
	lines.append("")
	lines.append("- Real Success is the observed success rate from `fishing_playtest_log.csv`.")
	lines.append("- Sim Success is the per-attempt simulator estimate that was written by the debug overlay data.")
	lines.append("- Real G/Cast counts actual sell price divided by all attempts; failed catches and junk are 0G unless they have a sell price later.")
	lines.append("- Sim G/Cast uses expected value x simulated success rate from the recorded attempt context.")
	lines.append("- Small sample counts can swing wildly; treat rows under 10 samples as directional only.")
	return lines

func _tuning_suggestion(attempts: int, behavior: String, real_success: float, sim_success: float, perfect_rate: float, real_gold: float, sim_gold: float) -> String:
	if attempts < 5:
		return "Collect more samples before tuning."
	var success_delta := real_success - sim_success
	var gold_delta := real_gold - sim_gold
	if success_delta <= -0.20:
		match behavior:
			"dart", "current":
				return "Too punishing: reduce burst/reverse speed or slightly raise catch bar."
			"sink":
				return "Too punishing: reduce sink pull or raise catch bar."
			"float":
				return "Too punishing: reduce upward bias or raise catch bar."
			_:
				return "Too punishing: lower difficulty or raise catch bar."
	if success_delta >= 0.20 and perfect_rate >= 0.35:
		return "Too easy: raise difficulty, reduce pause time, or shrink catch bar."
	if gold_delta >= 12.0 and real_success >= 0.75:
		return "Reward high for reliability: lower price or slightly increase difficulty."
	if real_success < 0.45:
		return "Low real success: soften behavior before changing price."
	if perfect_rate >= 0.60:
		return "Perfect too common: increase movement variance or reduce bar bonus."
	return "Looks healthy; keep collecting samples."

func _parse_csv_line(line: String) -> Array[String]:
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

func _csv_bool(value: Variant) -> bool:
	var text_value := str(value).strip_edges().to_lower()
	return text_value == "true" or text_value == "1" or text_value == "yes"

func _csv_float(value: Variant) -> float:
	if str(value).strip_edges().is_empty():
		return 0.0
	return float(value)

func _write_report(lines: Array[String]) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://reports/economy"))
	var file := FileAccess.open(REPORT_PATH, FileAccess.WRITE)
	for line in lines:
		file.store_line(line)
