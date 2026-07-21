extends SceneTree

const FARM_SCENE := preload("res://scenes/world/farm_scene.tscn")

const REPORT_PATH := "res://reports/economy/crab_pot_economy_benchmark.md"
const POT_COUNTS := [4, 8, 12, 18]

var scene: Node

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	scene = FARM_SCENE.instantiate()
	root.add_child(scene)
	await process_frame
	await process_frame
	scene.language = "en"

	var lines: Array[String] = []
	lines.append("# Crab Pot Economy Benchmark")
	lines.append("")
	lines.append("Generated at: %s" % Time.get_datetime_string_from_system(false, true))
	lines.append("")
	lines.append("## Assumptions")
	lines.append("")
	lines.append("- One baited crab pot produces one result after sleeping.")
	lines.append("- Drift Trash has 0G direct sell value; aquatic catches use the real crab pot sell prices.")
	lines.append("- Basic and advanced bait use tackle shop prices as daily input cost; reinforced pots discount expected bait cost by their bait-retention chance.")
	lines.append("- The maintenance kit is treated as bundled basic bait and convenience: its price is spread across up to %d nearby pots." % int(scene.CRAB_POT_MAINTENANCE_MAX_POTS))
	lines.append("- This benchmark measures stable passive income only; board quests, cooking value, and collection value are not included.")
	lines.append("")
	lines.append("## Per Pot Expected Value")
	lines.append("")
	lines.append("| Water | Pot | Bait Mode | Gross/Pot | Cost/Pot | Net/Pot | Trash | Catch Mix |")
	lines.append("| --- | --- | --- | ---: | ---: | ---: | ---: | --- |")
	var location_ids := [scene.FISH_LOCATION_FARM_POND, scene.FISH_LOCATION_TOWN_POND, scene.FISH_LOCATION_RIVER, scene.FISH_LOCATION_BEACH]
	for location_id in location_ids:
		for pot_type in _pot_types():
			for bait_id in [scene.FISH_BAIT, scene.FISH_BAIT_ADVANCED]:
				var row := _expected_row(location_id, bait_id, _effective_bait_cost(bait_id, pot_type), pot_type)
				lines.append(_format_expected_row(row))
			var kit_row := _expected_row(location_id, scene.FISH_BAIT, _effective_pot_cost(_maintenance_cost_per_pot(), pot_type), pot_type)
			kit_row["mode"] = "maintenance kit"
			lines.append(_format_expected_row(kit_row))
	lines.append("")
	lines.append("## Daily Net By Pot Count")
	lines.append("")
	lines.append("| Water | Pot | Bait Mode | 4 Pots | 8 Pots | 12 Pots | 18 Pots |")
	lines.append("| --- | --- | --- | ---: | ---: | ---: | ---: |")
	for location_id in location_ids:
		for pot_type in _pot_types():
			for mode in ["basic bait", "advanced bait", "maintenance kit"]:
				var bait_id: String = scene.FISH_BAIT_ADVANCED if mode == "advanced bait" else scene.FISH_BAIT
				var cost: float = _effective_bait_cost(bait_id, pot_type) if mode != "maintenance kit" else _effective_pot_cost(_maintenance_cost_per_pot(), pot_type)
				var row := _expected_row(location_id, bait_id, cost, pot_type)
				var values: Array[String] = []
				for pot_count in POT_COUNTS:
					values.append("%.0f" % (float(row.get("net", 0.0)) * float(pot_count)))
				lines.append("| %s | %s | %s | %s |" % [_location_name(location_id), _pot_type_name(pot_type), mode, " | ".join(values)])
	lines.append("")
	lines.append("## Reference Baselines")
	lines.append("")
	lines.append("| Activity | Daily Net | Note |")
	lines.append("| --- | ---: | --- |")
	lines.append("| 8-tile early turnip loop | 40 | After seed cost, before quality variance |")
	lines.append("| 4 chickens Lv1 | 212 | Fully cared, estimated quality mix |")
	lines.append("| Shallow mine run | 150 | Conservative 100 stamina reference |")
	lines.append("| Mid mine run | 260 | Better tool/deeper drop reference |")
	lines.append("")
	lines.append("## Balance Reading")
	lines.append("")
	lines.append("- Farm pond crab pots should be low-maintenance but modest, because they are safest and closest to home.")
	lines.append("- River and beach pots can pay better because they require leaving the farm, but large pot networks should not outpace active mining without investment.")
	lines.append("- Maintenance kits should save clicks and walking, not create better profit than buying bait directly.")

	_write_report(lines)
	print("Crab pot economy benchmark written to %s" % ProjectSettings.globalize_path(REPORT_PATH))
	scene.queue_free()
	await process_frame
	quit(0)

func _expected_row(location_id: String, bait_id: String, cost_per_pot: float, pot_type := "basic") -> Dictionary:
	var table: Array[Dictionary] = scene._crab_pot_loot_table_for(location_id, bait_id, pot_type)
	var total_weight := 0
	for entry in table:
		total_weight += maxi(int(entry.get("weight", 0)), 0)
	if total_weight <= 0:
		return {"location": location_id, "pot": pot_type, "mode": _bait_mode_name(bait_id), "gross": 0.0, "cost": cost_per_pot, "net": -cost_per_pot, "trash": 0.0, "mix": "-"}
	var gross := 0.0
	var trash_weight := 0
	var mix_parts: Array[String] = []
	for entry in table:
		var item_id := str(entry.get("item", ""))
		var weight := maxi(int(entry.get("weight", 0)), 0)
		var chance := float(weight) / float(total_weight)
		if item_id == scene.FISHING_TRASH_ITEM:
			trash_weight += weight
		else:
			gross += float(scene._crab_pot_catch_sell_price(item_id)) * chance
		mix_parts.append("%s %.0f%%" % [_short_item_name(item_id), chance * 100.0])
	return {
		"location": location_id,
		"pot": pot_type,
		"mode": _bait_mode_name(bait_id),
		"gross": gross,
		"cost": cost_per_pot,
		"net": gross - cost_per_pot,
		"trash": float(trash_weight) / float(total_weight),
		"mix": ", ".join(mix_parts),
	}

func _format_expected_row(row: Dictionary) -> String:
	return "| %s | %s | %s | %.1f | %.1f | %.1f | %.0f%% | %s |" % [
		_location_name(str(row.get("location", ""))),
		_pot_type_name(str(row.get("pot", "basic"))),
		str(row.get("mode", "")),
		float(row.get("gross", 0.0)),
		float(row.get("cost", 0.0)),
		float(row.get("net", 0.0)),
		float(row.get("trash", 0.0)) * 100.0,
		str(row.get("mix", "")),
	]

func _bait_mode_name(bait_id: String) -> String:
	if bait_id == scene.FISH_BAIT_ADVANCED:
		return "advanced bait"
	return "basic bait"

func _bait_cost(bait_id: String) -> float:
	var products: Dictionary = scene.FISHING_BAIT_PRODUCTS
	var product: Dictionary = products.get(bait_id, {})
	return float(product.get("price", scene.FISHING_SHOP_BAIT_PRICE))

func _effective_bait_cost(bait_id: String, pot_type: String) -> float:
	return _effective_pot_cost(_bait_cost(bait_id), pot_type)

func _effective_pot_cost(cost: float, pot_type: String) -> float:
	var retain_chance := float(scene._crab_pot_retain_bait_chance(pot_type)) / 100.0
	return cost * clampf(1.0 - retain_chance, 0.0, 1.0)

func _maintenance_cost_per_pot() -> float:
	var product: Dictionary = scene.CRAB_POT_MAINTENANCE_KIT_PRODUCT
	return float(product.get("price", 0)) / float(maxi(int(scene.CRAB_POT_MAINTENANCE_MAX_POTS), 1))

func _pot_types() -> Array[String]:
	return [scene.CRAB_POT_TYPE_BASIC, scene.CRAB_POT_TYPE_REINFORCED]

func _pot_type_name(pot_type: String) -> String:
	if pot_type == scene.CRAB_POT_TYPE_REINFORCED:
		return "reinforced"
	return "basic"

func _location_name(location_id: String) -> String:
	match location_id:
		scene.FISH_LOCATION_TOWN_POND:
			return "Town pond"
		scene.FISH_LOCATION_RIVER:
			return "River"
		scene.FISH_LOCATION_BEACH:
			return "Beach"
		_:
			return "Farm pond"

func _short_item_name(item_id: String) -> String:
	if item_id == scene.FISHING_TRASH_ITEM:
		return "Trash"
	if scene._is_crab_pot_catch_item(item_id):
		return scene._storage_item_name(item_id)
	return item_id

func _write_report(lines: Array[String]) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://reports/economy"))
	var file := FileAccess.open(REPORT_PATH, FileAccess.WRITE)
	for line in lines:
		file.store_line(line)
