class_name PlayerController
extends CharacterBody2D
## Điều khiển nhân vật Top-Down (PC WASD/Mũi tên + Mobile chạm điểm di chuyển),
## hiển thị ngoại hình tự chọn, túi giao hàng khi đang đi giao và mũi tên vàng chỉ đường.

signal tap_target_changed(world_pos: Vector2, active: bool)

@export var walk_speed: float = 62.0
@export var move_speed: float = 62.0
@export var arrive_threshold: float = 4.0

var can_move: bool = true
var is_indoors: bool = true

var _has_tap_target: bool = false
var _tap_target: Vector2 = Vector2.ZERO
var _path_queue: Array[Vector2] = []
var _stuck_timer: float = 0.0
var _walk_time: float = 0.0
var _facing: String = "down"
var _last_step_frame: int = -1
var _hair_idx: int = 0
var _shirt_idx: int = 0
var _skin_idx: int = 0
var _tutorial_walk_distance: float = 0.0
var _world_bounds: Rect2 = Rect2(0.0, 0.0, 1536.0, 1152.0)
var _cam_zoom_tween: Tween = null
var _vehicle_sprite: Sprite2D = null

@onready var sprite: Sprite2D = $Sprite2D
@onready var carry_bag: Sprite2D = $CarryBag
@onready var camera: Camera2D = $Camera2D


func _ready() -> void:
	add_to_group("player")
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	carry_bag.texture = PlaceholderArt.get_delivery_bag_texture()
	carry_bag.visible = false
	apply_appearance(GameManager.hair_index, GameManager.shirt_index, GameManager.skin_index)
	camera.make_current()

	_vehicle_sprite = Sprite2D.new()
	_vehicle_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_vehicle_sprite.position = Vector2(0.0, 4.0)
	_vehicle_sprite.z_index = -1
	_vehicle_sprite.visible = false
	add_child(_vehicle_sprite)

	EventBus.character_created.connect(_on_character_created)
	EventBus.game_loaded.connect(_on_refresh_appearance)
	EventBus.delivery_updated.connect(_refresh_carry_bag)
	EventBus.business_updated.connect(_refresh_vehicle_visual)
	EventBus.navigation_target_changed.connect(func(_p: Vector2, _l: String, _a: bool) -> void: queue_redraw())
	_refresh_vehicle_visual()


func set_indoor_state(indoor: bool) -> void:
	if is_indoors == indoor:
		return
	is_indoors = indoor
	_refresh_vehicle_visual()


func _refresh_vehicle_visual() -> void:
	var veh_id: String = GameManager.equipped_vehicle
	if is_indoors or veh_id == "walk":
		move_speed = walk_speed
		if _vehicle_sprite != null:
			_vehicle_sprite.visible = false
		return

	move_speed = GameManager.get_outdoor_move_speed()
	if _vehicle_sprite != null:
		var vtex: ImageTexture = PlaceholderArt.get_player_vehicle_texture(veh_id)
		_vehicle_sprite.texture = vtex
		_vehicle_sprite.visible = (vtex != null)
		_vehicle_sprite.scale = Vector2(0.75, 0.75) if veh_id == "car" else Vector2.ONE


func apply_appearance(hair_idx: int, shirt_idx: int, skin_idx: int) -> void:
	_hair_idx = hair_idx
	_shirt_idx = shirt_idx
	_skin_idx = skin_idx
	_last_step_frame = -1
	_apply_current_frame(0)


func _apply_current_frame(step_frame: int) -> void:
	if sprite == null:
		return
	if step_frame == _last_step_frame and sprite.texture != null:
		return
	_last_step_frame = step_frame
	sprite.texture = PlaceholderArt.get_custom_player_frame(
		_hair_idx, _shirt_idx, _skin_idx, _facing, step_frame
	)
	# Nếu là sprite LimeZu 16x32 thì nâng nhẹ offset lên -6px để bàn chân chạm đúng bóng đổ
	if sprite.texture != null and sprite.texture.get_height() >= 28:
		sprite.offset = Vector2(0.0, -6.0)
	else:
		sprite.offset = Vector2.ZERO


func _on_character_created(profile: Dictionary) -> void:
	apply_appearance(
		int(profile.get("hair_index", 0)),
		int(profile.get("shirt_index", 0)),
		int(profile.get("skin_index", 0))
	)
	_tutorial_walk_distance = 0.0
	_refresh_carry_bag()


func _on_refresh_appearance() -> void:
	apply_appearance(GameManager.hair_index, GameManager.shirt_index, GameManager.skin_index)
	_refresh_carry_bag()


func _refresh_carry_bag() -> void:
	if carry_bag == null:
		return
	var holding_order: bool = (
		not GameManager.active_delivery.is_empty()
		and str(GameManager.active_delivery.get("state", "")) == "to_dropoff"
	)
	carry_bag.visible = holding_order


func set_world_bounds(bounds: Rect2i) -> void:
	_world_bounds = Rect2(bounds.position, bounds.size)
	if camera != null:
		camera.limit_left = bounds.position.x
		camera.limit_top = bounds.position.y
		camera.limit_right = bounds.position.x + bounds.size.x
		camera.limit_bottom = bounds.position.y + bounds.size.y


## Chuyển góc nhìn Camera mượt mà giữa Chế độ Trong Nhà (zoom cận) và Ngoài Đường (zoom rộng bao quát).
func set_camera_view(target_zoom: Vector2, cam_limits: Rect2i, instant: bool = false) -> void:
	if camera == null:
		return
	camera.limit_left = cam_limits.position.x
	camera.limit_top = cam_limits.position.y
	camera.limit_right = cam_limits.position.x + cam_limits.size.x
	camera.limit_bottom = cam_limits.position.y + cam_limits.size.y

	if _cam_zoom_tween != null and is_instance_valid(_cam_zoom_tween):
		_cam_zoom_tween.kill()

	if instant:
		camera.zoom = target_zoom
		return

	_cam_zoom_tween = create_tween()
	_cam_zoom_tween.tween_property(camera, "zoom", target_zoom, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func cancel_movement() -> void:
	_clear_tap_target()
	velocity = Vector2.ZERO
	sprite.position.y = 0.0


func move_to_world_point(world_pos: Vector2) -> void:
	if not can_move:
		return
	_path_queue.clear()
	var clamped_x: float = clampf(world_pos.x, _world_bounds.position.x + 8.0, _world_bounds.end.x - 8.0)
	var clamped_y: float = clampf(world_pos.y, _world_bounds.position.y + 8.0, _world_bounds.end.y - 8.0)
	_tap_target = Vector2(clamped_x, clamped_y)
	_has_tap_target = true
	_stuck_timer = 0.0
	tap_target_changed.emit(_tap_target, true)


## Tự động di chuyển (đi bộ hoặc lái xe) theo chuỗi điểm đường đi A* tới địa điểm đã chọn trên Bản Đồ.
func follow_path(points: Array[Vector2]) -> void:
	if points.is_empty():
		return
	_path_queue.clear()
	for pt: Vector2 in points:
		if pt.distance_to(global_position) > 6.0:
			_path_queue.append(pt)
	if _path_queue.is_empty():
		return
	_tap_target = _path_queue.pop_front() as Vector2
	_has_tap_target = true
	_stuck_timer = 0.0
	tap_target_changed.emit(_path_queue[_path_queue.size() - 1] if not _path_queue.is_empty() else _tap_target, true)


func _unhandled_input(event: InputEvent) -> void:
	if not can_move:
		return

	var pressed_screen_pos: Vector2 = Vector2.ZERO
	var got_tap: bool = false

	if event is InputEventScreenTouch:
		var touch_ev: InputEventScreenTouch = event as InputEventScreenTouch
		if touch_ev.pressed:
			pressed_screen_pos = touch_ev.position
			got_tap = true
	elif event is InputEventMouseButton:
		var mouse_ev: InputEventMouseButton = event as InputEventMouseButton
		if mouse_ev.button_index == MOUSE_BUTTON_LEFT and mouse_ev.pressed:
			pressed_screen_pos = mouse_ev.position
			got_tap = true

	if got_tap:
		var world_pos: Vector2 = get_canvas_transform().affine_inverse() * pressed_screen_pos
		move_to_world_point(world_pos)


func _physics_process(delta: float) -> void:
	if GameManager.nav_active:
		queue_redraw()

	if not can_move:
		velocity = Vector2.ZERO
		sprite.position.y = lerpf(sprite.position.y, 0.0, minf(1.0, delta * 12.0))
		return

	var prev_pos: Vector2 = global_position
	var kb_dir: Vector2 = _get_keyboard_direction()
	var eff_speed: float = move_speed * (0.65 if EconomyEngine.player_energy <= 10.0 else 1.0)

	if kb_dir != Vector2.ZERO:
		if _has_tap_target:
			_clear_tap_target()
		velocity = kb_dir.normalized() * eff_speed
		move_and_slide()
		_clamp_to_world_bounds()
		_update_visuals(delta, velocity)
	elif _has_tap_target:
		var to_target: Vector2 = _tap_target - global_position
		var thresh: float = 8.0 if not _path_queue.is_empty() else arrive_threshold
		if to_target.length() <= thresh:
			if not _path_queue.is_empty():
				_tap_target = _path_queue.pop_front() as Vector2
				_stuck_timer = 0.0
			else:
				_clear_tap_target()
				velocity = Vector2.ZERO
				_update_visuals(delta, Vector2.ZERO)
		else:
			velocity = to_target.normalized() * eff_speed
			move_and_slide()
			_clamp_to_world_bounds()
			if global_position.distance_to(prev_pos) < eff_speed * delta * 0.15:
				_stuck_timer += delta
				if _stuck_timer >= 0.35:
					if not _path_queue.is_empty():
						_tap_target = _path_queue.pop_front() as Vector2
						_stuck_timer = 0.0
					else:
						_clear_tap_target()
						velocity = Vector2.ZERO
			else:
				_stuck_timer = 0.0
			_update_visuals(delta, velocity)
	else:
		velocity = Vector2.ZERO
		_update_visuals(delta, Vector2.ZERO)

	# Tiêu hao thể lực thực tế theo quãng đường di chuyển (đi bộ mệt hơn đi xe!)
	var moved_dist: float = global_position.distance_to(prev_pos)
	if moved_dist > 0.1:
		var veh_en_mult: float = 1.0 if is_indoors else float(GameManager.get_current_vehicle_info().get("energy_mult", 1.0))
		EconomyEngine.drain_energy((moved_dist / 220.0) * veh_en_mult)
		if not GameManager.tutorial_completed and GameManager.tutorial_step == 0:
			_tutorial_walk_distance += moved_dist
			if _tutorial_walk_distance >= 28.0:
				GameManager.advance_tutorial_if_step(0)


func _get_keyboard_direction() -> Vector2:
	var dir: Vector2 = Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
		dir.y -= 1.0
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		dir.y += 1.0
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		dir.x -= 1.0
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		dir.x += 1.0
	return dir


func _update_visuals(delta: float, move_vel: Vector2) -> void:
	if move_vel.length_squared() > 1.0:
		var prev_facing: String = _facing
		if absf(move_vel.x) >= absf(move_vel.y):
			_facing = "left" if move_vel.x < 0.0 else "right"
		elif move_vel.y < 0.0:
			_facing = "up"
		else:
			_facing = "down"

		sprite.flip_h = false
		if _facing != prev_facing:
			_last_step_frame = -1

		_walk_time += delta
		var frame_idx: int = int(floorf(_walk_time * 10.0)) % 6
		_apply_current_frame(frame_idx)

		sprite.position.y = 0.0
		if _vehicle_sprite != null and _vehicle_sprite.visible:
			_vehicle_sprite.flip_h = (_facing == "left")
		carry_bag.position.y = 1.0 - absf(sin(_walk_time * 10.0)) * 1.0
		carry_bag.position.x = -7.0 if _facing == "left" else 7.0
	else:
		_walk_time = 0.0
		_apply_current_frame(-1)
		sprite.position.y = 0.0
		carry_bag.position.y = 1.0


func _clamp_to_world_bounds() -> void:
	global_position.x = clampf(global_position.x, _world_bounds.position.x + 8.0, _world_bounds.end.x - 8.0)
	global_position.y = clampf(global_position.y, _world_bounds.position.y + 8.0, _world_bounds.end.y - 8.0)


func _clear_tap_target() -> void:
	_path_queue.clear()
	if _has_tap_target:
		_has_tap_target = false
		_stuck_timer = 0.0
		tap_target_changed.emit(Vector2.ZERO, false)


func _draw() -> void:
	# Bóng đổ dưới chân
	draw_rect(Rect2(-5.0, 5.0, 10.0, 3.0), Color(0.0, 0.0, 0.0, 0.28))

	# Mũi tên dẫn đường màu vàng quay quanh nhân vật chỉ thẳng tới điểm giao hàng / nhiệm vụ
	if GameManager.nav_active:
		var to_nav: Vector2 = GameManager.nav_target_pos - global_position
		if to_nav.length() > 26.0:
			var dir: Vector2 = to_nav.normalized()
			var perp: Vector2 = Vector2(-dir.y, dir.x)
			var pulse: float = sin(Time.get_ticks_msec() * 0.01) * 2.0
			var tip: Vector2 = dir * (22.0 + pulse)
			var base_l: Vector2 = dir * (14.0 + pulse) + perp * 4.5
			var base_r: Vector2 = dir * (14.0 + pulse) - perp * 4.5
			var poly: PackedVector2Array = PackedVector2Array([tip, base_l, base_r])
			draw_colored_polygon(poly, Color("#facc15"))
			draw_polyline(PackedVector2Array([tip, base_l, base_r, tip]), Color("#78350f"), 1.0)
