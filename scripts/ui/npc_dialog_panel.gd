class_name NpcDialogPanel
extends Control

const UI_THEME := preload("res://scripts/ui/ui_theme.gd")

# NPC 对话面板只负责显示文本和按钮意图，好感与背包变化由 FarmScene 处理。
signal close_requested
signal gift_requested
signal gift_selected(item_id: String)
signal shop_requested
signal quest_requested

const PANEL_SIZE := Vector2(600, 330)
const PANEL_COLOR := Color(0.08, 0.09, 0.08, 0.95)
const OVERLAY_COLOR := Color(0.0, 0.0, 0.0, 0.30)
const BORDER_COLOR := Color("d3b780")
const OUTLINE_COLOR := Color("262626")
const TEXT_COLOR := Color.WHITE
const MUTED_TEXT_COLOR := Color(0.82, 0.84, 0.78, 1.0)
const BUTTON_COLOR := Color("5d3b22")
const BUTTON_HOVER_COLOR := Color("7a4c27")
const DISABLED_COLOR := Color(0.25, 0.25, 0.23, 0.9)

var language := "zh"
var npc_id := "mira"
var portrait_emotion := "neutral"
var portrait_event := ""
var season_index := 0
var festival_outfit := false
var npc_name := ""
var dialogue := ""
var intel_cards: Array[Dictionary] = []
var schedule := ""
var friendship := 0
var friendship_level := ""
var gift_item_name := ""
var gift_options: Array[Dictionary] = []
var quest_title := ""
var quest_description := ""
var quest_progress := ""
var quest_reward := ""
var quest_button_label := ""
var can_complete_quest := false
var shop_button_label := ""
var hovered_button := ""
var gift_picker_open := false
var hovered_gift_index := -1
var font_scale := 1.0
var contrast_scale := 1.0
var colorblind_mode := 0
var portrait_preview_mode := false

func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	queue_redraw()

func set_language(next_language: String) -> void:
	language = next_language
	queue_redraw()

func set_accessibility_preferences(next_font_scale: float, next_contrast_scale := 1.0, next_colorblind_mode := 0) -> void:
	font_scale = clampf(next_font_scale, 0.85, 1.25)
	contrast_scale = clampf(next_contrast_scale, 1.0, 1.5)
	colorblind_mode = clampi(next_colorblind_mode, 0, 2)
	queue_redraw()

func set_dialog_data(data: Dictionary) -> void:
	npc_id = str(data.get("npc_id", npc_id))
	portrait_emotion = str(data.get("portrait_emotion", portrait_emotion))
	portrait_event = str(data.get("portrait_event", ""))
	season_index = int(data.get("season_index", season_index))
	festival_outfit = bool(data.get("festival_outfit", festival_outfit))
	npc_name = str(data.get("name", npc_name))
	dialogue = str(data.get("dialogue", dialogue))
	intel_cards.clear()
	for raw_card in data.get("intel_cards", []):
		if typeof(raw_card) == TYPE_DICTIONARY:
			intel_cards.append(raw_card)
	schedule = str(data.get("schedule", schedule))
	friendship = int(data.get("friendship", friendship))
	friendship_level = str(data.get("friendship_level", friendship_level))
	gift_item_name = str(data.get("gift_item_name", ""))
	gift_options.clear()
	for raw_option in data.get("gift_options", []):
		if typeof(raw_option) == TYPE_DICTIONARY:
			gift_options.append(raw_option)
	quest_title = str(data.get("quest_title", ""))
	quest_description = str(data.get("quest_description", ""))
	quest_progress = str(data.get("quest_progress", ""))
	quest_reward = str(data.get("quest_reward", ""))
	quest_button_label = str(data.get("quest_button_label", ""))
	can_complete_quest = bool(data.get("can_complete_quest", false))
	shop_button_label = str(data.get("shop_button_label", _text("打开商店", "Open Shop")))
	queue_redraw()

func open_panel() -> void:
	visible = true
	hovered_button = ""
	gift_picker_open = false
	hovered_gift_index = -1
	queue_redraw()

func close_panel() -> void:
	visible = false
	hovered_button = ""
	gift_picker_open = false
	hovered_gift_index = -1
	queue_redraw()

func _draw() -> void:
	if not visible:
		return

	if portrait_preview_mode:
		_draw_portrait(Rect2(Vector2.ZERO, Vector2(76, 76)))
		draw_string(ThemeDB.fallback_font, Vector2(0, 98), npc_name, HORIZONTAL_ALIGNMENT_CENTER, 76, 14, BORDER_COLOR)
		draw_string(ThemeDB.fallback_font, Vector2(0, 116), portrait_event if not portrait_event.is_empty() else _normalized_portrait_emotion(), HORIZONTAL_ALIGNMENT_CENTER, 76, 11, MUTED_TEXT_COLOR)
		return

	draw_rect(Rect2(Vector2.ZERO, get_viewport_rect().size), OVERLAY_COLOR)
	var panel_rect := _get_panel_rect()
	draw_rect(panel_rect, PANEL_COLOR)
	draw_rect(panel_rect, BORDER_COLOR, false, 3.0)
	_draw_portrait(Rect2(panel_rect.position + Vector2(24, 32), Vector2(76, 76)))
	draw_string(ThemeDB.fallback_font, panel_rect.position + Vector2(116, 38), npc_name, HORIZONTAL_ALIGNMENT_LEFT, 220, 28, BORDER_COLOR)
	draw_string(ThemeDB.fallback_font, panel_rect.position + Vector2(360, 34), _text("好感 %d" % friendship, "Friendship %d" % friendship), HORIZONTAL_ALIGNMENT_RIGHT, 160, 18, Color("f1d86a"))
	draw_string(ThemeDB.fallback_font, panel_rect.position + Vector2(360, 55), _text("等级：%s" % friendship_level, "Level: %s" % friendship_level), HORIZONTAL_ALIGNMENT_RIGHT, 160, 14, Color("f1d86a"))
	draw_string(ThemeDB.fallback_font, panel_rect.position + Vector2(116, 70), schedule, HORIZONTAL_ALIGNMENT_LEFT, 392, 15, MUTED_TEXT_COLOR)
	var dialogue_lines := 1 if not intel_cards.is_empty() else 4
	draw_multiline_string(ThemeDB.fallback_font, panel_rect.position + Vector2(116, 104), dialogue, HORIZONTAL_ALIGNMENT_LEFT, 408, 20, dialogue_lines, TEXT_COLOR)
	_draw_intel_cards(panel_rect)
	_draw_quest(panel_rect)
	_draw_buttons(panel_rect)
	if gift_picker_open:
		_draw_gift_picker(panel_rect)

func _draw_portrait(rect: Rect2) -> void:
	var style := _portrait_style()
	var frame_color := _accent_color(BORDER_COLOR)
	draw_rect(rect, Color(0.045, 0.038, 0.030, 0.98))
	draw_rect(Rect2(rect.position + Vector2(3, 3), rect.size - Vector2(6, 6)), Color(0.13, 0.10, 0.075, 0.96))
	draw_rect(Rect2(rect.position + Vector2(7, rect.size.y - 18), Vector2(rect.size.x - 14, 10)), Color(0.055, 0.065, 0.060, 0.85))
	draw_rect(rect, frame_color, false, 2.0)
	draw_rect(Rect2(rect.position + Vector2(4, 4), rect.size - Vector2(8, 8)), Color(0.28, 0.22, 0.14, 0.55), false, 1.0)
	draw_rect(Rect2(rect.position + Vector2(0, 0), Vector2(7, 7)), frame_color)
	draw_rect(Rect2(rect.position + Vector2(rect.size.x - 7, 0), Vector2(7, 7)), frame_color)
	var center := rect.position + rect.size * 0.5
	var body_color: Color = style.get("body", Color("b85c6a"))
	var accent_color: Color = style.get("accent", Color("f1d86a"))
	var hair_color: Color = style.get("hair", Color("4b2f24"))
	var skin_color: Color = style.get("skin", Color("e6b07a"))
	_draw_portrait_event_backdrop(rect, accent_color)
	_draw_portrait_back_silhouette(center, hair_color, body_color)
	_draw_portrait_shoulders(center, body_color, accent_color, skin_color)
	draw_circle(center + Vector2(0, 0), 22.0, OUTLINE_COLOR)
	draw_circle(center + Vector2(0, 0), 19.5, skin_color)
	_draw_portrait_hair(center, hair_color, accent_color)
	_draw_portrait_face(center)
	_draw_portrait_event_decor(center, accent_color)
	_draw_portrait_identity_prop(center, accent_color)
	_draw_portrait_event_prop(center, accent_color)

func _draw_portrait_shoulders(center: Vector2, body_color: Color, accent_color: Color, skin_color: Color) -> void:
	var shoulder_width := 44.0
	var shoulder_top := center.y + 21.0
	match npc_id:
		"toma":
			shoulder_width = 49.0
		"finn":
			shoulder_width = 40.0
		"orin":
			shoulder_width = 45.0
		"mira":
			shoulder_width = 43.0
		"lina":
			shoulder_width = 41.0
	draw_rect(Rect2(Vector2(center.x - shoulder_width * 0.5 - 3, shoulder_top - 1), Vector2(shoulder_width + 6, 22)), OUTLINE_COLOR)
	draw_rect(Rect2(Vector2(center.x - shoulder_width * 0.5, shoulder_top), Vector2(shoulder_width, 20)), body_color)
	draw_rect(Rect2(Vector2(center.x - shoulder_width * 0.5, shoulder_top), Vector2(shoulder_width, 4)), _shade(body_color, 1.12))
	draw_rect(Rect2(Vector2(center.x - shoulder_width * 0.5, shoulder_top + 16), Vector2(shoulder_width, 4)), _shade(body_color, 0.72))
	draw_rect(Rect2(center + Vector2(-9, 20), Vector2(18, 7)), OUTLINE_COLOR)
	draw_rect(Rect2(center + Vector2(-7, 21), Vector2(14, 5)), skin_color)
	match npc_id:
		"mira":
			draw_rect(Rect2(center + Vector2(-17, 26), Vector2(34, 4)), accent_color)
			draw_rect(Rect2(center + Vector2(-2, 30), Vector2(4, 10)), Color("f1d86a"))
			draw_circle(center + Vector2(15, 32), 2.3, accent_color)
			draw_rect(Rect2(center + Vector2(-15, 31), Vector2(4, 9)), Color("f7d789"))
			draw_rect(Rect2(center + Vector2(11, 31), Vector2(4, 9)), Color("f7d789"))
		"toma":
			draw_rect(Rect2(center + Vector2(-20, 27), Vector2(40, 5)), accent_color)
			draw_rect(Rect2(center + Vector2(-12, 35), Vector2(24, 3)), Color("8b7b67"))
			draw_rect(Rect2(center + Vector2(-24, 25), Vector2(6, 9)), _shade(body_color, 0.70))
			draw_rect(Rect2(center + Vector2(18, 25), Vector2(6, 9)), _shade(body_color, 0.70))
		"lina":
			draw_rect(Rect2(center + Vector2(-15, 27), Vector2(30, 4)), accent_color)
			draw_line(center + Vector2(-7, 32), center + Vector2(7, 39), Color("f0d88a"), 1.4)
			draw_circle(center + Vector2(13, 31), 1.8, Color("9ed36a"))
		"orin":
			draw_rect(Rect2(center + Vector2(-13, 26), Vector2(26, 5)), accent_color)
			draw_line(center + Vector2(0, 23), center + Vector2(0, 41), _shade(body_color, 0.55), 1.3)
			draw_rect(Rect2(center + Vector2(-20, 25), Vector2(40, 17)), Color(body_color.r * 0.78, body_color.g * 0.78, body_color.b * 0.78, 1.0), false, 1.5)
		"finn":
			draw_rect(Rect2(center + Vector2(-14, 28), Vector2(28, 4)), accent_color)
			draw_line(center + Vector2(-9, 26), center + Vector2(7, 40), Color("7fd0d8"), 1.5)
			draw_rect(Rect2(center + Vector2(-12, 35), Vector2(24, 3)), Color("24465a"))
		_:
			draw_rect(Rect2(center + Vector2(-12, 27), Vector2(24, 4)), accent_color)
	if season_index == 3:
		var winter_trim := _winter_trim_color()
		draw_rect(Rect2(center + Vector2(-20, 23), Vector2(40, 6)), winter_trim)
		draw_rect(Rect2(center + Vector2(-19, 29), Vector2(7, 11)), winter_trim)
		draw_rect(Rect2(center + Vector2(12, 29), Vector2(7, 11)), winter_trim)
		draw_rect(Rect2(center + Vector2(-3, 27), Vector2(6, 14)), winter_trim)
		draw_rect(Rect2(center + Vector2(-19, 25), Vector2(38, 2)), Color("b8d4df"))
		match npc_id:
			"mira":
				draw_rect(Rect2(center + Vector2(-18, 28), Vector2(36, 4)), Color("d86b8c"))
			"toma":
				draw_rect(Rect2(center + Vector2(-25, 35), Vector2(7, 5)), winter_trim)
				draw_rect(Rect2(center + Vector2(18, 35), Vector2(7, 5)), winter_trim)
			"lina":
				draw_line(center + Vector2(-16, 27), center + Vector2(13, 39), Color("9ed36a"), 2.0)
			"orin":
				draw_rect(Rect2(center + Vector2(12, 27), Vector2(7, 14)), Color("b8d4df"))
			"finn":
				draw_rect(Rect2(center + Vector2(-16, 33), Vector2(32, 4)), Color("7fd0d8"))
	elif season_index == 2:
		draw_circle(center + Vector2(-15, 29), 2.0, Color("d98a3a"))
	elif season_index == 0:
		draw_circle(center + Vector2(16, 29), 1.8, Color("f4a3b7"))
	if festival_outfit or portrait_emotion == "festival":
		draw_circle(center + Vector2(0, 29), 3.0, Color("ffe27a"))
		draw_line(center + Vector2(-2, 32), center + Vector2(-7, 39), Color("e25b5b"), 1.4)
		draw_line(center + Vector2(2, 32), center + Vector2(7, 39), Color("5ba7e2"), 1.4)
		draw_rect(Rect2(center + Vector2(-17, 24), Vector2(34, 3)), Color("ffe27a"))

func _draw_portrait_back_silhouette(center: Vector2, hair_color: Color, body_color: Color) -> void:
	match npc_id:
		"lina":
			draw_rect(Rect2(center + Vector2(12, -9), Vector2(11, 40)), OUTLINE_COLOR)
			draw_rect(Rect2(center + Vector2(14, -8), Vector2(7, 38)), hair_color)
			draw_circle(center + Vector2(18, 24), 5.5, hair_color)
		"orin":
			draw_rect(Rect2(center + Vector2(-25, 20), Vector2(50, 25)), OUTLINE_COLOR)
			draw_rect(Rect2(center + Vector2(-22, 22), Vector2(44, 21)), _shade(body_color, 0.78))
		"finn":
			draw_rect(Rect2(center + Vector2(-23, 30), Vector2(46, 5)), Color("24465a"))
		_:
			pass

func _draw_portrait_hair(center: Vector2, hair_color: Color, accent_color: Color) -> void:
	match npc_id:
		"mira":
			draw_arc(center + Vector2(0, -2), 20.0, PI, TAU, 18, hair_color, 6.0)
			draw_rect(Rect2(center + Vector2(-21, -20), Vector2(42, 9)), hair_color)
			draw_circle(center + Vector2(-21, -3), 5.5, hair_color)
			draw_circle(center + Vector2(18, -3), 4.0, hair_color)
			draw_rect(Rect2(center + Vector2(-3, -20), Vector2(6, 6)), Color("f1d86a"))
			draw_circle(center + Vector2(0, -21), 2.4, Color("f7a3b8"))
		"toma":
			draw_rect(Rect2(center + Vector2(-24, -19), Vector2(48, 8)), hair_color)
			draw_rect(Rect2(center + Vector2(-18, -28), Vector2(36, 10)), Color("d8b15f"))
			draw_rect(Rect2(center + Vector2(-27, -21), Vector2(54, 5)), Color("d8b15f"))
			draw_rect(Rect2(center + Vector2(-22, -17), Vector2(44, 3)), Color("8a5a35"))
			draw_rect(Rect2(center + Vector2(-10, -31), Vector2(20, 4)), Color("c9a66b"))
		"lina":
			draw_arc(center + Vector2(0, -2), 20.0, PI, TAU, 18, hair_color, 6.0)
			draw_rect(Rect2(center + Vector2(-20, -19), Vector2(40, 8)), hair_color)
			draw_rect(Rect2(center + Vector2(14, -12), Vector2(8, 30)), hair_color)
			draw_circle(center + Vector2(19, -3), 5.0, accent_color)
			draw_line(center + Vector2(16, -10), center + Vector2(25, -18), Color("f7b6d2"), 2.0)
		"orin":
			draw_arc(center + Vector2(0, -2), 20.0, PI, TAU, 16, hair_color, 5.0)
			draw_rect(Rect2(center + Vector2(-20, -19), Vector2(40, 7)), hair_color)
			draw_rect(Rect2(center + Vector2(-12, 10), Vector2(24, 5)), hair_color)
			draw_rect(Rect2(center + Vector2(-17, -10), Vector2(5, 16)), hair_color)
			draw_rect(Rect2(center + Vector2(12, -10), Vector2(5, 16)), hair_color)
		"finn":
			draw_rect(Rect2(center + Vector2(-22, -20), Vector2(44, 8)), hair_color)
			draw_rect(Rect2(center + Vector2(-25, -28), Vector2(50, 8)), Color("2f7f9a"))
			draw_rect(Rect2(center + Vector2(-14, -34), Vector2(28, 7)), Color("2f7f9a"))
			draw_line(center + Vector2(-27, -24), center + Vector2(27, -24), accent_color, 2.0)
			draw_rect(Rect2(center + Vector2(12, -18), Vector2(10, 5)), accent_color)
		_:
			draw_arc(center + Vector2(0, -2), 20.0, PI, TAU, 18, hair_color, 6.0)
			draw_rect(Rect2(center + Vector2(-20, -19), Vector2(40, 8)), hair_color)
			draw_circle(center + Vector2(-20, -2), 5.0, hair_color)
			draw_circle(center + Vector2(18, -2), 3.5, hair_color)

func _draw_portrait_face(center: Vector2) -> void:
	var eye_y := center.y - 1.0
	var emotion := _normalized_portrait_emotion()
	match emotion:
		"happy", "festival", "birthday":
			draw_arc(Vector2(center.x - 7, eye_y), 3.2, 0.0, PI, 7, OUTLINE_COLOR, 1.5)
			draw_arc(Vector2(center.x + 7, eye_y), 3.2, 0.0, PI, 7, OUTLINE_COLOR, 1.5)
			draw_circle(center + Vector2(-13, 6), 2.0, Color("e68b87", 0.65))
			draw_circle(center + Vector2(13, 6), 2.0, Color("e68b87", 0.65))
			draw_circle(center + Vector2(0, 7), 1.6, Color("8c4a4a"))
		"excited":
			draw_circle(Vector2(center.x - 7, eye_y), 2.7, OUTLINE_COLOR)
			draw_circle(Vector2(center.x + 7, eye_y), 2.7, OUTLINE_COLOR)
			draw_circle(Vector2(center.x - 6, eye_y - 1), 1.0, Color("fff4c4"))
			draw_circle(Vector2(center.x + 8, eye_y - 1), 1.0, Color("fff4c4"))
			draw_line(center + Vector2(-13, -7), center + Vector2(-5, -9), Color("6b4a42"), 1.2)
			draw_line(center + Vector2(5, -9), center + Vector2(13, -7), Color("6b4a42"), 1.2)
		"proud":
			draw_circle(Vector2(center.x - 7, eye_y), 1.8, OUTLINE_COLOR)
			draw_circle(Vector2(center.x + 7, eye_y), 1.8, OUTLINE_COLOR)
			draw_line(center + Vector2(-12, -8), center + Vector2(-4, -10), Color("6b4a42"), 1.3)
			draw_line(center + Vector2(4, -10), center + Vector2(12, -8), Color("6b4a42"), 1.3)
			draw_circle(center + Vector2(-13, 6), 1.7, Color("e68b87", 0.50))
			draw_circle(center + Vector2(13, 6), 1.7, Color("e68b87", 0.50))
		"focused":
			draw_line(Vector2(center.x - 11, eye_y - 4), Vector2(center.x - 4, eye_y - 6), OUTLINE_COLOR, 1.5)
			draw_line(Vector2(center.x + 4, eye_y - 6), Vector2(center.x + 11, eye_y - 4), OUTLINE_COLOR, 1.5)
			draw_line(Vector2(center.x - 10, eye_y), Vector2(center.x - 4, eye_y + 1), OUTLINE_COLOR, 1.5)
			draw_line(Vector2(center.x + 4, eye_y + 1), Vector2(center.x + 10, eye_y), OUTLINE_COLOR, 1.5)
		"thoughtful":
			draw_circle(Vector2(center.x - 7, eye_y), 1.8, OUTLINE_COLOR)
			draw_circle(Vector2(center.x + 7, eye_y), 1.8, OUTLINE_COLOR)
			draw_circle(Vector2(center.x - 6, eye_y - 1), 0.8, Color("fff4c4"))
			draw_circle(Vector2(center.x + 8, eye_y - 1), 0.8, Color("fff4c4"))
			draw_line(center + Vector2(-12, -8), center + Vector2(-4, -9), Color("6b4a42"), 1.2)
			draw_line(center + Vector2(4, -8), center + Vector2(12, -6), Color("6b4a42"), 1.2)
		"warm":
			draw_arc(Vector2(center.x - 7, eye_y), 3.0, 0.0, PI, 6, OUTLINE_COLOR, 1.4)
			draw_arc(Vector2(center.x + 7, eye_y), 3.0, 0.0, PI, 6, OUTLINE_COLOR, 1.4)
			draw_circle(center + Vector2(-12, 6), 1.4, Color("e68b87", 0.45))
			draw_circle(center + Vector2(12, 6), 1.4, Color("e68b87", 0.45))
			draw_line(center + Vector2(-11, -7), center + Vector2(-4, -8), Color("6b4a42"), 1.1)
			draw_line(center + Vector2(4, -8), center + Vector2(11, -7), Color("6b4a42"), 1.1)
		"worried":
			draw_line(Vector2(center.x - 11, eye_y - 5), Vector2(center.x - 4, eye_y - 3), OUTLINE_COLOR, 1.3)
			draw_line(Vector2(center.x + 4, eye_y - 3), Vector2(center.x + 11, eye_y - 5), OUTLINE_COLOR, 1.3)
			draw_circle(Vector2(center.x - 7, eye_y), 1.7, OUTLINE_COLOR)
			draw_circle(Vector2(center.x + 7, eye_y), 1.7, OUTLINE_COLOR)
			draw_line(center + Vector2(14, -9), center + Vector2(17, -13), Color("7fd0d8"), 1.2)
			draw_circle(center + Vector2(18, -14), 1.4, Color("7fd0d8"))
			draw_line(center + Vector2(-2, 4), center + Vector2(2, 4), Color("9b6c5b"), 1.1)
		_:
			draw_circle(Vector2(center.x - 7, eye_y), 1.8, OUTLINE_COLOR)
			draw_circle(Vector2(center.x + 7, eye_y), 1.8, OUTLINE_COLOR)
	var mouth_y := center.y + 10.0
	match emotion:
		"happy", "festival", "birthday":
			draw_arc(Vector2(center.x, mouth_y - 3.0), 7.0, 0.0, PI, 9, Color("8c4a4a"), 1.8)
			draw_rect(Rect2(center + Vector2(-3, 10), Vector2(6, 2)), Color("f7d1c5"))
			draw_rect(Rect2(center + Vector2(-2, 12), Vector2(4, 2)), Color("b85858"))
		"excited":
			draw_circle(Vector2(center.x, mouth_y + 1), 4.2, Color("8c4a4a"))
			draw_rect(Rect2(center + Vector2(-2, 10), Vector2(4, 2)), Color("f7d1c5"))
		"proud":
			draw_arc(Vector2(center.x, mouth_y - 2.0), 6.5, 0.0, PI, 8, Color("8c4a4a"), 1.7)
		"focused":
			draw_line(Vector2(center.x - 4, mouth_y), Vector2(center.x + 5, mouth_y - 1), Color("8c4a4a"), 1.5)
		"thoughtful":
			draw_arc(Vector2(center.x + 2, mouth_y - 1), 4.5, 0.15, PI * 0.85, 7, Color("8c4a4a"), 1.4)
		"warm":
			draw_arc(Vector2(center.x, mouth_y - 2.0), 6.0, 0.0, PI, 8, Color("8c4a4a"), 1.6)
		"worried":
			draw_arc(Vector2(center.x, mouth_y + 5.0), 5.0, PI, TAU, 8, Color("8c4a4a"), 1.5)
		_:
			draw_line(Vector2(center.x - 5, mouth_y), Vector2(center.x + 5, mouth_y), Color("8c4a4a"), 1.4)

func _draw_portrait_event_backdrop(rect: Rect2, accent_color: Color) -> void:
	if portrait_event.is_empty():
		return
	var event_color := _portrait_event_color(accent_color)
	draw_rect(Rect2(rect.position + Vector2(7, 7), Vector2(rect.size.x - 14, 4)), Color(event_color.r, event_color.g, event_color.b, 0.55))
	draw_rect(Rect2(rect.position + Vector2(7, rect.size.y - 12), Vector2(rect.size.x - 14, 4)), Color(event_color.r, event_color.g, event_color.b, 0.46))
	for offset in [Vector2(11, 16), Vector2(rect.size.x - 12, 20)]:
		draw_circle(rect.position + offset, 1.5, event_color)

func _draw_portrait_event_prop(center: Vector2, accent_color: Color) -> void:
	match portrait_event:
		"seed_ledger":
			draw_rect(Rect2(center + Vector2(-21, 27), Vector2(42, 12)), OUTLINE_COLOR)
			draw_polygon(PackedVector2Array([center + Vector2(-19, 29), center + Vector2(-2, 27), center + Vector2(-2, 37), center + Vector2(-19, 38)]), PackedColorArray([Color("f2dfaa")]))
			draw_polygon(PackedVector2Array([center + Vector2(2, 27), center + Vector2(19, 29), center + Vector2(19, 38), center + Vector2(2, 37)]), PackedColorArray([Color("f2dfaa")]))
			draw_line(center + Vector2(-14, 32), center + Vector2(-6, 31), Color("6f4a2f"), 1.0)
			draw_circle(center + Vector2(11, 32), 2.0, Color("7fbf8a"))
		"ore_lesson":
			draw_polygon(PackedVector2Array([center + Vector2(16, 23), center + Vector2(27, 27), center + Vector2(23, 38), center + Vector2(12, 35)]), PackedColorArray([Color("78858a")]))
			draw_line(center + Vector2(17, 26), center + Vector2(22, 32), Color("d8b15f"), 1.4)
			draw_line(center + Vector2(-25, 30), center + Vector2(-10, 22), Color("8f6a45"), 2.0)
			draw_rect(Rect2(center + Vector2(-13, 19), Vector2(11, 5)), Color("aab3ad"))
		"herb_notes":
			draw_rect(Rect2(center + Vector2(-25, 24), Vector2(22, 15)), OUTLINE_COLOR)
			draw_rect(Rect2(center + Vector2(-23, 26), Vector2(18, 11)), Color("f2dfaa"))
			draw_line(center + Vector2(-18, 34), center + Vector2(-12, 28), Color("4f8a43"), 1.4)
			draw_circle(center + Vector2(-10, 29), 2.5, Color("86cc6b"))
			draw_circle(center + Vector2(-16, 31), 2.0, Color("f8b8d4"))
		"old_story":
			draw_rect(Rect2(center + Vector2(-19, 27), Vector2(38, 12)), Color("6b462a"))
			draw_rect(Rect2(center + Vector2(-16, 29), Vector2(32, 8)), Color("d7b15b"))
			for x in [-10, -3, 5]:
				draw_rect(Rect2(center + Vector2(x, 31), Vector2(5, 5)), Color("8f6a45"))
		"tide_notes":
			draw_rect(Rect2(center + Vector2(-18, 25), Vector2(36, 14)), OUTLINE_COLOR)
			draw_rect(Rect2(center + Vector2(-16, 27), Vector2(32, 10)), Color("2f7f9a"))
			draw_line(center + Vector2(-12, 32), center + Vector2(2, 30), Color("d8e6e8"), 1.2)
			draw_line(center + Vector2(2, 30), center + Vector2(10, 33), Color("7fd0d8"), 1.2)
			draw_circle(center + Vector2(9, 30), 2.0, accent_color)

func _portrait_event_color(fallback: Color) -> Color:
	match portrait_event:
		"seed_ledger":
			return Color("7fbf8a")
		"ore_lesson":
			return Color("aab3ad")
		"herb_notes":
			return Color("86cc6b")
		"old_story":
			return Color("d7b15b")
		"tide_notes":
			return Color("7fd0d8")
		_:
			return fallback

func _draw_portrait_event_decor(center: Vector2, accent_color: Color) -> void:
	var emotion := _normalized_portrait_emotion()
	if emotion == "birthday":
		draw_polygon([
			center + Vector2(10, -27),
			center + Vector2(22, -27),
			center + Vector2(16, -41),
		], [Color("f7d35c")])
		draw_line(center + Vector2(12, -31), center + Vector2(20, -31), Color("e25b5b"), 1.2)
		draw_circle(center + Vector2(16, -43), 2.0, Color("f7a3b8"))
		draw_circle(center + Vector2(-18, -13), 1.7, Color("f7d35c"))
		draw_circle(center + Vector2(20, -8), 1.5, Color("7fd0d8"))
		draw_rect(Rect2(center + Vector2(-12, 27), Vector2(24, 3)), Color("f7d35c"))
	elif emotion == "festival":
		draw_circle(center + Vector2(15, 26), 3.2, Color("ffe27a"))
		draw_line(center + Vector2(12, 29), center + Vector2(8, 35), Color("e25b5b"), 1.2)
		draw_line(center + Vector2(18, 29), center + Vector2(22, 35), Color("5ba7e2"), 1.2)
		draw_circle(center + Vector2(-17, 25), 2.4, Color("f7a3b8"))
	elif emotion == "happy":
		draw_circle(center + Vector2(18, -13), 1.4, accent_color)
		draw_circle(center + Vector2(21, -17), 1.1, Color("ffe27a"))

func _draw_portrait_identity_prop(center: Vector2, accent_color: Color) -> void:
	match npc_id:
		"mira":
			draw_rect(Rect2(center + Vector2(-28, 18), Vector2(11, 15)), OUTLINE_COLOR)
			draw_rect(Rect2(center + Vector2(-27, 19), Vector2(9, 13)), Color("6b462a"))
			draw_rect(Rect2(center + Vector2(-25, 21), Vector2(5, 2)), accent_color)
			draw_rect(Rect2(center + Vector2(-25, 25), Vector2(5, 1)), Color("d7b15b"))
			draw_circle(center + Vector2(25, 17), 2.2, Color("f7a3b8"))
		"toma":
			draw_rect(Rect2(center + Vector2(23, 15), Vector2(4, 23)), Color("5f5547"))
			draw_rect(Rect2(center + Vector2(19, 16), Vector2(12, 5)), Color("8f9998"))
			draw_rect(Rect2(center + Vector2(-25, 18), Vector2(9, 5)), Color("9a7752"))
			draw_rect(Rect2(center + Vector2(-26, 20), Vector2(11, 2)), Color("c9a66b"))
		"lina":
			draw_line(center + Vector2(-25, 17), center + Vector2(-21, 34), Color("6a4a2a"), 1.5)
			draw_circle(center + Vector2(-26, 17), 2.8, Color("9ed36a"))
			draw_circle(center + Vector2(22, 17), 3.0, Color("9ed36a"))
			draw_circle(center + Vector2(-28, 21), 1.7, Color("f4a3b7"))
		"orin":
			draw_rect(Rect2(center + Vector2(24, 13), Vector2(4, 25)), Color("6b5138"))
			draw_circle(center + Vector2(26, 13), 2.6, Color("a07a48"))
			draw_rect(Rect2(center + Vector2(-5, 17), Vector2(10, 4)), Color("d8d0b8"))
			draw_line(center + Vector2(-16, 5), center + Vector2(-10, 7), Color("d8d0b8"), 1.4)
			draw_line(center + Vector2(10, 7), center + Vector2(16, 5), Color("d8d0b8"), 1.4)
		"finn":
			draw_circle(center + Vector2(22, 17), 3.0, accent_color)
			draw_line(center + Vector2(22, 20), center + Vector2(26, 25), Color("d9e5d7"), 1.0)
			draw_line(center + Vector2(23, 10), center + Vector2(27, 38), Color("d9e5d7"), 1.2)
			draw_circle(center + Vector2(27, 39), 1.8, accent_color)
			draw_circle(center + Vector2(-24, 19), 3.0, Color("d9e5d7"))

func _portrait_style() -> Dictionary:
	match npc_id:
		"toma":
			return {"body": Color("4f6f96"), "accent": Color("c9a66b"), "hair": Color("2f2a24"), "skin": Color("d99b70")}
		"lina":
			return {"body": Color("6f8a4e"), "accent": Color("d86b8c"), "hair": Color("6b3f2a"), "skin": Color("e7b180")}
		"orin":
			return {"body": Color("8a6f4e"), "accent": Color("7fd0d8"), "hair": Color("d8d0b8"), "skin": Color("c99b72")}
		"finn":
			return {"body": Color("3f6f8f"), "accent": Color("7fd0d8"), "hair": Color("2b4050"), "skin": Color("e0a878")}
		_:
			return {"body": Color("b85c6a"), "accent": Color("f1d86a"), "hair": Color("4b2f24"), "skin": Color("e6b07a")}

func _draw_quest(panel_rect: Rect2) -> void:
	if quest_title.is_empty():
		return
	var quest_rect := Rect2(panel_rect.position + Vector2(24, 184), Vector2(panel_rect.size.x - 48, 72))
	draw_rect(quest_rect, Color(0.12, 0.11, 0.08, 0.88))
	draw_rect(quest_rect, Color(0.33, 0.30, 0.22), false, 1.0)
	draw_string(ThemeDB.fallback_font, quest_rect.position + Vector2(12, 22), quest_title, HORIZONTAL_ALIGNMENT_LEFT, 250, 18, BORDER_COLOR)
	draw_string(ThemeDB.fallback_font, quest_rect.position + Vector2(12, 44), quest_description, HORIZONTAL_ALIGNMENT_LEFT, 310, 14, TEXT_COLOR)
	draw_string(ThemeDB.fallback_font, quest_rect.position + Vector2(332, 23), quest_progress, HORIZONTAL_ALIGNMENT_LEFT, 170, 15, MUTED_TEXT_COLOR)
	draw_string(ThemeDB.fallback_font, quest_rect.position + Vector2(332, 48), quest_reward, HORIZONTAL_ALIGNMENT_LEFT, 190, 13, Color("f1d86a"))

func _draw_intel_cards(panel_rect: Rect2) -> void:
	if intel_cards.is_empty():
		return
	for index in range(mini(intel_cards.size(), 3)):
		var card: Dictionary = intel_cards[index]
		var card_rect := Rect2(panel_rect.position + Vector2(24 + index * 184, 136), Vector2(172, 74))
		UI_THEME.draw_intel_card(self, card_rect, str(card.get("kind", "")), str(card.get("title", "")), str(card.get("body", "")), 1.0, 1.0, 0, "stack", TEXT_COLOR)

func _draw_buttons(panel_rect: Rect2) -> void:
	_draw_button(_button_rect(panel_rect, "gift"), _gift_label(), "gift", not gift_item_name.is_empty())
	_draw_button(_button_rect(panel_rect, "quest"), _quest_label(), "quest", can_complete_quest)
	_draw_button(_button_rect(panel_rect, "shop"), shop_button_label, "shop", true)
	_draw_button(_button_rect(panel_rect, "close"), _text("关闭", "Close"), "close", true)

func _draw_button(rect: Rect2, label: String, button_id: String, enabled: bool) -> void:
	var color := DISABLED_COLOR if not enabled else BUTTON_HOVER_COLOR if hovered_button == button_id else BUTTON_COLOR
	draw_rect(rect, color)
	draw_rect(rect, BORDER_COLOR if enabled else DISABLED_COLOR, false, 1.0)
	draw_string(ThemeDB.fallback_font, rect.position + Vector2(8, 25), label, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x - 16, 16, TEXT_COLOR)

func _gui_input(event: InputEvent) -> void:
	if not visible:
		return

	var panel_rect := _get_panel_rect()
	if gift_picker_open:
		_handle_gift_picker_input(event, panel_rect)
		return

	if event is InputEventMouseMotion:
		hovered_button = _button_at((event as InputEventMouseMotion).position)
		queue_redraw()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		match _button_at((event as InputEventMouseButton).position):
			"gift":
				if not gift_item_name.is_empty():
					gift_picker_open = true
					hovered_gift_index = -1
					queue_redraw()
			"shop":
				shop_requested.emit()
			"quest":
				if can_complete_quest:
					quest_requested.emit()
			"close":
				close_requested.emit()
		accept_event()

func _button_at(position: Vector2) -> String:
	var panel_rect := _get_panel_rect()
	for button_id in ["gift", "quest", "shop", "close"]:
		if _button_rect(panel_rect, button_id).has_point(position):
			return button_id
	return ""

func _button_rect(panel_rect: Rect2, button_id: String) -> Rect2:
	match button_id:
		"gift":
			return Rect2(panel_rect.position + Vector2(24, panel_rect.size.y - 58), Vector2(154, 36))
		"quest":
			return Rect2(panel_rect.position + Vector2(190, panel_rect.size.y - 58), Vector2(132, 36))
		"shop":
			return Rect2(panel_rect.position + Vector2(334, panel_rect.size.y - 58), Vector2(124, 36))
		_:
			return Rect2(panel_rect.position + Vector2(panel_rect.size.x - 112, panel_rect.size.y - 58), Vector2(88, 36))

func _draw_gift_picker(panel_rect: Rect2) -> void:
	var picker_rect := Rect2(panel_rect.position + Vector2(22, 86), Vector2(panel_rect.size.x - 44, 182))
	draw_rect(picker_rect, Color(0.06, 0.07, 0.06, 0.98))
	draw_rect(picker_rect, BORDER_COLOR, false, 2.0)
	draw_string(ThemeDB.fallback_font, picker_rect.position + Vector2(14, 28), _text("选择礼物", "Choose Gift"), HORIZONTAL_ALIGNMENT_LEFT, 180, 18, BORDER_COLOR)
	draw_string(ThemeDB.fallback_font, picker_rect.position + Vector2(picker_rect.size.x - 86, 28), _text("取消", "Cancel"), HORIZONTAL_ALIGNMENT_CENTER, 68, 15, MUTED_TEXT_COLOR)
	if gift_options.is_empty():
		draw_string(ThemeDB.fallback_font, picker_rect.position + Vector2(14, 72), _text("背包里没有可送礼物", "No giftable items in bag"), HORIZONTAL_ALIGNMENT_LEFT, 360, 16, MUTED_TEXT_COLOR)
		return
	for index in range(mini(gift_options.size(), 5)):
		var option := gift_options[index]
		var row_rect := _gift_row_rect(picker_rect, index)
		var row_color := BUTTON_HOVER_COLOR if hovered_gift_index == index else Color(0.12, 0.11, 0.08, 0.92)
		draw_rect(row_rect, row_color)
		draw_rect(row_rect, Color(0.33, 0.30, 0.22), false, 1.0)
		draw_string(ThemeDB.fallback_font, row_rect.position + Vector2(10, 22), str(option.get("name", "")), HORIZONTAL_ALIGNMENT_LEFT, 180, 14, TEXT_COLOR)
		draw_string(ThemeDB.fallback_font, row_rect.position + Vector2(206, 22), "x%d" % int(option.get("count", 0)), HORIZONTAL_ALIGNMENT_LEFT, 42, 14, MUTED_TEXT_COLOR)
		draw_string(ThemeDB.fallback_font, row_rect.position + Vector2(270, 22), str(option.get("preference", "")), HORIZONTAL_ALIGNMENT_LEFT, 160, 14, Color("f1d86a"))

func _handle_gift_picker_input(event: InputEvent, panel_rect: Rect2) -> void:
	var picker_rect := Rect2(panel_rect.position + Vector2(22, 86), Vector2(panel_rect.size.x - 44, 182))
	if event is InputEventMouseMotion:
		hovered_gift_index = _gift_row_at(picker_rect, (event as InputEventMouseMotion).position)
		queue_redraw()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var click_position := (event as InputEventMouseButton).position
		if Rect2(picker_rect.position + Vector2(picker_rect.size.x - 86, 8), Vector2(68, 28)).has_point(click_position):
			gift_picker_open = false
			hovered_gift_index = -1
			queue_redraw()
		else:
			var row_index := _gift_row_at(picker_rect, click_position)
			if row_index >= 0 and row_index < gift_options.size():
				var option := gift_options[row_index]
				gift_picker_open = false
				hovered_gift_index = -1
				gift_selected.emit(str(option.get("item_id", "")))
		accept_event()

func _gift_row_rect(picker_rect: Rect2, index: int) -> Rect2:
	return Rect2(picker_rect.position + Vector2(12, 44 + index * 26), Vector2(picker_rect.size.x - 24, 24))

func _gift_row_at(picker_rect: Rect2, position: Vector2) -> int:
	for index in range(mini(gift_options.size(), 5)):
		if _gift_row_rect(picker_rect, index).has_point(position):
			return index
	return -1

func _gift_label() -> String:
	if gift_item_name.is_empty():
		return _text("没有可送礼物", "No gift available")
	return _text("送礼：%s" % gift_item_name, "Gift: %s" % gift_item_name)

func _quest_label() -> String:
	if quest_button_label.is_empty():
		return _text("提交任务", "Turn In")
	return quest_button_label

func _get_panel_rect() -> Rect2:
	var viewport_size := get_viewport_rect().size
	return Rect2((viewport_size - PANEL_SIZE) * 0.5, PANEL_SIZE)

func _text(zh: String, en: String) -> String:
	return zh if language == "zh" else en

func _accent_color(color: Color) -> Color:
	return UI_THEME.assist_color(color, contrast_scale, colorblind_mode)

func _shade(color: Color, factor: float) -> Color:
	return Color(color.r * factor, color.g * factor, color.b * factor, color.a)

func _winter_trim_color() -> Color:
	match npc_id:
		"mira":
			return Color("f0d8df")
		"toma":
			return Color("d6e0e4")
		"lina":
			return Color("dcebd4")
		"orin":
			return Color("d8d0b8")
		"finn":
			return Color("cfe8ef")
		_:
			return Color("dfe9ef")

func _normalized_portrait_emotion() -> String:
	if portrait_emotion in ["neutral", "warm", "happy", "worried", "festival", "birthday", "proud", "focused", "thoughtful", "excited"]:
		return portrait_emotion
	return "neutral"
