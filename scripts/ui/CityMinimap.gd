class_name CityMinimap
extends Control
## Bản đồ trực quan toàn thành phố (96x72 ô = 1536x1152 px) hiển thị trong tab Bản Đồ của Điện thoại.
## Vẽ đầy đủ đường phố quanh co, Công Viên Hồ Nước Trung Tâm, 5 tòa nhà, quán ăn vỉa hè,
## vị trí hiện tại của người chơi (nhấp nháy) và đường dẫn mục tiêu đang chọn!

signal location_selected(location_id: String)
signal point_pinned(world_pos: Vector2, label: String)

const WORLD_SIZE: Vector2 = Vector2(1536.0, 1152.0)

const MAP_BUILDINGS: Array[Dictionary] = [
	{"id": "phong_tro", "rect": Rect2(96.0, 96.0, 256.0, 192.0), "color": Color("#d96b52"), "label": "Phòng Trọ"},
	{"id": "cua_hang", "rect": Rect2(704.0, 96.0, 464.0, 224.0), "color": Color("#458777"), "label": "Cửa Hàng"},
	{"id": "quan_co_ba", "rect": Rect2(96.0, 576.0, 288.0, 208.0), "color": Color("#e05a47"), "label": "Quán Cô Ba"},
	{"id": "chung_cu", "rect": Rect2(608.0, 896.0, 304.0, 208.0), "color": Color("#6a8eb3"), "label": "Chung Cư"},
	{"id": "cho_dau_moi", "rect": Rect2(1184.0, 512.0, 272.0, 240.0), "color": Color("#cc8349"), "label": "Chợ Đầu Mối"},
]

var _pulse: float = 0.0
var _has_pin: bool = false
var _pin_world_pos: Vector2 = Vector2.ZERO
var _pin_label: String = ""


func clear_pin() -> void:
	_has_pin = false
	queue_redraw()


func _ready() -> void:
	custom_minimum_size = Vector2(460.0, 172.0)
	mouse_filter = Control.MOUSE_FILTER_STOP


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_pulse += delta * 5.0
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var click_pos: Vector2 = Vector2(-1.0, -1.0)
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			click_pos = mb.position
	elif event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event as InputEventScreenTouch
		if st.pressed:
			click_pos = st.position

	if click_pos.x < 0.0:
		return

	var sx: float = size.x / WORLD_SIZE.x
	var sy: float = size.y / WORLD_SIZE.y
	var world_p: Vector2 = Vector2(
		clampf(click_pos.x / sx, 24.0, WORLD_SIZE.x - 24.0),
		clampf(click_pos.y / sy, 24.0, WORLD_SIZE.y - 24.0)
	)
	var pinned_label: String = "Điểm đã ghim trên bản đồ"
	for b: Dictionary in MAP_BUILDINGS:
		var r: Rect2 = b["rect"] as Rect2
		var scaled: Rect2 = Rect2(r.position.x * sx, r.position.y * sy, r.size.x * sx, r.size.y * sy).grow(4.0)
		if scaled.has_point(click_pos):
			var bid: String = str(b["id"])
			if GameManager.LOCATIONS.has(bid):
				world_p = (GameManager.LOCATIONS[bid] as Dictionary)["pos"] as Vector2
				pinned_label = str((GameManager.LOCATIONS[bid] as Dictionary)["name"])
			break

	if click_pos.distance_to(Vector2(560.0 * sx, 338.0 * sy)) <= 10.0 and GameManager.LOCATIONS.has("quan_via_he"):
		world_p = (GameManager.LOCATIONS["quan_via_he"] as Dictionary)["pos"] as Vector2
		pinned_label = str((GameManager.LOCATIONS["quan_via_he"] as Dictionary)["name"])

	_has_pin = true
	_pin_world_pos = world_p
	_pin_label = pinned_label
	point_pinned.emit(world_p, pinned_label)
	queue_redraw()
	accept_event()


func _draw() -> void:
	var sx: float = size.x / WORLD_SIZE.x
	var sy: float = size.y / WORLD_SIZE.y

	# 1. Nền cỏ xanh thị trấn + viền bản đồ
	draw_rect(Rect2(Vector2.ZERO, size), Color("#2f6f3e"), true)
	draw_rect(Rect2(Vector2.ZERO, size), Color("#64748b"), false, 2.0)

	# 2. Hệ thống đường phố quanh co (Đại lộ Bắc, nhánh Tây, nhánh Đông, Vòng Nam, ngõ Quán & Chợ)
	var roads: Array[Rect2] = [
		Rect2(0.0, 352.0, 1536.0, 48.0),      # Đại lộ Bắc
		Rect2(448.0, 352.0, 48.0, 512.0),     # Đường nhánh Tây
		Rect2(1088.0, 352.0, 48.0, 512.0),    # Đường nhánh Đông
		Rect2(448.0, 816.0, 688.0, 48.0),     # Đường Vòng Nam
		Rect2(96.0, 512.0, 384.0, 32.0),      # Ngõ Phố Ẩm Thực
		Rect2(1088.0, 448.0, 368.0, 32.0),    # Ngõ Chợ Đầu Mối
	]
	for rr: Rect2 in roads:
		draw_rect(Rect2(rr.position.x * sx, rr.position.y * sy, rr.size.x * sx, rr.size.y * sy), Color("#3b4252"), true)

	# Lối đi bộ đá ấm & Công Viên Hồ Nước Trung Tâm
	draw_rect(Rect2(672.0 * sx, 544.0 * sy, 224.0 * sx, 160.0 * sy), Color("#d6c7a9"), true)
	draw_rect(Rect2(716.0 * sx, 572.0 * sy, 148.0 * sx, 92.0 * sy), Color("#38bdf8"), true)

	# 3. Vẽ 5 tòa nhà với màu mái riêng và nhãn đầy đủ
	var font: Font = ThemeDB.fallback_font
	for b: Dictionary in MAP_BUILDINGS:
		var r: Rect2 = b["rect"] as Rect2
		var sr: Rect2 = Rect2(r.position.x * sx, r.position.y * sy, r.size.x * sx, r.size.y * sy)
		draw_rect(sr, b["color"] as Color, true)
		draw_rect(sr, Color("#1e1b18"), false, 1.5)
		if font != null:
			var lbl: String = str(b["label"])
			draw_string(font, Vector2(sr.position.x + 2.0, sr.position.y + sr.size.y * 0.5 + 3.0), lbl, HORIZONTAL_ALIGNMENT_CENTER, sr.size.x - 4.0, 8, Color("#fffbeb"))

	# Điểm Quán Ăn Vỉa Hè gần công viên (chấm cam)
	var stall_p: Vector2 = Vector2(560.0 * sx, 338.0 * sy)
	draw_circle(stall_p, 4.0, Color("#f97316"))
	draw_arc(stall_p, 4.0, 0.0, TAU, 12, Color("#fffbeb"), 1.0)

	# 4. Vị trí người chơi hiện tại (đọc trực tiếp từ node Player đang sống trong cảnh)
	var player_pos: Vector2 = Vector2(216.0, 208.0)
	var players: Array[Node] = get_tree().get_nodes_in_group("player")
	if not players.is_empty() and players[0] is Node2D:
		player_pos = (players[0] as Node2D).global_position
	var pp: Vector2 = Vector2(clampf(player_pos.x * sx, 4.0, size.x - 4.0), clampf(player_pos.y * sy, 4.0, size.y - 4.0))

	# Đường chỉ đường màu vàng nếu đang bật dẫn đường
	if GameManager.nav_active:
		var tp: Vector2 = Vector2(
			clampf(GameManager.nav_target_pos.x * sx, 4.0, size.x - 4.0),
			clampf(GameManager.nav_target_pos.y * sy, 4.0, size.y - 4.0)
		)
		draw_line(pp, tp, Color("#facc15"), 2.0)
		draw_circle(tp, 4.5, Color("#facc15"))

	# Ghim điểm người chơi vừa chọn trên bản đồ (màu xanh ngọc nổi bật)
	if _has_pin:
		var pin_p: Vector2 = Vector2(
			clampf(_pin_world_pos.x * sx, 4.0, size.x - 4.0),
			clampf(_pin_world_pos.y * sy, 4.0, size.y - 4.0)
		)
		draw_line(pp, pin_p, Color("#38bdf8"), 2.0)
		draw_circle(pin_p, 5.0, Color("#38bdf8"))
		draw_arc(pin_p, 7.5 + sin(_pulse) * 2.0, 0.0, TAU, 16, Color("#e0f2fe"), 1.5)
		if font != null:
			draw_string(font, pin_p + Vector2(-36.0, -9.0), "Điểm chọn", HORIZONTAL_ALIGNMENT_CENTER, 72.0, 8, Color("#7dd3fc"))

	# Ghim nhấp nháy "Bạn đang ở đây"
	var ring_r: float = 6.5 + sin(_pulse) * 2.5
	draw_arc(pp, ring_r, 0.0, TAU, 18, Color("#fef08a"), 1.8)
	draw_circle(pp, 4.2, Color("#ef4444"))
	draw_arc(pp, 4.2, 0.0, TAU, 14, Color("#ffffff"), 1.2)
	if font != null:
		draw_string(font, pp + Vector2(-28.0, -9.0), "Bạn ở đây", HORIZONTAL_ALIGNMENT_CENTER, 56.0, 8, Color("#fef08a"))
