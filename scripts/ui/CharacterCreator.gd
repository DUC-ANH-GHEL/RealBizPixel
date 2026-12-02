class_name CharacterCreatorUI
extends Control
## Màn hình Tạo Nhân Vật & Chọn Xuất Thân 2 cột chuẩn Landscape 640x360 (100% Tiếng Việt).

signal creation_completed()

const HAIR_NAMES: Array[String] = ["Kiểu 1 (Nam trẻ)", "Kiểu 2 (Công sở)", "Kiểu 3 (Nữ năng động)", "Kiểu 4 (Cá tính)"]
const SHIRT_NAMES: Array[String] = ["Áo xanh ngọc", "Áo xanh dương", "Áo đỏ nổi bật", "Áo cam năng động", "Áo tím sáng tạo"]
const SKIN_NAMES: Array[String] = ["Da sáng", "Da tự nhiên", "Da bánh mật"]

var _hair_idx: int = 0
var _shirt_idx: int = 0
var _skin_idx: int = 0
var _origin_id: String = "student"

@onready var card_panel: PanelContainer = $CardPanel

var preview_rect: TextureRect = null
var hair_btn: Button = null
var shirt_btn: Button = null
var skin_btn: Button = null
var name_input: LineEdit = null
var origin_student_btn: Button = null
var origin_office_btn: Button = null
var origin_merchant_btn: Button = null
var origin_desc_label: Label = null
var start_btn: Button = null


func _ready() -> void:
	_build_landscape_ui()
	_apply_safe_area()
	get_viewport().size_changed.connect(_apply_safe_area)

	hair_btn.pressed.connect(func() -> void:
		_hair_idx = (_hair_idx + 1) % HAIR_NAMES.size()
		_refresh_preview()
	)
	shirt_btn.pressed.connect(func() -> void:
		_shirt_idx = (_shirt_idx + 1) % SHIRT_NAMES.size()
		_refresh_preview()
	)
	skin_btn.pressed.connect(func() -> void:
		_skin_idx = (_skin_idx + 1) % SKIN_NAMES.size()
		_refresh_preview()
	)

	origin_student_btn.pressed.connect(func() -> void: _select_origin("student"))
	origin_office_btn.pressed.connect(func() -> void: _select_origin("office_worker"))
	origin_merchant_btn.pressed.connect(func() -> void: _select_origin("merchant"))
	start_btn.pressed.connect(_on_start_pressed)

	_refresh_preview()
	_select_origin("student")


func _apply_safe_area() -> void:
	if card_panel == null:
		return
	var insets: Dictionary = GameManager.get_safe_area_insets()
	var vp_size: Vector2 = get_viewport_rect().size
	var avail_w: float = maxf(460.0, vp_size.x - float(insets["left"]) - float(insets["right"]) - 18.0)
	var avail_h: float = maxf(280.0, vp_size.y - float(insets["top"]) - float(insets["bottom"]) - 14.0)
	var half_w: float = minf(296.0, avail_w * 0.5)
	var half_h: float = minf(164.0, avail_h * 0.5)
	card_panel.offset_left = -half_w
	card_panel.offset_right = half_w
	card_panel.offset_top = -half_h
	card_panel.offset_bottom = half_h


func _build_landscape_ui() -> void:
	for ch: Node in card_panel.get_children():
		ch.queue_free()

	card_panel.clip_contents = true
	card_panel.add_theme_stylebox_override("panel", _make_box(Color("#121824fa"), Color("#f4a261"), 2, 10, 12, 10))

	var root_v: VBoxContainer = VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 8)
	card_panel.add_child(root_v)

	var title_lbl: Label = Label.new()
	title_lbl.text = "TẠO NHÂN VẬT KHỞI NGHIỆP — REALBIZ PIXEL"
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.add_theme_font_size_override("font_size", 12)
	title_lbl.add_theme_color_override("font_color", Color("#fef08a"))
	root_v.add_child(title_lbl)

	var body_h: HBoxContainer = HBoxContainer.new()
	body_h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_h.add_theme_constant_override("separation", 12)
	root_v.add_child(body_h)

	# CỘT TRÁI: HÌNH NHÂN VẬT + 3 NÚT TÙY CHỈNH
	var left_v: VBoxContainer = VBoxContainer.new()
	left_v.custom_minimum_size = Vector2(180.0, 0.0)
	left_v.add_theme_constant_override("separation", 6)
	body_h.add_child(left_v)

	var prev_box: PanelContainer = PanelContainer.new()
	prev_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	prev_box.add_theme_stylebox_override("panel", _make_box(Color("#1d283a"), Color("#4c6085"), 2, 6, 8, 8))
	left_v.add_child(prev_box)

	preview_rect = TextureRect.new()
	preview_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	preview_rect.custom_minimum_size = Vector2(72.0, 72.0)
	prev_box.add_child(preview_rect)

	hair_btn = _make_custom_btn(left_v)
	shirt_btn = _make_custom_btn(left_v)
	skin_btn = _make_custom_btn(left_v)

	# CỘT PHẢI: TÊN + XUẤT THÂN + NÚT BẮT ĐẦU
	var right_v: VBoxContainer = VBoxContainer.new()
	right_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_v.add_theme_constant_override("separation", 6)
	body_h.add_child(right_v)

	var l1: Label = Label.new()
	l1.text = "1. Đặt tên nhân vật của bạn:"
	l1.add_theme_font_size_override("font_size", 9)
	l1.add_theme_color_override("font_color", Color("#cbd5e1"))
	right_v.add_child(l1)

	name_input = LineEdit.new()
	name_input.text = "Minh Khởi Nghiệp"
	name_input.custom_minimum_size = Vector2(0.0, 28.0)
	name_input.add_theme_font_size_override("font_size", 10)
	right_v.add_child(name_input)

	var l2: Label = Label.new()
	l2.text = "2. Chọn hoàn cảnh xuất thân:"
	l2.add_theme_font_size_override("font_size", 9)
	l2.add_theme_color_override("font_color", Color("#cbd5e1"))
	right_v.add_child(l2)

	var o_row: HBoxContainer = HBoxContainer.new()
	o_row.add_theme_constant_override("separation", 6)
	right_v.add_child(o_row)

	origin_student_btn = _make_origin_btn(o_row, "Sinh viên\n(4,5tr)")
	origin_office_btn = _make_origin_btn(o_row, "Văn phòng\n(9tr)")
	origin_merchant_btn = _make_origin_btn(o_row, "Nhà buôn\n(12,5tr)")

	origin_desc_label = Label.new()
	origin_desc_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	origin_desc_label.add_theme_font_size_override("font_size", 9)
	origin_desc_label.add_theme_color_override("font_color", Color("#7dd3fc"))
	origin_desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right_v.add_child(origin_desc_label)

	start_btn = Button.new()
	start_btn.text = "Bắt Đầu Khởi Nghiệp!"
	start_btn.custom_minimum_size = Vector2(0.0, 32.0)
	start_btn.add_theme_font_size_override("font_size", 11)
	_style_button(start_btn, Color("#15803d"), Color("#16a34a"), Color("#166534"), Color("#86efac"))
	right_v.add_child(start_btn)


func _make_custom_btn(parent: VBoxContainer) -> Button:
	var b: Button = Button.new()
	b.custom_minimum_size = Vector2(0.0, 26.0)
	b.clip_text = true
	b.add_theme_font_size_override("font_size", 9)
	_style_button(b, Color("#1e293b"), Color("#334155"), Color("#0f172a"), Color("#64748b"))
	parent.add_child(b)
	return b


func _make_origin_btn(parent: HBoxContainer, txt: String) -> Button:
	var b: Button = Button.new()
	b.text = txt
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(0.0, 38.0)
	b.add_theme_font_size_override("font_size", 9)
	parent.add_child(b)
	return b


func _refresh_preview() -> void:
	preview_rect.texture = PlaceholderArt.get_custom_player_texture(_hair_idx, _shirt_idx, _skin_idx)
	hair_btn.text = "Ngoại hình: %s" % HAIR_NAMES[_hair_idx]
	shirt_btn.text = "Áo: %s" % SHIRT_NAMES[_shirt_idx]
	skin_btn.text = "Da: %s" % SKIN_NAMES[_skin_idx]


func _select_origin(origin_key: String) -> void:
	_origin_id = origin_key
	var info: Dictionary = GameManager.ORIGINS[origin_key] as Dictionary
	origin_desc_label.text = "%s\n%s" % [str(info["title"]), str(info["desc"])]
	_style_selectable(origin_student_btn, _origin_id == "student")
	_style_selectable(origin_office_btn, _origin_id == "office_worker")
	_style_selectable(origin_merchant_btn, _origin_id == "merchant")


func _on_start_pressed() -> void:
	GameManager.create_character_and_start(
		name_input.text,
		_hair_idx,
		_shirt_idx,
		_skin_idx,
		_origin_id
	)
	visible = false
	creation_completed.emit()


func _style_selectable(btn: Button, selected: bool) -> void:
	if selected:
		_style_button(btn, Color("#1d4ed8"), Color("#2563eb"), Color("#1e40af"), Color("#93c5fd"))
	else:
		_style_button(btn, Color("#1e293b"), Color("#334155"), Color("#0f172a"), Color("#475569"))


func _make_box(bg: Color, border: Color, border_w: int, radius: int, pad_x: int, pad_y: int) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	return sb


func _style_button(btn: Button, normal_col: Color, hover_col: Color, press_col: Color, border_col: Color) -> void:
	btn.add_theme_stylebox_override("normal", _make_box(normal_col, border_col, 1, 5, 6, 4))
	btn.add_theme_stylebox_override("hover", _make_box(hover_col, border_col, 1, 5, 6, 4))
	btn.add_theme_stylebox_override("pressed", _make_box(press_col, border_col, 1, 5, 6, 4))
	btn.add_theme_color_override("font_color", Color("#ffffff"))
