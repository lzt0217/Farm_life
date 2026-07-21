class_name SeedShopPanel
extends Control

const UI_THEME := preload("res://scripts/ui/ui_theme.gd")

# 种子商店面板只负责展示商品、数量选择和购买请求；金币、库存和背包容量由 FarmScene 校验。
signal purchase_requested(crop_id: String, amount: int)
signal close_requested

const PANEL_SIZE := Vector2(650, 420)
const PANEL_COLOR := Color(0.08, 0.09, 0.08, 0.95)
const OVERLAY_COLOR := Color(0.0, 0.0, 0.0, 0.38)
const BORDER_COLOR := Color("d3b780")
const TEXT_COLOR := Color.WHITE
const MUTED_TEXT_COLOR := Color(0.72, 0.74, 0.68, 1.0)
const BUTTON_COLOR := Color("5d3b22")
const SELECTED_COLOR := Color(0.22, 0.18, 0.10, 0.96)
const DISABLED_COLOR := Color(0.25, 0.25, 0.23, 0.9)
const PRODUCT_ROW_SIZE := Vector2(248, 64)

var language := "zh"
var products: Array[Dictionary] = []
var selected_crop_id := ""
var gold := 0
var selected_amount := 1
var inventory_used_slots := 0
var inventory_slot_limit := 0
var item_stack_limit := 0
var season := ""
var shop_title := ""
var shop_subtitle := ""
var amount_unit := ""
var product_rows: Array[Dictionary] = []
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

func set_shop_data(next_data: Dictionary) -> void:
	products.clear()
	for raw_product in next_data.get("products", []):
		if typeof(raw_product) == TYPE_DICTIONARY:
			products.append(raw_product)

	gold = int(next_data.get("gold", gold))
	inventory_used_slots = int(next_data.get("inventory_used_slots", inventory_used_slots))
	inventory_slot_limit = int(next_data.get("inventory_slot_limit", inventory_slot_limit))
	item_stack_limit = int(next_data.get("item_stack_limit", item_stack_limit))
	season = str(next_data.get("season", season))
	shop_title = str(next_data.get("title", _text("种子商店", "Seed Shop")))
	shop_subtitle = str(next_data.get("subtitle", _text("%s季商品" % season, "%s stock" % season)))
	amount_unit = str(next_data.get("amount_unit", _text("粒", "")))
	if selected_crop_id.is_empty() or _selected_product().is_empty():
		selected_crop_id = _first_product_id()
	selected_amount = clampi(selected_amount, 1, maxi(_max_purchase_amount(), 1))
	queue_redraw()

func open_panel() -> void:
	visible = true
	if selected_crop_id.is_empty():
		selected_crop_id = _first_product_id()
	selected_amount = clampi(selected_amount, 1, maxi(_max_purchase_amount(), 1))
	queue_redraw()

func close_panel() -> void:
	visible = false
	queue_redraw()

func _draw() -> void:
	if not visible:
		return

	var viewport_size := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, viewport_size), OVERLAY_COLOR)

	var panel_rect := _get_panel_rect()
	UI_THEME.draw_panel(self, panel_rect, PANEL_COLOR, BORDER_COLOR, contrast_scale, colorblind_mode)
	UI_THEME.draw_label(self, panel_rect.position + Vector2(22, 36), shop_title, -1, 28, _accent_color(BORDER_COLOR), font_scale)
	UI_THEME.draw_label(self, panel_rect.position + Vector2(22, 64), shop_subtitle, 360, 16, _muted_color(), font_scale)
	_draw_close_button(panel_rect)
	_draw_product_list(panel_rect)
	_draw_product_detail(panel_rect)

func _draw_close_button(panel_rect: Rect2) -> void:
	var close_rect := _get_close_rect(panel_rect)
	UI_THEME.draw_button(self, close_rect, _text("关闭", "Close"), BUTTON_COLOR, BORDER_COLOR, TEXT_COLOR, font_scale, contrast_scale, colorblind_mode, 16, Vector2(12, 21))

func _draw_product_list(panel_rect: Rect2) -> void:
	product_rows.clear()
	var start := panel_rect.position + Vector2(24, 96)
	for index in range(products.size()):
		var product: Dictionary = products[index]
		var crop_id := str(product.get("crop_id", ""))
		var row_rect := Rect2(start + Vector2(0, index * (PRODUCT_ROW_SIZE.y + 10)), PRODUCT_ROW_SIZE)
		var selected := crop_id == selected_crop_id
		UI_THEME.draw_list_row(self, row_rect, SELECTED_COLOR if selected else Color(0.11, 0.12, 0.10, 0.92), BORDER_COLOR if selected else Color(0.33, 0.30, 0.22), contrast_scale, colorblind_mode)
		UI_THEME.draw_label(self, row_rect.position + Vector2(14, 24), str(product.get("name", "")), 150, 18, TEXT_COLOR, font_scale)
		UI_THEME.draw_label(self, row_rect.position + Vector2(14, 48), _text("%dG  库存 %d" % [int(product.get("price", 0)), int(product.get("stock", 0))], "%dG  Stock %d" % [int(product.get("price", 0)), int(product.get("stock", 0))]), 160, 14, _muted_color(), font_scale)
		UI_THEME.draw_label(self, row_rect.position + Vector2(170, 40), _text("包 %d" % int(product.get("inventory_count", 0)), "Bag %d" % int(product.get("inventory_count", 0))), 60, 14, _muted_color(), font_scale, HORIZONTAL_ALIGNMENT_RIGHT)
		product_rows.append({"crop_id": crop_id, "rect": row_rect})

func _draw_product_detail(panel_rect: Rect2) -> void:
	var product := _selected_product()
	var start := panel_rect.position + Vector2(306, 104)
	if product.is_empty():
		UI_THEME.draw_label(self, start, _text("本季暂无种子", "No seeds this season"), 220, 18, _muted_color(), font_scale)
		return

	var price := int(product.get("price", 1))
	var total_price := selected_amount * price
	var max_amount := _max_purchase_amount()
	var can_buy := selected_amount > 0 and selected_amount <= max_amount

	UI_THEME.draw_label(self, start, str(product.get("name", "")), 250, 22, TEXT_COLOR, font_scale)
	UI_THEME.draw_label(self, start + Vector2(0, 36), _text("单价：%dG" % price, "Price: %dG" % price), 120, 17, TEXT_COLOR, font_scale)
	UI_THEME.draw_label(self, start + Vector2(132, 36), _text("金币：%dG" % gold, "Gold: %dG" % gold), 120, 17, _accent_color(Color("f1d86a")), font_scale)
	var detail_text := str(product.get("detail_zh" if language == "zh" else "detail_en", ""))
	if detail_text.is_empty():
		detail_text = _text("成长：%d 天  售价：%dG" % [int(product.get("growth_days", 0)), int(product.get("sell_price", 0))], "Growth: %d days  Sell: %dG" % [int(product.get("growth_days", 0)), int(product.get("sell_price", 0))])
	UI_THEME.draw_label(self, start + Vector2(0, 68), detail_text, 250, 15, _muted_color(), font_scale)
	UI_THEME.draw_label(self, start + Vector2(0, 96), _text("季节：%s" % str(product.get("seasons", "")), "Seasons: %s" % str(product.get("seasons", ""))), 250, 15, _muted_color(), font_scale)
	UI_THEME.draw_label(self, start + Vector2(0, 124), _text("背包：%d/%d 格  可装：%d" % [inventory_used_slots, inventory_slot_limit, int(product.get("inventory_space", 0))], "Bag: %d/%d slots  Space: %d" % [inventory_used_slots, inventory_slot_limit, int(product.get("inventory_space", 0))]), 280, 15, _muted_color(), font_scale)

	_draw_amount_controls(panel_rect)
	UI_THEME.draw_label(self, start + Vector2(0, 206), _text("合计：%dG" % total_price, "Total: %dG" % total_price), 180, 20, TEXT_COLOR, font_scale)
	UI_THEME.draw_label(self, start + Vector2(0, 236), _status_line(product, max_amount), 280, 15, _muted_color(), font_scale)

	var buy_rect := _get_buy_rect(panel_rect)
	UI_THEME.draw_button(self, buy_rect, _text("购买", "Buy"), BUTTON_COLOR if can_buy else DISABLED_COLOR, BORDER_COLOR if can_buy else DISABLED_COLOR, TEXT_COLOR, font_scale, contrast_scale, colorblind_mode, 18, Vector2(10, 25))

func _draw_amount_controls(panel_rect: Rect2) -> void:
	var minus_rect := _get_minus_rect(panel_rect)
	var plus_rect := _get_plus_rect(panel_rect)
	var amount_rect := _get_amount_rect(panel_rect)
	UI_THEME.draw_button(self, minus_rect, "-", BUTTON_COLOR, BORDER_COLOR, TEXT_COLOR, font_scale, contrast_scale, colorblind_mode, 22, Vector2.ZERO + Vector2(0, 25))
	UI_THEME.draw_button(self, plus_rect, "+", BUTTON_COLOR, BORDER_COLOR, TEXT_COLOR, font_scale, contrast_scale, colorblind_mode, 22, Vector2.ZERO + Vector2(0, 25))
	UI_THEME.draw_list_row(self, amount_rect, Color(0.04, 0.05, 0.04, 0.96), BORDER_COLOR, contrast_scale, colorblind_mode)
	UI_THEME.draw_label(self, amount_rect.position + Vector2(0, 27), "%d" % selected_amount, amount_rect.size.x, 22, TEXT_COLOR, font_scale, HORIZONTAL_ALIGNMENT_CENTER)

func _gui_input(event: InputEvent) -> void:
	if not visible:
		return

	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var mouse_event := event as InputEventMouseButton
		var panel_rect := _get_panel_rect()
		if _get_close_rect(panel_rect).has_point(mouse_event.position):
			close_requested.emit()
		elif _try_select_product(mouse_event.position):
			selected_amount = clampi(selected_amount, 1, maxi(_max_purchase_amount(), 1))
			queue_redraw()
		elif _get_minus_rect(panel_rect).has_point(mouse_event.position):
			selected_amount = maxi(selected_amount - 1, 1)
			queue_redraw()
		elif _get_plus_rect(panel_rect).has_point(mouse_event.position):
			selected_amount = mini(selected_amount + 1, maxi(_max_purchase_amount(), 1))
			queue_redraw()
		elif _get_buy_rect(panel_rect).has_point(mouse_event.position):
			if selected_amount <= _max_purchase_amount() and not selected_crop_id.is_empty():
				purchase_requested.emit(selected_crop_id, selected_amount)
		accept_event()

func _get_panel_rect() -> Rect2:
	var viewport_size := get_viewport_rect().size
	return Rect2((viewport_size - PANEL_SIZE) * 0.5, PANEL_SIZE)

func _get_close_rect(panel_rect: Rect2) -> Rect2:
	return Rect2(panel_rect.position + Vector2(panel_rect.size.x - 104, 18), Vector2(78, 30))

func _get_minus_rect(panel_rect: Rect2) -> Rect2:
	return Rect2(panel_rect.position + Vector2(316, 248), Vector2(44, 40))

func _get_amount_rect(panel_rect: Rect2) -> Rect2:
	return Rect2(panel_rect.position + Vector2(370, 248), Vector2(92, 40))

func _get_plus_rect(panel_rect: Rect2) -> Rect2:
	return Rect2(panel_rect.position + Vector2(472, 248), Vector2(44, 40))

func _get_buy_rect(panel_rect: Rect2) -> Rect2:
	return Rect2(panel_rect.position + Vector2(panel_rect.size.x - 142, panel_rect.size.y - 74), Vector2(108, 42))

func _try_select_product(mouse_position: Vector2) -> bool:
	for row: Dictionary in product_rows:
		var row_rect: Rect2 = row.get("rect", Rect2())
		if row_rect.has_point(mouse_position):
			selected_crop_id = str(row.get("crop_id", ""))
			return true
	return false

func _first_product_id() -> String:
	if products.is_empty():
		return ""
	return str(products[0].get("crop_id", ""))

func _selected_product() -> Dictionary:
	for product: Dictionary in products:
		if str(product.get("crop_id", "")) == selected_crop_id:
			return product
	return {}

func _max_purchase_amount() -> int:
	var product := _selected_product()
	if product.is_empty():
		return 0
	if product.has("max_purchase_amount"):
		return maxi(int(product.get("max_purchase_amount", 0)), 0)
	return mini(mini(int(product.get("stock", 0)), int(product.get("inventory_space", 0))), gold / maxi(int(product.get("price", 1)), 1))

func _status_line(product: Dictionary, max_amount: int) -> String:
	var custom_status := str(product.get("status_zh" if language == "zh" else "status_en", ""))
	if not custom_status.is_empty() and max_amount <= 0:
		return custom_status
	if int(product.get("stock", 0)) <= 0:
		return _text("今日库存已售完。", "Sold out today.")
	if int(product.get("inventory_space", 0)) <= 0:
		return _text("背包没有空间。", "No inventory space.")
	if gold < int(product.get("price", 1)):
		return _text("金币不足。", "Not enough gold.")
	return _text("最多可购买 %d%s。" % [max_amount, amount_unit], "Can buy up to %d." % max_amount)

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
