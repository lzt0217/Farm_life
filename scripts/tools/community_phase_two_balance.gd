extends SceneTree

const FARM_SCENE := preload("res://scenes/world/farm_scene.tscn")

const REPORT_PATH := "res://reports/economy/community_phase_two_balance.md"
const GREENHOUSE_PLANT_DAYS := 28
const TACKLE_SHOP_SAMPLE_SPEND := 500
const MINE_REFERENCE_FLOORS_PER_DAY := 10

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
	_unlock_phase_one()

	var rows := _phase_two_rows()
	_run_threshold_checks(rows)
	_write_report(rows)
	if failures.is_empty():
		print("Community phase two balance written to %s" % ProjectSettings.globalize_path(REPORT_PATH))
		quit(0)
		return
	for failure in failures:
		push_error(failure)
	quit(1)

func _unlock_phase_one() -> void:
	scene.community_unlocks["greenhouse_marker"] = true
	scene.community_unlocks["mine_shortcut"] = true
	scene.community_unlocks["tackle_discount"] = true
	scene.community_unlocks["auto_feed_boost"] = true
	for bundle in scene.COMMUNITY_BUNDLE_DEFINITIONS:
		var bundle_data: Dictionary = bundle
		scene.community_bundles_completed[str(bundle_data.get("id", ""))] = true

func _phase_two_rows() -> Array[Dictionary]:
	return [
		_greenhouse_exports_row(),
		_deep_mine_row(),
		_rare_fish_row(),
		_premium_animals_row(),
	]

func _greenhouse_exports_row() -> Dictionary:
	var base_stock: int = scene._daily_seed_stock(scene.GREENHOUSE_RARE_CROP_ID)
	scene.community_unlocks["phase2_greenhouse_exports"] = true
	var upgraded_stock: int = scene._daily_seed_stock(scene.GREENHOUSE_RARE_CROP_ID)
	scene.community_unlocks.erase("phase2_greenhouse_exports")
	var extra_stock := upgraded_stock - base_stock
	var cycle_count := floori(float(GREENHOUSE_PLANT_DAYS) / float(scene._crop_growth_days(scene.GREENHOUSE_RARE_CROP_ID)))
	var extra_seed_cost: int = extra_stock * int(scene._crop_definition(scene.GREENHOUSE_RARE_CROP_ID).get("seed_price", 0)) * cycle_count
	var extra_gross: int = extra_stock * scene._crop_sell_price(scene.GREENHOUSE_RARE_CROP_ID) * cycle_count
	var extra_net: int = extra_gross - extra_seed_cost
	var daily_net := float(extra_net) / float(GREENHOUSE_PLANT_DAYS)
	var requirement_value: int = 2 * scene._crop_sell_price_for_quality(scene.GREENHOUSE_RARE_CROP_ID, scene.QUALITY_GOLD) + _food_reference_value("starfruit_pie")
	return {
		"id": "greenhouse_exports",
		"title": "Greenhouse Export Plan",
		"requirements": "Gold Starfruit x2 + Starfruit Pie x1",
		"requirement_value": requirement_value,
		"reward": "+%d starfruit seed daily stock" % extra_stock,
		"reward_value": daily_net,
		"payback_days": _payback_days(requirement_value, daily_net),
		"risk": _greenhouse_balance_note(extra_stock, daily_net),
	}

func _deep_mine_row() -> Dictionary:
	var base_floor := _shortcut_floor_with(false)
	var upgraded_floor := _shortcut_floor_with(true)
	var floor_delta := upgraded_floor - base_floor
	var saved_floor_share := float(floor_delta) / float(maxi(MINE_REFERENCE_FLOORS_PER_DAY, 1))
	var requirement_value := 12 * 22 + 2 * 90
	return {
		"id": "deep_mine_samples",
		"title": "Deep Mine Samples",
		"requirements": "Iron Ore x12 + Gemstone x2",
		"requirement_value": requirement_value,
		"reward": "Mine shortcut +%d floors" % floor_delta,
		"reward_value": saved_floor_share,
		"payback_days": 0.0,
		"risk": _deep_mine_balance_note(floor_delta),
	}

func _rare_fish_row() -> Dictionary:
	scene.community_unlocks.erase("phase2_rare_fish")
	var base_discount: int = scene._community_tackle_discount_percent()
	scene.community_unlocks["phase2_rare_fish"] = true
	var upgraded_discount: int = scene._community_tackle_discount_percent()
	scene.community_unlocks.erase("phase2_rare_fish")
	var discount_delta := upgraded_discount - base_discount
	var sample_savings := int(round(float(TACKLE_SHOP_SAMPLE_SPEND) * float(discount_delta) / 100.0))
	var requirement_value: int = scene._fish_base_price(scene.FISH_STORM_PIKE) + scene._fish_base_price(scene.FISH_MOON_EEL)
	return {
		"id": "rare_fish_records",
		"title": "Rare Fish Records",
		"requirements": "Storm Pike x1 + Moon Eel x1",
		"requirement_value": requirement_value,
		"reward": "+%d%% hall tackle discount" % discount_delta,
		"reward_value": sample_savings,
		"payback_days": _payback_days(requirement_value, float(sample_savings)),
		"risk": _rare_fish_balance_note(discount_delta, upgraded_discount),
	}

func _premium_animals_row() -> Dictionary:
	scene.community_unlocks.erase("phase2_premium_animals")
	var base_limit := _basic_auto_feed_limit()
	scene.community_unlocks["phase2_premium_animals"] = true
	var upgraded_limit := _basic_auto_feed_limit()
	scene.community_unlocks.erase("phase2_premium_animals")
	var extra_covered := upgraded_limit - base_limit
	var requirement_value: int = scene._egg_sell_price_for_quality(scene.QUALITY_GOLD) + scene._milk_sell_price_for_quality(scene.QUALITY_GOLD) + scene._wool_sell_price_for_quality(scene.QUALITY_GOLD)
	return {
		"id": "premium_animal_goods",
		"title": "Premium Animal Goods",
		"requirements": "Gold Egg x1 + Gold Milk x1 + Gold Wool x1",
		"requirement_value": requirement_value,
		"reward": "Basic auto-feed +%d animal" % extra_covered,
		"reward_value": float(extra_covered),
		"payback_days": 0.0,
		"risk": _premium_animals_balance_note(extra_covered, upgraded_limit),
	}

func _shortcut_floor_with(phase_two: bool) -> int:
	scene.mine_deepest_unlocked_floor = 10
	scene.community_unlocks["mine_shortcut"] = true
	if phase_two:
		scene.community_unlocks["phase2_deep_mine"] = true
	else:
		scene.community_unlocks.erase("phase2_deep_mine")
	return scene._mine_shortcut_entry_floor()

func _basic_auto_feed_limit() -> int:
	scene.coop_built = true
	scene.coop_level = 1
	scene.chicken_count = 3
	scene.duck_count = 0
	scene.chickens_fed_today = 0
	scene.coop_feed_stock = 10
	scene.community_unlocks["auto_feed_boost"] = true
	scene._apply_coop_auto_feed()
	var fed_count: int = scene.chickens_fed_today
	scene.chickens_fed_today = 0
	scene.coop_feed_stock = 10
	return fed_count

func _food_reference_value(food_id: String) -> int:
	match food_id:
		"starfruit_pie":
			return 140
		_:
			return 0

func _payback_days(requirement_value: float, daily_value: float) -> float:
	if daily_value <= 0.0:
		return 0.0
	return requirement_value / daily_value

func _greenhouse_balance_note(extra_stock: int, daily_net: float) -> String:
	if extra_stock > 2:
		return "WATCH: stock bonus may overfeed starfruit economy"
	if daily_net > 120.0:
		return "WATCH: estimated stable value is high"
	return "OK: availability boost, still gated by greenhouse tiles and seed cost"

func _deep_mine_balance_note(floor_delta: int) -> String:
	if floor_delta > scene.MINE_ELEVATOR_INTERVAL:
		return "WATCH: shortcut skips more than one elevator checkpoint"
	if floor_delta <= 0:
		return "CHECK: reward does not change entry depth"
	return "OK: one checkpoint convenience, not direct ore income"

func _rare_fish_balance_note(discount_delta: int, upgraded_discount: int) -> String:
	if discount_delta > 5:
		return "WATCH: discount delta too large"
	if upgraded_discount > 10:
		return "WATCH: hall discount exceeds intended cap"
	return "OK: small long-term shop savings after rare fish gate"

func _premium_animals_balance_note(extra_covered: int, upgraded_limit: int) -> String:
	if extra_covered > 1 or upgraded_limit > 2:
		return "WATCH: basic auto-feed may replace building upgrades"
	if extra_covered <= 0:
		return "CHECK: reward does not affect basic auto-feed"
	return "OK: reduces morning friction without matching full auto-feeder"

func _run_threshold_checks(rows: Array[Dictionary]) -> void:
	for row in rows:
		var row_id := str(row.get("id", ""))
		var risk := str(row.get("risk", ""))
		if risk.begins_with("WATCH") or risk.begins_with("CHECK"):
			failures.append("Community phase two balance warning for %s: %s" % [row_id, risk])

func _write_report(rows: Array[Dictionary]) -> void:
	var lines: Array[String] = []
	lines.append("# Community Phase Two Balance")
	lines.append("")
	lines.append("Generated at: %s" % Time.get_datetime_string_from_system(false, true))
	lines.append("")
	lines.append("## Assumptions")
	lines.append("")
	lines.append("- Phase two only opens after all six Old Hall bundles are complete.")
	lines.append("- Requirement value is a rough opportunity-cost estimate, not a formal market price.")
	lines.append("- Greenhouse value assumes %d days of repeated starfruit planting and ignores board quest spikes." % GREENHOUSE_PLANT_DAYS)
	lines.append("- Mine and animal rewards are convenience/route rewards, so their value is reported as saved depth or coverage rather than direct gold.")
	lines.append("")
	lines.append("## Reward Rows")
	lines.append("")
	lines.append("| Goal | Requirements | Requirement Value | Reward | Reward Value | Payback | Note |")
	lines.append("| --- | --- | ---: | --- | ---: | ---: | --- |")
	for row in rows:
		lines.append("| %s | %s | %.0f | %s | %.1f | %.1f | %s |" % [
			str(row.get("title", "")),
			str(row.get("requirements", "")),
			float(row.get("requirement_value", 0.0)),
			str(row.get("reward", "")),
			float(row.get("reward_value", 0.0)),
			float(row.get("payback_days", 0.0)),
			str(row.get("risk", "")),
		])
	lines.append("")
	lines.append("## Reading")
	lines.append("")
	lines.append("- Starfruit stock should feel useful after the advanced greenhouse unlock, but should not create unlimited stable income because greenhouse tiles and seed cost remain the real bottlenecks.")
	lines.append("- Mine depth should save the first few clicks of a run, not skip large chunks of progression or bypass elevator milestones.")
	lines.append("- Tackle discount should remain a small long-term convenience, especially because water research also contributes to shop discount.")
	lines.append("- Premium animal auto-feed should reduce chores for early buildings, while Lv.3 coops/barns remain the true full auto-feed upgrade.")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://reports/economy"))
	var file := FileAccess.open(REPORT_PATH, FileAccess.WRITE)
	for line in lines:
		file.store_line(line)
