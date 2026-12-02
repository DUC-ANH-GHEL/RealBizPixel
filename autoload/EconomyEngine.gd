extends Node
## Lõi mô phỏng kinh tế & thị trường Việt Nam (100% VNĐ & Tiếng Việt).
## - Tách biệt Tiền mặt (VNĐ) và Giá trị hàng tồn kho
## - Phễu quảng cáo 4 tầng (Tiếp cận -> Bão hòa & Tỷ lệ bấm -> Ghé xem -> Tỷ lệ mua -> Hoàn/Hủy)
## - Biến động giá thầu quảng cáo theo ngày, Chi phí cố định, Vay vốn lãi ngày, Thanh lý kho
## - Làm thuê kiếm thêm khi cạn vốn, Đối thủ cạnh tranh phá giá / đấu thầu đè kênh
## - 3 loại hình kinh doanh đặc thù: TMĐT Bán lẻ, Dịch vụ/Phần mềm, Ăn uống/Cửa hàng mặt phố

# ==============================================================================
# DANH MỤC HỆ THỐNG (ĐƠN VỊ: VNĐ)
# ==============================================================================

const AD_CHANNELS: Dictionary = {
	"social_feed": {
		"name": "Mạng Xã Hội (Bảng tin)",
		"base_cpm": 210000.0,
		"base_ctr": 0.026,
		"conv_modifier": 1.0,
		"fatigue_days": 4.0,
	},
	"short_video": {
		"name": "Video Ngắn (Xu hướng)",
		"base_cpm": 145000.0,
		"base_ctr": 0.036,
		"conv_modifier": 0.82,
		"fatigue_days": 3.0,
	},
	"search_ads": {
		"name": "Công Cụ Tìm Kiếm",
		"base_cpm": 360000.0,
		"base_ctr": 0.022,
		"conv_modifier": 1.42,
		"fatigue_days": 6.0,
	},
}

const SUPPLIERS: Dictionary = {
	"budget": {
		"name": "Xưởng Giá Rẻ (Chợ đầu mối)",
		"unit_cost": 200000.0,
		"quality": 40.0,
		"desc": "Vốn nhẹ nhưng dễ lỗi vặt, tỷ lệ hoàn hàng cao và dễ tụt uy tín.",
	},
	"standard": {
		"name": "Nhà Phân Phối Tiêu Chuẩn",
		"unit_cost": 300000.0,
		"quality": 70.0,
		"desc": "Chất lượng ổn định, phù hợp phân khúc phổ thông.",
	},
	"premium": {
		"name": "Xưởng Gia Công Cao Cấp",
		"unit_cost": 500000.0,
		"quality": 92.0,
		"desc": "Hàng xịn ít hoàn đơn, tăng uy tín nhưng nặng vốn tồn kho.",
	},
}

const FREELANCE_JOBS: Dictionary = {
	"part_time_shift": {
		"title": "Chạy xe ôm công nghệ / Phục vụ quán (1 ca)",
		"energy_cost": 35.0,
		"min_pay": 120000.0,
		"max_pay": 180000.0,
		"min_reputation": 0.0,
	},
	"freelance_design": {
		"title": "Thiết kế ảnh / Viết bài quảng cáo thuê",
		"energy_cost": 50.0,
		"min_pay": 280000.0,
		"max_pay": 450000.0,
		"min_reputation": 25.0,
	},
	"ads_consulting": {
		"title": "Nhận chạy quảng cáo thuê cho cửa hàng khác",
		"energy_cost": 65.0,
		"min_pay": 550000.0,
		"max_pay": 850000.0,
		"min_reputation": 55.0,
	},
}

const BUSINESS_MODELS: Dictionary = {
	"ecommerce_retail": {
		"name": "Thương Mại Điện Tử (Bán Lẻ)",
		"short_name": "Bán Lẻ Trực Tuyến",
		"unlock_cost": 0.0,
		"switch_fee": 1000000.0,
		"uses_inventory": true,
		"ref_price": 700000.0,
		"min_price": 200000.0,
		"max_price": 2000000.0,
		"rent_mult": 1.0,
		"utilities_mult": 1.0,
		"organic_mult": 0.85,
		"ad_cvr_mult": 1.0,
		"return_rate_mult": 1.15,
		"cogs_mult": 1.0,
		"staff_heavy": false,
		"base_fulfillment_mult": 1.0,
		"desc": "Thuê mặt bằng rẻ, dễ mở rộng bằng quảng cáo nhưng phải ôm kho và dễ gặp rủi ro bom hàng, cháy quảng cáo.",
	},
	"agency_software": {
		"name": "Công Ty Dịch Vụ & Phần Mềm",
		"short_name": "Dịch Vụ & Phần Mềm",
		"unlock_cost": 8500000.0,
		"switch_fee": 1500000.0,
		"uses_inventory": false,
		"ref_price": 2400000.0,
		"min_price": 1000000.0,
		"max_price": 6000000.0,
		"rent_mult": 1.15,
		"utilities_mult": 1.25,
		"organic_mult": 1.10,
		"ad_cvr_mult": 0.44,
		"return_rate_mult": 0.95,
		"cogs_mult": 0.0,
		"staff_heavy": true,
		"base_fulfillment_mult": 0.22,
		"desc": "KHÔNG tốn tồn kho, giá trị mỗi hợp đồng cao (2,4tr), nhưng phụ thuộc nặng vào Kỹ năng & Tinh thần nhân sự.",
	},
	"fnb_physical": {
		"name": "Quán Ăn Uống & Cửa Hàng Mặt Phố",
		"short_name": "Ăn Uống / Phố",
		"unlock_cost": 13500000.0,
		"switch_fee": 2000000.0,
		"uses_inventory": true,
		"ref_price": 550000.0,
		"min_price": 150000.0,
		"max_price": 1500000.0,
		"rent_mult": 2.15,
		"utilities_mult": 2.0,
		"organic_mult": 3.40,
		"ad_cvr_mult": 1.15,
		"return_rate_mult": 0.35,
		"cogs_mult": 0.78,
		"staff_heavy": false,
		"base_fulfillment_mult": 1.35,
		"desc": "Tiền thuê mặt bằng & điện nước rất cao (2,15 lần), nhưng khách quen tự nhiên cực ổn định và rất ít hoàn đơn.",
	},
}

const BUSINESS_TIERS: Dictionary = {
	1: {
		"name": "Phòng Trọ Kinh Doanh Trực Tuyến",
		"upgrade_cost": 0.0,
		"daily_rent": 120000.0,
		"daily_utilities": 30000.0,
		"storage_capacity": 100,
		"max_employees": 2,
		"base_fulfillment": 15,
	},
	2: {
		"name": "Cửa Hàng Mặt Phố Nhỏ",
		"upgrade_cost": 16000000.0,
		"daily_rent": 450000.0,
		"daily_utilities": 100000.0,
		"storage_capacity": 320,
		"max_employees": 5,
		"base_fulfillment": 25,
	},
	3: {
		"name": "Công Ty & Kho Tổng Riêng",
		"upgrade_cost": 55000000.0,
		"daily_rent": 1200000.0,
		"daily_utilities": 250000.0,
		"storage_capacity": 1000,
		"max_employees": 12,
		"base_fulfillment": 40,
	},
}

const STREET_FOOD_MENU: Dictionary = {
	"tra_da": {
		"name": "Trà đá chanh đường",
		"price": 10000.0,
		"energy": 12.0,
		"desc": "Giải khát nhanh ngoài vỉa hè, hồi +12% Thể lực.",
	},
	"banh_mi": {
		"name": "Bánh mì thịt nướng",
		"price": 20000.0,
		"energy": 25.0,
		"desc": "Nhanh gọn, no bụng buổi sáng, hồi +25% Thể lực.",
	},
	"ca_phe": {
		"name": "Cà phê sữa đá Sài Gòn",
		"price": 25000.0,
		"energy": 28.0,
		"desc": "Tỉnh táo làm việc xuyên trưa, hồi +28% Thể lực.",
	},
	"com_tam": {
		"name": "Cơm tấm sườn bì chả",
		"price": 40000.0,
		"energy": 45.0,
		"desc": "Bữa trưa chắc bụng, hồi +45% Thể lực.",
	},
	"pho_bo": {
		"name": "Phở bò tái chín đặc biệt",
		"price": 45000.0,
		"energy": 55.0,
		"desc": "Nóng hổi bổ dưỡng, hồi +55% Thể lực.",
	},
}

## Danh mục 12 sản phẩm thực tế theo 6 ngành hàng & 4 mùa (Multi-SKU Online Commerce)
const PRODUCTS: Dictionary = {
	"ao_phong": {
		"name": "Áo phông thoáng mát",
		"category": "Thời trang",
		"base_cost": 90000.0,
		"ref_price": 190000.0,
		"volume": 1,
		"best_seasons": ["summer", "spring"],
		"peak_event": "hot_summer",
		"return_mod": 1.15,
	},
	"ao_khoac_phao": {
		"name": "Áo khoác phao mùa đông",
		"category": "Thời trang",
		"base_cost": 260000.0,
		"ref_price": 550000.0,
		"volume": 2,
		"best_seasons": ["winter"],
		"peak_event": "cold_winter",
		"return_mod": 1.15,
	},
	"giay_boot": {
		"name": "Giày thể thao & Boot giữ ấm",
		"category": "Thời trang",
		"base_cost": 220000.0,
		"ref_price": 480000.0,
		"volume": 2,
		"best_seasons": ["autumn", "winter"],
		"peak_event": "cold_winter",
		"return_mod": 1.25,
	},
	"ao_dai_tet": {
		"name": "Áo dài cách tân",
		"category": "Thời trang",
		"base_cost": 320000.0,
		"ref_price": 720000.0,
		"volume": 2,
		"best_seasons": ["spring"],
		"peak_event": "tet",
		"return_mod": 1.10,
	},
	"tai_nghe": {
		"name": "Tai nghe không dây",
		"category": "Công nghệ",
		"base_cost": 180000.0,
		"ref_price": 390000.0,
		"volume": 1,
		"best_seasons": ["spring", "summer", "autumn", "winter"],
		"peak_event": "double_day",
		"return_mod": 0.95,
	},
	"quat_mini": {
		"name": "Quạt cầm tay tích điện",
		"category": "Công nghệ",
		"base_cost": 75000.0,
		"ref_price": 165000.0,
		"volume": 1,
		"best_seasons": ["summer"],
		"peak_event": "hot_summer",
		"return_mod": 0.90,
	},
	"den_hoc": {
		"name": "Đèn bàn học chống cận",
		"category": "Công nghệ",
		"base_cost": 160000.0,
		"ref_price": 340000.0,
		"volume": 2,
		"best_seasons": ["autumn"],
		"peak_event": "mid_autumn",
		"return_mod": 0.85,
	},
	"cay_thong_noel": {
		"name": "Cây thông & Đèn LED Noel",
		"category": "Lễ hội",
		"base_cost": 110000.0,
		"ref_price": 290000.0,
		"volume": 2,
		"best_seasons": ["winter"],
		"peak_event": "noel",
		"return_mod": 0.80,
	},
	"long_den_trung_thu": {
		"name": "Lồng đèn & Quà Trung Thu",
		"category": "Lễ hội",
		"base_cost": 80000.0,
		"ref_price": 210000.0,
		"volume": 1,
		"best_seasons": ["autumn"],
		"peak_event": "mid_autumn",
		"return_mod": 0.80,
	},
	"gio_qua_tet": {
		"name": "Giỏ quà biếu Tết",
		"category": "Lễ hội",
		"base_cost": 350000.0,
		"ref_price": 780000.0,
		"volume": 3,
		"best_seasons": ["spring"],
		"peak_event": "tet",
		"return_mod": 0.75,
	},
	"kem_chong_nang": {
		"name": "Kem chống nắng",
		"category": "Mỹ phẩm",
		"base_cost": 130000.0,
		"ref_price": 290000.0,
		"volume": 1,
		"best_seasons": ["summer", "spring"],
		"peak_event": "hot_summer",
		"return_mod": 0.70,
	},
	"may_suoi_mini": {
		"name": "Máy sưởi mini để bàn",
		"category": "Gia dụng",
		"base_cost": 240000.0,
		"ref_price": 520000.0,
		"volume": 3,
		"best_seasons": ["winter"],
		"peak_event": "cold_winter",
		"return_mod": 0.90,
	},
}

const MARKET_RESEARCH_COST: float = 200000.0
const WORKSTATION_COST: float = 2500000.0
const BILLING_CYCLE_DAYS: int = 15 # Chu kỳ 15 ngày = 1 tháng/mùa: chỉ trừ Thuê nhà, Điện nước & Lương vào ngày cuối tháng!
const VEHICLE_CARRY_LIMITS: Dictionary = {
	"walk": 6,
	"bicycle": 14,
	"motorbike": 30,
	"car": 75,
}

const STARTING_CASH: float = 12500000.0
const RETURN_SHIPPING_FEE: float = 85000.0
const AGENCY_CANCEL_FEE: float = 450000.0
const RETURN_DAMAGE_LOSS_RATIO: float = 0.35
const BASE_CONVERSION_RATE: float = 0.045
const MAX_NEGATIVE_CASH_DAYS: int = 3
const HARD_BANKRUPTCY_DEBT: float = -15000000.0
const MAX_LOAN_LIMIT: float = 50000000.0

# ==============================================================================
# TRẠNG THÁI KINH DOANH HIỆN TẠI
# ==============================================================================

var cash: float = STARTING_CASH
var loan_balance: float = 0.0
var loan_daily_interest_rate: float = 0.06
var consecutive_negative_cash_days: int = 0
var is_bankrupt: bool = false

var business_name: String = "Cửa Hàng Phụ Kiện Nhỏ"
var business_model: String = "ecommerce_retail"
var unlocked_models: Array[String] = ["ecommerce_retail"]
var business_tier: int = 1
var daily_rent: float = 500000.0
var daily_utilities: float = 125000.0
var storage_capacity: int = 100
var max_employees: int = 2
var employee_workstations: int = 0 # Số bộ Bàn Ghế + Laptop đã mua cho nhân viên
var base_fulfillment_capacity: int = 15

var inventory_units: int = 15
var inventory_avg_cost: float = 300000.0
var product_quality: float = 70.0
var quality_rd_level: int = 0
var selling_price: float = 700000.0
var brand_reputation: float = 50.0

var player_energy: float = 100.0
var max_player_energy: float = 100.0
var today_freelance_income: float = 0.0

var daily_ad_budget: float = 300000.0 # Tổng ngân sách 3 kênh (đồng bộ tự động từ ad_budgets)
var ad_budgets: Dictionary = {
	"social_feed": 300000.0,
	"short_video": 0.0,
	"search_ads": 0.0,
}
var ad_channel: String = "social_feed" # Kênh đang chọn xem/chỉnh trong Bảng điều hành
var creative_name: String = "Ảnh sản phẩm cơ bản #1"
var creative_quality: float = 58.0
var creative_age_days: int = 0
var _creative_counter: int = 1

# Thống kê bán hàng THỜI GIAN THỰC trong ngày (trừ kho & cộng tiền ngay khi khách mua!)
var today_completed_orders: int = 0
var today_returned_orders: int = 0
var today_lost_orders_stockout: int = 0
var today_gross_revenue: float = 0.0
var today_cogs: float = 0.0
var today_return_loss: float = 0.0
var today_ad_spend_paid: float = 0.0

var market_reference_price: float = 700000.0
var market_demand: float = 1.0
var today_cpm_volatility: float = 1.0
var today_is_ad_spike: bool = false
var today_market_headline: String = "Thị trường khởi đầu ổn định."

var competitor_price: float = 700000.0
var competitor_aggression: float = 0.0
var competitor_mode: String = "normal" # "normal", "price_war", "ad_bidding_war"
var competitor_mode_days_left: int = 0
var competitor_cpm_pressure: float = 1.0
var consecutive_profit_days: int = 0
var cumulative_net_profit: float = 0.0

# Kho hàng Đa Sản Phẩm (Multi-SKU), Nghiên cứu thị trường & Đơn nhập đang vận chuyển/chờ tự lấy
var sku_inventory: Dictionary = {} # product_id -> {"qty": int, "avg_cost": float, "quality": float, "price": float}
var pending_shipments: Array[Dictionary] = []
var pending_pickups: Array[Dictionary] = []
var pending_workstations: Array[int] = [] # Mốc thời gian (tổng phút) bàn ghế + laptop đặt online sẽ giao tới
var market_research_unlocked_day: int = 0
var viral_product_id: String = ""
var viral_days_left: int = 0
var current_sim_day: int = 1

var last_daily_report: Dictionary = {}
var report_history: Array[Dictionary] = []

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	_apply_tier_stats(business_tier)
	_init_default_sku_inventory()
	prepare_market_for_day(1)


func _init_default_sku_inventory() -> void:
	sku_inventory.clear()
	pending_shipments.clear()
	pending_pickups.clear()
	market_research_unlocked_day = 0
	viral_product_id = ""
	viral_days_left = 0
	# Khởi đầu với 2 mặt hàng phổ thông dễ bán (Áo phông & Tai nghe)
	sku_inventory["ao_phong"] = {"qty": 10, "avg_cost": 90000.0, "quality": 72.0, "price": 190000.0}
	sku_inventory["tai_nghe"] = {"qty": 5, "avg_cost": 180000.0, "quality": 72.0, "price": 390000.0}
	sync_legacy_inventory_totals()


# ==============================================================================
# HỆ THỐNG MÙA VỤ, ĐA SẢN PHẨM (MULTI-SKU), NGHIÊN CỨU THỊ TRƯỜNG & LOGISTICS
# ==============================================================================

func sync_legacy_inventory_totals() -> void:
	var total_qty: int = 0
	var total_val: float = 0.0
	var total_qual: float = 0.0
	var total_price: float = 0.0
	for pid: String in sku_inventory.keys():
		var item: Dictionary = sku_inventory[pid] as Dictionary
		var q: int = int(item.get("qty", 0))
		if q <= 0:
			continue
		total_qty += q
		total_val += float(q) * float(item.get("avg_cost", 200000.0))
		total_qual += float(q) * float(item.get("quality", 70.0))
		total_price += float(q) * float(item.get("price", 300000.0))
	inventory_units = total_qty
	if total_qty > 0:
		inventory_avg_cost = snappedf(total_val / float(total_qty), 1000.0)
		product_quality = clampf(total_qual / float(total_qty), 20.0, 100.0)
		selling_price = snappedf(total_price / float(total_qty), 10000.0)


func get_used_storage_slots() -> int:
	var used: int = 0
	for pid: String in sku_inventory.keys():
		var item: Dictionary = sku_inventory[pid] as Dictionary
		var q: int = int(item.get("qty", 0))
		if q <= 0:
			continue
		var vol: int = int((PRODUCTS.get(pid, {}) as Dictionary).get("volume", 1))
		used += q * vol
	return used


func get_days_until_billing(day_number: int = -1) -> int:
	var d: int = current_sim_day if day_number <= 0 else day_number
	var rem: int = d % BILLING_CYCLE_DAYS
	return 0 if rem == 0 else (BILLING_CYCLE_DAYS - rem)


func get_monthly_rent() -> float:
	var m_rent: float = 3500000.0
	if business_tier == 2:
		m_rent = 12000000.0
	elif business_tier >= 3:
		m_rent = 30000000.0
	var model: Dictionary = get_current_model_info()
	return snappedf(m_rent * float(model["rent_mult"]), 10000.0)


func get_monthly_utilities() -> float:
	var m_util: float = 500000.0
	if business_tier == 2:
		m_util = 2000000.0
	elif business_tier >= 3:
		m_util = 5000000.0
	var model: Dictionary = get_current_model_info()
	return snappedf(m_util * float(model["utilities_mult"]), 10000.0)


func get_monthly_payroll() -> float:
	return snappedf(HRManager.get_total_daily_payroll() * float(BILLING_CYCLE_DAYS), 10000.0)


func get_season_info(day_number: int = -1) -> Dictionary:
	var d: int = current_sim_day if day_number <= 0 else day_number
	var day_in_year: int = ((maxi(1, d) - 1) % 60) + 1
	var season_id: String = "spring"
	var season_name: String = "Mùa Xuân"
	var season_day: int = day_in_year
	if day_in_year <= 15:
		season_id = "spring"
		season_name = "Mùa Xuân"
		season_day = day_in_year
	elif day_in_year <= 30:
		season_id = "summer"
		season_name = "Mùa Hè"
		season_day = day_in_year - 15
	elif day_in_year <= 45:
		season_id = "autumn"
		season_name = "Mùa Thu"
		season_day = day_in_year - 30
	else:
		season_id = "winter"
		season_name = "Mùa Đông"
		season_day = day_in_year - 45

	var event_id: String = ""
	var event_name: String = ""
	var upcoming_hint: String = ""
	if day_in_year >= 1 and day_in_year <= 5:
		event_id = "tet"
		event_name = "Cao điểm Tết Nguyên Đán"
	elif day_in_year >= 22 and day_in_year <= 27:
		event_id = "hot_summer"
		event_name = "Nắng Nóng Cao Điểm"
	elif day_in_year >= 36 and day_in_year <= 41:
		event_id = "mid_autumn"
		event_name = "Tựu Trường & Trung Thu"
	elif day_in_year >= 50 and day_in_year <= 55:
		event_id = "noel"
		event_name = "Mùa Giáng Sinh (Noel)"
	elif day_in_year >= 56 and day_in_year <= 60:
		event_id = "cold_winter"
		event_name = "Rét Đậm Mùa Đông"
	elif day_in_year % 10 == 0:
		event_id = "double_day"
		event_name = "Siêu Sale Ngày Đôi"

	if day_in_year >= 16 and day_in_year <= 21:
		upcoming_hint = "Sắp vào đợt Nắng Nóng Cao Điểm (Áo phông, Quạt mini, Kem chống nắng)"
	elif day_in_year >= 31 and day_in_year <= 35:
		upcoming_hint = "Sắp tới Tựu Trường & Trung Thu (Đèn học, Lồng đèn)"
	elif day_in_year >= 45 and day_in_year <= 49:
		upcoming_hint = "Sắp tới Giáng Sinh Noel (Cây thông Noel, Áo khoác phao)"
	elif day_in_year >= 56:
		upcoming_hint = "Sắp sang Năm Mới & Tết Nguyên Đán (Áo dài, Giỏ quà Tết)"
	else:
		upcoming_hint = "Theo dõi Radar thị trường để đón đầu mặt hàng đang lên"

	return {
		"day_in_year": day_in_year,
		"season_id": season_id,
		"season_name": season_name,
		"season_day": season_day,
		"event_id": event_id,
		"event_name": event_name,
		"upcoming_hint": upcoming_hint,
	}


func get_product_demand_multiplier(pid: String, day_number: int = -1) -> float:
	if not PRODUCTS.has(pid):
		return 1.0
	var prod: Dictionary = PRODUCTS[pid] as Dictionary
	var sinfo: Dictionary = get_season_info(day_number)
	var season_id: String = str(sinfo["season_id"])
	var event_id: String = str(sinfo["event_id"])
	var best_seasons: Array = prod.get("best_seasons", []) as Array
	var peak_event: String = str(prod.get("peak_event", ""))

	var mult: float = 0.55
	if best_seasons.size() >= 4:
		mult = 1.0
	elif best_seasons.has(season_id):
		mult = 1.35

	if not event_id.is_empty():
		if event_id == peak_event:
			mult *= 1.85
		elif event_id == "double_day":
			mult *= 1.35

	if pid == viral_product_id and viral_days_left > 0:
		mult *= 1.65

	return snappedf(clampf(mult, 0.25, 3.2), 0.05)


func get_product_demand_badge(mult: float) -> Dictionary:
	if mult >= 1.85:
		return {"text": "BÙNG NỔ", "color": Color(1.0, 0.45, 0.30)}
	if mult >= 1.25:
		return {"text": "ĐANG LÊN", "color": Color(0.42, 0.92, 0.55)}
	if mult >= 0.85:
		return {"text": "ỔN ĐỊNH", "color": Color(0.60, 0.82, 1.0)}
	return {"text": "ĐÓNG BĂNG", "color": Color(0.62, 0.68, 0.78)}


func is_market_research_active(day_number: int = -1) -> bool:
	var d: int = current_sim_day if day_number <= 0 else day_number
	return market_research_unlocked_day >= d


func buy_market_research() -> Dictionary:
	if is_market_research_active():
		return {"ok": true, "message": "Báo cáo nghiên cứu thị trường hôm nay đã được mở khóa."}
	if cash < MARKET_RESEARCH_COST:
		return {"ok": false, "message": "Không đủ tiền mặt! Cần %s để mua báo cáo thị trường." % format_vnd(MARKET_RESEARCH_COST)}
	cash = snappedf(cash - MARKET_RESEARCH_COST, 1000.0)
	market_research_unlocked_day = current_sim_day
	EventBus.cash_changed.emit(cash)
	EventBus.business_updated.emit()
	return {"ok": true, "message": "Đã mở khóa Radar Thị Trường hôm nay! Xem ngay sản phẩm nào đang Bùng nổ."}


func buy_employee_workstation(is_online_order: bool = false) -> Dictionary:
	var total_owned_and_pending: int = employee_workstations + pending_workstations.size()
	if total_owned_and_pending >= max_employees:
		return {"ok": false, "message": "Đã mua đủ tối đa %d bộ Bàn Ghế + Laptop cho quy mô hiện tại." % max_employees}
	var ship_fee: float = 150000.0 if is_online_order else 0.0
	var total_cost: float = WORKSTATION_COST + ship_fee
	if cash < total_cost:
		return {"ok": false, "message": "Không đủ tiền mặt! Cần %s để mua 1 bộ Bàn Ghế + Laptop." % format_vnd(total_cost)}
	cash = snappedf(cash - total_cost, 1000.0)
	if is_online_order:
		var now_total_mins: int = (GameManager.current_day * 1440 + GameManager.current_hour * 60 + GameManager.current_minute) if GameManager != null else (current_sim_day * 1440 + 480)
		pending_workstations.append(now_total_mins + 30) # Giao tới sau 30 phút trong game
		EventBus.cash_changed.emit(cash)
		EventBus.business_updated.emit()
		EventBus.hr_updated.emit()
		return {"ok": true, "message": "Đã đặt online 1 bộ Bàn Ghế + Laptop (%s, gồm 150k phí vận chuyển). Sẽ giao tới Phòng Trọ sau 30 phút!" % format_vnd(total_cost)}
	employee_workstations += 1
	EventBus.cash_changed.emit(cash)
	EventBus.business_updated.emit()
	EventBus.hr_updated.emit()
	return {"ok": true, "message": "Đã mua trực tiếp 1 bộ Bàn Ghế + Laptop (%d/%d bộ, 0đ phí ship)!" % [employee_workstations, max_employees]}


func get_supplier_product_unit_cost(pid: String, supplier_id: String) -> float:
	if not PRODUCTS.has(pid) or not SUPPLIERS.has(supplier_id):
		return 200000.0
	var base_cost: float = float((PRODUCTS[pid] as Dictionary)["base_cost"])
	var sup_mult: float = 1.0
	if supplier_id == "budget":
		sup_mult = 0.78
	elif supplier_id == "premium":
		sup_mult = 1.38
	return snappedf(base_cost * sup_mult, 1000.0)


func calc_shipping_fee(pid: String, qty: int, method: String) -> float:
	if method == "self_pickup":
		return 0.0
	var vol: int = int((PRODUCTS.get(pid, {}) as Dictionary).get("volume", 1))
	var base_fee: float = 35000.0 + 5000.0 * float(vol * qty)
	if method == "ship_express":
		return snappedf(base_fee * 2.0, 1000.0)
	return snappedf(base_fee, 1000.0)


func get_vehicle_carry_limit() -> int:
	var veh: String = str(GameManager.equipped_vehicle) if GameManager != null else "walk"
	return int(VEHICLE_CARRY_LIMITS.get(veh, 6))


func get_pending_pickup_slots() -> int:
	var total: int = 0
	for p: Dictionary in pending_pickups:
		total += int(p.get("slots", 0))
	return total


func order_product_stock(pid: String, supplier_id: String, qty: int, method: String = "ship_standard") -> Dictionary:
	if not is_inventory_used():
		return {"ok": false, "message": "Mô hình hiện tại không cần nhập hàng tồn kho."}
	if not PRODUCTS.has(pid):
		return {"ok": false, "message": "Sản phẩm không tồn tại."}
	if not SUPPLIERS.has(supplier_id):
		return {"ok": false, "message": "Nhà cung cấp không hợp lệ."}
	if qty <= 0:
		return {"ok": false, "message": "Số lượng nhập phải lớn hơn 0."}

	var prod: Dictionary = PRODUCTS[pid] as Dictionary
	var sup: Dictionary = SUPPLIERS[supplier_id] as Dictionary
	var vol: int = int(prod["volume"])
	var needed_slots: int = qty * vol

	var used_slots: int = get_used_storage_slots()
	for s: Dictionary in pending_shipments:
		used_slots += int(s.get("slots", 0))
	for p: Dictionary in pending_pickups:
		used_slots += int(p.get("slots", 0))
	if used_slots + needed_slots > storage_capacity:
		return {
			"ok": false,
			"message": "Kho không đủ chỗ! Cần %d ô, hiện còn trống %d/%d ô kho." % [
				needed_slots, maxi(0, storage_capacity - used_slots), storage_capacity
			]
		}

	if method == "self_pickup":
		var carry_limit: int = get_vehicle_carry_limit()
		var already_queued: int = get_pending_pickup_slots()
		if already_queued + needed_slots > carry_limit:
			return {
				"ok": false,
				"message": "Quá sức chở phương tiện! Xe hiện tại chở tối đa %d ô (đang chờ lấy %d ô, đơn này cần %d ô). Hãy nâng cấp xe hoặc chọn giao hàng." % [
					carry_limit, already_queued, needed_slots
				]
			}

	var unit_cost: float = get_supplier_product_unit_cost(pid, supplier_id)
	var goods_cost: float = snappedf(unit_cost * float(qty), 1000.0)
	var ship_fee: float = calc_shipping_fee(pid, qty, method)
	var total_cost: float = snappedf(goods_cost + ship_fee, 1000.0)
	if cash < total_cost:
		return {
			"ok": false,
			"message": "Không đủ tiền mặt! Cần %s (tiền hàng %s + phí vận chuyển %s)." % [
				format_vnd(total_cost), format_vnd(goods_cost), format_vnd(ship_fee)
			]
		}

	cash = snappedf(cash - total_cost, 1000.0)
	var eff_quality: float = clampf(float(sup["quality"]) + float(quality_rd_level) * 8.0, 20.0, 100.0)
	var eff_unit_cost: float = snappedf(total_cost / float(qty), 1000.0)
	var now_total_mins: int = (GameManager.current_day * 1440 + GameManager.current_hour * 60 + GameManager.current_minute) if GameManager != null else (current_sim_day * 1440 + 480)

	if method == "self_pickup":
		pending_pickups.append({
			"pid": pid,
			"name": str(prod["name"]),
			"qty": qty,
			"slots": needed_slots,
			"unit_cost": eff_unit_cost,
			"quality": eff_quality,
		})
		EventBus.cash_changed.emit(cash)
		EventBus.business_updated.emit()
		return {
			"ok": true,
			"message": "Đã đặt %d %s (%s, phí ship 0đ)! Hãy tới Chợ Đầu Mối để tự lấy hàng về kho." % [
				qty, str(prod["name"]), format_vnd(total_cost)
			]
		}

	var eta_mins: int = 30 if method == "ship_express" else 150
	pending_shipments.append({
		"pid": pid,
		"name": str(prod["name"]),
		"qty": qty,
		"slots": needed_slots,
		"unit_cost": eff_unit_cost,
		"quality": eff_quality,
		"arrive_total_mins": now_total_mins + eta_mins,
		"method": method,
	})
	EventBus.cash_changed.emit(cash)
	EventBus.business_updated.emit()
	var eta_text: String = "30 phút" if method == "ship_express" else "2 giờ 30 phút"
	return {
		"ok": true,
		"message": "Đã đặt %d %s (%s, gồm phí giao %s). Hàng sẽ về kho sau %s!" % [
			qty, str(prod["name"]), format_vnd(total_cost), format_vnd(ship_fee), eta_text
		]
	}


func _add_sku_to_warehouse(pid: String, qty: int, unit_cost: float, quality: float) -> void:
	if not PRODUCTS.has(pid) or qty <= 0:
		return
	var prod: Dictionary = PRODUCTS[pid] as Dictionary
	if sku_inventory.has(pid):
		var cur: Dictionary = sku_inventory[pid] as Dictionary
		var old_qty: int = int(cur.get("qty", 0))
		var new_qty: int = old_qty + qty
		var old_val: float = float(old_qty) * float(cur.get("avg_cost", unit_cost))
		var new_val: float = old_val + float(qty) * unit_cost
		var old_qual: float = float(old_qty) * float(cur.get("quality", quality))
		var new_qual: float = old_qual + float(qty) * quality
		cur["qty"] = new_qty
		cur["avg_cost"] = snappedf(new_val / float(maxi(1, new_qty)), 1000.0)
		cur["quality"] = clampf(new_qual / float(maxi(1, new_qty)), 20.0, 100.0)
		sku_inventory[pid] = cur
	else:
		sku_inventory[pid] = {
			"qty": qty,
			"avg_cost": snappedf(unit_cost, 1000.0),
			"quality": clampf(quality, 20.0, 100.0),
			"price": float(prod["ref_price"]),
		}
	sync_legacy_inventory_totals()


func process_pending_shipments(current_total_mins: int) -> Array[String]:
	var arrived_msgs: Array[String] = []
	if not pending_workstations.is_empty():
		var rem_ws: Array[int] = []
		var arrived_ws: int = 0
		for eta: int in pending_workstations:
			if current_total_mins >= eta:
				employee_workstations += 1
				arrived_ws += 1
			else:
				rem_ws.append(eta)
		if arrived_ws > 0:
			pending_workstations = rem_ws
			arrived_msgs.append("Đã giao tới %d bộ Bàn Ghế + Laptop đặt online! Nhân viên có thể vào làm việc." % arrived_ws)
			EventBus.business_updated.emit()
			EventBus.hr_updated.emit()

	if pending_shipments.is_empty():
		return arrived_msgs
	var remaining: Array[Dictionary] = []
	for s: Dictionary in pending_shipments:
		if current_total_mins >= int(s.get("arrive_total_mins", 0)):
			_add_sku_to_warehouse(
				str(s.get("pid", "")),
				int(s.get("qty", 0)),
				float(s.get("unit_cost", 100000.0)),
				float(s.get("quality", 70.0))
			)
			arrived_msgs.append("Đã nhận %d %s giao về kho!" % [int(s.get("qty", 0)), str(s.get("name", "hàng"))])
		else:
			remaining.append(s)
	if not arrived_msgs.is_empty():
		pending_shipments = remaining
		EventBus.business_updated.emit()
	return arrived_msgs


func collect_pending_pickups() -> Dictionary:
	if pending_pickups.is_empty():
		return {"ok": false, "message": "Hiện không có đơn hàng nào đang chờ tự lấy tại Chợ Đầu Mối."}
	var total_units: int = 0
	var names: Array[String] = []
	for p: Dictionary in pending_pickups:
		var q: int = int(p.get("qty", 0))
		_add_sku_to_warehouse(
			str(p.get("pid", "")),
			q,
			float(p.get("unit_cost", 100000.0)),
			float(p.get("quality", 70.0))
		)
		total_units += q
		names.append("%d %s" % [q, str(p.get("name", "hàng"))])
	pending_pickups.clear()
	EventBus.business_updated.emit()
	return {"ok": true, "message": "Đã chở về kho thành công: %s (tiết kiệm 100%% phí ship)!" % ", ".join(names), "units": total_units}


func set_product_price(pid: String, new_price: float) -> void:
	if not sku_inventory.has(pid) or not PRODUCTS.has(pid):
		return
	var prod: Dictionary = PRODUCTS[pid] as Dictionary
	var ref_p: float = float(prod["ref_price"])
	var clamped: float = snappedf(clampf(new_price, maxf(50000.0, ref_p * 0.40), ref_p * 2.50), 10000.0)
	var item: Dictionary = sku_inventory[pid] as Dictionary
	item["price"] = clamped
	sku_inventory[pid] = item
	sync_legacy_inventory_totals()
	EventBus.business_updated.emit()


func apply_product_clearance(pid: String, discount_pct: float = 0.40) -> void:
	if not sku_inventory.has(pid) or not PRODUCTS.has(pid):
		return
	var prod: Dictionary = PRODUCTS[pid] as Dictionary
	var target_price: float = float(prod["ref_price"]) * (1.0 - discount_pct)
	set_product_price(pid, target_price)


func reset_state() -> void:
	cash = STARTING_CASH
	loan_balance = 0.0
	consecutive_negative_cash_days = 0
	is_bankrupt = false

	business_name = "Cửa Hàng Phụ Kiện Nhỏ"
	business_model = "ecommerce_retail"
	unlocked_models = ["ecommerce_retail"]
	business_tier = 1
	employee_workstations = 0
	_apply_tier_stats(1)

	inventory_units = 15
	inventory_avg_cost = 300000.0
	product_quality = 70.0
	quality_rd_level = 0
	selling_price = 700000.0
	brand_reputation = 50.0
	_init_default_sku_inventory()

	player_energy = max_player_energy
	today_freelance_income = 0.0

	ad_budgets = {
		"social_feed": 300000.0,
		"short_video": 0.0,
		"search_ads": 0.0,
	}
	daily_ad_budget = get_total_daily_ad_budget()
	ad_channel = "social_feed"
	_creative_counter = 1
	creative_name = "Ảnh sản phẩm cơ bản #1"
	creative_quality = 58.0
	creative_age_days = 0
	reset_intraday_counters()

	market_reference_price = 700000.0
	market_demand = 1.0
	today_cpm_volatility = 1.0
	today_is_ad_spike = false
	today_market_headline = "Thị trường khởi đầu ổn định."

	competitor_price = 700000.0
	competitor_aggression = 0.0
	competitor_mode = "normal"
	competitor_mode_days_left = 0
	competitor_cpm_pressure = 1.0
	consecutive_profit_days = 0
	cumulative_net_profit = 0.0

	last_daily_report.clear()
	report_history.clear()

	prepare_market_for_day(1)
	EventBus.cash_changed.emit(cash)
	EventBus.business_updated.emit()


# ==============================================================================
# ĐỊNH DẠNG TIỀN TỆ VIỆT NAM ĐỒNG (VNĐ)
# ==============================================================================

## Định dạng số tiền sang chuẩn VNĐ:VD 12.500.000đ (hoặc 12,5tr / 750k khi compact=true).
func format_vnd(amount: float, compact: bool = false) -> String:
	var neg: bool = amount < 0.0
	var abs_val: float = absf(amount)
	var prefix: String = "-" if neg else ""

	if compact:
		if abs_val >= 1000000.0:
			var mil: float = snappedf(abs_val / 1000000.0, 0.1)
			var mil_str: String = (
				"%d" % int(roundf(mil))
				if is_equal_approx(mil, roundf(mil))
				else ("%.1f" % mil).replace(".", ",")
			)
			return "%s%str" % [prefix, mil_str]
		elif abs_val >= 1000.0:
			return "%s%dk" % [prefix, int(roundf(abs_val / 1000.0))]
		else:
			return "%s%dđ" % [prefix, int(roundf(abs_val))]

	var rounded: int = int(roundf(abs_val))
	var digits: String = str(rounded)
	var out: String = ""
	var n: int = digits.length()
	for i: int in range(n):
		if i > 0 and ((n - i) % 3) == 0:
			out += "."
		out += digits.substr(i, 1)
	return "%s%sđ" % [prefix, out]


func format_vnd_signed(amount: float, compact: bool = false) -> String:
	if amount > 0.0:
		return "+%s" % format_vnd(amount, compact)
	return format_vnd(amount, compact)


# ==============================================================================
# TÀI CHÍNH & MÔ HÌNH KINH DOANH
# ==============================================================================

func get_current_model_info() -> Dictionary:
	return BUSINESS_MODELS.get(business_model, BUSINESS_MODELS["ecommerce_retail"]) as Dictionary


func is_inventory_used() -> bool:
	return bool(get_current_model_info()["uses_inventory"])


func is_model_unlocked(model_id: String) -> bool:
	return unlocked_models.has(model_id)


func get_effective_daily_rent() -> float:
	var model: Dictionary = get_current_model_info()
	return snappedf(daily_rent * float(model["rent_mult"]), 5000.0)


func get_effective_daily_utilities() -> float:
	var model: Dictionary = get_current_model_info()
	return snappedf(daily_utilities * float(model["utilities_mult"]), 5000.0)


func get_inventory_value() -> float:
	return snappedf(float(inventory_units) * inventory_avg_cost, 1000.0)


func get_net_worth() -> float:
	return snappedf(cash + get_inventory_value() - loan_balance, 1000.0)


func get_fixed_daily_burn_rate() -> float:
	var payroll: float = HRManager.get_total_daily_payroll()
	var interest: float = loan_balance * loan_daily_interest_rate
	return snappedf(get_effective_daily_rent() + get_effective_daily_utilities() + payroll + interest, 1000.0)


func unlock_or_switch_business_model(model_id: String) -> Dictionary:
	if not BUSINESS_MODELS.has(model_id):
		return {"success": false, "message": "Mô hình kinh doanh không hợp lệ."}
	if business_model == model_id:
		return {"success": false, "message": "Bạn đang vận hành mô hình này rồi."}

	var target: Dictionary = BUSINESS_MODELS[model_id] as Dictionary
	var already_unlocked: bool = is_model_unlocked(model_id)
	var cost: float = float(target["switch_fee"]) if already_unlocked else float(target["unlock_cost"])
	var action_label: String = "Chuyển đổi" if already_unlocked else "Mở khóa"

	if cost > 0.0 and not try_spend_cash(cost, "%s mô hình %s" % [action_label, str(target["name"])]):
		return {
			"success": false,
			"message": "Cần %s tiền mặt để %s '%s'." % [
				format_vnd(cost), action_label.to_lower(), str(target["name"])
			]
		}

	if not already_unlocked:
		unlocked_models.append(model_id)

	business_model = model_id
	business_name = str(target["name"])
	market_reference_price = float(target["ref_price"])
	selling_price = market_reference_price
	competitor_price = market_reference_price
	competitor_mode = "normal"
	competitor_mode_days_left = 0
	competitor_cpm_pressure = 1.0

	EventBus.business_updated.emit()
	return {
		"success": true,
		"message": "Đã %s sang mô hình '%s'!" % [action_label.to_lower(), str(target["name"])]
	}


func try_spend_cash(amount: float, _reason: String = "") -> bool:
	if amount < 0.0:
		return false
	if cash < amount:
		return false
	cash = snappedf(cash - amount, 1000.0)
	EventBus.cash_changed.emit(cash)
	return true


func add_cash(amount: float) -> void:
	cash = snappedf(cash + amount, 1000.0)
	EventBus.cash_changed.emit(cash)


var _low_energy_warned: bool = false


func drain_energy(amount: float) -> void:
	if amount <= 0.0:
		return
	var prev_int: int = int(roundf(player_energy))
	player_energy = maxf(0.0, player_energy - amount)
	var new_int: int = int(roundf(player_energy))
	if new_int != prev_int:
		EventBus.business_updated.emit()
	if player_energy <= 15.0 and not _low_energy_warned:
		_low_energy_warned = true
		EventBus.notification_pushed.emit(
			"Bạn đang đói và thấm mệt! Hãy ghé Quán Ăn Cô Ba hoặc xe đẩy vỉa hè mua đồ ăn hồi thể lực.",
			"warn"
		)
	elif player_energy > 25.0:
		_low_energy_warned = false


func buy_street_food(food_id: String) -> Dictionary:
	if not STREET_FOOD_MENU.has(food_id):
		return {"success": false, "message": "Món ăn không tồn tại."}
	if player_energy >= max_player_energy - 0.5:
		return {"success": false, "message": "Bạn đang no căng rồi (Thể lực 100%), để dành tiền lúc khác ăn nhé!"}
	var item: Dictionary = STREET_FOOD_MENU[food_id] as Dictionary
	var price: float = float(item["price"])
	var gain: float = float(item["energy"])
	var food_name: String = str(item["name"])
	if not try_spend_cash(price, "Mua %s" % food_name):
		return {
			"success": false,
			"message": "Không đủ %s tiền mặt để mua %s." % [format_vnd(price), food_name]
		}
	player_energy = minf(max_player_energy, player_energy + gain)
	if player_energy > 25.0:
		_low_energy_warned = false
	EventBus.business_updated.emit()
	return {
		"success": true,
		"message": "Thưởng thức %s (-%s) -> Hồi +%.0f%% Thể lực (Hiện tại: %.0f%%)!" % [
			food_name, format_vnd(price), gain, player_energy
		]
	}


# ==============================================================================
# HÀNH ĐỘNG CỦA NGƯỜI CHƠI (NHẬP KHO, ĐỊNH GIÁ, QUẢNG CÁO, LÀM THUÊ, VAY VỐN)
# ==============================================================================

func buy_inventory(supplier_id: String, quantity: int) -> Dictionary:
	if quantity <= 0:
		return {"success": false, "message": "Số lượng nhập phải lớn hơn 0."}
	if not SUPPLIERS.has(supplier_id):
		return {"success": false, "message": "Nhà cung cấp không hợp lệ."}
	if inventory_units + quantity > storage_capacity:
		return {
			"success": false,
			"message": "Kho không đủ chỗ! Hiện chứa %d/%d sản phẩm." % [inventory_units, storage_capacity]
		}

	var sup: Dictionary = SUPPLIERS[supplier_id] as Dictionary
	var unit_cost: float = float(sup["unit_cost"])
	var sup_quality: float = minf(100.0, float(sup["quality"]) + float(quality_rd_level) * 4.0)
	var total_cost: float = snappedf(unit_cost * float(quantity), 1000.0)

	if not try_spend_cash(total_cost, "Nhập hàng từ %s" % str(sup["name"])):
		return {
			"success": false,
			"message": "Không đủ tiền mặt! Cần %s (hiện có %s)." % [format_vnd(total_cost), format_vnd(cash)]
		}

	var old_units_f: float = float(inventory_units)
	var new_units_f: float = float(quantity)
	var total_units_f: float = old_units_f + new_units_f

	inventory_avg_cost = snappedf(
		(old_units_f * inventory_avg_cost + new_units_f * unit_cost) / total_units_f, 1000.0
	)
	product_quality = snappedf(
		(old_units_f * product_quality + new_units_f * sup_quality) / total_units_f, 0.1
	)
	inventory_units += quantity

	EventBus.business_updated.emit()
	return {
		"success": true,
		"message": "Đã nhập %d sản phẩm (%s) với tổng vốn %s." % [
			quantity, str(sup["name"]), format_vnd(total_cost)
		]
	}


func liquidate_inventory(quantity: int) -> Dictionary:
	if quantity <= 0 or inventory_units <= 0:
		return {"success": false, "message": "Không có hàng tồn kho để thanh lý."}

	var sell_qty: int = mini(quantity, inventory_units)
	var recovery_rate: float = _rng.randf_range(0.45, 0.56)
	var proceeds: float = snappedf(float(sell_qty) * inventory_avg_cost * recovery_rate, 1000.0)
	var book_loss: float = snappedf(float(sell_qty) * inventory_avg_cost - proceeds, 1000.0)

	inventory_units -= sell_qty
	add_cash(proceeds)
	brand_reputation = clampf(brand_reputation - 1.5, 0.0, 100.0)
	EventBus.business_updated.emit()

	return {
		"success": true,
		"proceeds": proceeds,
		"loss": book_loss,
		"message": "Đã bán tháo %d sản phẩm thu về %s (lỗ cắt lỗ %s)." % [
			sell_qty, format_vnd(proceeds), format_vnd(book_loss)
		]
	}


func set_selling_price(new_price: float) -> void:
	var model: Dictionary = get_current_model_info()
	var min_p: float = float(model["min_price"])
	var max_p: float = float(model["max_price"])
	selling_price = clampf(snappedf(new_price, 10000.0), min_p, max_p)
	EventBus.business_updated.emit()


func get_channel_ad_budget(channel_id: String) -> float:
	return float(ad_budgets.get(channel_id, 0.0))


func get_total_daily_ad_budget() -> float:
	var total: float = 0.0
	for cid: String in AD_CHANNELS.keys():
		total += maxf(0.0, float(ad_budgets.get(cid, 0.0)))
	return snappedf(total, 1000.0)


func set_channel_ad_budget(channel_id: String, new_budget: float) -> void:
	if not AD_CHANNELS.has(channel_id):
		return
	ad_budgets[channel_id] = clampf(snappedf(new_budget, 50000.0), 0.0, 25000000.0)
	daily_ad_budget = get_total_daily_ad_budget()
	EventBus.business_updated.emit()


func set_daily_ad_budget(new_budget: float) -> void:
	set_channel_ad_budget(ad_channel, new_budget)


func reset_intraday_counters() -> void:
	today_completed_orders = 0
	today_returned_orders = 0
	today_lost_orders_stockout = 0
	today_gross_revenue = 0.0
	today_cogs = 0.0
	today_return_loss = 0.0
	today_ad_spend_paid = 0.0


func set_ad_channel(channel_id: String) -> Dictionary:
	if not AD_CHANNELS.has(channel_id):
		return {"success": false, "message": "Kênh quảng cáo không hợp lệ."}
	if ad_channel != channel_id:
		ad_channel = channel_id
		EventBus.business_updated.emit()
	return {"success": true, "message": "Đang chọn chỉnh ngân sách kênh %s." % str(AD_CHANNELS[channel_id]["name"])}


func refresh_ad_creative(tier: String = "diy") -> Dictionary:
	var hr_mkt: Dictionary = HRManager.get_marketing_performance()
	var quality_bonus: float = float(hr_mkt["creative_quality_bonus"])
	var cost: float = 0.0
	var energy_needed: float = 0.0
	var base_q: float = 55.0
	var label_prefix: String = "Mẫu Tự Quay"

	if tier == "pro":
		cost = 1000000.0 if bool(hr_mkt["has_marketing_staff"]) else 1600000.0
		energy_needed = 10.0
		base_q = _rng.randf_range(70.0, 90.0)
		label_prefix = "Chiến Dịch Chuyên Nghiệp"
	else:
		cost = 250000.0
		energy_needed = 25.0
		base_q = _rng.randf_range(46.0, 68.0)
		label_prefix = "Mẫu Tự Quay"

	if player_energy < energy_needed:
		return {
			"success": false,
			"message": "Không đủ thể lực (cần %.0f%%, còn %.0f%%)." % [energy_needed, player_energy]
		}
	if not try_spend_cash(cost, "Sản xuất mẫu quảng cáo mới"):
		return {
			"success": false,
			"message": "Không đủ %s tiền mặt để làm nội dung quảng cáo mới." % format_vnd(cost)
		}

	player_energy = maxf(0.0, player_energy - energy_needed)
	_creative_counter += 1
	creative_name = "%s #%d" % [label_prefix, _creative_counter]
	creative_quality = clampf(snappedf(base_q + quality_bonus, 1.0), 30.0, 98.0)
	creative_age_days = 0

	EventBus.business_updated.emit()
	return {
		"success": true,
		"creative_name": creative_name,
		"creative_quality": creative_quality,
		"message": "Đã tung %s (Chất lượng: %.0f/100). Độ bão hòa đã làm mới về 0!" % [
			creative_name, creative_quality
		]
	}


func do_freelance_work(job_id: String) -> Dictionary:
	if not FREELANCE_JOBS.has(job_id):
		return {"success": false, "message": "Công việc không tồn tại."}

	var job: Dictionary = FREELANCE_JOBS[job_id] as Dictionary
	var req_rep: float = float(job["min_reputation"])
	var energy_cost: float = float(job["energy_cost"])
	var title: String = str(job["title"])

	if brand_reputation < req_rep:
		return {
			"success": false,
			"message": "Cần uy tín tối thiểu %.0f để nhận việc này." % req_rep
		}
	if player_energy < energy_cost:
		return {
			"success": false,
			"message": "Bạn đã quá mệt! Cần %.0f%% thể lực (còn %.0f%%)." % [energy_cost, player_energy]
		}

	player_energy = maxf(0.0, player_energy - energy_cost)
	var earned: float = snappedf(_rng.randf_range(float(job["min_pay"]), float(job["max_pay"])), 50000.0)
	today_freelance_income += earned
	add_cash(earned)

	EventBus.freelance_completed.emit(title, earned, energy_cost)
	EventBus.business_updated.emit()
	return {
		"success": true,
		"earned": earned,
		"energy_left": player_energy,
		"message": "Hoàn thành '%s', nhận ngay %s tiền mặt!" % [title, format_vnd(earned)]
	}


func take_emergency_loan(amount: float) -> Dictionary:
	var clamped: float = snappedf(clampf(amount, 2500000.0, 25000000.0), 500000.0)
	if loan_balance + clamped > MAX_LOAN_LIMIT:
		return {"success": false, "message": "Đã chạm trần hạn mức vay (%s)." % format_vnd(MAX_LOAN_LIMIT)}

	loan_balance = snappedf(loan_balance + clamped, 1000.0)
	add_cash(clamped)
	EventBus.business_updated.emit()
	return {
		"success": true,
		"message": "Đã vay vốn %s (Lãi suất %.0f%%/ngày). Hãy trả sớm kẻo vỡ nợ!" % [
			format_vnd(clamped), loan_daily_interest_rate * 100.0
		]
	}


func repay_loan(amount: float) -> Dictionary:
	if loan_balance <= 0.0:
		return {"success": false, "message": "Bạn hiện không có khoản nợ nào."}
	var pay_amt: float = snappedf(minf(amount, loan_balance), 1000.0)
	if pay_amt <= 0.0:
		return {"success": false, "message": "Số tiền trả phải lớn hơn 0."}
	if not try_spend_cash(pay_amt, "Trả nợ vay vốn"):
		return {"success": false, "message": "Không đủ tiền mặt để trả nợ."}

	loan_balance = maxf(0.0, snappedf(loan_balance - pay_amt, 1000.0))
	EventBus.business_updated.emit()
	return {
		"success": true,
		"message": "Đã trả %s tiền nợ. Dư nợ còn lại: %s." % [format_vnd(pay_amt), format_vnd(loan_balance)]
	}


func get_quality_upgrade_cost() -> float:
	return snappedf(2250000.0 + float(quality_rd_level) * 1350000.0, 50000.0)


func upgrade_product_quality() -> Dictionary:
	if quality_rd_level >= 5:
		return {"success": false, "message": "Chất lượng kiểm định đã đạt cấp tối đa (Cấp 5/5)!"}

	var cost: float = get_quality_upgrade_cost()
	if not try_spend_cash(cost, "Nâng cấp chất lượng & đóng gói"):
		return {
			"success": false,
			"message": "Cần %s tiền mặt để nâng cấp chất lượng sản phẩm." % format_vnd(cost)
		}

	quality_rd_level += 1
	product_quality = clampf(snappedf(product_quality + 8.0, 0.1), 0.0, 100.0)
	brand_reputation = clampf(snappedf(brand_reputation + 2.5, 0.1), 0.0, 100.0)
	EventBus.business_updated.emit()
	return {
		"success": true,
		"message": "Nâng cấp chất lượng Cấp %d/5 thành công! Chất lượng hiện tại: %.0f/100." % [
			quality_rd_level, product_quality
		]
	}


func get_ad_fatigue_status() -> Dictionary:
	var channel: Dictionary = AD_CHANNELS.get(ad_channel, AD_CHANNELS["social_feed"]) as Dictionary
	var hr_mkt: Dictionary = HRManager.get_marketing_performance()
	var fatigue_limit: float = float(channel["fatigue_days"]) * float(hr_mkt["fatigue_resistance"])
	var over_days: float = maxf(0.0, float(creative_age_days) - fatigue_limit)

	var ratio: float = clampf(float(creative_age_days) / maxf(1.0, fatigue_limit), 0.0, 2.0)
	var status_label: String = "Tươi mới (Hiệu quả tốt)"
	var severity: String = "ok"
	if over_days >= 2.0:
		status_label = "BÃO HÒA NẶNG! Tỷ lệ bấm đang tụt thảm hại"
		severity = "danger"
	elif over_days > 0.0 or ratio >= 0.85:
		status_label = "Đang bão hòa! Nên đổi mẫu quảng cáo sớm"
		severity = "warn"

	return {
		"age_days": creative_age_days,
		"fatigue_limit": snappedf(fatigue_limit, 0.1),
		"over_days": snappedf(over_days, 0.1),
		"status_label": status_label,
		"severity": severity,
		"is_fatigued": severity != "ok",
	}


func upgrade_business_tier() -> Dictionary:
	var next_tier: int = business_tier + 1
	if not BUSINESS_TIERS.has(next_tier):
		return {"success": false, "message": "Doanh nghiệp đã đạt quy mô tối đa!"}

	var info: Dictionary = BUSINESS_TIERS[next_tier] as Dictionary
	var cost: float = float(info["upgrade_cost"])
	if not try_spend_cash(cost, "Nâng cấp lên %s" % str(info["name"])):
		return {
			"success": false,
			"message": "Cần %s tiền mặt để nâng cấp lên %s." % [format_vnd(cost), str(info["name"])]
		}

	business_tier = next_tier
	_apply_tier_stats(next_tier)
	brand_reputation = minf(100.0, brand_reputation + 8.0)
	EventBus.business_updated.emit()
	return {
		"success": true,
		"message": "Chúc mừng! Đã nâng cấp lên %s (Tiền thuê mới: %s/ngày)." % [
			str(info["name"]), format_vnd(get_effective_daily_rent())
		]
	}


func _apply_tier_stats(tier: int) -> void:
	var info: Dictionary = BUSINESS_TIERS.get(tier, BUSINESS_TIERS[1]) as Dictionary
	daily_rent = float(info["daily_rent"])
	daily_utilities = float(info["daily_utilities"])
	storage_capacity = int(info["storage_capacity"])
	max_employees = int(info["max_employees"])
	base_fulfillment_capacity = int(info["base_fulfillment"])


# ==============================================================================
# BIẾN ĐỘNG THỊ TRƯỜNG & ĐỐI THỦ CẠNH TRANH
# ==============================================================================

func prepare_market_for_day(day_number: int) -> void:
	current_sim_day = maxi(1, day_number)
	player_energy = max_player_energy
	today_freelance_income = 0.0
	reset_intraday_counters()

	# Cập nhật xu hướng Viral ngẫu nhiên (3-5 ngày)
	if viral_days_left > 0:
		viral_days_left -= 1
		if viral_days_left <= 0:
			viral_product_id = ""
	if viral_days_left <= 0 and day_number >= 2 and _rng.randf() < 0.25:
		var keys: Array = PRODUCTS.keys()
		if not keys.is_empty():
			viral_product_id = str(keys[_rng.randi_range(0, keys.size() - 1)])
			viral_days_left = _rng.randi_range(3, 5)

	var day_of_week: int = ((day_number - 1) % 7) + 1
	var cycle_mod: float = 1.0
	if day_of_week == 1:
		cycle_mod = 0.88
	elif day_of_week == 6 or day_of_week == 7:
		cycle_mod = 1.14

	market_demand = snappedf(clampf(cycle_mod * _rng.randf_range(0.84, 1.18), 0.65, 1.40), 0.01)

	var cpm_roll: float = _rng.randf()
	today_is_ad_spike = false
	if cpm_roll < 0.16:
		today_cpm_volatility = snappedf(_rng.randf_range(1.45, 1.95), 0.01)
		today_is_ad_spike = true
		today_market_headline = "Bão đấu thầu quảng cáo! Giá hiển thị hôm nay tăng vọt do nhiều bên xả tiền."
		EventBus.market_event.emit("Cháy Quảng Cáo (Giá Thầu Tăng Vọt)", today_market_headline)
	elif cpm_roll < 0.30:
		today_cpm_volatility = snappedf(_rng.randf_range(0.72, 0.88), 0.01)
		today_market_headline = "Giá thầu quảng cáo hôm nay khá mềm, cơ hội tốt để kéo khách."
	else:
		today_cpm_volatility = snappedf(_rng.randf_range(0.92, 1.18), 0.01)
		today_market_headline = (
			"Sức mua thị trường hôm nay đang cao (%.0f%%)." % (market_demand * 100.0)
			if market_demand >= 1.08
			else (
				"Thị trường hôm nay khá trầm lắng (%.0f%%)." % (market_demand * 100.0)
				if market_demand <= 0.88
				else "Thị trường vận hành ở mức bình thường."
			)
		)

	if competitor_mode_days_left > 0:
		competitor_mode_days_left -= 1
		if competitor_mode_days_left == 0:
			competitor_mode = "normal"
			competitor_price = market_reference_price
			competitor_cpm_pressure = 1.0


func _update_competitor_ai(day_net_profit: float) -> void:
	if day_net_profit > 350000.0:
		consecutive_profit_days += 1
		competitor_aggression = clampf(competitor_aggression + 0.18, 0.0, 1.0)
	elif day_net_profit < 0.0:
		consecutive_profit_days = 0
		competitor_aggression = clampf(competitor_aggression - 0.15, 0.0, 1.0)
	else:
		competitor_aggression = clampf(competitor_aggression - 0.05, 0.0, 1.0)

	if competitor_mode == "normal" and consecutive_profit_days >= 3:
		var retaliation_chance: float = clampf(0.35 + competitor_aggression * 0.45, 0.35, 0.85)
		if _rng.randf() < retaliation_chance:
			competitor_mode_days_left = _rng.randi_range(2, 4)
			if _rng.randf() < 0.55:
				competitor_mode = "price_war"
				var undercut_factor: float = _rng.randf_range(0.74, 0.84)
				competitor_price = snappedf(minf(market_reference_price, selling_price) * undercut_factor, 10000.0)
				competitor_cpm_pressure = 1.05
				EventBus.market_event.emit(
					"Đối Thủ Phá Giá Cạnh Tranh!",
					"Thấy bạn làm ăn có lãi, đối thủ vừa giảm giá bán xuống %s trong %d ngày tới!" % [
						format_vnd(competitor_price), competitor_mode_days_left
					]
				)
			else:
				competitor_mode = "ad_bidding_war"
				competitor_price = market_reference_price
				competitor_cpm_pressure = snappedf(_rng.randf_range(1.38, 1.72), 0.01)
				EventBus.market_event.emit(
					"Đối Thủ Đốt Tiền Chạy Quảng Cáo!",
					"Đối thủ tăng đấu thầu đè kênh, làm chi phí tiếp cận của bạn tăng +%.0f%%!" % [
						(competitor_cpm_pressure - 1.0) * 100.0
					]
				)


# ==============================================================================
# PHỄU QUẢNG CÁO 4 TẦNG & BÁO CÁO LỜI LỖ CUỐI NGÀY
# ==============================================================================

func estimate_daily_traffic_preview() -> Dictionary:
	var hr_mkt: Dictionary = HRManager.get_marketing_performance()
	var hr_ops: Dictionary = HRManager.get_operations_performance()
	var model: Dictionary = get_current_model_info()
	var uses_inv: bool = bool(model["uses_inventory"])
	var is_staff_heavy: bool = bool(model["staff_heavy"])

	var total_budget: float = get_total_daily_ad_budget()
	daily_ad_budget = total_budget
	var spend_ratio: float = 1.0
	if total_budget > 0.0:
		spend_ratio = clampf(maxf(0.0, cash + today_ad_spend_paid) / total_budget, 0.0, 1.0)

	var total_impressions: float = 0.0
	var total_ad_visits: float = 0.0
	var weighted_conv_mod: float = 0.0
	var total_visit_weight: float = 0.0
	var creative_factor: float = 0.45 + (creative_quality / 100.0) * 0.90

	for cid: String in AD_CHANNELS.keys():
		var ch_budget: float = get_channel_ad_budget(cid) * spend_ratio
		if ch_budget <= 0.0:
			continue
		var channel: Dictionary = AD_CHANNELS[cid] as Dictionary
		var base_cpm: float = float(channel["base_cpm"])
		var ch_fatigue_limit: float = float(channel["fatigue_days"]) * float(hr_mkt["fatigue_resistance"])
		var projected_age: int = creative_age_days + 1
		var over_fatigue_days: float = maxf(0.0, float(projected_age) - ch_fatigue_limit)

		var fatigue_cpm_penalty: float = 1.0 + minf(0.55, over_fatigue_days * 0.12)
		var eff_cpm: float = maxf(10000.0, base_cpm * today_cpm_volatility * competitor_cpm_pressure * fatigue_cpm_penalty)
		var productive_spend: float = ch_budget * (1.0 - float(hr_mkt["ad_waste_ratio"]))
		var imp: float = (productive_spend / eff_cpm) * 1000.0

		var fatigue_ctr_mult: float = 1.0
		if over_fatigue_days <= 0.0:
			fatigue_ctr_mult = 1.0 - (float(projected_age) / maxf(1.0, ch_fatigue_limit)) * 0.14
		else:
			fatigue_ctr_mult = maxf(0.15, 0.86 * pow(0.66, over_fatigue_days))

		var eff_ctr: float = clampf(
			float(channel["base_ctr"]) * creative_factor * float(hr_mkt["ctr_multiplier"]) * fatigue_ctr_mult * (0.75 + market_demand * 0.25),
			0.002,
			0.12
		)
		var visits: float = imp * eff_ctr
		total_impressions += imp
		total_ad_visits += visits
		weighted_conv_mod += visits * float(channel["conv_modifier"])
		total_visit_weight += visits

	var organic_visits: float = ((brand_reputation / 25.0) + float(business_tier - 1) * 4.0) * float(model["organic_mult"]) * market_demand
	var expected_visits: int = int(roundf(total_ad_visits + organic_visits))
	var avg_conv_mod: float = (weighted_conv_mod / total_visit_weight) if total_visit_weight > 0.0 else 1.0

	var eff_market_price: float = minf(market_reference_price, competitor_price)
	var price_ratio: float = selling_price / maxf(1000.0, eff_market_price)
	var price_conv_mult: float = (
		clampf(1.0 + (1.0 - price_ratio) * 1.8, 1.0, 1.65)
		if price_ratio <= 1.0
		else clampf(pow(1.0 / price_ratio, 3.2), 0.08, 1.0)
	)
	var quality_conv_mult: float = clampf(0.45 + (product_quality / 100.0) * 0.78, 0.45, 1.25)
	var rep_conv_mult: float = clampf(0.55 + (brand_reputation / 100.0) * 0.90, 0.50, 1.45)
	var ops_conv_mult: float = clampf(1.0 + float(hr_ops["conversion_bonus"]), 0.72, 1.35)
	if is_staff_heavy:
		var agency_perf: Dictionary = HRManager.get_agency_delivery_performance()
		ops_conv_mult = float(agency_perf["cvr_multiplier"])

	var effective_cvr: float = clampf(
		BASE_CONVERSION_RATE * float(model["ad_cvr_mult"]) * price_conv_mult * quality_conv_mult * rep_conv_mult * avg_conv_mod * ops_conv_mult * (0.85 + market_demand * 0.15),
		0.003,
		0.24
	)

	var buy_and_happy_prob: float = 0.0
	if (not uses_inv) or inventory_units > 0:
		var price_happy: float = clampf(1.15 - maxf(0.0, price_ratio - 0.95) * 1.65, 0.08, 0.95)
		var quality_happy: float = clampf(product_quality / 100.0, 0.20, 0.98)
		buy_and_happy_prob = clampf(price_happy * 0.50 + quality_happy * 0.30 + (effective_cvr / 0.10) * 0.20, 0.08, 0.92)

	return {
		"expected_visits": expected_visits,
		"ad_visits": int(roundf(total_ad_visits)),
		"organic_visits": int(roundf(organic_visits)),
		"impressions": int(roundf(total_impressions)),
		"expected_orders": int(roundf(float(expected_visits) * effective_cvr)),
		"effective_cvr": effective_cvr,
		"happy_purchase_prob": buy_and_happy_prob,
	}


## Xử lý 1 đơn hàng THỜI GIAN THỰC ngay trong ngày (trừ kho ngay, cộng tiền mặt ngay để xoay vòng vốn!).
func process_intraday_order() -> Dictionary:
	var model: Dictionary = get_current_model_info()
	var uses_inv: bool = bool(model["uses_inventory"])
	var is_staff_heavy: bool = bool(model["staff_heavy"])

	if uses_inv and inventory_units <= 0:
		today_lost_orders_stockout += 1
		EventBus.business_updated.emit()
		return {"sold": false, "stockout": true, "returned": false, "revenue": 0.0}

	var hr_ops: Dictionary = HRManager.get_operations_performance()
	var agency_perf: Dictionary = HRManager.get_agency_delivery_performance() if is_staff_heavy else {}
	var base_model_cap: int = maxi(2, int(roundf(float(base_fulfillment_capacity) * float(model["base_fulfillment_mult"]))))
	var staff_cap_bonus: int = (
		int(agency_perf["project_capacity_bonus"])
		if is_staff_heavy
		else int(hr_ops["fulfillment_capacity_bonus"])
	)
	var total_cap: int = base_model_cap + staff_cap_bonus
	var curr_fulfilled: int = today_completed_orders + today_returned_orders + 1
	var overload_pen: float = 0.0
	if curr_fulfilled > total_cap:
		overload_pen = clampf(float(curr_fulfilled - total_cap) / float(curr_fulfilled) * 0.35, 0.04, 0.30)

	var quality_pen: float = 0.0
	if product_quality < 65.0:
		quality_pen = (65.0 - product_quality) * 0.0055
	elif product_quality > 80.0:
		quality_pen = -(product_quality - 80.0) * 0.0015

	var staff_ret_delta: float = (
		float(agency_perf["cancel_rate_delta"])
		if is_staff_heavy
		else float(hr_ops["return_rate_delta"])
	)
	var eff_ret_rate: float = clampf(
		(0.05 + quality_pen + overload_pen + staff_ret_delta) * float(model["return_rate_mult"]),
		0.015,
		0.68
	)

	if _rng.randf() < eff_ret_rate:
		# Đơn bị hoàn / bom hàng ngay trong ngày
		today_returned_orders += 1
		var ret_loss: float = (
			snappedf(RETURN_SHIPPING_FEE + inventory_avg_cost * RETURN_DAMAGE_LOSS_RATIO, 1000.0)
			if uses_inv
			else AGENCY_CANCEL_FEE
		)
		today_return_loss = snappedf(today_return_loss + ret_loss, 1000.0)
		cash = snappedf(cash - ret_loss, 1000.0)
		EventBus.cash_changed.emit(cash)
		EventBus.business_updated.emit()
		return {"sold": false, "stockout": false, "returned": true, "revenue": -ret_loss}

	# Chốt đơn thành công -> TRỪ KHO NGAY & CỘNG TIỀN MẶT NGAY!
	var sale_price: float = selling_price
	var unit_cogs: float = inventory_avg_cost
	var sold_pid: String = ""
	var sold_name: String = "sản phẩm"
	if uses_inv:
		# Chọn 1 SKU đang có hàng theo trọng số nhu cầu mùa vụ & độ hấp dẫn của giá
		var weighted_pids: Array[String] = []
		var weights: Array[float] = []
		var total_w: float = 0.0
		for pid: String in sku_inventory.keys():
			var item: Dictionary = sku_inventory[pid] as Dictionary
			var q: int = int(item.get("qty", 0))
			if q <= 0 or not PRODUCTS.has(pid):
				continue
			var prod: Dictionary = PRODUCTS[pid] as Dictionary
			var d_mult: float = get_product_demand_multiplier(pid, current_sim_day)
			var p_ref: float = maxf(10000.0, float(prod["ref_price"]))
			var p_cur: float = maxf(10000.0, float(item.get("price", p_ref)))
			var p_ratio: float = p_cur / p_ref
			var price_attr: float = clampf(1.35 - (p_ratio - 0.85) * 1.15, 0.15, 2.2)
			var w: float = maxf(0.05, d_mult * price_attr)
			weighted_pids.append(pid)
			weights.append(w)
			total_w += w

		if not weighted_pids.is_empty():
			var roll: float = _rng.randf() * total_w
			var acc: float = 0.0
			sold_pid = weighted_pids[0]
			for idx: int in range(weighted_pids.size()):
				acc += weights[idx]
				if roll <= acc:
					sold_pid = weighted_pids[idx]
					break
			var picked: Dictionary = sku_inventory[sold_pid] as Dictionary
			picked["qty"] = maxi(0, int(picked.get("qty", 0)) - 1)
			sale_price = float(picked.get("price", selling_price))
			unit_cogs = float(picked.get("avg_cost", inventory_avg_cost))
			sold_name = str((PRODUCTS[sold_pid] as Dictionary).get("name", "sản phẩm"))
			sku_inventory[sold_pid] = picked
			sync_legacy_inventory_totals()
		else:
			inventory_units = maxi(0, inventory_units - 1)

		today_cogs = snappedf(today_cogs + unit_cogs * float(model["cogs_mult"]), 1000.0)

	today_completed_orders += 1
	today_gross_revenue = snappedf(today_gross_revenue + sale_price, 1000.0)
	cash = snappedf(cash + sale_price, 1000.0)
	EventBus.cash_changed.emit(cash)
	EventBus.business_updated.emit()
	return {"sold": true, "stockout": false, "returned": false, "revenue": sale_price, "pid": sold_pid, "product_name": sold_name}


## Trừ dần tiền quảng cáo trong ngày theo tiến độ giờ mở cửa.
## HẾT TIỀN -> TỰ ĐỘNG DỪNG QUẢNG CÁO NGAY, KHÔNG BAO GIỜ TIÊU ÂM TIỀN MẶT!
func charge_intraday_ad_slice(day_fraction: float) -> void:
	var total_budget: float = get_total_daily_ad_budget()
	if total_budget <= 0.0:
		return
	var target_paid: float = snappedf(total_budget * clampf(day_fraction, 0.0, 1.0), 1000.0)
	var delta_spend: float = target_paid - today_ad_spend_paid
	if delta_spend < 1000.0:
		return
	if cash < 1000.0:
		# Hết tiền mặt -> tự động tắt toàn bộ 3 kênh quảng cáo để không tiêu âm!
		for cid: String in AD_CHANNELS.keys():
			ad_budgets[cid] = 0.0
		daily_ad_budget = 0.0
		EventBus.notification_pushed.emit(
			"Đã hết tiền mặt — Quảng cáo 3 kênh đã tự động tạm dừng để tránh âm tiền!",
			"warn"
		)
		EventBus.business_updated.emit()
		return
	var payable: float = snappedf(minf(delta_spend, cash), 1000.0)
	if payable > 0.0:
		today_ad_spend_paid = snappedf(today_ad_spend_paid + payable, 1000.0)
		cash = maxf(0.0, snappedf(cash - payable, 1000.0))
		EventBus.cash_changed.emit(cash)


func estimate_customer_satisfaction_prob() -> float:
	var preview: Dictionary = estimate_daily_traffic_preview()
	return float(preview["happy_purchase_prob"])


func simulate_end_of_day(day_number: int) -> Dictionary:
	var hr_mkt: Dictionary = HRManager.get_marketing_performance()
	var hr_ops: Dictionary = HRManager.get_operations_performance()
	var model: Dictionary = get_current_model_info()
	var uses_inv: bool = bool(model["uses_inventory"])
	var is_staff_heavy: bool = bool(model["staff_heavy"])
	var agency_perf: Dictionary = HRManager.get_agency_delivery_performance() if is_staff_heavy else {}

	# TẦNG 1: QUYẾT TOÁN PHẦN NGÂN SÁCH QUẢNG CÁO CÒN LẠI (KHÔNG BAO GIỜ TRỪ QUÁ TIỀN MẶT HIỆN CÓ!)
	var total_budget: float = get_total_daily_ad_budget()
	daily_ad_budget = total_budget
	var remaining_ad_budget: float = maxf(0.0, total_budget - today_ad_spend_paid)
	var extra_ad_spend: float = snappedf(minf(remaining_ad_budget, maxf(0.0, cash)), 1000.0)
	if extra_ad_spend > 0.0:
		cash = maxf(0.0, snappedf(cash - extra_ad_spend, 1000.0))
		today_ad_spend_paid = snappedf(today_ad_spend_paid + extra_ad_spend, 1000.0)
	if total_budget > 0.0 and cash <= 0.0:
		for cid: String in AD_CHANNELS.keys():
			ad_budgets[cid] = 0.0
		daily_ad_budget = 0.0
	var actual_ad_spend: float = today_ad_spend_paid
	if actual_ad_spend > 0.0:
		creative_age_days += 1

	# Tính tổng chỉ số phễu 3 kênh quảng cáo độc lập
	var preview: Dictionary = estimate_daily_traffic_preview()
	var impressions: int = int(preview["impressions"])
	var ad_visits: int = int(preview["ad_visits"])
	var organic_visits: int = int(preview["organic_visits"])
	var total_visits: int = ad_visits + organic_visits
	var effective_cvr: float = float(preview["effective_cvr"])
	var expected_orders: int = int(preview["expected_orders"])

	# Nếu người chơi đi ngủ sớm trước khi hết giờ mở cửa -> mô phỏng nốt phần đơn còn thiếu của ngày
	var already_attempted: int = today_completed_orders + today_returned_orders + today_lost_orders_stockout
	var remaining_orders_to_sim: int = maxi(0, expected_orders - already_attempted)
	for _i: int in range(remaining_orders_to_sim):
		process_intraday_order()

	var completed_orders: int = today_completed_orders
	var returned_orders: int = today_returned_orders
	var lost_orders_stockout: int = today_lost_orders_stockout
	var fulfilled_orders: int = completed_orders + returned_orders
	var raw_orders: int = fulfilled_orders + lost_orders_stockout
	var gross_revenue: float = today_gross_revenue
	var cogs: float = today_cogs
	var return_operating_loss: float = today_return_loss

	var base_model_cap: int = maxi(2, int(roundf(float(base_fulfillment_capacity) * float(model["base_fulfillment_mult"]))))
	var staff_cap_bonus: int = (
		int(agency_perf["project_capacity_bonus"])
		if is_staff_heavy
		else int(hr_ops["fulfillment_capacity_bonus"])
	)
	var total_fulfillment_cap: int = base_model_cap + staff_cap_bonus
	var overload_orders: int = maxi(0, fulfilled_orders - total_fulfillment_cap)
	var effective_return_rate: float = (float(returned_orders) / float(fulfilled_orders)) if fulfilled_orders > 0 else 0.0

	var channel: Dictionary = AD_CHANNELS.get(ad_channel, AD_CHANNELS["social_feed"]) as Dictionary
	var base_cpm: float = float(channel["base_cpm"])
	var channel_fatigue_limit: float = float(channel["fatigue_days"]) * float(hr_mkt["fatigue_resistance"])
	var over_fatigue_days: float = maxf(0.0, float(creative_age_days) - channel_fatigue_limit)
	var fatigue_cpm_penalty: float = 1.0 + minf(0.55, over_fatigue_days * 0.12)
	var effective_cpm: float = snappedf(base_cpm * today_cpm_volatility * competitor_cpm_pressure * fatigue_cpm_penalty, 1000.0)
	var ad_waste_ratio: float = float(hr_mkt["ad_waste_ratio"])
	var wasted_ad_spend: float = snappedf(actual_ad_spend * ad_waste_ratio, 1000.0)
	var fatigue_ctr_mult: float = 1.0 if over_fatigue_days <= 0.0 else maxf(0.15, 0.86 * pow(0.66, over_fatigue_days))
	var effective_ctr: float = (float(ad_visits) / float(impressions)) if impressions > 0 else 0.0
	var effective_market_price: float = minf(market_reference_price, competitor_price)
	var price_ratio: float = selling_price / maxf(1000.0, effective_market_price)

	# CHI PHÍ CỐ ĐỊNH, LƯƠNG, LÃI VAY & BIẾN CỐ NHÂN SỰ
	# Tiền thuê nhà, điện nước & lương nhân viên CHỈ TRỪ VÀO NGÀY CUỐI THÁNG (chu kỳ 15 ngày)!
	var is_billing_day: bool = (day_number > 0 and day_number % BILLING_CYCLE_DAYS == 0)
	var days_until_billing: int = get_days_until_billing(day_number)
	var monthly_rent_due: float = get_monthly_rent()
	var monthly_utilities_due: float = get_monthly_utilities()
	var monthly_payroll_due: float = get_monthly_payroll()

	var eff_rent: float = monthly_rent_due if is_billing_day else 0.0
	var eff_utilities: float = monthly_utilities_due if is_billing_day else 0.0
	var payroll_due: float = monthly_payroll_due if is_billing_day else 0.0
	var loan_interest: float = snappedf(loan_balance * loan_daily_interest_rate, 1000.0)
	var fixed_overhead: float = snappedf(eff_rent + eff_utilities + loan_interest, 1000.0)

	var unpaid_payroll: bool = (payroll_due > 0.0 and (cash - fixed_overhead) < payroll_due)
	var hr_report: Dictionary = HRManager.process_end_of_day(
		gross_revenue, inventory_units if uses_inv else 0, inventory_avg_cost, unpaid_payroll
	)

	var cash_stolen: float = float(hr_report["cash_stolen"])
	var units_stolen: int = int(hr_report["units_stolen"]) if uses_inv else 0
	var stock_theft_value: float = snappedf(float(units_stolen) * inventory_avg_cost, 1000.0)
	if uses_inv:
		inventory_units = maxi(0, inventory_units - units_stolen)

	cash = snappedf(cash - fixed_overhead - payroll_due - cash_stolen, 1000.0)

	# CẬP NHẬT UY TÍN THƯƠNG HIỆU
	var rep_change: float = float(hr_ops["reputation_delta"]) - float(hr_report["reputation_penalty"])
	if completed_orders > 0:
		if product_quality >= 75.0 and effective_return_rate <= 0.10:
			rep_change += clampf(float(completed_orders) * 0.25, 0.5, 3.0)
		elif product_quality < 50.0 or effective_return_rate >= 0.22:
			rep_change -= clampf(float(fulfilled_orders) * 0.35, 1.0, 5.5)
	if lost_orders_stockout >= 5:
		rep_change -= 1.0
	if overload_orders > 0:
		rep_change -= 1.5
	brand_reputation = clampf(snappedf(brand_reputation + rep_change, 0.1), 0.0, 100.0)

	# LỜI LỖ RÒNG, PHÁ SẢN & PHẢN ỨNG ĐỐI THỦ
	var total_operating_expenses: float = snappedf(
		actual_ad_spend + return_operating_loss + fixed_overhead + payroll_due + cash_stolen + stock_theft_value, 1000.0
	)
	var net_profit: float = snappedf(gross_revenue - cogs - total_operating_expenses, 1000.0)
	cumulative_net_profit = snappedf(cumulative_net_profit + net_profit, 1000.0)

	if cash < 0.0:
		consecutive_negative_cash_days += 1
		EventBus.bankruptcy_warning.emit(absf(cash), consecutive_negative_cash_days)
		if consecutive_negative_cash_days >= MAX_NEGATIVE_CASH_DAYS or cash <= HARD_BANKRUPTCY_DEBT:
			is_bankrupt = true
			EventBus.game_over.emit(
				"Vỡ nợ dòng tiền! Bạn đã âm tiền mặt (%s) quá %d ngày và không còn khả năng chi trả." % [
					format_vnd(cash), consecutive_negative_cash_days
				]
			)
	else:
		consecutive_negative_cash_days = 0

	_update_competitor_ai(net_profit)

	if fulfilled_orders > 0:
		var happy_ratio: float = clampf(1.0 - effective_return_rate * 2.0, 0.1, 0.95)
		EventBus.customer_spawned.emit(_rng.randf() < happy_ratio)

	var hints: Array[String] = _build_diagnostic_hints(
		actual_ad_spend,
		over_fatigue_days,
		fatigue_ctr_mult,
		effective_cpm,
		base_cpm,
		wasted_ad_spend,
		price_ratio,
		effective_return_rate,
		lost_orders_stockout,
		overload_orders,
		cash_stolen,
		units_stolen
	)

	var report: Dictionary = {
		"day": day_number,
		"business_model": business_model,
		"business_model_name": str(model["short_name"]),
		"uses_inventory": uses_inv,
		"market_headline": today_market_headline,
		"market_demand": market_demand,
		"competitor_mode": competitor_mode,
		"competitor_price": competitor_price,
		"ad_channel": ad_channel,
		"ad_channel_name": str(channel["name"]),
		"creative_name": creative_name,
		"creative_age_days": creative_age_days,
		"ad_spend": actual_ad_spend,
		"wasted_ad_spend": wasted_ad_spend,
		"effective_cpm": effective_cpm,
		"impressions": impressions,
		"fatigue_ctr_mult": snappedf(fatigue_ctr_mult, 0.01),
		"effective_ctr": snappedf(effective_ctr * 100.0, 0.01),
		"ad_visits": ad_visits,
		"organic_visits": organic_visits,
		"total_visits": total_visits,
		"effective_cvr": snappedf(effective_cvr * 100.0, 0.01),
		"raw_orders": raw_orders,
		"fulfilled_orders": fulfilled_orders,
		"lost_orders_stockout": lost_orders_stockout,
		"overload_orders": overload_orders,
		"return_rate": snappedf(effective_return_rate * 100.0, 0.1),
		"returned_orders": returned_orders,
		"completed_orders": completed_orders,
		"gross_revenue": gross_revenue,
		"freelance_income": today_freelance_income,
		"cogs": cogs,
		"return_operating_loss": return_operating_loss,
		"daily_rent": eff_rent,
		"daily_utilities": eff_utilities,
		"payroll_cost": payroll_due,
		"is_billing_day": is_billing_day,
		"days_until_billing": days_until_billing,
		"monthly_rent_due": monthly_rent_due,
		"monthly_utilities_due": monthly_utilities_due,
		"monthly_payroll_due": monthly_payroll_due,
		"loan_interest": loan_interest,
		"cash_stolen": cash_stolen,
		"units_stolen": units_stolen,
		"stock_theft_value": stock_theft_value,
		"net_profit": net_profit,
		"ending_cash": cash,
		"inventory_units": inventory_units,
		"inventory_value": get_inventory_value(),
		"loan_balance": loan_balance,
		"net_worth": get_net_worth(),
		"brand_reputation": brand_reputation,
		"reputation_change": snappedf(rep_change, 0.1),
		"hr_incidents": hr_report["incidents"],
		"employees_quit": hr_report["employees_quit"],
		"avg_morale": hr_report["avg_morale"],
		"diagnostic_hints": hints,
		"is_bankrupt": is_bankrupt,
	}

	last_daily_report = report
	report_history.append(report)
	if report_history.size() > 30:
		report_history.pop_front()

	EventBus.cash_changed.emit(cash)
	EventBus.business_updated.emit()
	EventBus.day_ended.emit(report)
	return report


func _build_diagnostic_hints(
	ad_spend: float,
	over_fatigue_days: float,
	fatigue_ctr_mult: float,
	effective_cpm: float,
	base_cpm: float,
	wasted_ad_spend: float,
	price_ratio: float,
	return_rate: float,
	lost_stockout: int,
	overload_orders: int,
	cash_stolen: float,
	units_stolen: int
) -> Array[String]:
	var hints: Array[String] = []

	if ad_spend > 0.0 and over_fatigue_days > 0.0 and fatigue_ctr_mult < 0.72:
		hints.append("Bão hòa quảng cáo: Mẫu quảng cáo đã cũ (%d ngày), tỷ lệ bấm tụt còn %.0f%%! Hãy đổi mẫu hoặc đổi kênh." % [
			creative_age_days, fatigue_ctr_mult * 100.0
		])
	if ad_spend > 0.0 and effective_cpm > base_cpm * 1.35:
		hints.append("Cháy quảng cáo: Giá 1.000 hiển thị hôm nay là %s (chuẩn %s). Cân nhắc giảm ngân sách hoặc đổi kênh." % [
			format_vnd(effective_cpm, true), format_vnd(base_cpm, true)
		])
	if wasted_ad_spend >= 100000.0:
		hints.append("Đốt tiền vô ích: ~%s tiền quảng cáo bị lãng phí do nhân sự Tiếp thị yếu sáng tạo hoặc tụt tinh thần." % format_vnd(wasted_ad_spend, true))
	if price_ratio > 1.18:
		hints.append("Giá bán quá cao (%s so với thị trường/đối thủ %s) khiến tỷ lệ mua giảm mạnh." % [
			format_vnd(selling_price, true), format_vnd(minf(market_reference_price, competitor_price), true)
		])
	if lost_stockout > 0:
		hints.append("Cháy kho: Mất %d đơn hàng vì hết tồn kho! Hãy nhập thêm hàng." % lost_stockout)
	if overload_orders > 0:
		if not is_inventory_used():
			hints.append("Quá tải dự án: %d hợp đồng bị trễ hạn do thiếu nhân sự chuyên môn! Hãy tuyển thêm người." % overload_orders)
		else:
			hints.append("Quá tải đóng gói: %d đơn bị giao chậm gây tăng hoàn hàng. Cần thuê thêm nhân sự Bán hàng & Kho." % overload_orders)
	if return_rate >= 0.16:
		if not is_inventory_used():
			hints.append("Tỷ lệ hủy hợp đồng/hoàn tiền cao (%.1f%%)! Nâng cấp kỹ năng & tinh thần nhân sự dịch vụ." % (return_rate * 100.0))
		else:
			hints.append("Tỷ lệ hoàn/bom hàng cao (%.1f%%)! Kiểm tra lại chất lượng nguồn hàng hoặc nhân sự đóng gói." % (return_rate * 100.0))
	if cash_stolen > 0.0 or units_stolen > 0:
		hints.append("Thất thoát nội bộ bất thường! Hãy chạy Kiểm kê kho & sổ sách trong mục Nhân sự.")
	if cash < get_fixed_daily_burn_rate():
		hints.append("Cảnh báo dòng tiền: Tiền mặt (%s) không đủ trả 1 ngày chi phí cố định (%s). Hãy làm thuê hoặc thanh lý kho!" % [
			format_vnd(cash, true), format_vnd(get_fixed_daily_burn_rate(), true)
		])

	if hints.is_empty():
		hints.append("Các chỉ số vận hành hôm nay tương đối ổn định. Tiếp tục theo dõi phản ứng đối thủ!")
	return hints


# ==============================================================================
# LƯU & TẢI DỮ LIỆU
# ==============================================================================

func serialize() -> Dictionary:
	return {
		"cash": cash,
		"loan_balance": loan_balance,
		"loan_daily_interest_rate": loan_daily_interest_rate,
		"consecutive_negative_cash_days": consecutive_negative_cash_days,
		"is_bankrupt": is_bankrupt,
		"business_name": business_name,
		"business_model": business_model,
		"unlocked_models": unlocked_models,
		"business_tier": business_tier,
		"employee_workstations": employee_workstations,
		"inventory_units": inventory_units,
		"inventory_avg_cost": inventory_avg_cost,
		"product_quality": product_quality,
		"quality_rd_level": quality_rd_level,
		"selling_price": selling_price,
		"brand_reputation": brand_reputation,
		"player_energy": player_energy,
		"today_freelance_income": today_freelance_income,
		"daily_ad_budget": get_total_daily_ad_budget(),
		"ad_budgets": ad_budgets.duplicate(),
		"ad_channel": ad_channel,
		"today_completed_orders": today_completed_orders,
		"today_returned_orders": today_returned_orders,
		"today_lost_orders_stockout": today_lost_orders_stockout,
		"today_gross_revenue": today_gross_revenue,
		"today_cogs": today_cogs,
		"today_return_loss": today_return_loss,
		"today_ad_spend_paid": today_ad_spend_paid,
		"creative_name": creative_name,
		"creative_quality": creative_quality,
		"creative_age_days": creative_age_days,
		"creative_counter": _creative_counter,
		"market_reference_price": market_reference_price,
		"market_demand": market_demand,
		"today_cpm_volatility": today_cpm_volatility,
		"today_is_ad_spike": today_is_ad_spike,
		"today_market_headline": today_market_headline,
		"competitor_price": competitor_price,
		"competitor_aggression": competitor_aggression,
		"competitor_mode": competitor_mode,
		"competitor_mode_days_left": competitor_mode_days_left,
		"competitor_cpm_pressure": competitor_cpm_pressure,
		"consecutive_profit_days": consecutive_profit_days,
		"cumulative_net_profit": cumulative_net_profit,
		"sku_inventory": sku_inventory.duplicate(true),
		"pending_shipments": pending_shipments.duplicate(true),
		"pending_pickups": pending_pickups.duplicate(true),
		"pending_workstations": pending_workstations.duplicate(),
		"market_research_unlocked_day": market_research_unlocked_day,
		"viral_product_id": viral_product_id,
		"viral_days_left": viral_days_left,
		"current_sim_day": current_sim_day,
		"last_daily_report": last_daily_report,
	}


func deserialize(data: Dictionary) -> void:
	cash = float(data.get("cash", STARTING_CASH))
	loan_balance = float(data.get("loan_balance", 0.0))
	loan_daily_interest_rate = float(data.get("loan_daily_interest_rate", 0.06))
	consecutive_negative_cash_days = int(data.get("consecutive_negative_cash_days", 0))
	is_bankrupt = bool(data.get("is_bankrupt", false))

	business_name = str(data.get("business_name", "Cửa Hàng Phụ Kiện Nhỏ"))
	business_model = str(data.get("business_model", "ecommerce_retail"))
	if not BUSINESS_MODELS.has(business_model):
		business_model = "ecommerce_retail"
	unlocked_models.clear()
	var unlocked_raw: Variant = data.get("unlocked_models", ["ecommerce_retail"])
	if unlocked_raw is Array:
		for m_var: Variant in (unlocked_raw as Array):
			var mid: String = str(m_var)
			if BUSINESS_MODELS.has(mid) and not unlocked_models.has(mid):
				unlocked_models.append(mid)
	if not unlocked_models.has("ecommerce_retail"):
		unlocked_models.append("ecommerce_retail")
	if not unlocked_models.has(business_model):
		unlocked_models.append(business_model)
	business_tier = int(data.get("business_tier", 1))
	employee_workstations = maxi(0, int(data.get("employee_workstations", 0)))
	_apply_tier_stats(business_tier)

	inventory_units = int(data.get("inventory_units", 15))
	inventory_avg_cost = float(data.get("inventory_avg_cost", 300000.0))
	product_quality = float(data.get("product_quality", 70.0))
	quality_rd_level = clampi(int(data.get("quality_rd_level", 0)), 0, 5)
	selling_price = float(data.get("selling_price", 700000.0))
	brand_reputation = float(data.get("brand_reputation", 50.0))
	player_energy = float(data.get("player_energy", max_player_energy))
	today_freelance_income = float(data.get("today_freelance_income", 0.0))

	ad_channel = str(data.get("ad_channel", "social_feed"))
	if not AD_CHANNELS.has(ad_channel):
		ad_channel = "social_feed"
	var raw_budgets: Variant = data.get("ad_budgets", null)
	if raw_budgets is Dictionary:
		for cid: String in AD_CHANNELS.keys():
			ad_budgets[cid] = maxf(0.0, float((raw_budgets as Dictionary).get(cid, 0.0)))
	else:
		var legacy_b: float = float(data.get("daily_ad_budget", 300000.0))
		ad_budgets = {"social_feed": 0.0, "short_video": 0.0, "search_ads": 0.0}
		ad_budgets[ad_channel] = legacy_b
	daily_ad_budget = get_total_daily_ad_budget()
	today_completed_orders = int(data.get("today_completed_orders", 0))
	today_returned_orders = int(data.get("today_returned_orders", 0))
	today_lost_orders_stockout = int(data.get("today_lost_orders_stockout", 0))
	today_gross_revenue = float(data.get("today_gross_revenue", 0.0))
	today_cogs = float(data.get("today_cogs", 0.0))
	today_return_loss = float(data.get("today_return_loss", 0.0))
	today_ad_spend_paid = float(data.get("today_ad_spend_paid", 0.0))
	creative_name = str(data.get("creative_name", "Ảnh sản phẩm cơ bản #1"))
	creative_quality = float(data.get("creative_quality", 58.0))
	creative_age_days = int(data.get("creative_age_days", 0))
	_creative_counter = int(data.get("creative_counter", 1))

	market_reference_price = float(data.get("market_reference_price", 700000.0))
	market_demand = float(data.get("market_demand", 1.0))
	today_cpm_volatility = float(data.get("today_cpm_volatility", 1.0))
	today_is_ad_spike = bool(data.get("today_is_ad_spike", false))
	today_market_headline = str(data.get("today_market_headline", "Thị trường ổn định."))

	competitor_price = float(data.get("competitor_price", 700000.0))
	competitor_aggression = float(data.get("competitor_aggression", 0.0))
	competitor_mode = str(data.get("competitor_mode", "normal"))
	competitor_mode_days_left = int(data.get("competitor_mode_days_left", 0))
	competitor_cpm_pressure = float(data.get("competitor_cpm_pressure", 1.0))
	consecutive_profit_days = int(data.get("consecutive_profit_days", 0))
	cumulative_net_profit = float(data.get("cumulative_net_profit", 0.0))

	var last_rep: Variant = data.get("last_daily_report", {})
	last_daily_report = (last_rep as Dictionary) if (last_rep is Dictionary) else {}

	current_sim_day = maxi(1, int(data.get("current_sim_day", 1)))
	market_research_unlocked_day = int(data.get("market_research_unlocked_day", 0))
	viral_product_id = str(data.get("viral_product_id", ""))
	viral_days_left = int(data.get("viral_days_left", 0))

	var raw_skus: Variant = data.get("sku_inventory", null)
	if raw_skus is Dictionary and not (raw_skus as Dictionary).is_empty():
		sku_inventory = (raw_skus as Dictionary).duplicate(true)
		sync_legacy_inventory_totals()
	else:
		_init_default_sku_inventory()

	pending_shipments.clear()
	var raw_ships: Variant = data.get("pending_shipments", [])
	if raw_ships is Array:
		for s: Variant in (raw_ships as Array):
			if s is Dictionary:
				pending_shipments.append((s as Dictionary).duplicate(true))

	pending_pickups.clear()
	var raw_picks: Variant = data.get("pending_pickups", [])
	if raw_picks is Array:
		for p: Variant in (raw_picks as Array):
			if p is Dictionary:
				pending_pickups.append((p as Dictionary).duplicate(true))

	pending_workstations.clear()
	var raw_ws: Variant = data.get("pending_workstations", [])
	if raw_ws is Array:
		for eta: Variant in (raw_ws as Array):
			pending_workstations.append(int(eta))

	EventBus.cash_changed.emit(cash)
	EventBus.business_updated.emit()
