extends Node
## Human Resources simulation system.
## Manages candidate recruitment, active staff (Marketing & Sales/Warehouse),
## hidden Honesty stat, morale dynamics, shrinkage/embezzlement, and resignations.

const ROLE_MARKETING: String = "marketing"
const ROLE_SALES_WAREHOUSE: String = "sales_warehouse"

const WORKLOAD_LIGHT: int = 0
const WORKLOAD_NORMAL: int = 1
const WORKLOAD_CRUNCH: int = 2

const AUDIT_COST: float = 1000000.0
const RECRUIT_REFRESH_COST: float = 350000.0
const BONUS_COST: float = 150000.0
const TRAIN_COST: float = 800000.0

## Danh mục nhiệm vụ có thể giao cho từng nhân viên
const TASKS: Dictionary = {
	"none": {
		"name": "Chưa giao việc",
		"pref_role": "",
		"desc": "Đang ngồi rảnh rỗi, chưa đóng góp năng suất.",
	},
	"pack_orders": {
		"name": "Đóng gói & Xử lý đơn",
		"pref_role": ROLE_SALES_WAREHOUSE,
		"desc": "Tăng công suất đóng gói và giảm tỷ lệ hoàn đơn.",
	},
	"auto_pickup": {
		"name": "Chạy Chợ lấy hàng (0đ ship)",
		"pref_role": ROLE_SALES_WAREHOUSE,
		"desc": "Tự động đi Chợ Đầu Mối ôm hàng tự lấy về kho thay chủ.",
	},
	"optimize_ads": {
		"name": "Tối ưu Quảng cáo 3 kênh",
		"pref_role": ROLE_MARKETING,
		"desc": "Tăng tỷ lệ bấm (CTR) và chống cháy ngân sách quảng cáo.",
	},
	"create_content": {
		"name": "Làm mẫu Quảng cáo mới",
		"pref_role": ROLE_MARKETING,
		"desc": "Tự động đổi mẫu quảng cáo mới miễn phí khi bị bão hòa.",
	},
	"market_radar": {
		"name": "Nghiên cứu Thị trường",
		"pref_role": ROLE_MARKETING,
		"desc": "Tự động mở khóa Radar Thị Trường miễn phí (tiết kiệm 200k/ngày).",
	},
	"cs_sales": {
		"name": "Tư vấn & Chốt đơn (CSKH)",
		"pref_role": ROLE_SALES_WAREHOUSE,
		"desc": "Tăng tỷ lệ chốt đơn và tăng Uy tín thương hiệu.",
	},
	"livestream": {
		"name": "Livestream xả hàng",
		"pref_role": ROLE_MARKETING,
		"desc": "Đẩy mạnh tốc độ ra đơn (+30% chốt đơn), tốn thêm tinh thần.",
	},
}

const FIRST_NAMES: Array[String] = [
	"Minh", "Linh", "Huy", "Trang", "Tuấn", "Ngọc", "Khánh", "Vy",
	"Đức", "Thảo", "Nam", "Hà", "Long", "Mai", "Quân", "Nhi",
	"Hùng", "Phương", "Tài", "Lan"
]

const LAST_NAMES: Array[String] = [
	"Nguyễn", "Trần", "Lê", "Phạm", "Hoàng", "Vũ", "Đặng", "Bùi", "Đỗ", "Hồ"
]

const TRAITS: Array[String] = [
	"Cầu tiến", "Thực dụng", "Ưa sáng tạo", "Nhanh nhẹn", "Ít nói", "Tỉ mỉ", "Tham vọng"
]


class Employee:
	var id: String = ""
	var emp_name: String = ""
	var role: String = ROLE_MARKETING
	var skill: float = 50.0             # 0..100: Execution competence
	var creativity: float = 50.0        # 0..100: Crucial for Marketing CTR & Fatigue
	var morale: float = 75.0            # 0..100: Drops on low pay/crunch; low morale -> sloppy/quit
	var honesty: float = 75.0           # 0..100: HIDDEN stat; low honesty -> cash/stock shrinkage
	var daily_salary: float = 850000.0      # Lương ngày thực trả (VNĐ)
	var market_fair_salary: float = 850000.0
	var workload: int = WORKLOAD_NORMAL
	var assigned_task: String = "none"
	var days_employed: int = 0
	var low_morale_streak: int = 0
	var honesty_revealed: bool = false
	var suspicion_score: float = 0.0
	var trait_label: String = "Bình thường"

	func get_role_display_name() -> String:
		if role == ROLE_MARKETING:
			return "Tiếp thị & Quảng cáo"
		return "Bán hàng & Kho"

	## Trả về thông tin hiển thị an toàn, ẩn chỉ số Trung thực cho đến khi kiểm kê.
	func get_public_info() -> Dictionary:
		return {
			"id": id,
			"name": emp_name,
			"role": role,
			"role_display": get_role_display_name(),
			"skill": roundf(skill),
			"creativity": roundf(creativity),
			"morale": roundf(morale),
			"honesty": roundf(honesty) if honesty_revealed else -1.0,
			"honesty_text": ("%d/100" % int(roundf(honesty))) if honesty_revealed else "?? (Cần kiểm kê)",
			"honesty_revealed": honesty_revealed,
			"daily_salary": snappedf(daily_salary, 1000.0),
			"market_fair_salary": snappedf(market_fair_salary, 1000.0),
			"workload": workload,
			"assigned_task": assigned_task,
			"days_employed": days_employed,
			"suspicion_score": roundf(suspicion_score),
			"trait": trait_label,
		}

	func to_dict() -> Dictionary:
		return {
			"id": id,
			"emp_name": emp_name,
			"role": role,
			"skill": skill,
			"creativity": creativity,
			"morale": morale,
			"honesty": honesty,
			"daily_salary": daily_salary,
			"market_fair_salary": market_fair_salary,
			"workload": workload,
			"assigned_task": assigned_task,
			"days_employed": days_employed,
			"low_morale_streak": low_morale_streak,
			"honesty_revealed": honesty_revealed,
			"suspicion_score": suspicion_score,
			"trait_label": trait_label,
		}

	static func from_dict(d: Dictionary) -> Employee:
		var emp: Employee = Employee.new()
		emp.id = str(d.get("id", ""))
		emp.emp_name = str(d.get("emp_name", "Nhân viên"))
		emp.role = str(d.get("role", ROLE_MARKETING))
		emp.skill = float(d.get("skill", 50.0))
		emp.creativity = float(d.get("creativity", 50.0))
		emp.morale = float(d.get("morale", 70.0))
		emp.honesty = float(d.get("honesty", 70.0))
		emp.daily_salary = float(d.get("daily_salary", 850000.0))
		emp.market_fair_salary = float(d.get("market_fair_salary", 850000.0))
		emp.workload = int(d.get("workload", WORKLOAD_NORMAL))
		emp.assigned_task = str(d.get("assigned_task", "none"))
		if not TASKS.has(emp.assigned_task):
			emp.assigned_task = "none"
		emp.days_employed = int(d.get("days_employed", 0))
		emp.low_morale_streak = int(d.get("low_morale_streak", 0))
		emp.honesty_revealed = bool(d.get("honesty_revealed", false))
		emp.suspicion_score = float(d.get("suspicion_score", 0.0))
		emp.trait_label = str(d.get("trait_label", "Bình thường"))
		return emp


var employees: Array[Employee] = []
var candidates: Array[Employee] = []
var _next_id_counter: int = 1
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	refresh_candidates(4, false)


func reset_state() -> void:
	employees.clear()
	candidates.clear()
	_next_id_counter = 1
	refresh_candidates(4, false)
	EventBus.hr_updated.emit()


# ==============================================================================
# RECRUITMENT & STAFF MANAGEMENT
# ==============================================================================

func refresh_candidates(count: int = 4, charge_fee: bool = false) -> Dictionary:
	if charge_fee:
		if not EconomyEngine.try_spend_cash(RECRUIT_REFRESH_COST, "Đăng tin tuyển dụng"):
			return {
				"success": false,
				"message": "Không đủ %s tiền mặt để đăng tin tuyển dụng." % EconomyEngine.format_vnd(RECRUIT_REFRESH_COST)
			}

	candidates.clear()
	for i: int in range(maxi(1, count)):
		var role: String = ROLE_MARKETING if (i % 2 == 0) else ROLE_SALES_WAREHOUSE
		candidates.append(_generate_candidate(role))

	EventBus.hr_updated.emit()
	return {
		"success": true,
		"message": "Đã cập nhật %d hồ sơ ứng viên mới." % candidates.size()
	}


func hire_candidate(candidate_id: String, max_capacity: int = -1) -> Dictionary:
	var capacity: int = max_capacity if max_capacity > 0 else EconomyEngine.max_employees
	if employees.size() >= capacity:
		return {
			"success": false,
			"message": "Văn phòng đã đạt giới hạn %d nhân sự. Hãy nâng cấp mặt bằng trước." % capacity
		}

	var found_idx: int = -1
	for i: int in range(candidates.size()):
		if candidates[i].id == candidate_id:
			found_idx = i
			break

	if found_idx == -1:
		return {"success": false, "message": "Không tìm thấy ứng viên này."}

	var applicant: Employee = candidates[found_idx]
	var signing_fee: float = snappedf(applicant.daily_salary * 0.5, 10000.0)
	if not EconomyEngine.try_spend_cash(signing_fee, "Chi phí nhận việc của %s" % applicant.emp_name):
		return {
			"success": false,
			"message": "Cần ít nhất %s tiền mặt làm phí đào tạo/nhận việc." % EconomyEngine.format_vnd(signing_fee)
		}

	candidates.remove_at(found_idx)
	applicant.days_employed = 0
	applicant.morale = clampf(applicant.morale, 65.0, 90.0)
	employees.append(applicant)

	EventBus.hr_updated.emit()
	EventBus.business_updated.emit()
	return {
		"success": true,
		"message": "Đã tuyển %s (%s) với lương %s/ngày." % [
			applicant.emp_name, applicant.get_role_display_name(), EconomyEngine.format_vnd(applicant.daily_salary)
		],
		"employee": applicant.get_public_info()
	}


func fire_employee(employee_id: String) -> Dictionary:
	for i: int in range(employees.size()):
		if employees[i].id == employee_id:
			var emp: Employee = employees[i]
			employees.remove_at(i)
			# Sudden firing slightly shakes remaining team morale unless employee was exposed dishonest
			if not (emp.honesty_revealed and emp.honesty < 50.0):
				for peer: Employee in employees:
					peer.morale = clampf(peer.morale - 4.0, 0.0, 100.0)
			EventBus.hr_updated.emit()
			EventBus.business_updated.emit()
			return {
				"success": true,
				"message": "Đã sa thải %s (%s)." % [emp.emp_name, emp.get_role_display_name()]
			}
	return {"success": false, "message": "Không tìm thấy nhân viên."}


func adjust_salary(employee_id: String, new_salary: float) -> Dictionary:
	var emp: Employee = find_employee(employee_id)
	if emp == null:
		return {"success": false, "message": "Không tìm thấy nhân viên."}

	var clamped_salary: float = maxf(250000.0, snappedf(new_salary, 10000.0))
	var old_salary: float = emp.daily_salary
	emp.daily_salary = clamped_salary

	if clamped_salary > old_salary:
		var pct_raise: float = (clamped_salary - old_salary) / maxf(1000.0, old_salary)
		emp.morale = clampf(emp.morale + minf(18.0, pct_raise * 45.0), 0.0, 100.0)
	elif clamped_salary < old_salary:
		var pct_cut: float = (old_salary - clamped_salary) / maxf(1000.0, old_salary)
		emp.morale = clampf(emp.morale - minf(30.0, pct_cut * 80.0), 0.0, 100.0)

	EventBus.hr_updated.emit()
	return {
		"success": true,
		"message": "Đã đổi lương của %s thành %s/ngày." % [emp.emp_name, EconomyEngine.format_vnd(clamped_salary)]
	}


func set_workload(employee_id: String, workload_level: int) -> Dictionary:
	var emp: Employee = find_employee(employee_id)
	if emp == null:
		return {"success": false, "message": "Không tìm thấy nhân viên."}

	emp.workload = clampi(workload_level, WORKLOAD_LIGHT, WORKLOAD_CRUNCH)
	EventBus.hr_updated.emit()
	return {"success": true, "message": "Đã cập nhật cường độ làm việc của %s." % emp.emp_name}


func give_bonus(employee_id: String, amount: float) -> Dictionary:
	var emp: Employee = find_employee(employee_id)
	if emp == null:
		return {"success": false, "message": "Không tìm thấy nhân viên."}
	if amount <= 0.0:
		return {"success": false, "message": "Số tiền thưởng phải lớn hơn 0."}

	if not EconomyEngine.try_spend_cash(amount, "Thưởng nóng cho %s" % emp.emp_name):
		return {"success": false, "message": "Không đủ tiền mặt để thưởng nóng."}

	var boost: float = clampf((amount / maxf(350000.0, emp.daily_salary)) * 18.0, 3.0, 30.0)
	emp.morale = clampf(emp.morale + boost, 0.0, 100.0)
	EventBus.hr_updated.emit()
	return {
		"success": true,
		"message": "Đã thưởng %s cho %s (+%.0f tinh thần)." % [
			EconomyEngine.format_vnd(amount), emp.emp_name, boost
		]
	}


## Kiểm kê kho & sổ sách có phí để phanh phui chỉ số Trung thực ẩn.
func run_inventory_audit() -> Dictionary:
	if employees.is_empty():
		return {"success": false, "message": "Bạn chưa có nhân viên nào để kiểm kê."}

	if not EconomyEngine.try_spend_cash(AUDIT_COST, "Kiểm kê kho & sổ sách nội bộ"):
		return {
			"success": false,
			"message": "Cần %s tiền mặt để thuê kiểm kê sổ sách." % EconomyEngine.format_vnd(AUDIT_COST)
		}

	var flagged: Array[String] = []
	for emp: Employee in employees:
		emp.honesty_revealed = true
		if emp.honesty < 50.0:
			flagged.append("%s (%s - Trung thực: %d/100)" % [
				emp.emp_name, emp.get_role_display_name(), int(roundf(emp.honesty))
			])

	EventBus.hr_updated.emit()
	if flagged.is_empty():
		return {
			"success": true,
			"flagged": flagged,
			"message": "Kiểm kê hoàn tất: Đã mở khóa chỉ số Trung thực. Không phát hiện nhân sự gian lận rõ rệt."
		}

	var alert_msg: String = "Kiểm kê phát hiện rủi ro thất thoát từ: %s" % ", ".join(PackedStringArray(flagged))
	EventBus.employee_incident.emit(alert_msg)
	return {
		"success": true,
		"flagged": flagged,
		"message": alert_msg
	}


# ==============================================================================
# SIMULATION EFFECTS EXPOSED TO ECONOMY ENGINE
# ==============================================================================

func get_employee_count() -> int:
	return employees.size()


func get_total_daily_payroll() -> float:
	var total: float = 0.0
	for emp: Employee in employees:
		total += emp.daily_salary
	return snappedf(total, 0.01)


func find_employee(employee_id: String) -> Employee:
	for emp: Employee in employees:
		if emp.id == employee_id:
			return emp
	return null


func get_employees_public_list() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for emp: Employee in employees:
		result.append(emp.get_public_info())
	return result


func get_candidates_public_list() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for cand: Employee in candidates:
		result.append(cand.get_public_info())
	return result


## Computes how Marketing staff affect Ad Funnel CTR, Fatigue, and Ad Waste.
## Weak Creativity or low Morale actively BURNS ad budget without bringing visitors.
func get_marketing_performance() -> Dictionary:
	var marketers: Array[Employee] = []
	for emp: Employee in employees:
		if emp.role == ROLE_MARKETING:
			marketers.append(emp)

	if marketers.is_empty():
		# Solo founder runs basic ads manually: neutral multiplier, no waste
		return {
			"has_marketing_staff": false,
			"staff_count": 0,
			"ctr_multiplier": 1.0,
			"fatigue_resistance": 1.0,
			"ad_waste_ratio": 0.0,
			"creative_quality_bonus": 0.0,
		}

	var total_creativity: float = 0.0
	var total_skill: float = 0.0
	var total_morale: float = 0.0
	var crunch_penalty: float = 0.0

	for m: Employee in marketers:
		total_creativity += m.creativity
		total_skill += m.skill
		total_morale += m.morale
		if m.workload == WORKLOAD_CRUNCH and m.morale < 50.0:
			crunch_penalty += 0.08

	var count_f: float = float(marketers.size())
	var avg_creativity: float = total_creativity / count_f
	var avg_skill: float = total_skill / count_f
	var avg_morale: float = total_morale / count_f

	# Effective performance index (0.0 .. 1.0+)
	var morale_factor: float = clampf(0.35 + (avg_morale / 100.0) * 0.80, 0.35, 1.15)
	var raw_power: float = ((avg_creativity * 0.65 + avg_skill * 0.35) / 100.0) * morale_factor
	# Extra marketers provide diminishing returns
	var team_scale: float = 1.0 + minf(0.25, float(marketers.size() - 1) * 0.12)

	# Below 0.50 power -> actively hurts CTR (< 1.0); above -> boosts CTR up to 1.65x
	var ctr_mult: float = clampf((0.45 + raw_power * 1.10) * team_scale - crunch_penalty, 0.45, 1.65)
	var fatigue_res: float = clampf(0.70 + (avg_creativity / 100.0) * 0.65 * morale_factor, 0.65, 1.50)

	# Weak creativity (<45) or poor morale (<45) burns ad budget via bad targeting/setup
	var ad_waste: float = 0.0
	if avg_creativity < 45.0:
		ad_waste += (45.0 - avg_creativity) / 150.0
	if avg_morale < 45.0:
		ad_waste += (45.0 - avg_morale) / 140.0
	ad_waste = clampf(ad_waste, 0.0, 0.40)

	var creative_bonus: float = clampf((avg_creativity - 45.0) * 0.45 * morale_factor, -10.0, 22.0)

	return {
		"has_marketing_staff": true,
		"staff_count": marketers.size(),
		"ctr_multiplier": snappedf(ctr_mult, 0.01),
		"fatigue_resistance": snappedf(fatigue_res, 0.01),
		"ad_waste_ratio": snappedf(ad_waste, 0.01),
		"creative_quality_bonus": snappedf(creative_bonus, 0.1),
	}


## Computes how Sales / Warehouse staff affect Conversion, Packing Capacity, Returns & Reputation.
func get_operations_performance() -> Dictionary:
	var ops_staff: Array[Employee] = []
	var livestream_bonus: float = 0.0
	var bought_desks: int = EconomyEngine.employee_workstations if EconomyEngine != null else 0
	for idx: int in range(employees.size()):
		if idx >= bought_desks:
			continue # Không có bàn laptop -> đi lượn/ngủ trên giường, 0% năng suất!
		var emp: Employee = employees[idx]
		if emp.assigned_task == "none":
			continue # Chưa giao việc -> ngồi chơi, 0% năng suất!
		if emp.assigned_task == "livestream":
			livestream_bonus += 0.30
		if emp.role == ROLE_SALES_WAREHOUSE or emp.assigned_task in ["pack_orders", "cs_sales", "auto_pickup"]:
			ops_staff.append(emp)

	if ops_staff.is_empty():
		return {
			"has_ops_staff": false,
			"staff_count": 0,
			"conversion_bonus": livestream_bonus,
			"return_rate_delta": 0.0,
			"fulfillment_capacity_bonus": 0,
			"reputation_delta": 0.0,
		}

	var total_skill: float = 0.0
	var total_morale: float = 0.0
	var capacity_bonus: int = 0
	var sloppy_penalty: float = 0.0

	for emp: Employee in ops_staff:
		total_skill += emp.skill
		total_morale += emp.morale
		var workload_mult: float = 1.0
		if emp.workload == WORKLOAD_LIGHT:
			workload_mult = 0.80
		elif emp.workload == WORKLOAD_CRUNCH:
			workload_mult = 1.25
		var emp_cap: int = int(roundf((10.0 + (emp.skill / 100.0) * 20.0) * clampf(emp.morale / 75.0, 0.4, 1.15) * workload_mult))
		capacity_bonus += maxi(4, emp_cap)
		if emp.morale < 35.0:
			sloppy_penalty += (35.0 - emp.morale) / 100.0

	var count_f: float = float(ops_staff.size())
	var avg_skill: float = total_skill / count_f
	var avg_morale: float = total_morale / count_f

	# Good sales staff improve conversion up to +0.25 multiplier; bitter staff scare customers away
	var conv_bonus: float = clampf(((avg_skill - 45.0) * 0.004) + ((avg_morale - 50.0) * 0.003), -0.22, 0.28) + livestream_bonus

	# Low skill or low morale causes packing mistakes -> higher return/cancel rate
	var return_delta: float = 0.0
	if avg_skill < 50.0:
		return_delta += (50.0 - avg_skill) * 0.0018
	if avg_morale < 45.0:
		return_delta += (45.0 - avg_morale) * 0.0025
	else:
		# High skill + good morale actively lowers shipping/packing mistakes
		return_delta -= clampf((avg_skill - 60.0) * 0.0008, 0.0, 0.025)

	var rep_delta: float = -sloppy_penalty * 4.5
	if avg_morale >= 75.0 and avg_skill >= 65.0:
		rep_delta += 0.6

	return {
		"has_ops_staff": true,
		"staff_count": ops_staff.size(),
		"conversion_bonus": snappedf(conv_bonus, 0.005),
		"return_rate_delta": snappedf(return_delta, 0.005),
		"fulfillment_capacity_bonus": capacity_bonus,
		"reputation_delta": snappedf(rep_delta, 0.1),
	}


## Computes team-wide project delivery strength for Service Agency / Software business model.
func get_agency_delivery_performance() -> Dictionary:
	if employees.is_empty():
		return {
			"staff_count": 0,
			"avg_skill": 50.0,
			"avg_morale": 75.0,
			"project_capacity_bonus": 0,
			"cvr_multiplier": 0.85,
			"cancel_rate_delta": 0.04,
		}

	var sum_skill: float = 0.0
	var sum_creativity: float = 0.0
	var sum_morale: float = 0.0
	var cap_bonus: int = 0
	for emp: Employee in employees:
		sum_skill += emp.skill
		sum_creativity += emp.creativity
		sum_morale += emp.morale
		var eff: float = clampf((emp.skill * 0.65 + emp.creativity * 0.35) / 100.0, 0.25, 1.0)
		var morale_m: float = clampf(emp.morale / 70.0, 0.35, 1.2)
		cap_bonus += maxi(1, int(roundf(3.0 * eff * morale_m)))

	var n: float = float(employees.size())
	var avg_skill: float = sum_skill / n
	var avg_creativity: float = sum_creativity / n
	var avg_morale: float = sum_morale / n

	var talent_score: float = (avg_skill * 0.6 + avg_creativity * 0.4) / 100.0
	var morale_factor: float = clampf(0.45 + (avg_morale / 100.0) * 0.70, 0.45, 1.15)
	var cvr_mult: float = clampf((0.65 + talent_score * 0.95) * morale_factor, 0.45, 1.65)

	var cancel_delta: float = 0.0
	if avg_skill < 55.0:
		cancel_delta += (55.0 - avg_skill) * 0.005
	if avg_morale < 50.0:
		cancel_delta += (50.0 - avg_morale) * 0.006
	elif avg_skill >= 72.0 and avg_morale >= 70.0:
		cancel_delta -= 0.03

	return {
		"staff_count": employees.size(),
		"avg_skill": roundf(avg_skill),
		"avg_morale": roundf(avg_morale),
		"project_capacity_bonus": cap_bonus,
		"cvr_multiplier": snappedf(cvr_mult, 0.01),
		"cancel_rate_delta": snappedf(cancel_delta, 0.005),
	}


## Runs end-of-day human factor simulation: morale updates, embezzlement/theft, sloppy work, and resignations.
func process_end_of_day(
	daily_revenue: float,
	current_inventory: int,
	unit_cost: float,
	unpaid_payroll: bool
) -> Dictionary:
	var payroll_total: float = get_total_daily_payroll()
	var total_cash_stolen: float = 0.0
	var total_units_stolen: int = 0
	var reputation_penalty: float = 0.0
	var employees_quit: Array[String] = []
	var incidents: Array[String] = []
	var remaining_inventory: int = current_inventory

	var to_remove: Array[Employee] = []

	for emp: Employee in employees:
		emp.days_employed += 1

		# 1. Morale shift from pay fairness, workload, and payroll solvency
		var morale_delta: float = 0.0
		var pay_ratio: float = emp.daily_salary / maxf(1.0, emp.market_fair_salary)
		if pay_ratio < 0.85:
			morale_delta -= (0.85 - pay_ratio) * 30.0
		elif pay_ratio > 1.15:
			morale_delta += minf(6.0, (pay_ratio - 1.15) * 18.0)

		match emp.workload:
			WORKLOAD_LIGHT:
				morale_delta += 3.5
			WORKLOAD_NORMAL:
				morale_delta -= 0.5
			WORKLOAD_CRUNCH:
				morale_delta -= 8.5

		if unpaid_payroll:
			morale_delta -= 28.0

		emp.morale = clampf(emp.morale + morale_delta, 0.0, 100.0)

		# Small natural skill growth when working with decent morale
		if emp.morale >= 50.0:
			emp.skill = minf(100.0, emp.skill + 0.35)

		# 2. Dishonesty / Shrinkage check (Cashier & Warehouse staff with low Honesty)
		if emp.role == ROLE_SALES_WAREHOUSE and emp.honesty < 55.0:
			var theft_chance: float = clampf((55.0 - emp.honesty) / 70.0, 0.08, 0.72)
			if emp.morale < 45.0:
				theft_chance = minf(0.85, theft_chance + 0.15)

			if _rng.randf() < theft_chance:
				var skim_cash: bool = (daily_revenue >= 1000000.0 and (_rng.randf() < 0.55 or remaining_inventory <= 2))
				if skim_cash:
					var stolen_amt: float = snappedf(
						clampf(daily_revenue * _rng.randf_range(0.06, 0.16), 200000.0, 1600000.0), 10000.0
					)
					total_cash_stolen += stolen_amt
					emp.suspicion_score += 20.0
					var msg: String = (
						"Cảnh báo: %s có dấu hiệu biển thủ %s doanh thu trong ngày!" % [emp.emp_name, EconomyEngine.format_vnd(stolen_amt)]
						if emp.honesty_revealed
						else "Bất thường sổ sách: Doanh thu thực thu bị hụt %s không rõ nguyên nhân. (Nên kiểm kê nhân sự Kho/Thu ngân)" % EconomyEngine.format_vnd(stolen_amt)
					)
					incidents.append(msg)
					EventBus.employee_incident.emit(msg)
				elif remaining_inventory >= 2:
					var units_lost: int = mini(remaining_inventory, _rng.randi_range(1, 4))
					remaining_inventory -= units_lost
					total_units_stolen += units_lost
					emp.suspicion_score += 18.0
					var loss_val: float = float(units_lost) * unit_cost
					var stock_msg: String = (
						"Cảnh báo: %s làm thất thoát %d sản phẩm trong kho (trị giá ~%s)!" % [emp.emp_name, units_lost, EconomyEngine.format_vnd(loss_val)]
						if emp.honesty_revealed
						else "Hụt tồn kho: Thiếu %d sản phẩm (~%s) dù không có đơn xuất. Hãy kiểm kê!" % [units_lost, EconomyEngine.format_vnd(loss_val)]
					)
					incidents.append(stock_msg)
					EventBus.employee_incident.emit(stock_msg)

		# 3. Sloppy work & customer complaints when morale is very low
		if emp.morale < 35.0:
			emp.low_morale_streak += 1
			var sloppy_rep_loss: float = _rng.randf_range(1.2, 3.0)
			reputation_penalty += sloppy_rep_loss
			if _rng.randf() < 0.45:
				var sloppy_msg: String = "%s làm việc uể oải vì tinh thần thấp (%.0f/100), làm giảm uy tín cửa hàng." % [emp.emp_name, emp.morale]
				incidents.append(sloppy_msg)
				EventBus.employee_incident.emit(sloppy_msg)
		else:
			emp.low_morale_streak = 0

		# 4. Voluntary resignation check
		var quit_chance: float = 0.0
		if emp.morale <= 12.0:
			quit_chance = 0.75
		elif emp.morale <= 22.0 and emp.low_morale_streak >= 2:
			quit_chance = 0.40
		elif unpaid_payroll and emp.morale < 30.0:
			quit_chance = 0.55

		if quit_chance > 0.0 and _rng.randf() < quit_chance:
			to_remove.append(emp)
			employees_quit.append(emp.emp_name)
			var quit_msg: String = "%s (%s) đã tự ý nộp đơn nghỉ việc vì quá bất mãn!" % [
				emp.emp_name, emp.get_role_display_name()
			]
			incidents.append(quit_msg)
			EventBus.employee_incident.emit(quit_msg)

	for quitter: Employee in to_remove:
		employees.erase(quitter)

	var avg_morale: float = 100.0
	if not employees.is_empty():
		var sum_m: float = 0.0
		for emp: Employee in employees:
			sum_m += emp.morale
		avg_morale = sum_m / float(employees.size())

	EventBus.hr_updated.emit()

	return {
		"payroll_total": payroll_total,
		"cash_stolen": snappedf(total_cash_stolen, 0.01),
		"units_stolen": total_units_stolen,
		"reputation_penalty": snappedf(reputation_penalty, 0.1),
		"employees_quit": employees_quit,
		"incidents": incidents,
		"avg_morale": roundf(avg_morale),
	}


# ==============================================================================
# CANDIDATE GENERATOR
# ==============================================================================

func _generate_candidate(role: String) -> Employee:
	var emp: Employee = Employee.new()
	emp.id = "emp_%d" % _next_id_counter
	_next_id_counter += 1

	var last: String = LAST_NAMES[_rng.randi_range(0, LAST_NAMES.size() - 1)]
	var first: String = FIRST_NAMES[_rng.randi_range(0, FIRST_NAMES.size() - 1)]
	emp.emp_name = "%s %s" % [last, first]
	emp.role = role
	emp.trait_label = TRAITS[_rng.randi_range(0, TRAITS.size() - 1)]

	# Generate realistic archetypes: cheap/risky, solid mid-tier, or expensive talent
	var tier_roll: float = _rng.randf()
	if tier_roll < 0.35:
		# Cheap junior (risky: low skill or hidden low honesty)
		emp.skill = _rng.randf_range(28.0, 52.0)
		emp.creativity = _rng.randf_range(25.0, 58.0) if role == ROLE_MARKETING else _rng.randf_range(20.0, 50.0)
		emp.honesty = _rng.randf_range(20.0, 82.0)
	elif tier_roll < 0.80:
		# Mid-level candidate
		emp.skill = _rng.randf_range(48.0, 76.0)
		emp.creativity = _rng.randf_range(45.0, 82.0) if role == ROLE_MARKETING else _rng.randf_range(35.0, 68.0)
		emp.honesty = _rng.randf_range(32.0, 92.0)
	else:
		# Senior / high-skill candidate (demands higher salary, still might have hidden low honesty!)
		emp.skill = _rng.randf_range(72.0, 94.0)
		emp.creativity = _rng.randf_range(70.0, 96.0) if role == ROLE_MARKETING else _rng.randf_range(45.0, 78.0)
		emp.honesty = _rng.randf_range(38.0, 98.0)

	emp.morale = _rng.randf_range(68.0, 88.0)
	emp.honesty_revealed = false

	# Fair salary scales with visible stats (Skill + Creativity for Marketing)
	var weighted_talent: float = (
		emp.skill * 0.45 + emp.creativity * 0.55
		if role == ROLE_MARKETING
		else emp.skill * 0.80 + emp.creativity * 0.20
	)
	var fair: float = snappedf(200000.0 + (weighted_talent / 100.0) * 280000.0, 10000.0)
	if emp.honesty < 42.0 and _rng.randf() < 0.55:
		fair = maxf(180000.0, snappedf(fair * 0.85, 10000.0))

	emp.market_fair_salary = fair
	emp.daily_salary = fair
	return emp


# ==============================================================================
# SERIALIZATION (SAVE / LOAD)
# ==============================================================================

func serialize() -> Dictionary:
	var emp_arr: Array[Dictionary] = []
	for emp: Employee in employees:
		emp_arr.append(emp.to_dict())

	var cand_arr: Array[Dictionary] = []
	for cand: Employee in candidates:
		cand_arr.append(cand.to_dict())

	return {
		"next_id_counter": _next_id_counter,
		"employees": emp_arr,
		"candidates": cand_arr,
	}


func deserialize(data: Dictionary) -> void:
	employees.clear()
	candidates.clear()
	_next_id_counter = int(data.get("next_id_counter", 1))

	var emp_raw: Variant = data.get("employees", [])
	if emp_raw is Array:
		for item: Variant in (emp_raw as Array):
			if item is Dictionary:
				var e: Employee = Employee.from_dict(item as Dictionary)
				if e.daily_salary > 550000.0:
					e.daily_salary = clampf(snappedf(e.daily_salary * 0.30, 10000.0), 200000.0, 480000.0)
					e.market_fair_salary = e.daily_salary
				employees.append(e)

	var cand_raw: Variant = data.get("candidates", [])
	if cand_raw is Array:
		for item: Variant in (cand_raw as Array):
			if item is Dictionary:
				candidates.append(Employee.from_dict(item as Dictionary))

	if candidates.is_empty():
		refresh_candidates(4, false)

	EventBus.hr_updated.emit()


# ==============================================================================
# GIAO VIỆC, THƯỞNG NÓNG & ĐÀO TẠO NHÂN VIÊN
# ==============================================================================

func assign_employee_task(emp_id: String, task_id: String) -> Dictionary:
	if not TASKS.has(task_id):
		return {"success": false, "message": "Nhiệm vụ không hợp lệ."}
	var emp: Employee = find_employee(emp_id)
	if emp == null:
		return {"success": false, "message": "Không tìm thấy nhân viên."}
	emp.assigned_task = task_id
	var tinfo: Dictionary = TASKS[task_id] as Dictionary
	EventBus.hr_updated.emit()
	EventBus.business_updated.emit()
	return {
		"success": true,
		"message": "Đã giao việc '%s' cho %s!" % [str(tinfo["name"]), emp.emp_name],
	}


func bonus_employee(emp_id: String) -> Dictionary:
	var emp: Employee = find_employee(emp_id)
	if emp == null:
		return {"success": false, "message": "Không tìm thấy nhân viên."}
	if EconomyEngine.cash < BONUS_COST:
		return {"success": false, "message": "Không đủ tiền mặt! Cần %s để thưởng nóng." % EconomyEngine.format_vnd(BONUS_COST)}
	EconomyEngine.cash = snappedf(EconomyEngine.cash - BONUS_COST, 1000.0)
	emp.morale = clampf(emp.morale + 25.0, 0.0, 100.0)
	EventBus.cash_changed.emit(EconomyEngine.cash)
	EventBus.hr_updated.emit()
	return {
		"success": true,
		"message": "Đã thưởng nóng %s cho %s (+25%% Tinh thần)!" % [EconomyEngine.format_vnd(BONUS_COST, true), emp.emp_name],
	}


func has_active_task(task_id: String) -> bool:
	var bought_desks: int = EconomyEngine.employee_workstations if EconomyEngine != null else 0
	for idx: int in range(employees.size()):
		if idx >= bought_desks:
			continue
		if employees[idx].assigned_task == task_id:
			return true
	return false
