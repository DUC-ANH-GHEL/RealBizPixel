extends Node2D
## Main Pixel Art Top-Down World (Office/Shop + Street).
## Builds TileMapLayer visuals & wall collisions from PlaceholderArt, manages
## desk interaction to open the Business Dashboard, spawns live Customer NPCs
## matching EconomyEngine traffic, renders active HRManager Employees at desks,
## and coordinates HUD, Dashboard, and DailyReport via EventBus.

signal dashboard_requested()

const TILE_SIZE: int = 16
const MAP_COLS: int = 40
const MAP_ROWS: int = 24
const MAP_PIXEL_SIZE: Vector2i = Vector2i(MAP_COLS * TILE_SIZE, MAP_ROWS * TILE_SIZE)

# Tile atlas X indices in our runtime TileSet
const TILE_WOOD: int = 0
const TILE_BRICK: int = 1
const TILE_SIDEWALK: int = 2
const TILE_GRASS: int = 3
const TILE_ROAD: int = 4
const TILE_DOORMAT: int = 5

const NPC_SCENE: PackedScene = preload("res://scenes/world/NPC.tscn")

const EMPLOYEE_DESK_POSITIONS: Array[Vector2] = [
	Vector2(368.0, 76.0),
	Vector2(432.0, 76.0),
	Vector2(496.0, 76.0),
	Vector2(368.0, 126.0),
	Vector2(432.0, 126.0),
	Vector2(496.0, 126.0),
]

const SHELF_POSITIONS: Array[Vector2] = [
	Vector2(416.0, 180.0),
	Vector2(464.0, 180.0),
	Vector2(512.0, 180.0),
]

const DOORWAY_POS: Vector2 = Vector2(320.0, 224.0)
const COUNTER_SERVICE_POS: Vector2 = Vector2(208.0, 198.0)

var _player_near_desk: bool = false
var _is_dashboard_open: bool = false
var _employee_nodes: Dictionary = {} # employee_id -> NPC Node2D
var _stock_box_sprites: Array[Sprite2D] = []
var _tap_marker_pos: Vector2 = Vector2.ZERO
var _tap_marker_active: bool = false
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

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


func _ready() -> void:
	_rng.randomize()
	_build_tilemap_world()
	_setup_furniture()
	_setup_player()
	_connect_signals()
	_sync_employees_to_desks()
	_sync_stock_visuals()
	call_deferred("_check_pending_report_after_load")


func _process(_delta: float) -> void:
	if _tap_marker_active:
		queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	# Block world input while Daily Report modal is active
	if daily_report != null and daily_report.visible:
		return

	# Keyboard interaction when standing near the Founder's Desk
	if event is InputEventKey:
		var key_ev: InputEventKey = event as InputEventKey
		if key_ev.pressed and not key_ev.echo:
			if key_ev.keycode == KEY_E or key_ev.keycode == KEY_SPACE:
				if _player_near_desk and not _is_dashboard_open:
					open_dashboard()
					get_viewport().set_input_as_handled()
					return
			elif key_ev.keycode == KEY_ESCAPE and _is_dashboard_open:
				close_dashboard()
				get_viewport().set_input_as_handled()
				return

	# Direct tap / click on the Founder's Desk from anywhere opens the Dashboard
	if not _is_dashboard_open:
		var screen_pos: Vector2 = Vector2.ZERO
		var clicked: bool = false
		if event is InputEventScreenTouch:
			var t_ev: InputEventScreenTouch = event as InputEventScreenTouch
			if t_ev.pressed:
				screen_pos = t_ev.position
				clicked = true
		elif event is InputEventMouseButton:
			var m_ev: InputEventMouseButton = event as InputEventMouseButton
			if m_ev.button_index == MOUSE_BUTTON_LEFT and m_ev.pressed:
				screen_pos = m_ev.position
				clicked = true

		if clicked:
			var world_pos: Vector2 = get_canvas_transform().affine_inverse() * screen_pos
			var desk_rect: Rect2 = Rect2(boss_desk.global_position - Vector2(20.0, 18.0), Vector2(40.0, 36.0))
			if desk_rect.has_point(world_pos):
				open_dashboard()
				get_viewport().set_input_as_handled()


# ==============================================================================
# TILEMAP & FURNITURE CONSTRUCTION (USING PLACEHOLDERART)
# ==============================================================================

func _build_tilemap_world() -> void:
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

	for i: int in range(tile_textures.size()):
		var coords: Vector2i = Vector2i(i, 0)
		atlas_src.create_tile(coords)
		if i == TILE_BRICK:
			var tile_data: TileData = atlas_src.get_tile_data(coords, 0)
			tile_data.add_collision_polygon(0)
			tile_data.set_collision_polygon_points(0, 0, PackedVector2Array([
				Vector2(-8.0, -8.0),
				Vector2(8.0, -8.0),
				Vector2(8.0, 8.0),
				Vector2(-8.0, 8.0),
			]))

	ground_layer.tile_set = ts
	wall_layer.tile_set = ts
	ground_layer.clear()
	wall_layer.clear()

	# Building footprint: cols 4..35, rows 1..14 (doorway at cols 18..21, row 14)
	for y: int in range(MAP_ROWS):
		for x: int in range(MAP_COLS):
			var cell: Vector2i = Vector2i(x, y)
			if y >= 19 and y <= 21:
				ground_layer.set_cell(cell, source_id, Vector2i(TILE_ROAD, 0))
			elif y >= 15 and y <= 18:
				ground_layer.set_cell(cell, source_id, Vector2i(TILE_SIDEWALK, 0))
			elif x >= 4 and x <= 35 and y >= 1 and y <= 14:
				ground_layer.set_cell(cell, source_id, Vector2i(TILE_WOOD, 0))
			else:
				ground_layer.set_cell(cell, source_id, Vector2i(TILE_GRASS, 0))

			# Perimeter brick walls of the office/shop with a 4-tile wide front entrance
			var is_top_wall: bool = (y == 1 and x >= 4 and x <= 35)
			var is_bottom_wall: bool = (y == 14 and x >= 4 and x <= 35 and not (x >= 18 and x <= 21))
			var is_side_wall: bool = ((x == 4 or x == 35) and y >= 1 and y <= 14)
			if is_top_wall or is_bottom_wall or is_side_wall:
				wall_layer.set_cell(cell, source_id, Vector2i(TILE_BRICK, 0))

	# Welcoming shop entrance mat
	ground_layer.set_cell(Vector2i(19, 14), source_id, Vector2i(TILE_DOORMAT, 0))
	ground_layer.set_cell(Vector2i(20, 14), source_id, Vector2i(TILE_DOORMAT, 0))


func _setup_furniture() -> void:
	boss_desk_sprite.texture = PlaceholderArt.get_computer_desk()
	cash_counter_sprite.texture = PlaceholderArt.get_cash_counter()
	desk_prompt.visible = false

	# Spawn Employee Workstations (desks)
	for desk_pos: Vector2 in EMPLOYEE_DESK_POSITIONS:
		_create_static_prop(PlaceholderArt.get_computer_desk(), desk_pos, Vector2(28.0, 12.0), Vector2(0.0, 2.0))

	# Spawn Retail Product Shelves
	for shelf_pos: Vector2 in SHELF_POSITIONS:
		_create_static_prop(PlaceholderArt.get_product_shelf(), shelf_pos, Vector2(26.0, 14.0), Vector2(0.0, 6.0))

	# Spawn visual warehouse inventory boxes (toggled dynamically by EconomyEngine.inventory_units)
	var box_positions: Array[Vector2] = [
		Vector2(104.0, 178.0),
		Vector2(122.0, 182.0),
		Vector2(108.0, 194.0),
		Vector2(126.0, 198.0),
		Vector2(142.0, 194.0),
	]
	for bpos: Vector2 in box_positions:
		var box_spr: Sprite2D = Sprite2D.new()
		box_spr.texture = PlaceholderArt.get_shipping_box()
		box_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		box_spr.position = bpos
		y_sort_entities.add_child(box_spr)
		_stock_box_sprites.append(box_spr)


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
	player.global_position = Vector2(240.0, 128.0)
	player.set_world_bounds(Rect2i(Vector2i.ZERO, MAP_PIXEL_SIZE))


func _connect_signals() -> void:
	desk_interact_area.body_entered.connect(_on_desk_area_body_entered)
	desk_interact_area.body_exited.connect(_on_desk_area_body_exited)
	desk_interact_area.input_event.connect(_on_desk_area_input_event)

	player.tap_target_changed.connect(_on_player_tap_target_changed)

	# Connect strongly-typed UI signals cleanly with null safety
	if hud != null:
		hud.open_dashboard_pressed.connect(open_dashboard)

	if dashboard != null:
		dashboard.visible = false
		dashboard.closed.connect(close_dashboard)

	if daily_report != null:
		daily_report.visible = false
		daily_report.next_day_confirmed.connect(_on_daily_report_closed)

	# Connect global EventBus signals
	EventBus.customer_spawned.connect(_on_customer_spawned)
	EventBus.hr_updated.connect(_sync_employees_to_desks)
	EventBus.business_updated.connect(_sync_stock_visuals)
	EventBus.day_ended.connect(_on_day_ended)
	EventBus.game_loaded.connect(_on_game_loaded)


# ==============================================================================
# INTERACTION & UI MODAL COORDINATION
# ==============================================================================

func _on_desk_area_body_entered(body: Node) -> void:
	if body == player or body.is_in_group("player"):
		_player_near_desk = true
		desk_prompt.visible = true


func _on_desk_area_body_exited(body: Node) -> void:
	if body == player or body.is_in_group("player"):
		_player_near_desk = false
		desk_prompt.visible = false


func _on_desk_area_input_event(_viewport: Node, event: InputEvent, _shape_idx: int) -> void:
	if _is_dashboard_open or (daily_report != null and daily_report.visible):
		return
	var triggered: bool = false
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			triggered = true
	elif event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event as InputEventScreenTouch
		if st.pressed:
			triggered = true

	if triggered:
		open_dashboard()


func open_dashboard() -> void:
	if _is_dashboard_open:
		return
	if daily_report != null and daily_report.visible:
		return

	_is_dashboard_open = true
	player.cancel_movement()
	player.can_move = false
	dashboard_requested.emit()

	if dashboard != null:
		dashboard.visible = true
		dashboard.refresh_ui()


func close_dashboard() -> void:
	_is_dashboard_open = false
	if dashboard != null:
		dashboard.visible = false
	if daily_report == null or not daily_report.visible:
		player.can_move = true


func _on_day_ended(report_data: Dictionary) -> void:
	_is_dashboard_open = false
	if dashboard != null:
		dashboard.visible = false
	player.cancel_movement()
	player.can_move = false

	if daily_report != null:
		daily_report.show_report(report_data)


func _on_daily_report_closed() -> void:
	player.can_move = true
	_sync_employees_to_desks()
	_sync_stock_visuals()


func _on_game_loaded() -> void:
	_sync_employees_to_desks()
	_sync_stock_visuals()
	_check_pending_report_after_load()


func _check_pending_report_after_load() -> void:
	if GameManager.is_waiting_for_next_day and not EconomyEngine.last_daily_report.is_empty():
		_on_day_ended(EconomyEngine.last_daily_report)


# ==============================================================================
# NPC SPAWNING (CUSTOMERS & EMPLOYEES)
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
	var street_y: float = _rng.randf_range(254.0, 286.0)
	var spawn_x: float = -16.0 if from_left else float(MAP_PIXEL_SIZE.x + 16)
	var exit_x: float = float(MAP_PIXEL_SIZE.x + 16) if from_left else -16.0

	var chosen_shelf: Vector2 = SHELF_POSITIONS[_rng.randi_range(0, SHELF_POSITIONS.size() - 1)]
	var browse_spot: Vector2 = chosen_shelf + Vector2(_rng.randf_range(-10.0, 10.0), 22.0)

	var browse_path: Array[Vector2] = [
		Vector2(DOORWAY_POS.x + _rng.randf_range(-12.0, 12.0), street_y),
		DOORWAY_POS,
		Vector2(DOORWAY_POS.x, 196.0),
		browse_spot,
	]
	var exit_path: Array[Vector2] = [
		Vector2(DOORWAY_POS.x, 200.0),
		DOORWAY_POS,
		Vector2(DOORWAY_POS.x, street_y),
		Vector2(exit_x, street_y),
	]

	npc.setup_customer(is_happy, Vector2(spawn_x, street_y), browse_path, COUNTER_SERVICE_POS, exit_path)


func _sync_employees_to_desks() -> void:
	var active_ids: Dictionary = {}
	var staff_list: Array[HRManager.Employee] = HRManager.employees

	for i: int in range(staff_list.size()):
		var emp: HRManager.Employee = staff_list[i]
		active_ids[emp.id] = true
		var desk_idx: int = i % EMPLOYEE_DESK_POSITIONS.size()
		var seat_pos: Vector2 = EMPLOYEE_DESK_POSITIONS[desk_idx] + Vector2(0.0, 12.0)

		if not _employee_nodes.has(emp.id) or not is_instance_valid(_employee_nodes[emp.id]):
			var emp_npc: WorldNPC = NPC_SCENE.instantiate() as WorldNPC
			npc_container.add_child(emp_npc)
			emp_npc.setup_employee(emp.id, emp.emp_name, emp.role, seat_pos)
			_employee_nodes[emp.id] = emp_npc
		else:
			var existing: WorldNPC = _employee_nodes[emp.id] as WorldNPC
			existing.global_position = seat_pos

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
	if not EconomyEngine.is_inventory_used():
		for box: Sprite2D in _stock_box_sprites:
			box.visible = false
		return
	var units: int = EconomyEngine.inventory_units
	var visible_boxes: int = mini(_stock_box_sprites.size(), int(ceilf(float(units) / 8.0)))
	for i: int in range(_stock_box_sprites.size()):
		_stock_box_sprites[i].visible = (i < visible_boxes)


# ==============================================================================
# TAP-TO-MOVE VISUAL FEEDBACK
# ==============================================================================

func _on_player_tap_target_changed(world_pos: Vector2, active: bool) -> void:
	_tap_marker_pos = world_pos
	_tap_marker_active = active
	queue_redraw()


func _draw() -> void:
	if _tap_marker_active:
		var pulse: float = 4.5 + sin(Time.get_ticks_msec() * 0.012) * 1.5
		draw_arc(_tap_marker_pos, pulse, 0.0, TAU, 16, Color(1.0, 0.92, 0.45, 0.85), 1.2)
