extends SceneTree

const FARM_SCENE := preload("res://scenes/world/farm_scene.tscn")
const ArtisanStationService := preload("res://scripts/systems/artisan_station_service.gd")
const REPORT_PATH := "res://reports/economy/artisan_economy_benchmark.md"
const MAX_DAILY_VALUE_UPLIFT := 100.0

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
	var rows := _recipe_rows()
	_check_rows(rows)
	_write_report(rows)
	if failures.is_empty():
		print("Artisan economy benchmark written to %s" % ProjectSettings.globalize_path(REPORT_PATH))
		quit(0)
		return
	for failure in failures:
		push_error(failure)
	quit(1)

func _recipe_rows() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for station_id in scene.ARTISAN_STATION_DEFINITIONS.keys():
		var definition: Dictionary = scene.ARTISAN_STATION_DEFINITIONS[station_id]
		for raw_recipe in definition.get("recipes", []):
			var recipe: Dictionary = raw_recipe
			var raw_values: Array[int] = []
			var input_names: Array[String] = []
			for input_item in recipe.get("inputs", []):
				var item_id := str(input_item)
				raw_values.append(_raw_item_value(item_id))
				input_names.append(scene._storage_item_name(item_id))
			var output_item := str(recipe.get("output_item", ""))
			var product := ArtisanStationService.product_definition(scene.ARTISAN_STATION_DEFINITIONS, output_item)
			var days := maxi(int(recipe.get("days", 1)), 1)
			var min_raw: int = int(raw_values.min()) if not raw_values.is_empty() else 0
			var max_raw: int = int(raw_values.max()) if not raw_values.is_empty() else 0
			var output_value := int(product.get("sell_price", 0))
			rows.append({
				"station": str(definition.get("name_en", station_id)),
				"inputs": ", ".join(input_names),
				"output": str(product.get("name_en", output_item)),
				"raw_min": min_raw,
				"raw_max": max_raw,
				"output_value": output_value,
				"days": days,
				"daily_uplift_max": float(output_value - min_raw) / float(days),
				"daily_uplift_min": float(output_value - max_raw) / float(days),
			})
	return rows

func _raw_item_value(item_id: String) -> int:
	var crop_id: String = scene._crop_id_for_crop_item(item_id)
	if not crop_id.is_empty():
		return scene._crop_sell_price_for_quality(crop_id, scene._crop_quality_for_crop_item(item_id))
	if scene.ANIMAL_PRODUCT_MILK_IDS.has(item_id):
		return scene._milk_sell_price_for_quality(scene._egg_quality_for_item(item_id))
	if scene.ANIMAL_PRODUCT_GOAT_MILK_IDS.has(item_id):
		return scene._goat_milk_sell_price_for_quality(scene._egg_quality_for_item(item_id))
	if scene.ANIMAL_PRODUCT_WOOL_IDS.has(item_id):
		return scene._wool_sell_price_for_quality(scene._egg_quality_for_item(item_id))
	if scene.FISH_QUALITY_ITEM_IDS.has(item_id):
		return scene._fish_sell_price(item_id)
	return 0

func _check_rows(rows: Array[Dictionary]) -> void:
	if rows.size() != 19:
		failures.append("Expected 19 artisan recipes, found %d." % rows.size())
	for row in rows:
		if int(row.get("raw_min", 0)) <= 0 or int(row.get("output_value", 0)) <= int(row.get("raw_max", 0)):
			failures.append("%s does not add value over every declared input." % str(row.get("output", "Unknown")))
		if int(row.get("days", 0)) < 1 or int(row.get("days", 0)) > 3:
			failures.append("%s has an invalid processing duration." % str(row.get("output", "Unknown")))
		if float(row.get("daily_uplift_max", 0.0)) > MAX_DAILY_VALUE_UPLIFT:
			failures.append("%s exceeds %.0fG maximum daily value uplift." % [str(row.get("output", "Unknown")), MAX_DAILY_VALUE_UPLIFT])

func _write_report(rows: Array[Dictionary]) -> void:
	var lines: Array[String] = [
		"# Artisan Economy Benchmark",
		"",
		"| Station | Inputs | Output | Raw Value | Output | Days | Value Uplift/Day |",
		"| --- | --- | --- | ---: | ---: | ---: | ---: |",
	]
	for row in rows:
		var raw_range := "%d" % int(row.get("raw_min", 0))
		if int(row.get("raw_max", 0)) != int(row.get("raw_min", 0)):
			raw_range = "%d-%d" % [int(row.get("raw_min", 0)), int(row.get("raw_max", 0))]
		var uplift_range := "%.1f" % float(row.get("daily_uplift_min", 0.0))
		if not is_equal_approx(float(row.get("daily_uplift_min", 0.0)), float(row.get("daily_uplift_max", 0.0))):
			uplift_range = "%.1f-%.1f" % [float(row.get("daily_uplift_min", 0.0)), float(row.get("daily_uplift_max", 0.0))]
		lines.append("| %s | %s | %s | %sG | %dG | %d | %sG |" % [
			str(row.get("station", "")), str(row.get("inputs", "")), str(row.get("output", "")), raw_range,
			int(row.get("output_value", 0)), int(row.get("days", 0)), uplift_range,
		])
	lines.append("")
	lines.append("Threshold: every recipe must add value, finish in 1-3 days, and stay at or below %.0fG maximum value uplift per occupied machine-day." % MAX_DAILY_VALUE_UPLIFT)
	var file := FileAccess.open(REPORT_PATH, FileAccess.WRITE)
	if file == null:
		failures.append("Could not write artisan economy report.")
		return
	file.store_string("\n".join(lines) + "\n")
