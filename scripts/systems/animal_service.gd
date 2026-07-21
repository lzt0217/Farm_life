class_name AnimalService
extends RefCounted

# 动物服务只处理规则与状态计算；库存、场景节点、反馈和存档仍由 FarmScene 编排。

static func level_value(level: int, max_level: int, values: Dictionary, fallback: int) -> int:
	return int(values.get(clampi(level, 1, max_level), fallback))


static func total_count(counts: Array[int]) -> int:
	var total := 0
	for count in counts:
		total += maxi(count, 0)
	return total


static func clamp_ordered_counts(raw_counts: Array[int], capacity: int) -> Array[int]:
	var counts: Array[int] = []
	var remaining := maxi(capacity, 0)
	for raw_count in raw_counts:
		var count := clampi(raw_count, 0, remaining)
		counts.append(count)
		remaining -= count
	return counts


static func upgrade_cost(costs: Dictionary, next_level: int) -> Dictionary:
	var cost: Variant = costs.get(next_level, {})
	return cost.duplicate(true) if typeof(cost) == TYPE_DICTIONARY else {}


static func can_afford(cost: Dictionary, resources: Dictionary) -> bool:
	for resource_id in cost.keys():
		if int(resources.get(str(resource_id), 0)) < int(cost[resource_id]):
			return false
	return true


static func stock_amount(feed_capacity: int, feed_stock: int, available_feed: int) -> int:
	return mini(maxi(feed_capacity - feed_stock, 0), maxi(available_feed, 0))


static func feed_amount(animal_count: int, fed_count: int, feed_stock: int) -> int:
	return mini(maxi(animal_count - fed_count, 0), maxi(feed_stock, 0))


static func auto_feed_amount(animal_count: int, fed_count: int, feed_stock: int, building_level: int, auto_feed_level: int, hall_auto_feed: bool, expanded_hall_feed: bool) -> int:
	if animal_count <= 0 or feed_stock <= 0:
		return 0
	if building_level < auto_feed_level and not hall_auto_feed:
		return 0
	var hungry_count := maxi(animal_count - fed_count, 0)
	var hall_limit := 2 if expanded_hall_feed else 1
	var feed_limit := hungry_count if building_level >= auto_feed_level else mini(hungry_count, hall_limit)
	return mini(feed_limit, feed_stock)


static func normalize_moods(raw_items: Variant, expected_count: int, default_mood: int) -> Array[int]:
	var normalized: Array[int] = []
	if typeof(raw_items) == TYPE_ARRAY:
		var mood_data: Array = raw_items
		for raw_mood in mood_data:
			normalized.append(clampi(int(raw_mood), 0, 100))
	while normalized.size() < expected_count:
		normalized.append(clampi(default_mood, 0, 100))
	while normalized.size() > expected_count:
		normalized.pop_back()
	return normalized


static func normalize_names(raw_items: Variant, expected_count: int, animal_type: String, default_name: Callable) -> Array[String]:
	var normalized: Array[String] = []
	if typeof(raw_items) == TYPE_ARRAY:
		var name_data: Array = raw_items
		for raw_name in name_data:
			var cleaned := str(raw_name).strip_edges()
			normalized.append(cleaned.substr(0, 16) if not cleaned.is_empty() else "")
	while normalized.size() < expected_count:
		normalized.append(str(default_name.call(animal_type, normalized.size())))
	while normalized.size() > expected_count:
		normalized.pop_back()
	for index in range(normalized.size()):
		if normalized[index].is_empty():
			normalized[index] = str(default_name.call(animal_type, index))
	return normalized


static func normalize_daily_flags(raw_items: Variant, expected_count: int) -> Dictionary:
	var normalized := {}
	if typeof(raw_items) != TYPE_DICTIONARY:
		return normalized
	var flag_data: Dictionary = raw_items
	for key in flag_data.keys():
		var index := int(str(key))
		if index >= 0 and index < expected_count and bool(flag_data[key]):
			normalized[str(index)] = true
	return normalized


static func mood_at(moods: Array[int], animal_index: int, default_mood: int) -> int:
	if animal_index < 0 or animal_index >= moods.size():
		return clampi(default_mood, 0, 100)
	return clampi(int(moods[animal_index]), 0, 100)


static func set_mood(moods: Array[int], animal_index: int, next_mood: int) -> void:
	if animal_index < 0 or animal_index >= moods.size():
		return
	moods[animal_index] = clampi(next_mood, 0, 100)


static func next_small_barn_animal_type(goat_count: int, sheep_count: int) -> String:
	return "goat" if goat_count <= sheep_count else "sheep"


static func average_mood(mood_groups: Array) -> int:
	var total := 0
	var count := 0
	for raw_group in mood_groups:
		if typeof(raw_group) != TYPE_ARRAY:
			continue
		var moods: Array = raw_group
		for mood in moods:
			total += clampi(int(mood), 0, 100)
			count += 1
	return int(round(float(total) / float(count))) if count > 0 else 0


static func active_flag_count(flag_groups: Array, group_counts: Array[int]) -> int:
	var count := 0
	for group_index in range(mini(flag_groups.size(), group_counts.size())):
		if typeof(flag_groups[group_index]) != TYPE_DICTIONARY:
			continue
		var flags: Dictionary = flag_groups[group_index]
		for animal_index in range(maxi(group_counts[group_index], 0)):
			if bool(flags.get(str(animal_index), false)):
				count += 1
	return count


static func daily_outcome(profile: String, day: int, animal_index: int, building_level: int, mood: int, was_fed: bool, was_petted: bool, mood_loss_reduction: int, egg_mood_threshold: int, unfed_mood_loss: int, unpetted_mood_loss: int, quality_normal: String, quality_silver: String, quality_gold: String) -> Dictionary:
	var produces := was_fed and mood >= egg_mood_threshold
	var next_mood := mood
	if not was_fed:
		next_mood -= maxi(unfed_mood_loss - mood_loss_reduction, 0)
	if not was_petted:
		next_mood -= maxi(unpetted_mood_loss - mood_loss_reduction, 0)
	return {
		"produces": produces,
		"quality": roll_product_quality(profile, day, animal_index, building_level, mood, was_fed, was_petted, quality_normal, quality_silver, quality_gold) if produces else quality_normal,
		"next_mood": clampi(next_mood, 0, 100),
	}


static func roll_product_quality(profile: String, day: int, animal_index: int, building_level: int, mood: int, was_fed: bool, was_petted: bool, quality_normal: String, quality_silver: String, quality_gold: String) -> String:
	var score := mood
	if was_fed:
		score += 10
	if was_petted:
		score += 12
	score += (building_level - 1) * 8
	var seed_value: int
	if profile == "barn":
		seed_value = day * 10531 + animal_index * 557 + building_level * 43 + mood * 13
	else:
		seed_value = day * 9173 + animal_index * 421 + building_level * 37 + mood * 11
	var roll := absi(seed_value) % 100
	if score >= 105 and roll < clampi(12 + (score - 100) / 2, 12, 34):
		return quality_gold
	if score >= 78 and roll < clampi(22 + (score - 78) / 2, 22, 58):
		return quality_silver
	return quality_normal


static func quality_for_item(item_id: String, silver_item_ids: Array, gold_item_ids: Array, quality_normal: String, quality_silver: String, quality_gold: String) -> String:
	if silver_item_ids.has(item_id):
		return quality_silver
	if gold_item_ids.has(item_id):
		return quality_gold
	return quality_normal


static func item_id_for_quality(quality: String, normal_item_id: String, silver_item_id: String, gold_item_id: String, quality_silver: String, quality_gold: String) -> String:
	if quality == quality_silver:
		return silver_item_id
	if quality == quality_gold:
		return gold_item_id
	return normal_item_id


static func sell_price_for_quality(quality: String, prices: Dictionary, normal_quality: String, fallback: int) -> int:
	return int(prices.get(quality, prices.get(normal_quality, fallback)))
