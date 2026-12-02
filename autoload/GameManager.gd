extends Node
## Quản lý vòng đời ngày làm việc, hồ sơ nhân vật, đơn giao hàng thực tế trong khu phố,
## hướng dẫn tân thủ từng bước, Safe Area di động và Lưu/Tải JSON (user://save.json).

const SAVE_PATH: String = "user://save.json"
const SAVE_VERSION: int = 3 # v3: Tạo nhân vật + Phòng trọ + Khu phố giao hàng thực tế + Hướng dẫn

# Một ngày đủ 24 giờ như đời thực: thức dậy 06:00, ngày kết thúc lúc 06:00 sáng hôm sau (hoặc khi đi ngủ).
const START_HOUR: int = 6
const END_HOUR: int = 6
const SHOP_OPEN_HOUR: int = 7
const SHOP_CLOSE_HOUR: int = 22
const MINUTES_PER_REAL_SECOND: float = 1.5 # 1 ngày game = 16 phút thật

## Tọa độ chuẩn các địa điểm trong bản đồ Thị Trấn Quanh Co 96x72 ô (1536x1152 px)
const LOCATIONS: Dictionary = {
	"phong_tro": {
		"name": "Phòng Trọ Của Bạn",
		"pos": Vector2(216.0, 210.0),
		"desc": "Phòng trọ ấm cúng ở ngõ Tây Bắc — nơi có Giường Ngủ và Bàn Máy Tính điều hành.",
	},
	"giuong_ngu": {
		"name": "Giường Ngủ (Phòng Trọ)",
		"pos": Vector2(148.0, 154.0),
		"desc": "Đi ngủ để kết thúc ngày và xem báo cáo lời/lỗ.",
	},
	"ban_dieu_hanh": {
		"name": "Bàn Máy Tính (Phòng Trọ)",
		"pos": Vector2(268.0, 146.0),
		"desc": "Điều hành giá bán, quảng cáo 3 kênh độc lập, nhân sự và tài chính.",
	},
	"cua_hang": {
		"name": "Cửa Hàng / Văn Phòng",
		"pos": Vector2(928.0, 240.0),
		"desc": "Mặt tiền Đại Lộ Đông Bắc — đón khách mua hàng trực tiếp cả ngày.",
	},
	"quan_co_ba": {
		"name": "Quán Ăn Cô Ba",
		"pos": Vector2(232.0, 660.0),
		"desc": "Góc Phố Ẩm Thực Tây Nam — hay có đơn giao đồ ăn gần.",
	},
	"chung_cu": {
		"name": "Chung Cư Hạnh Phúc",
		"pos": Vector2(752.0, 960.0),
		"desc": "Khu dân cư Nam Quảng Trường — đông khách đặt đồ ăn & hàng hóa.",
	},
	"cho_dau_moi": {
		"name": "Chợ Đầu Mối Nhập Hàng",
		"pos": Vector2(1312.0, 624.0),
		"desc": "Khu Chợ Sỉ Phía Đông (khá xa — có xe đạp/xe máy đi rất nhanh!).",
	},
	"quan_via_he": {
		"name": "Quán Ăn Vỉa Hè (Công Viên)",
		"pos": Vector2(560.0, 360.0),
		"desc": "Xe đẩy bánh mì, trà đá, cà phê, phở bò ngay cạnh Công Viên giúp hồi thể lực nhanh.",
	},
}

## Hệ thống Phương tiện Di chuyển thực tế (Đi bộ chậm hơn ô tô nhiều -> động lực mua xe!)
const VEHICLES: Dictionary = {
	"walk": {
		"name": "Đi bộ",
		"price": 0.0,
		"speed": 62.0,
		"speed_kmh": 5,
		"energy_mult": 1.0,
		"pay_mult": 1.0,
		"desc": "Miễn phí, di chuyển chậm (5 km/h) — chỉ tiện chạy đơn gần.",
	},
	"bicycle": {
		"name": "Xe Đạp Thành Phố",
		"price": 1500000.0,
		"speed": 108.0,
		"speed_kmh": 18,
		"energy_mult": 0.75,
		"pay_mult": 1.25,
		"desc": "Nhanh hơn nhiều so với đi bộ (18 km/h), giảm 25% thể lực giao hàng và tăng 25% thưởng đơn.",
	},
	"motorbike": {
		"name": "Xe Máy Tay Ga",
		"price": 18000000.0,
		"speed": 168.0,
		"speed_kmh": 45,
		"energy_mult": 0.50,
		"pay_mult": 1.65,
		"desc": "Phóng nhanh khắp phố (45 km/h), giảm 50% thể lực và mở khóa đơn giao xa trả cao hơn.",
	},
	"car": {
		"name": "Ô Tô 4 Chỗ",
		"price": 120000000.0,
		"speed": 225.0,
		"speed_kmh": 65,
		"energy_mult": 0.20,
		"pay_mult": 2.40,
		"desc": "Tốc độ tối đa (65 km/h), gần như không tốn thể lực và nhận đơn giao sỉ thu nhập cao!",
	},
}

const ORIGINS: Dictionary = {
	"student": {
		"title": "Sinh viên mới ra trường",
		"cash": 4500000.0,
		"stock": 5,
		"reputation": 40.0,
		"desc": "Vốn ít (4,5 triệu, 5 sản phẩm), nên mở điện thoại đi giao hàng tích vốn trước rồi mới đốt quảng cáo.",
	},
	"office_worker": {
		"title": "Nhân viên văn phòng khởi nghiệp",
		"cash": 9000000.0,
		"stock": 10,
		"reputation": 52.0,
		"desc": "Vốn khá (9 triệu, 10 sản phẩm), có sẵn mối quan hệ và uy tín khởi đầu 52.",
	},
	"merchant": {
		"title": "Con nhà buôn bán nhỏ",
		"cash": 12500000.0,
		"stock": 15,
		"reputation": 50.0,
		"desc": "Vốn tốt (12,5 triệu, 15 sản phẩm sẵn kho), có thể kinh doanh ngay nhưng cẩn thận cháy quảng cáo!",
	},
}

# --- Thời gian & Vòng đời ---
var current_day: int = 1
var current_hour: int = START_HOUR
var current_minute: int = 0
var is_day_running: bool = false
var is_waiting_for_next_day: bool = false
var is_paused: bool = false
var time_scale: float = 1.0
var auto_load_on_start: bool = true

# --- Hồ sơ nhân vật ---
var has_created_character: bool = false
var player_name: String = "Minh Khởi Nghiệp"
var hair_index: int = 0
var shirt_index: int = 0
var skin_index: int = 0
var origin_id: String = "merchant"

# --- Hệ thống Giao hàng thực tế (Nhận trên Điện thoại -> Tới quán lấy -> Tới nhà giao) ---
var available_deliveries: Array[Dictionary] = []
var active_delivery: Dictionary = {} # Rỗng nếu chưa nhận; có key "state": "to_pickup" | "to_dropoff"
var deliveries_completed: int = 0
var _delivery_counter: int = 1

# --- Hệ thống Hướng dẫn tân thủ 6 bước ---
# 0: Di chuyển trong phòng trọ
# 1: Mở Điện thoại & nhận 1 đơn giao hàng
# 2: Đi tới điểm lấy hàng (Quán Cô Ba / Chợ Đầu Mối) nhận đồ
# 3: Mang hàng giao tới tận nơi cho khách nhận tiền
# 4: Về Bàn Máy Tính trong phòng trọ mở Bảng điều hành
# 5: Lại gần Giường Ngủ kết thúc ngày xem Báo cáo Lời/Lỗ
var tutorial_step: int = 0
var tutorial_completed: bool = false

# --- Phương tiện sở hữu & đang sử dụng ---
var owned_vehicles: Array[String] = ["walk"]
var equipped_vehicle: String = "walk"

# --- Mục tiêu dẫn đường hiện tại ---
var nav_active: bool = false
var nav_target_pos: Vector2 = Vector2.ZERO
var nav_label: String = ""

var _minute_accumulator: float = 0.0
var _customer_spawn_timer: float = 0.0
var _next_customer_interval: float = 8.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	call_deferred("_initialize_session")


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_CLOSE_REQUEST:
			if has_created_character and EconomyEngine != null and HRManager != null:
				save_game()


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
	# Chưa có file lưu hợp lệ -> chờ người chơi tạo nhân vật trên CharacterCreator
	has_created_character = false
	is_day_running = false
	generate_daily_deliveries()


func _process(delta: float) -> void:
	if not has_created_character or not is_day_running or is_paused or is_waiting_for_next_day:
		return
	# Đồng hồ đứng yên trong lúc làm quen hướng dẫn (chỉ chạy khi tới bước đi ngủ hoặc đã xong)
	if not tutorial_completed and tutorial_step < 5:
		return
	if EconomyEngine.is_bankrupt:
		is_day_running = false
		return

	var scaled_delta: float = delta * clampf(time_scale, 0.0, 4.0)
	if scaled_delta <= 0.0:
		return

	_minute_accumulator += scaled_delta * MINUTES_PER_REAL_SECOND
	if _minute_accumulator >= 1.0:
		var whole_mins: int = int(floorf(_minute_accumulator))
		_minute_accumulator -= float(whole_mins)
		_advance_clock_minutes(whole_mins)

	# Trừ dần tiền quảng cáo trong giờ mở cửa & sinh đơn hàng THỜI GIAN THỰC (trừ kho + cộng tiền ngay!)
	if is_shop_open():
		var shop_elapsed_mins: float = float((current_hour - SHOP_OPEN_HOUR) * 60 + current_minute)
		var shop_total_mins: float = float((SHOP_CLOSE_HOUR - SHOP_OPEN_HOUR) * 60)
		EconomyEngine.charge_intraday_ad_slice(shop_elapsed_mins / maxf(1.0, shop_total_mins))

	_customer_spawn_timer += scaled_delta
	if _customer_spawn_timer >= _next_customer_interval:
		_customer_spawn_timer = 0.0
		var preview: Dictionary = EconomyEngine.estimate_daily_traffic_preview()
		var expected_orders: int = int(preview["expected_orders"])
		_schedule_next_customer_spawn()
		if is_shop_open() and expected_orders > 0:
			var order_res: Dictionary = EconomyEngine.process_intraday_order()
			EventBus.customer_spawned.emit(bool(order_res.get("sold", false)))


func is_shop_open() -> bool:
	return current_hour >= SHOP_OPEN_HOUR and current_hour < SHOP_CLOSE_HOUR


func is_staff_working_hours() -> bool:
	return current_hour >= 8 and current_hour < 18


func get_day_elapsed_minutes() -> int:
	return ((current_hour - START_HOUR + 24) % 24) * 60 + current_minute


func _advance_clock_minutes(minutes_to_add: int) -> void:
	var prev_ten_min_bucket: int = int(floorf(float(current_minute) / 10.0))
	var elapsed_before: int = get_day_elapsed_minutes()
	current_minute += minutes_to_add
	while current_minute >= 60:
		current_minute -= 60
		current_hour = (current_hour + 1) % 24

	var new_ten_min_bucket: int = int(floorf(float(current_minute) / 10.0))
	# Tiêu hao nhẹ thể lực theo thời gian thực tế trong ngày (~1,5% mỗi giờ trôi qua)
	EconomyEngine.drain_energy(float(minutes_to_add) * 0.025)
	# Kiểm tra đơn nhập kho giao hàng đã về tới nơi chưa
	var arrived_shipments: Array[String] = EconomyEngine.process_pending_shipments(current_day * 1440 + current_hour * 60 + current_minute)
	for msg: String in arrived_shipments:
		EventBus.notification_pushed.emit(msg, "success")

	# Thực thi các nhiệm vụ tự động của nhân viên (có đủ bàn laptop & đã được giao việc)
	if HRManager.has_active_task("market_radar") and not EconomyEngine.is_market_research_active(current_day):
		EconomyEngine.market_research_unlocked_day = current_day
		EventBus.business_updated.emit()
		EventBus.notification_pushed.emit("Nhân viên Nghiên cứu Thị trường đã mở khóa miễn phí Radar hôm nay!", "success")
	if HRManager.has_active_task("auto_pickup") and not EconomyEngine.pending_pickups.is_empty():
		var auto_pick: Dictionary = EconomyEngine.collect_pending_pickups()
		if bool(auto_pick.get("ok", false)):
			EventBus.notification_pushed.emit("Nhân viên Kho vừa tự ra Chợ Đầu Mối ôm hàng về: %s" % str(auto_pick.get("message", "")), "success")
	if HRManager.has_active_task("create_content") and EconomyEngine.creative_age_days >= 3:
		EconomyEngine.creative_age_days = 0
		EconomyEngine.creative_quality = clampf(EconomyEngine.creative_quality + 12.0, 65.0, 96.0)
		EconomyEngine.creative_name = "Mẫu QC Nhân viên thiết kế #%d" % current_day
		EventBus.business_updated.emit()
		EventBus.notification_pushed.emit("Nhân viên Tiếp thị vừa tự thiết kế mẫu quảng cáo mới miễn phí!", "success")
	if elapsed_before + minutes_to_add >= 24 * 60:
		current_hour = START_HOUR
		current_minute = 0
		EventBus.time_updated.emit(current_day, current_hour, current_minute)
		end_day_now()
		return

	if new_ten_min_bucket != prev_ten_min_bucket or minutes_to_add >= 10:
		EventBus.time_updated.emit(current_day, current_hour, current_minute)


func _schedule_next_customer_spawn() -> void:
	var preview: Dictionary = EconomyEngine.estimate_daily_traffic_preview()
	var expected_orders: int = int(preview["expected_orders"])
	if expected_orders <= 0:
		_next_customer_interval = 14.0
		return

	var workday_seconds: float = float((SHOP_CLOSE_HOUR - SHOP_OPEN_HOUR) * 60) / MINUTES_PER_REAL_SECOND
	var base_interval: float = clampf(workday_seconds / float(maxi(1, expected_orders)), 2.5, 45.0)
	_next_customer_interval = _rng.randf_range(base_interval * 0.72, base_interval * 1.28)


# ==============================================================================
# TẠO NHÂN VẬT & KHỞI ĐẦU VÁN MỚI
# ==============================================================================

func create_character_and_start(
	chosen_name: String,
	hair_i: int,
	shirt_i: int,
	skin_i: int,
	chosen_origin: String
) -> void:
	var clean_name: String = chosen_name.strip_edges()
	player_name = clean_name if not clean_name.is_empty() else "Minh Khởi Nghiệp"
	hair_index = hair_i
	shirt_index = shirt_i
	skin_index = skin_i
	origin_id = chosen_origin if ORIGINS.has(chosen_origin) else "merchant"
	has_created_character = true

	start_new_game(false)

	# Áp dụng vốn, tồn kho & uy tín theo Xuất thân đã chọn
	var origin: Dictionary = ORIGINS[origin_id] as Dictionary
	EconomyEngine.cash = float(origin["cash"])
	EconomyEngine.inventory_units = int(origin["stock"])
	EconomyEngine.brand_reputation = float(origin["reputation"])
	EventBus.cash_changed.emit(EconomyEngine.cash)
	EventBus.business_updated.emit()

	tutorial_step = 0
	tutorial_completed = false
	active_delivery.clear()
	deliveries_completed = 0
	generate_daily_deliveries()

	EventBus.character_created.emit({
		"name": player_name,
		"hair_index": hair_index,
		"shirt_index": shirt_index,
		"skin_index": skin_index,
		"origin_id": origin_id,
	})
	_emit_tutorial_state()
	save_game()


func start_new_game(overwrite_save: bool = true) -> void:
	current_day = 1
	current_hour = START_HOUR
	current_minute = 0
	_minute_accumulator = 0.0
	_customer_spawn_timer = 0.0
	is_paused = false
	is_waiting_for_next_day = false
	is_day_running = has_created_character
	owned_vehicles = ["walk"]
	equipped_vehicle = "walk"
	active_delivery.clear()
	clear_navigation()

	HRManager.reset_state()
	EconomyEngine.reset_state()
	generate_daily_deliveries()
	_schedule_next_customer_spawn()

	EventBus.day_started.emit(current_day)
	EventBus.time_updated.emit(current_day, current_hour, current_minute)
	EventBus.delivery_updated.emit()

	if overwrite_save and has_created_character:
		save_game()


func end_day_now() -> Dictionary:
	if EconomyEngine.is_bankrupt:
		return EconomyEngine.last_daily_report

	# Hoàn thành bước hướng dẫn cuối nếu đang ở bước đi ngủ
	if not tutorial_completed and tutorial_step == 5:
		tutorial_completed = true
		_emit_tutorial_state()

	var finished_day: int = current_day
	var report: Dictionary = EconomyEngine.simulate_end_of_day(finished_day)

	# Nếu phá sản -> dừng lại để hiện bảng thông báo phá sản
	if EconomyEngine.is_bankrupt:
		is_day_running = false
		is_waiting_for_next_day = true
		save_game()
		return report

	# Sang ngày mới mượt mà luôn trong nền, KHÔNG chặn màn hình hay hủy đơn đang chạy!
	var net_p: float = float(report.get("net_profit", 0.0))
	var is_bill: bool = bool(report.get("is_billing_day", false))
	var sev: String = "success" if net_p >= 0.0 else "warn"
	if is_bill:
		var rent_u: float = float(report.get("daily_rent", 0.0)) + float(report.get("daily_utilities", 0.0))
		var pay_c: float = float(report.get("payroll_cost", 0.0))
		EventBus.notification_pushed.emit(
			"Chốt Cuối Tháng (Ngày %d): %s (Đã trừ Thuê+Điện %s & Lương %s)" % [
				finished_day,
				EconomyEngine.format_vnd_signed(net_p, true),
				EconomyEngine.format_vnd(rent_u, true),
				EconomyEngine.format_vnd(pay_c, true),
			],
			sev
		)
	else:
		EventBus.notification_pushed.emit(
			"Hết Ngày %d: Lời/Lỗ kinh doanh %s (Chưa trừ tiền nhà & lương cuối tháng)." % [
				finished_day,
				EconomyEngine.format_vnd_signed(net_p, true),
			],
			sev
		)

	current_day += 1
	current_hour = START_HOUR
	current_minute = 0
	_minute_accumulator = 0.0
	_customer_spawn_timer = 0.0
	is_waiting_for_next_day = false
	is_day_running = true

	EconomyEngine.prepare_market_for_day(current_day)
	if available_deliveries.size() < 3:
		generate_daily_deliveries()
	if current_day % 2 == 1:
		HRManager.refresh_candidates(4, false)

	_schedule_next_customer_spawn()
	EventBus.day_started.emit(current_day)
	EventBus.time_updated.emit(current_day, current_hour, current_minute)
	EventBus.business_updated.emit()
	EventBus.delivery_updated.emit()
	save_game()
	return report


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
	generate_daily_deliveries()

	if current_day % 2 == 1:
		HRManager.refresh_candidates(4, false)

	_schedule_next_customer_spawn()
	EventBus.day_started.emit(current_day)
	EventBus.time_updated.emit(current_day, current_hour, current_minute)
	EventBus.business_updated.emit()
	EventBus.delivery_updated.emit()
	save_game()


# ==============================================================================
# HỆ THỐNG ĐƠN GIAO HÀNG THỰC TẾ TRONG KHU PHỐ
# ==============================================================================

func generate_daily_deliveries() -> void:
	available_deliveries.clear()
	var veh: Dictionary = get_current_vehicle_info()
	var pay_mult: float = float(veh["pay_mult"])
	var en_mult: float = float(veh["energy_mult"])
	# Tiền công giao hàng thực tế tại Việt Nam (Đi bộ: 18k-38k/đơn; có xe đạp/xe máy/ô tô tăng thưởng & giảm mệt!)
	var templates: Array[Dictionary] = [
		{
			"title": "Giao 2 tô phở & trà sữa nóng",
			"pickup_id": "quan_co_ba",
			"dropoff_id": "chung_cu",
			"pay": snappedf(_rng.randf_range(18000.0, 26000.0) * pay_mult, 1000.0),
			"energy": snappedf(14.0 * en_mult, 1.0),
		},
		{
			"title": "Giao cơm trưa văn phòng",
			"pickup_id": "quan_co_ba",
			"dropoff_id": "cua_hang",
			"pay": snappedf(_rng.randf_range(22000.0, 32000.0) * pay_mult, 1000.0),
			"energy": snappedf(18.0 * en_mult, 1.0),
		},
		{
			"title": "Giao kiện hàng vật tư (đường xa)",
			"pickup_id": "cho_dau_moi",
			"dropoff_id": "chung_cu",
			"pay": snappedf(_rng.randf_range(28000.0, 40000.0) * pay_mult, 1000.0),
			"energy": snappedf(24.0 * en_mult, 1.0),
		},
		{
			"title": "Giao thùng nguyên liệu cho Quán Cô Ba",
			"pickup_id": "cho_dau_moi",
			"dropoff_id": "quan_co_ba",
			"pay": snappedf(_rng.randf_range(26000.0, 38000.0) * pay_mult, 1000.0),
			"energy": snappedf(22.0 * en_mult, 1.0),
		},
	]
	for tpl: Dictionary in templates:
		var pickup_loc: Dictionary = LOCATIONS[str(tpl["pickup_id"])] as Dictionary
		var dropoff_loc: Dictionary = LOCATIONS[str(tpl["dropoff_id"])] as Dictionary
		var job: Dictionary = {
			"id": "job_%d" % _delivery_counter,
			"title": str(tpl["title"]),
			"pickup_id": str(tpl["pickup_id"]),
			"pickup_name": str(pickup_loc["name"]),
			"dropoff_id": str(tpl["dropoff_id"]),
			"dropoff_name": str(dropoff_loc["name"]),
			"pay": float(tpl["pay"]),
			"energy": float(tpl["energy"]),
			"state": "available",
		}
		_delivery_counter += 1
		available_deliveries.append(job)


func accept_delivery_job(job_id: String) -> Dictionary:
	if not active_delivery.is_empty():
		return {"success": false, "message": "Bạn đang nhận 1 đơn giao hàng rồi! Hãy giao xong hoặc hủy đơn trước."}

	var found_idx: int = -1
	for i: int in range(available_deliveries.size()):
		if str(available_deliveries[i]["id"]) == job_id:
			found_idx = i
			break

	if found_idx == -1:
		return {"success": false, "message": "Đơn giao hàng này đã hết hạn."}

	var job: Dictionary = available_deliveries[found_idx].duplicate()
	var req_energy: float = float(job["energy"])
	if EconomyEngine.player_energy < req_energy:
		return {
			"success": false,
			"message": "Không đủ thể lực! Cần %.0f%% (hiện còn %.0f%%). Hãy về phòng trọ đi ngủ." % [
				req_energy, EconomyEngine.player_energy
			]
		}

	available_deliveries.remove_at(found_idx)
	job["state"] = "to_pickup"
	active_delivery = job

	var pickup_id: String = str(job["pickup_id"])
	set_navigation_to_location(pickup_id, "Lấy hàng: %s" % str(job["pickup_name"]))
	advance_tutorial_if_step(1)
	EventBus.delivery_updated.emit()

	return {
		"success": true,
		"message": "Đã nhận đơn '%s'! Hãy đi theo mũi tên tới %s để lấy hàng." % [
			str(job["title"]), str(job["pickup_name"])
		]
	}


func pickup_active_delivery() -> Dictionary:
	if active_delivery.is_empty() or str(active_delivery.get("state", "")) != "to_pickup":
		return {"success": false, "message": "Không có đơn hàng nào cần lấy tại đây."}

	active_delivery["state"] = "to_dropoff"
	var drop_id: String = str(active_delivery["dropoff_id"])
	set_navigation_to_location(drop_id, "Giao tới: %s" % str(active_delivery["dropoff_name"]))
	advance_tutorial_if_step(2)
	EventBus.delivery_updated.emit()

	return {
		"success": true,
		"message": "Đã nhận hàng trên tay! Hãy đi giao tới %s để nhận %s." % [
			str(active_delivery["dropoff_name"]), EconomyEngine.format_vnd(float(active_delivery["pay"]))
		]
	}


func complete_active_delivery() -> Dictionary:
	if active_delivery.is_empty() or str(active_delivery.get("state", "")) != "to_dropoff":
		return {"success": false, "message": "Bạn chưa cầm đơn hàng cần giao tới đây."}

	var pay: float = float(active_delivery["pay"])
	var energy_cost: float = float(active_delivery["energy"])
	var title: String = str(active_delivery["title"])

	EconomyEngine.player_energy = maxf(0.0, EconomyEngine.player_energy - energy_cost)
	EconomyEngine.today_freelance_income += pay
	EconomyEngine.add_cash(pay)
	deliveries_completed += 1
	active_delivery.clear()
	clear_navigation()

	# Sinh thêm đơn mới nếu danh sách cạn
	if available_deliveries.size() < 2:
		generate_daily_deliveries()

	advance_tutorial_if_step(3)
	EventBus.freelance_completed.emit(title, pay, energy_cost)
	EventBus.business_updated.emit()
	EventBus.delivery_updated.emit()

	return {
		"success": true,
		"earned": pay,
		"message": "Giao thành công '%s'! Nhận ngay +%s tiền mặt." % [title, EconomyEngine.format_vnd(pay)]
	}


func cancel_active_delivery() -> void:
	if active_delivery.is_empty():
		return
	active_delivery.clear()
	clear_navigation()
	EventBus.delivery_updated.emit()
	EventBus.notification_pushed.emit("Đã hủy đơn giao hàng hiện tại.", "warn")


# ==============================================================================
# DẪN ĐƯỜNG KHU PHỐ & HƯỚNG DẪN TÂN THỦ
# ==============================================================================

func set_navigation_to_location(location_id: String, custom_label: String = "") -> void:
	if not LOCATIONS.has(location_id):
		return
	var loc: Dictionary = LOCATIONS[location_id] as Dictionary
	nav_active = true
	nav_target_pos = loc["pos"] as Vector2
	nav_label = custom_label if not custom_label.is_empty() else str(loc["name"])
	EventBus.navigation_target_changed.emit(nav_target_pos, nav_label, true)


func clear_navigation() -> void:
	nav_active = false
	nav_target_pos = Vector2.ZERO
	nav_label = ""
	EventBus.navigation_target_changed.emit(Vector2.ZERO, "", false)


func advance_tutorial_if_step(expected_step: int) -> void:
	if tutorial_completed or tutorial_step != expected_step:
		return
	tutorial_step += 1
	if tutorial_step >= 6:
		tutorial_completed = true
		clear_navigation()
	elif tutorial_step == 4:
		set_navigation_to_location("ban_dieu_hanh", "Về Bàn Máy Tính Phòng Trọ")
	elif tutorial_step == 5:
		set_navigation_to_location("giuong_ngu", "Về Giường Ngủ Phòng Trọ")
	_emit_tutorial_state()


func skip_tutorial() -> void:
	tutorial_completed = true
	if active_delivery.is_empty():
		clear_navigation()
	_emit_tutorial_state()
	save_game()


func get_current_mission_display() -> Dictionary:
	# Ưu tiên hiển thị đơn giao hàng đang nhận nếu có
	if not active_delivery.is_empty():
		var st: String = str(active_delivery["state"])
		if st == "to_pickup":
			return {
				"visible": true,
				"is_tutorial": false,
				"title": "Đơn giao hàng (Bước 1/2: Lấy đồ)",
				"desc": "Đi theo mũi tên vàng tới %s, chạm hoặc bấm [E] để lấy hàng (%s)." % [
					str(active_delivery["pickup_name"]), EconomyEngine.format_vnd(float(active_delivery["pay"]), true)
				],
			}
		return {
			"visible": true,
			"is_tutorial": false,
			"title": "Đơn giao hàng (Bước 2/2: Giao khách)",
			"desc": "Đang ôm hàng! Mang tới %s giao để nhận +%s." % [
				str(active_delivery["dropoff_name"]), EconomyEngine.format_vnd(float(active_delivery["pay"]), true)
			],
		}

	if tutorial_completed:
		if nav_active:
			return {
				"visible": true,
				"is_tutorial": false,
				"title": "Đang chỉ đường",
				"desc": "Đi theo mũi tên tới: %s" % nav_label,
			}
		return {"visible": false, "is_tutorial": false, "title": "", "desc": ""}

	match tutorial_step:
		0:
			return {
				"visible": true,
				"is_tutorial": true,
				"title": "Hướng dẫn 1/6: Làm quen Phòng Trọ",
				"desc": "Chào %s! Đây là phòng trọ của bạn. Hãy đi lại bằng WASD/Mũi tên hoặc chạm sàn nhà." % player_name,
			}
		1:
			return {
				"visible": true,
				"is_tutorial": true,
				"title": "Hướng dẫn 2/6: Mở Điện Thoại kiếm việc",
				"desc": "Bấm nút 'Điện thoại' ở góc dưới phải -> chọn 1 đơn giao hàng để kiếm vốn!",
			}
		2:
			return {
				"visible": true,
				"is_tutorial": true,
				"title": "Hướng dẫn 3/6: Tới quán lấy hàng",
				"desc": "Ra khỏi phòng trọ, đi theo mũi tên vàng tới quán để nhận đồ giao.",
			}
		3:
			return {
				"visible": true,
				"is_tutorial": true,
				"title": "Hướng dẫn 4/6: Giao hàng nhận tiền",
				"desc": "Mang gói hàng tới đúng địa chỉ khách đặt theo mũi tên để nhận tiền công.",
			}
		4:
			return {
				"visible": true,
				"is_tutorial": true,
				"title": "Hướng dẫn 5/6: Bắt đầu kinh doanh",
				"desc": "Về Bàn Máy Tính trong Phòng Trọ -> lại gần bấm [E] hoặc nút Tương tác để mở Bàn Điều Hành!",
			}
		_:
			return {
				"visible": true,
				"is_tutorial": true,
				"title": "Hướng dẫn 6/6: Đi ngủ & Xem báo cáo",
				"desc": "Lại gần Giường Ngủ trong Phòng Trọ để nghỉ ngơi, kết thúc ngày và xem Báo cáo Lời/Lỗ!",
			}


func _emit_tutorial_state() -> void:
	var info: Dictionary = get_current_mission_display()
	EventBus.tutorial_updated.emit(str(info["title"]), str(info["desc"]), bool(info["visible"]))


func get_current_vehicle_info() -> Dictionary:
	return VEHICLES.get(equipped_vehicle, VEHICLES["walk"]) as Dictionary


func get_outdoor_move_speed() -> float:
	return float(get_current_vehicle_info().get("speed", 62.0))


func buy_or_equip_vehicle(vehicle_id: String) -> Dictionary:
	if not VEHICLES.has(vehicle_id):
		return {"success": false, "message": "Phương tiện không hợp lệ."}
	var info: Dictionary = VEHICLES[vehicle_id] as Dictionary
	if owned_vehicles.has(vehicle_id):
		equipped_vehicle = vehicle_id
		generate_daily_deliveries()
		EventBus.business_updated.emit()
		EventBus.delivery_updated.emit()
		save_game()
		return {"success": true, "message": "Đã chuyển sang sử dụng: %s!" % str(info["name"])}

	var price: float = float(info["price"])
	if not EconomyEngine.try_spend_cash(price, "Mua %s" % str(info["name"])):
		return {
			"success": false,
			"message": "Cần %s tiền mặt để mua %s (hiện có %s)." % [
				EconomyEngine.format_vnd(price), str(info["name"]), EconomyEngine.format_vnd(EconomyEngine.cash)
			]
		}
	owned_vehicles.append(vehicle_id)
	equipped_vehicle = vehicle_id
	generate_daily_deliveries()
	EventBus.business_updated.emit()
	EventBus.delivery_updated.emit()
	save_game()
	return {
		"success": true,
		"message": "Chúc mừng! Bạn vừa mua %s (%s) — ra ngoài đường sẽ tự động lái xe!" % [
			str(info["name"]), EconomyEngine.format_vnd(price)
		]
	}


func set_paused(paused: bool) -> void:
	is_paused = paused


func set_time_scale(new_scale: float) -> void:
	time_scale = clampf(new_scale, 0.0, 4.0)


func get_formatted_time() -> String:
	return "%02d:%02d" % [current_hour, current_minute]


func get_formatted_day_clock() -> String:
	return "Ngày %d - %02d:%02d" % [current_day, current_hour, current_minute]


# ==============================================================================
# LƯU & TẢI DỮ LIỆU (user://save.json)
# ==============================================================================

func has_save_file() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


func save_game() -> bool:
	if not has_created_character:
		return false

	var payload: Dictionary = {
		"save_version": SAVE_VERSION,
		"saved_at_unix": Time.get_unix_time_from_system(),
		"game_manager": {
			"current_day": current_day,
			"current_hour": current_hour,
			"current_minute": current_minute,
			"is_waiting_for_next_day": is_waiting_for_next_day,
			"time_scale": time_scale,
			"has_created_character": has_created_character,
			"player_name": player_name,
			"hair_index": hair_index,
			"shirt_index": shirt_index,
			"skin_index": skin_index,
			"origin_id": origin_id,
			"tutorial_step": tutorial_step,
			"tutorial_completed": tutorial_completed,
			"deliveries_completed": deliveries_completed,
			"owned_vehicles": owned_vehicles,
			"equipped_vehicle": equipped_vehicle,
		},
		"hr_manager": HRManager.serialize(),
		"economy_engine": EconomyEngine.serialize(),
	}

	var json_text: String = JSON.stringify(payload, "\t")
	var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_error("GameManager: Failed to open '%s' for writing." % SAVE_PATH)
		return false

	file.store_string(json_text)
	file.close()
	return true


func load_game() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false

	var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return false

	var raw_text: String = file.get_as_text()
	file.close()

	var json: JSON = JSON.new()
	if json.parse(raw_text) != OK:
		return false

	var parsed_data: Variant = json.get_data()
	if not (parsed_data is Dictionary):
		return false

	var root: Dictionary = parsed_data as Dictionary
	if int(root.get("save_version", 1)) < SAVE_VERSION:
		return false

	var gm_raw: Variant = root.get("game_manager", {})
	if gm_raw is Dictionary:
		var gm: Dictionary = gm_raw as Dictionary
		current_day = maxi(1, int(gm.get("current_day", 1)))
		current_hour = clampi(int(gm.get("current_hour", START_HOUR)), 0, 23)
		current_minute = clampi(int(gm.get("current_minute", 0)), 0, 59)
		# Luôn mở khóa đồng hồ nếu không phá sản (sửa lỗi save cũ bị kẹt ở 22:00)
		is_waiting_for_next_day = EconomyEngine.is_bankrupt
		time_scale = clampf(float(gm.get("time_scale", 1.0)), 0.5, 4.0)
		has_created_character = bool(gm.get("has_created_character", false))
		player_name = str(gm.get("player_name", "Minh Khởi Nghiệp"))
		hair_index = int(gm.get("hair_index", 0))
		shirt_index = int(gm.get("shirt_index", 0))
		skin_index = int(gm.get("skin_index", 0))
		origin_id = str(gm.get("origin_id", "merchant"))
		tutorial_step = int(gm.get("tutorial_step", 0))
		tutorial_completed = bool(gm.get("tutorial_completed", false))
		deliveries_completed = int(gm.get("deliveries_completed", 0))
		owned_vehicles.clear()
		var raw_vehs: Variant = gm.get("owned_vehicles", ["walk"])
		if raw_vehs is Array:
			for v_var: Variant in (raw_vehs as Array):
				var vid: String = str(v_var)
				if VEHICLES.has(vid) and not owned_vehicles.has(vid):
					owned_vehicles.append(vid)
		if not owned_vehicles.has("walk"):
			owned_vehicles.append("walk")
		equipped_vehicle = str(gm.get("equipped_vehicle", "walk"))
		if not owned_vehicles.has(equipped_vehicle):
			equipped_vehicle = "walk"

	if not has_created_character:
		return false

	var hr_raw: Variant = root.get("hr_manager", {})
	if hr_raw is Dictionary:
		HRManager.deserialize(hr_raw as Dictionary)

	var eco_raw: Variant = root.get("economy_engine", {})
	if eco_raw is Dictionary:
		EconomyEngine.deserialize(eco_raw as Dictionary)

	active_delivery.clear()
	generate_daily_deliveries()
	is_paused = false
	is_day_running = not is_waiting_for_next_day and not EconomyEngine.is_bankrupt
	_minute_accumulator = 0.0
	_customer_spawn_timer = 0.0
	_schedule_next_customer_spawn()

	EventBus.game_loaded.emit()
	EventBus.time_updated.emit(current_day, current_hour, current_minute)
	_emit_tutorial_state()
	return true


func delete_save_file() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return true
	var err: Error = DirAccess.remove_absolute(SAVE_PATH)
	return err == OK
