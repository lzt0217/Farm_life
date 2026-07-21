extends SceneTree

const FARM_SCENE := preload("res://scenes/world/farm_scene.tscn")
const REPORT_PATH := "res://reports/world/outdoor_exploration_pacing.md"
const SEASON_NAMES := ["Spring", "Summer", "Fall", "Winter"]

var scene: Node
var failures: Array[String] = []

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	scene = FARM_SCENE.instantiate()
	root.add_child(scene)
	await process_frame
	await process_frame
	scene.language = "en"

	var rows: Array[Dictionary] = []
	rows.append_array(_location_rows(scene.LOCATION_FOREST, scene.forest_map))
	rows.append_array(_location_rows(scene.LOCATION_BEACH, scene.beach_map))
	rows.append(_forest_cave_loop_row(false))
	rows.append(_forest_cave_loop_row(true))
	_run_threshold_checks(rows)
	_write_report(rows)
	if failures.is_empty():
		print("Outdoor exploration pacing written to %s" % ProjectSettings.globalize_path(REPORT_PATH))
		scene.queue_free()
		await process_frame
		quit(0)
		return
	for failure in failures:
		push_error(failure)
	scene.queue_free()
	await process_frame
	quit(1)

func _location_rows(location_id: String, map_node: Node) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	var start: Vector2i = map_node.spawn_cell()
	if location_id == scene.LOCATION_FOREST and map_node.has_method("set_discovery_state"):
		map_node.set_discovery_state({"hidden_grove_unlocked": false, "old_bridge_repaired": false})
	var distances := _bfs_distances(location_id, map_node, start)
	for target in _targets_for(location_id, map_node):
		var cells: Array[Vector2i] = target.get("cells", [])
		rows.append({
			"location": location_id,
			"type": str(target.get("type", "target")),
			"name": str(target.get("name", "")),
			"distance": _nearest_distance(distances, cells),
			"note": str(target.get("note", "")),
		})
	if location_id == scene.LOCATION_FOREST and map_node.has_method("set_discovery_state"):
		map_node.set_discovery_state({"hidden_grove_unlocked": true, "old_bridge_repaired": true})
		var unlocked_distances := _bfs_distances(location_id, map_node, start)
		rows.append({
			"location": location_id,
			"type": "secret",
			"name": "Hidden grove chest",
			"distance": _nearest_distance(unlocked_distances, _interaction_cells(location_id, map_node, map_node.FOREST_HIDDEN_GROVE_CHEST_CELL)),
			"note": "optional Axe Lv.2 branch; measured after unlock",
		})
		rows.append({
			"location": location_id,
			"type": "loop",
			"name": "Repaired bridge cave entrance",
			"distance": _nearest_distance(unlocked_distances, _interaction_cells(location_id, map_node, map_node.FOREST_BRIDGE_CAVE_ENTRANCE_CELL)),
			"note": "west-bank entrance after bridge repair",
		})
	for season_index in range(SEASON_NAMES.size()):
		if map_node.has_method("set_season_visuals"):
			map_node.set_season_visuals(season_index)
		var forage_cells: Array = map_node.forage_cells()
		var season_distances: Array[int] = []
		for raw_cell in forage_cells:
			var cell: Vector2i = raw_cell
			season_distances.append(_nearest_distance(distances, _interaction_cells(location_id, map_node, cell)))
		rows.append({
			"location": location_id,
			"type": "forage",
			"name": "%s forage route" % SEASON_NAMES[season_index],
			"distance": _average_distance(season_distances),
			"note": "%d spots, nearest %d, farthest %d" % [forage_cells.size(), _min_int(season_distances), _max_int(season_distances)],
		})
	if map_node.has_method("set_season_visuals"):
		map_node.set_season_visuals(scene._get_season_index())
	return rows

func _targets_for(location_id: String, map_node: Node) -> Array[Dictionary]:
	if location_id == scene.LOCATION_BEACH:
		return [
			{"type": "exit", "name": "Town return", "cells": _interaction_cells(location_id, map_node, map_node.BEACH_EXIT_CELL), "note": "daily return path"},
			{"type": "fishing", "name": "Beach water", "cells": _water_edge_cells(location_id, map_node, _rect_cells(map_node.BEACH_WATER_RECT)), "note": "nearest castable shoreline"},
			{"type": "landmark", "name": "Shell line", "cells": _interaction_cells(location_id, map_node, map_node.BEACH_SHELL_LINE_CELL), "note": "early beach forage read"},
			{"type": "landmark", "name": "Tidepool", "cells": _interaction_cells(location_id, map_node, map_node.BEACH_TIDEPOOL_CELL), "note": "rare forage and Finn clue point"},
			{"type": "landmark", "name": "Driftwood pile", "cells": _interaction_cells(location_id, map_node, map_node.BEACH_DRIFTWOOD_CELL), "note": "mid route reward"},
			{"type": "connector", "name": "Mountain stele / forest trail", "cells": _interaction_cells(location_id, map_node, map_node.BEACH_MOUNTAIN_STELE_CELL), "note": "long connector route"},
		]
	return [
		{"type": "exit", "name": "Town return", "cells": _interaction_cells(location_id, map_node, map_node.FOREST_EXIT_CELL), "note": "daily return path"},
		{"type": "fishing", "name": "Mountain stream", "cells": _water_edge_cells(location_id, map_node, map_node._forest_stream_cells()), "note": "nearest river fishing edge"},
		{"type": "fishing", "name": "Forest lake", "cells": _water_edge_cells(location_id, map_node, _rect_cells(map_node.FOREST_LAKE_RECT)), "note": "pond fishing detour"},
		{"type": "landmark", "name": "Old stump", "cells": _interaction_cells(location_id, map_node, map_node.FOREST_STUMP_CELL), "note": "Lina clue point"},
		{"type": "landmark", "name": "Forest clearing", "cells": _interaction_cells(location_id, map_node, map_node.FOREST_CLEARING_CELL), "note": "season flower point"},
		{"type": "landmark", "name": "Old trail", "cells": _interaction_cells(location_id, map_node, map_node.FOREST_OLD_TRAIL_CELL), "note": "Orin route memory point"},
		{"type": "repair", "name": "Old bridge repair post", "cells": _interaction_cells(location_id, map_node, map_node.FOREST_BRIDGE_REPAIR_CELL), "note": "materials open the cave loop"},
		{"type": "secret_gate", "name": "Hidden grove fallen log", "cells": _interaction_cells(location_id, map_node, map_node.FOREST_HIDDEN_GROVE_GATE_CELL), "note": "Axe Lv.2 optional branch"},
		{"type": "connector", "name": "Beach trail exit", "cells": _interaction_cells(location_id, map_node, map_node.FOREST_TRAIL_EXIT_CELL), "note": "forest to beach connector"},
	]

func _bfs_distances(location_id: String, map_node: Node, start: Vector2i) -> Dictionary:
	var distances: Dictionary = {}
	var queue: Array[Vector2i] = []
	if _is_walkable(location_id, map_node, start):
		distances[_cell_key(start)] = 0
		queue.append(start)
	var cursor := 0
	while cursor < queue.size():
		var cell: Vector2i = queue[cursor]
		cursor += 1
		var distance := int(distances.get(_cell_key(cell), 0))
		for offset in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var neighbor: Vector2i = cell + offset
			var key := _cell_key(neighbor)
			if distances.has(key) or not _is_walkable(location_id, map_node, neighbor):
				continue
			distances[key] = distance + 1
			queue.append(neighbor)
	return distances

func _is_walkable(location_id: String, map_node: Node, cell: Vector2i) -> bool:
	if cell.x < 0 or cell.y < 0 or cell.x >= map_node.COLUMNS or cell.y >= map_node.ROWS:
		return false
	if location_id == scene.LOCATION_BEACH:
		if map_node.BEACH_WATER_RECT.has_point(cell):
			return false
		return not ([map_node.BEACH_SIGN_CELL] + map_node._beach_rock_cells()).has(cell)
	if map_node._is_forest_stream_cell(cell) or map_node.FOREST_LAKE_RECT.has_point(cell):
		return false
	if cell == map_node.FOREST_BRIDGE_CELL and not map_node.is_old_bridge_repaired():
		return false
	if [map_node.FOREST_BRIDGE_CAVE_ENTRANCE_CELL, map_node.FOREST_GROVE_CAVE_ENTRANCE_CELL].has(cell):
		return false
	if map_node.has_method("is_hidden_grove_gate_cell") and map_node.is_hidden_grove_gate_cell(cell) and not map_node.is_hidden_grove_unlocked():
		return false
	return not (map_node._forest_tree_cells() + [map_node.FOREST_SIGN_CELL] + map_node._forest_rock_cells()).has(cell)

func _interaction_cells(location_id: String, map_node: Node, target: Vector2i) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	if _is_walkable(location_id, map_node, target):
		cells.append(target)
	for offset in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		var neighbor: Vector2i = target + offset
		if _is_walkable(location_id, map_node, neighbor):
			cells.append(neighbor)
	return cells

func _water_edge_cells(location_id: String, map_node: Node, water_cells: Array[Vector2i]) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	var seen: Dictionary = {}
	for water_cell in water_cells:
		for offset in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var neighbor: Vector2i = water_cell + offset
			var key := _cell_key(neighbor)
			if seen.has(key) or not _is_walkable(location_id, map_node, neighbor):
				continue
			seen[key] = true
			result.append(neighbor)
	return result

func _rect_cells(rect: Rect2i) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			cells.append(Vector2i(x, y))
	return cells

func _nearest_distance(distances: Dictionary, cells: Array[Vector2i]) -> int:
	var best := 9999
	for cell in cells:
		var key := _cell_key(cell)
		if distances.has(key):
			best = mini(best, int(distances[key]))
	return best

func _average_distance(values: Array[int]) -> int:
	if values.is_empty():
		return 9999
	var total := 0
	var count := 0
	for value in values:
		if value >= 9999:
			continue
		total += value
		count += 1
	return 9999 if count <= 0 else int(round(float(total) / float(count)))

func _min_int(values: Array[int]) -> int:
	var result := 9999
	for value in values:
		result = mini(result, value)
	return result

func _max_int(values: Array[int]) -> int:
	var result := 0
	for value in values:
		if value < 9999:
			result = maxi(result, value)
	return result

func _run_threshold_checks(rows: Array[Dictionary]) -> void:
	for row in rows:
		var distance := int(row.get("distance", 9999))
		var location_id := str(row.get("location", ""))
		var type := str(row.get("type", ""))
		var name := str(row.get("name", ""))
		if distance >= 9999:
			failures.append("%s %s is unreachable" % [location_id, name])
		if type == "connector" and distance > 46:
			failures.append("%s connector route is too long: %s %d tiles" % [location_id, name, distance])
		if type == "fishing" and distance > 24:
			failures.append("%s fishing route is too long: %s %d tiles" % [location_id, name, distance])
		if type == "forage" and distance > 34:
			failures.append("%s average forage route is too long: %s %d tiles" % [location_id, name, distance])
		if type == "secret" and distance > 60:
			failures.append("%s secret route is too long: %s %d tiles" % [location_id, name, distance])
		if type == "loop" and distance > 55:
			failures.append("%s loop connector is too long: %s %d tiles" % [location_id, name, distance])

func _forest_cave_loop_row(flooded: bool) -> Dictionary:
	var cave: Node = scene.forest_cave_map
	cave.set_discovery_state({"hidden_grove_unlocked": true, "cave_cache_claimed": false, "cave_flooded": flooded})
	var distances: Dictionary = {}
	var queue: Array[Vector2i] = [cave.BRIDGE_SPAWN_CELL]
	distances[_cell_key(cave.BRIDGE_SPAWN_CELL)] = 0
	var cursor := 0
	while cursor < queue.size():
		var cell: Vector2i = queue[cursor]
		cursor += 1
		for offset in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var neighbor: Vector2i = cell + offset
			var key := _cell_key(neighbor)
			if distances.has(key) or not cave.is_walkable_cell(neighbor):
				continue
			distances[key] = int(distances[_cell_key(cell)]) + 1
			queue.append(neighbor)
	var target_cells: Array[Vector2i] = []
	for offset in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		var neighbor: Vector2i = cave.GROVE_EXIT_CELL + offset
		if cave.is_walkable_cell(neighbor):
			target_cells.append(neighbor)
	return {
		"location": "forest_cave",
		"type": "loop",
		"name": "Cave flooded detour" if flooded else "Cave bridge-to-grove passage",
		"distance": _nearest_distance(distances, target_cells),
		"note": "post-rain right-chamber route" if flooded else "18x12 secret interior connector",
	}

func _write_report(rows: Array[Dictionary]) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://reports/world"))
	var lines: Array[String] = []
	lines.append("# Outdoor Exploration Pacing")
	lines.append("")
	lines.append("Generated at: %s" % Time.get_datetime_string_from_system(false, true))
	lines.append("")
	lines.append("Distances are 4-way grid steps from each area's spawn cell to the nearest usable/interactable tile.")
	lines.append("")
	lines.append("## Route Table")
	lines.append("")
	lines.append("| Area | Type | Target | Distance | Note |")
	lines.append("| --- | --- | --- | ---: | --- |")
	for row in rows:
		lines.append("| %s | %s | %s | %d | %s |" % [
			_location_name(str(row.get("location", ""))),
			str(row.get("type", "")),
			str(row.get("name", "")),
			int(row.get("distance", 9999)),
			str(row.get("note", "")),
		])
	lines.append("")
	lines.append("## Reading")
	lines.append("")
	lines.append("- Short daily hooks should sit within about 8-18 tiles of entry.")
	lines.append("- Optional connectors can be longer, but should stay under about 45 tiles so forest-to-beach trips still feel deliberate, not tedious.")
	lines.append("- Tool-gated secret branches may reach about 60 tiles because they are occasional distant goals, not mandatory daily stops.")
	lines.append("- Post-rain cave flooding must preserve a reachable bridge-to-grove detour instead of turning the loop into a dead end.")
	lines.append("- Forage averages should stay below the low 30s; rare/seasonal points can occupy the longer edge of a route.")
	if failures.is_empty():
		lines.append("- Current thresholds pass.")
	else:
		for failure in failures:
			lines.append("- WARNING: %s" % failure)
	var file := FileAccess.open(REPORT_PATH, FileAccess.WRITE)
	for line in lines:
		file.store_line(line)

func _location_name(location_id: String) -> String:
	if location_id == scene.LOCATION_BEACH:
		return "Beach"
	if location_id == scene.LOCATION_FOREST_CAVE:
		return "Forest Cave"
	return "Forest"

func _cell_key(cell: Vector2i) -> String:
	return "%d,%d" % [cell.x, cell.y]
