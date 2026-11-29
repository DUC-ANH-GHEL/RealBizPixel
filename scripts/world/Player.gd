class_name PlayerController
extends CharacterBody2D
## Top-down player controller supporting both PC Keyboard (WASD / Arrow keys)
## and Mobile Tap-to-move (iOS / Android touch + Windows mouse emulation).

signal tap_target_changed(world_pos: Vector2, active: bool)

@export var move_speed: float = 92.0
@export var arrive_threshold: float = 4.0

var can_move: bool = true

var _has_tap_target: bool = false
var _tap_target: Vector2 = Vector2.ZERO
var _stuck_timer: float = 0.0
var _walk_time: float = 0.0
var _world_bounds: Rect2 = Rect2(0.0, 0.0, 640.0, 384.0)

@onready var sprite: Sprite2D = $Sprite2D
@onready var camera: Camera2D = $Camera2D


func _ready() -> void:
	add_to_group("player")
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	sprite.texture = PlaceholderArt.get_player_texture()
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	camera.make_current()


func set_world_bounds(bounds: Rect2i) -> void:
	_world_bounds = Rect2(bounds.position, bounds.size)
	if camera != null:
		camera.limit_left = bounds.position.x
		camera.limit_top = bounds.position.y
		camera.limit_right = bounds.position.x + bounds.size.x
		camera.limit_bottom = bounds.position.y + bounds.size.y


func cancel_movement() -> void:
	_clear_tap_target()
	velocity = Vector2.ZERO
	sprite.position.y = 0.0


func move_to_world_point(world_pos: Vector2) -> void:
	if not can_move:
		return
	var clamped_x: float = clampf(world_pos.x, _world_bounds.position.x + 8.0, _world_bounds.end.x - 8.0)
	var clamped_y: float = clampf(world_pos.y, _world_bounds.position.y + 8.0, _world_bounds.end.y - 8.0)
	_tap_target = Vector2(clamped_x, clamped_y)
	_has_tap_target = true
	_stuck_timer = 0.0
	tap_target_changed.emit(_tap_target, true)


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
		# Convert screen/viewport coordinates to world coordinates reliably under any Camera2D zoom
		var world_pos: Vector2 = get_canvas_transform().affine_inverse() * pressed_screen_pos
		move_to_world_point(world_pos)


func _physics_process(delta: float) -> void:
	if not can_move:
		velocity = Vector2.ZERO
		sprite.position.y = lerpf(sprite.position.y, 0.0, minf(1.0, delta * 12.0))
		return

	var kb_dir: Vector2 = _get_keyboard_direction()
	if kb_dir != Vector2.ZERO:
		if _has_tap_target:
			_clear_tap_target()
		velocity = kb_dir.normalized() * move_speed
		move_and_slide()
		_clamp_to_world_bounds()
		_update_visuals(delta, velocity)
		return

	if _has_tap_target:
		var to_target: Vector2 = _tap_target - global_position
		if to_target.length() <= arrive_threshold:
			_clear_tap_target()
			velocity = Vector2.ZERO
			_update_visuals(delta, Vector2.ZERO)
			return

		var prev_pos: Vector2 = global_position
		velocity = to_target.normalized() * move_speed
		move_and_slide()
		_clamp_to_world_bounds()

		# Abort tap-to-move cleanly if blocked by wall/furniture
		if global_position.distance_to(prev_pos) < move_speed * delta * 0.15:
			_stuck_timer += delta
			if _stuck_timer >= 0.28:
				_clear_tap_target()
				velocity = Vector2.ZERO
		else:
			_stuck_timer = 0.0

		_update_visuals(delta, velocity)
	else:
		velocity = Vector2.ZERO
		_update_visuals(delta, Vector2.ZERO)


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
		_walk_time += delta
		sprite.position.y = -absf(sin(_walk_time * 12.0)) * 1.6
		if absf(move_vel.x) > 1.0:
			sprite.flip_h = move_vel.x < 0.0
	else:
		_walk_time = 0.0
		sprite.position.y = lerpf(sprite.position.y, 0.0, minf(1.0, delta * 14.0))


func _clamp_to_world_bounds() -> void:
	global_position.x = clampf(global_position.x, _world_bounds.position.x + 8.0, _world_bounds.end.x - 8.0)
	global_position.y = clampf(global_position.y, _world_bounds.position.y + 8.0, _world_bounds.end.y - 8.0)


func _clear_tap_target() -> void:
	if _has_tap_target:
		_has_tap_target = false
		_stuck_timer = 0.0
		tap_target_changed.emit(Vector2.ZERO, false)


func _draw() -> void:
	# Subtle pixel-art contact shadow under player's boots
	draw_rect(Rect2(-5.0, 5.0, 10.0, 3.0), Color(0.0, 0.0, 0.0, 0.28))
