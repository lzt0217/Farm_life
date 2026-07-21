extends SceneTree

# UI 视觉回归工具：用固定示例数据打开主要面板并导出截图，方便检查文字溢出和控件拥挤。
const InventoryPanelScene := preload("res://scripts/ui/inventory_panel.gd")
const SeedShopPanelScene := preload("res://scripts/ui/seed_shop_panel.gd")
const ChestPanelScene := preload("res://scripts/ui/chest_panel.gd")
const BulletinBoardPanelScene := preload("res://scripts/ui/bulletin_board_panel.gd")
const QuestLogPanelScene := preload("res://scripts/ui/quest_log_panel.gd")
const NpcDialogPanelScene := preload("res://scripts/ui/npc_dialog_panel.gd")
const SettingsPanelScene := preload("res://scripts/ui/settings_panel.gd")
const CoopPanelScene := preload("res://scripts/ui/coop_panel.gd")
const InteractionPromptScene := preload("res://scripts/ui/interaction_prompt.gd")
const SpringPetalsMinigameScene := preload("res://scripts/ui/spring_petals_minigame.gd")
const SummerRingTossMinigameScene := preload("res://scripts/ui/summer_ring_toss_minigame.gd")
const AutumnSortingMinigameScene := preload("res://scripts/ui/autumn_sorting_minigame.gd")
const WinterLanternMinigameScene := preload("res://scripts/ui/winter_lantern_minigame.gd")
const FestivalDevPanelScene := preload("res://scripts/ui/festival_dev_panel.gd")

const OUTPUT_DIR := "res://reports/ui_regression"
const VIEWPORT_SIZE := Vector2i(1280, 720)

func _initialize() -> void:
	root.size = VIEWPORT_SIZE
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT_DIR))
	call_deferred("_run")

func _run() -> void:
	var cases := [
		{"language": "zh", "font_scale": 1.0, "contrast": 1.0, "colorblind": 0, "suffix": "zh_normal"},
		{"language": "en", "font_scale": 1.0, "contrast": 1.0, "colorblind": 0, "suffix": "en_normal"},
		{"language": "zh", "font_scale": 1.25, "contrast": 1.35, "colorblind": 1, "suffix": "zh_large_high_contrast"},
		{"language": "en", "font_scale": 1.25, "contrast": 1.35, "colorblind": 2, "suffix": "en_large_high_contrast"},
	]
	for case_data in cases:
		await _capture_inventory(case_data)
		await _capture_shop(case_data)
		await _capture_chest(case_data)
		await _capture_bulletin(case_data)
		await _capture_quest_log(case_data)
		await _capture_npc_dialog(case_data)
		await _capture_npc_portrait_sheet(case_data)
		await _capture_npc_event_portrait_sheet(case_data)
		await _capture_coop(case_data)
		await _capture_barn(case_data)
		await _capture_town_notice_prompt(case_data)
		await _capture_spring_petals_minigame(case_data)
		await _capture_summer_ring_toss_minigame(case_data)
		await _capture_autumn_sorting_minigame(case_data)
		await _capture_winter_lantern_minigame(case_data)
		await _capture_festival_dev_panel(case_data)
		await _capture_settings(case_data)
	quit()

func _prepare_case(panel: Control, case_data: Dictionary) -> void:
	root.add_child(panel)
	panel.set_language(str(case_data["language"]))
	panel.set_accessibility_preferences(float(case_data["font_scale"]), float(case_data["contrast"]), int(case_data["colorblind"]))

func _finish_case(panel: Control, file_name: String) -> void:
	await process_frame
	await process_frame
	var texture := root.get_texture()
	if texture == null:
		push_error("当前渲染模式无法导出截图：%s" % file_name)
		panel.queue_free()
		await process_frame
		return
	var image := texture.get_image()
	if image == null:
		push_error("截图图像为空：%s" % file_name)
		panel.queue_free()
		await process_frame
		return
	image.save_png("%s/%s.png" % [OUTPUT_DIR, file_name])
	panel.queue_free()
	await process_frame

func _capture_inventory(case_data: Dictionary) -> void:
	var panel := InventoryPanelScene.new()
	_prepare_case(panel, case_data)
	panel.position = Vector2(32, 32)
	panel.set_inventory_data({
		"turnip_seeds": 37,
		"potato_seeds": 24,
		"strawberry_seeds": 12,
		"inventory_turnips": 18,
		"inventory_potatoes": 9,
		"inventory_strawberries": 6,
		"wood": 99,
		"stone": 0,
		"fiber": 0,
		"crafted_items": {"egg": 2, "egg_silver": 1, "egg_gold": 1, "wood_fence": 12, "stone_path": 8, "simple_chest": 2, "fiber_decor": 4},
		"inventory_used_slots": 12,
		"inventory_slot_limit": 12,
		"item_stack_limit": 99,
		"gold": 12345,
		"save_slot": 3,
		"sell_box_total": 27,
		"last_income": 880,
	})
	panel.visible = true
	panel.queue_redraw()
	await _finish_case(panel, "inventory_%s" % case_data["suffix"])

func _capture_spring_petals_minigame(case_data: Dictionary) -> void:
	var minigame := SpringPetalsMinigameScene.new()
	_prepare_case(minigame, case_data)
	minigame.start_game(str(case_data["language"]), 20)
	minigame.score = 12
	minigame.time_left = 9.0
	var play_rect: Rect2 = minigame._play_rect()
	for index in range(7):
		minigame.petals.append({
			"position": play_rect.position + Vector2(90 + index * 78, 105 + (index % 3) * 62),
			"speed": 0.0,
			"drift": 0.0,
			"phase": float(index),
			"golden": index == 3,
		})
	minigame.set_process(false)
	minigame.queue_redraw()
	await _finish_case(minigame, "spring_petals_%s" % case_data["suffix"])

func _capture_summer_ring_toss_minigame(case_data: Dictionary) -> void:
	var minigame := SummerRingTossMinigameScene.new()
	_prepare_case(minigame, case_data)
	minigame.start_game(str(case_data["language"]))
	minigame.score = 10
	minigame.rings_left = 4
	minigame.time_left = 14.0
	minigame.elapsed = 3.5
	var play_rect: Rect2 = minigame._play_rect()
	minigame.aim_x = play_rect.position.x + play_rect.size.x * 0.52
	minigame.throw_start = Vector2(minigame.aim_x, play_rect.end.y - 54.0)
	minigame.throw_end = Vector2(minigame.aim_x, play_rect.position.y + play_rect.size.y * 0.49)
	minigame.throw_progress = 0.56
	minigame.set_process(false)
	minigame.queue_redraw()
	await _finish_case(minigame, "summer_ring_toss_%s" % case_data["suffix"])

func _capture_autumn_sorting_minigame(case_data: Dictionary) -> void:
	var minigame := AutumnSortingMinigameScene.new()
	_prepare_case(minigame, case_data)
	minigame.start_game(str(case_data["language"]), 78)
	minigame.score = 14
	minigame.streak = 3
	minigame.processed = 6
	minigame.time_left = 17.0
	minigame.selected_bin = 1
	minigame.set_process(false)
	minigame.queue_redraw()
	await _finish_case(minigame, "autumn_sorting_%s" % case_data["suffix"])

func _capture_winter_lantern_minigame(case_data: Dictionary) -> void:
	var minigame := WinterLanternMinigameScene.new()
	_prepare_case(minigame, case_data)
	minigame.start_game(str(case_data["language"]), 94)
	minigame.score = 9
	minigame.streak = 4
	minigame.progress = 4
	minigame.time_left = 14.0
	for index in range(minigame.progress):
		minigame.lit_lanterns[minigame.sequence[index]] = true
	minigame.selected_lantern = minigame.sequence[minigame.progress]
	minigame.elapsed = 2.5
	minigame.set_process(false)
	minigame.queue_redraw()
	await _finish_case(minigame, "winter_lantern_%s" % case_data["suffix"])

func _capture_festival_dev_panel(case_data: Dictionary) -> void:
	var panel := FestivalDevPanelScene.new()
	_prepare_case(panel, case_data)
	var is_zh := str(case_data["language"]) == "zh"
	panel.set_entries([
		{"id": "spring_petals", "name_zh": "春芽接花", "name_en": "Spring Petal Catch", "date_zh": "春 20", "date_en": "Spring 20", "status_zh": "正式 12 分", "status_en": "Official 12", "samples": 7, "metrics_zh": "均分 12.4  |  18.0 秒", "metrics_en": "Avg 12.4  |  18.0s", "profile_zh": "接近：普通  |  样本 7", "profile_en": "Closest: Normal  |  N 7"},
		{"id": "summer_ring_toss", "name_zh": "夏夜投环", "name_en": "Summer Ring Toss", "date_zh": "夏 14", "date_en": "Summer 14", "status_zh": "正式 10 分", "status_en": "Official 10", "samples": 5, "metrics_zh": "均分 10.8  |  17.9 秒", "metrics_en": "Avg 10.8  |  17.9s", "profile_zh": "接近：普通  |  样本 5", "profile_en": "Closest: Normal  |  N 5"},
		{"id": "autumn_sorting", "name_zh": "秋收分拣", "name_en": "Harvest Sorting", "date_zh": "秋 22", "date_en": "Fall 22", "status_zh": "暂无正式成绩", "status_en": "No official score", "samples": 3, "metrics_zh": "均分 9.0  |  24.1 秒", "metrics_en": "Avg 9.0  |  24.1s", "profile_zh": "接近：新手  |  样本 3", "profile_en": "Closest: New  |  N 3"},
		{"id": "winter_lantern_order", "name_zh": "冬灯点灯", "name_en": "Winter Lantern Order", "date_zh": "冬 10", "date_en": "Winter 10", "status_zh": "正式 14 分", "status_en": "Official 14", "samples": 9, "metrics_zh": "均分 16.1  |  9.2 秒", "metrics_en": "Avg 16.1  |  9.2s", "profile_zh": "接近：熟练  |  样本 9", "profile_en": "Closest: Skilled  |  N 9"},
	])
	panel.selected_index = 2 if is_zh else 3
	panel.open_panel()
	panel.queue_redraw()
	await _finish_case(panel, "festival_dev_selector_%s" % case_data["suffix"])

func _capture_shop(case_data: Dictionary) -> void:
	var panel := SeedShopPanelScene.new()
	_prepare_case(panel, case_data)
	var is_zh := str(case_data["language"]) == "zh"
	panel.set_shop_data({
		"season": "春" if is_zh else "Spring",
		"gold": 460,
		"inventory_used_slots": 11,
		"inventory_slot_limit": 12,
		"item_stack_limit": 99,
		"products": [
			{"crop_id": "turnip", "name": "萝卜种子" if is_zh else "Turnip Seeds", "price": 20, "stock": 99, "inventory_count": 17, "growth_days": 4, "sell_price": 35, "seasons": "春" if is_zh else "Spring", "inventory_space": 40},
			{"crop_id": "potato", "name": "土豆种子" if is_zh else "Potato Seeds", "price": 35, "stock": 25, "inventory_count": 4, "growth_days": 6, "sell_price": 60, "seasons": "春/秋" if is_zh else "Spring/Fall", "inventory_space": 15},
			{"crop_id": "strawberry", "name": "草莓种子" if is_zh else "Strawberry Seeds", "price": 80, "stock": 8, "inventory_count": 0, "growth_days": 8, "sell_price": 130, "seasons": "春" if is_zh else "Spring", "inventory_space": 6},
		],
	})
	panel.open_panel()
	await _finish_case(panel, "shop_%s" % case_data["suffix"])

func _capture_chest(case_data: Dictionary) -> void:
	var panel := ChestPanelScene.new()
	_prepare_case(panel, case_data)
	_prepare_chest_data(panel, case_data)
	panel.open_panel()
	await _finish_case(panel, "chest_%s" % case_data["suffix"])

	var rename_panel := ChestPanelScene.new()
	_prepare_case(rename_panel, case_data)
	_prepare_chest_data(rename_panel, case_data)
	rename_panel.open_panel()
	rename_panel.is_renaming = true
	rename_panel.rename_text = "春季种子与材料箱" if str(case_data["language"]) == "zh" else "Spring Seed Box"
	rename_panel.queue_redraw()
	await _finish_case(rename_panel, "chest_rename_%s" % case_data["suffix"])

func _prepare_chest_data(panel: Control, case_data: Dictionary) -> void:
	var is_zh := str(case_data["language"]) == "zh"
	panel.set_items(["turnip_seeds", "potato_seeds", "strawberry_seeds", "inventory_turnips", "inventory_potatoes", "inventory_strawberries", "wood", "stone", "fiber", "wood_fence"], {
		"turnip_seeds": "萝卜种子" if is_zh else "Turnip Seeds",
		"potato_seeds": "土豆种子" if is_zh else "Potato Seeds",
		"strawberry_seeds": "草莓种子" if is_zh else "Strawberry Seeds",
		"inventory_turnips": "萝卜" if is_zh else "Turnips",
		"inventory_potatoes": "土豆" if is_zh else "Potatoes",
		"inventory_strawberries": "草莓" if is_zh else "Strawberries",
		"wood": "木材" if is_zh else "Wood",
		"stone": "石头" if is_zh else "Stone",
		"fiber": "纤维" if is_zh else "Fiber",
		"wood_fence": "木栅栏" if is_zh else "Wood Fence",
	})
	panel.set_storage_data({
		"turnip_seeds": 15,
		"potato_seeds": 9,
		"inventory_turnips": 12,
		"wood": 74,
		"stone": 36,
		"fiber": 21,
		"wood_fence": 6,
	}, {
		"strawberry_seeds": 7,
		"inventory_potatoes": 8,
		"inventory_strawberries": 5,
		"wood": 99,
		"stone": 68,
		"fiber": 44,
	})
	panel.set_chest_metadata("春季种子与材料箱" if is_zh else "Spring Seed Box", Vector2i(16, 9), [
		{"name": "春季种子与材料箱" if is_zh else "Spring Seed Box", "x": 16, "y": 9, "total_count": 231},
		{"name": "矿石木材备用箱" if is_zh else "Ore and Wood Box", "x": 20, "y": 11, "total_count": 88},
		{"name": "作物出货暂存箱" if is_zh else "Shipping Prep Box", "x": 13, "y": 15, "total_count": 42},
	])
	panel.set_inventory_limits(12, 12, 99)

func _capture_bulletin(case_data: Dictionary) -> void:
	var panel := BulletinBoardPanelScene.new()
	_prepare_case(panel, case_data)
	_prepare_bulletin_data(panel, case_data)
	panel.open_panel()
	await _finish_case(panel, "bulletin_%s" % case_data["suffix"])

	var hover_panel := BulletinBoardPanelScene.new()
	_prepare_case(hover_panel, case_data)
	_prepare_bulletin_data(hover_panel, case_data)
	hover_panel.open_panel()
	hover_panel.hovered_quest_id = "wood_demo"
	root.warp_mouse(Vector2(640, 330))
	hover_panel.queue_redraw()
	await _finish_case(hover_panel, "bulletin_hover_%s" % case_data["suffix"])

func _prepare_bulletin_data(panel: Control, case_data: Dictionary) -> void:
	var is_zh := str(case_data["language"]) == "zh"
	panel.set_board_data({
		"day_label": "春 27 日  今日截止" if is_zh else "Spring 27  Due Today",
		"reputation": "公告板 Lv.3  连续 4 天" if is_zh else "Board Lv.3  4-day streak",
		"next_unlock": "Lv.4 解锁更高金币奖励" if is_zh else "Lv.4 unlocks higher gold rewards",
		"streak_preview": "连续奖励：明日稀有种子 +2" if is_zh else "Streak: rare seeds +2 tomorrow",
		"selected_quest_id": "",
		"completed": false,
		"can_submit": false,
		"options": [
			_make_board_option("wood", "木材紧急补给" if is_zh else "Urgent Wood Supply", "交付 12 个木材" if is_zh else "Deliver 12 wood", "0/12", "+180G", "今日截止" if is_zh else "Due today", "可完成" if is_zh else "Ready", "ready", is_zh),
			_make_board_option("stone", "修路石料募集" if is_zh else "Road Stone Request", "交付 10 个石头" if is_zh else "Deliver 10 stone", "6/10", "+150G", "今日截止" if is_zh else "Due today", "差一点" if is_zh else "Close", "close", is_zh),
			_make_board_option("crop", "春季作物订单" if is_zh else "Spring Crop Order", "交付 3 个草莓" if is_zh else "Deliver 3 berries", "0/3", "+好感 + 种子" if is_zh else "+Bond + seeds", "今日截止" if is_zh else "Due today", "缺很多" if is_zh else "Far", "far", is_zh),
			_make_board_option("mixed", "农场整理协助" if is_zh else "Farm Cleanup Help", "木材 5 + 萝卜 2" if is_zh else "Wood 5 + turnips 2", "4/7", "+260G + 好感" if is_zh else "+260G + bond", "今日截止" if is_zh else "Due today", "差一点" if is_zh else "Close", "close", is_zh),
		],
	})

func _make_board_option(type_key: String, title: String, description: String, progress: String, reward: String, deadline: String, recommend_label: String, recommend_key: String, is_zh: bool) -> Dictionary:
	return {
		"id": "%s_demo" % type_key,
		"type_key": type_key,
		"type_label": {"wood": "木材", "stone": "石头", "crop": "作物", "mixed": "混合"}.get(type_key, "委托") if is_zh else {"wood": "Wood", "stone": "Stone", "crop": "Crop", "mixed": "Mixed"}.get(type_key, "Job"),
		"title": title,
		"description": description,
		"progress": progress,
		"reward": reward,
		"deadline": deadline,
		"recommend_label": recommend_label,
		"recommend_key": recommend_key,
		"detail_lines": ["需求：%s" % description, "奖励：%s" % reward, "推荐：%s" % recommend_label, "完成后声望 +1", "连续奖励可触发"] if is_zh else ["Need: %s" % description, "Reward: %s" % reward, "Advice: %s" % recommend_label, "Reputation +1 on completion", "Streak reward can trigger"],
	}

func _capture_quest_log(case_data: Dictionary) -> void:
	var panel := QuestLogPanelScene.new()
	_prepare_case(panel, case_data)
	var is_zh := str(case_data["language"]) == "zh"
	panel.set_quest_data({
		"quests": [
			{"title": "米拉的萝卜订单" if is_zh else "Mira's Turnip Order", "description": "交付 3 个萝卜" if is_zh else "Deliver 3 turnips", "reward": "+120G + 好感" if is_zh else "+120G + bond", "progress": "2/3", "deadline": "无期限" if is_zh else "No deadline", "status": "进行中" if is_zh else "Active", "type_label": "作物" if is_zh else "Crop", "type_key": "crop"},
			{"title": "公告板：修路石料募集" if is_zh else "Board: Road Stone Request", "description": "交付 10 个石头" if is_zh else "Deliver 10 stone", "reward": "+150G", "progress": "6/10", "deadline": "今日截止" if is_zh else "Due today", "status": "已接取" if is_zh else "Accepted", "type_label": "石头" if is_zh else "Stone", "type_key": "stone"},
			{"title": "农场整理协助" if is_zh else "Farm Cleanup Help", "description": "木材 5 + 萝卜 2" if is_zh else "Wood 5 + turnips 2", "reward": "+260G + 好感" if is_zh else "+260G + bond", "progress": "4/7", "deadline": "今日截止" if is_zh else "Due today", "status": "追踪中" if is_zh else "Tracked", "type_label": "混合" if is_zh else "Mixed", "type_key": "mixed"},
		],
		"history": [
			{"day": 25, "giver": "公告板" if is_zh else "Board", "title": "木材紧急补给" if is_zh else "Urgent Wood Supply", "reward": "+180G", "status": "已完成" if is_zh else "Done"},
			{"day": 24, "giver": "米拉" if is_zh else "Mira", "title": "第一批萝卜" if is_zh else "First Turnips", "reward": "+种子" if is_zh else "+Seeds", "status": "已完成" if is_zh else "Done"},
			{"day": 23, "giver": "公告板" if is_zh else "Board", "title": "春季作物订单" if is_zh else "Spring Crop Order", "reward": "+好感" if is_zh else "+Bond", "status": "已过期" if is_zh else "Expired", "type": "board_expired"},
		],
	})
	panel.open_panel()
	await _finish_case(panel, "quest_log_%s" % case_data["suffix"])

func _capture_npc_dialog(case_data: Dictionary) -> void:
	var panel := NpcDialogPanelScene.new()
	_prepare_case(panel, case_data)
	var is_zh := str(case_data["language"]) == "zh"
	panel.set_dialog_data({
		"npc_id": "finn",
		"name": "芬恩" if is_zh else "Finn",
		"portrait_emotion": "warm",
		"season_index": 1,
		"festival_outfit": false,
		"dialogue": "今晚海边潮线有鱼影，带上磁铁鱼饵会更稳。" if is_zh else "The beach tide line has shadows tonight. A magnet bait should help.",
		"schedule": "海边潮池" if is_zh else "Beach tidepool",
		"friendship": 64,
		"friendship_level": "好友" if is_zh else "Friend",
		"gift_item_name": "河蟹" if is_zh else "River Crab",
		"gift_options": [{"item_id": "river_crab", "name": "河蟹" if is_zh else "River Crab", "count": 2, "preference": "喜欢" if is_zh else "Liked"}],
		"shop_button_label": "钓具店" if is_zh else "Tackle Shop",
		"intel_cards": [
			{"kind": "focus", "title": "今日重点" if is_zh else "Focus", "body": "夜鳗 / 潮线" if is_zh else "Night Eel / tide line"},
			{"kind": "condition", "title": "条件线索" if is_zh else "Condition", "body": "夏秋夜晚，海边更准" if is_zh else "Summer/Fall nights"},
			{"kind": "known", "title": "已知鱼表" if is_zh else "Known", "body": "沙丁鱼、鳀鱼 +2" if is_zh else "Sardine, Anchovy +2"},
		],
	})
	panel.open_panel()
	await _finish_case(panel, "npc_dialog_%s" % case_data["suffix"])

func _capture_npc_portrait_sheet(case_data: Dictionary) -> void:
	var sheet := Control.new()
	root.add_child(sheet)
	sheet.custom_minimum_size = Vector2(VIEWPORT_SIZE)
	sheet.visible = true
	sheet.draw.connect(func() -> void:
		sheet.draw_rect(Rect2(Vector2.ZERO, Vector2(VIEWPORT_SIZE)), Color(0.08, 0.09, 0.08, 1.0))
		sheet.draw_rect(Rect2(Vector2(280, 212), Vector2(720, 190)), Color(0.12, 0.10, 0.075, 0.96))
		sheet.draw_rect(Rect2(Vector2(280, 212), Vector2(720, 190)), Color("d3b780"), false, 2.0)
	)
	var is_zh := str(case_data["language"]) == "zh"
	var ids := ["mira", "toma", "lina", "orin", "finn"]
	var names := ["米拉", "托马", "莉娜", "奥林", "芬恩"] if is_zh else ["Mira", "Toma", "Lina", "Orin", "Finn"]
	var emotions := ["neutral", "warm", "happy", "worried", "birthday"]
	for index in range(ids.size()):
		var panel := NpcDialogPanelScene.new()
		sheet.add_child(panel)
		panel.set_language(str(case_data["language"]))
		panel.set_accessibility_preferences(float(case_data["font_scale"]), float(case_data["contrast"]), int(case_data["colorblind"]))
		panel.set_dialog_data({
			"npc_id": ids[index],
			"name": names[index],
			"portrait_emotion": emotions[index],
			"season_index": 3 if index == 3 else index % 4,
			"festival_outfit": index == 2,
			"dialogue": "头像表情与季节服装检查。" if is_zh else "Portrait expression and outfit check.",
			"schedule": "视觉回归样例" if is_zh else "Visual regression sample",
			"friendship": 20 + index * 12,
			"friendship_level": "好友" if is_zh else "Friend",
			"gift_item_name": "",
			"shop_button_label": "商店" if is_zh else "Shop",
		})
		panel.portrait_preview_mode = true
		panel.open_panel()
		panel.position = Vector2(314 + index * 132, 246)
	await _finish_case(sheet, "npc_portrait_sheet_%s" % case_data["suffix"])

func _capture_npc_event_portrait_sheet(case_data: Dictionary) -> void:
	var sheet := Control.new()
	root.add_child(sheet)
	sheet.custom_minimum_size = Vector2(VIEWPORT_SIZE)
	sheet.visible = true
	sheet.draw.connect(func() -> void:
		sheet.draw_rect(Rect2(Vector2.ZERO, Vector2(VIEWPORT_SIZE)), Color(0.08, 0.09, 0.08, 1.0))
		sheet.draw_rect(Rect2(Vector2(280, 212), Vector2(720, 190)), Color(0.12, 0.10, 0.075, 0.96))
		sheet.draw_rect(Rect2(Vector2(280, 212), Vector2(720, 190)), Color("d3b780"), false, 2.0)
	)
	var is_zh := str(case_data["language"]) == "zh"
	var ids := ["mira", "toma", "lina", "orin", "finn"]
	var names := ["米拉", "托马", "莉娜", "奥林", "芬恩"] if is_zh else ["Mira", "Toma", "Lina", "Orin", "Finn"]
	var emotions := ["proud", "focused", "warm", "thoughtful", "excited"]
	var events := ["seed_ledger", "ore_lesson", "herb_notes", "old_story", "tide_notes"]
	for index in range(ids.size()):
		var panel := NpcDialogPanelScene.new()
		sheet.add_child(panel)
		panel.set_language(str(case_data["language"]))
		panel.set_accessibility_preferences(float(case_data["font_scale"]), float(case_data["contrast"]), int(case_data["colorblind"]))
		panel.set_dialog_data({
			"npc_id": ids[index],
			"name": names[index],
			"portrait_emotion": emotions[index],
			"portrait_event": events[index],
			"season_index": index % 4,
			"festival_outfit": false,
			"dialogue": "关系事件头像检查。" if is_zh else "Relationship event portrait check.",
			"schedule": "事件视觉回归" if is_zh else "Event visual regression",
			"friendship": 10,
			"friendship_level": "熟人" if is_zh else "Acquaintance",
			"gift_item_name": "",
			"shop_button_label": "商店" if is_zh else "Shop",
		})
		panel.portrait_preview_mode = true
		panel.open_panel()
		panel.position = Vector2(314 + index * 132, 246)
	await _finish_case(sheet, "npc_event_portrait_sheet_%s" % case_data["suffix"])

func _capture_coop(case_data: Dictionary) -> void:
	var panel := CoopPanelScene.new()
	_prepare_case(panel, case_data)
	panel.set_coop_data(_coop_data(case_data))
	panel.open_panel()
	await _finish_case(panel, "coop_%s" % case_data["suffix"])

func _capture_barn(case_data: Dictionary) -> void:
	var panel := CoopPanelScene.new()
	_prepare_case(panel, case_data)
	panel.set_coop_data(_barn_data(case_data))
	panel.open_panel()
	await _finish_case(panel, "barn_%s" % case_data["suffix"])

func _capture_town_notice_prompt(case_data: Dictionary) -> void:
	var prompt := InteractionPromptScene.new()
	root.add_child(prompt)
	prompt.set_accessibility_preferences(float(case_data["font_scale"]), false, float(case_data["contrast"]), int(case_data["colorblind"]))
	prompt.show_prompt(Vector2(640, 520), _town_notice_prompt_lines(case_data))
	await _finish_case(prompt, "town_notice_prompt_%s" % case_data["suffix"])

func _town_notice_prompt_lines(case_data: Dictionary) -> Array[String]:
	var is_zh := str(case_data["language"]) == "zh"
	if is_zh:
		return [
			"Space  查看小镇公告牌",
			"今日重点：丰收集市今日开放，可领取节日种子奖励",
			"条件线索：莉娜生日，送喜欢的礼物好感加成更高",
			"已知信息：公告板委托今日截止；广场 12:00 后 NPC 聚集",
		]
	return [
		"Space  Read town notice board",
		"Focus: Harvest market is open today; claim a seed reward",
		"Condition clue: Lina's birthday gives better liked-gift bond",
		"Known info: Board commission due today; NPCs gather after noon",
	]

func _coop_data(case_data: Dictionary) -> Dictionary:
	var is_zh := str(case_data["language"]) == "zh"
	return {
		"level": 2,
		"count": 3,
		"chicken_count": 2,
		"duck_count": 1,
		"max_count": 6,
		"remaining_slots": 3,
		"feed_stock": 7,
		"feed_capacity": 24,
		"feed_count": 12,
		"buy_cost": 120,
		"duck_buy_cost": 260,
		"can_feed": true,
		"can_stock_feed": true,
		"can_buy": true,
		"can_buy_duck": true,
		"can_upgrade": true,
		"is_max_level": false,
		"upgrade_label": "升级到 Lv.3：容量 8，心情衰减降低，解锁自动喂食槽；需要 1600 金币，木材 x90，石头 x45，铜矿 x5" if is_zh else "Upgrade to Lv.3: capacity 8, lower mood loss, unlock auto-feeder; needs 1600G, Wood x90, Stone x45, Copper Ore x5",
		"capacity_hint": "剩余栏位：3；购买动物前会二次确认。" if is_zh else "Open spaces: 3; buying asks for confirmation.",
		"buy_confirm_text": "花费 120 金币购买 1 只小鸡。购买后剩余栏位 2。" if is_zh else "Spend 120G for 1 chick. Open spaces after purchase: 2.",
		"buy_duck_confirm_text": "花费 260 金币购买 1 只鸭子。鸭蛋售价更高，购买后剩余栏位 2。" if is_zh else "Spend 260G for 1 duck. Duck eggs sell for more. Open spaces after purchase: 2.",
		"animals": [
			{"animal_type": "chicken", "index": 0, "name": "小葵" if is_zh else "Sunny", "mood": 86, "mood_label": "开心" if is_zh else "Happy", "fed": true, "petted": true, "tomorrow_label": "明日产蛋" if is_zh else "Egg tomorrow"},
			{"animal_type": "chicken", "index": 1, "name": "胡椒" if is_zh else "Pepper", "mood": 54, "mood_label": "平静" if is_zh else "Content", "fed": true, "petted": false, "tomorrow_label": "明日产蛋" if is_zh else "Egg tomorrow"},
			{"animal_type": "duck", "index": 0, "name": "青羽" if is_zh else "Bluebell", "mood": 64, "mood_label": "平静" if is_zh else "Content", "fed": false, "petted": false, "tomorrow_label": "可能停产" if is_zh else "May skip egg"},
		],
	}

func _barn_data(case_data: Dictionary) -> Dictionary:
	var is_zh := str(case_data["language"]) == "zh"
	return {
		"building_type": "barn",
		"title": "牛棚状态" if is_zh else "Barn Status",
		"primary_buy_type": "cow",
		"level": 1,
		"count": 1,
		"cow_count": 1,
		"max_count": 4,
		"remaining_slots": 3,
		"feed_stock": 5,
		"feed_capacity": 18,
		"feed_count": 8,
		"buy_cost": 700,
		"can_feed": true,
		"can_stock_feed": true,
		"can_buy": true,
		"can_buy_duck": false,
		"can_buy_cow": true,
		"can_upgrade": true,
		"is_max_level": false,
		"upgrade_label": "升级到 Lv.2：容量 6，心情衰减降低；需要 1800 金币，木材 x100，石头 x60" if is_zh else "Upgrade to Lv.2: capacity 6, lower mood loss; needs 1800G, Wood x100, Stone x60",
		"capacity_hint": "剩余栏位：3；购买奶牛前会二次确认。" if is_zh else "Open spaces: 3; buying asks for confirmation.",
		"buy_confirm_text": "花费 700 金币购买 1 头奶牛。牛奶售价更高，购买后剩余栏位 2。" if is_zh else "Spend 700G for 1 cow. Milk sells for more. Open spaces after purchase: 2.",
		"buy_cow_confirm_text": "花费 700 金币购买 1 头奶牛。牛奶售价更高，购买后剩余栏位 2。" if is_zh else "Spend 700G for 1 cow. Milk sells for more. Open spaces after purchase: 2.",
		"animals": [
			{"animal_type": "cow", "index": 0, "name": "铃铛" if is_zh else "Bell", "mood": 72, "mood_label": "平静" if is_zh else "Content", "fed": true, "petted": false, "tomorrow_label": "明日产奶" if is_zh else "Milk tomorrow"},
		],
	}

func _capture_settings(case_data: Dictionary) -> void:
	var panel := SettingsPanelScene.new()
	_prepare_case(panel, case_data)
	_prepare_settings_data(panel, case_data)
	panel.open_panel()
	await _finish_case(panel, "settings_%s" % case_data["suffix"])

	for tab_id in ["interface", "volume", "display", "accessibility"]:
		var tab_panel := SettingsPanelScene.new()
		_prepare_case(tab_panel, case_data)
		_prepare_settings_data(tab_panel, case_data)
		tab_panel.open_panel()
		tab_panel.active_tab = tab_id
		tab_panel.queue_redraw()
		await _finish_case(tab_panel, "settings_%s_%s" % [tab_id, case_data["suffix"]])

	var unsaved_panel := SettingsPanelScene.new()
	_prepare_case(unsaved_panel, case_data)
	_prepare_settings_data(unsaved_panel, case_data)
	unsaved_panel.open_panel()
	unsaved_panel.show_unsaved_dialog()
	await _finish_case(unsaved_panel, "settings_unsaved_%s" % case_data["suffix"])

func _prepare_settings_data(panel: Control, case_data: Dictionary) -> void:
	panel.set_action_definitions([
		{"action": "move_up", "zh": "向上移动", "en": "Move Up"},
		{"action": "move_down", "zh": "向下移动", "en": "Move Down"},
		{"action": "use_tool", "zh": "使用当前选中工具", "en": "Use Current Tool"},
		{"action": "open_inventory", "zh": "打开背包", "en": "Open Inventory"},
		{"action": "open_quest_log", "zh": "打开任务日志", "en": "Open Quest Log"},
		{"action": "open_settings", "zh": "打开设置", "en": "Open Settings"},
		{"action": "save_game", "zh": "保存游戏", "en": "Save Game"},
		{"action": "load_game", "zh": "读取游戏", "en": "Load Game"},
		{"action": "toggle_language", "zh": "快捷切换 HUD 语言", "en": "Quick Toggle HUD Language"},
	])
	panel.set_bindings({
		"move_up": "W",
		"move_down": "S",
		"use_tool": "Space / LMB",
		"open_inventory": "I",
		"open_quest_log": "J",
		"open_settings": "K",
		"save_game": "P",
		"load_game": "O",
		"toggle_language": "L",
	})
	panel.set_preferences({
		"language": case_data["language"],
		"show_board_tracker": true,
		"master_volume": 80,
		"sfx_volume": 75,
		"rain_volume": 55,
		"window_resolution_index": 2,
		"fullscreen_enabled": false,
		"vsync_enabled": true,
		"rain_darkness": 85,
		"rain_density": 120,
		"hud_scale": 110,
		"font_scale": int(round(float(case_data["font_scale"]) * 100.0)),
		"prompt_font_scale": 120,
		"ui_contrast": int(round(float(case_data["contrast"]) * 100.0)),
		"reduce_rain_motion": true,
		"disable_rain_darkening": false,
		"prompt_mode": 2,
		"colorblind_mode": int(case_data["colorblind"]),
	})
