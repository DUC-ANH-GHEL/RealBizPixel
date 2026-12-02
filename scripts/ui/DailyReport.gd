class_name DailyReportUI
extends Control
## Báo Cáo Kết Quả Kinh Doanh 2 cột hiện đại (Landscape 640x360, Safe Area Mobile).
## Tách bạch hoàn toàn:
## - Dòng tiền kinh doanh Hôm nay (Doanh thu, Giá vốn, Quảng cáo, Hoàn đơn)
## - Kỳ thanh toán Cuối Tháng (chu kỳ 15 ngày: Thuê nhà, Điện nước, Lương nhân viên — KHÔNG trừ mỗi đêm!)

signal next_day_confirmed()

var _is_bankrupt_report: bool = false

@onready var report_panel: PanelContainer = $ReportPanel

# Header & 4 ô chỉ số nhanh
var _title_lbl: Label = null
var _season_lbl: Label = null
var _market_lbl: Label = null
var _kpi_rev: Label = null
var _kpi_profit: Label = null
var _kpi_cash: Label = null
var _kpi_stock: Label = null

# Cột trái: Phễu quảng cáo & bán hàng
var _f1_lbl: Label = null
var _f1_bar: ProgressBar = null
var _f2_lbl: Label = null
var _f2_bar: ProgressBar = null
var _f3_lbl: Label = null
var _f3_bar: ProgressBar = null
var _f4_lbl: Label = null
var _f4_bar: ProgressBar = null
var _funnel_summary_lbl: Label = null

# Cột phải: Dòng tiền hôm nay & Kỳ thanh toán cuối tháng
var _pnl_rev_lbl: Label = null
var _pnl_cogs_lbl: Label = null
var _pnl_ads_lbl: Label = null
var _pnl_ret_lbl: Label = null
var _pnl_total_lbl: Label = null
var _monthly_hdr_lbl: Label = null
var _monthly_body_lbl: Label = null

# Gợi ý & nút đóng
var _tip_lbl: Label = null
var _next_btn: Button = null


func _ready() -> void:
	_build_report_ui()
	_apply_safe_area()
	get_viewport().size_changed.connect(_apply_safe_area)


func _apply_safe_area() -> void:
	if report_panel == null:
		return
	var insets: Dictionary = GameManager.get_safe_area_insets()
	var vp_size: Vector2 = get_viewport_rect().size
	var avail_w: float = maxf(480.0, vp_size.x - float(insets["left"]) - float(insets["right"]) - 18.0)
	var avail_h: float = maxf(290.0, vp_size.y - float(insets["top"]) - float(insets["bottom"]) - 14.0)
	var half_w: float = minf(304.0, avail_w * 0.5)
	var half_h: float = minf(168.0, avail_h * 0.5)
	report_panel.offset_left = -half_w
	report_panel.offset_right = half_w
	report_panel.offset_top = -half_h
	report_panel.offset_bottom = half_h


func _build_report_ui() -> void:
	for ch: Node in report_panel.get_children():
		ch.queue_free()

	report_panel.clip_contents = true
	report_panel.add_theme_stylebox_override("panel", _make_box(Color("#0f172afa"), Color("#38bdf8"), 2, 10, 0, 0))

	var root_v: VBoxContainer = VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 6)
	report_panel.add_child(root_v)

	# --- HEADER ---
	var hdr_p: PanelContainer = PanelContainer.new()
	hdr_p.add_theme_stylebox_override("panel", _make_box(Color("#162033"), Color("#2a3a54"), 1, 0, 10, 6))
	root_v.add_child(hdr_p)

	var hdr: HBoxContainer = HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 8)
	hdr_p.add_child(hdr)

	_title_lbl = Label.new()
	_title_lbl.add_theme_font_size_override("font_size", 11)
	_title_lbl.add_theme_color_override("font_color", Color("#fef08a"))
	hdr.add_child(_title_lbl)

	_season_lbl = Label.new()
	_season_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_season_lbl.clip_text = true
	_season_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_season_lbl.add_theme_font_size_override("font_size", 9)
	_season_lbl.add_theme_color_override("font_color", Color("#bae6fd"))
	hdr.add_child(_season_lbl)

	_market_lbl = Label.new()
	_market_lbl.add_theme_font_size_override("font_size", 9)
	_market_lbl.add_theme_color_override("font_color", Color("#94a3b8"))
	hdr.add_child(_market_lbl)

	# --- BODY MARGIN ---
	var body_m: MarginContainer = MarginContainer.new()
	body_m.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_m.add_theme_constant_override("margin_left", 8)
	body_m.add_theme_constant_override("margin_right", 8)
	body_m.add_theme_constant_override("margin_bottom", 8)
	root_v.add_child(body_m)

	var body_v: VBoxContainer = VBoxContainer.new()
	body_v.add_theme_constant_override("separation", 6)
	body_m.add_child(body_v)

	# 4 Ô CHỈ SỐ NHANH
	var kpi_row: HBoxContainer = HBoxContainer.new()
	kpi_row.add_theme_constant_override("separation", 6)
	body_v.add_child(kpi_row)
	_kpi_rev = _make_kpi_card(kpi_row, "DOANH THU HÔM NAY", Color("#4ade80"))
	_kpi_profit = _make_kpi_card(kpi_row, "LỜI / LỖ HÔM NAY", Color("#4ade80"))
	_kpi_cash = _make_kpi_card(kpi_row, "TIỀN MẶT HIỆN CÓ", Color("#38bdf8"))
	_kpi_stock = _make_kpi_card(kpi_row, "TỒN KHO & UY TÍN", Color("#fbbf24"))

	# NỘI DUNG 2 CỘT
	var cols: HBoxContainer = HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 8)
	body_v.add_child(cols)

	# CỘT TRÁI: PHỄU QUẢNG CÁO & ĐƠN HÀNG
	var c_left: PanelContainer = _make_card()
	cols.add_child(c_left)
	var vl: VBoxContainer = VBoxContainer.new()
	vl.add_theme_constant_override("separation", 5)
	c_left.add_child(vl)
	vl.add_child(_make_sec_title("1. PHỄU QUẢNG CÁO & ĐƠN HÀNG"))

	var f1: Dictionary = _make_funnel_row(vl, Color("#38bdf8"))
	_f1_lbl = f1["lbl"] as Label
	_f1_bar = f1["bar"] as ProgressBar
	var f2: Dictionary = _make_funnel_row(vl, Color("#60a5fa"))
	_f2_lbl = f2["lbl"] as Label
	_f2_bar = f2["bar"] as ProgressBar
	var f3: Dictionary = _make_funnel_row(vl, Color("#4ade80"))
	_f3_lbl = f3["lbl"] as Label
	_f3_bar = f3["bar"] as ProgressBar
	var f4: Dictionary = _make_funnel_row(vl, Color("#f87171"))
	_f4_lbl = f4["lbl"] as Label
	_f4_bar = f4["bar"] as ProgressBar

	var sp_l: Control = Control.new()
	sp_l.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vl.add_child(sp_l)

	_funnel_summary_lbl = Label.new()
	_funnel_summary_lbl.add_theme_font_size_override("font_size", 8)
	_funnel_summary_lbl.add_theme_color_override("font_color", Color("#cbd5e1"))
	_funnel_summary_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vl.add_child(_funnel_summary_lbl)

	# CỘT PHẢI: DÒNG TIỀN HÔM NAY & KỲ THANH TOÁN CUỐI THÁNG
	var c_right: PanelContainer = _make_card()
	cols.add_child(c_right)
	var vr: VBoxContainer = VBoxContainer.new()
	vr.add_theme_constant_override("separation", 4)
	c_right.add_child(vr)
	vr.add_child(_make_sec_title("2. DÒNG TIỀN HÔM NAY"))

	_pnl_rev_lbl = _make_pnl_line(vr, Color("#4ade80"))
	_pnl_cogs_lbl = _make_pnl_line(vr, Color("#cbd5e1"))
	_pnl_ads_lbl = _make_pnl_line(vr, Color("#fca5a5"))
	_pnl_ret_lbl = _make_pnl_line(vr, Color("#fca5a5"))

	var tot_p: PanelContainer = PanelContainer.new()
	tot_p.add_theme_stylebox_override("panel", _make_box(Color("#0d1a2d"), Color("#22c55e88"), 1, 5, 6, 4))
	vr.add_child(tot_p)
	_pnl_total_lbl = Label.new()
	_pnl_total_lbl.add_theme_font_size_override("font_size", 9)
	tot_p.add_child(_pnl_total_lbl)

	var m_box: PanelContainer = PanelContainer.new()
	m_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	m_box.add_theme_stylebox_override("panel", _make_box(Color("#1a1829"), Color("#a78bfa88"), 1, 6, 7, 5))
	vr.add_child(m_box)
	var mv: VBoxContainer = VBoxContainer.new()
	mv.add_theme_constant_override("separation", 2)
	m_box.add_child(mv)
	_monthly_hdr_lbl = Label.new()
	_monthly_hdr_lbl.add_theme_font_size_override("font_size", 8)
	_monthly_hdr_lbl.add_theme_color_override("font_color", Color("#c4b5fd"))
	mv.add_child(_monthly_hdr_lbl)
	_monthly_body_lbl = Label.new()
	_monthly_body_lbl.add_theme_font_size_override("font_size", 8)
	_monthly_body_lbl.add_theme_color_override("font_color", Color("#e2e8f0"))
	_monthly_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mv.add_child(_monthly_body_lbl)

	# GỢI Ý & NÚT TIẾP TỤC
	var foot_p: PanelContainer = PanelContainer.new()
	foot_p.add_theme_stylebox_override("panel", _make_box(Color("#231b12"), Color("#f59e0b88"), 1, 7, 8, 5))
	body_v.add_child(foot_p)
	var fh: HBoxContainer = HBoxContainer.new()
	fh.add_theme_constant_override("separation", 8)
	foot_p.add_child(fh)

	_tip_lbl = Label.new()
	_tip_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tip_lbl.add_theme_font_size_override("font_size", 8)
	_tip_lbl.add_theme_color_override("font_color", Color("#fde68a"))
	_tip_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fh.add_child(_tip_lbl)

	_next_btn = Button.new()
	_next_btn.text = "Tiếp tục kinh doanh"
	_next_btn.custom_minimum_size = Vector2(124.0, 26.0)
	_next_btn.add_theme_font_size_override("font_size", 9)
	_style_btn(_next_btn, Color("#15803d"), Color("#16a34a"), Color("#166534"), Color("#86efac"))
	_next_btn.pressed.connect(_on_next_day_pressed)
	fh.add_child(_next_btn)


func show_report(data: Dictionary) -> void:
	if _title_lbl == null:
		return

	var day_num: int = int(data.get("day", GameManager.current_day))
	_is_bankrupt_report = bool(data.get("is_bankrupt", false))
	var sinfo: Dictionary = EconomyEngine.get_season_info(day_num)
	var ev_name: String = str(sinfo.get("event_name", ""))
	var season_str: String = "%s • %s" % [str(sinfo["season_name"]), ev_name] if not ev_name.is_empty() else str(sinfo["season_name"])

	_title_lbl.text = "BÁO CÁO KINH DOANH — NGÀY %d" % day_num
	_season_lbl.text = "(%s)" % season_str
	_market_lbl.text = "Sức mua: %.0f%%" % (float(data.get("market_demand", 1.0)) * 100.0)

	var rev: float = float(data.get("gross_revenue", 0.0))
	var cogs: float = float(data.get("cogs", 0.0))
	var ad_spend: float = float(data.get("ad_spend", 0.0))
	var ret_loss: float = float(data.get("return_operating_loss", 0.0))
	var net_p: float = float(data.get("net_profit", 0.0))
	var end_cash: float = float(data.get("ending_cash", EconomyEngine.cash))
	var inv_u: int = int(data.get("inventory_units", EconomyEngine.inventory_units))
	var rep: float = float(data.get("brand_reputation", EconomyEngine.brand_reputation))

	_kpi_rev.text = "+%s" % EconomyEngine.format_vnd(rev, true)
	_kpi_profit.text = EconomyEngine.format_vnd_signed(net_p, true)
	_kpi_profit.add_theme_color_override("font_color", Color("#4ade80") if net_p >= 0.0 else Color("#f87171"))
	_kpi_cash.text = EconomyEngine.format_vnd(end_cash, true)
	_kpi_stock.text = "%d cái • %d điểm" % [inv_u, int(roundf(rep))]

	# Phễu
	var imp: int = int(data.get("impressions", 0))
	var visits: int = int(data.get("total_visits", 0))
	var ctr: float = float(data.get("effective_ctr", 0.0))
	var fulfilled: int = int(data.get("fulfilled_orders", 0))
	var cvr: float = float(data.get("effective_cvr", 0.0))
	var returned: int = int(data.get("returned_orders", 0))
	var completed: int = int(data.get("completed_orders", 0))
	var fat_pct: float = float(data.get("fatigue_ctr_mult", 1.0)) * 100.0

	_f1_lbl.text = "Tiếp cận (%s): %d lượt" % [EconomyEngine.format_vnd(ad_spend, true), imp]
	_f1_bar.value = 100.0 if imp > 0 else 0.0
	_f2_lbl.text = "Ghé xem (CTR %.1f%%): %d lượt" % [ctr, visits]
	_f2_bar.value = clampf(float(visits) * 3.0, 0.0, 100.0) if visits > 0 else 0.0
	_f3_lbl.text = "Khách đặt mua (CVR %.1f%%): %d đơn" % [cvr, fulfilled]
	_f3_bar.value = clampf(float(fulfilled) * 10.0, 0.0, 100.0) if fulfilled > 0 else 0.0
	_f4_lbl.text = "Hoàn / Bom hàng: %d đơn (-%s)" % [returned, EconomyEngine.format_vnd(ret_loss, true)]
	_f4_bar.value = clampf((float(returned) / float(maxi(1, fulfilled))) * 100.0, 0.0, 100.0) if returned > 0 else 0.0
	_funnel_summary_lbl.text = "Hoàn thành: %d đơn | Độ tươi mẫu quảng cáo: %.0f%%" % [completed, fat_pct]

	# Dòng tiền hôm nay & Kỳ cuối tháng
	_pnl_rev_lbl.text = "• Doanh thu bán hàng: +%s" % EconomyEngine.format_vnd(rev)
	_pnl_cogs_lbl.text = "• Giá vốn hàng bán: -%s" % EconomyEngine.format_vnd(cogs)
	_pnl_ads_lbl.text = "• Chi phí Quảng cáo: -%s" % EconomyEngine.format_vnd(ad_spend)
	_pnl_ret_lbl.text = "• Phí hoàn / bom hàng: -%s" % EconomyEngine.format_vnd(ret_loss)
	_pnl_total_lbl.text = "LỜI / LỖ HÔM NAY: %s" % EconomyEngine.format_vnd_signed(net_p)
	_pnl_total_lbl.add_theme_color_override("font_color", Color("#4ade80") if net_p >= 0.0 else Color("#f87171"))

	var is_bill: bool = bool(data.get("is_billing_day", false))
	var days_left: int = int(data.get("days_until_billing", EconomyEngine.get_days_until_billing(day_num)))
	var m_rent: float = float(data.get("monthly_rent_due", EconomyEngine.get_monthly_rent()))
	var m_util: float = float(data.get("monthly_utilities_due", EconomyEngine.get_monthly_utilities()))
	var m_pay: float = float(data.get("monthly_payroll_due", EconomyEngine.get_monthly_payroll()))
	var m_tot: float = m_rent + m_util + m_pay

	if is_bill:
		_monthly_hdr_lbl.text = "ĐÃ CHỐT KỲ THANH TOÁN CUỐI THÁNG HÔM NAY!"
		_monthly_hdr_lbl.add_theme_color_override("font_color", Color("#f87171"))
	else:
		_monthly_hdr_lbl.text = "KỲ THANH TOÁN CUỐI THÁNG (CÒN %d NGÀY — KHÔNG TRỪ HÔM NAY)" % days_left
		_monthly_hdr_lbl.add_theme_color_override("font_color", Color("#c4b5fd"))

	_monthly_body_lbl.text = "Thuê nhà: %s | Điện nước: %s | Lương: %s\nTổng cần chuẩn bị cuối tháng: %s" % [
		EconomyEngine.format_vnd(m_rent, true),
		EconomyEngine.format_vnd(m_util, true),
		EconomyEngine.format_vnd(m_pay, true),
		EconomyEngine.format_vnd(m_tot),
	]

	var hints_raw: Variant = data.get("diagnostic_hints", [])
	if hints_raw is Array and not (hints_raw as Array).is_empty():
		_tip_lbl.text = "Gợi ý: %s" % str((hints_raw as Array)[0])
	else:
		_tip_lbl.text = "Gợi ý: Theo dõi mùa vụ & giữ tiền mặt để chốt chi phí cuối tháng!"

	_next_btn.text = "Chơi lại từ đầu" if _is_bankrupt_report else "Tiếp tục kinh doanh"
	visible = true


func _on_next_day_pressed() -> void:
	visible = false
	next_day_confirmed.emit()


func _make_kpi_card(parent: HBoxContainer, title: String, val_col: Color) -> Label:
	var p: PanelContainer = PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.add_theme_stylebox_override("panel", _make_box(Color("#152033"), Color("#2c3e5a"), 1, 7, 7, 5))
	parent.add_child(p)
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 1)
	p.add_child(v)
	var tl: Label = Label.new()
	tl.text = title
	tl.add_theme_font_size_override("font_size", 7)
	tl.add_theme_color_override("font_color", Color("#94a3b8"))
	v.add_child(tl)
	var vl: Label = Label.new()
	vl.add_theme_font_size_override("font_size", 11)
	vl.add_theme_color_override("font_color", val_col)
	v.add_child(vl)
	return vl


func _make_funnel_row(parent: VBoxContainer, bar_col: Color) -> Dictionary:
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	parent.add_child(v)
	var l: Label = Label.new()
	l.add_theme_font_size_override("font_size", 8)
	l.add_theme_color_override("font_color", Color("#e2e8f0"))
	v.add_child(l)
	var b: ProgressBar = ProgressBar.new()
	b.max_value = 100.0
	b.show_percentage = false
	b.custom_minimum_size = Vector2(0.0, 5.0)
	var fill_sb: StyleBoxFlat = StyleBoxFlat.new()
	fill_sb.bg_color = bar_col
	fill_sb.set_corner_radius_all(3)
	b.add_theme_stylebox_override("fill", fill_sb)
	v.add_child(b)
	return {"lbl": l, "bar": b}


func _make_pnl_line(parent: VBoxContainer, col: Color) -> Label:
	var l: Label = Label.new()
	l.add_theme_font_size_override("font_size", 8)
	l.add_theme_color_override("font_color", col)
	parent.add_child(l)
	return l


func _make_card() -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	p.clip_contents = true
	p.add_theme_stylebox_override("panel", _make_box(Color("#152033"), Color("#2c3e5a"), 1, 8, 8, 7))
	return p


func _make_sec_title(txt: String) -> Label:
	var l: Label = Label.new()
	l.text = txt
	l.add_theme_font_size_override("font_size", 9)
	l.add_theme_color_override("font_color", Color("#93c5fd"))
	return l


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


func _style_btn(btn: Button, normal_col: Color, hover_col: Color, press_col: Color, border_col: Color) -> void:
	btn.add_theme_stylebox_override("normal", _make_box(normal_col, border_col, 1, 6, 8, 4))
	btn.add_theme_stylebox_override("hover", _make_box(hover_col, border_col, 1, 6, 8, 4))
	btn.add_theme_stylebox_override("pressed", _make_box(press_col, border_col, 1, 6, 8, 4))
	btn.add_theme_color_override("font_color", Color("#ffffff"))
