class_name FishTrophyPanel
extends Control

const UI_THEME := preload("res://scripts/ui/ui_theme.gd")

signal close_requested

const PANEL_SIZE := Vector2(700, 540)
const OVERLAY_COLOR := Color(0.0, 0.0, 0.0, 0.34)
const PANEL_COLOR := Color(0.07, 0.08, 0.08, 0.96)
const BORDER_COLOR := Color("d3b780")
const TEXT_COLOR := Color.WHITE
const MUTED_TEXT_COLOR := Color(0.78, 0.80, 0.75, 1.0)
const CARD_COLOR := Color(0.12, 0.13, 0.11, 0.94)
const LOCKED_CARD_COLOR := Color(0.08, 0.09, 0.09, 0.94)
const LEGEND_COLOR := Color("ffd76a")
const AQUATIC_COLOR := Color("76d6ff")
const WATER_COLOR := Color("244f68")
const BUTTON_COLOR := Color("5d3b22")

var language := "zh"
var entries: Array[Dictionary] = []
var summary := {}
var close_hovered := false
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

func set_trophy_data(next_entries: Array, next_summary := {}) -> void:
	entries.clear()
	for raw_entry in next_entries:
		if typeof(raw_entry) == TYPE_DICTIONARY:
			entries.append((raw_entry as Dictionary).duplicate(true))
	summary = next_summary.duplicate(true) if typeof(next_summary) == TYPE_DICTIONARY else {}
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
	UI_THEME.draw_label(self, panel_rect.position + Vector2(24, 38), _text("水产展示架", "Aquatic Display Shelf"), 320, 26, _accent_color(LEGEND_COLOR), font_scale)
	UI_THEME.draw_label(self, panel_rect.position + Vector2(24, 64), _summary_text(), 500, 15, _muted_color(), font_scale)
	_draw_close_button(panel_rect)
	_draw_cards(panel_rect)

func _draw_cards(panel_rect: Rect2) -> void:
	var card_size := Vector2(154, 142)
	var legendary_entries := _entries_for_section("legendary")
	var aquatic_entries := _entries_for_section("aquatic")
	UI_THEME.draw_label(self, panel_rect.position + Vector2(24, 96), _text("传说鱼", "Legendary Fish"), 180, 15, _accent_color(LEGEND_COLOR), font_scale)
	var legendary_start := panel_rect.position + Vector2(24, 114)
	for index in range(mini(legendary_entries.size(), 4)):
		_draw_trophy_card(Rect2(legendary_start + Vector2(index * 164, 0), card_size), legendary_entries[index])
	UI_THEME.draw_label(self, panel_rect.position + Vector2(24, 284), _text("蟹笼水产", "Crab Pot Aquatics"), 180, 15, _accent_color(AQUATIC_COLOR), font_scale)
	var aquatic_start := panel_rect.position + Vector2(24, 302)
	for index in range(mini(aquatic_entries.size(), 4)):
		_draw_trophy_card(Rect2(aquatic_start + Vector2(index * 164, 0), card_size), aquatic_entries[index])

func _draw_trophy_card(rect: Rect2, entry: Dictionary) -> void:
	var caught := bool(entry.get("caught", false))
	var section := str(entry.get("section", "legendary"))
	var accent := LEGEND_COLOR if section == "legendary" else AQUATIC_COLOR
	UI_THEME.draw_list_row(self, rect, CARD_COLOR if caught else LOCKED_CARD_COLOR, accent if caught else BORDER_COLOR, contrast_scale, colorblind_mode, 1.2)
	_draw_display_icon(Rect2(rect.position + Vector2(16, 18), Vector2(122, 54)), caught, section)
	var name := str(entry.get("name", "???")) if caught else _text("未发现", "Not Found")
	UI_THEME.draw_label(self, rect.position + Vector2(14, 80), name, 126, 16, _accent_color(accent if caught else MUTED_TEXT_COLOR), font_scale)
	UI_THEME.draw_badge(self, Rect2(rect.position + Vector2(14, 98), Vector2(72, 20)), _entry_badge_text(entry), accent if caught else MUTED_TEXT_COLOR, font_scale, contrast_scale, colorblind_mode, 10)
	if caught:
		if section == "aquatic":
			UI_THEME.draw_label(self, rect.position + Vector2(14, 122), _text("收获 x%d" % int(entry.get("count", 0)), "Harvested x%d" % int(entry.get("count", 0))), 74, 12, TEXT_COLOR, font_scale)
			UI_THEME.draw_label(self, rect.position + Vector2(88, 122), str(entry.get("location", "")), 54, 12, _muted_color(), font_scale)
		else:
			UI_THEME.draw_label(self, rect.position + Vector2(14, 122), "%dcm" % int(entry.get("max_size", 0)), 42, 12, TEXT_COLOR, font_scale)
			UI_THEME.draw_label(self, rect.position + Vector2(58, 122), str(entry.get("best_quality", "")), 44, 12, _muted_color(), font_scale)
			UI_THEME.draw_label(self, rect.position + Vector2(104, 122), str(entry.get("first_caught_date", "")), 38, 12, _muted_color(), font_scale)
	else:
		UI_THEME.draw_label(self, rect.position + Vector2(14, 122), str(entry.get("hint", "")), 126, 12, _muted_color(), font_scale)

func _draw_display_icon(rect: Rect2, caught: bool, section: String) -> void:
	var accent := LEGEND_COLOR if section == "legendary" else AQUATIC_COLOR
	draw_rect(rect, WATER_COLOR if caught else Color(0.16, 0.17, 0.17, 1.0))
	draw_rect(rect, _accent_color(accent if caught else MUTED_TEXT_COLOR), false, 1.0)
	if section == "aquatic":
		_draw_aquatic_icon(rect, caught)
	else:
		_draw_fish_icon(rect, caught)
	if caught:
		for index in range(3):
			var sparkle := rect.position + Vector2(12 + index * 34, 12 + (index % 2) * 28)
			draw_line(sparkle + Vector2(-3, 0), sparkle + Vector2(3, 0), _accent_color(accent), 1.0)
			draw_line(sparkle + Vector2(0, -3), sparkle + Vector2(0, 3), _accent_color(accent), 1.0)

func _draw_fish_icon(rect: Rect2, caught: bool) -> void:
	var center := rect.position + rect.size * 0.5
	var body_color := _accent_color(Color("f2bd55") if caught else Color(0.30, 0.32, 0.32, 1.0))
	var body := PackedVector2Array([
		center + Vector2(-24, 0),
		center + Vector2(-8, -13),
		center + Vector2(24, -10),
		center + Vector2(34, 0),
		center + Vector2(24, 10),
		center + Vector2(-8, 13),
	])
	var tail := PackedVector2Array([
		center + Vector2(-24, 0),
		center + Vector2(-40, -12),
		center + Vector2(-36, 0),
		center + Vector2(-40, 12),
	])
	draw_colored_polygon(tail, body_color.darkened(0.2))
	draw_colored_polygon(body, body_color)
	if caught:
		draw_circle(center + Vector2(22, -3), 2.2, Color(0.05, 0.05, 0.04))

func _draw_aquatic_icon(rect: Rect2, caught: bool) -> void:
	var center := rect.position + rect.size * 0.5
	var body_color := _accent_color(Color("db8f62") if caught else Color(0.30, 0.32, 0.32, 1.0))
	draw_circle(center, 14, body_color)
	draw_circle(center + Vector2(-6, -6), 3, Color(0.05, 0.05, 0.04) if caught else Color(0.18, 0.18, 0.18))
	draw_circle(center + Vector2(6, -6), 3, Color(0.05, 0.05, 0.04) if caught else Color(0.18, 0.18, 0.18))
	for side in [-1, 1]:
		for index in range(3):
			var y := -5 + index * 6
			draw_line(center + Vector2(side * 10, y), center + Vector2(side * (28 + index * 2), y - 6), body_color, 2.0)

func _draw_close_button(panel_rect: Rect2) -> void:
	var rect := _get_close_rect(panel_rect)
	UI_THEME.draw_button(self, rect, _text("关闭", "Close"), BUTTON_COLOR.lightened(0.12) if close_hovered else BUTTON_COLOR, BORDER_COLOR, TEXT_COLOR, font_scale, contrast_scale, colorblind_mode, 15, Vector2(8, 22))

func _gui_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouseMotion:
		var mouse_event := event as InputEventMouseMotion
		var hovered := _get_close_rect(_get_panel_rect()).has_point(mouse_event.position)
		if hovered != close_hovered:
			close_hovered = hovered
			queue_redraw()
		accept_event()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if _get_close_rect(_get_panel_rect()).has_point((event as InputEventMouseButton).position):
			close_requested.emit()
		accept_event()

func _get_panel_rect() -> Rect2:
	var viewport_size := get_viewport_rect().size
	return Rect2((viewport_size - PANEL_SIZE) * 0.5, PANEL_SIZE)

func _get_close_rect(panel_rect: Rect2) -> Rect2:
	return Rect2(panel_rect.position + Vector2(panel_rect.size.x - 102, 20), Vector2(76, 30))

func _summary_text() -> String:
	var caught := int(summary.get("caught", 0))
	var total := maxi(int(summary.get("total", entries.size())), 1)
	var legendary := int(summary.get("legendary", caught))
	var legendary_total := int(summary.get("legendary_total", total))
	var aquatic := int(summary.get("aquatic", 0))
	var aquatic_total := int(summary.get("aquatic_total", 0))
	var title := str(summary.get("display_title", _text("小型水产架", "Small Display Shelf")))
	var next := str(summary.get("next_reward", ""))
	var base := _text("%s  收藏 %d/%d。传说鱼 %d/%d，蟹笼水产 %d/%d。" % [title, caught, total, legendary, legendary_total, aquatic, aquatic_total], "%s  Collection %d/%d. Legends %d/%d, crab pot aquatics %d/%d." % [title, caught, total, legendary, legendary_total, aquatic, aquatic_total])
	return base if next.is_empty() else "%s  %s" % [base, next]

func _entries_for_section(section: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for entry in entries:
		if str(entry.get("section", "legendary")) == section:
			result.append(entry)
	return result

func _entry_badge_text(entry: Dictionary) -> String:
	if str(entry.get("section", "legendary")) == "aquatic":
		return _text("水产", "Aquatic")
	return _text("传说", "Legend")

func _text(zh: String, en: String) -> String:
	return zh if language == "zh" else en

func _accent_color(color: Color) -> Color:
	return UI_THEME.assist_color(color, contrast_scale, colorblind_mode)

func _muted_color() -> Color:
	return UI_THEME.contrast_color(MUTED_TEXT_COLOR, contrast_scale)
