class_name BoardCommunityTaskService
extends RefCounted

# 公告板/旧会馆任务服务只处理可复用的规则计算；UI、扣物品、地图变化仍留在 FarmScene。

static func definition_by_id(definitions: Array, definition_id: String) -> Dictionary:
	for raw_definition in definitions:
		if typeof(raw_definition) != TYPE_DICTIONARY:
			continue
		var definition: Dictionary = raw_definition
		if str(definition.get("id", "")) == definition_id:
			return definition
	return {}

static func completed_definition_count(definitions: Array, completed_map: Dictionary) -> int:
	var count := 0
	for raw_definition in definitions:
		if typeof(raw_definition) != TYPE_DICTIONARY:
			continue
		var definition: Dictionary = raw_definition
		if bool(completed_map.get(str(definition.get("id", "")), false)):
			count += 1
	return count

static func phase_two_unlocked(bundle_definitions: Array, completed_map: Dictionary) -> bool:
	return completed_definition_count(bundle_definitions, completed_map) >= bundle_definitions.size()

static func phase_two_goal_unlock_key(goal_definitions: Array, goal_id: String) -> String:
	var goal := definition_by_id(goal_definitions, goal_id)
	if goal.is_empty():
		return "phase2_%s" % goal_id
	return str(goal.get("unlock_key", "phase2_%s" % goal_id))

static func phase_two_goal_completed_map(goal_definitions: Array, unlocks: Dictionary) -> Dictionary:
	var completed := {}
	for raw_goal in goal_definitions:
		if typeof(raw_goal) != TYPE_DICTIONARY:
			continue
		var goal: Dictionary = raw_goal
		var goal_id := str(goal.get("id", ""))
		if bool(unlocks.get(str(goal.get("unlock_key", "phase2_%s" % goal_id)), false)):
			completed[goal_id] = true
	return completed

static func can_complete_definition(definition: Dictionary, completed: bool, requirement_count: Callable) -> bool:
	if definition.is_empty() or completed:
		return false
	var requirements: Dictionary = definition.get("requires", {})
	for item_id in requirements.keys():
		if int(requirement_count.call(str(item_id))) < int(requirements[item_id]):
			return false
	return true

static func next_ready_definition(definitions: Array, is_ready: Callable) -> Dictionary:
	for raw_definition in definitions:
		if typeof(raw_definition) != TYPE_DICTIONARY:
			continue
		var definition: Dictionary = raw_definition
		if bool(is_ready.call(definition)):
			return definition
	return {}

static func reputation_level_for_points(points: int, thresholds: Array) -> int:
	var level := 1
	for index in range(thresholds.size()):
		if points >= int(thresholds[index]):
			level = index + 1
	return level

static func reputation_next_threshold(points: int, thresholds: Array) -> int:
	var level := reputation_level_for_points(points, thresholds)
	if level >= thresholds.size():
		return -1
	return int(thresholds[level])

static func board_option_count(reputation_points: int, thresholds: Array) -> int:
	return 4 if reputation_level_for_points(reputation_points, thresholds) >= 2 else 3

static func board_difficulty_level(day: int, reputation_points: int, thresholds: Array) -> int:
	return maxi(floori(float(day - 1) / 7.0), 0) + maxi(reputation_level_for_points(reputation_points, thresholds) - 1, 0)

static func scaled_board_requirements(raw_requirements: Variant, difficulty_level: int, amount_growth: int) -> Dictionary:
	var requirements := {}
	if typeof(raw_requirements) != TYPE_DICTIONARY:
		return requirements
	var requirement_data: Dictionary = raw_requirements
	for item_id in requirement_data.keys():
		var base_amount := int(requirement_data[item_id])
		requirements[str(item_id)] = maxi(base_amount + difficulty_level * amount_growth, 1)
	return requirements

static func scaled_board_rewards(raw_rewards: Variant, difficulty_level: int, gold_growth: int, friendship_growth_every: int) -> Dictionary:
	var rewards := {}
	if typeof(raw_rewards) != TYPE_DICTIONARY:
		return rewards
	var reward_data: Dictionary = raw_rewards
	for reward_id in reward_data.keys():
		var key := str(reward_id)
		var base_amount := int(reward_data[reward_id])
		if key == "gold":
			rewards[key] = base_amount + difficulty_level * gold_growth
		elif key == "friendship" and friendship_growth_every > 0:
			rewards[key] = base_amount + floori(float(difficulty_level) / float(friendship_growth_every))
		else:
			rewards[key] = base_amount
	return rewards

static func board_quest_type_key(quest: Dictionary, classifier_sets: Dictionary) -> String:
	var requirements: Dictionary = quest.get("requires", {})
	var crop_item_ids: Array = classifier_sets.get("crop_item_ids", [])
	var base_fish_item_ids: Array = classifier_sets.get("base_fish_item_ids", [])
	var crab_pot_item_ids: Array = classifier_sets.get("crab_pot_item_ids", [])
	var forage_item_ids: Array = classifier_sets.get("forage_item_ids", [])
	var has_wood := false
	var has_stone := false
	var has_fiber := false
	var has_crop := false
	var has_fish := false
	var has_aquatic := false
	var has_forage := false
	for item_id in requirements.keys():
		var requirement_id := str(item_id)
		match requirement_id:
			"wood":
				has_wood = true
			"stone":
				has_stone = true
			"fiber":
				has_fiber = true
			_:
				if crop_item_ids.has(requirement_id):
					has_crop = true
				elif base_fish_item_ids.has(requirement_id):
					has_fish = true
				elif crab_pot_item_ids.has(requirement_id):
					has_aquatic = true
				elif forage_item_ids.has(requirement_id):
					has_forage = true

	var resource_type_count := int(has_wood) + int(has_stone) + int(has_fiber)
	var major_type_count := int(has_crop) + int(has_fish) + int(has_aquatic) + int(has_forage) + (1 if resource_type_count > 0 else 0)
	if major_type_count > 1:
		return "mixed"
	if has_crop:
		return "crop"
	if has_fish:
		return "fish"
	if has_aquatic:
		return "aquatic"
	if has_forage:
		return "forage"
	if resource_type_count > 1:
		return "resource"
	if has_wood:
		return "wood"
	if has_stone:
		return "stone"
	if has_fiber:
		return "resource"
	return "task"

static func apply_board_quest_reward_preference(base_rewards: Dictionary, quest: Dictionary, difficulty_level: int, state: Dictionary) -> Dictionary:
	var rewards := base_rewards.duplicate(true)
	var type_key := str(state.get("type_key", "task"))
	var reputation_level := int(state.get("reputation_level", 1))
	match type_key:
		"wood", "stone", "resource":
			rewards["gold"] = int(round(float(int(rewards.get("gold", 0))) * 1.20)) + 5 * difficulty_level + 8 * (reputation_level - 1)
		"forage":
			rewards["gold"] = int(round(float(int(rewards.get("gold", 0))) * 1.12)) + 6 * difficulty_level + 8 * (reputation_level - 1)
			rewards["friendship"] = int(rewards.get("friendship", 0)) + floori(float(difficulty_level) / 3.0)
		"crop":
			rewards["friendship"] = int(rewards.get("friendship", 0)) + 1 + floori(float(difficulty_level) / 2.0) + maxi(reputation_level - 2, 0)
			_add_seed_reward(rewards, quest, state, 1 + difficulty_level)
		"fish", "aquatic":
			rewards["gold"] = int(round(float(int(rewards.get("gold", 0))) * 1.10)) + 6 * difficulty_level + 8 * (reputation_level - 1)
			rewards["friendship"] = int(rewards.get("friendship", 0)) + floori(float(difficulty_level) / 3.0)
			var fish_bait_id := str(state.get("fish_bait_id", ""))
			if not fish_bait_id.is_empty():
				rewards[fish_bait_id] = int(rewards.get(fish_bait_id, 0)) + 1 + floori(float(difficulty_level) / 2.0)
		"mixed":
			rewards["gold"] = int(round(float(int(rewards.get("gold", 0))) * 1.15)) + 8 * difficulty_level + 10 * (reputation_level - 1)
			rewards["friendship"] = int(rewards.get("friendship", 0)) + 1 + floori(float(difficulty_level) / 2.0) + maxi(reputation_level - 2, 0)
			_add_seed_reward(rewards, quest, state, 1 + ceili(float(difficulty_level) / 2.0))
	if reputation_level >= 3 and ["crop", "mixed"].has(type_key):
		var strawberry_seed_id := str(state.get("strawberry_seed_item_id", ""))
		if not strawberry_seed_id.is_empty():
			rewards[strawberry_seed_id] = int(rewards.get(strawberry_seed_id, 0)) + 1
		var unlocked_recipes: Dictionary = state.get("unlocked_recipes", {})
		if not bool(unlocked_recipes.get("berry_tart", false)):
			rewards["recipe:berry_tart"] = 1
	if bool(state.get("greenhouse_advanced", false)):
		var rare_crop_item_id := str(state.get("greenhouse_rare_crop_item_id", ""))
		var rare_seed_item_id := str(state.get("greenhouse_rare_seed_item_id", ""))
		var unlocked_recipes: Dictionary = state.get("unlocked_recipes", {})
		if not rare_crop_item_id.is_empty() and _quest_requires_item(quest, rare_crop_item_id):
			rewards[rare_seed_item_id] = int(rewards.get(rare_seed_item_id, 0)) + 1
			if not bool(unlocked_recipes.get("starfruit_pie", false)):
				rewards["recipe:starfruit_pie"] = 1
	if reputation_level >= 3 and type_key == "fish":
		var unlocked_recipes: Dictionary = state.get("unlocked_recipes", {})
		if not bool(unlocked_recipes.get("rain_trout_soup", false)):
			rewards["recipe:rain_trout_soup"] = 1
	return rewards

static func generate_board_quest_from_template(day: int, template: Dictionary, option_index: int, state: Dictionary) -> Dictionary:
	var quest := template.duplicate(true)
	var difficulty_level := board_difficulty_level(day, int(state.get("reputation_points", 0)), state.get("reputation_thresholds", []))
	quest["requires"] = scaled_board_requirements(template.get("requires", {}), difficulty_level, int(template.get("amount_growth", 0)))
	var base_rewards := scaled_board_rewards(template.get("rewards", {}), difficulty_level, int(template.get("gold_growth", 0)), int(template.get("friendship_growth_every", 0)))
	state["type_key"] = board_quest_type_key(quest, state.get("classifier_sets", {}))
	state["reputation_level"] = reputation_level_for_points(int(state.get("reputation_points", 0)), state.get("reputation_thresholds", []))
	quest["rewards"] = apply_board_quest_reward_preference(base_rewards, quest, difficulty_level, state)
	quest["id"] = "board_%d_%d_%s" % [day, option_index, str(template.get("id", "daily"))]
	quest["giver"] = str(template.get("preferred_npc", "mira"))
	quest["day"] = day
	quest["option_index"] = option_index
	quest["template_id"] = str(template.get("id", ""))
	quest["difficulty_level"] = difficulty_level
	return quest

static func generate_board_quest_options_for_day(day: int, templates: Array, state: Dictionary, is_available: Callable, route_template_for_day: Callable) -> Array[Dictionary]:
	var options: Array[Dictionary] = []
	if templates.is_empty():
		return options
	var used_indices := {}
	var seed_value := day * 73471 + int(state.get("active_save_slot", 0)) * 9187 + int(state.get("season_index", 0)) * 3671
	var option_count := mini(board_option_count(int(state.get("reputation_points", 0)), state.get("reputation_thresholds", [])), templates.size())
	for option_index in range(option_count):
		var template_index := absi(seed_value + option_index * 193 + option_index * option_index * 37) % templates.size()
		var attempts := 0
		while (used_indices.has(template_index) or not bool(is_available.call(templates[template_index]))) and attempts < templates.size():
			template_index = (template_index + 1) % templates.size()
			attempts += 1
		if used_indices.has(template_index) or not bool(is_available.call(templates[template_index])):
			continue
		used_indices[template_index] = true
		options.append(generate_board_quest_from_template(day, templates[template_index], option_index, state.duplicate(true)))
	_maybe_add_route_reward_board_quest(options, day, option_count, state, route_template_for_day)
	return options

static func route_reward_template_for_day(day: int, active_save_slot: int, templates: Array, is_template_available: Callable, is_route_available: Callable) -> Dictionary:
	var candidates: Array[Dictionary] = []
	if bool(is_route_available.call("forest_lookout", day)):
		candidates.append(definition_by_id(templates, "route_lookout_flower_request"))
	if bool(is_route_available.call("beach_tide_end", day)):
		candidates.append(definition_by_id(templates, "route_tide_sea_glass_request"))
	if bool(is_route_available.call("forest_bridge", day)):
		candidates.append(definition_by_id(templates, "route_bridge_herb_request"))
	var available: Array[Dictionary] = []
	for candidate in candidates:
		if candidate.is_empty():
			continue
		if bool(is_template_available.call(candidate)):
			available.append(candidate)
	if available.is_empty():
		return {}
	return available[absi(day + active_save_slot * 11) % available.size()]

static func is_route_reward_board_commission_day(route_id: String, day: int, route_available: bool) -> bool:
	if not route_available:
		return false
	match route_id:
		"forest_bridge":
			return day % 6 == 3
		"forest_lookout":
			return day % 10 == 5
		"beach_tide_end":
			return day % 4 == 1
		_:
			return false

static func _maybe_add_route_reward_board_quest(options: Array[Dictionary], day: int, option_count: int, state: Dictionary, route_template_for_day: Callable) -> void:
	var template: Dictionary = route_template_for_day.call(day)
	if template.is_empty():
		return
	var template_id := str(template.get("id", ""))
	for option in options:
		if str(option.get("template_id", option.get("source_template_id", ""))) == template_id or str(option.get("id", "")).ends_with("_%s" % template_id):
			return
	var quest := generate_board_quest_from_template(day, template, max(options.size(), 0), state.duplicate(true))
	quest["route_reward_commission"] = true
	if options.size() < option_count:
		options.append(quest)
		return
	if options.is_empty():
		options.append(quest)
		return
	quest["option_index"] = options.size() - 1
	quest["id"] = "board_%d_%d_%s" % [day, int(quest.get("option_index", 0)), template_id]
	options[options.size() - 1] = quest

static func add_cave_commission_for_day(options: Array[Dictionary], day: int, option_count: int, state: Dictionary, template: Dictionary) -> void:
	if template.is_empty():
		return
	var template_id := str(template.get("id", ""))
	for option in options:
		if bool(option.get("cave_commission", false)) or str(option.get("template_id", "")) == template_id:
			return
	var quest := generate_board_quest_from_template(day, template, options.size(), state.duplicate(true))
	quest["cave_commission"] = true
	if options.size() < option_count or options.is_empty():
		options.append(quest)
		return
	quest["option_index"] = options.size() - 1
	quest["id"] = "board_%d_%d_%s" % [day, int(quest["option_index"]), template_id]
	options[options.size() - 1] = quest

static func cave_commission_template_for_day(day: int, active_save_slot: int, templates: Array, cave_unlocked: bool, is_template_available: Callable) -> Dictionary:
	if not cave_unlocked or day <= 0 or day % 7 != 4:
		return {}
	var available: Array[Dictionary] = []
	for raw_template in templates:
		if typeof(raw_template) != TYPE_DICTIONARY:
			continue
		var template: Dictionary = raw_template
		if not bool(template.get("cave_commission", false)) or not bool(is_template_available.call(template)):
			continue
		available.append(template)
	if available.is_empty():
		return {}
	return available[absi(day + active_save_slot * 13) % available.size()]

static func _add_seed_reward(rewards: Dictionary, quest: Dictionary, state: Dictionary, amount: int) -> void:
	var seed_item_id := _preferred_seed_reward_for_quest(quest, state)
	if seed_item_id.is_empty() or amount <= 0:
		return
	rewards[seed_item_id] = int(rewards.get(seed_item_id, 0)) + amount

static func _preferred_seed_reward_for_quest(quest: Dictionary, state: Dictionary) -> String:
	var crop_item_to_seed: Dictionary = state.get("crop_item_to_seed", {})
	var requirements: Dictionary = quest.get("requires", {})
	for item_id in requirements.keys():
		var requirement_id := str(item_id)
		if crop_item_to_seed.has(requirement_id):
			return str(crop_item_to_seed[requirement_id])
	return str(state.get("default_seed_item_id", ""))

static func _quest_requires_item(quest: Dictionary, item_id: String) -> bool:
	var requirements: Dictionary = quest.get("requires", {})
	return requirements.has(item_id)
