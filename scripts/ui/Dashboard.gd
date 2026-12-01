class_name BusinessDashboard
extends Control
## Bảng điều hành doanh nghiệp 4 Tab chuẩn Mobile (640x360, hỗ trợ Safe Area tai thỏ).
## Tab 1: Kinh doanh & Giá | Tab 2: Quảng cáo | Tab 3: Nhân sự | Tab 4: Tài chính & Vay.

signal closed()
signal open_report_requested()

var _selected_supplier: String = "standard"
var _selected_buy_qty: int = 10
var _updating_sliders: bool = false

@onready var window_panel: PanelContainer = $WindowPanel
@onready var header_cash_label: Label = $WindowPanel/MainVBox/HeaderBar/CashHeaderLabel
@onready var report_btn: Button = $WindowPanel/MainVBox/HeaderBar/ReportButton
@onready var close_btn: Button = $WindowPanel/MainVBox/HeaderBar/CloseButton
@onready var tabs: TabContainer = $WindowPanel/MainVBox/Tabs

# --- Tab 1: Kinh doanh & Giá ---
@onready var model_ecom_btn: Button = $"WindowPanel/MainVBox/Tabs/Kinh doanh & Giá/VBox/ModelRow/ModelEcomBtn"
@onready var model_agency_btn: Button = $"WindowPanel/MainVBox/Tabs/Kinh doanh & Giá/VBox/ModelRow/ModelAgencyBtn"
@onready var model_fnb_btn: Button = $"WindowPanel/MainVBox/Tabs/Kinh doanh & Giá/VBox/ModelRow/ModelFnbBtn"
@onready var model_desc_label: Label = $"WindowPanel/MainVBox/Tabs/Kinh doanh & Giá/VBox/ModelDescLabel"
@onready var price_info_label: Label = $"WindowPanel/MainVBox/Tabs/Kinh doanh & Giá/VBox/PriceInfoLabel"
@onready var price_slider: HSlider = $"WindowPanel/MainVBox/Tabs/Kinh doanh & Giá/VBox/PriceRow/PriceSlider"
@onready var price_minus_btn: Button = $"WindowPanel/MainVBox/Tabs/Kinh doanh & Giá/VBox/PriceRow/PriceMinusBtn"
@onready var price_plus_btn: Button = $"WindowPanel/MainVBox/Tabs/Kinh doanh & Giá/VBox/PriceRow/PricePlusBtn"
@onready var stock_info_label: Label = $"WindowPanel/MainVBox/Tabs/Kinh doanh & Giá/VBox/StockInfoLabel"
@onready var sup_budget_btn: Button = $"WindowPanel/MainVBox/Tabs/Kinh doanh & Giá/VBox/SupplierRow/SupBudgetBtn"
@onready var sup_standard_btn: Button = $"WindowPanel/MainVBox/Tabs/Kinh doanh & Giá/VBox/SupplierRow/SupStandardBtn"
@onready var sup_premium_btn: Button = $"WindowPanel/MainVBox/Tabs/Kinh doanh & Giá/VBox/SupplierRow/SupPremiumBtn"
@onready var qty_5_btn: Button = $"WindowPanel/MainVBox/Tabs/Kinh doanh & Giá/VBox/BuyRow/Qty5Btn"
@onready var qty_10_btn: Button = $"WindowPanel/MainVBox/Tabs/Kinh doanh & Giá/VBox/BuyRow/Qty10Btn"
@onready var qty_25_btn: Button = $"WindowPanel/MainVBox/Tabs/Kinh doanh & Giá/VBox/BuyRow/Qty25Btn"
@onready var buy_confirm_btn: Button = $"WindowPanel/MainVBox/Tabs/Kinh doanh & Giá/VBox/BuyRow/BuyConfirmBtn"
@onready var upgrade_quality_btn: Button = $"WindowPanel/MainVBox/Tabs/Kinh doanh & Giá/VBox/UpgradeRow/UpgradeQualityBtn"
@onready var upgrade_tier_btn: Button = $"WindowPanel/MainVBox/Tabs/Kinh doanh & Giá/VBox/UpgradeRow/UpgradeTierBtn"

# --- Tab 2: Quảng cáo ---
@onready var ch_social_btn: Button = $"WindowPanel/MainVBox/Tabs/Quảng cáo/VBox/ChannelRow/ChSocialBtn"
@onready var ch_video_btn: Button = $"WindowPanel/MainVBox/Tabs/Quảng cáo/VBox/ChannelRow/ChVideoBtn"
@onready var ch_search_btn: Button = $"WindowPanel/MainVBox/Tabs/Quảng cáo/VBox/ChannelRow/ChSearchBtn"
@onready var channel_desc_label: Label = $"WindowPanel/MainVBox/Tabs/Quảng cáo/VBox/ChannelDescLabel"
@onready var ad_budget_label: Label = $"WindowPanel/MainVBox/Tabs/Quảng cáo/VBox/AdBudgetLabel"
@onready var ad_budget_slider: HSlider = $"WindowPanel/MainVBox/Tabs/Quảng cáo/VBox/AdSliderRow/AdBudgetSlider"
@onready var ad_off_btn: Button = $"WindowPanel/MainVBox/Tabs/Quảng cáo/VBox/AdSliderRow/AdOffBtn"
@onready var ad_minus_btn: Button = $"WindowPanel/MainVBox/Tabs/Quảng cáo/VBox/AdSliderRow/AdMinusBtn"
@onready var ad_plus_btn: Button = $"WindowPanel/MainVBox/Tabs/Quảng cáo/VBox/AdSliderRow/AdPlusBtn"
@onready var fatigue_status_label: Label = $"WindowPanel/MainVBox/Tabs/Quảng cáo/VBox/FatigueStatusLabel"
@onready var mkt_staff_label: Label = $"WindowPanel/MainVBox/Tabs/Quảng cáo/VBox/MktStaffLabel"
@onready var refresh_diy_btn: Button = $"WindowPanel/MainVBox/Tabs/Quảng cáo/VBox/CreativeRow/RefreshDiyBtn"
@onready var refresh_pro_btn: Button = $"WindowPanel/MainVBox/Tabs/Quảng cáo/VBox/CreativeRow/RefreshProBtn"

# --- Tab 3: Nhân sự ---
@onready var hr_summary_label: Label = $"WindowPanel/MainVBox/Tabs/Nhân sự/VBox/HRTopRow/HRSummaryLabel"
@onready var audit_btn: Button = $"WindowPanel/MainVBox/Tabs/Nhân sự/VBox/HRTopRow/AuditBtn"
@onready var refresh_cand_btn: Button = $"WindowPanel/MainVBox/Tabs/Nhân sự/VBox/HRTopRow/RefreshCandBtn"
@onready var staff_list_vbox: VBoxContainer = $"WindowPanel/MainVBox/Tabs/Nhân sự/VBox/StaffListVBox"
@onready var candidate_list_vbox: VBoxContainer = $"WindowPanel/MainVBox/Tabs/Nhân sự/VBox/CandidateListVBox"

# --- Tab 4: Tài chính & Vay ---
@onready var finance_summary_label: Label = $"WindowPanel/MainVBox/Tabs/Tài chính & Vay/VBox/FinanceSummaryLabel"
@onready var burn_rate_label: Label = $"WindowPanel/MainVBox/Tabs/Tài chính & Vay/VBox/BurnRateLabel"
@onready var loan_status_label: Label = $"WindowPanel/MainVBox/Tabs/Tài chính & Vay/VBox/LoanStatusLabel"
@onready var borrow_100_btn: Button = $"WindowPanel/MainVBox/Tabs/Tài chính & Vay/VBox/BorrowRow/Borrow100Btn"
@onready var borrow_250_btn: Button = $"WindowPanel/MainVBox/Tabs/Tài chính & Vay/VBox/BorrowRow/Borrow250Btn"
@onready var borrow_500_btn: Button = $"WindowPanel/MainVBox/Tabs/Tài chính & Vay/VBox/BorrowRow/Borrow500Btn"
@onready var repay_100_btn: Button = $"WindowPanel/MainVBox/Tabs/Tài chính & Vay/VBox/RepayRow/Repay100Btn"
@onready var repay_250_btn: Button = $"WindowPanel/MainVBox/Tabs/Tài chính & Vay/VBox/RepayRow/Repay250Btn"
@onready var repay_all_btn: Button = $"WindowPanel/MainVBox/Tabs/Tài chính & Vay/VBox/RepayRow/RepayAllBtn"
@onready var liquidate_10_btn: Button = $"WindowPanel/MainVBox/Tabs/Tài chính & Vay/VBox/LiquidateRow/Liquidate10Btn"
@onready var liquidate_all_btn: Button = $"WindowPanel/MainVBox/Tabs/Tài chính & Vay/VBox/LiquidateRow/LiquidateAllBtn"


func _ready() -> void:
	_apply_styles()
	_apply_safe_area()
	get_viewport().size_changed.connect(_apply_safe_area)
	_connect_controls()
	EventBus.business_updated.connect(_on_state_changed)
	EventBus.hr_updated.connect(_on_state_changed)
	EventBus.cash_changed.connect(_on_cash_changed)
	EventBus.game_loaded.connect(_on_state_changed)
	refresh_ui()


func _apply_safe_area() -> void:
	if window_panel == null:
		return
	var insets: Dictionary = GameManager.get_safe_area_insets()
	var vp_size: Vector2 = get_viewport_rect().size
	var avail_w: float = maxf(300.0, vp_size.x - float(insets["left"]) - float(insets["right"]) - 16.0)
	var avail_h: float = maxf(480.0, vp_size.y - float(insets["top"]) - float(insets["bottom"]) - 24.0)
	var half_w: float = minf(170.0, avail_w * 0.5)
	var half_h: float = minf(282.0, avail_h * 0.5)
	window_panel.offset_left = -half_w
	window_panel.offset_right = half_w
	window_panel.offset_top = -half_h
	window_panel.offset_bottom = half_h


func _connect_controls() -> void:
	close_btn.pressed.connect(func() -> void: closed.emit())
	report_btn.pressed.connect(func() -> void: open_report_requested.emit())

	# Tab 1: Kinh doanh & Giá
	model_ecom_btn.pressed.connect(func() -> void: _on_select_business_model("ecommerce_retail"))
	model_agency_btn.pressed.connect(func() -> void: _on_select_business_model("agency_software"))
	model_fnb_btn.pressed.connect(func() -> void: _on_select_business_model("fnb_physical"))

	price_slider.value_changed.connect(_on_price_slider_changed)
	price_minus_btn.pressed.connect(func() -> void: EconomyEngine.set_selling_price(EconomyEngine.selling_price - 50000.0))
	price_plus_btn.pressed.connect(func() -> void: EconomyEngine.set_selling_price(EconomyEngine.selling_price + 50000.0))

	sup_budget_btn.pressed.connect(func() -> void: _select_supplier("budget"))
	sup_standard_btn.pressed.connect(func() -> void: _select_supplier("standard"))
	sup_premium_btn.pressed.connect(func() -> void: _select_supplier("premium"))

	qty_5_btn.pressed.connect(func() -> void: _select_buy_qty(5))
	qty_10_btn.pressed.connect(func() -> void: _select_buy_qty(10))
	qty_25_btn.pressed.connect(func() -> void: _select_buy_qty(25))
	buy_confirm_btn.pressed.connect(_on_buy_inventory_pressed)

	upgrade_quality_btn.pressed.connect(_on_upgrade_quality_pressed)
	upgrade_tier_btn.pressed.connect(_on_upgrade_tier_pressed)

	# Tab 2: Quảng cáo
	ch_social_btn.pressed.connect(func() -> void: _select_ad_channel("social_feed"))
	ch_video_btn.pressed.connect(func() -> void: _select_ad_channel("short_video"))
	ch_search_btn.pressed.connect(func() -> void: _select_ad_channel("search_ads"))

	ad_budget_slider.value_changed.connect(_on_ad_budget_slider_changed)
	ad_off_btn.pressed.connect(func() -> void: EconomyEngine.set_channel_ad_budget(EconomyEngine.ad_channel, 0.0))
	ad_minus_btn.pressed.connect(func() -> void: EconomyEngine.set_channel_ad_budget(EconomyEngine.ad_channel, EconomyEngine.get_channel_ad_budget(EconomyEngine.ad_channel) - 100000.0))
	ad_plus_btn.pressed.connect(func() -> void: EconomyEngine.set_channel_ad_budget(EconomyEngine.ad_channel, EconomyEngine.get_channel_ad_budget(EconomyEngine.ad_channel) + 100000.0))

	refresh_diy_btn.pressed.connect(func() -> void: _on_refresh_creative("diy"))
	refresh_pro_btn.pressed.connect(func() -> void: _on_refresh_creative("pro"))

	# Tab 3: Nhân sự
	audit_btn.pressed.connect(_on_audit_pressed)
	refresh_cand_btn.pressed.connect(_on_refresh_candidates_pressed)

	# Tab 4: Tài chính & Vay
	borrow_100_btn.pressed.connect(func() -> void: _do_loan(2500000.0))
	borrow_250_btn.pressed.connect(func() -> void: _do_loan(6000000.0))
	borrow_500_btn.pressed.connect(func() -> void: _do_loan(12500000.0))
	repay_100_btn.pressed.connect(func() -> void: _do_repay(2500000.0))
	repay_250_btn.pressed.connect(func() -> void: _do_repay(6000000.0))
	repay_all_btn.pressed.connect(func() -> void: _do_repay(EconomyEngine.loan_balance))
	liquidate_10_btn.pressed.connect(func() -> void: _do_liquidate(10))
	liquidate_all_btn.pressed.connect(func() -> void: _do_liquidate(EconomyEngine.inventory_units))


func _on_state_changed() -> void:
	if visible:
		refresh_ui()


func _on_cash_changed(_new_cash: float) -> void:
	if visible:
		refresh_ui()


func refresh_ui() -> void:
	if header_cash_label == null:
		return

	header_cash_label.text = "%s | Thể lực %d%%" % [
		EconomyEngine.format_vnd(EconomyEngine.cash, true), int(roundf(EconomyEngine.player_energy))
	]
	header_cash_label.add_theme_color_override(
		"font_color", Color("#f87171") if EconomyEngine.cash < 0.0 else Color("#4ade80")
	)

	_refresh_tab_business()
	_refresh_tab_marketing()
	_refresh_tab_hr()
	_refresh_tab_finance()


# ==============================================================================
# TAB 1: KINH DOANH & GIÁ
# ==============================================================================

func _refresh_tab_business() -> void:
	var model: Dictionary = EconomyEngine.get_current_model_info()
	var uses_inv: bool = bool(model["uses_inventory"])

	_update_model_button(model_ecom_btn, "ecommerce_retail")
	_update_model_button(model_agency_btn, "agency_software")
	_update_model_button(model_fnb_btn, "fnb_physical")
	model_desc_label.text = "[%s] %s" % [str(model["name"]), str(model["desc"])]

	_updating_sliders = true
	price_slider.min_value = float(model["min_price"])
	price_slider.max_value = float(model["max_price"])
	price_slider.value = EconomyEngine.selling_price
	_updating_sliders = false

	var unit_cogs: float = (EconomyEngine.inventory_avg_cost * float(model["cogs_mult"])) if uses_inv else 0.0
	var margin: float = EconomyEngine.selling_price - unit_cogs
	var comp_warn: String = ""
	if EconomyEngine.competitor_mode == "price_war":
		comp_warn = " [ĐỐI THỦ PHÁ GIÁ: %s!]" % EconomyEngine.format_vnd(EconomyEngine.competitor_price, true)

	var price_word: String = "Giá bán" if uses_inv else "Giá hợp đồng"
	price_info_label.text = "%s: %s  |  Trung bình thị trường: %s  |  Lãi gộp: %s%s" % [
		price_word,
		EconomyEngine.format_vnd(EconomyEngine.selling_price, true),
		EconomyEngine.format_vnd(EconomyEngine.market_reference_price, true),
		EconomyEngine.format_vnd(margin, true),
		comp_warn,
	]

	if uses_inv:
		stock_info_label.text = "Tồn kho: %d/%d sản phẩm  |  Giá vốn bình quân: %s  |  Chất lượng sản phẩm: %.0f/100 (Cải tiến Cấp %d/5)" % [
			EconomyEngine.inventory_units,
			EconomyEngine.storage_capacity,
			EconomyEngine.format_vnd(EconomyEngine.inventory_avg_cost, true),
			EconomyEngine.product_quality,
			EconomyEngine.quality_rd_level,
		]
	else:
		stock_info_label.text = "Mô hình Dịch vụ KHÔNG cần tồn kho! Chất lượng dịch vụ: %.0f/100 (Cấp %d/5) — Phụ thuộc nặng Nhân sự." % [
			EconomyEngine.product_quality,
			EconomyEngine.quality_rd_level,
		]

	_highlight_selected(sup_budget_btn, _selected_supplier == "budget")
	_highlight_selected(sup_standard_btn, _selected_supplier == "standard")
	_highlight_selected(sup_premium_btn, _selected_supplier == "premium")
	sup_budget_btn.disabled = not uses_inv
	sup_standard_btn.disabled = not uses_inv
	sup_premium_btn.disabled = not uses_inv

	_highlight_selected(qty_5_btn, _selected_buy_qty == 5)
	_highlight_selected(qty_10_btn, _selected_buy_qty == 10)
	_highlight_selected(qty_25_btn, _selected_buy_qty == 25)
	qty_5_btn.disabled = not uses_inv
	qty_10_btn.disabled = not uses_inv
	qty_25_btn.disabled = not uses_inv

	var sup: Dictionary = EconomyEngine.SUPPLIERS[_selected_supplier] as Dictionary
	var order_cost: float = float(sup["unit_cost"]) * float(_selected_buy_qty)
	if not uses_inv:
		buy_confirm_btn.text = "Không cần nhập kho (Dịch vụ)"
		buy_confirm_btn.disabled = true
	else:
		buy_confirm_btn.text = "Nhập %d sản phẩm (%s)" % [_selected_buy_qty, EconomyEngine.format_vnd(order_cost, true)]
		buy_confirm_btn.disabled = (
			EconomyEngine.cash < order_cost
			or EconomyEngine.inventory_units + _selected_buy_qty > EconomyEngine.storage_capacity
		)

	if EconomyEngine.quality_rd_level >= 5:
		upgrade_quality_btn.text = "Chất lượng sản phẩm: Tối đa (5/5)"
		upgrade_quality_btn.disabled = true
	else:
		var q_cost: float = EconomyEngine.get_quality_upgrade_cost()
		upgrade_quality_btn.text = "Nâng Chất lượng +8 (%s)" % EconomyEngine.format_vnd(q_cost, true)
		upgrade_quality_btn.disabled = (EconomyEngine.cash < q_cost)

	var next_tier: int = EconomyEngine.business_tier + 1
	if EconomyEngine.BUSINESS_TIERS.has(next_tier):
		var tier_info: Dictionary = EconomyEngine.BUSINESS_TIERS[next_tier] as Dictionary
		var t_cost: float = float(tier_info["upgrade_cost"])
		upgrade_tier_btn.text = "Mở rộng: %s (%s)" % [
			str(tier_info["name"]), EconomyEngine.format_vnd(t_cost, true)
		]
		upgrade_tier_btn.disabled = (EconomyEngine.cash < t_cost)
	else:
		upgrade_tier_btn.text = "Mặt bằng: Quy mô tối đa"
		upgrade_tier_btn.disabled = true


func _update_model_button(btn: Button, model_id: String) -> void:
	var info: Dictionary = EconomyEngine.BUSINESS_MODELS[model_id] as Dictionary
	var short_name: String = str(info["short_name"])
	var is_current: bool = (EconomyEngine.business_model == model_id)
	var unlocked: bool = EconomyEngine.is_model_unlocked(model_id)

	if is_current:
		btn.text = "* %s *" % short_name
	elif unlocked:
		btn.text = "%s (%s)" % [short_name, EconomyEngine.format_vnd(float(info["switch_fee"]), true)]
	else:
		btn.text = "Mở %s (%s)" % [short_name, EconomyEngine.format_vnd(float(info["unlock_cost"]), true)]

	_highlight_selected(btn, is_current)


func _on_select_business_model(model_id: String) -> void:
	var res: Dictionary = EconomyEngine.unlock_or_switch_business_model(model_id)
	_emit_result_toast(res)
	refresh_ui()


func _on_price_slider_changed(val: float) -> void:
	if _updating_sliders:
		return
	EconomyEngine.set_selling_price(val)


func _select_supplier(sup_id: String) -> void:
	_selected_supplier = sup_id
	_refresh_tab_business()


func _select_buy_qty(qty: int) -> void:
	_selected_buy_qty = qty
	_refresh_tab_business()


func _on_buy_inventory_pressed() -> void:
	var res: Dictionary = EconomyEngine.buy_inventory(_selected_supplier, _selected_buy_qty)
	_emit_result_toast(res)
	refresh_ui()


func _on_upgrade_quality_pressed() -> void:
	var res: Dictionary = EconomyEngine.upgrade_product_quality()
	_emit_result_toast(res)
	refresh_ui()


func _on_upgrade_tier_pressed() -> void:
	var res: Dictionary = EconomyEngine.upgrade_business_tier()
	_emit_result_toast(res)
	refresh_ui()


# ==============================================================================
# TAB 2: QUẢNG CÁO
# ==============================================================================

func _refresh_tab_marketing() -> void:
	var cur_ch: String = EconomyEngine.ad_channel
	var cur_ch_budget: float = EconomyEngine.get_channel_ad_budget(cur_ch)
	var total_budget: float = EconomyEngine.get_total_daily_ad_budget()

	_updating_sliders = true
	ad_budget_slider.value = cur_ch_budget
	_updating_sliders = false

	ch_social_btn.text = "Mạng xã hội (%s)" % EconomyEngine.format_vnd(EconomyEngine.get_channel_ad_budget("social_feed"), true)
	ch_video_btn.text = "Video ngắn (%s)" % EconomyEngine.format_vnd(EconomyEngine.get_channel_ad_budget("short_video"), true)
	ch_search_btn.text = "Tìm kiếm (%s)" % EconomyEngine.format_vnd(EconomyEngine.get_channel_ad_budget("search_ads"), true)

	_highlight_selected(ch_social_btn, cur_ch == "social_feed")
	_highlight_selected(ch_video_btn, cur_ch == "short_video")
	_highlight_selected(ch_search_btn, cur_ch == "search_ads")

	var ch: Dictionary = EconomyEngine.AD_CHANNELS[cur_ch] as Dictionary
	var cpm_note: String = "BÃO GIÁ THẦU!" if EconomyEngine.today_is_ad_spike else "Giá thầu bình thường"
	if EconomyEngine.competitor_mode == "ad_bidding_war":
		cpm_note = "ĐỐI THỦ ĐẤU THẦU ĐÈ KÊNH!"
	channel_desc_label.text = "Đang chỉnh: %s — Giá/1.000 lượt: %s | Tỷ lệ bấm: %.1f%% | %s" % [
		str(ch["name"]),
		EconomyEngine.format_vnd(float(ch["base_cpm"]), true),
		float(ch["base_ctr"]) * 100.0,
		cpm_note,
	]

	var preview: Dictionary = EconomyEngine.estimate_daily_traffic_preview()
	ad_budget_label.text = "Kênh này: %s | Tổng 3 kênh: %s/ngày | Đã bán hôm nay: %d đơn (%s) | Dự kiến: ~%d đơn" % [
		EconomyEngine.format_vnd(cur_ch_budget, true),
		EconomyEngine.format_vnd(total_budget, true),
		EconomyEngine.today_completed_orders,
		EconomyEngine.format_vnd(EconomyEngine.today_gross_revenue, true),
		int(preview["expected_orders"]),
	]

	var fatigue: Dictionary = EconomyEngine.get_ad_fatigue_status()
	fatigue_status_label.text = "Mẫu hiện tại: %s (Chất lượng: %.0f/100) — Đã chạy %d/%.1f ngày -> %s" % [
		EconomyEngine.creative_name,
		EconomyEngine.creative_quality,
		int(fatigue["age_days"]),
		float(fatigue["fatigue_limit"]),
		str(fatigue["status_label"]),
	]
	match str(fatigue["severity"]):
		"danger":
			fatigue_status_label.add_theme_color_override("font_color", Color("#f87171"))
		"warn":
			fatigue_status_label.add_theme_color_override("font_color", Color("#fbbf24"))
		_:
			fatigue_status_label.add_theme_color_override("font_color", Color("#4ade80"))

	var hr_mkt: Dictionary = HRManager.get_marketing_performance()
	if bool(hr_mkt["has_marketing_staff"]):
		var waste_pct: float = float(hr_mkt["ad_waste_ratio"]) * 100.0
		mkt_staff_label.text = "Đội Tiếp thị (%d nhân viên): Hệ số bấm x%.2f | Kháng bão hòa x%.2f | Lãng phí ngân sách: %.0f%%" % [
			int(hr_mkt["staff_count"]),
			float(hr_mkt["ctr_multiplier"]),
			float(hr_mkt["fatigue_resistance"]),
			waste_pct,
		]
		mkt_staff_label.add_theme_color_override(
			"font_color", Color("#f87171") if waste_pct > 5.0 else Color("#93c5fd")
		)
	else:
		mkt_staff_label.text = "Chưa có nhân sự Tiếp thị (Chủ cửa hàng tự chạy cơ bản: hiệu suất x1,00, không lãng phí)."
		mkt_staff_label.add_theme_color_override("font_color", Color("#cbd5e1"))

	var pro_cost: float = 1000000.0 if bool(hr_mkt["has_marketing_staff"]) else 1600000.0
	refresh_diy_btn.text = "Đổi mẫu Tự quay (250k | -25 Thể lực)"
	refresh_diy_btn.disabled = (EconomyEngine.cash < 250000.0 or EconomyEngine.player_energy < 25.0)
	refresh_pro_btn.text = "Đổi mẫu Chuyên nghiệp (%s | -10 Thể lực)" % EconomyEngine.format_vnd(pro_cost, true)
	refresh_pro_btn.disabled = (EconomyEngine.cash < pro_cost or EconomyEngine.player_energy < 10.0)


func _select_ad_channel(channel_id: String) -> void:
	var res: Dictionary = EconomyEngine.set_ad_channel(channel_id)
	_emit_result_toast(res)
	refresh_ui()


func _on_ad_budget_slider_changed(val: float) -> void:
	if _updating_sliders:
		return
	EconomyEngine.set_daily_ad_budget(val)


func _on_refresh_creative(tier: String) -> void:
	var res: Dictionary = EconomyEngine.refresh_ad_creative(tier)
	_emit_result_toast(res)
	refresh_ui()


# ==============================================================================
# TAB 3: NHÂN SỰ
# ==============================================================================

func _refresh_tab_hr() -> void:
	hr_summary_label.text = "Nhân sự: %d/%d  |  Quỹ lương: %s/ngày" % [
		HRManager.get_employee_count(),
		EconomyEngine.max_employees,
		EconomyEngine.format_vnd(HRManager.get_total_daily_payroll(), true),
	]
	audit_btn.text = "Kiểm kê/Kiểm toán (%s)" % EconomyEngine.format_vnd(HRManager.AUDIT_COST, true)
	audit_btn.disabled = (HRManager.get_employee_count() == 0 or EconomyEngine.cash < HRManager.AUDIT_COST)
	refresh_cand_btn.text = "Tìm ứng viên (%s)" % EconomyEngine.format_vnd(HRManager.RECRUIT_REFRESH_COST, true)
	refresh_cand_btn.disabled = (EconomyEngine.cash < HRManager.RECRUIT_REFRESH_COST)

	_clear_children(staff_list_vbox)
	var staff_list: Array[Dictionary] = HRManager.get_employees_public_list()
	if staff_list.is_empty():
		var empty_lbl: Label = Label.new()
		empty_lbl.text = "Chưa có nhân viên nào. Hãy tuyển ứng viên bên dưới khi đơn hàng tăng!"
		empty_lbl.add_theme_font_size_override("font_size", 9)
		empty_lbl.add_theme_color_override("font_color", Color("#94a3b8"))
		staff_list_vbox.add_child(empty_lbl)
	else:
		for emp_info: Dictionary in staff_list:
			staff_list_vbox.add_child(_create_employee_card(emp_info))

	_clear_children(candidate_list_vbox)
	var cand_list: Array[Dictionary] = HRManager.get_candidates_public_list()
	if cand_list.is_empty():
		var empty_c: Label = Label.new()
		empty_c.text = "Hết hồ sơ ứng viên. Bấm 'Tìm ứng viên' hoặc chờ ngày mới."
		empty_c.add_theme_font_size_override("font_size", 9)
		empty_c.add_theme_color_override("font_color", Color("#94a3b8"))
		candidate_list_vbox.add_child(empty_c)
	else:
		for cand_info: Dictionary in cand_list:
			candidate_list_vbox.add_child(_create_candidate_card(cand_info))


func _create_employee_card(info: Dictionary) -> PanelContainer:
	var card: PanelContainer = PanelContainer.new()
	card.add_theme_stylebox_override("panel", _make_box(Color("#1d2638"), Color("#3b4c6b"), 1, 3, 6, 4))

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 3)
	card.add_child(vbox)

	var emp_id: String = str(info["id"])
	var morale: float = float(info["morale"])
	var revealed: bool = bool(info["honesty_revealed"])
	var honesty_val: float = float(info["honesty"])
	var cur_salary: float = float(info["daily_salary"])
	var workload_i: int = int(info["workload"])
	var wl_names: PackedStringArray = PackedStringArray(["Nhẹ", "Thường", "Ép việc"])
	var wl_text: String = wl_names[clampi(workload_i, 0, 2)]

	var top_lbl: Label = Label.new()
	top_lbl.add_theme_font_size_override("font_size", 9)
	top_lbl.text = "%s (%s) — Lương: %s/ngày | KN: %d | ST: %d | Tinh thần: %d | Trung thực: %s" % [
		str(info["name"]),
		str(info["role_display"]),
		EconomyEngine.format_vnd(cur_salary, true),
		int(info["skill"]),
		int(info["creativity"]),
		int(morale),
		str(info["honesty_text"]),
	]
	if revealed and honesty_val < 50.0:
		top_lbl.add_theme_color_override("font_color", Color("#f87171"))
	elif morale < 40.0:
		top_lbl.add_theme_color_override("font_color", Color("#fbbf24"))
	else:
		top_lbl.add_theme_color_override("font_color", Color("#f1f5f9"))
	top_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(top_lbl)

	var btn_row: HBoxContainer = HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 4)
	vbox.add_child(btn_row)

	var raise_btn: Button = _make_small_btn("+100k Lương", Color("#1e40af"))
	raise_btn.pressed.connect(func() -> void:
		_emit_result_toast(HRManager.adjust_salary(emp_id, cur_salary + 100000.0))
		refresh_ui()
	)
	btn_row.add_child(raise_btn)

	var bonus_btn: Button = _make_small_btn("Thưởng 600k", Color("#15803d"))
	bonus_btn.disabled = (EconomyEngine.cash < 600000.0)
	bonus_btn.pressed.connect(func() -> void:
		_emit_result_toast(HRManager.give_bonus(emp_id, 600000.0))
		refresh_ui()
	)
	btn_row.add_child(bonus_btn)

	var wl_btn: Button = _make_small_btn("Chế độ: %s" % wl_text, Color("#475569"))
	wl_btn.pressed.connect(func() -> void:
		var next_wl: int = (workload_i + 1) % 3
		_emit_result_toast(HRManager.set_workload(emp_id, next_wl))
		refresh_ui()
	)
	btn_row.add_child(wl_btn)

	var fire_btn: Button = _make_small_btn("Sa thải", Color("#991b1b"))
	fire_btn.pressed.connect(func() -> void:
		_emit_result_toast(HRManager.fire_employee(emp_id))
		refresh_ui()
	)
	btn_row.add_child(fire_btn)

	return card


func _create_candidate_card(info: Dictionary) -> PanelContainer:
	var card: PanelContainer = PanelContainer.new()
	card.add_theme_stylebox_override("panel", _make_box(Color("#192231"), Color("#334155"), 1, 3, 6, 4))

	var hbox: HBoxContainer = HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 6)
	card.add_child(hbox)

	var cand_id: String = str(info["id"])
	var daily_sal: float = float(info["daily_salary"])
	var sign_fee: float = snappedf(daily_sal * 0.5, 10000.0)

	var lbl: Label = Label.new()
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.add_theme_font_size_override("font_size", 9)
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.text = "%s (%s) — KN: %d | ST: %d | Tính cách: %s | Lương: %s/ngày | Trung thực: ??" % [
		str(info["name"]),
		str(info["role_display"]),
		int(info["skill"]),
		int(info["creativity"]),
		str(info["trait"]),
		EconomyEngine.format_vnd(daily_sal, true),
	]
	hbox.add_child(lbl)

	var hire_btn: Button = _make_small_btn("Tuyển (%s)" % EconomyEngine.format_vnd(sign_fee, true), Color("#0f766e"))
	hire_btn.custom_minimum_size = Vector2(92.0, 24.0)
	hire_btn.disabled = (
		HRManager.get_employee_count() >= EconomyEngine.max_employees
		or EconomyEngine.cash < sign_fee
	)
	hire_btn.pressed.connect(func() -> void:
		_emit_result_toast(HRManager.hire_candidate(cand_id))
		refresh_ui()
	)
	hbox.add_child(hire_btn)

	return card


func _on_audit_pressed() -> void:
	var res: Dictionary = HRManager.run_inventory_audit()
	_emit_result_toast(res)
	refresh_ui()


func _on_refresh_candidates_pressed() -> void:
	var res: Dictionary = HRManager.refresh_candidates(4, true)
	_emit_result_toast(res)
	refresh_ui()


# ==============================================================================
# TAB 4: TÀI CHÍNH & VAY
# ==============================================================================

func _refresh_tab_finance() -> void:
	var inv_val: float = EconomyEngine.get_inventory_value()
	var net_worth: float = EconomyEngine.get_net_worth()
	var payroll: float = HRManager.get_total_daily_payroll()
	var daily_interest: float = snappedf(EconomyEngine.loan_balance * EconomyEngine.loan_daily_interest_rate, 1000.0)
	var burn_rate: float = EconomyEngine.get_fixed_daily_burn_rate()

	finance_summary_label.text = "Tiền mặt: %s  |  Tồn kho: %s  |  Tài sản ròng: %s" % [
		EconomyEngine.format_vnd(EconomyEngine.cash, true),
		EconomyEngine.format_vnd(inv_val, true),
		EconomyEngine.format_vnd(net_worth, true),
	]

	burn_rate_label.text = (
		"CHI PHÍ CỐ ĐỊNH MỖI NGÀY: %s/ngày\n"
		+ "• Thuê mặt bằng: %s  |  Điện nước: %s  |  Lương nhân viên: %s  |  Lãi vay: %s"
	) % [
		EconomyEngine.format_vnd(burn_rate),
		EconomyEngine.format_vnd(EconomyEngine.get_effective_daily_rent(), true),
		EconomyEngine.format_vnd(EconomyEngine.get_effective_daily_utilities(), true),
		EconomyEngine.format_vnd(payroll, true),
		EconomyEngine.format_vnd(daily_interest, true),
	]

	loan_status_label.text = "Dư nợ vay hiện tại: %s / %s  |  Lãi suất: %.0f%%/ngày (%s/ngày)" % [
		EconomyEngine.format_vnd(EconomyEngine.loan_balance),
		EconomyEngine.format_vnd(EconomyEngine.MAX_LOAN_LIMIT, true),
		EconomyEngine.loan_daily_interest_rate * 100.0,
		EconomyEngine.format_vnd(daily_interest, true),
	]
	loan_status_label.add_theme_color_override(
		"font_color", Color("#f87171") if EconomyEngine.loan_balance > 0.0 else Color("#cbd5e1")
	)

	borrow_100_btn.disabled = (EconomyEngine.loan_balance + 2500000.0 > EconomyEngine.MAX_LOAN_LIMIT)
	borrow_250_btn.disabled = (EconomyEngine.loan_balance + 6000000.0 > EconomyEngine.MAX_LOAN_LIMIT)
	borrow_500_btn.disabled = (EconomyEngine.loan_balance + 12500000.0 > EconomyEngine.MAX_LOAN_LIMIT)

	repay_100_btn.disabled = (EconomyEngine.loan_balance <= 0.0 or EconomyEngine.cash < minf(2500000.0, EconomyEngine.loan_balance))
	repay_250_btn.disabled = (EconomyEngine.loan_balance <= 0.0 or EconomyEngine.cash < minf(6000000.0, EconomyEngine.loan_balance))
	repay_all_btn.disabled = (EconomyEngine.loan_balance <= 0.0 or EconomyEngine.cash < EconomyEngine.loan_balance)

	liquidate_10_btn.disabled = (EconomyEngine.inventory_units <= 0)
	liquidate_all_btn.disabled = (EconomyEngine.inventory_units <= 0)


func _do_loan(amount: float) -> void:
	_emit_result_toast(EconomyEngine.take_emergency_loan(amount))
	refresh_ui()


func _do_repay(amount: float) -> void:
	_emit_result_toast(EconomyEngine.repay_loan(amount))
	refresh_ui()


func _do_liquidate(qty: int) -> void:
	_emit_result_toast(EconomyEngine.liquidate_inventory(qty))
	refresh_ui()


# ==============================================================================
# HÀM HỖ TRỢ GIAO DIỆN
# ==============================================================================

func _emit_result_toast(res: Dictionary) -> void:
	var ok: bool = bool(res.get("success", false))
	var msg: String = str(res.get("message", ""))
	if not msg.is_empty():
		EventBus.notification_pushed.emit(msg, "success" if ok else "warn")


func _clear_children(container: Node) -> void:
	for child: Node in container.get_children():
		child.queue_free()


func _make_small_btn(label_text: String, bg_col: Color) -> Button:
	var btn: Button = Button.new()
	btn.text = label_text
	btn.custom_minimum_size = Vector2(0.0, 22.0)
	btn.add_theme_font_size_override("font_size", 8)
	_style_button(btn, bg_col, bg_col.lightened(0.14), bg_col.darkened(0.15), bg_col.lightened(0.35))
	return btn


func _highlight_selected(btn: Button, is_active: bool) -> void:
	if is_active:
		_style_button(btn, Color("#1d4ed8"), Color("#2563eb"), Color("#1e40af"), Color("#93c5fd"))
	else:
		_style_button(btn, Color("#1e293b"), Color("#334155"), Color("#0f172a"), Color("#475569"))


func _apply_styles() -> void:
	window_panel.add_theme_stylebox_override("panel", _make_box(Color("#121824f5"), Color("#4c6085"), 2, 6, 10, 8))
	tabs.add_theme_stylebox_override("panel", _make_box(Color("#0f1520"), Color("#334155"), 1, 4, 8, 6))

	_style_button(report_btn, Color("#b45309"), Color("#d97706"), Color("#92400e"), Color("#fcd34d"))
	_style_button(close_btn, Color("#991b1b"), Color("#b91c1c"), Color("#7f1d1d"), Color("#fca5a5"))
	_style_button(price_minus_btn, Color("#334155"), Color("#475569"), Color("#1e293b"), Color("#64748b"))
	_style_button(price_plus_btn, Color("#334155"), Color("#475569"), Color("#1e293b"), Color("#64748b"))
	_style_button(buy_confirm_btn, Color("#15803d"), Color("#16a34a"), Color("#166534"), Color("#86efac"))
	_style_button(upgrade_quality_btn, Color("#0369a1"), Color("#0284c7"), Color("#075985"), Color("#7dd3fc"))
	_style_button(upgrade_tier_btn, Color("#7c3aed"), Color("#8b5cf6"), Color("#6d28d9"), Color("#c4b5fd"))

	_style_button(ad_off_btn, Color("#7f1d1d"), Color("#991b1b"), Color("#450a0a"), Color("#fca5a5"))
	_style_button(ad_minus_btn, Color("#334155"), Color("#475569"), Color("#1e293b"), Color("#64748b"))
	_style_button(ad_plus_btn, Color("#334155"), Color("#475569"), Color("#1e293b"), Color("#64748b"))
	_style_button(refresh_diy_btn, Color("#b45309"), Color("#d97706"), Color("#92400e"), Color("#fcd34d"))
	_style_button(refresh_pro_btn, Color("#0f766e"), Color("#0d9488"), Color("#115e59"), Color("#5eead4"))

	_style_button(audit_btn, Color("#b45309"), Color("#d97706"), Color("#92400e"), Color("#fcd34d"))
	_style_button(refresh_cand_btn, Color("#1d4ed8"), Color("#2563eb"), Color("#1e40af"), Color("#93c5fd"))

	_style_button(borrow_100_btn, Color("#b45309"), Color("#d97706"), Color("#92400e"), Color("#fcd34d"))
	_style_button(borrow_250_btn, Color("#b45309"), Color("#d97706"), Color("#92400e"), Color("#fcd34d"))
	_style_button(borrow_500_btn, Color("#9a3412"), Color("#c2410c"), Color("#7c2d12"), Color("#fdba74"))
	_style_button(repay_100_btn, Color("#15803d"), Color("#16a34a"), Color("#166534"), Color("#86efac"))
	_style_button(repay_250_btn, Color("#15803d"), Color("#16a34a"), Color("#166534"), Color("#86efac"))
	_style_button(repay_all_btn, Color("#0f766e"), Color("#0d9488"), Color("#115e59"), Color("#5eead4"))
	_style_button(liquidate_10_btn, Color("#7f1d1d"), Color("#991b1b"), Color("#450a0a"), Color("#fca5a5"))
	_style_button(liquidate_all_btn, Color("#7f1d1d"), Color("#991b1b"), Color("#450a0a"), Color("#fca5a5"))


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
	btn.add_theme_stylebox_override("normal", _make_box(normal_col, border_col, 1, 3, 6, 3))
	btn.add_theme_stylebox_override("hover", _make_box(hover_col, border_col, 1, 3, 6, 3))
	btn.add_theme_stylebox_override("pressed", _make_box(press_col, border_col, 1, 3, 6, 3))
	btn.add_theme_stylebox_override("disabled", _make_box(Color("#1f2937aa"), Color("#475569"), 1, 3, 6, 3))
	btn.add_theme_color_override("font_color", Color("#ffffff"))
	btn.add_theme_color_override("font_disabled_color", Color("#94a3b8"))
