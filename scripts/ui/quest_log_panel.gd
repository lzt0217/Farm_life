class_name QuestLogPanel
extends Control

const UI_THEME := preload("res://scripts/ui/ui_theme.gd")

# 任务日志只显示任务与最近完成历史，矿洞回到基础探索循环后不再承载图鉴页面。
signal close_requested

const PANEL_SIZE := Vector2(560, 500)
const PANEL_COLOR := Color(0.08, 0.09, 0.08, 0.95)
const OVERLAY_COLOR := Color(0.0, 0.0, 0.0, 0.34)
const BORDER_COLOR := Color("d3b780")
const TEXT_COLOR := Color.WHITE
const MUTED_TEXT_COLOR := Color(0.82, 0.84, 0.78, 1.0)
const COMPLETE_COLOR := Color("7bd88f")
const EXPIRED_COLOR := Color("ff8a7a")
const BUTTON_COLOR := Color("5d3b22")
const BUTTON_HOVER_COLOR := Color("7a4c27")
var language := "zh"
var font_scale := 1.0
var contrast_scale := 1.0
var colorblind_mode := 0
var quests: Array[Dictionary] = []
var history: Array[Dictionary] = []
var social_entries: Array[Dictionary] = []
var fish_entries: Array[Dictionary] = []
var forage_entries: Array[Dictionary] = []
var research_entries: Array[Dictionary] = []
var community_entries: Array[Dictionary] = []
var community_summary := {}
var active_tab := "quests"
var active_fish_filter := "all"
var close_hovered := false
var hovered_tab := ""
var hovered_fish_filter := ""

func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	queue_redraw()

func set_language(next_language: String) -> void:
	language = next_language
	queue_redraw()

func set_accessibility_preferences(next_font_scale: float, next_contrast_scale := 1.0, next_colorblind_mode := 0) -> void:
	font_scale = clampf(next_font_scale, 0.85, 1.25)
	contrast_scale = clampf(next_contrast_scale, 0.9, 1.4)
	colorblind_mode = clampi(next_colorblind_mode, 0, 2)
	queue_redraw()

func set_quest_data(next_data: Dictionary) -> void:
	quests.clear()
	for raw_quest in next_data.get("quests", []):
		if typeof(raw_quest) == TYPE_DICTIONARY:
			quests.append(raw_quest)

	history.clear()
	for raw_entry in next_data.get("history", []):
		if typeof(raw_entry) == TYPE_DICTIONARY:
			history.append(raw_entry)
	social_entries.clear()
	for raw_social_entry in next_data.get("social", []):
		if typeof(raw_social_entry) == TYPE_DICTIONARY:
			social_entries.append(raw_social_entry)
	fish_entries.clear()
	for raw_fish_entry in next_data.get("fish", []):
		if typeof(raw_fish_entry) == TYPE_DICTIONARY:
			fish_entries.append(raw_fish_entry)
	forage_entries.clear()
	for raw_forage_entry in next_data.get("forage", []):
		if typeof(raw_forage_entry) == TYPE_DICTIONARY:
			forage_entries.append(raw_forage_entry)
	research_entries.clear()
	for raw_research_entry in next_data.get("research", []):
		if typeof(raw_research_entry) == TYPE_DICTIONARY:
			research_entries.append(raw_research_entry)
	community_entries.clear()
	for raw_community_entry in next_data.get("community", []):
		if typeof(raw_community_entry) == TYPE_DICTIONARY:
			community_entries.append(raw_community_entry)
	community_summary = next_data.get("community_summary", {})
	queue_redraw()

func open_panel() -> void:
	visible = true
	close_hovered = false
	queue_redraw()

func close_panel() -> void:
	visible = false
	close_hovered = false
	queue_redraw()

func _draw() -> void:
	if not visible:
		return

	draw_rect(Rect2(Vector2.ZERO, get_viewport_rect().size), OVERLAY_COLOR)
	var panel_rect := _get_panel_rect()
	UI_THEME.draw_panel(self, panel_rect, PANEL_COLOR, BORDER_COLOR, contrast_scale, colorblind_mode)
	UI_THEME.draw_label(self, panel_rect.position + Vector2(24, 38), _text("任务日志", "Quest Log"), 240, 28, _accent_color(BORDER_COLOR), font_scale)
	_draw_tabs(panel_rect)
	_draw_close_button(panel_rect)
	if active_tab == "social":
		_draw_social(panel_rect)
	elif active_tab == "fish":
		_draw_fish_collection(panel_rect)
	elif active_tab == "forage":
		_draw_forage_collection(panel_rect)
	elif active_tab == "research":
		_draw_research(panel_rect)
	elif active_tab == "community":
		_draw_community(panel_rect)
	else:
		_draw_quests(panel_rect)
		_draw_history(panel_rect)

func _draw_quests(panel_rect: Rect2) -> void:
	UI_THEME.draw_label(self, panel_rect.position + Vector2(24, 76), _text("当前任务", "Active Quests"), 180, 16, _accent_color(BORDER_COLOR), font_scale)
	if quests.is_empty():
		UI_THEME.draw_label(self, panel_rect.position + Vector2(24, 112), _text("当前没有可见任务。", "No visible quests right now."), 300, 18, _muted_color(), font_scale)
		return

	for index in range(mini(quests.size(), 3)):
		var quest := quests[index]
		var quest_rect := Rect2(panel_rect.position + Vector2(24, 98 + index * 76), Vector2(panel_rect.size.x - 48, 66))
		UI_THEME.draw_list_row(self, quest_rect, Color(0.12, 0.11, 0.08, 0.88), Color(0.33, 0.30, 0.22), contrast_scale, colorblind_mode)

		var type_label := str(quest.get("type_label", ""))
		if type_label.is_empty():
			UI_THEME.draw_label(self, quest_rect.position + Vector2(14, 22), str(quest.get("title", "")), 260, 18, TEXT_COLOR, font_scale)
		else:
			_draw_type_badge(quest_rect.position + Vector2(14, 10), type_label, str(quest.get("type_key", "")))
			UI_THEME.draw_label(self, quest_rect.position + Vector2(82, 22), str(quest.get("title", "")), 192, 18, TEXT_COLOR, font_scale)
		UI_THEME.draw_label(self, quest_rect.position + Vector2(14, 46), str(quest.get("description", "")), 300, 12, _muted_color(), font_scale)
		UI_THEME.draw_label(self, quest_rect.position + Vector2(14, 62), str(quest.get("reward", "")), 270, 10, _accent_color(Color("f1d86a")), font_scale)

		var completed := bool(quest.get("completed", false))
		var status_color := COMPLETE_COLOR if completed else BORDER_COLOR
		_draw_status_tag(quest_rect.position + Vector2(360, 12), str(quest.get("status", "")), status_color)
		UI_THEME.draw_label(self, quest_rect.position + Vector2(360, 43), str(quest.get("progress", "")), 130, 12, _muted_color(), font_scale)
		UI_THEME.draw_label(self, quest_rect.position + Vector2(360, 60), str(quest.get("deadline", "")), 130, 10, _accent_color(BORDER_COLOR), font_scale)

func _draw_history(panel_rect: Rect2) -> void:
	UI_THEME.draw_label(self, panel_rect.position + Vector2(24, 342), _text("最近完成", "Recent Completions"), 220, 16, _accent_color(BORDER_COLOR), font_scale)
	if history.is_empty():
		UI_THEME.draw_label(self, panel_rect.position + Vector2(24, 376), _text("还没有完成记录。", "No completed quests yet."), 300, 15, _muted_color(), font_scale)
	else:
		for index in range(mini(history.size(), 3)):
			var entry := history[index]
			var row_rect := Rect2(panel_rect.position + Vector2(24, 366 + index * 24), Vector2(panel_rect.size.x - 48, 22))
			var status_color := EXPIRED_COLOR if _is_expired_history_entry(entry) else COMPLETE_COLOR
			UI_THEME.draw_label(self, row_rect.position + Vector2(0, 17), _history_line(entry), 390, 13, TEXT_COLOR, font_scale)
			UI_THEME.draw_label(self, row_rect.position + Vector2(404, 17), str(entry.get("status", "")), 90, 13, _accent_color(status_color), font_scale, HORIZONTAL_ALIGNMENT_RIGHT)

	var hint := _text("提示：米拉任务找米拉提交；每日委托到公告板提交。", "Hint: Mira quests turn in to Mira; daily commissions turn in at the board.")
	UI_THEME.draw_label(self, panel_rect.position + Vector2(24, 464), hint, 500, 15, _muted_color(), font_scale)

func _draw_tabs(panel_rect: Rect2) -> void:
	for tab_id in _tab_ids():
		var rect := _tab_rect(panel_rect, tab_id)
		var selected: bool = active_tab == tab_id
		var color: Color = BUTTON_HOVER_COLOR if selected or hovered_tab == tab_id else BUTTON_COLOR
		UI_THEME.draw_button(self, rect, _tab_label(tab_id), color, BORDER_COLOR, TEXT_COLOR, font_scale, contrast_scale, colorblind_mode, 15, Vector2(8, 23))

func _draw_social(panel_rect: Rect2) -> void:
	UI_THEME.draw_label(self, panel_rect.position + Vector2(24, 86), _text("社交图鉴", "Social Index"), 180, 18, _accent_color(BORDER_COLOR), font_scale)
	if social_entries.is_empty():
		UI_THEME.draw_label(self, panel_rect.position + Vector2(24, 124), _text("还没有认识的镇民。", "No townsfolk known yet."), 300, 16, _muted_color(), font_scale)
		return
	for index in range(mini(social_entries.size(), 4)):
		var entry := social_entries[index]
		var row_rect := Rect2(panel_rect.position + Vector2(24, 116 + index * 82), Vector2(panel_rect.size.x - 48, 72))
		UI_THEME.draw_list_row(self, row_rect, Color(0.12, 0.11, 0.08, 0.88), Color(0.33, 0.30, 0.22), contrast_scale, colorblind_mode)
		UI_THEME.draw_label(self, row_rect.position + Vector2(12, 22), str(entry.get("name", "")), 120, 18, TEXT_COLOR, font_scale)
		UI_THEME.draw_label(self, row_rect.position + Vector2(138, 20), "%s  %s" % [str(entry.get("level", "")), str(entry.get("friendship", 0))], 150, 15, _accent_color(Color("f1d86a")), font_scale)
		UI_THEME.draw_label(self, row_rect.position + Vector2(12, 46), _text("生日：%s" % str(entry.get("birthday", "")), "Birthday: %s" % str(entry.get("birthday", ""))), 150, 13, _muted_color(), font_scale)
		UI_THEME.draw_label(self, row_rect.position + Vector2(176, 46), _text("最近送礼：%s" % str(entry.get("last_gift", "")), "Last gift: %s" % str(entry.get("last_gift", ""))), 170, 13, _muted_color(), font_scale)
		UI_THEME.draw_label(self, row_rect.position + Vector2(12, 66), str(entry.get("known_gifts", "")), 470, 12, TEXT_COLOR, font_scale)

func _draw_fish_collection(panel_rect: Rect2) -> void:
	UI_THEME.draw_label(self, panel_rect.position + Vector2(24, 86), _text("鱼类 / 水产图鉴", "Fish / Aquatic Collection"), 220, 18, _accent_color(BORDER_COLOR), font_scale)
	_draw_fish_filters(panel_rect)
	if fish_entries.is_empty():
		UI_THEME.draw_label(self, panel_rect.position + Vector2(24, 150), _text("还没有鱼类或水产记录。", "No fish or aquatic records yet."), 320, 16, _muted_color(), font_scale)
		return
	var filtered_entries := _filtered_fish_entries()
	if filtered_entries.is_empty():
		UI_THEME.draw_label(self, panel_rect.position + Vector2(24, 150), _text("这个水域还没有鱼类或水产线索。", "No fish or aquatic clues for this water yet."), 380, 16, _muted_color(), font_scale)
		return
	for index in range(mini(filtered_entries.size(), 5)):
		var entry := filtered_entries[index]
		var row_rect := Rect2(panel_rect.position + Vector2(24, 146 + index * 62), Vector2(panel_rect.size.x - 48, 54))
		var discovered := bool(entry.get("discovered", false))
		var legendary := bool(entry.get("legendary", false))
		var source := str(entry.get("source", "fish"))
		var border_color := Color("f1d86a") if legendary and discovered else COMPLETE_COLOR if discovered else Color(0.33, 0.30, 0.22)
		UI_THEME.draw_list_row(self, row_rect, Color(0.12, 0.11, 0.08, 0.88), border_color, contrast_scale, colorblind_mode)
		_draw_collection_icon(row_rect.position + Vector2(25, 28), discovered, source)
		UI_THEME.draw_label(self, row_rect.position + Vector2(54, 21), str(entry.get("name", "")), 130, 17, TEXT_COLOR if discovered else _muted_color(), font_scale)
		UI_THEME.draw_badge(self, Rect2(row_rect.position + Vector2(132, 8), Vector2(64, 20)), str(entry.get("category", "")), _fish_category_color(str(entry.get("category_id", ""))), font_scale, contrast_scale, colorblind_mode, 10)
		var record_text := _text("最大 %dcm  %s  x%d" % [int(entry.get("max_size", 0)), str(entry.get("best_quality", "")), int(entry.get("count", 0))], "Max %dcm  %s  x%d" % [int(entry.get("max_size", 0)), str(entry.get("best_quality", "")), int(entry.get("count", 0))])
		if source == "crab_pot":
			record_text = _text("收获 x%d  %s" % [int(entry.get("count", 0)), str(entry.get("best_quality", ""))], "Caught x%d  %s" % [int(entry.get("count", 0)), str(entry.get("best_quality", ""))])
		if not discovered:
			record_text = _text("未发现", "Undiscovered")
		UI_THEME.draw_label(self, row_rect.position + Vector2(190, 21), record_text, 180, 14, _accent_color(Color("f1d86a")) if discovered else _muted_color(), font_scale)
		var condition := "%s  %s  %s" % [str(entry.get("season", "")), str(entry.get("weather", "")), str(entry.get("time", ""))]
		var clue_text := condition if discovered else _text("线索：%s" % condition, "Clue: %s" % condition)
		var research_clue := str(entry.get("research_clue", ""))
		if not discovered and not research_clue.is_empty():
			clue_text = research_clue
		var clue_tag := _fish_clue_tag_data(discovered, not research_clue.is_empty())
		_draw_intel_chip(Rect2(row_rect.position + Vector2(54, 36), Vector2(286, 17)), str(clue_tag.get("kind", "condition")), str(clue_tag.get("title", "")), clue_text, 10)
		UI_THEME.draw_label(self, row_rect.position + Vector2(348, 44), str(entry.get("location", "")), 130, 11, _muted_color(), font_scale, HORIZONTAL_ALIGNMENT_RIGHT)
		if legendary:
			UI_THEME.draw_badge(self, Rect2(row_rect.position + Vector2(286, 10), Vector2(76, 22)), _text("传说", "Legend"), Color("8a6820"), font_scale, contrast_scale, colorblind_mode, 12)
		if discovered and int(entry.get("perfect_count", 0)) > 0:
			UI_THEME.draw_badge(self, Rect2(row_rect.position + Vector2(392, 10), Vector2(96, 22)), _text("完美 x%d" % int(entry.get("perfect_count", 0)), "Perfect x%d" % int(entry.get("perfect_count", 0))), COMPLETE_COLOR, font_scale, contrast_scale, colorblind_mode, 12)

func _draw_fish_filters(panel_rect: Rect2) -> void:
	for filter_id in _fish_filter_ids():
		var rect := _fish_filter_rect(panel_rect, filter_id)
		var selected := active_fish_filter == filter_id
		var color := BUTTON_HOVER_COLOR if selected or hovered_fish_filter == filter_id else BUTTON_COLOR
		UI_THEME.draw_button(self, rect, _fish_filter_label(filter_id), color, BORDER_COLOR, TEXT_COLOR, font_scale, contrast_scale, colorblind_mode, 12, Vector2(6, 20))

func _draw_forage_collection(panel_rect: Rect2) -> void:
	UI_THEME.draw_label(self, panel_rect.position + Vector2(24, 86), _text("野外采集图鉴", "Forage Collection"), 220, 18, _accent_color(BORDER_COLOR), font_scale)
	var discovered_count := 0
	for entry in forage_entries:
		if bool(entry.get("discovered", false)):
			discovered_count += 1
	UI_THEME.draw_label(self, panel_rect.position + Vector2(300, 86), _text("发现 %d/%d" % [discovered_count, forage_entries.size()], "Found %d/%d" % [discovered_count, forage_entries.size()]), 210, 15, _accent_color(Color("f1d86a")), font_scale, HORIZONTAL_ALIGNMENT_RIGHT)
	if forage_entries.is_empty():
		UI_THEME.draw_label(self, panel_rect.position + Vector2(24, 124), _text("还没有采集记录。", "No forage records yet."), 320, 16, _muted_color(), font_scale)
		return
	for index in range(mini(forage_entries.size(), 5)):
		var entry := forage_entries[index]
		var row_rect := Rect2(panel_rect.position + Vector2(24, 122 + index * 66), Vector2(panel_rect.size.x - 48, 58))
		var discovered := bool(entry.get("discovered", false))
		var rare := bool(entry.get("rare", false))
		var border_color := Color("f1d86a") if rare and discovered else COMPLETE_COLOR if discovered else Color(0.33, 0.30, 0.22)
		UI_THEME.draw_list_row(self, row_rect, Color(0.12, 0.11, 0.08, 0.88), border_color, contrast_scale, colorblind_mode)
		_draw_forage_icon(row_rect.position + Vector2(25, 30), str(entry.get("id", "")), discovered)
		var name_text := str(entry.get("name", ""))
		if not discovered:
			name_text = "%s  %s" % [name_text, str(entry.get("hint_name", ""))]
		UI_THEME.draw_label(self, row_rect.position + Vector2(54, 22), name_text, 166, 17, TEXT_COLOR if discovered else _muted_color(), font_scale)
		if rare:
			UI_THEME.draw_badge(self, Rect2(row_rect.position + Vector2(204, 10), Vector2(54, 20)), _text("稀有", "Rare"), Color("8a6820"), font_scale, contrast_scale, colorblind_mode, 11)
		var record_text := _text("发现于 %s  x%d" % [str(entry.get("first_found", "")), int(entry.get("count", 0))], "Found %s  x%d" % [str(entry.get("first_found", "")), int(entry.get("count", 0))])
		if not discovered:
			record_text = _text("未发现", "Undiscovered")
		UI_THEME.draw_label(self, row_rect.position + Vector2(272, 21), record_text, 210, 14, _accent_color(Color("f1d86a")) if discovered else _muted_color(), font_scale, HORIZONTAL_ALIGNMENT_RIGHT)
		var condition := "%s  %s" % [str(entry.get("location", "")), str(entry.get("season", ""))]
		_draw_intel_chip(Rect2(row_rect.position + Vector2(54, 39), Vector2(182, 17)), "condition", _text("地点", "Where"), condition, 10)
		_draw_intel_chip(Rect2(row_rect.position + Vector2(244, 39), Vector2(244, 17)), "known" if discovered else "focus", _text("线索", "Clue"), str(entry.get("hint", "")), 10)

func _draw_research(panel_rect: Rect2) -> void:
	UI_THEME.draw_label(self, panel_rect.position + Vector2(24, 86), _text("芬恩水域研究", "Finn Water Research"), 240, 18, _accent_color(BORDER_COLOR), font_scale)
	if research_entries.is_empty():
		UI_THEME.draw_label(self, panel_rect.position + Vector2(24, 124), _text("还没有水域研究记录。", "No water research records yet."), 320, 16, _muted_color(), font_scale)
		return

	var completed_count := 0
	for entry in research_entries:
		if bool(entry.get("completed", false)):
			completed_count += 1
	var discount := mini(completed_count * 5, 15)
	UI_THEME.draw_label(self, panel_rect.position + Vector2(270, 86), _text("研究 Lv.%d  折扣 %d%%" % [completed_count, discount], "Research Lv.%d  Discount %d%%" % [completed_count, discount]), 240, 15, _accent_color(Color("f1d86a")), font_scale, HORIZONTAL_ALIGNMENT_RIGHT)

	for index in range(mini(research_entries.size(), 3)):
		var entry := research_entries[index]
		var row_rect := Rect2(panel_rect.position + Vector2(24, 122 + index * 104), Vector2(panel_rect.size.x - 48, 92))
		var completed := bool(entry.get("completed", false))
		var available := bool(entry.get("available", false))
		var border_color := COMPLETE_COLOR if completed else BORDER_COLOR if available else Color(0.33, 0.30, 0.22)
		UI_THEME.draw_list_row(self, row_rect, Color(0.12, 0.11, 0.08, 0.88), border_color, contrast_scale, colorblind_mode)
		_draw_research_icon(row_rect.position + Vector2(28, 28), str(entry.get("id", "")), completed, available)
		UI_THEME.draw_label(self, row_rect.position + Vector2(58, 22), str(entry.get("title", "")), 180, 18, TEXT_COLOR if available or completed else _muted_color(), font_scale)
		_draw_status_tag(row_rect.position + Vector2(386, 10), str(entry.get("status", "")), border_color)
		_draw_intel_chip(Rect2(row_rect.position + Vector2(58, 38), Vector2(406, 17)), "known", _text("样本", "Samples"), str(entry.get("samples", "")), 10)
		_draw_intel_chip(Rect2(row_rect.position + Vector2(58, 58), Vector2(406, 17)), "condition", _text("进度", "Progress"), str(entry.get("missing", "")), 10)
		_draw_intel_chip(Rect2(row_rect.position + Vector2(58, 78), Vector2(406, 17)), "focus", _text("收益", "Benefit"), str(entry.get("benefit", "")), 10)

	var hint := _text("提示：研究分支在完成芬恩水域调查后逐步解锁，样本可用普通/银星/金星鱼提交。", "Tip: branches unlock after Finn's Water Survey; normal, silver, or gold fish all count.")
	UI_THEME.draw_label(self, panel_rect.position + Vector2(24, 454), hint, 500, 14, _muted_color(), font_scale)

func _draw_community(panel_rect: Rect2) -> void:
	UI_THEME.draw_label(self, panel_rect.position + Vector2(24, 86), _text("旧会馆修复", "Old Hall Restoration"), 220, 18, _accent_color(BORDER_COLOR), font_scale)
	var completed := int(community_summary.get("completed", 0))
	var total := int(community_summary.get("total", community_entries.size()))
	UI_THEME.draw_label(self, panel_rect.position + Vector2(270, 86), _text("完成 %d/%d" % [completed, total], "Complete %d/%d" % [completed, total]), 240, 15, _accent_color(Color("f1d86a")), font_scale, HORIZONTAL_ALIGNMENT_RIGHT)
	if community_entries.is_empty():
		UI_THEME.draw_label(self, panel_rect.position + Vector2(24, 124), _text("还没有旧会馆目标。", "No old hall goals yet."), 320, 16, _muted_color(), font_scale)
		return
	var phase_two_rows := bool(community_summary.get("phase_two", false))
	var max_rows := 4 if phase_two_rows else 6
	var row_height := 72.0 if phase_two_rows else 46.0
	var row_step := 78.0 if phase_two_rows else 54.0
	for index in range(mini(community_entries.size(), max_rows)):
		var entry := community_entries[index]
		var row_rect := Rect2(panel_rect.position + Vector2(24, 118 + index * row_step), Vector2(panel_rect.size.x - 48, row_height))
		var entry_completed := bool(entry.get("completed", false))
		var ready := bool(entry.get("ready", false))
		var border_color := COMPLETE_COLOR if entry_completed else BORDER_COLOR if ready else Color(0.33, 0.30, 0.22)
		UI_THEME.draw_list_row(self, row_rect, Color(0.12, 0.11, 0.08, 0.88), border_color, contrast_scale, colorblind_mode)
		_draw_community_icon(row_rect.position + Vector2(22, 24), str(entry.get("id", "")), entry_completed, ready)
		UI_THEME.draw_label(self, row_rect.position + Vector2(48, 20), str(entry.get("title", "")), 120, 17, TEXT_COLOR if entry_completed or ready else _muted_color(), font_scale)
		_draw_intel_chip(Rect2(row_rect.position + Vector2(166, 8), Vector2(178, 18)), "condition", _text("进度", "Progress"), str(entry.get("progress", "")), 10)
		_draw_intel_chip(Rect2(row_rect.position + Vector2(166, 29), Vector2(178, 18)), "focus", _text("收益", "Reward"), str(entry.get("reward", "")), 10)
		if phase_two_rows:
			_draw_intel_chip(Rect2(row_rect.position + Vector2(48, 51), Vector2(296, 18)), "known", _text("来源", "Source"), str(entry.get("source_hint", "")), 10)
		_draw_status_tag(row_rect.position + Vector2(362, 12), str(entry.get("status", "")), border_color)
	var hint := str(community_summary.get("hint", ""))
	if hint.is_empty():
		hint = _text("提示：在小镇公告牌提交已备齐的修复包。", "Tip: turn in ready bundles at the town notice board.")
	UI_THEME.draw_label(self, panel_rect.position + Vector2(24, 454), hint, 500, 14, _muted_color(), font_scale)

func _draw_community_icon(center: Vector2, bundle_id: String, completed: bool, ready: bool) -> void:
	var color := COMPLETE_COLOR if completed else BORDER_COLOR if ready else Color(0.42, 0.42, 0.38)
	color = _accent_color(color)
	match bundle_id:
		"agriculture":
			draw_rect(Rect2(center - Vector2(8, 6), Vector2(16, 12)), Color(color.r, color.g, color.b, 0.20))
			draw_line(center + Vector2(-6, 5), center + Vector2(6, -5), color, 2.0)
		"minerals":
			draw_polygon(PackedVector2Array([center + Vector2(0, -10), center + Vector2(10, -2), center + Vector2(6, 9), center + Vector2(-7, 8), center + Vector2(-10, -2)]), PackedColorArray([color, color, color, color, color]))
		"fish":
			draw_arc(center, 10.0, -0.2, PI + 0.2, 18, color, 2.0)
			draw_polygon(PackedVector2Array([center + Vector2(8, 0), center + Vector2(14, -5), center + Vector2(14, 5)]), PackedColorArray([color, color, color]))
		"animals":
			draw_circle(center, 8.0, Color(color.r, color.g, color.b, 0.22))
			draw_circle(center + Vector2(4, -5), 4.0, color)
		"cooking":
			draw_rect(Rect2(center - Vector2(9, -1), Vector2(18, 8)), Color(color.r, color.g, color.b, 0.22))
			draw_arc(center + Vector2(0, -1), 8.0, PI, TAU, 16, color, 2.0)
		"social":
			draw_circle(center + Vector2(-4, -2), 5.0, color)
			draw_circle(center + Vector2(5, -1), 5.0, Color(color.r, color.g, color.b, 0.70))
			draw_line(center + Vector2(-8, 7), center + Vector2(9, 7), color, 2.0)
		_:
			draw_circle(center, 8.0, color)

func _draw_research_icon(center: Vector2, research_id: String, completed: bool, available: bool) -> void:
	var color := Color("8fd6c5") if completed else Color("d3b780") if available else Color(0.35, 0.36, 0.36)
	color = _accent_color(color)
	match research_id:
		"river":
			draw_line(center + Vector2(-13, 0), center + Vector2(-5, -5), color, 3.0)
			draw_line(center + Vector2(-5, -5), center + Vector2(5, 5), color, 3.0)
			draw_line(center + Vector2(5, 5), center + Vector2(13, 0), color, 3.0)
		"beach":
			draw_arc(center, 12.0, 0.1, PI - 0.1, 24, color, 2.4)
			draw_line(center + Vector2(-10, 4), center + Vector2(10, 4), color, 2.0)
		"underground":
			draw_circle(center, 10.0, Color(color.r, color.g, color.b, 0.20))
			draw_circle(center, 5.0, color)
			draw_line(center + Vector2(0, -14), center + Vector2(0, -8), color, 2.0)
		_:
			draw_circle(center, 8.0, color)

func _filtered_fish_entries() -> Array[Dictionary]:
	if active_fish_filter == "all":
		return fish_entries
	var result: Array[Dictionary] = []
	for entry in fish_entries:
		var location_ids: Variant = entry.get("location_ids", [])
		if typeof(location_ids) != TYPE_ARRAY:
			continue
		if (location_ids as Array).has(active_fish_filter):
			result.append(entry)
	return result

func _draw_collection_icon(center: Vector2, discovered: bool, source := "fish") -> void:
	if source == "crab_pot":
		_draw_aquatic_icon(center, discovered)
	else:
		_draw_fish_icon(center, discovered)

func _draw_fish_icon(center: Vector2, discovered: bool) -> void:
	var color := Color("88d7ff") if discovered else Color(0.35, 0.36, 0.36)
	color = _accent_color(color)
	draw_set_transform(center, 0.0, Vector2(1.35, 0.75))
	draw_circle(Vector2.ZERO, 8.0, color)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_polygon(PackedVector2Array([center + Vector2(8, 0), center + Vector2(17, -7), center + Vector2(17, 7)]), PackedColorArray([color, color, color]))
	if discovered:
		draw_circle(center + Vector2(-7, -2), 1.4, Color("ffffff"))

func _draw_aquatic_icon(center: Vector2, discovered: bool) -> void:
	var color := Color("ee9c8a") if discovered else Color(0.35, 0.36, 0.36)
	color = _accent_color(color)
	draw_set_transform(center, 0.0, Vector2(1.18, 0.78))
	draw_circle(Vector2.ZERO, 8.5, color)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_line(center + Vector2(-9, -1), center + Vector2(-16, -8), color, 2.5)
	draw_line(center + Vector2(9, -1), center + Vector2(16, -8), color, 2.5)
	if discovered:
		draw_circle(center + Vector2(-4, -5), 1.3, Color("fff7e0"))
		draw_circle(center + Vector2(4, -5), 1.3, Color("fff7e0"))

func _draw_forage_icon(center: Vector2, item_id: String, discovered: bool) -> void:
	var color := _accent_color(Color("7bd88f") if discovered else Color(0.35, 0.36, 0.36))
	match item_id:
		"beach_shell", "coral", "winter_sea_glass":
			draw_arc(center, 9.0, 0.0, PI, 18, color, 2.4)
			draw_line(center + Vector2(-8, 2), center + Vector2(8, 2), color, 2.0)
		"driftwood", "autumn_chestnut":
			draw_rect(Rect2(center + Vector2(-9, -3), Vector2(18, 7)), Color(color.r, color.g, color.b, 0.55))
			draw_line(center + Vector2(-7, 1), center + Vector2(7, -1), color, 2.0)
		"forest_mushroom", "rain_mushroom":
			draw_rect(Rect2(center + Vector2(-3, -1), Vector2(6, 10)), color)
			draw_arc(center + Vector2(0, -2), 9.0, PI, TAU, 18, color, 3.0)
		"spring_flower":
			draw_line(center + Vector2(0, 8), center + Vector2(0, -4), color, 2.0)
			draw_circle(center + Vector2(-4, -5), 4.0, color)
			draw_circle(center + Vector2(4, -5), 4.0, color)
			draw_circle(center + Vector2(0, -1), 3.0, _accent_color(Color("f1d86a")))
		_:
			draw_line(center + Vector2(0, 8), center + Vector2(0, -7), color, 2.0)
			draw_circle(center + Vector2(-4, -4), 3.5, color)
			draw_circle(center + Vector2(4, -6), 3.5, color)
			draw_circle(center + Vector2(1, 1), 3.5, color)

func _draw_status_tag(position: Vector2, text: String, color: Color) -> void:
	var tag_rect := Rect2(position, Vector2(96, 24))
	UI_THEME.draw_badge(self, tag_rect, text, color, font_scale, contrast_scale, colorblind_mode, 13)

func _fish_clue_tag_data(discovered: bool, has_research_clue: bool) -> Dictionary:
	if has_research_clue:
		return {"kind": "focus", "title": _text("研究线索", "Research")}
	if discovered:
		return {"kind": "condition", "title": _text("条件", "Condition")}
	return {"kind": "condition", "title": _text("线索", "Clue")}

func _draw_intel_chip(rect: Rect2, kind: String, title: String, body: String, base_font_size := 11) -> void:
	UI_THEME.draw_intel_chip(self, rect, kind, title, body, font_scale, contrast_scale, colorblind_mode, base_font_size, MUTED_TEXT_COLOR)

# 当前任务显示委托类型，方便玩家离开公告板后识别目标。
func _fish_category_color(category_id: String) -> Color:
	match category_id:
		"legendary":
			return Color("8a6820")
		"crab_pot":
			return Color("58a6a6")
		"rare":
			return Color("8d5fd3")
		"weather":
			return Color("5aa7d8")
		"night":
			return Color("7a6bd8")
		"seasonal":
			return Color("6fb05a")
		_:
			return Color("6f7f86")

func _draw_type_badge(position: Vector2, label: String, type_key: String) -> void:
	var badge_rect := Rect2(position, Vector2(58, 22))
	var color := _type_badge_color(type_key)
	UI_THEME.draw_badge(self, badge_rect, label, color, font_scale, contrast_scale, colorblind_mode)

func _type_badge_color(type_key: String) -> Color:
	match type_key:
		"wood":
			return Color("7bd88f")
		"stone":
			return Color("b8c0cc")
		"crop":
			return _accent_color(Color("f1d86a"))
		"forage":
			return Color("70c47a")
		"mixed":
			return Color("d59cff")
		_:
			return _accent_color(BORDER_COLOR)

func _draw_close_button(panel_rect: Rect2) -> void:
	var rect := _close_rect(panel_rect)
	UI_THEME.draw_button(self, rect, _text("关闭", "Close"), BUTTON_HOVER_COLOR if close_hovered else BUTTON_COLOR, BORDER_COLOR, TEXT_COLOR, font_scale, contrast_scale, colorblind_mode, 16, Vector2(8, 24))

func _gui_input(event: InputEvent) -> void:
	if not visible:
		return

	var panel_rect := _get_panel_rect()
	if event is InputEventMouseMotion:
		close_hovered = _close_rect(panel_rect).has_point((event as InputEventMouseMotion).position)
		hovered_tab = _tab_at(panel_rect, (event as InputEventMouseMotion).position)
		hovered_fish_filter = _fish_filter_at(panel_rect, (event as InputEventMouseMotion).position) if active_tab == "fish" else ""
		queue_redraw()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var clicked_tab := _tab_at(panel_rect, (event as InputEventMouseButton).position)
		var clicked_fish_filter := _fish_filter_at(panel_rect, (event as InputEventMouseButton).position) if active_tab == "fish" else ""
		if not clicked_tab.is_empty():
			active_tab = clicked_tab
			queue_redraw()
		elif not clicked_fish_filter.is_empty():
			active_fish_filter = clicked_fish_filter
			queue_redraw()
		elif _close_rect(panel_rect).has_point((event as InputEventMouseButton).position):
			close_requested.emit()
		accept_event()

func _history_line(entry: Dictionary) -> String:
	var day := int(entry.get("day", 0))
	var title := str(entry.get("title", ""))
	var giver := str(entry.get("giver", ""))
	var reward := str(entry.get("reward", ""))
	if language == "zh":
		return "第%d天  %s - %s  %s" % [day, giver, title, reward]
	return "Day %d  %s - %s  %s" % [day, giver, title, reward]

func _is_expired_history_entry(entry: Dictionary) -> bool:
	return str(entry.get("type", "")) == "board_expired" or str(entry.get("status", "")) in ["已过期", "Expired"]

func _get_panel_rect() -> Rect2:
	var viewport_size := get_viewport_rect().size
	return Rect2((viewport_size - PANEL_SIZE) * 0.5, PANEL_SIZE)

func _close_rect(panel_rect: Rect2) -> Rect2:
	return Rect2(panel_rect.position + Vector2(panel_rect.size.x - 112, 20), Vector2(82, 32))

func _tab_rect(panel_rect: Rect2, tab_id: String) -> Rect2:
	var index := _tab_ids().find(tab_id)
	if index < 0:
		index = 0
	var tabs := _tab_ids()
	var gap := 6.0
	var total_width := panel_rect.size.x - 48.0
	var tab_width := (total_width - gap * float(tabs.size() - 1)) / float(tabs.size())
	return Rect2(panel_rect.position + Vector2(24.0 + float(index) * (tab_width + gap), 54.0), Vector2(tab_width, 28.0))

func _tab_at(panel_rect: Rect2, position: Vector2) -> String:
	for tab_id in _tab_ids():
		if _tab_rect(panel_rect, tab_id).has_point(position):
			return tab_id
	return ""

func _tab_label(tab_id: String) -> String:
	if tab_id == "community":
		return _text("会馆", "Hall")
	if tab_id == "research":
		return _text("研究", "Research")
	if tab_id == "fish":
		return _text("钓鱼", "Fish")
	if tab_id == "forage":
		return _text("采集", "Forage")
	if tab_id == "social":
		return _text("社交", "Social")
	return _text("任务", "Quests")

func _tab_ids() -> Array[String]:
	return ["quests", "social", "fish", "forage", "research", "community"]

func _fish_filter_ids() -> Array[String]:
	return ["all", "farm_pond", "town_pond", "river", "beach", "underground_lake"]

func _fish_filter_label(filter_id: String) -> String:
	match filter_id:
		"farm_pond":
			return _text("农场", "Farm")
		"town_pond":
			return _text("池塘", "Pond")
		"river":
			return _text("河流", "River")
		"beach":
			return _text("海边", "Beach")
		"underground_lake":
			return _text("地下湖", "Cave")
		_:
			return _text("全部", "All")

func _fish_filter_rect(panel_rect: Rect2, filter_id: String) -> Rect2:
	var index := _fish_filter_ids().find(filter_id)
	if index < 0:
		index = 0
	var width := 82.0
	var gap := 8.0
	return Rect2(panel_rect.position + Vector2(24.0 + float(index) * (width + gap), 108.0), Vector2(width, 26.0))

func _fish_filter_at(panel_rect: Rect2, position: Vector2) -> String:
	for filter_id in _fish_filter_ids():
		if _fish_filter_rect(panel_rect, filter_id).has_point(position):
			return filter_id
	return ""

func _text(zh: String, en: String) -> String:
	return zh if language == "zh" else en

func _font_size(base_size: int) -> int:
	return UI_THEME.font_size(base_size, font_scale)

func _panel_color(color: Color) -> Color:
	return UI_THEME.contrast_color(color, contrast_scale)

func _accent_color(color: Color) -> Color:
	return UI_THEME.assist_color(color, contrast_scale, colorblind_mode)

func _button_color(color: Color) -> Color:
	return UI_THEME.assist_color(color, contrast_scale, colorblind_mode)

func _muted_color() -> Color:
	return UI_THEME.contrast_color(MUTED_TEXT_COLOR, contrast_scale)
