class_name DailyReportUI
extends Control
## End-of-Day Diagnostic Business Report (640x360 Mobile Layout with Safe Area support).
## Displays the full 4-stage Ad Funnel (Ads -> CPM/Impressions -> CTR/Visits -> CR/Orders -> Returns),
## P&L breakdown (Revenue - COGS - Fixed Costs - Theft = Net Profit), and a concise "Phân tích tình hình".

signal next_day_confirmed()

var _is_bankrupt_report: bool = false

@onready var report_panel: PanelContainer = $ReportPanel
@onready var title_label: Label = $ReportPanel/MainVBox/HeaderRow/TitleLabel
@onready var market_tag_label: Label = $ReportPanel/MainVBox/HeaderRow/MarketTagLabel

@onready var funnel_panel: PanelContainer = $ReportPanel/MainVBox/ContentColumns/FunnelPanel
@onready var stage1_label: Label = $ReportPanel/MainVBox/ContentColumns/FunnelPanel/FunnelVBox/Stage1Label
@onready var stage2_label: Label = $ReportPanel/MainVBox/ContentColumns/FunnelPanel/FunnelVBox/Stage2Label
@onready var stage3_label: Label = $ReportPanel/MainVBox/ContentColumns/FunnelPanel/FunnelVBox/Stage3Label
@onready var stage4_label: Label = $ReportPanel/MainVBox/ContentColumns/FunnelPanel/FunnelVBox/Stage4Label
@onready var stage5_label: Label = $ReportPanel/MainVBox/ContentColumns/FunnelPanel/FunnelVBox/Stage5Label
@onready var orders_final_label: Label = $ReportPanel/MainVBox/ContentColumns/FunnelPanel/FunnelVBox/OrdersFinalLabel

@onready var pnl_panel: PanelContainer = $ReportPanel/MainVBox/ContentColumns/PnLPanel
@onready var revenue_label: Label = $ReportPanel/MainVBox/ContentColumns/PnLPanel/PnLVBox/RevenueLabel
@onready var cogs_label: Label = $ReportPanel/MainVBox/ContentColumns/PnLPanel/PnLVBox/CogsLabel
@onready var ads_expense_label: Label = $ReportPanel/MainVBox/ContentColumns/PnLPanel/PnLVBox/AdsExpenseLabel
@onready var fixed_expense_label: Label = $ReportPanel/MainVBox/ContentColumns/PnLPanel/PnLVBox/FixedExpenseLabel
@onready var theft_label: Label = $ReportPanel/MainVBox/ContentColumns/PnLPanel/PnLVBox/TheftLabel
@onready var net_profit_label: Label = $ReportPanel/MainVBox/ContentColumns/PnLPanel/PnLVBox/NetProfitLabel
@onready var balance_label: Label = $ReportPanel/MainVBox/ContentColumns/PnLPanel/PnLVBox/BalanceLabel

@onready var analysis_panel: PanelContainer = $ReportPanel/MainVBox/AnalysisPanel
@onready var analysis_label: Label = $ReportPanel/MainVBox/AnalysisPanel/AnalysisLabel
@onready var next_day_btn: Button = $ReportPanel/MainVBox/FooterRow/NextDayBtn


func _ready() -> void:
	_apply_styles()
	_apply_safe_area()
	get_viewport().size_changed.connect(_apply_safe_area)
	next_day_btn.pressed.connect(_on_next_day_pressed)


func _apply_safe_area() -> void:
	if report_panel == null:
		return
	var insets: Dictionary = GameManager.get_safe_area_insets()
	var vp_size: Vector2 = get_viewport_rect().size
	var avail_w: float = maxf(460.0, vp_size.x - float(insets["left"]) - float(insets["right"]) - 24.0)
	var avail_h: float = maxf(290.0, vp_size.y - float(insets["top"]) - float(insets["bottom"]) - 16.0)
	var half_w: float = minf(292.0, avail_w * 0.5)
	var half_h: float = minf(164.0, avail_h * 0.5)
	report_panel.offset_left = -half_w
	report_panel.offset_right = half_w
	report_panel.offset_top = -half_h
	report_panel.offset_bottom = half_h


func show_report(data: Dictionary) -> void:
	if title_label == null:
		return

	var day_num: int = int(data.get("day", GameManager.current_day))
	var model_name: String = str(data.get("business_model_name", EconomyEngine.get_current_model_info()["short_name"]))
	var uses_inv: bool = bool(data.get("uses_inventory", EconomyEngine.is_inventory_used()))
	_is_bankrupt_report = bool(data.get("is_bankrupt", false))

	title_label.text = "BÁO CÁO NGÀY %d — %s" % [day_num, model_name]

	var comp_mode: String = str(data.get("competitor_mode", "normal"))
	var comp_str: String = "Bình thường"
	if comp_mode == "price_war":
		comp_str = "PHÁ GIÁ (%s)" % EconomyEngine.format_vnd(float(data.get("competitor_price", 700000.0)), true)
	elif comp_mode == "ad_bidding_war":
		comp_str = "ĐẤU THẦU ĐÈ KÊNH"
	market_tag_label.text = "Sức mua: %.0f%% | Đối thủ: %s" % [
		float(data.get("market_demand", 1.0)) * 100.0, comp_str
	]

	# --- Cột trái: Phễu quảng cáo & bán hàng ---
	var ad_spend: float = float(data.get("ad_spend", 0.0))
	var wasted_ad: float = float(data.get("wasted_ad_spend", 0.0))
	var eff_cpm: float = float(data.get("effective_cpm", 0.0))
	var impressions: int = int(data.get("impressions", 0))
	var total_visits: int = int(data.get("total_visits", 0))
	var eff_ctr: float = float(data.get("effective_ctr", 0.0))
	var fatigue_pct: float = float(data.get("fatigue_ctr_mult", 1.0)) * 100.0
	var fulfilled: int = int(data.get("fulfilled_orders", 0))
	var stockout: int = int(data.get("lost_orders_stockout", 0))
	var eff_cvr: float = float(data.get("effective_cvr", 0.0))
	var returned: int = int(data.get("returned_orders", 0))
	var return_rate: float = float(data.get("return_rate", 0.0))
	var return_loss: float = float(data.get("return_operating_loss", 0.0))
	var completed: int = int(data.get("completed_orders", 0))

	var waste_note: String = (" (Lãng phí: %s)" % EconomyEngine.format_vnd(wasted_ad, true)) if wasted_ad >= 50000.0 else ""
	stage1_label.text = "1. Tiền quảng cáo: %s%s" % [EconomyEngine.format_vnd(ad_spend, true), waste_note]
	stage2_label.text = "2. Tiếp cận (%s/1.000 lượt): %d lượt" % [EconomyEngine.format_vnd(eff_cpm, true), impressions]
	stage3_label.text = "3. Ghé xem (Tỷ lệ bấm %.2f%%): %d lượt (Tươi: %.0f%%)" % [eff_ctr, total_visits, fatigue_pct]

	var stockout_note: String = (" | Cháy kho: -%d" % stockout) if (uses_inv and stockout > 0) else ""
	var unit_word: String = "đơn" if uses_inv else "HĐ"
	stage4_label.text = "4. Chốt %s (Tỷ lệ mua %.1f%%): %d %s%s" % [unit_word, eff_cvr, fulfilled, unit_word, stockout_note]
	stage5_label.text = "5. Hoàn / Hủy (%.1f%%): %d %s (-%s phí)" % [
		return_rate, returned, unit_word, EconomyEngine.format_vnd(return_loss, true)
	]
	orders_final_label.text = "=> HOÀN THÀNH: %d %s" % [completed, unit_word]

	stage3_label.add_theme_color_override(
		"font_color", Color("#f87171") if (ad_spend > 0.0 and fatigue_pct < 70.0) else Color("#e2e8f0")
	)
	stage5_label.add_theme_color_override(
		"font_color", Color("#f87171") if return_rate >= 16.0 else Color("#cbd5e1")
	)

	# --- Cột phải: Dòng tiền & Lời/Lỗ ---
	var revenue: float = float(data.get("gross_revenue", 0.0))
	var freelance: float = float(data.get("freelance_income", 0.0))
	var cogs: float = float(data.get("cogs", 0.0))
	var rent: float = float(data.get("daily_rent", 0.0))
	var util: float = float(data.get("daily_utilities", 0.0))
	var payroll: float = float(data.get("payroll_cost", 0.0))
	var interest: float = float(data.get("loan_interest", 0.0))
	var fixed_total: float = rent + util + payroll + interest
	var cash_stolen: float = float(data.get("cash_stolen", 0.0))
	var units_stolen: int = int(data.get("units_stolen", 0))
	var stock_theft_val: float = float(data.get("stock_theft_value", 0.0))
	var net_profit: float = float(data.get("net_profit", 0.0))

	var freelance_note: String = (" (+%s làm thuê)" % EconomyEngine.format_vnd(freelance, true)) if freelance > 0.0 else ""
	revenue_label.text = "Doanh thu bán hàng: +%s%s" % [EconomyEngine.format_vnd(revenue, true), freelance_note]
	cogs_label.text = "Giá vốn hàng bán: -%s" % EconomyEngine.format_vnd(cogs, true)
	ads_expense_label.text = "Quảng cáo & Hoàn đơn: -%s" % EconomyEngine.format_vnd(ad_spend + return_loss, true)
	fixed_expense_label.text = "Cố định + Lương + Lãi vay: -%s" % EconomyEngine.format_vnd(fixed_total, true)

	if cash_stolen > 0.0 or units_stolen > 0:
		theft_label.visible = true
		theft_label.text = "Thất thoát nội bộ: -%s tiền & -%d SP (%s)!" % [
			EconomyEngine.format_vnd(cash_stolen, true), units_stolen, EconomyEngine.format_vnd(stock_theft_val, true)
		]
	else:
		theft_label.visible = false

	net_profit_label.text = "LỜI / LỖ THỰC TẾ: %s" % EconomyEngine.format_vnd_signed(net_profit)
	net_profit_label.add_theme_color_override(
		"font_color", Color("#4ade80") if net_profit >= 0.0 else Color("#f87171")
	)

	var rep_delta: float = float(data.get("reputation_change", 0.0))
	var rep_sign: String = "+" if rep_delta >= 0.0 else ""
	var stock_txt: String = (
		"Kho: %d SP (%s)" % [
			int(data.get("inventory_units", 0)),
			EconomyEngine.format_vnd(float(data.get("inventory_value", 0.0)), true)
		]
		if uses_inv
		else "Dịch vụ (0 tồn kho)"
	)
	balance_label.text = "Tiền mặt: %s | %s | Uy tín: %.0f (%s%.1f)" % [
		EconomyEngine.format_vnd(float(data.get("ending_cash", 0.0)), true),
		stock_txt,
		float(data.get("brand_reputation", 50.0)),
		rep_sign,
		rep_delta,
	]

	analysis_label.text = "Phân tích tình hình: %s" % _pick_primary_analysis(data)

	if _is_bankrupt_report:
		next_day_btn.text = "PHÁ SẢN — Bắt Đầu Lại Từ Đầu"
		_style_button(next_day_btn, Color("#991b1b"), Color("#b91c1c"), Color("#7f1d1d"), Color("#fca5a5"))
	else:
		next_day_btn.text = "Sang Ngày %d >>" % (day_num + 1)
		_style_button(next_day_btn, Color("#15803d"), Color("#16a34a"), Color("#166534"), Color("#86efac"))

	visible = true


func _pick_primary_analysis(data: Dictionary) -> String:
	if bool(data.get("is_bankrupt", false)):
		return "Doanh nghiệp đã vỡ nợ dòng tiền! Lần sau hãy kiểm soát chi phí cố định, cắt quảng cáo khi cháy và kiểm kê kho sớm."

	var hints_raw: Variant = data.get("diagnostic_hints", [])
	if hints_raw is Array:
		var hints: Array = hints_raw as Array
		if not hints.is_empty():
			var first: String = str(hints[0])
			if hints.size() >= 2:
				return "%s | %s" % [first, str(hints[1])]
			return first

	var eff_ctr: float = float(data.get("effective_ctr", 0.0))
	if float(data.get("ad_spend", 0.0)) > 0.0 and eff_ctr < 1.5:
		return "Tỷ lệ bấm quảng cáo quá thấp (%.2f%%), hãy kiểm tra lại mẫu quảng cáo hoặc nhân sự Tiếp thị." % eff_ctr
	return "Hoạt động trong ngày khá ổn định. Hãy chú ý tồn kho và biến động đối thủ ngày mai."


func _on_next_day_pressed() -> void:
	visible = false
	if _is_bankrupt_report:
		GameManager.start_new_game(true)
	else:
		GameManager.start_next_day()
	next_day_confirmed.emit()


func _apply_styles() -> void:
	report_panel.add_theme_stylebox_override("panel", _make_box(Color("#121824f7"), Color("#f4a261"), 2, 6, 10, 8))
	funnel_panel.add_theme_stylebox_override("panel", _make_box(Color("#182132"), Color("#3b4c6b"), 1, 4, 8, 6))
	pnl_panel.add_theme_stylebox_override("panel", _make_box(Color("#182132"), Color("#3b4c6b"), 1, 4, 8, 6))
	analysis_panel.add_theme_stylebox_override("panel", _make_box(Color("#292013"), Color("#d97706"), 1, 4, 8, 5))
	_style_button(next_day_btn, Color("#15803d"), Color("#16a34a"), Color("#166534"), Color("#86efac"))


func _make_box(bg: Color, border: Color, border_w: int, radius: int, pad_x: int, pad_y: int) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	return sb


func _style_button(btn: Button, normal_col: Color, hover_col: Color, press_col: Color, border_col: Color) -> void:
	btn.add_theme_stylebox_override("normal", _make_box(normal_col, border_col, 1, 4, 10, 4))
	btn.add_theme_stylebox_override("hover", _make_box(hover_col, border_col, 1, 4, 10, 4))
	btn.add_theme_stylebox_override("pressed", _make_box(press_col, border_col, 1, 4, 10, 4))
	btn.add_theme_color_override("font_color", Color("#ffffff"))
