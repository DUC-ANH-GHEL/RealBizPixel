class_name CharacterCreatorUI
extends Control
## Màn hình Tạo Nhân Vật & Chọn Xuất Thân khi bắt đầu ván mới (100% Tiếng Việt).

signal creation_completed()

const HAIR_NAMES: Array[String] = ["Kiểu 1 (Nam trẻ)", "Kiểu 2 (Công sở)", "Kiểu 3 (Nữ năng động)", "Kiểu 4 (Cá tính)"]
const SHIRT_NAMES: Array[String] = ["Áo xanh ngọc", "Áo xanh dương", "Áo đỏ nổi bật", "Áo cam năng động", "Áo tím sáng tạo"]
const SKIN_NAMES: Array[String] = ["Da sáng", "Da tự nhiên", "Da bánh mật"]

var _hair_idx: int = 0
var _shirt_idx: int = 0
var _skin_idx: int = 0
var _origin_id: String = "student"

@onready var card_panel: PanelContainer = $CardPanel
@onready var preview_rect: TextureRect = $CardPanel/MainVBox/BodyHBox/LeftVBox/PreviewBox/PreviewRect
@onready var hair_btn: Button = $CardPanel/MainVBox/BodyHBox/LeftVBox/HairBtn
@onready var shirt_btn: Button = $CardPanel/MainVBox/BodyHBox/LeftVBox/ShirtBtn
@onready var skin_btn: Button = $CardPanel/MainVBox/BodyHBox/LeftVBox/SkinBtn

@onready var name_input: LineEdit = $CardPanel/MainVBox/BodyHBox/RightVBox/NameInput
@onready var origin_student_btn: Button = $CardPanel/MainVBox/BodyHBox/RightVBox/OriginRow/OriginStudentBtn
@onready var origin_office_btn: Button = $CardPanel/MainVBox/BodyHBox/RightVBox/OriginRow/OriginOfficeBtn
@onready var origin_merchant_btn: Button = $CardPanel/MainVBox/BodyHBox/RightVBox/OriginRow/OriginMerchantBtn
@onready var origin_desc_label: Label = $CardPanel/MainVBox/BodyHBox/RightVBox/OriginDescLabel
@onready var start_btn: Button = $CardPanel/MainVBox/StartBtn


func _ready() -> void:
	_apply_styles()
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
	var avail_w: float = maxf(300.0, vp_size.x - float(insets["left"]) - float(insets["right"]) - 18.0)
	var avail_h: float = maxf(480.0, vp_size.y - float(insets["top"]) - float(insets["bottom"]) - 24.0)
	var half_w: float = minf(168.0, avail_w * 0.5)
	var half_h: float = minf(270.0, avail_h * 0.5)
	card_panel.offset_left = -half_w
	card_panel.offset_right = half_w
	card_panel.offset_top = -half_h
	card_panel.offset_bottom = half_h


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


func _apply_styles() -> void:
	card_panel.add_theme_stylebox_override("panel", _make_box(Color("#121824fa"), Color("#f4a261"), 2, 6, 12, 10))
	var preview_box: PanelContainer = $CardPanel/MainVBox/BodyHBox/LeftVBox/PreviewBox
	preview_box.add_theme_stylebox_override("panel", _make_box(Color("#1d283a"), Color("#4c6085"), 2, 4, 8, 8))

	_style_button(hair_btn, Color("#1e293b"), Color("#334155"), Color("#0f172a"), Color("#64748b"))
	_style_button(shirt_btn, Color("#1e293b"), Color("#334155"), Color("#0f172a"), Color("#64748b"))
	_style_button(skin_btn, Color("#1e293b"), Color("#334155"), Color("#0f172a"), Color("#64748b"))
	_style_button(start_btn, Color("#15803d"), Color("#16a34a"), Color("#166534"), Color("#86efac"))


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
	btn.add_theme_stylebox_override("normal", _make_box(normal_col, border_col, 1, 4, 6, 4))
	btn.add_theme_stylebox_override("hover", _make_box(hover_col, border_col, 1, 4, 6, 4))
	btn.add_theme_stylebox_override("pressed", _make_box(press_col, border_col, 1, 4, 6, 4))
	btn.add_theme_color_override("font_color", Color("#ffffff"))
