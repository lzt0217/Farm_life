extends SceneTree

# UI 冒烟测试：模拟关键面板点击和按键，确认热区、状态切换与信号不会失效。
const InventoryPanelScene := preload("res://scripts/ui/inventory_panel.gd")
const SeedShopPanelScene := preload("res://scripts/ui/seed_shop_panel.gd")
const ChestPanelScene := preload("res://scripts/ui/chest_panel.gd")
const BulletinBoardPanelScene := preload("res://scripts/ui/bulletin_board_panel.gd")
const FestivalActivityPanelScene := preload("res://scripts/ui/festival_activity_panel.gd")
const FestivalDevPanelScene := preload("res://scripts/ui/festival_dev_panel.gd")
const SpringPetalsMinigameScene := preload("res://scripts/ui/spring_petals_minigame.gd")
const SummerRingTossMinigameScene := preload("res://scripts/ui/summer_ring_toss_minigame.gd")
const AutumnSortingMinigameScene := preload("res://scripts/ui/autumn_sorting_minigame.gd")
const WinterLanternMinigameScene := preload("res://scripts/ui/winter_lantern_minigame.gd")
const QuestLogPanelScene := preload("res://scripts/ui/quest_log_panel.gd")
const SettingsPanelScene := preload("res://scripts/ui/settings_panel.gd")
const CoopPanelScene := preload("res://scripts/ui/coop_panel.gd")
const FishingGearPanelScene := preload("res://scripts/ui/fishing_gear_panel.gd")
const NpcDialogPanelScene := preload("res://scripts/ui/npc_dialog_panel.gd")
const InteractionPromptScene := preload("res://scripts/ui/interaction_prompt.gd")
const UI_THEME := preload("res://scripts/ui/ui_theme.gd")
const FeedbackLayerScene := preload("res://scripts/ui/feedback_layer.gd")
const FishingMinigameScene := preload("res://scripts/ui/fishing_minigame.gd")

const VIEWPORT_SIZE := Vector2i(1280, 720)
const CASE_DATA := {"language": "en", "font_scale": 1.25, "contrast": 1.35, "colorblind": 2, "suffix": "smoke"}

var failures: Array[String] = []
var signal_log: Array[Dictionary] = []

func _initialize() -> void:
	root.size = VIEWPORT_SIZE
	call_deferred("_run")

func _run() -> void:
	await _test_inventory_panel()
	await _test_seed_shop_panel()
	await _test_chest_panel()
	await _test_bulletin_board_panel()
	await _test_festival_activity_panel()
	await _test_festival_dev_panel()
	await _test_spring_petals_minigame()
	await _test_summer_ring_toss_minigame()
	await _test_autumn_sorting_minigame()
	await _test_winter_lantern_minigame()
	await _test_quest_log_panel()
	await _test_coop_panel()
	await _test_fishing_gear_panel()
	await _test_npc_dialog_panel()
	await _test_interaction_prompt_intel_cards()
	await _test_feedback_layer()
	await _test_fishing_minigame_feedback()
	await _test_settings_panel()

	if failures.is_empty():
		print("UI smoke test passed.")
		quit(0)
	else:
		for failure in failures:
			push_error(failure)
		quit(1)

func _prepare_panel(panel: Control) -> void:
	root.add_child(panel)
	panel.set_language(str(CASE_DATA["language"]))
	panel.set_accessibility_preferences(float(CASE_DATA["font_scale"]), float(CASE_DATA["contrast"]), int(CASE_DATA["colorblind"]))

func _cleanup_panel(panel: Control) -> void:
	panel.queue_free()
	await process_frame

func _assert(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)

func _record_signal(signal_name: String, args := []) -> void:
	signal_log.append({"name": signal_name, "args": args})

func _signal_count(signal_name: String) -> int:
	var count := 0
	for entry: Dictionary in signal_log:
		if str(entry.get("name", "")) == signal_name:
			count += 1
	return count

func _last_signal_args(signal_name: String) -> Array:
	for index in range(signal_log.size() - 1, -1, -1):
		var entry: Dictionary = signal_log[index]
		if str(entry.get("name", "")) == signal_name:
			return entry.get("args", [])
	return []

func _left_click(panel: Control, position: Vector2, shift_pressed := false, ctrl_pressed := false) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	event.position = position
	event.shift_pressed = shift_pressed
	event.ctrl_pressed = ctrl_pressed
	panel._gui_input(event)
	await process_frame

func _mouse_move(panel: Control, position: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = position
	panel._gui_input(event)
	await process_frame

func _key_press(panel: Control, keycode: Key, unicode := 0) -> void:
	var event := InputEventKey.new()
	event.keycode = keycode
	event.unicode = unicode
	event.pressed = true
	panel._gui_input(event)
	await process_frame

func _test_inventory_panel() -> void:
	signal_log.clear()
	var panel := InventoryPanelScene.new()
	_prepare_panel(panel)
	panel.position = Vector2(32, 32)
	panel.place_requested.connect(func(item_id: String) -> void: _record_signal("place_requested", [item_id]))
	panel.hover_item_changed.connect(func(item_id: String, amount: int, screen_position: Vector2) -> void: _record_signal("hover_item_changed", [item_id, amount, screen_position]))
	panel.hover_item_cleared.connect(func() -> void: _record_signal("hover_item_cleared"))
	panel.set_inventory_data(_inventory_data())
	panel.visible = true
	panel.queue_redraw()
	await process_frame

	await _mouse_move(panel, panel._slot_rect(10).get_center())
	_assert(_signal_count("hover_item_changed") >= 1, "背包悬停物品没有发出 hover_item_changed。")
	await _left_click(panel, panel._slot_rect(10).get_center())
	_assert(_last_signal_args("place_requested").front() == "wood_fence", "背包点击可放置成品没有发出正确 place_requested。")
	panel.toggle_panel()
	_assert(not panel.visible, "背包 toggle_panel 没有关掉面板。")
	await _cleanup_panel(panel)

func _test_seed_shop_panel() -> void:
	signal_log.clear()
	var panel := SeedShopPanelScene.new()
	_prepare_panel(panel)
	panel.purchase_requested.connect(func(crop_id: String, amount: int) -> void: _record_signal("purchase_requested", [crop_id, amount]))
	panel.close_requested.connect(func() -> void: _record_signal("close_requested"))
	_prepare_shop_data(panel)
	panel.open_panel()
	await process_frame

	var panel_rect := panel._get_panel_rect()
	await _left_click(panel, Rect2(panel_rect.position + Vector2(24, 96 + 74), Vector2(248, 64)).get_center())
	_assert(panel.selected_crop_id == "potato", "商店点击商品行没有切换选中商品。")
	await _left_click(panel, panel._get_plus_rect(panel_rect).get_center())
	_assert(panel.selected_amount == 2, "商店加号没有增加购买数量。")
	await _left_click(panel, panel._get_minus_rect(panel_rect).get_center())
	_assert(panel.selected_amount == 1, "商店减号没有减少购买数量。")
	await _left_click(panel, panel._get_buy_rect(panel_rect).get_center())
	_assert(_last_signal_args("purchase_requested") == ["potato", 1], "商店购买没有发出正确 purchase_requested。")
	await _left_click(panel, panel._get_close_rect(panel_rect).get_center())
	_assert(_signal_count("close_requested") == 1, "商店关闭按钮没有发出 close_requested。")
	await _cleanup_panel(panel)

func _test_chest_panel() -> void:
	signal_log.clear()
	var panel := ChestPanelScene.new()
	_prepare_panel(panel)
	panel.transfer_requested.connect(func(item_id: String, direction: String, amount: int) -> void: _record_signal("transfer_requested", [item_id, direction, amount]))
	panel.rename_requested.connect(func(next_name: String) -> void: _record_signal("rename_requested", [next_name]))
	panel.locate_requested.connect(func(cell: Vector2i) -> void: _record_signal("locate_requested", [cell]))
	panel.close_requested.connect(func() -> void: _record_signal("close_requested"))
	_prepare_chest_data(panel)
	panel.open_panel()
	await process_frame

	var panel_rect := panel._get_panel_rect()
	await _left_click(panel, _row_rect_for_item(panel.inventory_rows, "turnip_seeds").get_center(), true)
	_assert(_last_signal_args("transfer_requested") == ["turnip_seeds", "to_chest", 5], "箱子 Shift 点击背包行没有转移 5 个。")
	await _left_click(panel, _row_rect_for_item(panel.chest_rows, "strawberry_seeds").get_center(), false, true)
	_assert(_last_signal_args("transfer_requested") == ["strawberry_seeds", "to_inventory", 7], "箱子 Ctrl 点击箱子行没有转移整组物品。")
	await _left_click(panel, panel.list_rows[1]["rect"].get_center())
	_assert(_last_signal_args("locate_requested").front() == Vector2i(20, 11), "箱子列表点击没有发出正确 locate_requested。")
	await _left_click(panel, panel._get_rename_rect(panel_rect).get_center())
	_assert(panel.is_renaming, "箱子重命名按钮没有进入输入态。")
	await _key_press(panel, KEY_A, 65)
	await _key_press(panel, KEY_ENTER)
	_assert(str(_last_signal_args("rename_requested").front()).ends_with("A"), "箱子回车没有提交重命名。")
	await _left_click(panel, panel._get_close_rect(panel_rect).get_center())
	_assert(_signal_count("close_requested") == 1, "箱子关闭按钮没有发出 close_requested。")
	await _cleanup_panel(panel)

func _test_bulletin_board_panel() -> void:
	signal_log.clear()
	var panel := BulletinBoardPanelScene.new()
	_prepare_panel(panel)
	panel.quest_selected.connect(func(quest_id: String) -> void: _record_signal("quest_selected", [quest_id]))
	panel.submit_requested.connect(func() -> void: _record_signal("submit_requested"))
	panel.close_requested.connect(func() -> void: _record_signal("close_requested"))
	_prepare_bulletin_data(panel)
	panel.open_panel()
	await process_frame

	var panel_rect := panel._get_panel_rect()
	await _left_click(panel, panel._filter_rect(panel_rect, "crop", 76.0 + 2.0 * 78.0).get_center())
	_assert(panel.filter_mode == "crop", "公告板筛选按钮没有切换到 crop。")
	await _left_click(panel, panel._sort_rect(panel_rect, "gold", 442.0 + 1.0 * 60.0).get_center())
	_assert(panel.sort_mode == "gold", "公告板排序按钮没有切换到 gold。")
	await _mouse_move(panel, Rect2(panel_rect.position + Vector2(24, 184), Vector2(panel_rect.size.x - 48, 62)).get_center())
	_assert(not panel.hovered_quest_id.is_empty(), "公告板鼠标移动没有更新悬停委托。")
	_assert(panel._recommend_kind("ready") == "focus" and panel._recommend_kind("close") == "condition" and panel._recommend_kind("far") == "known", "Bulletin board recommendation chips have wrong kinds.")
	await _left_click(panel, Rect2(panel_rect.position + Vector2(24, 184), Vector2(panel_rect.size.x - 48, 62)).get_center())
	_assert(not str(_last_signal_args("quest_selected").front()).is_empty(), "公告板点击候选没有发出 quest_selected。")

	panel.set_board_data(_bulletin_data(false, "wood_demo", true))
	await process_frame
	await _left_click(panel, panel._button_rect(panel_rect, "submit").get_center())
	_assert(_signal_count("submit_requested") == 1, "公告板提交按钮没有发出 submit_requested。")
	panel.set_board_data(_bulletin_data(false, "wood_demo", true, true))
	await process_frame
	await _left_click(panel, panel._button_rect(panel_rect, "submit").get_center())
	_assert(_signal_count("submit_requested") == 1 and panel.hall_confirm_open, "旧会馆提交没有先打开确认弹窗。")
	await _left_click(panel, panel._hall_confirm_button_rect(panel._hall_confirm_rect(panel_rect), "confirm").get_center())
	_assert(_signal_count("submit_requested") == 2 and not panel.hall_confirm_open, "旧会馆确认提交没有发出 submit_requested。")
	await _left_click(panel, panel._button_rect(panel_rect, "close").get_center())
	_assert(_signal_count("close_requested") == 1, "公告板关闭按钮没有发出 close_requested。")
	await _cleanup_panel(panel)

func _test_festival_activity_panel() -> void:
	signal_log.clear()
	var panel := FestivalActivityPanelScene.new()
	_prepare_panel(panel)
	panel.option_selected.connect(func(option_id: String) -> void: _record_signal("option_selected", [option_id]))
	panel.close_requested.connect(func() -> void: _record_signal("close_requested"))
	panel.set_activity_data({
		"title": "Summer Night Gathering",
		"subtitle": "Waterfront contest",
		"summary": "Submit one fish or join for the base reward.",
		"score_hint": "Normal 1 star, silver 2, gold 3; value adds bonus.",
		"base_reward": "Base reward: 45G, all friendship +2",
		"options": [
			{"id": "join", "label": "Join the activity", "detail": "Claim base reward.", "score_text": "Score 0", "enabled": true},
			{"id": "fish_rain_trout_gold", "label": "Gold Rain Trout", "detail": "Gold fish entry; scored by quality and value.", "score_text": "Score 8", "enabled": true},
			{"id": "missing", "label": "No entry", "detail": "Bring a fish.", "score_text": "Unavailable", "enabled": false},
		],
	})
	panel.open_panel()
	await process_frame
	var panel_rect := panel._get_panel_rect()
	await _left_click(panel, Rect2(panel_rect.position + Vector2(24, 222), Vector2(panel_rect.size.x - 48, 46)).get_center())
	_assert(_last_signal_args("option_selected") == ["join"], "Festival activity join row did not emit option_selected.")
	await _left_click(panel, Rect2(panel_rect.position + Vector2(24, 222 + 54), Vector2(panel_rect.size.x - 48, 46)).get_center())
	_assert(_last_signal_args("option_selected") == ["fish_rain_trout_gold"], "Festival activity scoring row did not emit option_selected.")
	await _left_click(panel, panel._button_rect(panel_rect, "close").get_center())
	_assert(_signal_count("close_requested") == 1, "Festival activity close button did not emit close_requested.")
	await _cleanup_panel(panel)

func _test_spring_petals_minigame() -> void:
	signal_log.clear()
	var minigame := SpringPetalsMinigameScene.new()
	_prepare_panel(minigame)
	minigame.finished.connect(func(score: int) -> void: _record_signal("spring_petals_finished", [score]))
	minigame.start_game("en", 20)
	await process_frame
	_assert(minigame.visible and minigame.running and minigame._play_rect().size.x > 600.0, "Spring petal minigame did not open with a stable play area.")
	minigame.debug_finish(12)
	await process_frame
	_assert(not minigame.visible and _last_signal_args("spring_petals_finished") == [12], "Spring petal minigame did not emit its final score.")
	await _cleanup_panel(minigame)

func _test_festival_dev_panel() -> void:
	signal_log.clear()
	var panel := FestivalDevPanelScene.new()
	_prepare_panel(panel)
	panel.game_requested.connect(func(game_id: String) -> void: _record_signal("festival_dev_game", [game_id]))
	panel.close_requested.connect(func() -> void: _record_signal("festival_dev_close"))
	panel.export_requested.connect(func() -> void: _record_signal("festival_dev_export"))
	panel.clear_requested.connect(func() -> void: _record_signal("festival_dev_clear"))
	panel.set_entries(_festival_dev_entries())
	panel.open_panel()
	await process_frame
	_assert(panel.visible and panel.entries.size() == 4 and panel.row_rects.size() == 4, "Festival dev selector did not show all four games.")
	var down_event := InputEventKey.new()
	down_event.keycode = KEY_DOWN
	down_event.pressed = true
	panel.handle_key_event(down_event)
	var accept_event := InputEventKey.new()
	accept_event.keycode = KEY_ENTER
	accept_event.pressed = true
	panel.handle_key_event(accept_event)
	_assert(_last_signal_args("festival_dev_game") == ["summer_ring_toss"], "Festival dev selector keyboard selection failed.")
	await _left_click(panel, panel._play_rect(panel.row_rects[3]).get_center())
	_assert(_last_signal_args("festival_dev_game") == ["winter_lantern_order"], "Festival dev selector mouse selection failed.")
	await _left_click(panel, panel._export_rect(panel._panel_rect()).get_center())
	_assert(_signal_count("festival_dev_export") == 1, "Festival dev selector export button failed.")
	await _left_click(panel, panel._clear_rect(panel._panel_rect()).get_center())
	_assert(panel.clear_confirmation_visible, "Festival dev selector did not confirm batch clearing.")
	var confirmation_rect := panel._confirmation_rect(panel._panel_rect())
	await _left_click(panel, panel._confirm_clear_rect(confirmation_rect).get_center())
	_assert(_signal_count("festival_dev_clear") == 1 and not panel.clear_confirmation_visible, "Festival dev selector clear confirmation failed.")
	await _left_click(panel, panel._close_rect(panel._panel_rect()).get_center())
	_assert(_signal_count("festival_dev_close") == 1, "Festival dev selector close button failed.")
	await _cleanup_panel(panel)

func _festival_dev_entries() -> Array[Dictionary]:
	return [
		{"id": "spring_petals", "name_zh": "春芽接花", "name_en": "Spring Petal Catch", "date_zh": "春 20", "date_en": "Spring 20", "status_zh": "正式 12 分", "status_en": "Official 12", "samples": 7, "metrics_zh": "均分 12.4  |  18.0 秒", "metrics_en": "Avg 12.4  |  18.0s", "profile_zh": "接近：普通  |  样本 7", "profile_en": "Closest: Normal  |  N 7"},
		{"id": "summer_ring_toss", "name_zh": "夏夜投环", "name_en": "Summer Ring Toss", "date_zh": "夏 14", "date_en": "Summer 14", "status_zh": "正式 10 分", "status_en": "Official 10", "samples": 5, "metrics_zh": "均分 10.8  |  17.9 秒", "metrics_en": "Avg 10.8  |  17.9s", "profile_zh": "接近：普通  |  样本 5", "profile_en": "Closest: Normal  |  N 5"},
		{"id": "autumn_sorting", "name_zh": "秋收分拣", "name_en": "Harvest Sorting", "date_zh": "秋 22", "date_en": "Fall 22", "status_zh": "暂无正式成绩", "status_en": "No official score", "samples": 3, "metrics_zh": "均分 9.0  |  24.1 秒", "metrics_en": "Avg 9.0  |  24.1s", "profile_zh": "接近：新手  |  样本 3", "profile_en": "Closest: New  |  N 3"},
		{"id": "winter_lantern_order", "name_zh": "冬灯点灯", "name_en": "Winter Lantern Order", "date_zh": "冬 10", "date_en": "Winter 10", "status_zh": "正式 14 分", "status_en": "Official 14", "samples": 9, "metrics_zh": "均分 16.1  |  9.2 秒", "metrics_en": "Avg 16.1  |  9.2s", "profile_zh": "接近：熟练  |  样本 9", "profile_en": "Closest: Skilled  |  N 9"},
	]

func _test_summer_ring_toss_minigame() -> void:
	signal_log.clear()
	var minigame := SummerRingTossMinigameScene.new()
	_prepare_panel(minigame)
	minigame.finished.connect(func(score: int) -> void: _record_signal("summer_ring_toss_finished", [score]))
	minigame.start_game("en")
	await process_frame
	_assert(minigame.visible and minigame.running and minigame.rings_left == minigame.STARTING_RINGS, "Summer ring toss did not open with all rings available.")
	minigame.debug_finish(10)
	await process_frame
	_assert(not minigame.visible and _last_signal_args("summer_ring_toss_finished") == [10], "Summer ring toss did not emit its final score.")
	await _cleanup_panel(minigame)

func _test_autumn_sorting_minigame() -> void:
	signal_log.clear()
	var minigame := AutumnSortingMinigameScene.new()
	_prepare_panel(minigame)
	minigame.finished.connect(func(score: int) -> void: _record_signal("autumn_sorting_finished", [score]))
	minigame.start_game("en", 78)
	await process_frame
	_assert(minigame.visible and minigame.running and minigame.processed == 0, "Autumn sorting did not open correctly.")
	var correct_bin := int(minigame._current_item().get("bin", -1))
	minigame._submit_to_bin(correct_bin)
	_assert(minigame.processed == 1 and minigame.score == 2 and minigame.streak == 1, "Autumn sorting did not score a correct basket.")
	minigame.debug_finish(14)
	await process_frame
	_assert(not minigame.visible and _last_signal_args("autumn_sorting_finished") == [14], "Autumn sorting did not emit its final score.")
	await _cleanup_panel(minigame)

func _test_winter_lantern_minigame() -> void:
	signal_log.clear()
	var minigame := WinterLanternMinigameScene.new()
	_prepare_panel(minigame)
	minigame.finished.connect(func(score: int) -> void: _record_signal("winter_lantern_finished", [score]))
	minigame.start_game("en", 94)
	await process_frame
	_assert(minigame.visible and minigame.running and minigame.sequence.size() == minigame.LANTERN_COUNT, "Winter lantern minigame did not open with a full sequence.")
	var first_lantern: int = minigame.sequence[0]
	var wrong_lantern := wrapi(first_lantern + 1, 0, minigame.LANTERN_COUNT)
	var time_before_wrong: float = minigame.time_left
	minigame._select_lantern(wrong_lantern)
	_assert(minigame.progress == 0 and minigame.score == 0 and minigame.time_left < time_before_wrong and minigame.mistake_lantern == wrong_lantern, "Winter lantern minigame did not reject an out-of-order light.")
	minigame._select_lantern(first_lantern)
	_assert(minigame.progress == 1 and minigame.score == 2 and minigame.lit_lanterns[first_lantern], "Winter lantern minigame did not light the correct next lantern.")
	minigame.debug_finish(12)
	await process_frame
	_assert(not minigame.visible and _last_signal_args("winter_lantern_finished") == [12], "Winter lantern minigame did not emit its final score.")
	await _cleanup_panel(minigame)

func _row_rect_for_item(rows: Array, item_id: String) -> Rect2:
	for row: Dictionary in rows:
		if str(row.get("item_id", "")) == item_id:
			return row.get("rect", Rect2())
	failures.append("没有找到测试物品行：%s" % item_id)
	return Rect2()

func _test_quest_log_panel() -> void:
	signal_log.clear()
	var panel := QuestLogPanelScene.new()
	_prepare_panel(panel)
	panel.close_requested.connect(func() -> void: _record_signal("close_requested"))
	_prepare_quest_log_data(panel)
	panel.open_panel()
	await process_frame

	var panel_rect := panel._get_panel_rect()
	panel.active_tab = "research"
	await process_frame
	_assert(panel.research_entries.size() == 3 and panel._tab_ids().has("research"), "任务日志研究页没有加载水域研究数据。")
	_assert(str(panel._fish_clue_tag_data(false, true).get("kind", "")) == "focus" and str(panel._fish_clue_tag_data(true, false).get("kind", "")) == "condition", "Quest log fish clue chips have wrong kinds.")
	await _mouse_move(panel, panel._close_rect(panel_rect).get_center())
	_assert(panel.close_hovered, "任务日志关闭按钮悬停态没有更新。")
	await _left_click(panel, panel._close_rect(panel_rect).get_center())
	_assert(_signal_count("close_requested") == 1, "任务日志关闭按钮没有发出 close_requested。")
	await _cleanup_panel(panel)

func _test_coop_panel() -> void:
	signal_log.clear()
	var panel := CoopPanelScene.new()
	_prepare_panel(panel)
	panel.feed_requested.connect(func() -> void: _record_signal("feed_requested"))
	panel.stock_feed_requested.connect(func() -> void: _record_signal("stock_feed_requested"))
	panel.buy_requested.connect(func() -> void: _record_signal("buy_requested"))
	panel.buy_duck_requested.connect(func() -> void: _record_signal("buy_duck_requested"))
	panel.buy_cow_requested.connect(func() -> void: _record_signal("buy_cow_requested"))
	panel.upgrade_requested.connect(func() -> void: _record_signal("upgrade_requested"))
	panel.rename_requested.connect(func(chicken_index: int, next_name: String) -> void: _record_signal("rename_requested", [chicken_index, next_name]))
	panel.close_requested.connect(func() -> void: _record_signal("close_requested"))
	panel.set_coop_data(_coop_data())
	panel.open_panel()
	await process_frame

	var panel_rect := panel._get_panel_rect()
	await _left_click(panel, panel._get_row_rect(panel_rect, 1).get_center())
	_assert(panel._mood_intel_kind(86) == "focus" and panel._mood_intel_kind(54) == "condition" and panel._mood_intel_kind(20) == "known", "Animal mood chips have wrong kinds.")
	await _left_click(panel, panel._get_rename_rect(panel_rect).get_center())
	await _key_press(panel, KEY_BACKSPACE)
	await _key_press(panel, KEY_A, 65)
	await _key_press(panel, KEY_ENTER)
	_assert(_signal_count("rename_requested") == 1 and int(_last_signal_args("rename_requested")[0]) == 1, "鸡舍面板重命名没有发出 rename_requested。")
	await _left_click(panel, panel._get_feed_rect(panel_rect).get_center())
	_assert(_signal_count("feed_requested") == 1, "鸡舍面板喂食按钮没有发出 feed_requested。")
	await _left_click(panel, panel._get_stock_feed_rect(panel_rect).get_center())
	_assert(_signal_count("stock_feed_requested") == 1, "鸡舍面板补草料按钮没有发出 stock_feed_requested。")
	await _left_click(panel, panel._get_buy_rect(panel_rect).get_center())
	_assert(_signal_count("buy_requested") == 0 and panel.buy_confirm_open, "鸡舍面板买小鸡没有先进入确认态。")
	await _left_click(panel, panel._get_buy_confirm_rect(panel_rect).get_center())
	_assert(_signal_count("buy_requested") == 1, "鸡舍面板确认购买没有发出 buy_requested。")
	await _left_click(panel, panel._get_buy_duck_rect(panel_rect).get_center())
	_assert(_signal_count("buy_duck_requested") == 0 and panel.buy_confirm_open and panel.buy_confirm_type == "duck", "鸡舍面板买鸭没有先进入确认态。")
	await _left_click(panel, panel._get_buy_confirm_rect(panel_rect).get_center())
	_assert(_signal_count("buy_duck_requested") == 1, "鸡舍面板确认购买鸭子没有发出 buy_duck_requested。")
	await _left_click(panel, panel._get_upgrade_rect(panel_rect).get_center())
	_assert(_signal_count("upgrade_requested") == 1, "鸡舍面板升级按钮没有发出 upgrade_requested。")
	await _left_click(panel, panel._get_close_rect(panel_rect).get_center())
	_assert(_signal_count("close_requested") == 1, "鸡舍面板关闭按钮没有发出 close_requested。")
	panel.set_coop_data(_barn_data())
	panel.open_panel()
	await process_frame
	panel_rect = panel._get_panel_rect()
	await _left_click(panel, panel._get_buy_rect(panel_rect).get_center())
	_assert(_signal_count("buy_cow_requested") == 0 and panel.buy_confirm_open and panel.buy_confirm_type == "cow", "牛棚面板买牛没有先进入确认态。")
	await _left_click(panel, panel._get_buy_confirm_rect(panel_rect).get_center())
	_assert(_signal_count("buy_cow_requested") == 1, "牛棚面板确认购买奶牛没有发出 buy_cow_requested。")
	await _cleanup_panel(panel)

func _test_fishing_gear_panel() -> void:
	signal_log.clear()
	var panel := FishingGearPanelScene.new()
	_prepare_panel(panel)
	panel.bait_selected.connect(func(bait_id: String) -> void: _record_signal("bait_selected", [bait_id]))
	panel.tackle_selected.connect(func(tackle_id: String) -> void: _record_signal("tackle_selected", [tackle_id]))
	panel.close_requested.connect(func() -> void: _record_signal("close_requested"))
	panel.set_gear_data({
		"bait_options": [
			{"id": "", "name": "No Bait", "detail": "Normal bite wait.", "count": 0, "selected": false, "unlocked": true},
			{"id": "fish_bait", "name": "Bait", "detail": "Shorter wait.", "count": 4, "selected": true, "unlocked": true},
			{"id": "fish_bait_advanced", "name": "Advanced Bait", "detail": "Rare fish odds.", "count": 1, "selected": false, "unlocked": true},
			{"id": "fish_bait_magnet", "name": "Magnet Bait", "detail": "More treasure.", "count": 0, "selected": false, "unlocked": false, "status": "Missing"},
		],
		"tackle_options": [
			{"id": "", "name": "No Bobber", "detail": "Base fishing feel.", "count": 0, "selected": false, "unlocked": true},
			{"id": "tackle_cork_bobber", "name": "Cork Bobber", "detail": "Larger catch bar.", "count": 1, "selected": true, "unlocked": true},
			{"id": "tackle_treasure_bobber", "name": "Treasure Bobber", "detail": "More treasure.", "count": 0, "selected": false, "unlocked": false},
			{"id": "tackle_steady_bobber", "name": "Steady Bobber", "detail": "Slower loss.", "count": 1, "selected": false, "unlocked": true},
		],
	})
	panel.open_panel()
	await process_frame

	var bait_off_rect: Rect2 = panel.row_rects[0].get("rect", Rect2())
	await _left_click(panel, bait_off_rect.get_center())
	_assert(_last_signal_args("bait_selected") == [""], "钓具面板点击不使用鱼饵没有发出正确信号。")
	var advanced_bait_rect: Rect2 = panel.row_rects[2].get("rect", Rect2())
	await _left_click(panel, advanced_bait_rect.get_center())
	_assert(_last_signal_args("bait_selected") == ["fish_bait_advanced"], "钓具面板点击高级鱼饵没有发出正确信号。")
	var locked_bait_rect: Rect2 = panel.row_rects[3].get("rect", Rect2())
	await _left_click(panel, locked_bait_rect.get_center())
	_assert(_last_signal_args("bait_selected") == ["fish_bait_advanced"], "钓具面板点击未解锁鱼饵不应发出选择信号。")
	var locked_tackle_rect: Rect2 = panel.row_rects[6].get("rect", Rect2())
	await _left_click(panel, locked_tackle_rect.get_center())
	_assert(_signal_count("tackle_selected") == 0, "钓具面板点击未拥有浮标不应发出选择信号。")
	var steady_rect: Rect2 = panel.row_rects[7].get("rect", Rect2())
	await _left_click(panel, steady_rect.get_center())
	_assert(_last_signal_args("tackle_selected") == ["tackle_steady_bobber"], "钓具面板点击稳定浮标没有发出正确信号。")
	await _left_click(panel, panel.close_rect.get_center())
	_assert(_signal_count("close_requested") == 1, "钓具面板关闭按钮没有发出 close_requested。")
	await _cleanup_panel(panel)

func _test_npc_dialog_panel() -> void:
	signal_log.clear()
	var panel := NpcDialogPanelScene.new()
	root.add_child(panel)
	panel.set_language("en")
	panel.gift_requested.connect(func() -> void: _record_signal("gift_requested"))
	panel.gift_selected.connect(func(item_id: String) -> void: _record_signal("gift_selected", [item_id]))
	panel.shop_requested.connect(func() -> void: _record_signal("shop_requested"))
	panel.close_requested.connect(func() -> void: _record_signal("close_requested"))
	panel.set_dialog_data({
		"name": "Finn",
		"dialogue": "Water talks, just quietly. Start with these three notes today.",
		"schedule": "Town pond",
		"friendship": 24,
		"friendship_level": "Friend",
		"gift_item_name": "River Crab",
		"gift_options": [{"item_id": "river_crab", "name": "River Crab", "count": 1, "preference": "Liked"}],
		"shop_button_label": "Tackle Shop",
		"intel_cards": [
			{"kind": "focus", "title": "Focus", "body": "River / Catfish"},
			{"kind": "condition", "title": "Condition", "body": "Rain matters here."},
			{"kind": "known", "title": "Known", "body": "Carp, Bass +2 undiscovered"},
		],
	})
	panel.open_panel()
	await process_frame
	var panel_rect := panel._get_panel_rect()
	_assert(panel.visible and panel.intel_cards.size() == 3 and str(panel.intel_cards[0].get("kind", "")) == "focus", "NPC dialogue panel did not load Finn intel cards.")
	await _left_click(panel, panel._button_rect(panel_rect, "shop").get_center())
	_assert(_signal_count("shop_requested") == 1, "NPC dialogue shop button did not emit shop_requested.")
	await _left_click(panel, panel._button_rect(panel_rect, "gift").get_center())
	_assert(panel.gift_picker_open, "NPC dialogue gift button did not open gift picker.")
	await _cleanup_panel(panel)

func _test_interaction_prompt_intel_cards() -> void:
	var prompt := InteractionPromptScene.new()
	root.add_child(prompt)
	prompt.set_accessibility_preferences(1.0, false, 1.0, 0)
	prompt.show_prompt(Vector2(640, 360), [
		"Fishing sign: river",
		"River: research focus Catfish",
		"Focus: Catfish, Storm Pike",
		"Condition clue: rain and midday current shifts matter here.",
		"Known table: Carp, Bass +2 undiscovered",
	])
	await process_frame
	var cards: Array = UI_THEME.intel_cards_from_lines(prompt._display_lines(), false)
	var text_lines: Array = prompt._text_lines_without_intel(prompt._display_lines())
	_assert(prompt.visible and cards.size() == 3 and text_lines.size() == 2, "Fishing sign prompt did not convert intel lines into cards.")
	_assert(str(cards[0].get("kind", "")) == "focus" and str(cards[1].get("kind", "")) == "condition" and str(cards[2].get("kind", "")) == "known", "Fishing sign intel cards have wrong kinds.")
	_assert(prompt._get_bubble_size().y > 150.0, "Fishing sign prompt did not reserve card layout height.")
	await _cleanup_panel(prompt)

func _test_feedback_layer() -> void:
	var layer := FeedbackLayerScene.new()
	root.add_child(layer)
	layer.show_fishing_cast_preview(Vector2(100, 120), Vector2(180, 170), 0.65, 3, true)
	await process_frame
	_assert(layer.cast_preview_visible, "反馈层没有显示钓鱼抛竿预览。")
	_assert(layer.cast_preview_distance == 3, "反馈层没有记录正确的抛竿距离。")
	layer.hide_fishing_cast_preview()
	_assert(not layer.cast_preview_visible, "反馈层没有隐藏钓鱼抛竿预览。")
	layer.play_fishing_cast_arc(Vector2(100, 120), Vector2(180, 170))
	await process_frame
	_assert(layer.cast_arc_active, "反馈层没有启动钓鱼抛竿飞行动画。")
	layer._process(1.0)
	_assert(not layer.cast_arc_active, "反馈层钓鱼抛竿飞行动画没有按时结束。")
	layer.start_fishing_bobber_wait(Vector2(180, 170), 2.8, 4, true)
	await process_frame
	_assert(layer.bobber_wait_active, "反馈层没有启动钓鱼浮漂等待表现。")
	_assert(layer.bobber_wait_fake_times.size() >= 1, "反馈层没有为远抛等待生成假咬钩节奏。")
	layer.start_fishing_bobber_wait(Vector2(190, 178), 2.2, 3, false, true)
	_assert(layer.bobber_wait_ecology_glow and layer._bobber_wait_color() == layer.MINE_GEM_COLOR, "反馈层没有启动地下湖生态微光。")
	layer._process(2.0)
	_assert(layer.bobber_wait_triggered_fake_count >= 1, "反馈层假咬钩没有按等待时间触发。")
	layer.play_fishing_bite_pulse(true)
	_assert(layer.bobber_pulse_kind == "bite", "反馈层没有启动真实咬钩脉冲。")
	layer.clear_fishing_bobber_wait()
	_assert(not layer.bobber_wait_active, "反馈层没有清理钓鱼浮漂等待表现。")
	layer.play_fishing_line_break(Vector2(180, 170))
	_assert(layer.line_break_active, "反馈层没有启动钓鱼断线动画。")
	layer._process(1.0)
	_assert(not layer.line_break_active, "反馈层钓鱼断线动画没有按时结束。")
	await _cleanup_panel(layer)

func _test_fishing_minigame_feedback() -> void:
	signal_log.clear()
	var panel := FishingMinigameScene.new()
	root.add_child(panel)
	panel.feedback_requested.connect(func(kind: String, text: String) -> void: _record_signal("feedback_requested", [kind, text]))
	panel.completed.connect(func(success: bool, perfect: bool, treasure_caught: bool, elapsed_time: float) -> void: _record_signal("completed", [success, perfect, treasure_caught, elapsed_time]))
	panel.open_minigame({
		"language": "en",
		"use_key": "Space",
		"fish_name": "Test Fish",
		"is_rare": true,
		"difficulty": 1.2,
		"wait_time": 0.35,
		"duration": 10.0,
	})
	panel._process(0.4)
	_assert(panel.is_rare_fish and panel.rare_intro_time > 0.0 and str(_last_signal_args("feedback_requested").front()) == "fishing_rare_intro", "钓鱼小游戏稀有鱼入场没有触发专属反馈。")
	panel.phase = panel.PHASE_HOOKED
	panel.catch_progress = 0.12
	panel.is_fish_covered = false
	panel._update_danger_feedback(0.05)
	_assert(panel.danger_feedback_sent and str(_last_signal_args("feedback_requested").front()) == "fishing_escape_warning", "钓鱼小游戏低进度没有发出挣脱警告。")
	_assert(panel._struggle_feedback_kind() == "fishing_struggle_rare", "钓鱼小游戏稀有鱼没有使用专属挣扎反馈。")
	panel.force_finish(false)
	_assert(_last_signal_args("completed").front() == false, "钓鱼小游戏失败没有发出 completed(false)。")
	_assert(_signal_count("feedback_requested") >= 2, "钓鱼小游戏失败没有发出断线反馈。")
	await _cleanup_panel(panel)

func _test_settings_panel() -> void:
	signal_log.clear()
	var panel := SettingsPanelScene.new()
	_prepare_panel(panel)
	panel.preference_toggled.connect(func(preference_id: String) -> void: _record_signal("preference_toggled", [preference_id]))
	panel.volume_changed.connect(func(volume_id: String, value: int) -> void: _record_signal("volume_changed", [volume_id, value]))
	panel.visual_changed.connect(func(visual_id: String, value: int) -> void: _record_signal("visual_changed", [visual_id, value]))
	panel.accessibility_changed.connect(func(accessibility_id: String, value: int) -> void: _record_signal("accessibility_changed", [accessibility_id, value]))
	panel.apply_requested.connect(func() -> void: _record_signal("apply_requested"))
	panel.reset_requested.connect(func() -> void: _record_signal("reset_requested"))
	panel.discard_requested.connect(func() -> void: _record_signal("discard_requested"))
	panel.close_requested.connect(func() -> void: _record_signal("close_requested"))
	_prepare_settings_data(panel)
	panel.open_panel()
	await process_frame

	var panel_rect := panel._get_panel_rect()
	await _left_click(panel, panel._get_tab_rect(panel_rect, "interface").get_center())
	_assert(panel.active_tab == "interface", "设置页签点击没有切换到界面页。")
	await _left_click(panel, panel._get_setting_row_rect(panel_rect, 1).get_center())
	_assert(_last_signal_args("preference_toggled").front() == "show_board_tracker", "设置界面页点击没有发出 preference_toggled。")

	await _left_click(panel, panel._get_tab_rect(panel_rect, "volume").get_center())
	await _left_click(panel, panel._get_setting_row_rect(panel_rect, 0).get_center())
	_assert(_last_signal_args("volume_changed").front() == "master_volume", "设置音量页点击没有发出 volume_changed。")

	await _left_click(panel, panel._get_tab_rect(panel_rect, "display").get_center())
	await _left_click(panel, panel._get_setting_row_rect(panel_rect, 0).get_center())
	_assert(_last_signal_args("visual_changed").front() == "window_resolution_index", "设置画面页点击分辨率没有发出 visual_changed。")

	await _left_click(panel, panel._get_tab_rect(panel_rect, "accessibility").get_center())
	await _left_click(panel, panel._get_setting_row_rect(panel_rect, 5).get_center())
	_assert(_last_signal_args("accessibility_changed").front() == "prompt_mode", "设置辅助页点击提示模式没有发出 accessibility_changed。")

	await _left_click(panel, panel._get_tab_rect(panel_rect, "keys").get_center())
	await _left_click(panel, panel._get_setting_row_rect(panel_rect, 0).get_center())
	_assert(panel.is_waiting_for_key(), "设置按键行点击后没有进入等待改键状态。")
	panel.finish_rebind()
	_assert(not panel.is_waiting_for_key(), "设置 finish_rebind 没有退出等待改键状态。")

	panel.show_unsaved_dialog()
	await process_frame
	await _left_click(panel, panel._get_unsaved_button_rect("back").get_center())
	_assert(not panel.unsaved_dialog_visible, "设置未保存弹窗返回按钮没有关闭弹窗。")
	panel.show_unsaved_dialog()
	await process_frame
	await _left_click(panel, panel._get_unsaved_button_rect("discard").get_center())
	_assert(_signal_count("discard_requested") == 1, "设置未保存弹窗放弃按钮没有发出 discard_requested。")

	await _left_click(panel, panel._get_footer_button_rect(panel_rect, "reset").get_center())
	await _left_click(panel, panel._get_footer_button_rect(panel_rect, "apply").get_center())
	_assert(_signal_count("reset_requested") == 1, "设置恢复默认按钮没有发出 reset_requested。")
	_assert(_signal_count("apply_requested") == 1, "设置应用按钮没有发出 apply_requested。")
	await _cleanup_panel(panel)

func _inventory_data() -> Dictionary:
	return {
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
	}

func _prepare_shop_data(panel: Control) -> void:
	panel.set_shop_data({
		"season": "Spring",
		"gold": 460,
		"inventory_used_slots": 11,
		"inventory_slot_limit": 12,
		"item_stack_limit": 99,
		"products": [
			{"crop_id": "turnip", "name": "Turnip Seeds", "price": 20, "stock": 99, "inventory_count": 17, "growth_days": 4, "sell_price": 35, "seasons": "Spring", "inventory_space": 40},
			{"crop_id": "potato", "name": "Potato Seeds", "price": 35, "stock": 25, "inventory_count": 4, "growth_days": 6, "sell_price": 60, "seasons": "Spring/Fall", "inventory_space": 15},
			{"crop_id": "strawberry", "name": "Strawberry Seeds", "price": 80, "stock": 8, "inventory_count": 0, "growth_days": 8, "sell_price": 130, "seasons": "Spring", "inventory_space": 6},
		],
	})

func _prepare_chest_data(panel: Control) -> void:
	panel.set_items(["turnip_seeds", "potato_seeds", "strawberry_seeds", "inventory_turnips", "inventory_potatoes", "inventory_strawberries", "wood", "stone", "fiber", "wood_fence"], {
		"turnip_seeds": "Turnip Seeds",
		"potato_seeds": "Potato Seeds",
		"strawberry_seeds": "Strawberry Seeds",
		"inventory_turnips": "Turnips",
		"inventory_potatoes": "Potatoes",
		"inventory_strawberries": "Strawberries",
		"wood": "Wood",
		"stone": "Stone",
		"fiber": "Fiber",
		"wood_fence": "Wood Fence",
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
	panel.set_chest_metadata("Spring Seed Box", Vector2i(16, 9), [
		{"name": "Spring Seed Box", "x": 16, "y": 9, "total_count": 231},
		{"name": "Ore and Wood Box", "x": 20, "y": 11, "total_count": 88},
		{"name": "Shipping Prep Box", "x": 13, "y": 15, "total_count": 42},
	])
	panel.set_inventory_limits(12, 12, 99)

func _prepare_bulletin_data(panel: Control, selected_id := "", can_submit := false) -> void:
	panel.set_board_data(_bulletin_data(false, selected_id, can_submit))

func _bulletin_data(completed: bool, selected_id := "", can_submit := false, hall_confirm := false) -> Dictionary:
	var data := {
		"day_label": "Spring 27  Due Today",
		"reputation": "Board Lv.3  4-day streak",
		"next_unlock": "Lv.4 unlocks higher gold rewards",
		"streak_preview": "Streak: rare seeds +2 tomorrow",
		"selected_quest_id": selected_id,
		"completed": completed,
		"can_submit": can_submit,
		"options": [
			_make_board_option("wood", "Urgent Wood Supply", "Deliver 12 wood", "0/12", "+180G", "Due today", "Ready", "ready"),
			_make_board_option("stone", "Road Stone Request", "Deliver 10 stone", "6/10", "+150G", "Due today", "Close", "close"),
			_make_board_option("crop", "Spring Crop Order", "Deliver 3 berries", "0/3", "+Bond + seeds", "Due today", "Far", "far"),
			_make_board_option("mixed", "Farm Cleanup Help", "Wood 5 + turnips 2", "4/7", "+260G + bond", "Due today", "Close", "close"),
		],
	}
	if hall_confirm:
		data["hall_confirm"] = {
			"title": "Rare Fish Records",
			"warning": "These valuable materials will be removed.",
			"cost_lines": ["Storm Pike x1", "Moon Eel x1"],
			"reward_lines": ["Extra +5% Old Hall tackle discount"],
			"world_lines": ["Rare-fish record sign appears by the tackle stall"],
		}
	return data

func _make_board_option(type_key: String, title: String, description: String, progress: String, reward: String, deadline: String, recommend_label: String, recommend_key: String) -> Dictionary:
	return {
		"id": "%s_demo" % type_key,
		"type_key": type_key,
		"type_label": {"wood": "Wood", "stone": "Stone", "crop": "Crop", "mixed": "Mixed"}.get(type_key, "Job"),
		"title": title,
		"description": description,
		"progress": progress,
		"reward": reward,
		"deadline": deadline,
		"recommend_label": recommend_label,
		"recommend_key": recommend_key,
		"detail_lines": ["Need: %s" % description, "Reward: %s" % reward, "Advice: %s" % recommend_label, "Reputation +1 on completion", "Streak reward can trigger"],
	}

func _prepare_quest_log_data(panel: Control) -> void:
	panel.set_quest_data({
		"quests": [
			{"title": "Mira's Turnip Order", "description": "Deliver 3 turnips", "reward": "+120G + bond", "progress": "2/3", "deadline": "No deadline", "status": "Active", "type_label": "Crop", "type_key": "crop"},
			{"title": "Board: Road Stone Request", "description": "Deliver 10 stone", "reward": "+150G", "progress": "6/10", "deadline": "Due today", "status": "Accepted", "type_label": "Stone", "type_key": "stone"},
			{"title": "Farm Cleanup Help", "description": "Wood 5 + turnips 2", "reward": "+260G + bond", "progress": "4/7", "deadline": "Due today", "status": "Tracked", "type_label": "Mixed", "type_key": "mixed"},
		],
		"history": [
			{"day": 25, "giver": "Board", "title": "Urgent Wood Supply", "reward": "+180G", "status": "Done"},
			{"day": 24, "giver": "Mira", "title": "First Turnips", "reward": "+Seeds", "status": "Done"},
			{"day": 23, "giver": "Board", "title": "Spring Crop Order", "reward": "+Bond", "status": "Expired", "type": "board_expired"},
		],
		"fish": [
			{"id": "fish_bluegill", "name": "Bluegill", "discovered": true, "count": 3, "max_size": 34, "best_quality": "Silver", "perfect_count": 1, "season": "Spring", "weather": "Any", "time": "06:00-18:00", "location": "Farm Pond", "location_ids": ["farm_pond"], "category": "Common", "category_id": "common", "source": "fish"},
			{"id": "crab_pot_river_crab", "name": "River Crab", "discovered": true, "count": 2, "max_size": 0, "best_quality": "Aquatic", "perfect_count": 0, "season": "All seasons", "weather": "Any", "time": "Overnight pot", "location": "Town River", "location_ids": ["river"], "category": "Aquatic", "category_id": "crab_pot", "source": "crab_pot"},
			{"id": "fish_moon_eel", "name": "???", "discovered": false, "count": 0, "max_size": 0, "best_quality": "-", "perfect_count": 0, "season": "Summer/Fall", "weather": "Any", "time": "Night", "location": "Beach", "location_ids": ["beach"], "category": "Rare", "category_id": "rare", "source": "fish", "research_clue": "Research clue: check the night tide after Finn's beach study"},
		],
		"research": [
			{"id": "river", "title": "River Ecology", "status": "Complete", "completed": true, "available": true, "samples": "Samples: River Dace 1/1 / Catfish 1/1 / River Crab 1/1", "missing": "Samples archived", "reward": "Reward: 420G / Advanced Bait x4", "benefit": "Benefit: clearer river clues, +5% research discount"},
			{"id": "beach", "title": "Beach Ecology", "status": "In progress", "completed": false, "available": true, "samples": "Samples: Sea Bream 1/1 / Tide Flounder 0/1", "missing": "Missing: Tide Flounder x1", "reward": "Reward: 520G / Magnet Bait x2", "benefit": "Benefit: better tackle-stall discount"},
			{"id": "underground", "title": "Underground Lake Ecology", "status": "Locked", "completed": false, "available": false, "samples": "Samples: Cave Minnow 0/1", "missing": "Waiting for Finn to open this branch", "reward": "Reward: Treasure Bobber x1", "benefit": "Benefit: display research glow"},
		],
	})

func _coop_data() -> Dictionary:
	return {
		"level": 2,
		"count": 3,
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
		"upgrade_label": "Upgrade to Lv.3: capacity 8, lower mood loss, unlock auto-feeder; needs 1600G, Wood x90, Stone x45, Copper Ore x5",
		"capacity_hint": "Open spaces: 3; buying asks for confirmation.",
		"buy_confirm_text": "Spend 120G for 1 chick. Open spaces after purchase: 2.",
		"buy_duck_confirm_text": "Spend 260G for 1 duck. Duck eggs sell for more. Open spaces after purchase: 2.",
		"animals": [
			{"animal_type": "chicken", "index": 0, "name": "Chicken 1", "mood": 86, "mood_label": "Happy", "fed": true, "petted": true, "tomorrow_label": "Egg tomorrow"},
			{"animal_type": "chicken", "index": 1, "name": "Chicken 2", "mood": 54, "mood_label": "Content", "fed": true, "petted": false, "tomorrow_label": "Egg tomorrow"},
			{"animal_type": "duck", "index": 0, "name": "Duck 1", "mood": 64, "mood_label": "Content", "fed": false, "petted": false, "tomorrow_label": "May skip egg"},
		],
	}

func _barn_data() -> Dictionary:
	return {
		"building_type": "barn",
		"title": "Barn Status",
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
		"upgrade_label": "Upgrade to Lv.2: capacity 6, lower mood loss; needs 1800G, Wood x100, Stone x60",
		"capacity_hint": "Open spaces: 3; buying asks for confirmation.",
		"buy_confirm_text": "Spend 700G for 1 cow. Milk sells for more. Open spaces after purchase: 2.",
		"buy_cow_confirm_text": "Spend 700G for 1 cow. Milk sells for more. Open spaces after purchase: 2.",
		"animals": [
			{"animal_type": "cow", "index": 0, "name": "Cow 1", "mood": 72, "mood_label": "Content", "fed": true, "petted": false, "tomorrow_label": "Milk tomorrow"},
		],
	}

func _prepare_settings_data(panel: Control) -> void:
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
		"language": "en",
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
		"font_scale": 125,
		"prompt_font_scale": 120,
		"ui_contrast": 135,
		"reduce_rain_motion": true,
		"disable_rain_darkening": false,
		"prompt_mode": 2,
		"colorblind_mode": 2,
	})
