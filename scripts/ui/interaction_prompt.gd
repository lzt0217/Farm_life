class_name InteractionPrompt
extends Control

const UI_THEME := preload("res://scripts/ui/ui_theme.gd")

# 交互提示气泡跟随玩家显示，只展示当前面前一格最相关的操作。
const PADDING := Vector2(12, 8)
const LINE_HEIGHT := 19.0
const INTEL_CARD_HEIGHT := 48.0
const INTEL_CARD_GAP := 6.0
const MIN_WIDTH := 170.0
const MAX_WIDTH := 460.0
const PANEL_COLOR := Color(0.08, 0.09, 0.08, 0.86)
const BORDER_COLOR := Color("f1d86a")
const TEXT_COLOR := Color.WHITE
const KEY_COLOR := Color("f1d86a")
const MUTED_TEXT_COLOR := Color(0.82, 0.84, 0.78, 1.0)

var prompt_lines: Array[String] = []
var prompt_position := Vector2.ZERO
var font_scale := 1.0
var simplified := false
var contrast_scale := 1.0
var colorblind_mode := 0

func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	queue_redraw()

func show_prompt(screen_position: Vector2, lines: Array[String]) -> void:
	prompt_position = screen_position
	prompt_lines = lines
	visible = not prompt_lines.is_empty()
	queue_redraw()

func hide_prompt() -> void:
	prompt_lines.clear()
	visible = false
	queue_redraw()

func set_accessibility_preferences(next_font_scale: float, next_simplified: bool, next_contrast_scale := 1.0, next_colorblind_mode := 0) -> void:
	font_scale = clampf(next_font_scale, 0.85, 1.35)
	simplified = next_simplified
	contrast_scale = clampf(next_contrast_scale, 0.9, 1.4)
	colorblind_mode = clampi(next_colorblind_mode, 0, 2)
	queue_redraw()

func _draw() -> void:
	if prompt_lines.is_empty():
		return

	var display_lines := _display_lines()
	if display_lines.is_empty():
		return
	var intel_cards := _intel_cards_from_lines(display_lines)
	var text_lines := _text_lines_without_intel(display_lines)

	var bubble_size := _get_bubble_size()
	var rect := Rect2(prompt_position - Vector2(bubble_size.x * 0.5, bubble_size.y), bubble_size)
	rect.position.x = clampf(rect.position.x, 8.0, get_viewport_rect().size.x - rect.size.x - 8.0)
	rect.position.y = clampf(rect.position.y, 8.0, get_viewport_rect().size.y - rect.size.y - 8.0)

	draw_rect(rect, _contrast_color(PANEL_COLOR))
	draw_rect(rect, _assist_color(BORDER_COLOR), false, 2.0)
	_draw_pointer(rect)

	for index in range(text_lines.size()):
		var line := text_lines[index]
		var split_index := line.find("  ")
		var font_size := _font_size()
		var text_position := rect.position + Vector2(PADDING.x, PADDING.y + font_size + index * _line_height())
		if split_index > 0:
			var key_text := line.substr(0, split_index)
			var action_text := line.substr(split_index + 2)
			draw_string(ThemeDB.fallback_font, text_position, key_text, HORIZONTAL_ALIGNMENT_LEFT, 86 * font_scale, font_size, _assist_color(KEY_COLOR))
			draw_string(ThemeDB.fallback_font, text_position + Vector2(92 * font_scale, 0), action_text, HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 112 * font_scale, font_size, TEXT_COLOR)
		else:
			draw_string(ThemeDB.fallback_font, text_position, line, HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - PADDING.x * 2, font_size, TEXT_COLOR)
	if not intel_cards.is_empty():
		var cards_top := rect.position.y + PADDING.y + text_lines.size() * _line_height() + 4.0
		_draw_intel_cards(Rect2(Vector2(rect.position.x + PADDING.x, cards_top), Vector2(rect.size.x - PADDING.x * 2, 0.0)), intel_cards)

func _get_bubble_size() -> Vector2:
	var width := MIN_WIDTH
	var display_lines := _display_lines()
	var text_lines := _text_lines_without_intel(display_lines)
	var intel_cards := _intel_cards_from_lines(display_lines)
	var font_size := _font_size()
	for line in text_lines:
		width = maxf(width, ThemeDB.fallback_font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x + PADDING.x * 2)
	if not intel_cards.is_empty():
		width = maxf(width, 360.0 * font_scale)
	width = minf(width, MAX_WIDTH)
	var card_height := 0.0
	if not intel_cards.is_empty():
		card_height = intel_cards.size() * INTEL_CARD_HEIGHT * font_scale + (intel_cards.size() - 1) * INTEL_CARD_GAP + 4.0
	return Vector2(width, PADDING.y * 2 + text_lines.size() * _line_height() + card_height)

func _display_lines() -> Array[String]:
	if simplified and prompt_lines.size() > 1:
		return [prompt_lines[0]]
	return prompt_lines

func _text_lines_without_intel(lines: Array[String]) -> Array[String]:
	var result: Array[String] = []
	for line in lines:
		if UI_THEME.intel_kind_for_line(line).is_empty():
			result.append(line)
	return result

func _intel_cards_from_lines(lines: Array[String]) -> Array[Dictionary]:
	return UI_THEME.intel_cards_from_lines(lines, _uses_chinese())

func _uses_chinese() -> bool:
	for line in prompt_lines:
		if line.find("：") >= 0:
			return true
	return false

func _draw_intel_cards(origin_rect: Rect2, cards: Array[Dictionary]) -> void:
	for index in range(cards.size()):
		var card: Dictionary = cards[index]
		var card_rect := Rect2(
			origin_rect.position + Vector2(0.0, index * (INTEL_CARD_HEIGHT * font_scale + INTEL_CARD_GAP)),
			Vector2(origin_rect.size.x, INTEL_CARD_HEIGHT * font_scale)
		)
		UI_THEME.draw_intel_card(self, card_rect, str(card.get("kind", "")), str(card.get("title", "")), str(card.get("body", "")), font_scale, contrast_scale, colorblind_mode, "inline", MUTED_TEXT_COLOR)

func _font_size() -> int:
	return int(round(15.0 * font_scale))

func _line_height() -> float:
	return LINE_HEIGHT * font_scale

func _draw_pointer(rect: Rect2) -> void:
	var tip := Vector2(prompt_position.x, rect.end.y + 8.0)
	tip.x = clampf(tip.x, rect.position.x + 16.0, rect.end.x - 16.0)
	var pointer_color := _contrast_color(PANEL_COLOR)
	draw_polygon(
		PackedVector2Array([
			Vector2(tip.x - 8.0, rect.end.y),
			Vector2(tip.x + 8.0, rect.end.y),
			tip,
		]),
		PackedColorArray([pointer_color, pointer_color, pointer_color])
	)

func _contrast_color(color: Color) -> Color:
	var adjusted := color
	adjusted.r = clampf((adjusted.r - 0.5) * contrast_scale + 0.5, 0.0, 1.0)
	adjusted.g = clampf((adjusted.g - 0.5) * contrast_scale + 0.5, 0.0, 1.0)
	adjusted.b = clampf((adjusted.b - 0.5) * contrast_scale + 0.5, 0.0, 1.0)
	return adjusted

func _assist_color(color: Color) -> Color:
	var adjusted := _contrast_color(color)
	if colorblind_mode == 1:
		var luminance := adjusted.get_luminance()
		adjusted.g = clampf(maxf(adjusted.g, luminance * 0.85), 0.0, 1.0)
		adjusted.b = clampf(maxf(adjusted.b, luminance * 0.72), 0.0, 1.0)
	elif colorblind_mode == 2:
		var luminance := adjusted.get_luminance()
		adjusted.r = clampf(maxf(adjusted.r, luminance * 0.9), 0.0, 1.0)
		adjusted.g = clampf(maxf(adjusted.g, luminance * 0.78), 0.0, 1.0)
	return adjusted
