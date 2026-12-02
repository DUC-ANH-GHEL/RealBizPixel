class_name WorldNPC
extends Node2D
## Unified NPC controller for both Customers (walking in from the street, browsing,
## buying with smile + rising coin OR leaving angry) and Employees (working at desks,
## displaying sleepy/phone bubbles when morale is low or slacking).

enum NPCType {
	CUSTOMER,
	EMPLOYEE,
}

enum CustomerPhase {
	ENTERING,
	BROWSING,
	TO_COUNTER,
	PAYING,
	EXITING,
}

@export var walk_speed: float = 48.0

var npc_type: NPCType = NPCType.CUSTOMER
var employee_id: String = ""
var employee_role: String = ""

# Customer state
var _is_happy_buyer: bool = true
var _customer_phase: CustomerPhase = CustomerPhase.ENTERING
var _waypoints: Array[Vector2] = []
var _waypoint_index: int = 0
var _phase_timer: float = 0.0
var _counter_pos: Vector2 = Vector2.ZERO
var _exit_waypoints: Array[Vector2] = []
var _walk_anim_time: float = 0.0

# Employee state
var _mood_check_timer: float = 2.0
var _bubble_hide_timer: float = 0.0
var _work_bob_time: float = 0.0
var _is_slacking_now: bool = false
var _has_workstation: bool = true
var _work_seat_pos: Vector2 = Vector2.ZERO
var _bed_sleep_pos: Vector2 = Vector2(148.0, 154.0)
var _idle_target_pos: Vector2 = Vector2.ZERO
var _idle_action_timer: float = 0.0
var _is_sleeping_on_bed: bool = false

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

@onready var sprite: Sprite2D = $Sprite2D
@onready var emotion_bubble: Sprite2D = $EmotionBubble
@onready var floating_icon: Sprite2D = $FloatingIcon
@onready var name_label: Label = $NameLabel


func _ready() -> void:
	_rng.randomize()
	emotion_bubble.visible = false
	floating_icon.visible = false


## Configures this NPC as a visiting Customer following street -> shelf -> counter/exit.
func setup_customer(
	is_happy: bool,
	spawn_pos: Vector2,
	browse_path: Array[Vector2],
	counter_pos: Vector2,
	exit_path: Array[Vector2],
	variant: int = -1
) -> void:
	npc_type = NPCType.CUSTOMER
	_is_happy_buyer = is_happy
	global_position = spawn_pos
	_waypoints = browse_path.duplicate()
	_waypoint_index = 0
	_counter_pos = counter_pos
	_exit_waypoints = exit_path.duplicate()
	_customer_phase = CustomerPhase.ENTERING
	walk_speed = _rng.randf_range(44.0, 56.0)

	var chosen_variant: int = variant if variant >= 0 else _rng.randi_range(0, 3)
	if sprite != null:
		sprite.texture = PlaceholderArt.get_customer_texture(chosen_variant)
	if name_label != null:
		name_label.visible = false


## Configures this NPC as an Employee seated at an office workstation.
func setup_employee(emp_id: String, emp_name: String, role: String, desk_pos: Vector2) -> void:
	npc_type = NPCType.EMPLOYEE
	employee_id = emp_id
	employee_role = role
	global_position = desk_pos
	_mood_check_timer = _rng.randf_range(1.5, 4.0)

	if sprite != null:
		sprite.texture = PlaceholderArt.get_employee_texture(role)
	if name_label != null:
		# Show short given name under employee for easy visual tracking
		var parts: PackedStringArray = emp_name.split(" ")
		name_label.text = parts[parts.size() - 1] if parts.size() > 0 else emp_name
		name_label.visible = true


func set_workstation_assignment(has_desk: bool, seat_pos: Vector2, bed_pos: Vector2) -> void:
	_has_workstation = has_desk
	_work_seat_pos = seat_pos
	_bed_sleep_pos = bed_pos
	if has_desk:
		_is_sleeping_on_bed = false
		sprite.rotation = 0.0
		global_position = seat_pos
	else:
		_idle_action_timer = 0.1


func _process(delta: float) -> void:
	if _bubble_hide_timer > 0.0:
		_bubble_hide_timer -= delta
		emotion_bubble.position.y = -17.0 + sin(Time.get_ticks_msec() * 0.008) * 1.2
		if _bubble_hide_timer <= 0.0:
			emotion_bubble.visible = false
			_is_slacking_now = false

	if npc_type == NPCType.CUSTOMER:
		_process_customer(delta)
	else:
		_process_employee(delta)


# ==============================================================================
# CUSTOMER BEHAVIOR
# ==============================================================================

func _process_customer(delta: float) -> void:
	match _customer_phase:
		CustomerPhase.ENTERING:
			if _move_along_waypoints(delta):
				_customer_phase = CustomerPhase.BROWSING
				_phase_timer = _rng.randf_range(0.75, 1.35)
				sprite.position.y = 0.0

		CustomerPhase.BROWSING:
			_phase_timer -= delta
			if _phase_timer <= 0.0:
				if _is_happy_buyer:
					_customer_phase = CustomerPhase.TO_COUNTER
					_waypoints = [_counter_pos]
					_waypoint_index = 0
				else:
					# Overpriced, bad quality, or out of stock -> angry bubble & leave immediately
					_show_emotion("angry", 2.4)
					_play_angry_shake()
					_start_exiting()

		CustomerPhase.TO_COUNTER:
			if _move_along_waypoints(delta):
				_customer_phase = CustomerPhase.PAYING
				_phase_timer = 0.85
				sprite.position.y = 0.0
				# Completed order -> smile bubble + rising golden coin!
				_show_emotion("happy", 2.2)
				_play_floating_money()

		CustomerPhase.PAYING:
			_phase_timer -= delta
			if _phase_timer <= 0.0:
				_start_exiting()

		CustomerPhase.EXITING:
			if _move_along_waypoints(delta):
				queue_free()


func _start_exiting() -> void:
	_customer_phase = CustomerPhase.EXITING
	_waypoints = _exit_waypoints.duplicate()
	_waypoint_index = 0


func _move_along_waypoints(delta: float) -> bool:
	if _waypoint_index >= _waypoints.size():
		return true

	var target: Vector2 = _waypoints[_waypoint_index]
	var diff: Vector2 = target - global_position
	var step: float = walk_speed * delta

	if diff.length() <= step + 1.5:
		global_position = target
		_waypoint_index += 1
		return _waypoint_index >= _waypoints.size()

	var dir: Vector2 = diff.normalized()
	global_position += dir * step
	_walk_anim_time += delta
	sprite.position.y = -absf(sin(_walk_anim_time * 11.0)) * 1.4
	if absf(dir.x) > 0.1:
		sprite.flip_h = dir.x < 0.0
	return false


func _play_floating_money() -> void:
	floating_icon.texture = PlaceholderArt.get_emotion_icon("money")
	floating_icon.visible = true
	floating_icon.position = Vector2(7.0, -14.0)
	floating_icon.modulate = Color(1.0, 1.0, 1.0, 1.0)

	var tween: Tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(floating_icon, "position:y", -30.0, 1.15).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(floating_icon, "modulate:a", 0.0, 1.15).set_delay(0.25)
	tween.chain().tween_callback(func() -> void: floating_icon.visible = false)


func _play_angry_shake() -> void:
	var tween: Tween = create_tween()
	tween.tween_property(sprite, "position:x", -2.0, 0.06)
	tween.tween_property(sprite, "position:x", 2.0, 0.06)
	tween.tween_property(sprite, "position:x", -1.5, 0.06)
	tween.tween_property(sprite, "position:x", 0.0, 0.06)


# ==============================================================================
# EMPLOYEE BEHAVIOR (OBSERVABLE MORALE / SLACKING)
# ==============================================================================

func _process_employee(delta: float) -> void:
	# Ca làm việc hành chính của nhân viên: 08:00 - 18:00 (hết giờ thì về nhà nghỉ!)
	var in_shift: bool = GameManager.is_staff_working_hours() if GameManager != null else true
	visible = in_shift
	if not in_shift:
		return

	# Nếu KHÔNG CÓ BÀN GHẾ + LAPTOP -> Đi lượn quanh phòng hoặc leo lên giường nằm ngủ suốt ca làm!
	if not _has_workstation:
		_idle_action_timer -= delta
		if _idle_action_timer <= 0.0:
			if _rng.randf() < 0.55:
				# Đi ra giường ngủ nằm đánh giấc!
				_idle_target_pos = _bed_sleep_pos + Vector2(_rng.randf_range(-4.0, 4.0), _rng.randf_range(-3.0, 3.0))
				_is_sleeping_on_bed = true
				_idle_action_timer = _rng.randf_range(6.0, 10.0)
			else:
				# Đi lượn loanh quanh trong Phòng Trọ
				_idle_target_pos = Vector2(_rng.randf_range(138.0, 304.0), _rng.randf_range(168.0, 232.0))
				_is_sleeping_on_bed = false
				_idle_action_timer = _rng.randf_range(3.5, 6.0)

		var diff: Vector2 = _idle_target_pos - global_position
		if diff.length() > 3.0:
			var dir: Vector2 = diff.normalized()
			global_position += dir * 32.0 * delta
			_walk_anim_time += delta
			sprite.rotation = 0.0
			sprite.position.y = -absf(sin(_walk_anim_time * 9.0)) * 1.2
			if absf(dir.x) > 0.1:
				sprite.flip_h = dir.x < 0.0
		else:
			sprite.position.y = 0.0
			if _is_sleeping_on_bed:
				sprite.rotation = -PI * 0.5 # Nằm ngang ngủ trên giường!
				if _bubble_hide_timer <= 0.0:
					_show_emotion("sleepy", 3.2)
			else:
				sprite.rotation = 0.0
				if _bubble_hide_timer <= 0.0:
					_show_emotion("phone", 2.4)
		return

	sprite.rotation = 0.0
	# Subtle typing/working bob when engaged; still when slacking
	if not _is_slacking_now:
		_work_bob_time += delta
		sprite.position.y = -absf(sin(_work_bob_time * 4.5)) * 0.6
	else:
		sprite.position.y = 0.0

	_mood_check_timer -= delta
	if _mood_check_timer > 0.0:
		return

	var emp: HRManager.Employee = HRManager.find_employee(employee_id)
	if emp == null:
		queue_free()
		return

	# Có bàn laptop nhưng CHƯA ĐƯỢC GIAO VIỆC -> Ngồi bấm điện thoại rảnh rỗi!
	if emp.assigned_task == "none":
		_mood_check_timer = 3.5
		_is_slacking_now = true
		_show_emotion("phone", 2.8)
		return

	# Check morale & laziness -> show sleepy or scrolling-phone icon overhead
	if emp.morale < 35.0:
		_mood_check_timer = _rng.randf_range(3.2, 5.2)
		var roll: float = _rng.randf()
		if roll < 0.40:
			_is_slacking_now = true
			_show_emotion("sleepy", 2.6)
		elif roll < 0.78:
			_is_slacking_now = true
			_show_emotion("phone", 2.6)
		else:
			_is_slacking_now = true
			_show_emotion("angry", 2.2)
	elif emp.morale < 58.0 or emp.skill < 42.0 or emp.workload == HRManager.WORKLOAD_LIGHT:
		_mood_check_timer = _rng.randf_range(4.8, 8.0)
		var slack_chance: float = 0.58 if emp.morale < 58.0 else 0.35
		if _rng.randf() < slack_chance:
			_is_slacking_now = true
			var icon: String = "sleepy" if _rng.randf() < 0.5 else "phone"
			_show_emotion(icon, 2.5)
	else:
		_mood_check_timer = _rng.randf_range(6.5, 11.0)
		# Even normal staff with hidden low honesty or low discipline occasionally peek at phone
		if emp.honesty < 45.0 and _rng.randf() < 0.32:
			_is_slacking_now = true
			_show_emotion("phone", 2.2)
		elif emp.morale >= 78.0 and _rng.randf() < 0.25:
			_show_emotion("happy", 1.8)


func _show_emotion(emotion_name: String, duration: float) -> void:
	emotion_bubble.texture = PlaceholderArt.get_emotion_icon(emotion_name)
	emotion_bubble.visible = true
	emotion_bubble.position = Vector2(0.0, -17.0)
	_bubble_hide_timer = duration


func _draw() -> void:
	draw_rect(Rect2(-5.0, 5.0, 10.0, 3.0), Color(0.0, 0.0, 0.0, 0.25))
