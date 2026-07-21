class_name BoardCommunityTextService
extends RefCounted

# 公告板与旧会馆的展示文本集中在这里；物品名称和实时数量由调用方提供。

static func definition_title(definition: Dictionary, language: String) -> String:
	return _definition_text(definition, "title", language)


static func definition_reward_text(definition: Dictionary, language: String) -> String:
	return _definition_text(definition, "reward", language)


static func community_status_text(completed: bool, ready: bool, language: String) -> String:
	if completed:
		return _localized(language, "已修复", "Restored")
	if ready:
		return _localized(language, "可提交", "Ready")
	return _localized(language, "收集中", "Collecting")


static func community_requirement_name(item_id: String, language: String, npc_name: Callable, item_name: Callable) -> String:
	if item_id.begins_with("friendship:"):
		var name := str(npc_name.call(item_id.trim_prefix("friendship:")))
		return "%s好感" % name if language == "zh" else "%s bond" % name
	return str(item_name.call(item_id))


static func definition_progress_text(definition: Dictionary, language: String, requirement_count: Callable, requirement_name: Callable) -> String:
	var parts: Array[String] = []
	var requirements: Dictionary = definition.get("requires", {})
	for item_id in requirements.keys():
		var requirement_id := str(item_id)
		var required := int(requirements[item_id])
		var owned := mini(int(requirement_count.call(requirement_id)), required)
		parts.append("%s %d/%d" % [str(requirement_name.call(requirement_id)), owned, required])
	return ("，" if language == "zh" else ", ").join(parts)


static func community_phase_two_source_hint(goal_id: String, language: String) -> String:
	match goal_id:
		"greenhouse_exports":
			return _localized(language, "来源：高级温室种星果；厨房制作星果派", "Source: grow starfruit in the advanced greenhouse; cook Starfruit Pie")
		"deep_mine_samples":
			return _localized(language, "来源：矿洞深层采铁矿；宝石来自矿点或箱桶", "Source: mine deeper iron; find gems in ore nodes or crates")
		"rare_fish_records":
			return _localized(language, "风暴梭鱼：雨天河流；月鳗：夏秋夜晚海边", "Storm Pike: rainy river; Moon Eel: summer/fall beach nights")
		"premium_animal_goods":
			return _localized(language, "来源：连续喂食、抚摸并保持动物高心情", "Source: feed and pet daily to keep animal mood high")
		_:
			return ""


static func community_turn_in_alert_text(ready_phase_two: Dictionary, ready_bundle: Dictionary, language: String) -> String:
	if not ready_phase_two.is_empty():
		var title := definition_title(ready_phase_two, language)
		return _localized(language, "旧会馆可提交：%s" % title, "Old Hall ready: %s" % title)
	if not ready_bundle.is_empty():
		var title := definition_title(ready_bundle, language)
		return _localized(language, "旧会馆可提交：%s" % title, "Old Hall ready: %s" % title)
	return ""


static func community_phase_two_hint(next_goal: Dictionary, completed_count: int, total_count: int, language: String) -> String:
	if next_goal.is_empty():
		return _localized(
			language,
			"旧会馆二阶段 %d/%d：公共设施改造已完成。" % [completed_count, total_count],
			"Old Hall phase two %d/%d: public upgrades complete." % [completed_count, total_count]
		)
	var title := definition_title(next_goal, language)
	var source_hint := community_phase_two_source_hint(str(next_goal.get("id", "")), language)
	return _localized(
		language,
		"旧会馆二阶段 %d/%d：%s；%s" % [completed_count, total_count, title, source_hint],
		"Old Hall phase two %d/%d: %s; %s" % [completed_count, total_count, title, source_hint]
	)


static func community_collection_hint(language: String) -> String:
	return _localized(language, "收集农业、矿物、鱼类、动物、料理和社交修复包。", "Gather farm, mine, fish, animal, cooking, and social bundles.")


static func community_restoration_summary(phase_two: bool, completed_count: int, total_count: int, language: String) -> String:
	if phase_two:
		return _localized(language, "旧会馆二阶段 %d/%d" % [completed_count, total_count], "Old Hall Phase Two %d/%d" % [completed_count, total_count])
	return _localized(language, "旧会馆修复 %d/%d" % [completed_count, total_count], "Old Hall %d/%d restored" % [completed_count, total_count])


static func community_hall_entry_feedback(milestone: int, fallback: String, language: String) -> String:
	match milestone:
		2:
			return _localized(language, "托马站在门口看了看新点亮的展台：这里终于不像仓库了。", "Toma pauses by the door: this place finally feels like more than storage.")
		4:
			return _localized(language, "莉娜在留言墙旁留下一张便条：会馆恢复后，大家开始愿意把计划写在这里。", "Lina leaves a note by the memory board: with the hall recovering, people are starting to write their plans here.")
		6:
			return _localized(language, "奥林望着全亮的会馆灯光笑了笑：这下，小镇有地方慢慢热闹起来了。", "Orin smiles at the fully lit hall: now town has a place to become lively again, little by little.")
		_:
			return fallback


static func community_hall_phase_two_entry_feedback(completed_count: int, language: String) -> String:
	match completed_count:
		1:
			return _localized(language, "米拉在新增的二阶段说明旁写了一句：会馆现在不只是在修旧东西，也开始安排明天的生意。", "Mira writes by the new phase-two note: the hall is no longer just repairing old things; it is planning tomorrow's trade.")
		2:
			return _localized(language, "托马摸了摸矿物角的新样本：这些东西放在这里，矿道的路就不只是地图上的线了。", "Toma checks the new mineral samples: with these here, the mine route feels like more than a line on a map.")
		3:
			return _localized(language, "芬恩把稀有鱼记录压平：会馆里有了这种水纹，钓具摊也该认账。", "Finn smooths the rare-fish notes: with ripples like these in the hall, the tackle stall ought to honor them.")
		_:
			return _localized(language, "莉娜看着展台下方新亮起的光点：现在会馆的变化已经能一路连到农场、矿洞和动物屋。", "Lina watches the new lights beneath the displays: the hall's changes now reach the farm, mine, and animal houses.")


static func community_hall_display_name(bundle_id: String, language: String) -> String:
	match bundle_id:
		"agriculture":
			return _localized(language, "温室角", "Greenhouse Corner")
		"minerals":
			return _localized(language, "矿物角", "Mineral Corner")
		"fish":
			return _localized(language, "鱼类展板", "Fish Display")
		"animals":
			return _localized(language, "动物产品架", "Animal Produce Shelf")
		"cooking":
			return _localized(language, "料理记录桌", "Cooking Notes Table")
		"social":
			return _localized(language, "镇民留言墙", "Town Memory Board")
		_:
			return _localized(language, "旧会馆展台", "Old Hall Display")


static func community_hall_display_description(bundle_id: String, completed: bool, state: Dictionary, fallback: String, language: String) -> String:
	match bundle_id:
		"agriculture":
			if not completed:
				return _localized(language, "这里还空着，等农业修复包完成后会摆上温室标记牌。", "This corner is waiting for the agriculture bundle and a greenhouse marker.")
			if bool(state.get("phase2_greenhouse_exports", false)):
				return _localized(language, "星果出口记录册摆在展台中央，米拉在旁边贴了新的进货单：星果种子每日多进 2 包。", "The starfruit export ledger sits at the center, with Mira's new stock note: +2 starfruit seeds each day.")
			if bool(state.get("advanced_greenhouse", false)):
				return _localized(language, "高级温室的星果记录摆在展台上，公告板偶尔会征集星果并奖励星果派配方。", "Advanced greenhouse starfruit notes sit here; the board may request starfruit and reward the Starfruit Pie recipe.")
			return _localized(language, "温室标记牌已经立好，镇民开始讨论全年种植计划。", "The greenhouse marker is up, and townsfolk are planning year-round crops.")
		"minerals":
			if bool(state.get("phase2_deep_mine", false)):
				return _localized(language, "深层矿物样本压住了一张新矿道草图，入口标记已经改到更深的电梯检查点。", "Deep mine samples pin down a new shaft sketch; the entrance mark now points to a deeper elevator checkpoint.")
			return _localized(language, "矿石样本撑起了修复角，旧矿道的路线也被重新标出来。", "Ore samples anchor this corner, and an old mine route has been marked again.") if completed else _localized(language, "展台上只有旧木箱，还缺能修梁补柱的矿物样本。", "Only an old crate sits here; the hall still needs mineral samples.")
		"fish":
			if bool(state.get("phase2_rare_fish", false)):
				return _localized(language, "风暴梭鱼和月鳗的记录挂在鱼类展板上，芬恩在角落写下了新的会馆钓具折扣。", "Storm Pike and Moon Eel records hang here, with Finn's extra Old Hall tackle discount written in the corner.")
			return _localized(language, "鱼拓和水域记录挂上墙，芬恩的钓具折扣也写在旁边。", "Fish prints and water notes are on the wall, with Finn's tackle discount noted nearby.") if completed else _localized(language, "这里预留给鱼拓和水域记录，等鱼类修复包完成后会亮起来。", "This wall is reserved for fish prints and water notes.")
		"animals":
			if bool(state.get("phase2_premium_animals", false)):
				return _localized(language, "金星畜产样本旁多了一张自动喂食改造图，鸡舍和牛棚的基础喂食覆盖数提高了。", "Gold-quality animal samples sit beside an auto-feeder sketch; basic barn and coop coverage is improved.")
			return _localized(language, "动物产品架摆好了，自动喂食槽的改造图也贴在一旁。", "The produce shelf is stocked, with an auto-feeder improvement sketch pinned nearby.") if completed else _localized(language, "架子还空着，鸡蛋、鸭蛋和牛奶会让这里重新有生活气。", "The shelf is empty; eggs, duck eggs, and milk would bring it back to life.")
		"cooking":
			return _localized(language, "料理记录桌有了新菜单，下一次节日会多准备一份奖励。", "The cooking table has new menus, and the next festival will prepare an extra reward.") if completed else _localized(language, "桌上只有空白食谱，等料理修复包完成后会留下镇民菜单。", "Blank recipe cards wait here for the cooking bundle.")
		"social":
			return _localized(language, "留言墙贴满镇民便条，大家开始主动谈起旧会馆。", "The memory board has town notes, and people now talk about the old hall.") if completed else _localized(language, "留言墙还很安静，等关系更熟后镇民会把故事留在这里。", "The board is quiet; stronger bonds will bring town stories here.")
		_:
			return fallback


static func community_hall_display_status(parts: Array[String]) -> String:
	return " / ".join(parts)


static func board_reputation_summary(level: int, reputation: int, next_threshold: int, streak: int, language: String) -> String:
	if next_threshold < 0:
		return _localized(language, "公告板声望 Lv.%d  连续 %d 天" % [level, streak], "Board Rep Lv.%d  %d-day streak" % [level, streak])
	return _localized(language, "公告板声望 Lv.%d  %d/%d  连续 %d 天" % [level, reputation, next_threshold, streak], "Board Rep Lv.%d  %d/%d  %d-day streak" % [level, reputation, next_threshold, streak])


static func board_next_unlock_text(level: int, language: String) -> String:
	match level:
		1:
			return _localized(language, "下级解锁：Lv.2 每天 4 个候选", "Next: Lv.2 unlocks 4 daily choices")
		2:
			return _localized(language, "下级解锁：Lv.3 稀有草莓种子奖励", "Next: Lv.3 unlocks rare strawberry seed rewards")
		_:
			return _localized(language, "已解锁：4 个候选 + 稀有种子奖励", "Unlocked: 4 choices + rare seed rewards")


static func board_streak_preview_text(streak: int, language: String) -> String:
	if streak < 3:
		return _localized(language, "连续奖励：3 天起额外金币", "Streak: bonus gold starts at 3 days")
	if streak < 5:
		return _localized(language, "连续奖励：5 天起追加土豆种子", "Streak: potato seeds start at 5 days")
	if streak < 7:
		return _localized(language, "连续奖励：7 天且 Lv.3 追加草莓种子", "Streak: strawberry seeds at 7 days and Lv.3")
	return _localized(language, "连续奖励：金币、土豆种子、草莓种子", "Streak: gold, potato seeds, strawberry seeds")


static func board_day_label(day: int, has_options: bool, language: String) -> String:
	if has_options:
		return _localized(language, "第 %d 天的可选委托" % day, "Available commissions for Day %d" % day)
	return _localized(language, "第 %d 天" % day, "Day %d" % day)


static func board_status_text(completed: bool, language: String) -> String:
	return _localized(language, "已完成", "Completed") if completed else _localized(language, "今日有效", "Today only")


static func board_deadline_text(completed: bool, language: String) -> String:
	return _localized(language, "已完成", "Completed") if completed else _localized(language, "期限：今日截止", "Deadline: today")


static func board_log_title(quest_title: String, language: String) -> String:
	return _localized(language, "公告板：%s" % quest_title, "Board: %s" % quest_title)


static func board_log_giver(language: String) -> String:
	return _localized(language, "委托人：公告板", "Giver: Bulletin Board")


static func board_type_label(type_key: String, language: String) -> String:
	match type_key:
		"wood":
			return _localized(language, "木材", "Wood")
		"stone":
			return _localized(language, "石料", "Stone")
		"crop":
			return _localized(language, "作物", "Crop")
		"fish":
			return _localized(language, "钓鱼", "Fishing")
		"aquatic":
			return _localized(language, "小型水产", "Aquatic")
		"forage":
			return _localized(language, "采集", "Forage")
		"resource":
			return _localized(language, "资源", "Resource")
		"mixed":
			return _localized(language, "混合", "Mixed")
		_:
			return _localized(language, "委托", "Task")


static func board_quest_title(quest: Dictionary, language: String) -> String:
	return definition_title(quest, language) if not quest.is_empty() else ""


static func board_requirement_summary(quest: Dictionary, item_name: Callable) -> String:
	var parts: Array[String] = []
	var requirements: Dictionary = quest.get("requires", {})
	for item_id in requirements.keys():
		parts.append("%s x%d" % [str(item_name.call(str(item_id))), int(requirements[item_id])])
	return " / ".join(parts)


static func board_quest_description(quest: Dictionary, completed: bool, language: String, item_name: Callable) -> String:
	if quest.is_empty():
		return ""
	if completed:
		return _localized(language, "这个每日委托已经完成。", "This daily commission is complete.")
	var level := int(quest.get("difficulty_level", 0)) + 1
	var requirements := board_requirement_summary(quest, item_name)
	return "委托等级 %d：交付 %s。" % [level, requirements] if language == "zh" else "Commission Lv.%d: Deliver %s." % [level, requirements]


static func board_quest_progress(quest: Dictionary, completed: bool, language: String, item_count: Callable, item_name: Callable) -> String:
	if quest.is_empty():
		return ""
	if completed:
		return _localized(language, "已完成", "Completed")
	var parts: Array[String] = []
	var requirements: Dictionary = quest.get("requires", {})
	for item_id in requirements.keys():
		var requirement_id := str(item_id)
		var required := int(requirements[item_id])
		parts.append("%s %d/%d" % [str(item_name.call(requirement_id)), mini(int(item_count.call(requirement_id)), required), required])
	return "  ".join(parts)


static func board_reward_parts(raw_rewards: Variant, language: String, item_name: Callable, is_recipe_reward: Callable, recipe_reward_text: Callable, is_non_item_reward: Callable) -> Array[String]:
	var parts: Array[String] = []
	if typeof(raw_rewards) != TYPE_DICTIONARY:
		return parts
	var rewards: Dictionary = raw_rewards
	if int(rewards.get("gold", 0)) > 0:
		parts.append(_localized(language, "%d 金币" % int(rewards.get("gold", 0)), "%dG" % int(rewards.get("gold", 0))))
	if int(rewards.get("friendship", 0)) > 0:
		parts.append(_localized(language, "米拉好感 +%d" % int(rewards.get("friendship", 0)), "Mira friendship +%d" % int(rewards.get("friendship", 0))))
	for item_id in rewards.keys():
		var reward_item_id := str(item_id)
		if bool(is_recipe_reward.call(reward_item_id)):
			parts.append(str(recipe_reward_text.call(reward_item_id)))
			continue
		if bool(is_non_item_reward.call(reward_item_id)):
			continue
		var amount := int(rewards[item_id])
		if amount > 0:
			parts.append("%s x%d" % [str(item_name.call(reward_item_id)), amount])
	return parts


static func board_reward_text(reward_parts: Array[String], language: String) -> String:
	return _localized(language, "奖励：%s" % " / ".join(reward_parts), "Reward: %s" % " / ".join(reward_parts))


static func board_recommendation_key(quest: Dictionary, item_count: Callable) -> String:
	var requirements: Dictionary = quest.get("requires", {})
	var missing_total := 0
	var required_total := 0
	for item_id in requirements.keys():
		var required := int(requirements[item_id])
		var owned := int(item_count.call(str(item_id)))
		required_total += required
		missing_total += maxi(required - owned, 0)
	if missing_total <= 0:
		return "ready"
	if missing_total <= 2 or float(required_total - missing_total) / float(maxi(required_total, 1)) >= 0.7:
		return "close"
	return "far"


static func board_recommendation_label(key: String, language: String) -> String:
	match key:
		"ready":
			return _localized(language, "可完成", "Ready")
		"close":
			return _localized(language, "差一点", "Close")
		_:
			return _localized(language, "缺很多", "Short")


static func board_recommendation_detail(quest: Dictionary, language: String, item_count: Callable, item_name: Callable) -> String:
	var missing_parts: Array[String] = []
	var requirements: Dictionary = quest.get("requires", {})
	for item_id in requirements.keys():
		var requirement_id := str(item_id)
		var missing := maxi(int(requirements[item_id]) - int(item_count.call(requirement_id)), 0)
		if missing > 0:
			missing_parts.append("%s x%d" % [str(item_name.call(requirement_id)), missing])
	if missing_parts.is_empty():
		return _localized(language, "推荐：现在就能提交", "Recommend: ready to submit")
	var missing_text := " / ".join(missing_parts)
	return _localized(language, "推荐：还缺 %s" % missing_text, "Recommend: missing %s" % missing_text)


static func board_completion_preview(reputation_gain: int, current_level: int, next_level: int, next_streak: int, language: String) -> String:
	if next_level > current_level:
		return _localized(language, "完成后：声望 +%d，升至 Lv.%d" % [reputation_gain, next_level], "On completion: +%d rep, reach Lv.%d" % [reputation_gain, next_level])
	return _localized(language, "完成后：声望 +%d，连续 %d 天" % [reputation_gain, next_streak], "On completion: +%d rep, %d-day streak" % [reputation_gain, next_streak])


static func board_streak_bonus_preview(reward_parts: Array[String], language: String) -> String:
	if reward_parts.is_empty():
		return _localized(language, "连续奖励：暂未触发", "Streak bonus: not triggered yet")
	var rewards_text := " / ".join(reward_parts)
	return _localized(language, "连续奖励：%s" % rewards_text, "Streak bonus: %s" % rewards_text)


static func board_detail_lines(requirement_summary: String, reward_parts: Array[String], recommendation: String, completion_preview: String, streak_bonus: String, language: String) -> Array[String]:
	var reward_summary := " / ".join(reward_parts)
	var lines: Array[String] = [
		_localized(language, "需求：%s" % requirement_summary, "Needs: %s" % requirement_summary),
		_localized(language, "奖励：%s" % reward_summary, "Rewards: %s" % reward_summary),
		recommendation,
		completion_preview,
	]
	if not streak_bonus.is_empty():
		lines.append(streak_bonus)
	return lines


static func _definition_text(definition: Dictionary, field: String, language: String) -> String:
	return str(definition.get("%s_%s" % [field, "zh" if language == "zh" else "en"], ""))


static func _localized(language: String, zh: String, en: String) -> String:
	return zh if language == "zh" else en
