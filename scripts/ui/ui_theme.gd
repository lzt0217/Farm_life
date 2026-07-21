class_name UITheme
extends RefCounted

# 自绘 UI 面板共用的辅助主题算法，避免每个面板各自实现一套色弱和对比度规则。
static func font_size(base_size: int, font_scale: float) -> int:
	return int(round(float(base_size) * clampf(font_scale, 0.85, 1.35)))

static func contrast_color(color: Color, contrast_scale: float) -> Color:
	var scale := clampf(contrast_scale, 0.9, 1.4)
	var adjusted := color
	adjusted.r = clampf((adjusted.r - 0.5) * scale + 0.5, 0.0, 1.0)
	adjusted.g = clampf((adjusted.g - 0.5) * scale + 0.5, 0.0, 1.0)
	adjusted.b = clampf((adjusted.b - 0.5) * scale + 0.5, 0.0, 1.0)
	return adjusted

static func assist_color(color: Color, contrast_scale: float, colorblind_mode: int) -> Color:
	var adjusted := contrast_color(color, contrast_scale)
	if colorblind_mode == 1:
		var luminance := adjusted.get_luminance()
		adjusted.g = clampf(maxf(adjusted.g, luminance * 0.85), 0.0, 1.0)
		adjusted.b = clampf(maxf(adjusted.b, luminance * 0.72), 0.0, 1.0)
	elif colorblind_mode == 2:
		var luminance := adjusted.get_luminance()
		adjusted.r = clampf(maxf(adjusted.r, luminance * 0.9), 0.0, 1.0)
		adjusted.g = clampf(maxf(adjusted.g, luminance * 0.78), 0.0, 1.0)
	return adjusted

static func panel_color(color: Color, contrast_scale: float) -> Color:
	return contrast_color(color, contrast_scale)

static func accent_color(color: Color, contrast_scale: float, colorblind_mode: int) -> Color:
	return assist_color(color, contrast_scale, colorblind_mode)

static func muted_color(color: Color, contrast_scale: float) -> Color:
	return contrast_color(color, contrast_scale)

static func draw_panel(canvas: CanvasItem, rect: Rect2, fill_color: Color, border_color: Color, contrast_scale: float, colorblind_mode: int, border_width := 3.0) -> void:
	canvas.draw_rect(rect, panel_color(fill_color, contrast_scale))
	canvas.draw_rect(rect, accent_color(border_color, contrast_scale, colorblind_mode), false, border_width)

static func draw_button(canvas: CanvasItem, rect: Rect2, label: String, fill_color: Color, border_color: Color, text_color: Color, font_scale: float, contrast_scale: float, colorblind_mode: int, font_size_value := 16, text_offset := Vector2(8, 22)) -> void:
	canvas.draw_rect(rect, accent_color(fill_color, contrast_scale, colorblind_mode))
	canvas.draw_rect(rect, accent_color(border_color, contrast_scale, colorblind_mode), false, 1.0)
	var text_width := maxf(rect.size.x - text_offset.x * 2.0, 8.0)
	canvas.draw_string(ThemeDB.fallback_font, rect.position + text_offset, label, HORIZONTAL_ALIGNMENT_CENTER, text_width, fitting_font_size(label, font_size_value, font_scale, text_width), text_color)

static func draw_label(canvas: CanvasItem, position: Vector2, text: String, width: float, font_size_value: int, color: Color, font_scale: float, alignment := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	canvas.draw_string(ThemeDB.fallback_font, position, text, alignment, width, fitting_font_size(text, font_size_value, font_scale, width), color)

static func draw_list_row(canvas: CanvasItem, rect: Rect2, fill_color: Color, border_color: Color, contrast_scale: float, colorblind_mode: int, border_width := 1.0) -> void:
	canvas.draw_rect(rect, panel_color(fill_color, contrast_scale))
	if border_width > 0.0:
		canvas.draw_rect(rect, accent_color(border_color, contrast_scale, colorblind_mode), false, border_width)

static func draw_badge(canvas: CanvasItem, rect: Rect2, label: String, color: Color, font_scale: float, contrast_scale: float, colorblind_mode: int, font_size_value := 12) -> void:
	var themed_color := accent_color(color, contrast_scale, colorblind_mode)
	canvas.draw_rect(rect, Color(themed_color.r, themed_color.g, themed_color.b, 0.20))
	canvas.draw_rect(rect, themed_color, false, 1.0)
	var text_width := maxf(rect.size.x - 12.0, 8.0)
	canvas.draw_string(ThemeDB.fallback_font, rect.position + Vector2(6, rect.size.y - 6), label, HORIZONTAL_ALIGNMENT_CENTER, text_width, fitting_font_size(label, font_size_value, font_scale, text_width), themed_color)

static func intel_color(kind: String) -> Color:
	match kind:
		"focus":
			return Color("f1d86a")
		"condition":
			return Color("8fd6c5")
		_:
			return Color("b7e6ff")

static func intel_kind_for_line(line: String) -> String:
	if line.begins_with("今日重点：") or line.begins_with("Focus: "):
		return "focus"
	if line.begins_with("条件线索：") or line.begins_with("Condition clue: "):
		return "condition"
	if line.begins_with("已知鱼表：") or line.begins_with("已知信息：") or line.begins_with("Known table: ") or line.begins_with("Known info: "):
		return "known"
	return ""

static func strip_intel_prefix(line: String) -> String:
	for prefix in ["今日重点：", "Focus: ", "条件线索：", "Condition clue: ", "已知鱼表：", "已知信息：", "Known table: ", "Known info: "]:
		if line.begins_with(prefix):
			return line.substr(prefix.length())
	return line

static func intel_cards_from_lines(lines: Array, use_chinese_titles: bool) -> Array[Dictionary]:
	var cards: Array[Dictionary] = []
	for raw_line in lines:
		var line := str(raw_line)
		var kind := intel_kind_for_line(line)
		if kind.is_empty():
			continue
		cards.append({
			"kind": kind,
			"title": intel_title(kind, use_chinese_titles),
			"body": strip_intel_prefix(line),
		})
	return cards

static func intel_title(kind: String, use_chinese_titles: bool) -> String:
	match kind:
		"focus":
			return "今日重点" if use_chinese_titles else "Focus"
		"condition":
			return "条件线索" if use_chinese_titles else "Condition"
		_:
			return "已知鱼表" if use_chinese_titles else "Known"

static func draw_intel_icon(canvas: CanvasItem, center: Vector2, kind: String, color: Color, scale := 1.0) -> void:
	match kind:
		"focus":
			canvas.draw_circle(center, 6.0 * scale, color)
			canvas.draw_circle(center + Vector2(1.8, -1.8) * scale, 2.0 * scale, Color.WHITE)
			canvas.draw_arc(center, 10.0 * scale, -0.15 * PI, 1.15 * PI, 18, color, 1.2 * scale)
		"condition":
			canvas.draw_circle(center + Vector2(-3.8, -1.8) * scale, 3.8 * scale, color)
			canvas.draw_line(center + Vector2(-8, 6) * scale, center + Vector2(6, -8) * scale, color, 1.4 * scale)
			canvas.draw_line(center + Vector2(-4, 8) * scale, center + Vector2(9, -5) * scale, color, 1.1 * scale)
		_:
			canvas.draw_rect(Rect2(center - Vector2(7, 6) * scale, Vector2(14, 12) * scale), Color(0.04, 0.05, 0.04, 0.8))
			canvas.draw_rect(Rect2(center - Vector2(7, 6) * scale, Vector2(14, 12) * scale), color, false, 1.1 * scale)
			canvas.draw_line(center + Vector2(-4, -1) * scale, center + Vector2(4, -1) * scale, color, 1.1 * scale)
			canvas.draw_line(center + Vector2(-4, 3) * scale, center + Vector2(2, 3) * scale, color, 1.1 * scale)

static func draw_intel_card(canvas: CanvasItem, rect: Rect2, kind: String, title: String, body: String, font_scale: float, contrast_scale: float, colorblind_mode: int, layout := "stack", body_color := Color.WHITE) -> void:
	var accent := accent_color(intel_color(kind), contrast_scale, colorblind_mode)
	canvas.draw_rect(rect, panel_color(Color(0.12, 0.11, 0.08, 0.90), contrast_scale))
	canvas.draw_rect(rect, accent, false, 1.2)
	if layout == "inline":
		draw_intel_icon(canvas, rect.position + Vector2(17.0 * font_scale, 18.0 * font_scale), kind, accent, font_scale)
		var title_width := 98.0 * font_scale
		canvas.draw_string(ThemeDB.fallback_font, rect.position + Vector2(34.0 * font_scale, 18.0 * font_scale), title, HORIZONTAL_ALIGNMENT_LEFT, title_width, fitting_font_size(title, 12, font_scale, title_width), accent)
		canvas.draw_multiline_string(ThemeDB.fallback_font, rect.position + Vector2(108.0 * font_scale, 18.0 * font_scale), body, HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 118.0 * font_scale, font_size(12, font_scale), 2, body_color)
	else:
		draw_intel_icon(canvas, rect.position + Vector2(18.0 * font_scale, 22.0 * font_scale), kind, accent, font_scale)
		canvas.draw_string(ThemeDB.fallback_font, rect.position + Vector2(34.0 * font_scale, 20.0 * font_scale), title, HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 46.0 * font_scale, fitting_font_size(title, 13, font_scale, rect.size.x - 46.0 * font_scale), accent)
		canvas.draw_multiline_string(ThemeDB.fallback_font, rect.position + Vector2(12.0 * font_scale, 42.0 * font_scale), body, HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 24.0 * font_scale, font_size(12, font_scale), 2, body_color)

static func draw_intel_chip(canvas: CanvasItem, rect: Rect2, kind: String, title: String, body: String, font_scale: float, contrast_scale: float, colorblind_mode: int, base_font_size := 11, body_color := Color(0.82, 0.84, 0.78, 1.0)) -> void:
	var accent := accent_color(intel_color(kind), contrast_scale, colorblind_mode)
	canvas.draw_rect(rect, panel_color(Color(0.09, 0.10, 0.09, 0.78), contrast_scale))
	canvas.draw_rect(rect, accent, false, 1.0)
	draw_intel_icon(canvas, rect.position + Vector2(10, rect.size.y * 0.5), kind, accent, 0.68)
	if rect.size.x < 126.0:
		var compact_label := body if not body.is_empty() else title
		draw_label(canvas, rect.position + Vector2(24, rect.size.y - 5), compact_label, rect.size.x - 30, base_font_size, muted_color(body_color, contrast_scale), font_scale)
		return
	draw_label(canvas, rect.position + Vector2(21, rect.size.y - 4), title, 62, base_font_size, accent, font_scale)
	draw_label(canvas, rect.position + Vector2(86, rect.size.y - 4), body, rect.size.x - 94, base_font_size, muted_color(body_color, contrast_scale), font_scale)

static func fitting_font_size(text: String, base_size: int, font_scale: float, width: float, minimum_size := 9) -> int:
	# 固定宽度文本在辅助字体缩放下自动收缩，避免按钮、徽章和列表行文字溢出容器。
	var target_size := font_size(base_size, font_scale)
	if width <= 0.0 or text.is_empty():
		return target_size
	var measured_width := ThemeDB.fallback_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, target_size).x
	if measured_width <= width:
		return target_size
	var ratio := width / maxf(measured_width, 1.0)
	return maxi(int(floor(float(target_size) * ratio)), minimum_size)
