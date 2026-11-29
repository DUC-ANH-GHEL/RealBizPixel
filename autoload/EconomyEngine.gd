extends Node
## Core Business & Market Simulation Engine.
## Implements realistic, unforgiving market economics:
## - Strict separation of Cash vs Inventory Value
## - 4-Stage Ad Funnel (Impressions -> Ad Fatigue & CTR -> Visits -> Price/Quality CVR -> Returns)
## - Daily CPM auction volatility & ad burn risk
## - Fixed Burn Rate, Emergency High-Interest Loans, Inventory Liquidation, Bankruptcy
## - Freelance / Part-time survival gigs when capital runs dry
## - Dynamic Market Demand & Reactive Competitor AI (Price Wars & Ad Bidding Wars)

# ==============================================================================
# STATIC CATALOGS (CHANNELS, SUPPLIERS, FREELANCE GIGS, OFFICE TIERS)
# ==============================================================================

const AD_CHANNELS: Dictionary = {
	"social_feed": {
		"name": "Mạng Xã Hội (Feed Ads)",
		"base_cpm": 8.5,
		"base_ctr": 0.026,
		"conv_modifier": 1.0,
		"fatigue_days": 4.0,
	},
	"short_video": {
		"name": "Video Ngắn (Viral Ads)",
		"base_cpm": 5.8,
		"base_ctr": 0.036,
		"conv_modifier": 0.82,
		"fatigue_days": 3.0,
	},
	"search_ads": {
		"name": "Tìm Kiếm (Search Ads)",
		"base_cpm": 14.5,
		"base_ctr": 0.022,
		"conv_modifier": 1.42,
		"fatigue_days": 6.0,
	},
}

const SUPPLIERS: Dictionary = {
	"budget": {
		"name": "Xưởng Giá Rẻ (Chợ đầu mối)",
		"unit_cost": 8.0,
		"quality": 40.0,
		"desc": "Vốn nhẹ nhưng dễ lỗi vặt, tỷ lệ hoàn hàng cao và dễ tụt uy tín.",
	},
	"standard": {
		"name": "Nhà Phân Phối Tiêu Chuẩn",
		"unit_cost": 12.0,
		"quality": 70.0,
		"desc": "Chất lượng ổn định, phù hợp phân khúc phổ thông.",
	},
	"premium": {
		"name": "Xưởng Gia Công Cao Cấp",
		"unit_cost": 20.0,
		"quality": 92.0,
		"desc": "Hàng xịn ít hoàn đơn, tăng uy tín nhưng nặng vốn tồn kho.",
	},
}

const FREELANCE_JOBS: Dictionary = {
	"part_time_shift": {
		"title": "Chạy bàn / Giao hàng bán thời gian",
		"energy_cost": 35.0,
		"min_pay": 28.0,
		"max_pay": 40.0,
		"min_reputation": 0.0,
	},
	"freelance_design": {
		"title": "Thiết kế banner / Viết content dạo",
		"energy_cost": 50.0,
		"min_pay": 48.0,
		"max_pay": 72.0,
		"min_reputation": 25.0,
	},
	"ads_consulting": {
		"title": "Nhận chạy Ads thuê cho shop khác",
		"energy_cost": 65.0,
		"min_pay": 70.0,
		"max_pay": 105.0,
		"min_reputation": 55.0,
	},
}

const BUSINESS_MODELS: Dictionary = {
	"ecommerce_retail": {
		"name": "Thương mại Điện tử (Bán lẻ)",
		"short_name": "TMĐT Bán Lẻ",
		"unlock_cost": 0.0,
		"switch_fee": 40.0,
		"uses_inventory": true,
		"ref_price": 28.0,
		"min_price": 8.0,
		"max_price": 80.0,
		"rent_mult": 1.0,
		"utilities_mult": 1.0,
		"organic_mult": 0.85,
		"ad_cvr_mult": 1.0,
		"return_rate_mult": 1.15,
		"cogs_mult": 1.0,
		"staff_heavy": false,
		"base_fulfillment_mult": 1.0,
		"desc": "Thuê rẻ, dễ scale bằng Ads, nhưng phải ôm kho và chịu rủi ro hoàn/bom hàng, cháy Ads cao.",
	},
	"agency_software": {
		"name": "Dịch vụ Agency / Phần mềm",
		"short_name": "Agency / PM",
		"unlock_cost": 350.0,
		"switch_fee": 60.0,
		"uses_inventory": false,
		"ref_price": 95.0,
		"min_price": 40.0,
		"max_price": 240.0,
		"rent_mult": 1.15,
		"utilities_mult": 1.25,
		"organic_mult": 1.10,
		"ad_cvr_mult": 0.44,
		"return_rate_mult": 0.95,
		"cogs_mult": 0.0,
		"staff_heavy": true,
		"base_fulfillment_mult": 0.22,
		"desc": "KHÔNG tốn tồn kho, biên lợi nhuận/hợp đồng cao ($95), nhưng phụ thuộc nặng vào Kỹ năng & Tinh thần nhân sự.",
	},
	"fnb_physical": {
		"name": "Chuỗi F&B / Cửa hàng Vật lý",
		"short_name": "F&B Vật Lý",
		"unlock_cost": 550.0,
		"switch_fee": 80.0,
		"uses_inventory": true,
		"ref_price": 22.0,
		"min_price": 6.0,
		"max_price": 60.0,
		"rent_mult": 2.15,
		"utilities_mult": 2.0,
		"organic_mult": 3.40,
		"ad_cvr_mult": 1.15,
		"return_rate_mult": 0.35,
		"cogs_mult": 0.78,
		"staff_heavy": false,
		"base_fulfillment_mult": 1.35,
		"desc": "Tiền thuê mặt bằng & điện nước rất cao (2.15x), nhưng khách quen tự nhiên cực ổn định và rất ít hoàn đơn.",
	},
}

const BUSINESS_TIERS: Dictionary = {
	1: {
		"name": "Phòng Trọ Kinh Doanh Online",
		"upgrade_cost": 0.0,
		"daily_rent": 20.0,
		"daily_utilities": 5.0,
		"storage_capacity": 100,
		"max_employees": 2,
		"base_fulfillment": 15,
	},
	2: {
		"name": "Cửa Hàng Mặt Phố Nhỏ",
		"upgrade_cost": 650.0,
		"daily_rent": 55.0,
		"daily_utilities": 14.0,
		"storage_capacity": 320,
		"max_employees": 5,
		"base_fulfillment": 25,
	},
	3: {
		"name": "Công Ty TMĐT & Kho Riêng",
		"upgrade_cost": 2200.0,
		"daily_rent": 140.0,
		"daily_utilities": 35.0,
		"storage_capacity": 1000,
		"max_employees": 12,
		"base_fulfillment": 40,
	},
}

const STARTING_CASH: float = 500.0
const RETURN_SHIPPING_FEE: float = 3.5
const RETURN_DAMAGE_LOSS_RATIO: float = 0.35
const BASE_CONVERSION_RATE: float = 0.045
const MAX_NEGATIVE_CASH_DAYS: int = 3
const HARD_BANKRUPTCY_DEBT: float = -600.0

# ==============================================================================
# LIVE BUSINESS STATE
# ==============================================================================

# --- Cashflow & Debt ---
var cash: float = STARTING_CASH
var loan_balance: float = 0.0
var loan_daily_interest_rate: float = 0.06
var consecutive_negative_cash_days: int = 0
var is_bankrupt: bool = false

# --- Business Identity & Capacity ---
var business_name: String = "Shop Phụ Kiện Mini"
var business_model: String = "ecommerce_retail"
var unlocked_models: Array[String] = ["ecommerce_retail"]
var business_tier: int = 1
var daily_rent: float = 20.0
var daily_utilities: float = 5.0
var storage_capacity: int = 100
var max_employees: int = 2
var base_fulfillment_capacity: int = 15

# --- Inventory & Product ---
var inventory_units: int = 15
var inventory_avg_cost: float = 12.0
var product_quality: float = 70.0       # Weighted average quality (0..100)
var quality_rd_level: int = 0           # Permanent product R&D / QC upgrade level (0..5)
var selling_price: float = 28.0
var brand_reputation: float = 50.0      # 0..100

# --- Player Daily Energy (for Freelance & DIY tasks) ---
var player_energy: float = 100.0
var max_player_energy: float = 100.0
var today_freelance_income: float = 0.0

# --- Marketing & Ad Funnel Config ---
var daily_ad_budget: float = 30.0
var ad_channel: String = "social_feed"
var creative_name: String = "Ảnh sản phẩm cơ bản #1"
var creative_quality: float = 58.0      # 30..98
var creative_age_days: int = 0
var _creative_counter: int = 1

# --- Dynamic Market & Competitor AI ---
var market_reference_price: float = 28.0
var market_demand: float = 1.0          # 0.65 .. 1.40
var today_cpm_volatility: float = 1.0   # Random daily auction factor
var today_is_ad_spike: bool = false
var today_market_headline: String = "Thị trường khởi đầu ổn định."

var competitor_price: float = 28.0
var competitor_aggression: float = 0.0  # 0.0 .. 1.0
var competitor_mode: String = "normal"  # "normal", "price_war", "ad_bidding_war"
var competitor_mode_days_left: int = 0
var competitor_cpm_pressure: float = 1.0
var consecutive_profit_days: int = 0
var cumulative_net_profit: float = 0.0

# --- History ---
var last_daily_report: Dictionary = {}
var report_history: Array[Dictionary] = []

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	_apply_tier_stats(business_tier)
	prepare_market_for_day(1)


func reset_state() -> void:
	cash = STARTING_CASH
	loan_balance = 0.0
	consecutive_negative_cash_days = 0
	is_bankrupt = false

	business_name = "Shop Phụ Kiện Mini"
	business_model = "ecommerce_retail"
	unlocked_models = ["ecommerce_retail"]
	business_tier = 1
	_apply_tier_stats(1)

	inventory_units = 15
	inventory_avg_cost = 12.0
	product_quality = 70.0
	quality_rd_level = 0
	selling_price = 28.0
	brand_reputation = 50.0

	player_energy = max_player_energy
	today_freelance_income = 0.0

	daily_ad_budget = 30.0
	ad_channel = "social_feed"
	_creative_counter = 1
	creative_name = "Ảnh sản phẩm cơ bản #1"
	creative_quality = 58.0
	creative_age_days = 0

	market_reference_price = 28.0
	market_demand = 1.0
	today_cpm_volatility = 1.0
	today_is_ad_spike = false
	today_market_headline = "Thị trường khởi đầu ổn định."

	competitor_price = 28.0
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
# CASH & FINANCIAL HELPERS
# ==============================================================================

func get_current_model_info() -> Dictionary:
	return BUSINESS_MODELS.get(business_model, BUSINESS_MODELS["ecommerce_retail"]) as Dictionary


func is_inventory_used() -> bool:
	return bool(get_current_model_info()["uses_inventory"])


func is_model_unlocked(model_id: String) -> bool:
	return unlocked_models.has(model_id)


func get_effective_daily_rent() -> float:
	var model: Dictionary = get_current_model_info()
	return snappedf(daily_rent * float(model["rent_mult"]), 0.5)


func get_effective_daily_utilities() -> float:
	var model: Dictionary = get_current_model_info()
	return snappedf(daily_utilities * float(model["utilities_mult"]), 0.5)


func get_inventory_value() -> float:
	return snappedf(float(inventory_units) * inventory_avg_cost, 0.01)


func get_net_worth() -> float:
	return snappedf(cash + get_inventory_value() - loan_balance, 0.01)


func get_fixed_daily_burn_rate() -> float:
	var payroll: float = HRManager.get_total_daily_payroll()
	var interest: float = loan_balance * loan_daily_interest_rate
	return snappedf(get_effective_daily_rent() + get_effective_daily_utilities() + payroll + interest, 0.01)


## Unlocks a new business model or switches into an already-unlocked one.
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
			"message": "Cần $%.0f tiền mặt để %s '%s'." % [cost, action_label.to_lower(), str(target["name"])]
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
	cash = snappedf(cash - amount, 0.01)
	EventBus.cash_changed.emit(cash)
	return true


func add_cash(amount: float) -> void:
	cash = snappedf(cash + amount, 0.01)
	EventBus.cash_changed.emit(cash)


# ==============================================================================
# PLAYER ACTIONS (INVENTORY, PRICING, ADS, FREELANCE, LOANS, UPGRADES)
# ==============================================================================

## Buy inventory from a chosen supplier tier ("budget", "standard", "premium").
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
	var total_cost: float = snappedf(unit_cost * float(quantity), 0.01)

	if not try_spend_cash(total_cost, "Nhập hàng từ %s" % str(sup["name"])):
		return {
			"success": false,
			"message": "Không đủ tiền mặt! Cần $%.2f (hiện có $%.2f)." % [total_cost, cash]
		}

	# Weighted average unit cost & weighted average product quality
	var old_units_f: float = float(inventory_units)
	var new_units_f: float = float(quantity)
	var total_units_f: float = old_units_f + new_units_f

	inventory_avg_cost = snappedf(
		(old_units_f * inventory_avg_cost + new_units_f * unit_cost) / total_units_f, 0.01
	)
	product_quality = snappedf(
		(old_units_f * product_quality + new_units_f * sup_quality) / total_units_f, 0.1
	)
	inventory_units += quantity

	EventBus.business_updated.emit()
	return {
		"success": true,
		"message": "Đã nhập %d sản phẩm (%s) với tổng vốn $%.2f." % [quantity, str(sup["name"]), total_cost]
	}


## Emergency stock liquidation at a steep loss (~50% of unit cost) to save Cashflow.
func liquidate_inventory(quantity: int) -> Dictionary:
	if quantity <= 0 or inventory_units <= 0:
		return {"success": false, "message": "Không có hàng tồn kho để thanh lý."}

	var sell_qty: int = mini(quantity, inventory_units)
	var recovery_rate: float = _rng.randf_range(0.45, 0.56)
	var proceeds: float = snappedf(float(sell_qty) * inventory_avg_cost * recovery_rate, 0.01)
	var book_loss: float = snappedf(float(sell_qty) * inventory_avg_cost - proceeds, 0.01)

	inventory_units -= sell_qty
	add_cash(proceeds)
	# Fire-sale slightly hurts brand prestige
	brand_reputation = clampf(brand_reputation - 1.5, 0.0, 100.0)
	EventBus.business_updated.emit()

	return {
		"success": true,
		"proceeds": proceeds,
		"loss": book_loss,
		"message": "Đã bán tháo %d sản phẩm thu về $%.2f tiền mặt (lỗ cắt lỗ $%.2f)." % [
			sell_qty, proceeds, book_loss
		]
	}


func set_selling_price(new_price: float) -> void:
	var model: Dictionary = get_current_model_info()
	var min_p: float = float(model["min_price"])
	var max_p: float = float(model["max_price"])
	selling_price = clampf(snappedf(new_price, 0.5), min_p, max_p)
	EventBus.business_updated.emit()


func set_daily_ad_budget(new_budget: float) -> void:
	daily_ad_budget = clampf(snappedf(new_budget, 1.0), 0.0, 2000.0)
	EventBus.business_updated.emit()


func set_ad_channel(channel_id: String) -> Dictionary:
	if not AD_CHANNELS.has(channel_id):
		return {"success": false, "message": "Kênh quảng cáo không hợp lệ."}
	if ad_channel != channel_id:
		ad_channel = channel_id
		# Switching channel gives partial freshness relief
		creative_age_days = maxi(0, creative_age_days - 2)
		EventBus.business_updated.emit()
	return {"success": true, "message": "Đã chuyển sang kênh %s." % str(AD_CHANNELS[channel_id]["name"])}


## Create a fresh Ad Creative to reset Ad Fatigue ("diy" or "pro").
func refresh_ad_creative(tier: String = "diy") -> Dictionary:
	var hr_mkt: Dictionary = HRManager.get_marketing_performance()
	var quality_bonus: float = float(hr_mkt["creative_quality_bonus"])
	var cost: float = 0.0
	var energy_needed: float = 0.0
	var base_q: float = 55.0
	var label_prefix: String = "Mẫu Tự Làm"

	if tier == "pro":
		cost = 40.0 if bool(hr_mkt["has_marketing_staff"]) else 65.0
		energy_needed = 10.0
		base_q = _rng.randf_range(70.0, 90.0)
		label_prefix = "Chiến Dịch Pro"
	else:
		cost = 10.0
		energy_needed = 25.0
		base_q = _rng.randf_range(46.0, 68.0)
		label_prefix = "Mẫu Tự Quay"

	if player_energy < energy_needed:
		return {
			"success": false,
			"message": "Không đủ năng lượng (cần %.0f, còn %.0f)." % [energy_needed, player_energy]
		}
	if not try_spend_cash(cost, "Sản xuất mẫu quảng cáo mới"):
		return {
			"success": false,
			"message": "Không đủ $%.0f tiền mặt để làm Creative mới." % cost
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
		"message": "Đã tung %s (Chất lượng: %.0f/100). Độ bão hòa Ads đã reset về 0!" % [
			creative_name, creative_quality
		]
	}


## Survival loop: Do freelance / part-time work to earn seed money or survive bankruptcy.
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
			"message": "Cần uy tín cá nhân tối thiểu %.0f để nhận việc này." % req_rep
		}
	if player_energy < energy_cost:
		return {
			"success": false,
			"message": "Bạn đã quá mệt! Cần %.0f năng lượng (còn %.0f)." % [energy_cost, player_energy]
		}

	player_energy = maxf(0.0, player_energy - energy_cost)
	var earned: float = snappedf(_rng.randf_range(float(job["min_pay"]), float(job["max_pay"])), 1.0)
	today_freelance_income += earned
	add_cash(earned)

	EventBus.freelance_completed.emit(title, earned, energy_cost)
	EventBus.business_updated.emit()
	return {
		"success": true,
		"earned": earned,
		"energy_left": player_energy,
		"message": "Hoàn thành '%s', nhận ngay $%.0f tiền mặt!" % [title, earned]
	}


## Emergency high-interest loan (6%/day) to avoid immediate bankruptcy.
func take_emergency_loan(amount: float) -> Dictionary:
	var clamped: float = snappedf(clampf(amount, 100.0, 1000.0), 10.0)
	if loan_balance + clamped > 2000.0:
		return {"success": false, "message": "Đã chạm trần hạn mức vay nóng ($2,000)."}

	loan_balance = snappedf(loan_balance + clamped, 0.01)
	add_cash(clamped)
	EventBus.business_updated.emit()
	return {
		"success": true,
		"message": "Đã vay nóng $%.0f (Lãi suất %.0f%%/ngày). Hãy trả sớm kẻo vỡ nợ!" % [
			clamped, loan_daily_interest_rate * 100.0
		]
	}


func repay_loan(amount: float) -> Dictionary:
	if loan_balance <= 0.0:
		return {"success": false, "message": "Bạn hiện không có khoản nợ nào."}
	var pay_amt: float = snappedf(minf(amount, loan_balance), 0.01)
	if pay_amt <= 0.0:
		return {"success": false, "message": "Số tiền trả phải lớn hơn 0."}
	if not try_spend_cash(pay_amt, "Trả nợ vay nóng"):
		return {"success": false, "message": "Không đủ tiền mặt để trả nợ."}

	loan_balance = maxf(0.0, snappedf(loan_balance - pay_amt, 0.01))
	EventBus.business_updated.emit()
	return {
		"success": true,
		"message": "Đã trả $%.2f tiền nợ. Dư nợ còn lại: $%.2f." % [pay_amt, loan_balance]
	}


func get_quality_upgrade_cost() -> float:
	return snappedf(90.0 + float(quality_rd_level) * 55.0, 5.0)


func upgrade_product_quality() -> Dictionary:
	if quality_rd_level >= 5:
		return {"success": false, "message": "Chất lượng kiểm định sản phẩm đã đạt cấp tối đa (Cấp 5)!"}

	var cost: float = get_quality_upgrade_cost()
	if not try_spend_cash(cost, "Nâng cấp chất lượng & đóng gói sản phẩm"):
		return {
			"success": false,
			"message": "Cần $%.0f tiền mặt để nâng cấp chất lượng sản phẩm." % cost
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
		status_label = "BÃO HÒA NẶNG! CTR đang tụt thảm hại"
		severity = "danger"
	elif over_days > 0.0 or ratio >= 0.85:
		status_label = "Đang bão hòa! Nên đổi Creative sớm"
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
		return {"success": false, "message": "Doanh nghiệp đã đạt cấp quy mô tối đa!"}

	var info: Dictionary = BUSINESS_TIERS[next_tier] as Dictionary
	var cost: float = float(info["upgrade_cost"])
	if not try_spend_cash(cost, "Nâng cấp lên %s" % str(info["name"])):
		return {
			"success": false,
			"message": "Cần $%.0f tiền mặt để nâng cấp lên %s." % [cost, str(info["name"])]
		}

	business_tier = next_tier
	_apply_tier_stats(next_tier)
	brand_reputation = minf(100.0, brand_reputation + 8.0)
	EventBus.business_updated.emit()
	return {
		"success": true,
		"message": "Chúc mừng! Đã nâng cấp lên %s (Chi phí thuê mới: $%.0f/ngày)." % [
			str(info["name"]), daily_rent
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
# MARKET VOLATILITY & COMPETITOR AI
# ==============================================================================

## Prepares daily market demand, CPM volatility, and competitor status at dawn.
func prepare_market_for_day(day_number: int) -> void:
	player_energy = max_player_energy
	today_freelance_income = 0.0

	# Weekly demand cycle: weekend (day % 7 == 6 or 0) gets slightly higher demand; Monday dips
	var day_of_week: int = ((day_number - 1) % 7) + 1
	var cycle_mod: float = 1.0
	if day_of_week == 1:
		cycle_mod = 0.88
	elif day_of_week == 6 or day_of_week == 7:
		cycle_mod = 1.14

	market_demand = snappedf(clampf(cycle_mod * _rng.randf_range(0.84, 1.18), 0.65, 1.40), 0.01)

	# Daily CPM Auction Volatility: ~16% chance of "Ad Spike / Cháy Ads", ~14% chance of cheap CPM
	var cpm_roll: float = _rng.randf()
	today_is_ad_spike = false
	if cpm_roll < 0.16:
		today_cpm_volatility = snappedf(_rng.randf_range(1.45, 1.95), 0.01)
		today_is_ad_spike = true
		today_market_headline = "Bão đấu thầu Ads! Giá CPM hôm nay tăng vọt do nhiều bên xả ngân sách."
		EventBus.market_event.emit("Cháy Quảng Cáo (CPM Tăng Vọt)", today_market_headline)
	elif cpm_roll < 0.30:
		today_cpm_volatility = snappedf(_rng.randf_range(0.72, 0.88), 0.01)
		today_market_headline = "Giá thầu Ads hôm nay khá mềm, cơ hội tốt để kéo traffic."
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

	# Tick competitor tactical modes
	if competitor_mode_days_left > 0:
		competitor_mode_days_left -= 1
		if competitor_mode_days_left == 0:
			competitor_mode = "normal"
			competitor_price = market_reference_price
			competitor_cpm_pressure = 1.0


func _update_competitor_ai(day_net_profit: float) -> void:
	if day_net_profit > 15.0:
		consecutive_profit_days += 1
		competitor_aggression = clampf(competitor_aggression + 0.18, 0.0, 1.0)
	elif day_net_profit < 0.0:
		consecutive_profit_days = 0
		competitor_aggression = clampf(competitor_aggression - 0.15, 0.0, 1.0)
	else:
		competitor_aggression = clampf(competitor_aggression - 0.05, 0.0, 1.0)

	# Trigger Competitor retaliation if player has a profit streak (>= 3 profitable days)
	if competitor_mode == "normal" and consecutive_profit_days >= 3:
		var retaliation_chance: float = clampf(0.35 + competitor_aggression * 0.45, 0.35, 0.85)
		if _rng.randf() < retaliation_chance:
			competitor_mode_days_left = _rng.randi_range(2, 4)
			if _rng.randf() < 0.55:
				# Price War!
				competitor_mode = "price_war"
				var undercut_factor: float = _rng.randf_range(0.74, 0.84)
				competitor_price = snappedf(minf(market_reference_price, selling_price) * undercut_factor, 0.5)
				competitor_cpm_pressure = 1.05
				EventBus.market_event.emit(
					"Đối Thủ Phá Giá (Price War)!",
					"Thấy bạn làm ăn có lãi, đối thủ đã hạ giá bán xuống $%.1f trong %d ngày tới!" % [
						competitor_price, competitor_mode_days_left
					]
				)
			else:
				# Ad Bidding War!
				competitor_mode = "ad_bidding_war"
				competitor_price = market_reference_price
				competitor_cpm_pressure = snappedf(_rng.randf_range(1.38, 1.72), 0.01)
				EventBus.market_event.emit(
					"Đối Thủ Đốt Tiền Chạy Ads!",
					"Đối thủ tăng đấu thầu quảng cáo đè kênh, làm CPM của bạn tăng +%.0f%%!" % [
						(competitor_cpm_pressure - 1.0) * 100.0
					]
				)


# ==============================================================================
# CORE 4-STAGE AD FUNNEL & END-OF-DAY P&L SIMULATION
# ==============================================================================

## Estimates live daytime visits and conversion/happiness probability directly
## from the 4-stage Ad Funnel so world Customer NPCs accurately mirror actual traffic.
func estimate_daily_traffic_preview() -> Dictionary:
	var channel: Dictionary = AD_CHANNELS.get(ad_channel, AD_CHANNELS["social_feed"]) as Dictionary
	var hr_mkt: Dictionary = HRManager.get_marketing_performance()
	var hr_ops: Dictionary = HRManager.get_operations_performance()

	var planned_spend: float = minf(daily_ad_budget, maxf(0.0, cash))
	var base_cpm: float = float(channel["base_cpm"])
	var channel_fatigue_limit: float = float(channel["fatigue_days"]) * float(hr_mkt["fatigue_resistance"])
	var projected_age: int = creative_age_days + (1 if planned_spend > 0.0 else 0)
	var over_fatigue_days: float = maxf(0.0, float(projected_age) - channel_fatigue_limit)

	var fatigue_cpm_penalty: float = 1.0 + minf(0.55, over_fatigue_days * 0.12)
	var effective_cpm: float = maxf(0.5, base_cpm * today_cpm_volatility * competitor_cpm_pressure * fatigue_cpm_penalty)
	var productive_spend: float = planned_spend * (1.0 - float(hr_mkt["ad_waste_ratio"]))
	var impressions: float = (productive_spend / effective_cpm) * 1000.0 if productive_spend > 0.0 else 0.0

	var fatigue_ctr_mult: float = 1.0
	if projected_age > 0:
		if over_fatigue_days <= 0.0:
			fatigue_ctr_mult = 1.0 - (float(projected_age) / maxf(1.0, channel_fatigue_limit)) * 0.14
		else:
			fatigue_ctr_mult = maxf(0.15, 0.86 * pow(0.66, over_fatigue_days))

	var base_ctr: float = float(channel["base_ctr"])
	var creative_factor: float = 0.45 + (creative_quality / 100.0) * 0.90
	var effective_ctr: float = clampf(
		base_ctr * creative_factor * float(hr_mkt["ctr_multiplier"]) * fatigue_ctr_mult * (0.75 + market_demand * 0.25),
		0.002,
		0.12
	)
	var model: Dictionary = get_current_model_info()
	var uses_inv: bool = bool(model["uses_inventory"])
	var is_staff_heavy: bool = bool(model["staff_heavy"])

	var ad_visits: float = impressions * effective_ctr
	var organic_visits: float = ((brand_reputation / 25.0) + float(business_tier - 1) * 4.0) * float(model["organic_mult"]) * market_demand
	var expected_visits: int = int(roundf(ad_visits + organic_visits))

	var eff_market_price: float = minf(market_reference_price, competitor_price)
	var price_ratio: float = selling_price / maxf(1.0, eff_market_price)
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
		BASE_CONVERSION_RATE * float(model["ad_cvr_mult"]) * price_conv_mult * quality_conv_mult * rep_conv_mult * float(channel["conv_modifier"]) * ops_conv_mult * (0.85 + market_demand * 0.15),
		0.003,
		0.24
	)

	var buy_and_happy_prob: float = 0.0
	if (not uses_inv) or inventory_units > 0:
		# Visual customer conversion/satisfaction reflects pricing fairness, quality, and stock availability
		var price_happy: float = clampf(1.15 - maxf(0.0, price_ratio - 0.95) * 1.65, 0.08, 0.95)
		var quality_happy: float = clampf(product_quality / 100.0, 0.20, 0.98)
		buy_and_happy_prob = clampf(price_happy * 0.50 + quality_happy * 0.30 + (effective_cvr / 0.10) * 0.20, 0.08, 0.92)

	return {
		"expected_visits": expected_visits,
		"expected_orders": int(roundf(float(expected_visits) * effective_cvr)),
		"effective_cvr": effective_cvr,
		"happy_purchase_prob": buy_and_happy_prob,
	}


## Estimates whether incoming daytime customers are mostly happy (used for live NPC spawning).
func estimate_customer_satisfaction_prob() -> float:
	var preview: Dictionary = estimate_daily_traffic_preview()
	return float(preview["happy_purchase_prob"])


## Runs full end-of-day simulation and returns the diagnostic Daily Report dictionary.
func simulate_end_of_day(day_number: int) -> Dictionary:
	var channel: Dictionary = AD_CHANNELS.get(ad_channel, AD_CHANNELS["social_feed"]) as Dictionary
	var hr_mkt: Dictionary = HRManager.get_marketing_performance()
	var hr_ops: Dictionary = HRManager.get_operations_performance()

	# --------------------------------------------------------------------------
	# STAGE 1: AD SPEND & IMPRESSIONS (with Daily CPM Volatility + Ad Waste)
	# --------------------------------------------------------------------------
	var available_for_ads: float = maxf(0.0, cash)
	var actual_ad_spend: float = snappedf(minf(daily_ad_budget, available_for_ads), 0.01)
	if actual_ad_spend > 0.0:
		cash = snappedf(cash - actual_ad_spend, 0.01)
		creative_age_days += 1

	var base_cpm: float = float(channel["base_cpm"])
	var channel_fatigue_limit: float = float(channel["fatigue_days"]) * float(hr_mkt["fatigue_resistance"])
	var over_fatigue_days: float = maxf(0.0, float(creative_age_days) - channel_fatigue_limit)

	# Ad Fatigue also slightly inflates CPM as platforms penalize stale ads
	var fatigue_cpm_penalty: float = 1.0 + minf(0.55, over_fatigue_days * 0.12)
	var effective_cpm: float = snappedf(
		base_cpm * today_cpm_volatility * competitor_cpm_pressure * fatigue_cpm_penalty, 0.01
	)

	var ad_waste_ratio: float = float(hr_mkt["ad_waste_ratio"])
	var wasted_ad_spend: float = snappedf(actual_ad_spend * ad_waste_ratio, 0.01)
	var productive_ad_spend: float = maxf(0.0, actual_ad_spend - wasted_ad_spend)

	var impressions: int = 0
	if productive_ad_spend > 0.0 and effective_cpm > 0.0:
		impressions = int(roundf((productive_ad_spend / effective_cpm) * 1000.0))

	# --------------------------------------------------------------------------
	# STAGE 2: AD FATIGUE & CTR -> VISITS
	# --------------------------------------------------------------------------
	var fatigue_ctr_mult: float = 1.0
	if creative_age_days > 0:
		if over_fatigue_days <= 0.0:
			# Gentle wear during fresh period (1.0 -> 0.86)
			var wear_ratio: float = float(creative_age_days) / maxf(1.0, channel_fatigue_limit)
			fatigue_ctr_mult = 1.0 - wear_ratio * 0.14
		else:
			# Steep exponential CTR crash after 3-5 days of same creative!
			fatigue_ctr_mult = maxf(0.15, 0.86 * pow(0.66, over_fatigue_days))

	var base_ctr: float = float(channel["base_ctr"])
	var creative_factor: float = 0.45 + (creative_quality / 100.0) * 0.90
	var mkt_ctr_mult: float = float(hr_mkt["ctr_multiplier"])
	var effective_ctr: float = clampf(
		base_ctr * creative_factor * mkt_ctr_mult * fatigue_ctr_mult * (0.75 + market_demand * 0.25),
		0.002,
		0.12
	)

	var model: Dictionary = get_current_model_info()
	var uses_inv: bool = bool(model["uses_inventory"])
	var is_staff_heavy: bool = bool(model["staff_heavy"])
	var agency_perf: Dictionary = HRManager.get_agency_delivery_performance() if is_staff_heavy else {}

	var ad_visits: int = int(roundf(float(impressions) * effective_ctr))
	# Organic traffic scales strongly for F&B/physical shops and with brand reputation
	var organic_base: float = ((brand_reputation / 25.0) + float(business_tier - 1) * 4.0) * float(model["organic_mult"])
	var organic_visits: int = int(roundf(organic_base * market_demand * _rng.randf_range(0.65, 1.3)))
	var total_visits: int = ad_visits + organic_visits

	# --------------------------------------------------------------------------
	# STAGE 3: CONVERSION RATE (PRICE vs MARKET/COMPETITOR, QUALITY, REPUTATION)
	# --------------------------------------------------------------------------
	var effective_market_price: float = minf(market_reference_price, competitor_price)
	var price_ratio: float = selling_price / maxf(1.0, effective_market_price)

	var price_conv_mult: float = 1.0
	if price_ratio <= 1.0:
		price_conv_mult = clampf(1.0 + (1.0 - price_ratio) * 1.8, 1.0, 1.65)
	else:
		price_conv_mult = clampf(pow(1.0 / price_ratio, 3.2), 0.08, 1.0)

	var quality_conv_mult: float = clampf(0.45 + (product_quality / 100.0) * 0.78, 0.45, 1.25)
	var reputation_conv_mult: float = clampf(0.55 + (brand_reputation / 100.0) * 0.90, 0.50, 1.45)
	var channel_conv_mod: float = float(channel["conv_modifier"])
	var ops_conv_mult: float = (
		float(agency_perf["cvr_multiplier"])
		if is_staff_heavy
		else clampf(1.0 + float(hr_ops["conversion_bonus"]), 0.72, 1.35)
	)

	var effective_cvr: float = clampf(
		BASE_CONVERSION_RATE
		* float(model["ad_cvr_mult"])
		* price_conv_mult
		* quality_conv_mult
		* reputation_conv_mult
		* channel_conv_mod
		* ops_conv_mult
		* (0.85 + market_demand * 0.15),
		0.003,
		0.24
	)

	var raw_orders: int = int(roundf(float(total_visits) * effective_cvr))
	var fulfilled_orders: int = mini(raw_orders, inventory_units) if uses_inv else raw_orders
	var lost_orders_stockout: int = maxi(0, raw_orders - fulfilled_orders)

	# --------------------------------------------------------------------------
	# STAGE 4: RETURN / CANCEL RATE (QUALITY, PACKING/PROJECT OVERLOAD, STAFF)
	# --------------------------------------------------------------------------
	var base_model_cap: int = maxi(2, int(roundf(float(base_fulfillment_capacity) * float(model["base_fulfillment_mult"]))))
	var staff_cap_bonus: int = (
		int(agency_perf["project_capacity_bonus"])
		if is_staff_heavy
		else int(hr_ops["fulfillment_capacity_bonus"])
	)
	var total_fulfillment_cap: int = base_model_cap + staff_cap_bonus
	var overload_orders: int = maxi(0, fulfilled_orders - total_fulfillment_cap)
	var overload_return_penalty: float = 0.0
	if overload_orders > 0 and fulfilled_orders > 0:
		overload_return_penalty = clampf((float(overload_orders) / float(fulfilled_orders)) * 0.35, 0.04, 0.30)

	var quality_return_penalty: float = 0.0
	if product_quality < 65.0:
		quality_return_penalty = (65.0 - product_quality) * 0.0055
	elif product_quality > 80.0:
		quality_return_penalty = -(product_quality - 80.0) * 0.0015

	var staff_return_delta: float = (
		float(agency_perf["cancel_rate_delta"])
		if is_staff_heavy
		else float(hr_ops["return_rate_delta"])
	)
	var raw_return_rate: float = (0.05 + quality_return_penalty + overload_return_penalty + staff_return_delta) * float(model["return_rate_mult"])
	var effective_return_rate: float = clampf(raw_return_rate, 0.015, 0.68)

	var returned_orders: int = int(roundf(float(fulfilled_orders) * effective_return_rate))
	var completed_orders: int = maxi(0, fulfilled_orders - returned_orders)

	# Inventory deduction & COGS only apply to physical inventory models (not Agency/Software)
	var gross_revenue: float = snappedf(float(completed_orders) * selling_price, 0.01)
	var cogs: float = 0.0
	var return_operating_loss: float = 0.0
	if uses_inv:
		inventory_units = maxi(0, inventory_units - completed_orders)
		cogs = snappedf(float(completed_orders) * inventory_avg_cost * float(model["cogs_mult"]), 0.01)
		return_operating_loss = snappedf(
			float(returned_orders) * (RETURN_SHIPPING_FEE + inventory_avg_cost * RETURN_DAMAGE_LOSS_RATIO), 0.01
		)
	else:
		# Agency/Software cancelled contracts incur SLA rework/refund penalty instead of shipping loss
		return_operating_loss = snappedf(float(returned_orders) * 18.0, 0.01)

	# Revenue enters cash; return shipping or SLA refund fees cost cash
	cash = snappedf(cash + gross_revenue - return_operating_loss, 0.01)

	# --------------------------------------------------------------------------
	# FIXED COSTS, HR PAYROLL, LOAN INTEREST & HUMAN INCIDENTS
	# --------------------------------------------------------------------------
	var eff_rent: float = get_effective_daily_rent()
	var eff_utilities: float = get_effective_daily_utilities()
	var payroll_due: float = HRManager.get_total_daily_payroll()
	var loan_interest: float = snappedf(loan_balance * loan_daily_interest_rate, 0.01)
	var fixed_overhead: float = snappedf(eff_rent + eff_utilities + loan_interest, 0.01)

	# Check if company cannot afford payroll before deducting -> triggers unpaid payroll morale crash
	var unpaid_payroll: bool = (payroll_due > 0.0 and (cash - fixed_overhead) < payroll_due)
	var hr_report: Dictionary = HRManager.process_end_of_day(
		gross_revenue, inventory_units if uses_inv else 0, inventory_avg_cost, unpaid_payroll
	)

	var cash_stolen: float = float(hr_report["cash_stolen"])
	var units_stolen: int = int(hr_report["units_stolen"]) if uses_inv else 0
	var stock_theft_value: float = snappedf(float(units_stolen) * inventory_avg_cost, 0.01)
	if uses_inv:
		inventory_units = maxi(0, inventory_units - units_stolen)

	# Deduct Fixed Costs, Payroll, and Embezzled Cash (can push cash negative -> bankruptcy warning!)
	cash = snappedf(cash - fixed_overhead - payroll_due - cash_stolen, 0.01)

	# --------------------------------------------------------------------------
	# BRAND REPUTATION UPDATE
	# --------------------------------------------------------------------------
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

	# --------------------------------------------------------------------------
	# NET PROFIT, BANKRUPTCY CHECK & COMPETITOR AI REACTION
	# --------------------------------------------------------------------------
	var total_operating_expenses: float = snappedf(
		actual_ad_spend + return_operating_loss + fixed_overhead + payroll_due + cash_stolen + stock_theft_value, 0.01
	)
	var net_profit: float = snappedf(gross_revenue - cogs - total_operating_expenses, 0.01)
	cumulative_net_profit = snappedf(cumulative_net_profit + net_profit, 0.01)

	# Cashflow bankruptcy tracking
	if cash < 0.0:
		consecutive_negative_cash_days += 1
		EventBus.bankruptcy_warning.emit(absf(cash), consecutive_negative_cash_days)
		if consecutive_negative_cash_days >= MAX_NEGATIVE_CASH_DAYS or cash <= HARD_BANKRUPTCY_DEBT:
			is_bankrupt = true
			EventBus.game_over.emit(
				"Vỡ nợ dòng tiền! Bạn đã âm tiền mặt ($%.2f) quá %d ngày và không còn khả năng chi trả." % [
					cash, consecutive_negative_cash_days
				]
			)
	else:
		consecutive_negative_cash_days = 0

	# Update Competitor AI based on today's profit performance
	_update_competitor_ai(net_profit)

	# Emit representative customer sentiment signals for visual world feedback
	if fulfilled_orders > 0:
		var happy_ratio: float = clampf(1.0 - effective_return_rate * 2.0, 0.1, 0.95)
		EventBus.customer_spawned.emit(_rng.randf() < happy_ratio)

	# Build diagnostic hints so the player can diagnose the business from the Daily Report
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
		# 4-Stage Ad Funnel
		"ad_channel": ad_channel,
		"ad_channel_name": str(channel["name"]),
		"creative_name": creative_name,
		"creative_age_days": creative_age_days,
		"ad_spend": actual_ad_spend,
		"wasted_ad_spend": wasted_ad_spend,
		"effective_cpm": effective_cpm,
		"impressions": impressions,
		"fatigue_ctr_mult": snappedf(fatigue_ctr_mult, 0.01),
		"effective_ctr": snappedf(effective_ctr * 100.0, 0.01), # Percentage (e.g. 2.45%)
		"ad_visits": ad_visits,
		"organic_visits": organic_visits,
		"total_visits": total_visits,
		"effective_cvr": snappedf(effective_cvr * 100.0, 0.01), # Percentage (e.g. 4.20%)
		"raw_orders": raw_orders,
		"fulfilled_orders": fulfilled_orders,
		"lost_orders_stockout": lost_orders_stockout,
		"overload_orders": overload_orders,
		"return_rate": snappedf(effective_return_rate * 100.0, 0.1), # Percentage
		"returned_orders": returned_orders,
		"completed_orders": completed_orders,
		# P&L & Cashflow
		"gross_revenue": gross_revenue,
		"freelance_income": today_freelance_income,
		"cogs": cogs,
		"return_operating_loss": return_operating_loss,
		"daily_rent": eff_rent,
		"daily_utilities": eff_utilities,
		"payroll_cost": payroll_due,
		"loan_interest": loan_interest,
		"cash_stolen": cash_stolen,
		"units_stolen": units_stolen,
		"stock_theft_value": stock_theft_value,
		"net_profit": net_profit,
		# Balance Sheet Snapshot
		"ending_cash": cash,
		"inventory_units": inventory_units,
		"inventory_value": get_inventory_value(),
		"loan_balance": loan_balance,
		"net_worth": get_net_worth(),
		"brand_reputation": brand_reputation,
		"reputation_change": snappedf(rep_change, 0.1),
		# HR & Diagnostics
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
		hints.append("Bão hòa Ads (Ad Fatigue): Mẫu quảng cáo đã cũ (%d ngày), CTR tụt còn %.0f%%! Hãy đổi Creative hoặc đổi kênh." % [
			creative_age_days, fatigue_ctr_mult * 100.0
		])
	if ad_spend > 0.0 and effective_cpm > base_cpm * 1.35:
		hints.append("Cháy Ads: CPM hôm nay là $%.2f (cao hơn chuẩn $%.2f). Cân nhắc giảm ngân sách hoặc chuyển kênh." % [
			effective_cpm, base_cpm
		])
	if wasted_ad_spend >= 5.0:
		hints.append("Đốt ngân sách: ~$%.0f tiền Ads bị lãng phí do nhân sự Marketing yếu sáng tạo hoặc tụt tinh thần." % wasted_ad_spend)
	if price_ratio > 1.18:
		hints.append("Giá bán quá cao ($%.1f so với thị trường/đối thủ $%.1f) khiến tỷ lệ chốt đơn giảm mạnh." % [
			selling_price, minf(market_reference_price, competitor_price)
		])
	if lost_stockout > 0:
		hints.append("Cháy kho: Mất %d đơn hàng vì hết tồn kho! Hãy nhập thêm hàng." % lost_stockout)
	if overload_orders > 0:
		if not is_inventory_used():
			hints.append("Quá tải dự án: %d hợp đồng bị trễ hạn do thiếu nhân sự chuyên môn! Hãy tuyển thêm nhân sự." % overload_orders)
		else:
			hints.append("Quá tải đóng gói: %d đơn bị giao chậm gây tăng hoàn hàng. Cần thuê thêm nhân sự Bán hàng/Kho." % overload_orders)
	if return_rate >= 0.16:
		if not is_inventory_used():
			hints.append("Tỷ lệ hủy hợp đồng/hoàn tiền cao (%.1f%%)! Nâng cấp kỹ năng & tinh thần nhân sự Agency." % (return_rate * 100.0))
		else:
			hints.append("Tỷ lệ hoàn/bom hàng cao (%.1f%%)! Kiểm tra lại chất lượng nguồn hàng hoặc nhân sự đóng gói." % (return_rate * 100.0))
	if cash_stolen > 0.0 or units_stolen > 0:
		hints.append("Thất thoát nội bộ bất thường! Nên chạy Kiểm kê kho & sổ sách trong mục Nhân sự.")
	if cash < get_fixed_daily_burn_rate():
		hints.append("Cảnh báo dòng tiền: Tiền mặt ($%.0f) không đủ trả 1 ngày chi phí cố định ($%.0f). Hãy làm thêm hoặc thanh lý kho!" % [
			cash, get_fixed_daily_burn_rate()
		])

	if hints.is_empty():
		hints.append("Các chỉ số vận hành hôm nay tương đối ổn định. Tiếp tục theo dõi phản ứng đối thủ!")
	return hints


# ==============================================================================
# SERIALIZATION (SAVE / LOAD)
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
		"inventory_units": inventory_units,
		"inventory_avg_cost": inventory_avg_cost,
		"product_quality": product_quality,
		"quality_rd_level": quality_rd_level,
		"selling_price": selling_price,
		"brand_reputation": brand_reputation,
		"player_energy": player_energy,
		"today_freelance_income": today_freelance_income,
		"daily_ad_budget": daily_ad_budget,
		"ad_channel": ad_channel,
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
		"last_daily_report": last_daily_report,
	}


func deserialize(data: Dictionary) -> void:
	cash = float(data.get("cash", STARTING_CASH))
	loan_balance = float(data.get("loan_balance", 0.0))
	loan_daily_interest_rate = float(data.get("loan_daily_interest_rate", 0.06))
	consecutive_negative_cash_days = int(data.get("consecutive_negative_cash_days", 0))
	is_bankrupt = bool(data.get("is_bankrupt", false))

	business_name = str(data.get("business_name", "Shop Phụ Kiện Mini"))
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
	_apply_tier_stats(business_tier)

	inventory_units = int(data.get("inventory_units", 15))
	inventory_avg_cost = float(data.get("inventory_avg_cost", 12.0))
	product_quality = float(data.get("product_quality", 70.0))
	quality_rd_level = clampi(int(data.get("quality_rd_level", 0)), 0, 5)
	selling_price = float(data.get("selling_price", 28.0))
	brand_reputation = float(data.get("brand_reputation", 50.0))
	player_energy = float(data.get("player_energy", max_player_energy))
	today_freelance_income = float(data.get("today_freelance_income", 0.0))

	daily_ad_budget = float(data.get("daily_ad_budget", 30.0))
	ad_channel = str(data.get("ad_channel", "social_feed"))
	creative_name = str(data.get("creative_name", "Ảnh sản phẩm cơ bản #1"))
	creative_quality = float(data.get("creative_quality", 58.0))
	creative_age_days = int(data.get("creative_age_days", 0))
	_creative_counter = int(data.get("creative_counter", 1))

	market_reference_price = float(data.get("market_reference_price", 28.0))
	market_demand = float(data.get("market_demand", 1.0))
	today_cpm_volatility = float(data.get("today_cpm_volatility", 1.0))
	today_is_ad_spike = bool(data.get("today_is_ad_spike", false))
	today_market_headline = str(data.get("today_market_headline", "Thị trường ổn định."))

	competitor_price = float(data.get("competitor_price", 28.0))
	competitor_aggression = float(data.get("competitor_aggression", 0.0))
	competitor_mode = str(data.get("competitor_mode", "normal"))
	competitor_mode_days_left = int(data.get("competitor_mode_days_left", 0))
	competitor_cpm_pressure = float(data.get("competitor_cpm_pressure", 1.0))
	consecutive_profit_days = int(data.get("consecutive_profit_days", 0))
	cumulative_net_profit = float(data.get("cumulative_net_profit", 0.0))

	var last_rep: Variant = data.get("last_daily_report", {})
	last_daily_report = (last_rep as Dictionary) if (last_rep is Dictionary) else {}

	EventBus.cash_changed.emit(cash)
	EventBus.business_updated.emit()
