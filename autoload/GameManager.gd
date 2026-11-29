extends Node
## Manages workday clock, day-to-day lifecycle, ambient customer spawning,
## and JSON persistence to user://save.json.

const SAVE_PATH: String = "user://save.json"
const SAVE_VERSION: int = 2 # v2: Tiền tệ VNĐ & 100% Tiếng Việt

const START_HOUR: int = 8
const END_HOUR: int = 22
const MINUTES_PER_REAL_SECOND: float = 10.0

var current_day: int = 1
var current_hour: int = START_HOUR
var current_minute: int = 0
var is_day_running: bool = false
var is_waiting_for_next_day: bool = false
var is_paused: bool = false
var time_scale: float = 1.0
var auto_load_on_start: bool = true

var _minute_accumulator: float = 0.0
var _customer_spawn_timer: float = 0.0
var _next_customer_interval: float = 6.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	# Defer session init so all Autoloads (EconomyEngine, HRManager) finish _ready() first.
	call_deferred("_initialize_session")


func _notification(what: int) -> void:
	# Guarantee zero data loss when mobile users minimize, lock screen, or close the app
	match what:
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_CLOSE_REQUEST:
			if EconomyEngine != null and HRManager != null:
				save_game()


## Computes Safe Area margins in logical viewport units (640x360 canvas_items space)
## for iPhone notch / Dynamic Island and Android punch-hole / gesture bars.
func get_safe_area_insets() -> Dictionary:
	if not OS.has_feature("mobile"):
		return {"left": 0.0, "top": 0.0, "right": 0.0, "bottom": 0.0}

	var vp: Viewport = get_viewport()
	if vp == null:
		return {"left": 0.0, "top": 0.0, "right": 0.0, "bottom": 0.0}

	var screen_size: Vector2i = DisplayServer.screen_get_size()
	if screen_size.x <= 0 or screen_size.y <= 0:
		return {"left": 0.0, "top": 0.0, "right": 0.0, "bottom": 0.0}

	var safe_rect: Rect2i = DisplayServer.get_display_safe_area()
	var visible_size: Vector2 = vp.get_visible_rect().size
	var scale_x: float = visible_size.x / float(screen_size.x)
	var scale_y: float = visible_size.y / float(screen_size.y)

	var left_px: int = maxi(0, safe_rect.position.x)
	var top_px: int = maxi(0, safe_rect.position.y)
	var right_px: int = maxi(0, screen_size.x - (safe_rect.position.x + safe_rect.size.x))
	var bottom_px: int = maxi(0, screen_size.y - (safe_rect.position.y + safe_rect.size.y))

	return {
		"left": float(left_px) * scale_x,
		"top": float(top_px) * scale_y,
		"right": float(right_px) * scale_x,
		"bottom": float(bottom_px) * scale_y,
	}


func _initialize_session() -> void:
	if auto_load_on_start and has_save_file():
		if load_game():
			return
	start_new_game(false)


func _process(delta: float) -> void:
	if not is_day_running or is_paused or is_waiting_for_next_day:
		return
	if EconomyEngine.is_bankrupt:
		is_day_running = false
		return

	var scaled_delta: float = delta * clampf(time_scale, 0.0, 4.0)
	if scaled_delta <= 0.0:
		return

	# Advance in-game clock
	_minute_accumulator += scaled_delta * MINUTES_PER_REAL_SECOND
	if _minute_accumulator >= 1.0:
		var whole_mins: int = int(floorf(_minute_accumulator))
		_minute_accumulator -= float(whole_mins)
		_advance_clock_minutes(whole_mins)

	# Periodically spawn ambient customers during business hours matching real funnel traffic
	_customer_spawn_timer += scaled_delta
	if _customer_spawn_timer >= _next_customer_interval:
		_customer_spawn_timer = 0.0
		var preview: Dictionary = EconomyEngine.estimate_daily_traffic_preview()
		var expected_visits: int = int(preview["expected_visits"])
		_schedule_next_customer_spawn()
		if expected_visits > 0:
			var happy_prob: float = float(preview["happy_purchase_prob"])
			EventBus.customer_spawned.emit(_rng.randf() < happy_prob)


func _advance_clock_minutes(minutes_to_add: int) -> void:
	var prev_ten_min_bucket: int = int(floorf(float(current_minute) / 10.0))
	current_minute += minutes_to_add
	while current_minute >= 60:
		current_minute -= 60
		current_hour += 1

	var new_ten_min_bucket: int = int(floorf(float(current_minute) / 10.0))
	if current_hour >= END_HOUR:
		current_hour = END_HOUR
		current_minute = 0
		EventBus.time_updated.emit(current_day, current_hour, current_minute)
		end_day_now()
		return

	if new_ten_min_bucket != prev_ten_min_bucket or minutes_to_add >= 10:
		EventBus.time_updated.emit(current_day, current_hour, current_minute)


func _schedule_next_customer_spawn() -> void:
	# Scale visual NPC spawn interval proportionally to EconomyEngine's real expected daily visits
	# Full workday = (END_HOUR - START_HOUR) * 60 / MINUTES_PER_REAL_SECOND = 84 real seconds at 1x
	var preview: Dictionary = EconomyEngine.estimate_daily_traffic_preview()
	var expected_visits: int = int(preview["expected_visits"])
	if expected_visits <= 0:
		_next_customer_interval = 12.0
		return

	# Represent every ~6-8 visits as 1 visual customer walking in (capped 2..28 NPCs/day for smooth mobile FPS)
	var visual_customers_per_day: float = clampf(float(expected_visits) / 6.0, 2.0, 28.0)
	var workday_seconds: float = float((END_HOUR - START_HOUR) * 60) / MINUTES_PER_REAL_SECOND
	var base_interval: float = clampf(workday_seconds / visual_customers_per_day, 2.2, 16.0)
	_next_customer_interval = _rng.randf_range(base_interval * 0.75, base_interval * 1.25)


# ==============================================================================
# DAY LIFECYCLE CONTROLS
# ==============================================================================

func start_new_game(overwrite_save: bool = true) -> void:
	current_day = 1
	current_hour = START_HOUR
	current_minute = 0
	_minute_accumulator = 0.0
	_customer_spawn_timer = 0.0
	is_paused = false
	is_waiting_for_next_day = false
	is_day_running = true

	HRManager.reset_state()
	EconomyEngine.reset_state()
	_schedule_next_customer_spawn()

	EventBus.day_started.emit(current_day)
	EventBus.time_updated.emit(current_day, current_hour, current_minute)

	if overwrite_save:
		save_game()


## Ends the current workday immediately (called by clock at 22:00 or by player button).
func end_day_now() -> Dictionary:
	if is_waiting_for_next_day:
		return EconomyEngine.last_daily_report

	is_day_running = false
	is_waiting_for_next_day = true
	current_hour = END_HOUR
	current_minute = 0
	EventBus.time_updated.emit(current_day, current_hour, current_minute)

	var report: Dictionary = EconomyEngine.simulate_end_of_day(current_day)
	save_game()
	return report


## Starts the following workday after the player reviews the Daily Report.
func start_next_day() -> void:
	if EconomyEngine.is_bankrupt:
		return

	current_day += 1
	current_hour = START_HOUR
	current_minute = 0
	_minute_accumulator = 0.0
	_customer_spawn_timer = 0.0
	is_waiting_for_next_day = false
	is_day_running = true

	EconomyEngine.prepare_market_for_day(current_day)

	# Auto-refresh job market candidates every 2 days (free)
	if current_day % 2 == 1:
		HRManager.refresh_candidates(4, false)

	_schedule_next_customer_spawn()
	EventBus.day_started.emit(current_day)
	EventBus.time_updated.emit(current_day, current_hour, current_minute)
	EventBus.business_updated.emit()
	save_game()


func set_paused(paused: bool) -> void:
	is_paused = paused


func set_time_scale(new_scale: float) -> void:
	time_scale = clampf(new_scale, 0.0, 4.0)


func get_formatted_time() -> String:
	return "%02d:%02d" % [current_hour, current_minute]


func get_formatted_day_clock() -> String:
	return "Ngày %d - %02d:%02d" % [current_day, current_hour, current_minute]


# ==============================================================================
# SAVE / LOAD SYSTEM (user://save.json)
# ==============================================================================

func has_save_file() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


func save_game() -> bool:
	var payload: Dictionary = {
		"save_version": SAVE_VERSION,
		"saved_at_unix": Time.get_unix_time_from_system(),
		"game_manager": {
			"current_day": current_day,
			"current_hour": current_hour,
			"current_minute": current_minute,
			"is_waiting_for_next_day": is_waiting_for_next_day,
			"time_scale": time_scale,
		},
		"hr_manager": HRManager.serialize(),
		"economy_engine": EconomyEngine.serialize(),
	}

	var json_text: String = JSON.stringify(payload, "\t")
	var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_error("GameManager: Failed to open '%s' for writing. Error: %d" % [
			SAVE_PATH, FileAccess.get_open_error()
		])
		return false

	file.store_string(json_text)
	file.close()
	return true


func load_game() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false

	var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		push_error("GameManager: Failed to open '%s' for reading. Error: %d" % [
			SAVE_PATH, FileAccess.get_open_error()
		])
		return false

	var raw_text: String = file.get_as_text()
	file.close()

	var json: JSON = JSON.new()
	var parse_err: Error = json.parse(raw_text)
	if parse_err != OK:
		push_error("GameManager: Corrupt save file JSON at line %d: %s" % [
			json.get_error_line(), json.get_error_message()
		])
		return false

	var parsed_data: Variant = json.get_data()
	if not (parsed_data is Dictionary):
		push_error("GameManager: Save root must be a Dictionary.")
		return false

	var root: Dictionary = parsed_data as Dictionary
	if int(root.get("save_version", 1)) < SAVE_VERSION:
		return false

	var gm_raw: Variant = root.get("game_manager", {})
	if gm_raw is Dictionary:
		var gm: Dictionary = gm_raw as Dictionary
		current_day = maxi(1, int(gm.get("current_day", 1)))
		current_hour = clampi(int(gm.get("current_hour", START_HOUR)), START_HOUR, END_HOUR)
		current_minute = clampi(int(gm.get("current_minute", 0)), 0, 59)
		is_waiting_for_next_day = bool(gm.get("is_waiting_for_next_day", false))
		time_scale = clampf(float(gm.get("time_scale", 1.0)), 0.0, 4.0)

	var hr_raw: Variant = root.get("hr_manager", {})
	if hr_raw is Dictionary:
		HRManager.deserialize(hr_raw as Dictionary)

	var eco_raw: Variant = root.get("economy_engine", {})
	if eco_raw is Dictionary:
		EconomyEngine.deserialize(eco_raw as Dictionary)

	is_paused = false
	is_day_running = not is_waiting_for_next_day and not EconomyEngine.is_bankrupt
	_minute_accumulator = 0.0
	_customer_spawn_timer = 0.0
	_schedule_next_customer_spawn()

	EventBus.game_loaded.emit()
	EventBus.time_updated.emit(current_day, current_hour, current_minute)
	return true


func delete_save_file() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return true
	var err: Error = DirAccess.remove_absolute(SAVE_PATH)
	if err != OK:
		push_error("GameManager: Could not delete save file '%s'. Error: %d" % [SAVE_PATH, err])
		return false
	return true
