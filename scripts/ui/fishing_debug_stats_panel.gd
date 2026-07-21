class_name FishingDebugStatsPanel
extends Control

const UI_THEME := preload("res://scripts/ui/ui_theme.gd")

signal close_requested
signal tuning_preview_requested(summary: Dictionary)
signal tuning_apply_requested(summary: Dictionary)
signal tuning_undo_requested
signal tuning_history_restore_requested(record: Dictionary, mode: String)

const PANEL_SIZE := Vector2(720, 470)
const OVERLAY_COLOR := Color(0.0, 0.0, 0.0, 0.28)
const PANEL_COLOR := Color(0.045, 0.055, 0.06, 0.96)
const BORDER_COLOR := Color("7db8d9")
const TEXT_COLOR := Color("f3ead8")
const MUTED_TEXT_COLOR := Color("b8c6cc")
const ROW_COLOR := Color(0.08, 0.10, 0.11, 0.92)
const WARN_COLOR := Color("ff6b5f")
const GOOD_COLOR := Color("6bd17a")
const BUTTON_COLOR := Color("244f68")
const WARNING_DELTA := -0.20
const TAB_IDS := ["playtest", "history", "config"]

var language := "zh"
var summaries: Array[Dictionary] = []
var history_records: Array[Dictionary] = []
var tuning_config_entries: Array[Dictionary] = []
var source_path := ""
var sample_count := 0
var active_tab := "playtest"
var tab_hover_id := ""
var close_hovered := false
var apply_hover_index := -1
var history_before_hover_index := -1
var history_after_hover_index := -1
var undo_available := false
var undo_hovered := false
var preview_visible := false
var preview_summary := {}
var preview_lines: Array[String] = []
var preview_confirm_hovered := false
var preview_cancel_hovered := false
var history_detail_visible := false
var history_detail_index := -1
var history_detail_close_hovered := false
var font_scale := 1.0
var contrast_scale := 1.0
var colorblind_mode := 0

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

func set_stats_data(next_summaries: Array, next_source_path: String, next_sample_count: int) -> void:
	summaries.clear()
	for raw_summary in next_summaries:
		if typeof(raw_summary) == TYPE_DICTIONARY:
			summaries.append((raw_summary as Dictionary).duplicate(true))
	source_path = next_source_path
	sample_count = next_sample_count
	queue_redraw()

func set_tuning_undo_available(next_available: bool) -> void:
	undo_available = next_available
	if not undo_available:
		undo_hovered = false
	queue_redraw()

func set_tuning_history_records(next_records: Array) -> void:
	history_records.clear()
	for raw_record in next_records:
		if typeof(raw_record) == TYPE_DICTIONARY:
			history_records.append((raw_record as Dictionary).duplicate(true))
	history_before_hover_index = -1
	history_after_hover_index = -1
	queue_redraw()

func set_tuning_config_entries(next_entries: Array) -> void:
	tuning_config_entries.clear()
	for raw_entry in next_entries:
		if typeof(raw_entry) == TYPE_DICTIONARY:
			tuning_config_entries.append((raw_entry as Dictionary).duplicate(true))
	queue_redraw()

func show_tuning_preview(summary: Dictionary, lines: Array) -> void:
	preview_summary = summary.duplicate(true)
	preview_lines.clear()
	for line in lines:
		preview_lines.append(str(line))
	preview_visible = true
	history_detail_visible = false
	preview_confirm_hovered = false
	preview_cancel_hovered = false
	queue_redraw()

func open_panel() -> void:
	visible = true
	close_hovered = false
	tab_hover_id = ""
	apply_hover_index = -1
	history_before_hover_index = -1
	history_after_hover_index = -1
	history_detail_visible = false
	history_detail_index = -1
	queue_redraw()

func close_panel() -> void:
	visible = false
	close_hovered = false
	apply_hover_index = -1
	preview_visible = false
	history_detail_visible = false
	history_detail_index = -1
	queue_redraw()

func _draw() -> void:
	if not visible:
		return
	draw_rect(Rect2(Vector2.ZERO, get_viewport_rect().size), OVERLAY_COLOR)
	var panel_rect := _get_panel_rect()
	UI_THEME.draw_panel(self, panel_rect, PANEL_COLOR, BORDER_COLOR, contrast_scale, colorblind_mode)
	UI_THEME.draw_label(self, panel_rect.position + Vector2(24, 36), _text("钓鱼开发工具", "Fishing Dev Tools"), 240, 26, _accent_color(BORDER_COLOR), font_scale)
	UI_THEME.draw_label(self, panel_rect.position + Vector2(24, 64), _tab_summary_text(), 560, 15, _muted_color(), font_scale)
	_draw_close_button(panel_rect)
	_draw_undo_button(panel_rect)
	_draw_tabs(panel_rect)
	match active_tab:
		"history":
			_draw_history(panel_rect)
		"config":
			_draw_config_page(panel_rect)
		_:
			_draw_table(panel_rect)
	_draw_preview_dialog(panel_rect)
	_draw_history_detail_dialog(panel_rect)

func _draw_tabs(panel_rect: Rect2) -> void:
	var origin := panel_rect.position + Vector2(24, 88)
	for index in range(TAB_IDS.size()):
		var tab_id := str(TAB_IDS[index])
		var rect := Rect2(origin + Vector2(index * 106, 0), Vector2(96, 28))
		var active: bool = active_tab == tab_id
		var fill := BUTTON_COLOR.lightened(0.18) if active or tab_hover_id == tab_id else BUTTON_COLOR
		UI_THEME.draw_button(self, rect, _tab_label(tab_id), fill, BORDER_COLOR, TEXT_COLOR, font_scale, contrast_scale, colorblind_mode, 14, Vector2(8, 20))

func _draw_table(panel_rect: Rect2) -> void:
	var origin := panel_rect.position + Vector2(24, 128)
	_draw_header(origin)
	if summaries.is_empty():
		var empty_text := _text("暂无样本。按 F3 开启调参叠层，完成几次钓鱼后再按 F4 查看。", "No samples yet. Press F3, finish a few fishing attempts, then press F4 again.")
		UI_THEME.draw_label(self, origin + Vector2(0, 54), empty_text, panel_rect.size.x - 48, 18, _muted_color(), font_scale)
		return
	for index in range(mini(summaries.size(), 6)):
		_draw_summary_row(Rect2(origin + Vector2(0, 34 + index * 46), Vector2(panel_rect.size.x - 48, 40)), summaries[index], index)

func _draw_header(origin: Vector2) -> void:
	var labels := ["Fish", "N", "Real", "Sim", "Delta", "Perfect", "Time", "G/Cast"]
	var widths := [150, 38, 58, 58, 66, 66, 58, 58]
	var x := origin.x
	for index in range(labels.size()):
		UI_THEME.draw_label(self, Vector2(x, origin.y + 15), labels[index], widths[index], 13, _accent_color(BORDER_COLOR), font_scale)
		x += widths[index]

func _draw_summary_row(row_rect: Rect2, summary: Dictionary, index: int) -> void:
	var delta := float(summary.get("success_delta", 0.0))
	var row_border := WARN_COLOR if delta <= WARNING_DELTA else Color(0.20, 0.34, 0.40)
	UI_THEME.draw_list_row(self, row_rect, ROW_COLOR.lightened(0.03) if index % 2 == 0 else ROW_COLOR, row_border, contrast_scale, colorblind_mode, 1.0)
	var values := [
		str(summary.get("fish_name", "")),
		str(summary.get("attempts", 0)),
		"%.0f%%" % (float(summary.get("success_rate", 0.0)) * 100.0),
		"%.0f%%" % (float(summary.get("sim_success_rate", 0.0)) * 100.0),
		"%+.0f%%" % (delta * 100.0),
		"%.0f%%" % (float(summary.get("perfect_rate", 0.0)) * 100.0),
		"%.1fs" % float(summary.get("avg_time", 0.0)),
		"%.1f" % float(summary.get("gold_per_attempt", 0.0)),
	]
	var widths := [150, 38, 58, 58, 66, 66, 58, 58]
	var x := row_rect.position.x + 8.0
	for column in range(values.size()):
		var color := TEXT_COLOR
		if column == 4:
			color = WARN_COLOR if delta <= WARNING_DELTA else GOOD_COLOR if delta >= 0.10 else TEXT_COLOR
		UI_THEME.draw_label(self, Vector2(x, row_rect.position.y + 20), values[column], widths[column] - 8, 13, _accent_color(color), font_scale)
		x += widths[column]
	UI_THEME.draw_label(self, row_rect.position + Vector2(8, 36), str(summary.get("suggestion", "")), row_rect.size.x - 16, 11, _accent_color(WARN_COLOR if delta <= WARNING_DELTA else MUTED_TEXT_COLOR), font_scale)
	_draw_apply_button(row_rect, summary, index)

func _draw_apply_button(row_rect: Rect2, summary: Dictionary, index: int) -> void:
	var rect := _get_apply_rect(row_rect)
	var can_apply := bool(summary.get("can_apply_tuning", false))
	var color := BUTTON_COLOR.lightened(0.16) if apply_hover_index == index and can_apply else BUTTON_COLOR
	if not can_apply:
		color = Color(0.12, 0.14, 0.15, 0.92)
	var label := _text("预览", "Preview") if can_apply else _text("观察", "Watch")
	UI_THEME.draw_button(self, rect, label, color, BORDER_COLOR if can_apply else MUTED_TEXT_COLOR, TEXT_COLOR if can_apply else MUTED_TEXT_COLOR, font_scale, contrast_scale, colorblind_mode, 13, Vector2(6, 18))

func _draw_close_button(panel_rect: Rect2) -> void:
	var rect := _get_close_rect(panel_rect)
	UI_THEME.draw_button(self, rect, _text("关闭", "Close"), BUTTON_COLOR.lightened(0.12) if close_hovered else BUTTON_COLOR, BORDER_COLOR, TEXT_COLOR, font_scale, contrast_scale, colorblind_mode, 15, Vector2(8, 22))

func _draw_undo_button(panel_rect: Rect2) -> void:
	var rect := _get_undo_rect(panel_rect)
	var color := BUTTON_COLOR.lightened(0.16) if undo_hovered and undo_available else BUTTON_COLOR
	if not undo_available:
		color = Color(0.12, 0.14, 0.15, 0.92)
	UI_THEME.draw_button(self, rect, _text("撤销", "Undo"), color, BORDER_COLOR if undo_available else MUTED_TEXT_COLOR, TEXT_COLOR if undo_available else MUTED_TEXT_COLOR, font_scale, contrast_scale, colorblind_mode, 15, Vector2(8, 22))

func _draw_history(panel_rect: Rect2) -> void:
	var origin := _history_origin(panel_rect)
	UI_THEME.draw_label(self, origin, _text("最近调参历史", "Recent Tuning History"), 180, 15, _accent_color(BORDER_COLOR), font_scale)
	if history_records.is_empty():
		UI_THEME.draw_label(self, origin + Vector2(130, 0), _text("暂无历史", "No history yet"), 180, 13, _muted_color(), font_scale)
		return
	for index in range(mini(history_records.size(), 7)):
		_draw_history_row(Rect2(origin + Vector2(0, 22 + index * 34), Vector2(panel_rect.size.x - 48, 30)), history_records[index], index)

func _draw_config_page(panel_rect: Rect2) -> void:
	var origin := panel_rect.position + Vector2(24, 128)
	UI_THEME.draw_label(self, origin, _text("当前 JSON 覆盖配置", "Current JSON Overrides"), 220, 15, _accent_color(BORDER_COLOR), font_scale)
	UI_THEME.draw_label(self, origin + Vector2(230, 0), _text("来源：data/fishing_tuning_overrides.json", "Source: data/fishing_tuning_overrides.json"), 360, 13, _muted_color(), font_scale)
	if tuning_config_entries.is_empty():
		UI_THEME.draw_label(self, origin + Vector2(0, 44), _text("当前没有外置覆盖项，全部使用默认鱼表。", "No overrides; all fish use default tuning."), panel_rect.size.x - 48, 15, _muted_color(), font_scale)
		return
	for index in range(mini(tuning_config_entries.size(), 8)):
		_draw_config_row(Rect2(origin + Vector2(0, 28 + index * 34), Vector2(panel_rect.size.x - 48, 30)), tuning_config_entries[index], index)

func _draw_config_row(row_rect: Rect2, entry: Dictionary, index: int) -> void:
	UI_THEME.draw_list_row(self, row_rect, ROW_COLOR.lightened(0.03) if index % 2 == 0 else ROW_COLOR, Color(0.20, 0.34, 0.40), contrast_scale, colorblind_mode, 1.0)
	UI_THEME.draw_label(self, row_rect.position + Vector2(8, 19), "%s  `%s`" % [str(entry.get("fish_name", "")), str(entry.get("fish_id", ""))], 220, 12, TEXT_COLOR, font_scale)
	UI_THEME.draw_label(self, row_rect.position + Vector2(238, 19), str(entry.get("fields", "")), row_rect.size.x - 250, 12, _muted_color(), font_scale)

func _draw_history_row(row_rect: Rect2, record: Dictionary, index: int) -> void:
	UI_THEME.draw_list_row(self, row_rect, ROW_COLOR.lightened(0.02), Color(0.20, 0.34, 0.40), contrast_scale, colorblind_mode, 1.0)
	var title := "%s  %s" % [str(record.get("fish_name", "")), str(record.get("timestamp", ""))]
	UI_THEME.draw_label(self, row_rect.position + Vector2(8, 19), title, 260, 12, TEXT_COLOR, font_scale)
	UI_THEME.draw_label(self, row_rect.position + Vector2(274, 19), _history_change_summary(record), 180, 12, _muted_color(), font_scale)
	UI_THEME.draw_button(self, _get_history_before_rect(row_rect), _text("写入前", "Before"), BUTTON_COLOR.lightened(0.14) if history_before_hover_index == index else BUTTON_COLOR, BORDER_COLOR, TEXT_COLOR, font_scale, contrast_scale, colorblind_mode, 12, Vector2(5, 17))
	UI_THEME.draw_button(self, _get_history_after_rect(row_rect), _text("写入后", "After"), BUTTON_COLOR.lightened(0.14) if history_after_hover_index == index else BUTTON_COLOR, BORDER_COLOR, TEXT_COLOR, font_scale, contrast_scale, colorblind_mode, 12, Vector2(5, 17))

func _draw_history_detail_dialog(panel_rect: Rect2) -> void:
	if not history_detail_visible or history_detail_index < 0 or history_detail_index >= history_records.size():
		return
	draw_rect(panel_rect, Color(0.0, 0.0, 0.0, 0.36))
	var record := history_records[history_detail_index]
	var dialog_rect := _get_history_detail_rect(panel_rect)
	UI_THEME.draw_panel(self, dialog_rect, PANEL_COLOR.lightened(0.03), BORDER_COLOR, contrast_scale, colorblind_mode)
	UI_THEME.draw_label(self, dialog_rect.position + Vector2(22, 30), _text("调参历史详情", "Tuning History Detail"), 190, 22, _accent_color(BORDER_COLOR), font_scale)
	UI_THEME.draw_label(self, dialog_rect.position + Vector2(210, 29), "%s  %s" % [str(record.get("fish_name", "")), str(record.get("timestamp", ""))], dialog_rect.size.x - 300, 14, _muted_color(), font_scale)
	UI_THEME.draw_button(self, _get_history_detail_close_rect(dialog_rect), _text("关闭", "Close"), BUTTON_COLOR.lightened(0.12) if history_detail_close_hovered else BUTTON_COLOR, BORDER_COLOR, TEXT_COLOR, font_scale, contrast_scale, colorblind_mode, 13, Vector2(8, 19))
	_draw_history_detail_metrics(dialog_rect, record)
	_draw_history_detail_changes(dialog_rect, record)
	_draw_history_detail_curve(dialog_rect, record)

func _draw_history_detail_metrics(dialog_rect: Rect2, record: Dictionary) -> void:
	var origin := dialog_rect.position + Vector2(24, 62)
	var lines := [
		"ID: %s" % str(record.get("fish_id", "")),
		_text("样本: %d" % int(record.get("attempts", 0)), "Samples: %d" % int(record.get("attempts", 0))),
		"Real %.1f%% / Sim %.1f%% / Δ %+.1f%%" % [
			float(record.get("success_rate", 0.0)) * 100.0,
			float(record.get("sim_success_rate", 0.0)) * 100.0,
			float(record.get("success_delta", 0.0)) * 100.0,
		],
		"Perfect %.1f%%   G/Cast %.1f" % [float(record.get("perfect_rate", 0.0)) * 100.0, float(record.get("gold_per_attempt", 0.0))],
		_text("建议: %s" % str(record.get("suggestion", "")), "Suggestion: %s" % str(record.get("suggestion", ""))),
	]
	for index in range(lines.size()):
		UI_THEME.draw_label(self, origin + Vector2(0, index * 18), lines[index], dialog_rect.size.x - 48, 13, TEXT_COLOR if index < 4 else _muted_color(), font_scale)

func _draw_history_detail_changes(dialog_rect: Rect2, record: Dictionary) -> void:
	var origin := dialog_rect.position + Vector2(24, 172)
	UI_THEME.draw_label(self, origin, _text("字段变化", "Field Changes"), 120, 14, _accent_color(BORDER_COLOR), font_scale)
	var changes: Array = record.get("changes", [])
	if changes.is_empty():
		UI_THEME.draw_label(self, origin + Vector2(0, 24), _text("无字段差异", "No field changes"), 180, 13, _muted_color(), font_scale)
		return
	for index in range(mini(changes.size(), 6)):
		var change: Dictionary = changes[index]
		var text := "%s: %s -> %s" % [str(change.get("field", "")), str(change.get("before", "")), str(change.get("after", ""))]
		UI_THEME.draw_label(self, origin + Vector2(0, 24 + index * 18), text, 230, 13, TEXT_COLOR, font_scale)

func _draw_history_detail_curve(dialog_rect: Rect2, record: Dictionary) -> void:
	var chart_rect := Rect2(dialog_rect.position + Vector2(280, 168), Vector2(dialog_rect.size.x - 306, 126))
	UI_THEME.draw_label(self, chart_rect.position + Vector2(0, -10), _text("同鱼字段趋势", "Same Fish Trend"), chart_rect.size.x, 14, _accent_color(BORDER_COLOR), font_scale)
	draw_rect(chart_rect, Color(0.06, 0.075, 0.08, 0.95), true)
	draw_rect(chart_rect, _accent_color(Color(0.18, 0.34, 0.40)), false, 1.0)
	var fields := ["difficulty", "speed", "burst", "price"]
	var colors := [Color("ffb35c"), Color("6bd17a"), Color("ff6b5f"), Color("7db8d9")]
	for index in range(fields.size()):
		_draw_history_field_curve(chart_rect, str(record.get("fish_id", "")), fields[index], colors[index])
		UI_THEME.draw_label(self, chart_rect.position + Vector2(8 + index * 72, chart_rect.size.y + 18), fields[index], 66, 11, _accent_color(colors[index]), font_scale)

func _draw_history_field_curve(chart_rect: Rect2, fish_id: String, field: String, color: Color) -> void:
	var values := _history_field_values(fish_id, field)
	if values.is_empty():
		return
	var min_value := values[0]
	var max_value := values[0]
	for value in values:
		min_value = minf(min_value, value)
		max_value = maxf(max_value, value)
	var span := maxf(max_value - min_value, 0.01)
	var points: Array[Vector2] = []
	for index in range(values.size()):
		var x := chart_rect.position.x + 10.0 + (chart_rect.size.x - 20.0) * (float(index) / maxf(float(values.size() - 1), 1.0))
		var normalized := (values[index] - min_value) / span
		var y := chart_rect.position.y + chart_rect.size.y - 12.0 - normalized * (chart_rect.size.y - 24.0)
		points.append(Vector2(x, y))
	for index in range(points.size() - 1):
		draw_line(points[index], points[index + 1], _accent_color(color), 2.0)
	for point in points:
		draw_circle(point, 2.2, _accent_color(color))

func _draw_preview_dialog(panel_rect: Rect2) -> void:
	if not preview_visible:
		return
	draw_rect(panel_rect, Color(0.0, 0.0, 0.0, 0.34))
	var dialog_rect := _get_preview_rect(panel_rect)
	UI_THEME.draw_panel(self, dialog_rect, PANEL_COLOR.lightened(0.03), BORDER_COLOR, contrast_scale, colorblind_mode)
	UI_THEME.draw_label(self, dialog_rect.position + Vector2(22, 32), _text("确认写入调参", "Confirm Tuning Write"), dialog_rect.size.x - 44, 22, _accent_color(BORDER_COLOR), font_scale)
	UI_THEME.draw_label(self, dialog_rect.position + Vector2(22, 58), str(preview_summary.get("fish_name", "")), dialog_rect.size.x - 44, 15, _muted_color(), font_scale)
	var y := dialog_rect.position.y + 88.0
	if preview_lines.is_empty():
		UI_THEME.draw_label(self, Vector2(dialog_rect.position.x + 22, y), _text("没有可写入的差异。", "No changes to write."), dialog_rect.size.x - 44, 15, _muted_color(), font_scale)
	else:
		for index in range(mini(preview_lines.size(), 7)):
			UI_THEME.draw_label(self, Vector2(dialog_rect.position.x + 22, y + index * 20), preview_lines[index], dialog_rect.size.x - 44, 14, TEXT_COLOR, font_scale)
	UI_THEME.draw_label(self, dialog_rect.position + Vector2(22, dialog_rect.size.y - 72), _text("确认后会写入 JSON，并保留一次撤销。", "Confirm writes JSON and keeps one undo."), dialog_rect.size.x - 44, 13, _muted_color(), font_scale)
	UI_THEME.draw_button(self, _get_preview_cancel_rect(dialog_rect), _text("取消", "Cancel"), BUTTON_COLOR.lightened(0.12) if preview_cancel_hovered else BUTTON_COLOR, BORDER_COLOR, TEXT_COLOR, font_scale, contrast_scale, colorblind_mode, 14, Vector2(8, 20))
	UI_THEME.draw_button(self, _get_preview_confirm_rect(dialog_rect), _text("确认写入", "Write"), BUTTON_COLOR.lightened(0.16) if preview_confirm_hovered else BUTTON_COLOR, BORDER_COLOR, TEXT_COLOR, font_scale, contrast_scale, colorblind_mode, 14, Vector2(8, 20))

func _gui_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouseMotion:
		var mouse_position := (event as InputEventMouseMotion).position
		if preview_visible:
			_update_preview_hover(mouse_position)
			accept_event()
			return
		if history_detail_visible:
			_update_history_detail_hover(mouse_position)
			accept_event()
			return
		var hovered := _get_close_rect(_get_panel_rect()).has_point(mouse_position)
		var next_tab_hover := _tab_id_at(mouse_position)
		var next_undo_hovered := undo_available and _get_undo_rect(_get_panel_rect()).has_point(mouse_position)
		var next_apply_hover := _apply_button_index_at(mouse_position) if active_tab == "playtest" else -1
		var next_history_before := _history_button_index_at(mouse_position, "before") if active_tab == "history" else -1
		var next_history_after := _history_button_index_at(mouse_position, "after") if active_tab == "history" else -1
		if hovered != close_hovered:
			close_hovered = hovered
			queue_redraw()
		if next_tab_hover != tab_hover_id:
			tab_hover_id = next_tab_hover
			queue_redraw()
		if next_undo_hovered != undo_hovered:
			undo_hovered = next_undo_hovered
			queue_redraw()
		if next_apply_hover != apply_hover_index:
			apply_hover_index = next_apply_hover
			queue_redraw()
		if next_history_before != history_before_hover_index or next_history_after != history_after_hover_index:
			history_before_hover_index = next_history_before
			history_after_hover_index = next_history_after
			queue_redraw()
		accept_event()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var mouse_position := (event as InputEventMouseButton).position
		if preview_visible:
			_handle_preview_click(mouse_position)
			accept_event()
			return
		if history_detail_visible:
			_handle_history_detail_click(mouse_position)
			accept_event()
			return
		if _get_close_rect(_get_panel_rect()).has_point(mouse_position):
			close_requested.emit()
		elif undo_available and _get_undo_rect(_get_panel_rect()).has_point(mouse_position):
			tuning_undo_requested.emit()
		else:
			var clicked_tab := _tab_id_at(mouse_position)
			if not clicked_tab.is_empty():
				active_tab = clicked_tab
				preview_visible = false
				history_detail_visible = false
				queue_redraw()
				return
			if active_tab == "playtest":
				var apply_index := _apply_button_index_at(mouse_position)
				if apply_index >= 0 and apply_index < summaries.size():
					tuning_preview_requested.emit(summaries[apply_index].duplicate(true))
			elif active_tab == "history":
				var before_index := _history_button_index_at(mouse_position, "before")
				if before_index >= 0 and before_index < history_records.size():
					tuning_history_restore_requested.emit(history_records[before_index].duplicate(true), "before")
				var after_index := _history_button_index_at(mouse_position, "after")
				if after_index >= 0 and after_index < history_records.size():
					tuning_history_restore_requested.emit(history_records[after_index].duplicate(true), "after")
				var detail_index := _history_row_index_at(mouse_position)
				if detail_index >= 0:
					history_detail_index = detail_index
					history_detail_visible = true
					queue_redraw()
		accept_event()

func _get_panel_rect() -> Rect2:
	var viewport_size := get_viewport_rect().size
	return Rect2((viewport_size - PANEL_SIZE) * 0.5, PANEL_SIZE)

func _get_close_rect(panel_rect: Rect2) -> Rect2:
	return Rect2(panel_rect.position + Vector2(panel_rect.size.x - 102, 20), Vector2(76, 30))

func _get_undo_rect(panel_rect: Rect2) -> Rect2:
	return Rect2(panel_rect.position + Vector2(panel_rect.size.x - 190, 20), Vector2(76, 30))

func _get_apply_rect(row_rect: Rect2) -> Rect2:
	return Rect2(row_rect.position + Vector2(row_rect.size.x - 70, 8), Vector2(58, 24))

func _apply_button_index_at(mouse_position: Vector2) -> int:
	var panel_rect := _get_panel_rect()
	var origin := panel_rect.position + Vector2(24, 128)
	for index in range(mini(summaries.size(), 6)):
		var row_rect := Rect2(origin + Vector2(0, 34 + index * 46), Vector2(panel_rect.size.x - 48, 40))
		if bool(summaries[index].get("can_apply_tuning", false)) and _get_apply_rect(row_rect).has_point(mouse_position):
			return index
	return -1

func _get_history_before_rect(row_rect: Rect2) -> Rect2:
	return Rect2(row_rect.position + Vector2(row_rect.size.x - 136, 5), Vector2(60, 20))

func _get_history_after_rect(row_rect: Rect2) -> Rect2:
	return Rect2(row_rect.position + Vector2(row_rect.size.x - 68, 5), Vector2(56, 20))

func _history_button_index_at(mouse_position: Vector2, mode: String) -> int:
	var panel_rect := _get_panel_rect()
	var origin := _history_origin(panel_rect)
	for index in range(mini(history_records.size(), 7)):
		var row_rect := Rect2(origin + Vector2(0, 22 + index * 34), Vector2(panel_rect.size.x - 48, 30))
		var rect := _get_history_before_rect(row_rect) if mode == "before" else _get_history_after_rect(row_rect)
		if rect.has_point(mouse_position):
			return index
	return -1

func _history_row_index_at(mouse_position: Vector2) -> int:
	var panel_rect := _get_panel_rect()
	var origin := _history_origin(panel_rect)
	for index in range(mini(history_records.size(), 7)):
		var row_rect := Rect2(origin + Vector2(0, 22 + index * 34), Vector2(panel_rect.size.x - 48, 30))
		if row_rect.has_point(mouse_position) and not _get_history_before_rect(row_rect).has_point(mouse_position) and not _get_history_after_rect(row_rect).has_point(mouse_position):
			return index
	return -1

func _history_origin(panel_rect: Rect2) -> Vector2:
	return panel_rect.position + Vector2(24, 128)

func _tab_id_at(mouse_position: Vector2) -> String:
	var origin := _get_panel_rect().position + Vector2(24, 88)
	for index in range(TAB_IDS.size()):
		var tab_id := str(TAB_IDS[index])
		var rect := Rect2(origin + Vector2(index * 106, 0), Vector2(96, 28))
		if rect.has_point(mouse_position):
			return tab_id
	return ""

func _history_change_summary(record: Dictionary) -> String:
	var changes: Array = record.get("changes", [])
	if changes.is_empty():
		return _text("无字段差异", "No changes")
	var parts: Array[String] = []
	for index in range(mini(changes.size(), 2)):
		var change: Dictionary = changes[index]
		parts.append("%s %s>%s" % [str(change.get("field", "")), str(change.get("before", "")), str(change.get("after", ""))])
	if changes.size() > 2:
		parts.append("+%d" % (changes.size() - 2))
	return ", ".join(parts)

func _get_preview_rect(panel_rect: Rect2) -> Rect2:
	return Rect2(panel_rect.position + Vector2(86, 92), Vector2(panel_rect.size.x - 172, 272))

func _get_history_detail_rect(panel_rect: Rect2) -> Rect2:
	return Rect2(panel_rect.position + Vector2(62, 78), Vector2(panel_rect.size.x - 124, 330))

func _get_history_detail_close_rect(dialog_rect: Rect2) -> Rect2:
	return Rect2(dialog_rect.position + Vector2(dialog_rect.size.x - 92, 18), Vector2(68, 26))

func _get_preview_confirm_rect(dialog_rect: Rect2) -> Rect2:
	return Rect2(dialog_rect.position + Vector2(dialog_rect.size.x - 130, dialog_rect.size.y - 44), Vector2(104, 28))

func _get_preview_cancel_rect(dialog_rect: Rect2) -> Rect2:
	return Rect2(dialog_rect.position + Vector2(dialog_rect.size.x - 244, dialog_rect.size.y - 44), Vector2(96, 28))

func _update_preview_hover(mouse_position: Vector2) -> void:
	var dialog_rect := _get_preview_rect(_get_panel_rect())
	var next_confirm := _get_preview_confirm_rect(dialog_rect).has_point(mouse_position)
	var next_cancel := _get_preview_cancel_rect(dialog_rect).has_point(mouse_position)
	if next_confirm != preview_confirm_hovered or next_cancel != preview_cancel_hovered:
		preview_confirm_hovered = next_confirm
		preview_cancel_hovered = next_cancel
		queue_redraw()

func _handle_preview_click(mouse_position: Vector2) -> void:
	var dialog_rect := _get_preview_rect(_get_panel_rect())
	if _get_preview_confirm_rect(dialog_rect).has_point(mouse_position):
		preview_visible = false
		tuning_apply_requested.emit(preview_summary.duplicate(true))
	elif _get_preview_cancel_rect(dialog_rect).has_point(mouse_position):
		preview_visible = false
	queue_redraw()

func _update_history_detail_hover(mouse_position: Vector2) -> void:
	var dialog_rect := _get_history_detail_rect(_get_panel_rect())
	var next_hover := _get_history_detail_close_rect(dialog_rect).has_point(mouse_position)
	if next_hover != history_detail_close_hovered:
		history_detail_close_hovered = next_hover
		queue_redraw()

func _handle_history_detail_click(mouse_position: Vector2) -> void:
	var dialog_rect := _get_history_detail_rect(_get_panel_rect())
	if _get_history_detail_close_rect(dialog_rect).has_point(mouse_position):
		history_detail_visible = false
		history_detail_index = -1
		history_detail_close_hovered = false
	queue_redraw()

func _history_field_values(fish_id: String, field: String) -> Array[float]:
	var values: Array[float] = []
	for reverse_index in range(history_records.size() - 1, -1, -1):
		var record := history_records[reverse_index]
		if str(record.get("fish_id", "")) != fish_id:
			continue
		var config_after: Dictionary = record.get("config_after", {})
		if not config_after.has(fish_id):
			continue
		var fish_config: Dictionary = config_after.get(fish_id, {})
		if fish_config.has(field):
			values.append(float(fish_config.get(field, 0.0)))
	if values.size() == 1:
		values.append(values[0])
	return values

func _summary_text() -> String:
	return _text("样本 %d 条  来源：%s  红色表示实测成功率比模拟低 20%% 以上" % [sample_count, source_path], "Samples %d  Source: %s  Red means real success is 20%%+ below simulation" % [sample_count, source_path])

func _tab_summary_text() -> String:
	match active_tab:
		"history":
			return _text("查看最近调参、打开详情和回滚到写入前/写入后配置", "Review tuning history, details, and restore before/after configs")
		"config":
			return _text("查看当前 JSON 覆盖项，确认哪些鱼正在使用外置参数", "Inspect current JSON overrides and active external tuning")
		_:
			return _summary_text()

func _tab_label(tab_id: String) -> String:
	match tab_id:
		"history":
			return _text("历史", "History")
		"config":
			return _text("配置", "Config")
		_:
			return _text("实测", "Playtest")

func _text(zh: String, en: String) -> String:
	return zh if language == "zh" else en

func _accent_color(color: Color) -> Color:
	return UI_THEME.assist_color(color, contrast_scale, colorblind_mode)

func _muted_color() -> Color:
	return UI_THEME.contrast_color(MUTED_TEXT_COLOR, contrast_scale)
