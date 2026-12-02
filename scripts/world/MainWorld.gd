extends Node2D
## Bản đồ Khu Phố 2D Pixel Art (64x40 ô = 1024x640 px) gồm 5 khu vực tương tác tận nơi:
## 1. Phòng Trọ Của Bạn (Giường đi ngủ + Bàn máy tính điều hành)
## 2. Cửa Hàng / Văn Phòng Kinh Doanh (Khách vào mua + Nhân viên ngồi làm việc)
## 3. Quán Ăn Cô Ba (Nhận đơn giao đồ ăn)
## 4. Chung Cư Hạnh Phúc (Điểm giao hàng cho khách)
## 5. Chợ Đầu Mối Nhập Hàng (Nhập hàng tận gốc & nhận đơn giao vật tư)

signal dashboard_requested()

const TILE_SIZE: int = 16
const MAP_COLS: int = 96
const MAP_ROWS: int = 72
const MAP_PIXEL_SIZE: Vector2i = Vector2i(MAP_COLS * TILE_SIZE, MAP_ROWS * TILE_SIZE)

const TILE_WOOD: int = 0
const TILE_BRICK: int = 1
const TILE_SIDEWALK: int = 2
const TILE_GRASS: int = 3
const TILE_ROAD: int = 4
const TILE_DOORMAT: int = 5
const TILE_ROAD_PLAIN: int = 6
const TILE_FLOOR_CREAM: int = 7
const TILE_FLOOR_MINT: int = 8
const TILE_WALL_WOOD: int = 9
const TILE_WALL_CREAM: int = 10
const TILE_WALL_SLATE: int = 11

const NPC_SCENE: PackedScene = preload("res://scenes/world/NPC.tscn")

const EMPLOYEE_DESK_POSITIONS: Array[Vector2] = [
	Vector2(216.0, 146.0), # Bàn nhân viên 1 ngay trong Phòng Trọ
	Vector2(304.0, 174.0), # Bàn nhân viên 2 ngay trong Phòng Trọ
	Vector2(768.0, 140.0), # Bàn nhân viên 3-6 trong Cửa Hàng / Văn Phòng
	Vector2(832.0, 140.0),
	Vector2(896.0, 140.0),
	Vector2(960.0, 140.0),
]

const SHELF_POSITIONS: Array[Vector2] = [
	Vector2(1008.0, 236.0),
	Vector2(1056.0, 236.0),
	Vector2(1104.0, 236.0),
]

const SHOP_DOORWAY_POS: Vector2 = Vector2(928.0, 316.0)
const COUNTER_SERVICE_POS: Vector2 = Vector2(840.0, 256.0)
const ROOM_SPAWN_POS: Vector2 = Vector2(216.0, 208.0)

const INDOOR_CAMERA_ZOOM: Vector2 = Vector2(1.55, 1.55)
const OUTDOOR_CAMERA_ZOOM: Vector2 = Vector2(1.15, 1.15)

## Danh sách 5 tòa nhà phân bố quanh co theo 5 khu vực riêng biệt quanh Công Viên Trung Tâm
const BUILDINGS: Dictionary = {
	"phong_tro": {
		"rect": Rect2(96.0, 96.0, 256.0, 192.0),
		"roof_color": Color("#8c4435"),
		"trim_color": Color("#c46d53"),
		"sign_text": "PHÒNG TRỌ CỦA BẠN",
		"sign_color": Color("#86efac"),
	},
	"cua_hang": {
		"rect": Rect2(704.0, 96.0, 464.0, 224.0),
		"roof_color": Color("#2d4f73"),
		"trim_color": Color("#4a7ab0"),
		"sign_text": "CỬA HÀNG / VĂN PHÒNG",
		"sign_color": Color("#93c5fd"),
	},
	"quan_co_ba": {
		"rect": Rect2(96.0, 576.0, 288.0, 208.0),
		"roof_color": Color("#a8322d"),
		"trim_color": Color("#e05a47"),
		"sign_text": "QUÁN ĂN CÔ BA (Lấy Đồ)",
		"sign_color": Color("#fca5a5"),
	},
	"chung_cu": {
		"rect": Rect2(608.0, 896.0, 304.0, 208.0),
		"roof_color": Color("#475569"),
		"trim_color": Color("#64748b"),
		"sign_text": "CHUNG CƯ HẠNH PHÚC",
		"sign_color": Color("#fde047"),
	},
	"cho_dau_moi": {
		"rect": Rect2(1184.0, 512.0, 272.0, 240.0),
		"roof_color": Color("#1e40af"),
		"trim_color": Color("#3b82f6"),
		"sign_text": "CHỢ ĐẦU MỐI NHẬP HÀNG",
		"sign_color": Color("#c4b5fd"),
	},
}

var _active_zone_id: String = ""
var _overlapping_zones: Array[String] = []
var _zone_prompts: Dictionary = {}
var _employee_nodes: Dictionary = {}
var _employee_desk_nodes: Array[Sprite2D] = []
var _stock_box_sprites: Array[Sprite2D] = []
var _room_goods_nodes: Array[Node2D] = []
var _tap_marker_pos: Vector2 = Vector2.ZERO
var _tap_marker_active: bool = false
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

# Hệ thống chuyển góc nhìn Trong Nhà (che ngoài, zoom cận) <-> Ngoài Đường (hiện mái nhà, zoom rộng)
var _current_interior_id: String = "__init__"
var _roof_nodes: Dictionary = {}      # building_id -> Node2D
var _sign_labels: Dictionary = {}     # building_id -> Label
var _interior_mask_layer: Node2D = null
var _mask_rects: Array[ColorRect] = []
var _view_tween: Tween = null

# Hiệu ứng sống động: Ánh sáng Ngày/Chiều/Đêm, đèn đường, xe cộ, cánh hoa/đom đóm & cửa tự động đóng/mở
var _day_modulate: CanvasModulate = null
var _night_lights: Array[PointLight2D] = []
var _vehicles: Array[Dictionary] = []
var _pedestrians: Array[Dictionary] = []
var _animated_doors: Array[Dictionary] = []
var _ambient_particles: CPUParticles2D = null
var _food_modal: Control = null
var _food_energy_label: Label = null
var _food_list_vbox: VBoxContainer = null
var _astar: AStarGrid2D = null

@onready var ground_layer: TileMapLayer = $GroundLayer
@onready var wall_layer: TileMapLayer = $WallLayer
@onready var y_sort_entities: Node2D = $YSortEntities
@onready var player: PlayerController = $YSortEntities/Player
@onready var boss_desk: StaticBody2D = $YSortEntities/BossDesk
@onready var boss_desk_sprite: Sprite2D = $YSortEntities/BossDesk/Sprite2D
@onready var desk_interact_area: Area2D = $YSortEntities/BossDesk/DeskInteractArea
@onready var desk_prompt: Label = $YSortEntities/BossDesk/InteractPrompt
@onready var cash_counter_sprite: Sprite2D = $YSortEntities/CashCounter/Sprite2D
@onready var npc_container: Node2D = $YSortEntities/NPCs

@onready var hud: GameHUD = $HUD
@onready var dashboard: BusinessDashboard = $ModalLayer/Dashboard
@onready var daily_report: DailyReportUI = $ModalLayer/DailyReport
@onready var phone_ui: SmartphoneUI = $ModalLayer/PhoneUI
@onready var character_creator: CharacterCreatorUI = $ModalLayer/CharacterCreator


func _ready() -> void:
	_rng.randomize()
	# Đảm bảo Nhân vật, NPC & Nội thất Y-Sort luôn nằm TRÊN thảm trải sàn (z=1), cửa sổ tường (z=2) & hồ nước (z=1)!
	y_sort_entities.z_index = 5
	_build_neighborhood_tilemap()
	_build_pathfinding_grid()
	_setup_furniture_and_zones()
	_setup_atmosphere_and_traffic()
	_setup_building_roofs_and_mask()
	_setup_signboards()
	_setup_player()
	_connect_signals()
	EventBus.hr_updated.connect(_sync_employees_to_desks)
	EventBus.business_updated.connect(_sync_employees_to_desks)
	EventBus.business_updated.connect(_sync_stock_visuals)
	_sync_employees_to_desks()
	_sync_stock_visuals()
	_update_day_night_lighting()
	_update_indoor_outdoor_view(true)
	call_deferred("_check_initial_flow")


func _process(delta: float) -> void:
	# Mở Điện thoại / Bảng điều hành / Báo cáo thì thời gian trong game dừng lại
	GameManager.is_paused = _is_any_modal_open()
	_update_indoor_outdoor_view(false)
	_update_animated_doors()
	_update_vehicles(delta)
	_update_pedestrians(delta)
	_update_day_night_lighting()
	if _tap_marker_active or GameManager.nav_active:
		queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if _is_any_modal_open():
		if event is InputEventKey:
			var esc_ev: InputEventKey = event as InputEventKey
			if esc_ev.pressed and not esc_ev.echo and esc_ev.keycode == KEY_ESCAPE:
				if dashboard.visible:
					close_dashboard()
					get_viewport().set_input_as_handled()
				elif phone_ui.visible:
					close_phone()
					get_viewport().set_input_as_handled()
				elif daily_report.visible and not EconomyEngine.is_bankrupt:
					daily_report.visible = false
					_on_daily_report_closed()
					get_viewport().set_input_as_handled()
		return

	if event is InputEventKey:
		var key_ev: InputEventKey = event as InputEventKey
		if key_ev.pressed and not key_ev.echo:
			if key_ev.keycode == KEY_E or key_ev.keycode == KEY_SPACE:
				if not _active_zone_id.is_empty():
					trigger_current_interaction()
					get_viewport().set_input_as_handled()
					return
			elif key_ev.keycode == KEY_P or key_ev.keycode == KEY_TAB:
				open_phone()
				get_viewport().set_input_as_handled()
				return


func _is_any_modal_open() -> bool:
	return (
		(character_creator != null and character_creator.visible)
		or (dashboard != null and dashboard.visible)
		or (daily_report != null and daily_report.visible)
		or (phone_ui != null and phone_ui.visible)
		or (_food_modal != null and _food_modal.visible)
	)


# ==============================================================================
# XÂY DỰNG BẢN ĐỒ KHU PHỐ 5 KHU VỰC (64x40 Ô = 1024x640 PX)
# ==============================================================================

func _build_neighborhood_tilemap() -> void:
	var ts: TileSet = TileSet.new()
	ts.tile_size = Vector2i(TILE_SIZE, TILE_SIZE)
	ts.add_physics_layer(0)

	var tile_textures: Array[ImageTexture] = [
		PlaceholderArt.get_wood_floor(),
		PlaceholderArt.get_brick_wall(),
		PlaceholderArt.get_sidewalk_tile(),
		PlaceholderArt.get_grass_tile(),
		PlaceholderArt.get_road_tile(),
		PlaceholderArt.get_doormat_tile(),
		PlaceholderArt.get_road_plain_tile(),
		PlaceholderArt.get_limezu_room_tile("floor_cream"),
		PlaceholderArt.get_limezu_room_tile("floor_mint"),
		PlaceholderArt.get_limezu_room_tile("wall_wood"),
		PlaceholderArt.get_limezu_room_tile("wall_cream"),
		PlaceholderArt.get_limezu_room_tile("wall_slate"),
	]

	var atlas_img: Image = Image.create_empty(tile_textures.size() * TILE_SIZE, TILE_SIZE, false, Image.FORMAT_RGBA8)
	for i: int in range(tile_textures.size()):
		var src_img: Image = tile_textures[i].get_image()
		atlas_img.blit_rect(src_img, Rect2i(0, 0, TILE_SIZE, TILE_SIZE), Vector2i(i * TILE_SIZE, 0))

	var atlas_tex: ImageTexture = ImageTexture.create_from_image(atlas_img)
	var atlas_src: TileSetAtlasSource = TileSetAtlasSource.new()
	atlas_src.texture = atlas_tex
	atlas_src.texture_region_size = Vector2i(TILE_SIZE, TILE_SIZE)
	var source_id: int = ts.add_source(atlas_src)

	var solid_wall_tiles: Array[int] = [TILE_BRICK, TILE_WALL_WOOD, TILE_WALL_CREAM, TILE_WALL_SLATE]
	for i: int in range(tile_textures.size()):
		var coords: Vector2i = Vector2i(i, 0)
		atlas_src.create_tile(coords)
		if solid_wall_tiles.has(i):
			var tile_data: TileData = atlas_src.get_tile_data(coords, 0)
			tile_data.add_collision_polygon(0)
			tile_data.set_collision_polygon_points(0, 0, PackedVector2Array([
				Vector2(-8.0, -8.0), Vector2(8.0, -8.0), Vector2(8.0, 8.0), Vector2(-8.0, 8.0)
			]))

	ground_layer.tile_set = ts
	wall_layer.tile_set = ts
	ground_layer.clear()
	wall_layer.clear()

	# Bản đồ thị trấn quanh co rộng lớn 96x72 ô: Đại lộ Bắc + Đường nhánh Tây & Đông + Vòng Nam + Công Viên Hồ Nước Trung Tâm!
	for y: int in range(MAP_ROWS):
		for x: int in range(MAP_COLS):
			var cell: Vector2i = Vector2i(x, y)
			var is_h_north: bool = (y >= 22 and y <= 24)
			var is_v_west: bool = (x >= 28 and x <= 30 and y >= 22 and y <= 54)
			var is_v_east: bool = (x >= 68 and x <= 70 and y >= 22 and y <= 54)
			var is_h_south: bool = (y >= 51 and y <= 53 and x >= 28 and x <= 70)
			var is_h_food: bool = (y >= 32 and y <= 33 and x >= 6 and x <= 30)
			var is_h_market: bool = (y >= 28 and y <= 29 and x >= 68 and x <= 90)
			var is_road_center: bool = (
				(y == 23)
				or (y == 52 and x >= 30 and x <= 68)
			)
			var is_road: bool = is_h_north or is_v_west or is_v_east or is_h_south or is_h_food or is_h_market
			# Vỉa hè đá ấm lượn dọc các trục đường & lối đi bộ quanh Công Viên Trung Tâm
			var is_sidewalk: bool = (
				(y >= 19 and y <= 26 and x >= 4 and x <= 92)
				or (x >= 26 and x <= 32 and y >= 19 and y <= 56)
				or (x >= 66 and x <= 72 and y >= 19 and y <= 56)
				or (y >= 49 and y <= 56 and x >= 26 and x <= 72)
				or (y >= 30 and y <= 36 and x >= 5 and x <= 32)
				or (y >= 26 and y <= 32 and x >= 66 and x <= 91)
				# Lối đi bộ hình dấu + và vòng quảng trường giữa Công Viên Trung Tâm
				or (x >= 47 and x <= 50 and y >= 25 and y <= 51)
				or (y >= 38 and y <= 40 and x >= 31 and x <= 67)
				or (x >= 42 and x <= 55 and y >= 34 and y <= 44)
			)
			if is_road_center:
				ground_layer.set_cell(cell, source_id, Vector2i(TILE_ROAD, 0))
			elif is_road:
				ground_layer.set_cell(cell, source_id, Vector2i(TILE_ROAD_PLAIN, 0))
			elif is_sidewalk:
				ground_layer.set_cell(cell, source_id, Vector2i(TILE_SIDEWALK, 0))
			else:
				ground_layer.set_cell(cell, source_id, Vector2i(TILE_GRASS, 0))

	# 1. PHÒNG TRỌ CỦA BẠN (Ngõ Tây Bắc: cols 6..21, rows 6..17)
	_build_room_footprint(source_id, 6, 21, 6, 17, 13, 14, "bottom", TILE_WOOD, TILE_WALL_WOOD)

	# 2. CỬA HÀNG / VĂN PHÒNG (Đại lộ Đông Bắc: cols 44..72, rows 6..19)
	_build_room_footprint(source_id, 44, 72, 6, 19, 57, 59, "bottom", TILE_FLOOR_CREAM, TILE_WALL_WOOD)

	# 3. QUÁN ĂN CÔ BA (Góc Phố Ẩm Thực Tây Nam: cols 6..23, rows 36..48)
	_build_room_footprint(source_id, 6, 23, 36, 48, 13, 15, "top", TILE_FLOOR_MINT, TILE_WALL_CREAM)

	# 4. CHUNG CƯ HẠNH PHÚC (Quảng Trường Nam: cols 38..56, rows 56..68)
	_build_room_footprint(source_id, 38, 56, 56, 68, 46, 48, "top", TILE_SIDEWALK, TILE_WALL_SLATE)

	# 5. CHỢ ĐẦU MỐI NHẬP HÀNG (Khu Chợ Sỉ Phía Đông: cols 74..90, rows 32..46)
	_build_room_footprint(source_id, 74, 90, 32, 46, 81, 83, "top", TILE_WOOD, TILE_BRICK)


func _build_pathfinding_grid() -> void:
	_astar = AStarGrid2D.new()
	_astar.region = Rect2i(0, 0, MAP_COLS, MAP_ROWS)
	_astar.cell_size = Vector2(float(TILE_SIZE), float(TILE_SIZE))
	_astar.offset = Vector2(float(TILE_SIZE) * 0.5, float(TILE_SIZE) * 0.5)
	_astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_astar.update()

	# Đánh dấu tất cả tường nhà là vật cản (cửa ra vào vẫn đi qua được!)
	for cell: Vector2i in wall_layer.get_used_cells():
		if _astar.is_in_boundsv(cell):
			_astar.set_point_solid(cell, true)

	# Đánh dấu Hồ Nước Công Viên Trung Tâm là vật cản để nhân vật đi vòng quanh hồ
	for py: int in range(35, 42):
		for px: int in range(44, 55):
			var pcell: Vector2i = Vector2i(px, py)
			if _astar.is_in_boundsv(pcell):
				_astar.set_point_solid(pcell, true)


func auto_walk_to_location(location_id: String) -> void:
	if not GameManager.LOCATIONS.has(location_id):
		return
	var loc: Dictionary = GameManager.LOCATIONS[location_id] as Dictionary
	GameManager.set_navigation_to_location(location_id)
	auto_walk_to_world_point(loc["pos"] as Vector2, str(loc["name"]))


func auto_walk_to_world_point(target_world: Vector2, label: String) -> void:
	if _astar == null or player == null:
		return
	var start_cell: Vector2i = Vector2i(
		clampi(int(player.global_position.x / float(TILE_SIZE)), 0, MAP_COLS - 1),
		clampi(int(player.global_position.y / float(TILE_SIZE)), 0, MAP_ROWS - 1)
	)
	var end_cell: Vector2i = Vector2i(
		clampi(int(target_world.x / float(TILE_SIZE)), 0, MAP_COLS - 1),
		clampi(int(target_world.y / float(TILE_SIZE)), 0, MAP_ROWS - 1)
	)

	# Nếu điểm người chơi ghim trúng tường hoặc hồ nước -> tìm ô đi được gần nhất xung quanh
	if _astar.is_point_solid(end_cell):
		var found: bool = false
		for radius: int in range(1, 8):
			for dy: int in range(-radius, radius + 1):
				for dx: int in range(-radius, radius + 1):
					var cand: Vector2i = end_cell + Vector2i(dx, dy)
					if _astar.is_in_boundsv(cand) and not _astar.is_point_solid(cand):
						end_cell = cand
						found = true
						break
				if found:
					break
			if found:
				break

	var raw_path: PackedVector2Array = _astar.get_point_path(start_cell, end_cell)
	var waypoints: Array[Vector2] = []
	for pt: Vector2 in raw_path:
		waypoints.append(pt)
	if waypoints.is_empty():
		waypoints.append(target_world)

	GameManager.nav_active = true
	GameManager.nav_target_pos = target_world
	GameManager.nav_label = label
	EventBus.navigation_target_changed.emit(target_world, label, true)
	player.can_move = true
	player.follow_path(waypoints)
	EventBus.notification_pushed.emit(
		"Nhân vật đang tự di chuyển tới %s... (Chạm màn hình nếu muốn dừng)" % label,
		"info"
	)


func _build_room_footprint(
	source_id: int,
	x0: int,
	x1: int,
	y0: int,
	y1: int,
	door_x0: int,
	door_x1: int,
	door_side: String,
	floor_tile: int,
	wall_tile: int = TILE_BRICK
) -> void:
	for y: int in range(y0, y1 + 1):
		for x: int in range(x0, x1 + 1):
			var cell: Vector2i = Vector2i(x, y)
			ground_layer.set_cell(cell, source_id, Vector2i(floor_tile, 0))
			var is_border: bool = (x == x0 or x == x1 or y == y0 or y == y1)
			var is_door: bool = (
				(door_side == "bottom" and y == y1 and x >= door_x0 and x <= door_x1)
				or (door_side == "top" and y == y0 and x >= door_x0 and x <= door_x1)
			)
			if is_border and not is_door:
				wall_layer.set_cell(cell, source_id, Vector2i(wall_tile, 0))
			elif is_door:
				ground_layer.set_cell(cell, source_id, Vector2i(floor_tile, 0))


# ==============================================================================
# NỘI THẤT & VÙNG TƯƠNG TÁC TẬN NƠI
# ==============================================================================

func _setup_furniture_and_zones() -> void:
	boss_desk.position = Vector2(268.0, 146.0)
	var cash_counter_node: Node2D = cash_counter_sprite.get_parent() as Node2D
	if cash_counter_node != null:
		cash_counter_node.position = Vector2(840.0, 232.0)
	boss_desk_sprite.texture = PlaceholderArt.get_laptop_desk_texture()
	cash_counter_sprite.texture = PlaceholderArt.get_cash_counter()
	desk_prompt.visible = false
	_zone_prompts["ban_dieu_hanh"] = desk_prompt

	# 1. Giường ngủ trong Phòng Trọ (Đi ngủ kết thúc ngày)
	_create_interactive_station(
		"giuong_ngu",
		PlaceholderArt.get_bed_texture(),
		Vector2(148.0, 154.0),
		Vector2(22.0, 24.0),
		Vector2(0.0, 2.0),
		36.0,
		"Đi Ngủ (Hết Ngày)"
	)

	# 2. Vùng nhận giao hàng tại Cửa Hàng / Văn Phòng
	_create_zone_trigger_only("cua_hang", Vector2(928.0, 240.0), 48.0, "Giao Hàng Văn Phòng")

	# 3. Quán Ăn Cô Ba (Lấy đơn giao đồ ăn)
	_create_interactive_station(
		"quan_co_ba",
		PlaceholderArt.get_food_stall_texture(),
		Vector2(232.0, 660.0),
		Vector2(28.0, 16.0),
		Vector2(0.0, 2.0),
		44.0,
		"Quán Ăn Cô Ba"
	)

	# 4. Sảnh Chung Cư Hạnh Phúc (Điểm giao hàng cho khách)
	_create_interactive_station(
		"chung_cu",
		PlaceholderArt.get_apartment_gate_texture(),
		Vector2(752.0, 960.0),
		Vector2(26.0, 16.0),
		Vector2(0.0, 2.0),
		44.0,
		"Chung Cư Hạnh Phúc"
	)

	# 5. Chợ Đầu Mối Nhập Hàng (Nhập hàng tận gốc / Lấy đơn giao vật tư)
	_create_interactive_station(
		"cho_dau_moi",
		PlaceholderArt.get_market_stall_texture(),
		Vector2(1312.0, 624.0),
		Vector2(28.0, 16.0),
		Vector2(0.0, 2.0),
		44.0,
		"Chợ Đầu Mối"
	)

	# 6. Xe Đẩy Đồ Ăn Vỉa Hè gần Công Viên Trung Tâm (Mua bánh mì, trà đá, cà phê, phở hồi thể lực!)
	var cart_tex: Texture2D = PlaceholderArt.get_kenney_city_tile(34, 14, 2, 2)
	if cart_tex == null:
		cart_tex = PlaceholderArt.get_food_stall_texture()
	_create_interactive_station(
		"quan_via_he",
		cart_tex,
		Vector2(560.0, 338.0),
		Vector2(26.0, 16.0),
		Vector2(0.0, 4.0),
		44.0,
		"Quán Vỉa Hè (Mua Đồ Ăn)"
	)

	# Bàn làm việc nhân viên được sinh động trong _sync_employees_to_desks() theo đúng số lượng đã mua!

	# Kệ trưng bày sản phẩm trong Cửa Hàng (3 mẫu kệ LimeZu khác nhau)
	var shelf_textures: Array[Texture2D] = [
		PlaceholderArt.get_product_shelf(),
		PlaceholderArt.get_limezu_decor("shelf_2"),
		PlaceholderArt.get_limezu_decor("shelf_3"),
	]
	for si: int in range(SHELF_POSITIONS.size()):
		var stex: Texture2D = shelf_textures[si] if shelf_textures[si] != null else PlaceholderArt.get_product_shelf()
		_create_static_prop(stex, SHELF_POSITIONS[si], Vector2(26.0, 14.0), Vector2(0.0, 6.0))

	# === 1. CỬA RA VÀO LIMEZU CÓ HIỆU ỨNG ĐÓNG/MỞ TỰ ĐỘNG CHO CẢ 5 TÒA NHÀ ===
	_create_animated_door("phong_tro", "swing_wood", Vector2(224.0, 276.0))          # Cửa gỗ đôi mở bản lề (Phòng Trọ)
	_create_animated_door("cua_hang", "slide_glass", Vector2(936.0, 308.0))          # Cửa kính trượt tự động (Cửa Hàng)
	_create_animated_door("quan_co_ba", "swing_wood_glass", Vector2(232.0, 584.0))   # Cửa gỗ kính mở bản lề (Quán Cô Ba)
	_create_animated_door("chung_cu", "slide_lobby", Vector2(760.0, 904.0))          # Cửa kính trượt sảnh (Chung Cư)
	_create_animated_door("cho_dau_moi", "shutter", Vector2(1320.0, 520.0))          # Cửa cuốn kim loại kéo lên (Chợ Đầu Mối)

	# === 2. FULL NỘI THẤT PHÒNG TRỌ CỦA BẠN ===
	_place_floor_decor("rug_red", Vector2(216.0, 212.0), 1)
	_place_floor_decor("window_curtain", Vector2(216.0, 108.0), 2)
	_place_floor_decor("painting_land", Vector2(308.0, 108.0), 2)
	_place_floor_decor("pinboard", Vector2(272.0, 116.0), 2)
	_place_ysort_decor("wardrobe", Vector2(124.0, 138.0))
	_place_ysort_decor("lamp_red", Vector2(186.0, 152.0))
	_place_ysort_decor("chair_wood", Vector2(272.0, 182.0))
	_place_ysort_decor("potted_plant", Vector2(326.0, 142.0))
	_place_ysort_decor("bookshelf", Vector2(316.0, 208.0))
	_place_ysort_decor("tv_wall", Vector2(130.0, 206.0))

	# === 3. FULL NỘI THẤT CỬA HÀNG / VĂN PHÒNG ===
	_place_floor_decor("rug_blue", Vector2(928.0, 224.0), 1)
	_place_floor_decor("rug_green", Vector2(1096.0, 212.0), 1)
	_place_floor_decor("window_glass", Vector2(780.0, 108.0), 2)
	_place_floor_decor("window_glass", Vector2(936.0, 108.0), 2)
	_place_floor_decor("window_glass", Vector2(1080.0, 108.0), 2)
	_place_floor_decor("world_map", Vector2(856.0, 112.0), 2)
	_place_floor_decor("whiteboard", Vector2(1008.0, 112.0), 2)
	_place_ysort_decor("locker", Vector2(734.0, 142.0))
	_place_ysort_decor("potted_plant", Vector2(756.0, 150.0))
	_place_ysort_decor("potted_plant", Vector2(1136.0, 150.0))
	_place_ysort_decor("store_fridge", Vector2(780.0, 224.0))
	_place_ysort_decor("sofa_pink", Vector2(1112.0, 192.0))

	# === 4. FULL NỘI THẤT QUÁN ĂN CÔ BA ===
	_place_floor_decor("rug_red", Vector2(240.0, 694.0), 1)
	_place_floor_decor("window_wood", Vector2(160.0, 596.0), 2)
	_place_floor_decor("window_wood", Vector2(320.0, 596.0), 2)
	_place_ysort_decor("hearth_stove", Vector2(186.0, 636.0))
	_place_ysort_decor("store_fridge", Vector2(324.0, 636.0))
	_place_ysort_decor("dining_table", Vector2(162.0, 706.0))
	_place_ysort_decor("dining_table", Vector2(240.0, 728.0))
	_place_ysort_decor("dining_table", Vector2(316.0, 706.0))
	_place_floor_decor("food_plate_1", Vector2(156.0, 698.0), 6)
	_place_floor_decor("food_plate_2", Vector2(240.0, 720.0), 6)
	_place_floor_decor("food_plate_3", Vector2(316.0, 698.0), 6)
	_place_ysort_decor("chair_wood", Vector2(140.0, 710.0))
	_place_ysort_decor("chair_wood", Vector2(338.0, 710.0))
	_place_ysort_decor("potted_plant", Vector2(124.0, 636.0))

	# === 5. FULL NỘI THẤT SẢNH CHUNG CƯ HẠNH PHÚC ===
	_place_floor_decor("rug_blue", Vector2(752.0, 1008.0), 1)
	_place_floor_decor("mailboxes", Vector2(672.0, 936.0), 2)
	_place_floor_decor("painting_trio", Vector2(828.0, 932.0), 2)
	_place_ysort_decor("reception_desk", Vector2(824.0, 976.0))
	_place_ysort_decor("sofa_grey", Vector2(676.0, 1028.0))
	_place_ysort_decor("sofa_grey", Vector2(822.0, 1028.0))
	_place_ysort_decor("mirror_tall", Vector2(638.0, 972.0))
	_place_ysort_decor("palm_tree", Vector2(640.0, 1052.0))
	_place_ysort_decor("palm_tree", Vector2(862.0, 1052.0))

	# === 6. FULL NỘI THẤT CHỢ ĐẦU MỐI NHẬP HÀNG ===
	_place_ysort_decor("market_shelf", Vector2(1236.0, 576.0))
	_place_ysort_decor("market_shelf", Vector2(1392.0, 576.0))
	_place_ysort_decor("market_jars", Vector2(1246.0, 650.0))
	_place_ysort_decor("crates_pile", Vector2(1320.0, 668.0))
	_place_ysort_decor("crates_pile", Vector2(1392.0, 658.0))
	_place_ysort_decor("potted_plant", Vector2(1220.0, 620.0))

	# Hồ nước xanh trong & bãi cỏ Công Viên Trung Tâm (giữa thị trấn, tạo điểm nhấn nên thơ!)
	var pond_border: ColorRect = ColorRect.new()
	pond_border.position = Vector2(716.0, 572.0)
	pond_border.size = Vector2(148.0, 92.0)
	pond_border.color = Color("#8c7355")
	pond_border.z_index = 1
	pond_border.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(pond_border)

	var pond_water: ColorRect = ColorRect.new()
	pond_water.position = Vector2(722.0, 578.0)
	pond_water.size = Vector2(136.0, 80.0)
	pond_water.color = Color("#38bdf8")
	pond_water.z_index = 1
	pond_water.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(pond_water)

	var pond_hi: ColorRect = ColorRect.new()
	pond_hi.position = Vector2(734.0, 590.0)
	pond_hi.size = Vector2(56.0, 14.0)
	pond_hi.color = Color("#7dd3fc")
	pond_hi.z_index = 1
	pond_hi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(pond_hi)

	# Các thùng hàng tồn kho phụ tại Cửa Hàng / Văn Phòng (còn trong Phòng Trọ sẽ hiển thị từng mặt hàng thực tế!)
	var box_positions: Array[Vector2] = [
		Vector2(752.0, 248.0),
		Vector2(772.0, 254.0),
	]
	for bpos: Vector2 in box_positions:
		var box_spr: Sprite2D = Sprite2D.new()
		box_spr.texture = PlaceholderArt.get_shipping_box()
		box_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		box_spr.position = bpos
		y_sort_entities.add_child(box_spr)
		_stock_box_sprites.append(box_spr)

	# Cây cổ thụ tán tròn Stardew Valley rải quanh công viên & các con đường quanh co
	var tree_positions: Array[Vector2] = [
		Vector2(56.0, 140.0), Vector2(56.0, 260.0), Vector2(392.0, 140.0), Vector2(460.0, 140.0),
		Vector2(560.0, 140.0), Vector2(640.0, 140.0), Vector2(1210.0, 140.0), Vector2(1340.0, 140.0),
		Vector2(56.0, 620.0), Vector2(56.0, 740.0), Vector2(420.0, 620.0), Vector2(420.0, 720.0),
		Vector2(580.0, 500.0), Vector2(640.0, 500.0), Vector2(960.0, 500.0), Vector2(1010.0, 640.0),
		Vector2(580.0, 730.0), Vector2(960.0, 730.0), Vector2(540.0, 940.0), Vector2(960.0, 940.0),
		Vector2(1480.0, 580.0), Vector2(1480.0, 700.0),
	]
	for tpos: Vector2 in tree_positions:
		_create_static_prop(PlaceholderArt.get_tree_texture(), tpos, Vector2(12.0, 10.0), Vector2(0.0, 12.0))

	var lamp_positions: Array[Vector2] = [
		Vector2(160.0, 342.0), Vector2(380.0, 342.0), Vector2(620.0, 342.0), Vector2(860.0, 342.0),
		Vector2(1140.0, 342.0), Vector2(1380.0, 342.0),
		Vector2(432.0, 520.0), Vector2(432.0, 760.0), Vector2(1072.0, 520.0), Vector2(1072.0, 760.0),
		Vector2(620.0, 816.0), Vector2(880.0, 816.0), Vector2(704.0, 558.0), Vector2(876.0, 670.0),
	]
	for lpos: Vector2 in lamp_positions:
		var lamp: Sprite2D = Sprite2D.new()
		lamp.texture = PlaceholderArt.get_street_lamp_texture()
		lamp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		lamp.position = lpos
		y_sort_entities.add_child(lamp)

		var light: PointLight2D = PointLight2D.new()
		light.texture = PlaceholderArt.get_light_glow_texture()
		light.texture_scale = 2.6
		light.color = Color("#ffd166")
		light.energy = 0.0
		light.position = Vector2(0.0, -14.0)
		lamp.add_child(light)
		_night_lights.append(light)

	# Đạo cụ vỉa hè (sọt trái cây, xe đẩy đồ ăn, thùng rác, hòm thư, trụ cứu hỏa)
	var street_props: Array[Dictionary] = [
		{"c": 15, "r": 13, "w": 1, "h": 1, "pos": Vector2(112.0, 304.0)},
		{"c": 12, "r": 15, "w": 1, "h": 1, "pos": Vector2(724.0, 336.0)},
		{"c": 15, "r": 14, "w": 1, "h": 1, "pos": Vector2(680.0, 876.0)},
		{"c": 34, "r": 14, "w": 2, "h": 2, "pos": Vector2(328.0, 560.0)},
		{"c": 10, "r": 18, "w": 1, "h": 1, "pos": Vector2(160.0, 566.0)},
		{"c": 11, "r": 18, "w": 1, "h": 1, "pos": Vector2(178.0, 566.0)},
		{"c": 10, "r": 18, "w": 1, "h": 1, "pos": Vector2(1228.0, 500.0)},
		{"c": 11, "r": 18, "w": 1, "h": 1, "pos": Vector2(1246.0, 500.0)},
		{"c": 12, "r": 18, "w": 1, "h": 1, "pos": Vector2(1264.0, 500.0)},
		{"c": 14, "r": 15, "w": 2, "h": 2, "pos": Vector2(1400.0, 496.0)},
	]
	for sp: Dictionary in street_props:
		var ktex: ImageTexture = PlaceholderArt.get_kenney_city_tile(int(sp["c"]), int(sp["r"]), int(sp["w"]), int(sp["h"]))
		if ktex != null:
			var kspr: Sprite2D = Sprite2D.new()
			kspr.texture = ktex
			kspr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			kspr.position = sp["pos"] as Vector2
			y_sort_entities.add_child(kspr)

	# Bụi hoa nhiều màu & ghế gỗ công viên quanh hồ nước & vỉa hè
	var flower_spots: Array[Vector2] = [
		Vector2(104.0, 296.0), Vector2(342.0, 296.0), Vector2(496.0, 196.0), Vector2(604.0, 196.0),
		Vector2(704.0, 558.0), Vector2(880.0, 558.0), Vector2(704.0, 678.0), Vector2(880.0, 678.0),
		Vector2(640.0, 620.0), Vector2(940.0, 620.0), Vector2(540.0, 560.0), Vector2(1010.0, 560.0),
		Vector2(104.0, 560.0), Vector2(380.0, 560.0), Vector2(616.0, 882.0), Vector2(900.0, 882.0),
		Vector2(1188.0, 500.0), Vector2(1446.0, 500.0),
	]
	for fi: int in range(flower_spots.size()):
		var flw: Sprite2D = Sprite2D.new()
		flw.texture = PlaceholderArt.get_flower_patch_texture(fi)
		flw.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		flw.position = flower_spots[fi]
		y_sort_entities.add_child(flw)

	var bench_spots: Array[Vector2] = [
		Vector2(790.0, 554.0),
		Vector2(790.0, 682.0),
		Vector2(666.0, 620.0),
		Vector2(912.0, 620.0),
		Vector2(308.0, 326.0),
		Vector2(820.0, 336.0),
	]
	for b_pos: Vector2 in bench_spots:
		var bench: Sprite2D = Sprite2D.new()
		bench.texture = PlaceholderArt.get_park_bench_texture()
		bench.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		bench.position = b_pos
		y_sort_entities.add_child(bench)


func _setup_atmosphere_and_traffic() -> void:
	# 1. Chu kỳ ánh sáng Ngày -> Hoàng hôn -> Tối
	_day_modulate = CanvasModulate.new()
	_day_modulate.color = Color(1.0, 1.0, 1.0, 1.0)
	add_child(_day_modulate)

	# Đèn vàng ấm tỏa ra từ trong phòng & từ mặt tiền 5 tòa nhà khi chiều/tối
	var indoor_lamp_spots: Array[Vector2] = [
		Vector2(216.0, 182.0),
		Vector2(860.0, 182.0),
		Vector2(1040.0, 182.0),
		Vector2(232.0, 660.0),
		# Ánh đèn ấm hắt ra vỉa hè từ cửa sổ 5 tòa nhà
		Vector2(224.0, 276.0),
		Vector2(936.0, 308.0),
		Vector2(232.0, 584.0),
		Vector2(760.0, 904.0),
		Vector2(1320.0, 520.0),
	]
	for spot: Vector2 in indoor_lamp_spots:
		var room_light: PointLight2D = PointLight2D.new()
		room_light.texture = PlaceholderArt.get_light_glow_texture()
		room_light.texture_scale = 3.2
		room_light.color = Color("#ffe4a0")
		room_light.energy = 0.0
		room_light.position = spot
		add_child(room_light)
		_night_lights.append(room_light)

	# Cánh hoa bay nhẹ ban ngày / Đom đóm vàng lấp lánh ban đêm (Stardew Valley ambience)
	_ambient_particles = CPUParticles2D.new()
	_ambient_particles.position = Vector2(float(MAP_PIXEL_SIZE.x) * 0.5, float(MAP_PIXEL_SIZE.y) * 0.5)
	_ambient_particles.z_index = 20
	_ambient_particles.amount = 36
	_ambient_particles.lifetime = 6.5
	_ambient_particles.preprocess = 3.0
	_ambient_particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_ambient_particles.emission_rect_extents = Vector2(float(MAP_PIXEL_SIZE.x) * 0.5, float(MAP_PIXEL_SIZE.y) * 0.5)
	_ambient_particles.direction = Vector2(0.8, 0.5)
	_ambient_particles.spread = 35.0
	_ambient_particles.gravity = Vector2(2.0, 4.0)
	_ambient_particles.initial_velocity_min = 6.0
	_ambient_particles.initial_velocity_max = 16.0
	_ambient_particles.scale_amount_min = 2.0
	_ambient_particles.scale_amount_max = 3.5
	_ambient_particles.color = Color("#fbcfe8")
	add_child(_ambient_particles)

	# 2. Khói trắng bốc lên nghi ngút từ nồi phở Quán Ăn Cô Ba
	var steam: CPUParticles2D = CPUParticles2D.new()
	steam.position = Vector2(228.0, 654.0)
	steam.z_index = 12
	steam.amount = 10
	steam.lifetime = 1.6
	steam.direction = Vector2(0.0, -1.0)
	steam.spread = 22.0
	steam.gravity = Vector2(0.0, -8.0)
	steam.initial_velocity_min = 8.0
	steam.initial_velocity_max = 15.0
	steam.scale_amount_min = 2.0
	steam.scale_amount_max = 4.0
	steam.color = Color(1.0, 1.0, 1.0, 0.55)
	add_child(steam)

	# 3. Vạch kẻ ngựa vằn sang đường trên Đại lộ Bắc & Đường Vòng Nam
	for cx: float in [224.0, 784.0, 936.0, 1320.0]:
		for i: int in range(4):
			var zebra: ColorRect = ColorRect.new()
			zebra.position = Vector2(cx - 18.0, 355.0 + float(i) * 11.0)
			zebra.size = Vector2(36.0, 5.0)
			zebra.color = Color(0.95, 0.96, 0.98, 0.72)
			zebra.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(zebra)
	for cx2: float in [760.0]:
		for i2: int in range(4):
			var zebra2: ColorRect = ColorRect.new()
			zebra2.position = Vector2(cx2 - 18.0, 819.0 + float(i2) * 11.0)
			zebra2.size = Vector2(36.0, 5.0)
			zebra2.color = Color(0.95, 0.96, 0.98, 0.72)
			zebra2.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(zebra2)

	# 4. Hệ thống giao thông đa dạng chạy ĐÚNG LÀN ĐƯỜNG trên TẤT CẢ các trục đường ngang & dọc!
	var vehicle_configs: Array[Dictionary] = [
		# Đại lộ Bắc: làn trên (y=364) đi Tây, làn dưới (y=388) đi Đông (đúng luật tay phải!)
		{"axis": "h", "x": 180.0, "y": 364.0, "speed": -180.0, "variant": 0, "min": -48.0, "max": 1584.0},
		{"axis": "h", "x": 640.0, "y": 364.0, "speed": -145.0, "variant": 4, "min": -48.0, "max": 1584.0}, # Xe buýt
		{"axis": "h", "x": 1240.0, "y": 364.0, "speed": -165.0, "variant": 3, "min": -48.0, "max": 1584.0}, # Xe máy
		{"axis": "h", "x": 260.0, "y": 388.0, "speed": 195.0, "variant": 2, "min": -48.0, "max": 1584.0},
		{"axis": "h", "x": 820.0, "y": 388.0, "speed": 155.0, "variant": 5, "min": -48.0, "max": 1584.0}, # Xe tải
		{"axis": "h", "x": 1340.0, "y": 388.0, "speed": 170.0, "variant": 1, "min": -48.0, "max": 1584.0},
		# Đường Vòng Nam (x = 464..1104): làn trên đi Tây, làn dưới đi Đông
		{"axis": "h", "x": 960.0, "y": 828.0, "speed": -160.0, "variant": 2, "min": 464.0, "max": 1104.0},
		{"axis": "h", "x": 580.0, "y": 852.0, "speed": 150.0, "variant": 4, "min": 464.0, "max": 1104.0}, # Xe buýt
		# Đường Nhánh Tây (y = 376..840): làn trái (x=460) đi Nam, làn phải (x=484) đi Bắc
		{"axis": "v", "x": 460.0, "y": 460.0, "speed": 155.0, "variant": 0, "min": 376.0, "max": 840.0},
		{"axis": "v", "x": 484.0, "y": 740.0, "speed": -165.0, "variant": 1, "min": 376.0, "max": 840.0},
		# Đường Nhánh Đông (y = 376..840): làn trái (x=1100) đi Nam, làn phải (x=1124) đi Bắc
		{"axis": "v", "x": 1100.0, "y": 500.0, "speed": 160.0, "variant": 2, "min": 376.0, "max": 840.0},
		{"axis": "v", "x": 1124.0, "y": 700.0, "speed": -150.0, "variant": 0, "min": 376.0, "max": 840.0},
	]
	for cfg: Dictionary in vehicle_configs:
		var spr: Sprite2D = Sprite2D.new()
		var axis: String = str(cfg["axis"])
		var spd: float = float(cfg["speed"])
		if axis == "h":
			spr.texture = PlaceholderArt.get_vehicle_texture(int(cfg["variant"]))
			spr.flip_h = spd < 0.0
		else:
			spr.texture = PlaceholderArt.get_vertical_vehicle_texture(int(cfg["variant"]), spd > 0.0)
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		spr.position = Vector2(float(cfg["x"]), float(cfg["y"]))
		y_sort_entities.add_child(spr)
		_vehicles.append({
			"node": spr,
			"axis": axis,
			"speed": spd,
			"min": float(cfg["min"]),
			"max": float(cfg["max"]),
		})

	# 5. Người dân NPC đa dạng đi bộ dạo phố, tản bộ quanh Công Viên Hồ Nước & trước cửa hàng!
	var ped_routes: Array[Array] = [
		[Vector2(120.0, 336.0), Vector2(420.0, 336.0)],
		[Vector2(520.0, 336.0), Vector2(1040.0, 336.0)],
		[Vector2(1140.0, 336.0), Vector2(1420.0, 336.0)],
		[Vector2(120.0, 412.0), Vector2(420.0, 412.0)],
		[Vector2(520.0, 412.0), Vector2(1040.0, 412.0)],
		[Vector2(692.0, 558.0), Vector2(886.0, 558.0), Vector2(886.0, 676.0), Vector2(692.0, 676.0)], # Đi bộ vòng quanh hồ công viên
		[Vector2(886.0, 676.0), Vector2(692.0, 676.0), Vector2(692.0, 558.0), Vector2(886.0, 558.0)], # Đi bộ ngược chiều quanh hồ
		[Vector2(520.0, 796.0), Vector2(1020.0, 796.0)],
		[Vector2(520.0, 876.0), Vector2(1020.0, 876.0)],
		[Vector2(120.0, 560.0), Vector2(410.0, 560.0)], # Phố ẩm thực Quán Cô Ba
		[Vector2(1160.0, 498.0), Vector2(1420.0, 498.0)], # Khu Chợ Đầu Mối
		[Vector2(780.0, 420.0), Vector2(780.0, 548.0)], # Lối vào Công Viên
	]
	var tints: Array[Color] = [
		Color(1.0, 1.0, 1.0), Color(0.95, 0.90, 1.0), Color(1.0, 0.95, 0.88), Color(0.90, 1.0, 0.94)
	]
	for pi: int in range(ped_routes.size()):
		var pts: Array = ped_routes[pi]
		var pspr: Sprite2D = Sprite2D.new()
		pspr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		pspr.position = pts[0] as Vector2
		pspr.offset = Vector2(0.0, -6.0)
		pspr.modulate = tints[pi % tints.size()]
		pspr.texture = PlaceholderArt.get_limezu_character_frame(pi % 4, "down", 0)
		y_sort_entities.add_child(pspr)
		_pedestrians.append({
			"node": pspr,
			"char_idx": pi % 4,
			"route": pts,
			"wp_idx": 1 % pts.size(),
			"speed": _rng.randf_range(34.0, 48.0),
			"walk_t": _rng.randf_range(0.0, 2.0),
		})


func _update_vehicles(delta: float) -> void:
	for v: Dictionary in _vehicles:
		var spr: Sprite2D = v["node"] as Sprite2D
		var axis: String = str(v["axis"])
		var spd: float = float(v["speed"])
		var min_v: float = float(v["min"])
		var max_v: float = float(v["max"])
		if axis == "h":
			spr.position.x += spd * delta
			if spd > 0.0 and spr.position.x > max_v:
				spr.position.x = min_v
			elif spd < 0.0 and spr.position.x < min_v:
				spr.position.x = max_v
		else:
			spr.position.y += spd * delta
			if spd > 0.0 and spr.position.y > max_v:
				spr.position.y = min_v
			elif spd < 0.0 and spr.position.y < min_v:
				spr.position.y = max_v


func _update_pedestrians(delta: float) -> void:
	for p: Dictionary in _pedestrians:
		var spr: Sprite2D = p["node"] as Sprite2D
		var route: Array = p["route"] as Array
		var wp_idx: int = int(p["wp_idx"])
		var target: Vector2 = route[wp_idx] as Vector2
		var to_t: Vector2 = target - spr.position
		var spd: float = float(p["speed"])
		if to_t.length() <= 4.0:
			wp_idx = (wp_idx + 1) % route.size()
			p["wp_idx"] = wp_idx
			continue
		var dir: Vector2 = to_t.normalized()
		spr.position += dir * spd * delta
		var wt: float = float(p["walk_t"]) + delta
		p["walk_t"] = wt
		var facing: String = "down"
		if absf(dir.x) >= absf(dir.y):
			facing = "left" if dir.x < 0.0 else "right"
		else:
			facing = "up" if dir.y < 0.0 else "down"
		var frame_i: int = int(floorf(wt * 8.0)) % 6
		var tex: ImageTexture = PlaceholderArt.get_limezu_character_frame(int(p["char_idx"]), facing, frame_i)
		if tex != null:
			spr.texture = tex


func _update_day_night_lighting() -> void:
	if _day_modulate == null:
		return
	var hour_f: float = float(GameManager.current_hour) + float(GameManager.current_minute) / 60.0
	var day_col: Color = Color(1.0, 0.99, 0.96, 1.0)     # Ánh nắng ban ngày ấm nhẹ
	var sunset_col: Color = Color(1.0, 0.84, 0.66, 1.0)  # Hoàng hôn vàng mật ong
	var night_col: Color = Color(0.64, 0.64, 0.80, 1.0)  # Đêm xanh tím dịu ấm cúng (không bị xám lạnh!)

	var target_col: Color = day_col
	var lamp_energy: float = 0.0

	# Chu kỳ 24 giờ: khuya 20:30→05:30, bình minh 05:30→07:00, ban ngày, hoàng hôn 15:30→20:30
	if hour_f >= 20.5 or hour_f < 5.5:
		target_col = night_col
		lamp_energy = 1.05
	elif hour_f < 7.0:
		var td: float = (hour_f - 5.5) / 1.5
		target_col = night_col.lerp(day_col, td)
		lamp_energy = 1.05 * (1.0 - td)
	elif hour_f >= 15.5 and hour_f < 18.0:
		var t: float = (hour_f - 15.5) / 2.5
		target_col = day_col.lerp(sunset_col, t)
		lamp_energy = t * 0.50
	elif hour_f >= 18.0:
		var t2: float = clampf((hour_f - 18.0) / 2.5, 0.0, 1.0)
		target_col = sunset_col.lerp(night_col, t2)
		lamp_energy = 0.50 + t2 * 0.55

	_day_modulate.color = target_col
	for lt: PointLight2D in _night_lights:
		lt.energy = lamp_energy

	if _ambient_particles != null:
		if hour_f >= 18.0 or hour_f < 6.0:
			# Ban đêm -> Đom đóm vàng lấp lánh bay chậm
			_ambient_particles.color = Color("#fde047")
			_ambient_particles.gravity = Vector2(0.0, -3.0)
		else:
			# Ban ngày -> Cánh hoa anh đào hồng nhẹ bay theo gió
			_ambient_particles.color = Color("#fbcfe8")
			_ambient_particles.gravity = Vector2(2.0, 4.0)


func _spawn_floating_cash_text(world_pos: Vector2, amount: float) -> void:
	var lbl: Label = Label.new()
	lbl.z_index = 25
	lbl.position = world_pos + Vector2(-40.0, -24.0)
	lbl.size = Vector2(80.0, 18.0)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.text = EconomyEngine.format_vnd_signed(amount, true)
	lbl.add_theme_font_size_override("font_size", 11)
	lbl.add_theme_color_override("font_color", Color("#4ade80"))
	lbl.add_theme_color_override("font_outline_color", Color("#052e16"))
	lbl.add_theme_constant_override("outline_size", 3)
	add_child(lbl)

	var tw: Tween = create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "position:y", lbl.position.y - 28.0, 1.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, 1.35).set_delay(0.35)
	tw.chain().tween_callback(lbl.queue_free)


func _create_animated_door(building_id: String, style: String, pos: Vector2) -> void:
	var root: Node2D = Node2D.new()
	root.position = pos
	root.z_index = 17
	add_child(root)

	# Khung cửa tối màu gọn gàng lấp kín khoảng hở tường
	var frame_col: Color = Color("#2b1e16") if style.begins_with("swing") else Color("#1e293b")
	var lintel: ColorRect = ColorRect.new()
	lintel.position = Vector2(-20.0, -18.0)
	lintel.size = Vector2(40.0, 3.0)
	lintel.color = frame_col
	lintel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(lintel)

	var left_jamb: ColorRect = ColorRect.new()
	left_jamb.position = Vector2(-20.0, -16.0)
	left_jamb.size = Vector2(4.0, 32.0)
	left_jamb.color = frame_col
	left_jamb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(left_jamb)

	var right_jamb: ColorRect = ColorRect.new()
	right_jamb.position = Vector2(16.0, -16.0)
	right_jamb.size = Vector2(4.0, 32.0)
	right_jamb.color = frame_col
	right_jamb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(right_jamb)

	var entry: Dictionary = {
		"building_id": building_id,
		"style": style,
		"pos": pos,
		"root": root,
		"is_open": false,
		"tween": null,
	}

	if style == "swing_wood" or style == "swing_wood_glass":
		var tex_id: String = "door_wood_leaf" if style == "swing_wood" else "door_wood_glass_leaf"
		var leaf_tex: ImageTexture = PlaceholderArt.get_limezu_decor(tex_id)
		# Cánh trái: bản lề ở mép trái (-16, -16)
		var left_spr: Sprite2D = Sprite2D.new()
		left_spr.texture = leaf_tex
		left_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		left_spr.centered = false
		left_spr.position = Vector2(-16.0, -16.0)
		root.add_child(left_spr)

		# Cánh phải: lật ngang đối xứng, bản lề ở mép phải (+16, -16)
		var right_spr: Sprite2D = Sprite2D.new()
		right_spr.texture = leaf_tex
		right_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		right_spr.centered = false
		right_spr.flip_h = true
		right_spr.offset = Vector2(-16.0, 0.0)
		right_spr.position = Vector2(16.0, -16.0)
		root.add_child(right_spr)

		entry["left"] = left_spr
		entry["right"] = right_spr

	elif style == "slide_glass" or style == "slide_lobby":
		var left_id: String = "door_glass_left" if style == "slide_glass" else "door_lobby_left"
		var right_id: String = "door_glass_right" if style == "slide_glass" else "door_lobby_right"

		var left_spr: Sprite2D = Sprite2D.new()
		left_spr.texture = PlaceholderArt.get_limezu_decor(left_id)
		left_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		left_spr.position = Vector2(-8.0, 0.0)
		root.add_child(left_spr)

		var right_spr: Sprite2D = Sprite2D.new()
		right_spr.texture = PlaceholderArt.get_limezu_decor(right_id)
		right_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		right_spr.position = Vector2(8.0, 0.0)
		root.add_child(right_spr)

		entry["left"] = left_spr
		entry["right"] = right_spr

	elif style == "shutter":
		var shutter_spr: Sprite2D = Sprite2D.new()
		shutter_spr.texture = PlaceholderArt.get_limezu_decor("door_shutter")
		shutter_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		shutter_spr.centered = false
		shutter_spr.position = Vector2(-16.0, -16.0)
		root.add_child(shutter_spr)
		entry["shutter"] = shutter_spr

	_animated_doors.append(entry)


func _update_animated_doors() -> void:
	if player == null or _animated_doors.is_empty():
		return
	var p_pos: Vector2 = player.global_position
	var open_dist: float = 48.0

	for door: Dictionary in _animated_doors:
		var d_pos: Vector2 = door["pos"] as Vector2
		var should_open: bool = p_pos.distance_to(d_pos) <= open_dist

		# Khách hàng / nhân viên đi ngang cửa hàng cũng tự động mở cửa kính
		if not should_open and npc_container != null:
			for child: Node in npc_container.get_children():
				if child is Node2D and (child as Node2D).global_position.distance_to(d_pos) <= 40.0:
					should_open = true
					break

		# Điều chỉnh z_index để không bao giờ che nhân vật khi ở trong nhà
		var root_node: Node2D = door["root"] as Node2D
		var b_id: String = str(door["building_id"])
		root_node.z_index = 4 if _current_interior_id == b_id else 17

		if should_open == bool(door["is_open"]):
			continue

		door["is_open"] = should_open
		var old_tw: Tween = door["tween"] as Tween
		if old_tw != null and old_tw.is_valid():
			old_tw.kill()

		var tw: Tween = create_tween()
		tw.set_parallel(true)
		tw.set_trans(Tween.TRANS_CUBIC)
		tw.set_ease(Tween.EASE_OUT if should_open else Tween.EASE_IN_OUT)
		var dur: float = 0.22 if should_open else 0.28
		var style: String = str(door["style"])

		if style == "swing_wood" or style == "swing_wood_glass":
			var left_spr: Sprite2D = door["left"] as Sprite2D
			var right_spr: Sprite2D = door["right"] as Sprite2D
			var target_sx: float = 0.14 if should_open else 1.0
			tw.tween_property(left_spr, "scale:x", target_sx, dur)
			tw.tween_property(right_spr, "scale:x", target_sx, dur)
		elif style == "slide_glass" or style == "slide_lobby":
			var left_spr: Sprite2D = door["left"] as Sprite2D
			var right_spr: Sprite2D = door["right"] as Sprite2D
			var lx: float = -21.0 if should_open else -8.0
			var rx: float = 21.0 if should_open else 8.0
			var alpha: float = 0.55 if should_open else 1.0
			tw.tween_property(left_spr, "position:x", lx, dur)
			tw.tween_property(right_spr, "position:x", rx, dur)
			tw.tween_property(left_spr, "modulate:a", alpha, dur)
			tw.tween_property(right_spr, "modulate:a", alpha, dur)
		elif style == "shutter":
			var shutter_spr: Sprite2D = door["shutter"] as Sprite2D
			var target_sy: float = 0.18 if should_open else 1.0
			tw.tween_property(shutter_spr, "scale:y", target_sy, dur)

		door["tween"] = tw


func _place_floor_decor(prop_id: String, pos: Vector2, z_val: int = 1) -> void:
	var tex: ImageTexture = PlaceholderArt.get_limezu_decor(prop_id)
	if tex == null:
		return
	var spr: Sprite2D = Sprite2D.new()
	spr.texture = tex
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.position = pos
	spr.z_index = z_val
	add_child(spr)


func _place_ysort_decor(prop_id: String, pos: Vector2) -> void:
	var tex: ImageTexture = PlaceholderArt.get_limezu_decor(prop_id)
	if tex == null:
		return
	var spr: Sprite2D = Sprite2D.new()
	spr.texture = tex
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.position = pos
	y_sort_entities.add_child(spr)


func _create_interactive_station(
	zone_id: String,
	tex: Texture2D,
	pos: Vector2,
	col_size: Vector2,
	col_offset: Vector2,
	interact_radius: float,
	prompt_text: String
) -> void:
	var body: StaticBody2D = _create_static_prop(tex, pos, col_size, col_offset)
	var area: Area2D = Area2D.new()
	area.input_pickable = true
	var col: CollisionShape2D = CollisionShape2D.new()
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = interact_radius
	col.shape = circle
	col.position = Vector2(0.0, 6.0)
	area.add_child(col)
	body.add_child(area)

	var lbl: Label = _create_floating_prompt(prompt_text, Vector2(-60.0, -30.0))
	body.add_child(lbl)
	_zone_prompts[zone_id] = lbl

	area.body_entered.connect(func(b: Node) -> void: _on_zone_entered(zone_id, b))
	area.body_exited.connect(func(b: Node) -> void: _on_zone_exited(zone_id, b))


func _create_zone_trigger_only(zone_id: String, pos: Vector2, radius: float, prompt_text: String) -> void:
	var area: Area2D = Area2D.new()
	area.position = pos
	var col: CollisionShape2D = CollisionShape2D.new()
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = radius
	col.shape = circle
	area.add_child(col)

	var lbl: Label = _create_floating_prompt(prompt_text, Vector2(-60.0, -24.0))
	area.add_child(lbl)
	_zone_prompts[zone_id] = lbl

	area.body_entered.connect(func(b: Node) -> void: _on_zone_entered(zone_id, b))
	area.body_exited.connect(func(b: Node) -> void: _on_zone_exited(zone_id, b))
	y_sort_entities.add_child(area)


func _create_floating_prompt(text_val: String, pos_offset: Vector2) -> Label:
	var lbl: Label = Label.new()
	lbl.visible = false
	lbl.z_index = 14
	lbl.position = pos_offset
	lbl.size = Vector2(120.0, 16.0)
	lbl.text = text_val
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 8)
	lbl.add_theme_color_override("font_color", Color("#fde047"))
	lbl.add_theme_color_override("font_outline_color", Color("#11131a"))
	lbl.add_theme_constant_override("outline_size", 2)
	return lbl


func _setup_building_roofs_and_mask() -> void:
	# 1. Tạo ngoại thất tòa nhà hoàn chỉnh bằng Kenney Roguelike Modern City (mái, mặt tiền kính/gạch, cửa sổ, điều hòa, mái hiên)
	for bid_var: Variant in BUILDINGS.keys():
		var bid: String = str(bid_var)
		var binfo: Dictionary = BUILDINGS[bid] as Dictionary
		var rect: Rect2 = binfo["rect"] as Rect2
		var roof_col: Color = binfo["roof_color"] as Color
		var is_bottom_row: bool = rect.position.y > 300.0

		var roof_root: Node2D = Node2D.new()
		roof_root.z_index = 16

		var ext_tex: ImageTexture = PlaceholderArt.build_kenney_building_exterior(bid, rect.size)
		if ext_tex != null:
			var ext_spr: Sprite2D = Sprite2D.new()
			ext_spr.texture = ext_tex
			ext_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			ext_spr.centered = false
			ext_spr.position = rect.position
			roof_root.add_child(ext_spr)
		else:
			# Fallback nếu thiếu file ảnh
			var fallback_rect: ColorRect = ColorRect.new()
			fallback_rect.position = rect.position
			fallback_rect.size = rect.size
			fallback_rect.color = roof_col
			fallback_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
			roof_root.add_child(fallback_rect)

		# Biển hiệu gỗ nâu mộc mạc kiểu làng quê Stardew Valley (không dùng hộp xanh neon!)
		var sign_box: PanelContainer = PanelContainer.new()
		var sign_w: float = minf(196.0, rect.size.x - 28.0)
		var sign_y_offset: float = rect.size.y * 0.44 if is_bottom_row else rect.size.y * 0.24
		sign_box.position = Vector2(
			rect.position.x + (rect.size.x - sign_w) * 0.5,
			rect.position.y + sign_y_offset - 13.0
		)
		sign_box.size = Vector2(sign_w, 26.0)
		sign_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sb: StyleBoxFlat = StyleBoxFlat.new()
		sb.bg_color = Color("#4a2e1bf0")
		sb.border_color = Color("#c89d66")
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(3)
		sb.content_margin_left = 6
		sb.content_margin_right = 6
		sb.content_margin_top = 2
		sb.content_margin_bottom = 2
		sign_box.add_theme_stylebox_override("panel", sb)

		var roof_lbl: Label = Label.new()
		roof_lbl.text = str(binfo["sign_text"])
		roof_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		roof_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		roof_lbl.add_theme_font_size_override("font_size", 10)
		roof_lbl.add_theme_color_override("font_color", Color("#fef3c7"))
		roof_lbl.add_theme_color_override("font_outline_color", Color("#26150a"))
		roof_lbl.add_theme_constant_override("outline_size", 2)
		roof_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sign_box.add_child(roof_lbl)
		roof_root.add_child(sign_box)

		add_child(roof_root)
		_roof_nodes[bid] = roof_root

	# 2. Tạo 4 mảng che tối xung quanh căn phòng hiện tại khi bước vào trong nhà
	_interior_mask_layer = Node2D.new()
	_interior_mask_layer.z_index = 18
	_interior_mask_layer.modulate.a = 0.0
	for _i: int in range(4):
		var cr: ColorRect = ColorRect.new()
		cr.color = Color("#080c14")
		cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_interior_mask_layer.add_child(cr)
		_mask_rects.append(cr)
	add_child(_interior_mask_layer)


func _setup_signboards() -> void:
	# Biển tên nhỏ hiện phía trên tường khi bạn bước VÀO TRONG NHÀ
	for bid_var: Variant in BUILDINGS.keys():
		var bid: String = str(bid_var)
		var binfo: Dictionary = BUILDINGS[bid] as Dictionary
		var rect: Rect2 = binfo["rect"] as Rect2
		var lbl: Label = Label.new()
		lbl.z_index = 20
		lbl.visible = false
		lbl.position = Vector2(rect.position.x, rect.position.y - 16.0)
		lbl.size = Vector2(rect.size.x, 16.0)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.text = str(binfo["sign_text"])
		lbl.add_theme_font_size_override("font_size", 10)
		lbl.add_theme_color_override("font_color", binfo["sign_color"] as Color)
		lbl.add_theme_color_override("font_outline_color", Color("#0f172a"))
		lbl.add_theme_constant_override("outline_size", 3)
		add_child(lbl)
		_sign_labels[bid] = lbl


func _detect_building_at(world_pos: Vector2) -> String:
	for bid_var: Variant in BUILDINGS.keys():
		var bid: String = str(bid_var)
		var rect: Rect2 = (BUILDINGS[bid] as Dictionary)["rect"] as Rect2
		# Thu hẹp nhẹ 4px để bước qua ngưỡng cửa mượt mà, không nhấp nháy
		var inner_rect: Rect2 = rect.grow(-4.0)
		if inner_rect.has_point(world_pos):
			return bid
	return ""


func _update_indoor_outdoor_view(instant: bool) -> void:
	if player == null:
		return
	var detected: String = _detect_building_at(player.global_position)
	if detected == _current_interior_id:
		return

	_current_interior_id = detected
	if _view_tween != null and is_instance_valid(_view_tween):
		_view_tween.kill()

	var is_indoor: bool = not detected.is_empty()
	player.set_indoor_state(is_indoor)

	if is_indoor:
		var rect: Rect2 = (BUILDINGS[detected] as Dictionary)["rect"] as Rect2
		_position_interior_mask(rect)
		# Khóa camera gọn quanh căn phòng để chỉ thấy đúng view bên trong nhà!
		var pad_x: int = 36
		var pad_y: int = 120
		var cam_rect: Rect2i = Rect2i(
			int(rect.position.x) - pad_x,
			int(rect.position.y) - pad_y,
			int(rect.size.x) + pad_x * 2,
			int(rect.size.y) + pad_y * 2
		)
		player.set_camera_view(INDOOR_CAMERA_ZOOM, cam_rect, instant)
	else:
		# Ra ngoài đường -> Zoom rộng bao quát cả khu phố từ trên xuống!
		player.set_camera_view(OUTDOOR_CAMERA_ZOOM, Rect2i(Vector2i.ZERO, MAP_PIXEL_SIZE), instant)

	# Chỉ hiện biển nhỏ trên tường khi đang ở trong nhà (ngoài đường đã có biển lớn trên mái!)
	for bid_var: Variant in _sign_labels.keys():
		var bid: String = str(bid_var)
		var sign_lbl: Label = _sign_labels[bid] as Label
		sign_lbl.visible = is_indoor and (bid == detected)

	if instant:
		_interior_mask_layer.modulate.a = 1.0 if is_indoor else 0.0
		for bid_var: Variant in _roof_nodes.keys():
			var bid: String = str(bid_var)
			var roof: Node2D = _roof_nodes[bid] as Node2D
			roof.modulate.a = 0.0 if (is_indoor and bid == detected) else 1.0
		return

	_view_tween = create_tween()
	_view_tween.set_parallel(true)
	_view_tween.tween_property(_interior_mask_layer, "modulate:a", 1.0 if is_indoor else 0.0, 0.22)
	for bid_var: Variant in _roof_nodes.keys():
		var bid: String = str(bid_var)
		var roof: Node2D = _roof_nodes[bid] as Node2D
		var target_alpha: float = 0.0 if (is_indoor and bid == detected) else 1.0
		_view_tween.tween_property(roof, "modulate:a", target_alpha, 0.22)


func _position_interior_mask(room_rect: Rect2) -> void:
	if _mask_rects.size() < 4:
		return
	var margin: float = 1200.0
	# Top mask
	_mask_rects[0].position = Vector2(-margin, -margin)
	_mask_rects[0].size = Vector2(float(MAP_PIXEL_SIZE.x) + margin * 2.0, room_rect.position.y + margin)
	# Bottom mask
	_mask_rects[1].position = Vector2(-margin, room_rect.end.y)
	_mask_rects[1].size = Vector2(float(MAP_PIXEL_SIZE.x) + margin * 2.0, float(MAP_PIXEL_SIZE.y) - room_rect.end.y + margin)
	# Left mask
	_mask_rects[2].position = Vector2(-margin, room_rect.position.y)
	_mask_rects[2].size = Vector2(room_rect.position.x + margin, room_rect.size.y)
	# Right mask
	_mask_rects[3].position = Vector2(room_rect.end.x, room_rect.position.y)
	_mask_rects[3].size = Vector2(float(MAP_PIXEL_SIZE.x) - room_rect.end.x + margin, room_rect.size.y)


func _create_static_prop(tex: Texture2D, pos: Vector2, col_size: Vector2, col_offset: Vector2) -> StaticBody2D:
	var body: StaticBody2D = StaticBody2D.new()
	body.position = pos

	var spr: Sprite2D = Sprite2D.new()
	spr.texture = tex
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	body.add_child(spr)

	var col: CollisionShape2D = CollisionShape2D.new()
	var rect_shape: RectangleShape2D = RectangleShape2D.new()
	rect_shape.size = col_size
	col.shape = rect_shape
	col.position = col_offset
	body.add_child(col)

	y_sort_entities.add_child(body)
	return body


func _setup_player() -> void:
	player.global_position = ROOM_SPAWN_POS
	player.set_world_bounds(Rect2i(Vector2i.ZERO, MAP_PIXEL_SIZE))


func _connect_signals() -> void:
	EventBus.auto_walk_requested.connect(auto_walk_to_location)
	EventBus.auto_walk_point_requested.connect(auto_walk_to_world_point)
	desk_interact_area.body_entered.connect(func(b: Node) -> void: _on_zone_entered("ban_dieu_hanh", b))
	desk_interact_area.body_exited.connect(func(b: Node) -> void: _on_zone_exited("ban_dieu_hanh", b))

	player.tap_target_changed.connect(_on_player_tap_target_changed)

	if hud != null:
		hud.open_phone_pressed.connect(open_phone)
		hud.interact_pressed.connect(trigger_current_interaction)

	if dashboard != null:
		dashboard.visible = false
		dashboard.closed.connect(close_dashboard)
		dashboard.open_report_requested.connect(open_daily_report)

	if daily_report != null:
		daily_report.visible = false
		daily_report.next_day_confirmed.connect(_on_daily_report_closed)

	if phone_ui != null:
		phone_ui.visible = false
		phone_ui.closed.connect(close_phone)
		phone_ui.recreate_character_requested.connect(_open_character_creator)
		phone_ui.open_report_requested.connect(open_daily_report)

	if character_creator != null:
		character_creator.visible = false
	if _food_modal != null:
		_food_modal.visible = false


func _check_initial_flow() -> void:
	if not GameManager.has_created_character:
		_open_character_creator()
		return

	if GameManager.is_waiting_for_next_day and not EconomyEngine.last_daily_report.is_empty():
		_on_day_ended(EconomyEngine.last_daily_report)
	else:
		player.can_move = true
		var mission: Dictionary = GameManager.get_current_mission_display()
		EventBus.tutorial_updated.emit(str(mission["title"]), str(mission["desc"]), bool(mission["visible"]))


func _open_character_creator() -> void:
	_close_all_modals()
	player.cancel_movement()
	player.can_move = false
	player.global_position = ROOM_SPAWN_POS
	if character_creator != null:
		character_creator.visible = true


func _on_character_creation_completed() -> void:
	_close_all_modals()
	get_viewport().gui_release_focus()
	GameManager.is_paused = false
	player.cancel_movement()
	player.global_position = ROOM_SPAWN_POS
	player.can_move = true
	_sync_employees_to_desks()
	_sync_stock_visuals()
	EventBus.notification_pushed.emit(
		"Chào mừng %s đến Phòng Trọ khởi nghiệp! Chạm sàn để di chuyển hoặc làm theo khung Hướng Dẫn ở góc trên phải." % GameManager.player_name,
		"success"
	)


# ==============================================================================
# TƯƠNG TÁC TẬN NƠI THEO KHU VỰC
# ==============================================================================

func _on_zone_entered(zone_id: String, body: Node) -> void:
	if body != player and not body.is_in_group("player"):
		return
	if not _overlapping_zones.has(zone_id):
		_overlapping_zones.append(zone_id)
	_active_zone_id = zone_id
	_refresh_active_zone_prompt()


func _on_zone_exited(zone_id: String, body: Node) -> void:
	if body != player and not body.is_in_group("player"):
		return
	_overlapping_zones.erase(zone_id)
	_active_zone_id = _overlapping_zones[_overlapping_zones.size() - 1] if not _overlapping_zones.is_empty() else ""
	_refresh_active_zone_prompt()


func _on_station_clicked(zone_id: String, event: InputEvent) -> void:
	if _is_any_modal_open():
		return
	var clicked: bool = false
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			clicked = true
	elif event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event as InputEventScreenTouch
		if st.pressed:
			clicked = true
	if not clicked:
		return

	# Nếu nhân vật đang đứng trong vùng tương tác thì thực hiện ngay; nếu đứng xa thì tự đi bộ tới tận nơi!
	if _overlapping_zones.has(zone_id):
		_active_zone_id = zone_id
		trigger_current_interaction()
	elif GameManager.LOCATIONS.has(zone_id):
		var loc: Dictionary = GameManager.LOCATIONS[zone_id] as Dictionary
		player.move_to_world_point(loc["pos"] as Vector2)


func _get_zone_action_label(zone_id: String) -> String:
	var has_job: bool = not GameManager.active_delivery.is_empty()
	var job_state: String = str(GameManager.active_delivery.get("state", ""))
	var pickup_id: String = str(GameManager.active_delivery.get("pickup_id", ""))
	var dropoff_id: String = str(GameManager.active_delivery.get("dropoff_id", ""))

	if has_job and job_state == "to_pickup" and pickup_id == zone_id:
		return "Lấy Hàng Đi Giao"
	if has_job and job_state == "to_dropoff" and dropoff_id == zone_id:
		return "Giao Hàng (+%s)" % EconomyEngine.format_vnd(float(GameManager.active_delivery["pay"]), true)

	match zone_id:
		"ban_dieu_hanh":
			return "Mở Bàn Điều Hành"
		"giuong_ngu":
			return "Đi Ngủ (Hết Ngày)"
		"quan_co_ba":
			return "Quán Ăn Cô Ba (Mua Đồ Ăn)"
		"quan_via_he":
			return "Quán Vỉa Hè (Mua Đồ Ăn)"
		"cho_dau_moi":
			if not EconomyEngine.pending_pickups.is_empty():
				return "Lấy Hàng Tự Chở (%d đơn)" % EconomyEngine.pending_pickups.size()
			return "Nhập Hàng Chợ Đầu Mối"
		"chung_cu":
			return "Chung Cư (Chưa có đơn)"
		"cua_hang":
			return "Cửa Hàng Kinh Doanh"
		_:
			return ""


func _refresh_active_zone_prompt() -> void:
	for zid_var: Variant in _zone_prompts.keys():
		var zid: String = str(zid_var)
		var lbl: Label = _zone_prompts[zid] as Label
		if zid == _active_zone_id:
			var act_text: String = _get_zone_action_label(zid)
			lbl.text = act_text
			lbl.visible = not act_text.is_empty()
		else:
			lbl.visible = false

	if _active_zone_id.is_empty():
		EventBus.interactable_changed.emit("", false)
	else:
		var label_txt: String = _get_zone_action_label(_active_zone_id)
		EventBus.interactable_changed.emit(label_txt, not label_txt.is_empty())


func trigger_current_interaction() -> void:
	if _active_zone_id.is_empty() or _is_any_modal_open():
		return

	# Kiểm tra xem có phải điểm Lấy hàng hoặc Giao hàng của đơn đang nhận không!
	if not GameManager.active_delivery.is_empty():
		var job_state: String = str(GameManager.active_delivery.get("state", ""))
		if job_state == "to_pickup" and str(GameManager.active_delivery.get("pickup_id", "")) == _active_zone_id:
			var res_p: Dictionary = GameManager.pickup_active_delivery()
			EventBus.notification_pushed.emit(str(res_p.get("message", "")), "success" if bool(res_p["success"]) else "warn")
			_refresh_active_zone_prompt()
			return
		if job_state == "to_dropoff" and str(GameManager.active_delivery.get("dropoff_id", "")) == _active_zone_id:
			var res_d: Dictionary = GameManager.complete_active_delivery()
			EventBus.notification_pushed.emit(str(res_d.get("message", "")), "success" if bool(res_d["success"]) else "warn")
			_refresh_active_zone_prompt()
			return

	match _active_zone_id:
		"ban_dieu_hanh":
			open_dashboard(0)
		"giuong_ngu":
			GameManager.end_day_now()
		"quan_co_ba", "quan_via_he":
			_open_food_menu()
		"cho_dau_moi":
			if not EconomyEngine.pending_pickups.is_empty():
				var pick_res: Dictionary = EconomyEngine.collect_pending_pickups()
				EventBus.notification_pushed.emit(str(pick_res.get("message", "")), "success" if bool(pick_res.get("ok", false)) else "warn")
				_refresh_active_zone_prompt()
			else:
				open_dashboard(1)
				EventBus.notification_pushed.emit("Bạn đang ở Chợ Đầu Mối — hãy chọn sản phẩm & cách vận chuyển để nhập kho!", "info")
		"chung_cu":
			EventBus.notification_pushed.emit("Chung Cư Hạnh Phúc: Hãy mở Điện thoại nhận đơn giao tới đây trước nhé!", "info")
		"cua_hang":
			EventBus.notification_pushed.emit("Đây là Cửa Hàng/Văn Phòng của bạn. Về Bàn Máy Tính ở Phòng Trọ để điều hành!", "info")


# ==============================================================================
# ĐIỀU PHỐI CÁC CỬA SỔ GIAO DIỆN
# ==============================================================================

func _close_all_modals() -> void:
	if dashboard != null:
		dashboard.visible = false
	if phone_ui != null:
		phone_ui.visible = false
	if daily_report != null:
		daily_report.visible = false
	if character_creator != null:
		character_creator.visible = false
	if _food_modal != null:
		_food_modal.visible = false


func _open_food_menu() -> void:
	if _food_modal == null:
		_build_food_menu_modal()
	_refresh_food_menu()
	player.cancel_movement()
	player.can_move = false
	_food_modal.visible = true


func _close_food_menu() -> void:
	if _food_modal != null:
		_food_modal.visible = false
	player.can_move = true


func _build_food_menu_modal() -> void:
	var modal_layer: Node = get_node_or_null("ModalLayer")
	var parent_node: Node = modal_layer if modal_layer != null else self

	_food_modal = Control.new()
	_food_modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	_food_modal.visible = false
	parent_node.add_child(_food_modal)

	var dim: ColorRect = ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.04, 0.06, 0.10, 0.72)
	_food_modal.add_child(dim)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_food_modal.add_child(center)

	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(440.0, 290.0)
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color("#161d2df5")
	sb.border_color = Color("#f59e0b")
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	panel.add_theme_stylebox_override("panel", sb)
	center.add_child(panel)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	panel.add_child(vbox)

	var hdr: HBoxContainer = HBoxContainer.new()
	vbox.add_child(hdr)

	var title_lbl: Label = Label.new()
	title_lbl.text = "QUÁN ĂN VỈA HÈ — HỒI THỂ LỰC"
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.add_theme_font_size_override("font_size", 11)
	title_lbl.add_theme_color_override("font_color", Color("#fde047"))
	hdr.add_child(title_lbl)

	var close_b: Button = Button.new()
	close_b.text = "Đóng"
	close_b.custom_minimum_size = Vector2(54.0, 24.0)
	close_b.add_theme_font_size_override("font_size", 9)
	close_b.pressed.connect(_close_food_menu)
	hdr.add_child(close_b)

	_food_energy_label = Label.new()
	_food_energy_label.add_theme_font_size_override("font_size", 10)
	_food_energy_label.add_theme_color_override("font_color", Color("#7dd3fc"))
	vbox.add_child(_food_energy_label)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(scroll)

	_food_list_vbox = VBoxContainer.new()
	_food_list_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_food_list_vbox.add_theme_constant_override("separation", 6)
	scroll.add_child(_food_list_vbox)


func _refresh_food_menu() -> void:
	if _food_energy_label == null or _food_list_vbox == null:
		return
	_food_energy_label.text = "Thể lực hiện tại: %d%%  |  Tiền mặt: %s" % [
		int(roundf(EconomyEngine.player_energy)),
		EconomyEngine.format_vnd(EconomyEngine.cash),
	]
	for c: Node in _food_list_vbox.get_children():
		c.queue_free()

	var food_order: Array[String] = ["tra_da", "banh_mi", "ca_phe", "com_tam", "pho_bo"]
	for fid: String in food_order:
		var item: Dictionary = EconomyEngine.STREET_FOOD_MENU[fid] as Dictionary
		var price: float = float(item["price"])
		var card: PanelContainer = PanelContainer.new()
		var csb: StyleBoxFlat = StyleBoxFlat.new()
		csb.bg_color = Color("#1e293b")
		csb.border_color = Color("#475569")
		csb.set_border_width_all(1)
		csb.set_corner_radius_all(6)
		csb.content_margin_left = 8
		csb.content_margin_right = 8
		csb.content_margin_top = 6
		csb.content_margin_bottom = 6
		card.add_theme_stylebox_override("panel", csb)

		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		card.add_child(row)

		var lbl: Label = Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.add_theme_font_size_override("font_size", 9)
		lbl.text = "%s\n%s" % [str(item["name"]), str(item["desc"])]
		row.add_child(lbl)

		var buy_b: Button = Button.new()
		buy_b.custom_minimum_size = Vector2(78.0, 28.0)
		buy_b.add_theme_font_size_override("font_size", 9)
		buy_b.text = "Ăn (%s)" % EconomyEngine.format_vnd(price, true)
		buy_b.disabled = (EconomyEngine.cash < price or EconomyEngine.player_energy >= EconomyEngine.max_player_energy - 0.5)
		var target_fid: String = fid
		buy_b.pressed.connect(func() -> void:
			var res: Dictionary = EconomyEngine.buy_street_food(target_fid)
			EventBus.notification_pushed.emit(str(res.get("message", "")), "success" if bool(res["success"]) else "warn")
			_refresh_food_menu()
		)
		row.add_child(buy_b)
		_food_list_vbox.add_child(card)


func open_dashboard(initial_tab: int = 0) -> void:
	if _is_any_modal_open():
		return
	player.cancel_movement()
	player.can_move = false
	dashboard_requested.emit()
	GameManager.advance_tutorial_if_step(4)

	if dashboard != null:
		dashboard.visible = true
		dashboard.tabs.current_tab = clampi(initial_tab, 0, 3)
		dashboard.refresh_ui()


func close_dashboard() -> void:
	if dashboard != null:
		dashboard.visible = false
	if not _is_any_modal_open():
		player.can_move = true


func open_phone() -> void:
	if _is_any_modal_open():
		return
	player.cancel_movement()
	player.can_move = false
	if phone_ui != null:
		phone_ui.visible = true
		phone_ui.refresh_ui()


func close_phone() -> void:
	if phone_ui != null:
		phone_ui.visible = false
	if not _is_any_modal_open():
		player.can_move = true


func open_daily_report() -> void:
	if EconomyEngine.last_daily_report.is_empty():
		EventBus.notification_pushed.emit("Chưa có báo cáo nào — hãy hoàn thành Ngày 1 trước nhé!", "info")
		return
	_close_all_modals()
	player.cancel_movement()
	player.can_move = false
	if daily_report != null:
		daily_report.show_report(EconomyEngine.last_daily_report)


func _on_day_ended(report_data: Dictionary) -> void:
	_sync_employees_to_desks()
	_sync_stock_visuals()
	# Không tự động bật bảng Báo Cáo toàn màn hình làm phiền người chơi!
	# Chỉ tự bật khi doanh nghiệp bị Phá sản; ngày thường người chơi tự mở khi muốn.
	if bool(report_data.get("is_bankrupt", false)):
		_close_all_modals()
		player.cancel_movement()
		player.can_move = false
		if daily_report != null:
			daily_report.show_report(report_data)


func _on_daily_report_closed() -> void:
	player.can_move = true
	_sync_employees_to_desks()
	_sync_stock_visuals()
	_refresh_active_zone_prompt()


func _on_game_loaded() -> void:
	_sync_employees_to_desks()
	_sync_stock_visuals()
	_check_initial_flow()


# ==============================================================================
# KHÁCH HÀNG & NHÂN VIÊN TRONG CỬA HÀNG
# ==============================================================================

func _on_customer_spawned(is_happy: bool) -> void:
	var active_customers: int = 0
	for child: Node in npc_container.get_children():
		if child is WorldNPC and (child as WorldNPC).npc_type == WorldNPC.NPCType.CUSTOMER:
			active_customers += 1
	if active_customers >= 10:
		return

	var npc: WorldNPC = NPC_SCENE.instantiate() as WorldNPC
	npc_container.add_child(npc)

	var from_left: bool = _rng.randf() < 0.5
	var street_y: float = _rng.randf_range(334.0, 350.0)
	var spawn_x: float = 680.0 if from_left else 1200.0
	var exit_x: float = 1200.0 if from_left else 680.0
	if is_happy:
		_spawn_floating_cash_text(SHOP_DOORWAY_POS + Vector2(0.0, -34.0), EconomyEngine.selling_price)

	var chosen_shelf: Vector2 = SHELF_POSITIONS[_rng.randi_range(0, SHELF_POSITIONS.size() - 1)]
	var browse_spot: Vector2 = chosen_shelf + Vector2(_rng.randf_range(-10.0, 10.0), 20.0)

	var browse_path: Array[Vector2] = [
		Vector2(SHOP_DOORWAY_POS.x + _rng.randf_range(-12.0, 12.0), street_y),
		SHOP_DOORWAY_POS,
		Vector2(SHOP_DOORWAY_POS.x, 186.0),
		browse_spot,
	]
	var exit_path: Array[Vector2] = [
		Vector2(SHOP_DOORWAY_POS.x, 190.0),
		SHOP_DOORWAY_POS,
		Vector2(SHOP_DOORWAY_POS.x, street_y),
		Vector2(exit_x, street_y),
	]

	npc.setup_customer(is_happy, Vector2(spawn_x, street_y), browse_path, COUNTER_SERVICE_POS, exit_path)


func _sync_employees_to_desks() -> void:
	# Hiển thị số lượng Bàn Ghế + Laptop đã mua thực tế trong văn phòng/nhà
	for d: Sprite2D in _employee_desk_nodes:
		if is_instance_valid(d):
			d.queue_free()
	_employee_desk_nodes.clear()
	var bought_desks: int = mini(EconomyEngine.employee_workstations, EMPLOYEE_DESK_POSITIONS.size())
	var chair_tex: Texture2D = PlaceholderArt.get_limezu_decor("chair_wood")
	for di: int in range(bought_desks):
		var desk_spr: Sprite2D = Sprite2D.new()
		desk_spr.texture = PlaceholderArt.get_laptop_desk_texture()
		desk_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		desk_spr.position = EMPLOYEE_DESK_POSITIONS[di]
		y_sort_entities.add_child(desk_spr)
		_employee_desk_nodes.append(desk_spr)

		if chair_tex != null:
			var chair_spr: Sprite2D = Sprite2D.new()
			chair_spr.texture = chair_tex
			chair_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			chair_spr.position = EMPLOYEE_DESK_POSITIONS[di] + Vector2(0.0, 18.0)
			y_sort_entities.add_child(chair_spr)
			_employee_desk_nodes.append(chair_spr)

	var active_ids: Dictionary = {}
	var staff_list: Array[HRManager.Employee] = HRManager.employees
	var bed_pos: Vector2 = Vector2(148.0, 154.0)

	for i: int in range(staff_list.size()):
		var emp: HRManager.Employee = staff_list[i]
		active_ids[emp.id] = true
		var has_desk: bool = (i < bought_desks)
		var desk_idx: int = i % EMPLOYEE_DESK_POSITIONS.size()
		var seat_pos: Vector2 = EMPLOYEE_DESK_POSITIONS[desk_idx] + Vector2(0.0, 12.0)
		var spawn_pos: Vector2 = seat_pos if has_desk else Vector2(216.0, 198.0)

		if not _employee_nodes.has(emp.id) or not is_instance_valid(_employee_nodes[emp.id]):
			var emp_npc: WorldNPC = NPC_SCENE.instantiate() as WorldNPC
			npc_container.add_child(emp_npc)
			emp_npc.setup_employee(emp.id, emp.emp_name, emp.role, spawn_pos)
			emp_npc.set_workstation_assignment(has_desk, seat_pos, bed_pos)
			_employee_nodes[emp.id] = emp_npc
		else:
			var existing: WorldNPC = _employee_nodes[emp.id] as WorldNPC
			existing.set_workstation_assignment(has_desk, seat_pos, bed_pos)

	var to_erase: Array[String] = []
	for emp_id_var: Variant in _employee_nodes.keys():
		var eid: String = str(emp_id_var)
		if not active_ids.has(eid):
			var node: Variant = _employee_nodes[eid]
			if node is Node and is_instance_valid(node as Node):
				(node as Node).queue_free()
			to_erase.append(eid)
	for eid: String in to_erase:
		_employee_nodes.erase(eid)


func _sync_stock_visuals() -> void:
	# Xóa các kiện hàng cũ trong Phòng Trọ để vẽ lại đúng số lượng & loại hàng hiện có trong kho
	for n: Node2D in _room_goods_nodes:
		if is_instance_valid(n):
			n.queue_free()
	_room_goods_nodes.clear()

	if not EconomyEngine.is_inventory_used():
		for box: Sprite2D in _stock_box_sprites:
			box.visible = false
		return

	var units: int = EconomyEngine.inventory_units
	var visible_boxes: int = mini(_stock_box_sprites.size(), int(ceilf(float(units) / 10.0)))
	for i: int in range(_stock_box_sprites.size()):
		_stock_box_sprites[i].visible = (i < visible_boxes)

	# Các vị trí đặt hàng hóa tồn kho gọn gàng trong Phòng Trọ (góc trái dưới & góc phải dưới, không chắn cửa ra vào)
	var room_slots: Array[Vector2] = [
		Vector2(130.0, 242.0),
		Vector2(154.0, 242.0),
		Vector2(178.0, 242.0),
		Vector2(130.0, 262.0),
		Vector2(154.0, 262.0),
		Vector2(178.0, 262.0),
		Vector2(268.0, 242.0),
		Vector2(292.0, 242.0),
		Vector2(316.0, 242.0),
		Vector2(268.0, 262.0),
		Vector2(292.0, 262.0),
		Vector2(316.0, 262.0),
	]

	var slot_idx: int = 0
	for pid: String in EconomyEngine.sku_inventory.keys():
		if slot_idx >= room_slots.size():
			break
		var item: Dictionary = EconomyEngine.sku_inventory[pid] as Dictionary
		var qty: int = int(item.get("qty", 0))
		if qty <= 0:
			continue

		var holder: Node2D = Node2D.new()
		holder.position = room_slots[slot_idx]
		y_sort_entities.add_child(holder)
		_room_goods_nodes.append(holder)

		var spr: Sprite2D = Sprite2D.new()
		spr.texture = PlaceholderArt.get_product_sprite_texture(pid)
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		holder.add_child(spr)

		var qty_lbl: Label = Label.new()
		qty_lbl.text = "x%d" % qty
		qty_lbl.position = Vector2(-12.0, 4.0)
		qty_lbl.custom_minimum_size = Vector2(24.0, 10.0)
		qty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		qty_lbl.add_theme_font_size_override("font_size", 7)
		qty_lbl.add_theme_color_override("font_color", Color("#fef08a"))
		qty_lbl.add_theme_color_override("font_outline_color", Color("#0f172a"))
		qty_lbl.add_theme_constant_override("outline_size", 2)
		holder.add_child(qty_lbl)

		slot_idx += 1


# ==============================================================================
# VẼ ĐIỂM CHẠM DI CHUYỂN & VÒNG SÁNG ĐIỂM ĐẾN GIAO HÀNG
# ==============================================================================

func _on_player_tap_target_changed(world_pos: Vector2, active: bool) -> void:
	_tap_marker_pos = world_pos
	_tap_marker_active = active
	queue_redraw()


func _draw() -> void:
	if _tap_marker_active:
		var pulse: float = 4.5 + sin(Time.get_ticks_msec() * 0.012) * 1.5
		draw_arc(_tap_marker_pos, pulse, 0.0, TAU, 16, Color(1.0, 0.92, 0.45, 0.85), 1.2)

	# Vòng sáng nhấp nháy nổi bật tại địa điểm cần tới (Quán Cô Ba / Chung Cư / Bàn Máy Tính / Giường)
	if GameManager.nav_active:
		var beacon_r: float = 16.0 + sin(Time.get_ticks_msec() * 0.008) * 4.0
		draw_arc(GameManager.nav_target_pos, beacon_r, 0.0, TAU, 24, Color("#facc15"), 2.0)
		draw_arc(GameManager.nav_target_pos, beacon_r * 0.6, 0.0, TAU, 20, Color(1.0, 0.95, 0.6, 0.6), 1.2)
