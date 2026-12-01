class_name BusinessDashboard
extends Control
## Bảng điều hành doanh nghiệp thiết kế 2 cột hiện đại (Landscape 640x360, Safe Area Mobile):
## - Cột trái: 4 nút chuyển mục rõ ràng + Hộp tóm tắt doanh thu/tồn kho hôm nay
## - Cột phải: Thẻ bố cục 2 cột trực quan (Cửa Hàng & Giá | Nhập Kho Hàng | Quảng Cáo 3 Kênh | Nhân Sự & Vốn)

signal closed()
signal open_report_requested()

var _selected_supplier: String = "standard"
var _selected_buy_qty: int = 10
var _updating_sliders: bool = false

@onready var window_panel: PanelContainer = $WindowPanel

var tabs: TabContainer = null
var _nav_buttons: Array[Button] = []

# Header
var _model_badge: Label = null
var _header_cash_label: Label = null
var _header_energy_label: Label = null
var _sidebar_today_label: Label = null

# Tab 0: Cửa Hàng & Giá
var _price_badge: Label = null
var _price_big_label: Label = null
var _price_detail_label: Label = null
var _price_margin_label: Label = null
var _price_slider: HSlider = null
var _quality_label: Label = null
var _quality_bar: ProgressBar = null
var _upgrade_quality_btn: Button = null
var _tier_label: Label = null
var _upgrade_tier_btn: Button = null
var _model_btns: Dictionary = {}

# Tab 1: Nhập Kho Hàng
var _sup_btns: Dictionary = {}
var _stock_cap_label: Label = null
var _stock_cap_bar: ProgressBar = null
var _qty_btns: Dictionary = {}
var _buy_confirm_btn: Button = null

# Tab 2: Quảng Cáo (3 Kênh Độc Lập)
var _ads_total_label: Label = null
var _ad_val_labels: Dictionary = {}
var _creative_info_label: Label = null
var _refresh_diy_btn: Button = null
var _refresh_pro_btn: Button = null

# Tab 3: Nhân Sự & Vốn
var _hr_title_label: Label = null
var _hr_list_vbox: VBoxContainer = null
var _fin_summary_label: Label = null
var _repay_all_btn: Button = null
var _liq_10_btn: Button = null
var _liq_all_btn: Button = null


func _ready() -> void:
	_build_dashboard_ui()
	_apply_safe_area()
	get_viewport().size_changed.connect(_apply_safe_area)

	EventBus.business_updated.connect(_on_state_changed)
	EventBus.hr_updated.connect(_on_state_changed)
	EventBus.cash_changed.connect(func(_c: float) -> void: _on_state_changed())
	EventBus.game_loaded.connect(_on_state_changed)
	refresh_ui()


func _apply_safe_area() -> void:
	if window_panel == null:
		return
	var insets: Dictionary = GameManager.get_safe_area_insets()
	var vp_size: Vector2 = get_viewport_rect().size
	var avail_w: float = maxf(480.0, vp_size.x - float(insets["left"]) - float(insets["right"]) - 18.0)
	var avail_h: float = maxf(290.0, vp_size.y - float(insets["top"]) - float(insets["bottom"]) - 14.0)
	var half_w: float = minf(304.0, avail_w * 0.5)
	var half_h: float = minf(168.0, avail_h * 0.5)
	window_panel.offset_left = -half_w
	window_panel.offset_right = half_w
	window_panel.offset_top = -half_h
	window_panel.offset_bottom = half_h


func _on_state_changed() -> void:
	if visible:
		refresh_ui()


func _switch_tab(idx: int) -> void:
	if tabs == null:
		return
	tabs.current_tab = clampi(idx, 0, 3)
	for i: int in range(_nav_buttons.size()):
		var active: bool = (i == tabs.current_tab)
		if active:
			_style_btn(_nav_buttons[i], Color("#2563eb"), Color("#3b82f6"), Color("#1d4ed8"), Color("#93c5fd"))
		else:
			_style_btn(_nav_buttons[i], Color("#1e293b"), Color("#334155"), Color("#0f172a"), Color("#334155"))


# ==============================================================================
# XÂY DỰNG GIAO DIỆN 2 CỘT CHUẨN MOCKUP
# ==============================================================================

func _build_dashboard_ui() -> void:
	window_panel.add_theme_stylebox_override("panel", _make_box(Color("#0f172afa"), Color("#38bdf8"), 2, 10, 0, 0))

	var root_vbox: VBoxContainer = VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 0)
	window_panel.add_child(root_vbox)

	# --- HEADER ---
	var header_panel: PanelContainer = PanelContainer.new()
	header_panel.add_theme_stylebox_override("panel", _make_box(Color("#162033"), Color("#2a3a54"), 1, 0, 10, 6))
	root_vbox.add_child(header_panel)

	var hdr: HBoxContainer = HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 8)
	header_panel.add_child(hdr)

	var title_lbl: Label = Label.new()
	title_lbl.text = "BẢNG ĐIỀU HÀNH"
	title_lbl.add_theme_font_size_override("font_size", 11)
	title_lbl.add_theme_color_override("font_color", Color("#fef08a"))
	hdr.add_child(title_lbl)

	_model_badge = Label.new()
	_model_badge.add_theme_font_size_override("font_size", 9)
	_model_badge.add_theme_color_override("font_color", Color("#bae6fd"))
	_model_badge.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(_model_badge)

	_header_cash_label = Label.new()
	_header_cash_label.add_theme_font_size_override("font_size", 10)
	_header_cash_label.add_theme_color_override("font_color", Color("#4ade80"))
	hdr.add_child(_header_cash_label)

	_header_energy_label = Label.new()
	_header_energy_label.add_theme_font_size_override("font_size", 10)
	_header_energy_label.add_theme_color_override("font_color", Color("#38bdf8"))
	hdr.add_child(_header_energy_label)

	var report_btn: Button = Button.new()
	report_btn.text = "Báo Cáo"
	report_btn.custom_minimum_size = Vector2(62.0, 24.0)
	report_btn.add_theme_font_size_override("font_size", 9)
	_style_btn(report_btn, Color("#b45309"), Color("#d97706"), Color("#92400e"), Color("#fde047"))
	report_btn.pressed.connect(func() -> void: open_report_requested.emit())
	hdr.add_child(report_btn)

	var close_btn: Button = Button.new()
	close_btn.text = "Đóng"
	close_btn.custom_minimum_size = Vector2(52.0, 24.0)
	close_btn.add_theme_font_size_override("font_size", 9)
	_style_btn(close_btn, Color("#991b1b"), Color("#b91c1c"), Color("#7f1d1d"), Color("#fca5a5"))
	close_btn.pressed.connect(func() -> void: closed.emit())
	hdr.add_child(close_btn)

	# --- BODY: SIDEBAR TRÁI + NỘI DUNG PHẢI ---
	var body_hbox: HBoxContainer = HBoxContainer.new()
	body_hbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_hbox.add_theme_constant_override("separation", 0)
	root_vbox.add_child(body_hbox)

	# SIDEBAR TRÁI
	var sidebar: PanelContainer = PanelContainer.new()
	sidebar.custom_minimum_size = Vector2(138.0, 0.0)
	sidebar.add_theme_stylebox_override("panel", _make_box(Color("#131c2e"), Color("#26354d"), 1, 0, 7, 8))
	body_hbox.add_child(sidebar)

	var side_vbox: VBoxContainer = VBoxContainer.new()
	side_vbox.add_theme_constant_override("separation", 6)
	sidebar.add_child(side_vbox)

	var nav_titles: Array[String] = [
		"Cửa Hàng & Giá",
		"Nhập Kho Hàng",
		"Quảng Cáo (3 Kênh)",
		"Nhân Sự & Vốn",
	]
	for i: int in range(nav_titles.size()):
		var nb: Button = Button.new()
		nb.text = nav_titles[i]
		nb.alignment = HORIZONTAL_ALIGNMENT_LEFT
		nb.custom_minimum_size = Vector2(0.0, 30.0)
		nb.add_theme_font_size_override("font_size", 9)
		var target_i: int = i
		nb.pressed.connect(func() -> void: _switch_tab(target_i))
		side_vbox.add_child(nb)
		_nav_buttons.append(nb)

	var spacer: Control = Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side_vbox.add_child(spacer)

	var today_card: PanelContainer = PanelContainer.new()
	today_card.add_theme_stylebox_override("panel", _make_box(Color("#0c1322"), Color("#334155"), 1, 6, 7, 6))
	side_vbox.add_child(today_card)
	_sidebar_today_label = Label.new()
	_sidebar_today_label.add_theme_font_size_override("font_size", 8)
	_sidebar_today_label.add_theme_color_override("font_color", Color("#cbd5e1"))
	_sidebar_today_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	today_card.add_child(_sidebar_today_label)

	# NỘI DUNG PHẢI (TabContainer ẩn thanh tab vì đã có Sidebar trái!)
	var content_margin: MarginContainer = MarginContainer.new()
	content_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content_margin.add_theme_constant_override("margin_left", 8)
	content_margin.add_theme_constant_override("margin_right", 8)
	content_margin.add_theme_constant_override("margin_top", 8)
	content_margin.add_theme_constant_override("margin_bottom", 8)
	body_hbox.add_child(content_margin)

	tabs = TabContainer.new()
	tabs.tabs_visible = false
	tabs.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	content_margin.add_child(tabs)

	_build_tab_shop()
	_build_tab_stock()
	_build_tab_ads()
	_build_tab_hr_finance()
	_switch_tab(0)


func _build_tab_shop() -> void:
	var grid: HBoxContainer = HBoxContainer.new()
	grid.add_theme_constant_override("separation", 8)
	tabs.add_child(grid)

	# CARD 1: ĐỊNH GIÁ BÁN
	var c1: PanelContainer = _make_card()
	grid.add_child(c1)
	var v1: VBoxContainer = VBoxContainer.new()
	v1.add_theme_constant_override("separation", 6)
	c1.add_child(v1)

	var h1: HBoxContainer = HBoxContainer.new()
	v1.add_child(h1)
	var t1: Label = _make_section_title("1. ĐỊNH GIÁ BÁN")
	t1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h1.add_child(t1)
	_price_badge = Label.new()
	_price_badge.add_theme_font_size_override("font_size", 8)
	h1.add_child(_price_badge)

	_price_big_label = Label.new()
	_price_big_label.add_theme_font_size_override("font_size", 18)
	_price_big_label.add_theme_color_override("font_color", Color("#ffffff"))
	v1.add_child(_price_big_label)

	var info_box: PanelContainer = PanelContainer.new()
	info_box.add_theme_stylebox_override("panel", _make_box(Color("#0e1626"), Color("#2d3c56"), 1, 6, 7, 6))
	v1.add_child(info_box)
	var iv: VBoxContainer = VBoxContainer.new()
	iv.add_theme_constant_override("separation", 3)
	info_box.add_child(iv)
	_price_detail_label = Label.new()
	_price_detail_label.add_theme_font_size_override("font_size", 9)
	_price_detail_label.add_theme_color_override("font_color", Color("#cbd5e1"))
	iv.add_child(_price_detail_label)
	_price_margin_label = Label.new()
	_price_margin_label.add_theme_font_size_override("font_size", 9)
	_price_margin_label.add_theme_color_override("font_color", Color("#4ade80"))
	iv.add_child(_price_margin_label)

	var sp1: Control = Control.new()
	sp1.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v1.add_child(sp1)

	var s_row: HBoxContainer = HBoxContainer.new()
	s_row.add_theme_constant_override("separation", 5)
	v1.add_child(s_row)
	var minus_b: Button = Button.new()
	minus_b.text = "-50k"
	minus_b.custom_minimum_size = Vector2(40.0, 26.0)
	minus_b.add_theme_font_size_override("font_size", 9)
	_style_btn(minus_b, Color("#334155"), Color("#475569"), Color("#1e293b"), Color("#64748b"))
	minus_b.pressed.connect(func() -> void: EconomyEngine.set_selling_price(EconomyEngine.selling_price - 50000.0))
	s_row.add_child(minus_b)

	_price_slider = HSlider.new()
	_price_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_price_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_price_slider.step = 50000.0
	_price_slider.value_changed.connect(func(v: float) -> void:
		if not _updating_sliders:
			EconomyEngine.set_selling_price(v)
	)
	s_row.add_child(_price_slider)

	var plus_b: Button = Button.new()
	plus_b.text = "+50k"
	plus_b.custom_minimum_size = Vector2(40.0, 26.0)
	plus_b.add_theme_font_size_override("font_size", 9)
	_style_btn(plus_b, Color("#334155"), Color("#475569"), Color("#1e293b"), Color("#64748b"))
	plus_b.pressed.connect(func() -> void: EconomyEngine.set_selling_price(EconomyEngine.selling_price + 50000.0))
	s_row.add_child(plus_b)

	var tip: Label = Label.new()
	tip.text = "Mẹo: Đặt gần giá thị trường để khách chốt đơn đều."
	tip.add_theme_font_size_override("font_size", 8)
	tip.add_theme_color_override("font_color", Color("#94a3b8"))
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v1.add_child(tip)

	# CARD 2: NÂNG CẤP & MÔ HÌNH
	var c2: PanelContainer = _make_card()
	grid.add_child(c2)
	var v2: VBoxContainer = VBoxContainer.new()
	v2.add_theme_constant_override("separation", 6)
	c2.add_child(v2)
	v2.add_child(_make_section_title("2. NÂNG CẤP & MỞ RỘNG"))

	_quality_label = Label.new()
	_quality_label.add_theme_font_size_override("font_size", 9)
	v2.add_child(_quality_label)
	_quality_bar = ProgressBar.new()
	_quality_bar.max_value = 100.0
	_quality_bar.show_percentage = false
	_quality_bar.custom_minimum_size = Vector2(0.0, 8.0)
	v2.add_child(_quality_bar)

	_upgrade_quality_btn = Button.new()
	_upgrade_quality_btn.custom_minimum_size = Vector2(0.0, 26.0)
	_upgrade_quality_btn.add_theme_font_size_override("font_size", 9)
	_style_btn(_upgrade_quality_btn, Color("#0369a1"), Color("#0284c7"), Color("#075985"), Color("#7dd3fc"))
	_upgrade_quality_btn.pressed.connect(func() -> void:
		_emit_toast(EconomyEngine.upgrade_product_quality())
		refresh_ui()
	)
	v2.add_child(_upgrade_quality_btn)

	_tier_label = Label.new()
	_tier_label.add_theme_font_size_override("font_size", 9)
	_tier_label.add_theme_color_override("font_color", Color("#cbd5e1"))
	v2.add_child(_tier_label)

	_upgrade_tier_btn = Button.new()
	_upgrade_tier_btn.custom_minimum_size = Vector2(0.0, 26.0)
	_upgrade_tier_btn.add_theme_font_size_override("font_size", 9)
	_style_btn(_upgrade_tier_btn, Color("#6d28d9"), Color("#7c3aed"), Color("#5b21b6"), Color("#c4b5fd"))
	_upgrade_tier_btn.pressed.connect(func() -> void:
		_emit_toast(EconomyEngine.upgrade_business_tier())
		refresh_ui()
	)
	v2.add_child(_upgrade_tier_btn)

	var sp2: Control = Control.new()
	sp2.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v2.add_child(sp2)

	v2.add_child(_make_section_title("CHUYỂN MÔ HÌNH KINH DOANH"))
	var m_row: HBoxContainer = HBoxContainer.new()
	m_row.add_theme_constant_override("separation", 4)
	v2.add_child(m_row)
	for mid: String in ["ecommerce_retail", "agency_software", "fnb_physical"]:
		var mb: Button = Button.new()
		mb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mb.custom_minimum_size = Vector2(0.0, 24.0)
		mb.add_theme_font_size_override("font_size", 8)
		var target_mid: String = mid
		mb.pressed.connect(func() -> void:
			_emit_toast(EconomyEngine.unlock_or_switch_business_model(target_mid))
			refresh_ui()
		)
		m_row.add_child(mb)
		_model_btns[mid] = mb


func _build_tab_stock() -> void:
	var grid: HBoxContainer = HBoxContainer.new()
	grid.add_theme_constant_override("separation", 8)
	tabs.add_child(grid)

	# CARD 1: CHỌN NGUỒN HÀNG
	var c1: PanelContainer = _make_card()
	grid.add_child(c1)
	var v1: VBoxContainer = VBoxContainer.new()
	v1.add_theme_constant_override("separation", 6)
	c1.add_child(v1)
	v1.add_child(_make_section_title("1. CHỌN NGUỒN HÀNG"))

	for sid: String in ["budget", "standard", "premium"]:
		var sinfo: Dictionary = EconomyEngine.SUPPLIERS[sid] as Dictionary
		var sb_btn: Button = Button.new()
		sb_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		sb_btn.custom_minimum_size = Vector2(0.0, 52.0)
		sb_btn.add_theme_font_size_override("font_size", 9)
		sb_btn.text = "%s\nGiá vốn: %s | Chất lượng: %.0f/100" % [
			str(sinfo["name"]),
			EconomyEngine.format_vnd(float(sinfo["unit_cost"]), true),
			float(sinfo["quality"]),
		]
		var target_sid: String = sid
		sb_btn.pressed.connect(func() -> void:
			_selected_supplier = target_sid
			refresh_ui()
		)
		v1.add_child(sb_btn)
		_sup_btns[sid] = sb_btn

	# CARD 2: SỐ LƯỢNG & THANH TOÁN
	var c2: PanelContainer = _make_card()
	grid.add_child(c2)
	var v2: VBoxContainer = VBoxContainer.new()
	v2.add_theme_constant_override("separation", 8)
	c2.add_child(v2)
	v2.add_child(_make_section_title("2. SỐ LƯỢNG & THANH TOÁN"))

	_stock_cap_label = Label.new()
	_stock_cap_label.add_theme_font_size_override("font_size", 9)
	v2.add_child(_stock_cap_label)
	_stock_cap_bar = ProgressBar.new()
	_stock_cap_bar.max_value = 100.0
	_stock_cap_bar.show_percentage = false
	_stock_cap_bar.custom_minimum_size = Vector2(0.0, 10.0)
	v2.add_child(_stock_cap_bar)

	var q_row: HBoxContainer = HBoxContainer.new()
	q_row.add_theme_constant_override("separation", 6)
	v2.add_child(q_row)
	for q: int in [5, 10, 25]:
		var qb: Button = Button.new()
		qb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		qb.custom_minimum_size = Vector2(0.0, 30.0)
		qb.add_theme_font_size_override("font_size", 9)
		qb.text = "%d sản phẩm" % q
		var target_q: int = q
		qb.pressed.connect(func() -> void:
			_selected_buy_qty = target_q
			refresh_ui()
		)
		q_row.add_child(qb)
		_qty_btns[q] = qb

	var sp: Control = Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v2.add_child(sp)

	_buy_confirm_btn = Button.new()
	_buy_confirm_btn.custom_minimum_size = Vector2(0.0, 38.0)
	_buy_confirm_btn.add_theme_font_size_override("font_size", 10)
	_style_btn(_buy_confirm_btn, Color("#15803d"), Color("#16a34a"), Color("#166534"), Color("#86efac"))
	_buy_confirm_btn.pressed.connect(func() -> void:
		_emit_toast(EconomyEngine.buy_inventory(_selected_supplier, _selected_buy_qty))
		refresh_ui()
	)
	v2.add_child(_buy_confirm_btn)


func _build_tab_ads() -> void:
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	tabs.add_child(v)

	_ads_total_label = Label.new()
	_ads_total_label.add_theme_font_size_override("font_size", 9)
	_ads_total_label.add_theme_color_override("font_color", Color("#4ade80"))
	v.add_child(_ads_total_label)

	# 3 THẺ KÊNH QUẢNG CÁO ĐỘC LẬP ĐẶT SONG SONG!
	var ch_row: HBoxContainer = HBoxContainer.new()
	ch_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ch_row.add_theme_constant_override("separation", 8)
	v.add_child(ch_row)

	var ch_meta: Array[Dictionary] = [
		{"id": "social_feed", "title": "Mạng xã hội", "sub": "Ổn định • Giá vừa", "col": Color("#38bdf8")},
		{"id": "short_video", "title": "Video ngắn", "sub": "Rẻ • Dễ bão hòa", "col": Color("#fbbf24")},
		{"id": "search_ads", "title": "Tìm kiếm", "sub": "Đắt • Chốt đơn cao", "col": Color("#4ade80")},
	]
	for cm: Dictionary in ch_meta:
		var cid: String = str(cm["id"])
		var card: PanelContainer = _make_card()
		ch_row.add_child(card)
		var cv: VBoxContainer = VBoxContainer.new()
		cv.add_theme_constant_override("separation", 5)
		card.add_child(cv)

		var tl: Label = Label.new()
		tl.text = str(cm["title"])
		tl.add_theme_font_size_override("font_size", 10)
		tl.add_theme_color_override("font_color", cm["col"] as Color)
		cv.add_child(tl)

		var sl: Label = Label.new()
		sl.text = str(cm["sub"])
		sl.add_theme_font_size_override("font_size", 8)
		sl.add_theme_color_override("font_color", Color("#94a3b8"))
		cv.add_child(sl)

		var val_l: Label = Label.new()
		val_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		val_l.size_flags_vertical = Control.SIZE_EXPAND_FILL
		val_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		val_l.add_theme_font_size_override("font_size", 14)
		val_l.add_theme_color_override("font_color", Color("#ffffff"))
		cv.add_child(val_l)
		_ad_val_labels[cid] = val_l

		var b_row: HBoxContainer = HBoxContainer.new()
		b_row.add_theme_constant_override("separation", 4)
		cv.add_child(b_row)

		var b_minus: Button = Button.new()
		b_minus.text = "-100k"
		b_minus.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b_minus.custom_minimum_size = Vector2(0.0, 26.0)
		b_minus.add_theme_font_size_override("font_size", 8)
		_style_btn(b_minus, Color("#334155"), Color("#475569"), Color("#1e293b"), Color("#64748b"))
		b_minus.pressed.connect(func() -> void:
			EconomyEngine.set_channel_ad_budget(cid, EconomyEngine.get_channel_ad_budget(cid) - 100000.0)
		)
		b_row.add_child(b_minus)

		var b_plus: Button = Button.new()
		b_plus.text = "+100k"
		b_plus.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b_plus.custom_minimum_size = Vector2(0.0, 26.0)
		b_plus.add_theme_font_size_override("font_size", 8)
		_style_btn(b_plus, Color("#1d4ed8"), Color("#2563eb"), Color("#1e40af"), Color("#93c5fd"))
		b_plus.pressed.connect(func() -> void:
			EconomyEngine.set_channel_ad_budget(cid, EconomyEngine.get_channel_ad_budget(cid) + 100000.0)
		)
		b_row.add_child(b_plus)

	# THANH ĐỔI MẪU QUẢNG CÁO
	var cr_card: PanelContainer = PanelContainer.new()
	cr_card.add_theme_stylebox_override("panel", _make_box(Color("#152033"), Color("#334155"), 1, 6, 8, 6))
	v.add_child(cr_card)
	var cr_h: HBoxContainer = HBoxContainer.new()
	cr_h.add_theme_constant_override("separation", 6)
	cr_card.add_child(cr_h)

	_creative_info_label = Label.new()
	_creative_info_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_creative_info_label.add_theme_font_size_override("font_size", 8)
	_creative_info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cr_h.add_child(_creative_info_label)

	_refresh_diy_btn = Button.new()
	_refresh_diy_btn.custom_minimum_size = Vector2(118.0, 26.0)
	_refresh_diy_btn.add_theme_font_size_override("font_size", 8)
	_style_btn(_refresh_diy_btn, Color("#b45309"), Color("#d97706"), Color("#92400e"), Color("#fde047"))
	_refresh_diy_btn.pressed.connect(func() -> void:
		_emit_toast(EconomyEngine.refresh_ad_creative("diy"))
		refresh_ui()
	)
	cr_h.add_child(_refresh_diy_btn)

	_refresh_pro_btn = Button.new()
	_refresh_pro_btn.custom_minimum_size = Vector2(118.0, 26.0)
	_refresh_pro_btn.add_theme_font_size_override("font_size", 8)
	_style_btn(_refresh_pro_btn, Color("#0369a1"), Color("#0284c7"), Color("#075985"), Color("#7dd3fc"))
	_refresh_pro_btn.pressed.connect(func() -> void:
		_emit_toast(EconomyEngine.refresh_ad_creative("pro"))
		refresh_ui()
	)
	cr_h.add_child(_refresh_pro_btn)


func _build_tab_hr_finance() -> void:
	var grid: HBoxContainer = HBoxContainer.new()
	grid.add_theme_constant_override("separation", 8)
	tabs.add_child(grid)

	# CARD 1: NHÂN SỰ
	var c1: PanelContainer = _make_card()
	grid.add_child(c1)
	var v1: VBoxContainer = VBoxContainer.new()
	v1.add_theme_constant_override("separation", 5)
	c1.add_child(v1)

	var h1: HBoxContainer = HBoxContainer.new()
	h1.add_theme_constant_override("separation", 4)
	v1.add_child(h1)
	_hr_title_label = _make_section_title("ĐỘI NGŨ NHÂN SỰ")
	_hr_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h1.add_child(_hr_title_label)

	var audit_b: Button = Button.new()
	audit_b.text = "Kiểm kê"
	audit_b.custom_minimum_size = Vector2(54.0, 22.0)
	audit_b.add_theme_font_size_override("font_size", 8)
	_style_btn(audit_b, Color("#b45309"), Color("#d97706"), Color("#92400e"), Color("#fde047"))
	audit_b.pressed.connect(func() -> void:
		_emit_toast(HRManager.run_internal_audit())
		refresh_ui()
	)
	h1.add_child(audit_b)

	var ref_b: Button = Button.new()
	ref_b.text = "Tìm mới"
	ref_b.custom_minimum_size = Vector2(54.0, 22.0)
	ref_b.add_theme_font_size_override("font_size", 8)
	_style_btn(ref_b, Color("#1d4ed8"), Color("#2563eb"), Color("#1e40af"), Color("#93c5fd"))
	ref_b.pressed.connect(func() -> void:
		HRManager.refresh_candidates(4, true)
		refresh_ui()
	)
	h1.add_child(ref_b)

	var sc: ScrollContainer = ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v1.add_child(sc)
	_hr_list_vbox = VBoxContainer.new()
	_hr_list_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hr_list_vbox.add_theme_constant_override("separation", 4)
	sc.add_child(_hr_list_vbox)

	# CARD 2: TÀI CHÍNH & VAY VỐN
	var c2: PanelContainer = _make_card()
	grid.add_child(c2)
	var v2: VBoxContainer = VBoxContainer.new()
	v2.add_theme_constant_override("separation", 6)
	c2.add_child(v2)
	v2.add_child(_make_section_title("TÀI CHÍNH & VAY VỐN"))

	_fin_summary_label = Label.new()
	_fin_summary_label.add_theme_font_size_override("font_size", 9)
	_fin_summary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v2.add_child(_fin_summary_label)

	var sp: Control = Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v2.add_child(sp)

	var loan_row: HBoxContainer = HBoxContainer.new()
	loan_row.add_theme_constant_override("separation", 5)
	v2.add_child(loan_row)
	for amt: float in [2500000.0, 6000000.0]:
		var lb: Button = Button.new()
		lb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lb.custom_minimum_size = Vector2(0.0, 26.0)
		lb.add_theme_font_size_override("font_size", 8)
		lb.text = "Vay %s" % EconomyEngine.format_vnd(amt, true)
		_style_btn(lb, Color("#1d4ed8"), Color("#2563eb"), Color("#1e40af"), Color("#93c5fd"))
		var target_amt: float = amt
		lb.pressed.connect(func() -> void:
			_emit_toast(EconomyEngine.take_emergency_loan(target_amt))
			refresh_ui()
		)
		loan_row.add_child(lb)

	_repay_all_btn = Button.new()
	_repay_all_btn.custom_minimum_size = Vector2(0.0, 26.0)
	_repay_all_btn.add_theme_font_size_override("font_size", 9)
	_style_btn(_repay_all_btn, Color("#15803d"), Color("#16a34a"), Color("#166534"), Color("#86efac"))
	_repay_all_btn.pressed.connect(func() -> void:
		_emit_toast(EconomyEngine.repay_loan(EconomyEngine.loan_balance))
		refresh_ui()
	)
	v2.add_child(_repay_all_btn)

	var liq_row: HBoxContainer = HBoxContainer.new()
	liq_row.add_theme_constant_override("separation", 5)
	v2.add_child(liq_row)
	_liq_10_btn = Button.new()
	_liq_10_btn.text = "Bán tháo 10 sản phẩm"
	_liq_10_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_liq_10_btn.custom_minimum_size = Vector2(0.0, 26.0)
	_liq_10_btn.add_theme_font_size_override("font_size", 8)
	_style_btn(_liq_10_btn, Color("#9a3412"), Color("#c2410c"), Color("#7c2d12"), Color("#fdba74"))
	_liq_10_btn.pressed.connect(func() -> void:
		_emit_toast(EconomyEngine.liquidate_inventory(10))
		refresh_ui()
	)
	liq_row.add_child(_liq_10_btn)

	_liq_all_btn = Button.new()
	_liq_all_btn.text = "Bán tháo hết kho"
	_liq_all_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_liq_all_btn.custom_minimum_size = Vector2(0.0, 26.0)
	_liq_all_btn.add_theme_font_size_override("font_size", 8)
	_style_btn(_liq_all_btn, Color("#991b1b"), Color("#b91c1c"), Color("#7f1d1d"), Color("#fca5a5"))
	_liq_all_btn.pressed.connect(func() -> void:
		_emit_toast(EconomyEngine.liquidate_inventory(EconomyEngine.inventory_units))
		refresh_ui()
	)
	liq_row.add_child(_liq_all_btn)


# ==============================================================================
# CẬP NHẬT DỮ LIỆU TRỰC TIẾP
# ==============================================================================

func refresh_ui() -> void:
	if _header_cash_label == null:
		return

	var model: Dictionary = EconomyEngine.get_current_model_info()
	var uses_inv: bool = bool(model["uses_inventory"])

	_model_badge.text = "(%s)" % str(model["short_name"])
	_header_cash_label.text = EconomyEngine.format_vnd(EconomyEngine.cash)
	_header_cash_label.add_theme_color_override("font_color", Color("#f87171") if EconomyEngine.cash < 0.0 else Color("#4ade80"))
	_header_energy_label.text = "Thể lực: %d%%" % int(roundf(EconomyEngine.player_energy))
	_sidebar_today_label.text = "Hôm nay đã bán:\n%d đơn (%s)\nTồn kho: %d/%d" % [
		EconomyEngine.today_completed_orders,
		EconomyEngine.format_vnd(EconomyEngine.today_gross_revenue, true),
		EconomyEngine.inventory_units,
		EconomyEngine.storage_capacity,
	]

	# Tab 0: Cửa Hàng & Giá
	_updating_sliders = true
	_price_slider.min_value = float(model["min_price"])
	_price_slider.max_value = float(model["max_price"])
	_price_slider.value = EconomyEngine.selling_price
	_updating_sliders = false

	_price_big_label.text = EconomyEngine.format_vnd(EconomyEngine.selling_price)
	var unit_cogs: float = (EconomyEngine.inventory_avg_cost * float(model["cogs_mult"])) if uses_inv else 0.0
	var margin: float = EconomyEngine.selling_price - unit_cogs
	_price_detail_label.text = "Giá vốn: %s  |  Thị trường: %s" % [
		EconomyEngine.format_vnd(unit_cogs, true),
		EconomyEngine.format_vnd(EconomyEngine.market_reference_price, true),
	]
	_price_margin_label.text = "Lãi gộp mỗi sản phẩm: %s" % EconomyEngine.format_vnd_signed(margin, true)
	var ratio: float = EconomyEngine.selling_price / maxf(1000.0, EconomyEngine.market_reference_price)
	if ratio <= 0.92:
		_price_badge.text = "Giá rẻ — bán chạy"
		_price_badge.add_theme_color_override("font_color", Color("#4ade80"))
	elif ratio <= 1.12:
		_price_badge.text = "Giá hợp lý"
		_price_badge.add_theme_color_override("font_color", Color("#38bdf8"))
	else:
		_price_badge.text = "Giá cao — ít khách"
		_price_badge.add_theme_color_override("font_color", Color("#f87171"))

	_quality_label.text = "Chất lượng sản phẩm: %.0f/100 (Cấp %d/5)" % [EconomyEngine.product_quality, EconomyEngine.quality_rd_level]
	_quality_bar.value = EconomyEngine.product_quality
	if EconomyEngine.quality_rd_level >= 5:
		_upgrade_quality_btn.text = "Chất lượng sản phẩm: Tối đa (5/5)"
		_upgrade_quality_btn.disabled = true
	else:
		var qcost: float = EconomyEngine.get_quality_upgrade_cost()
		_upgrade_quality_btn.text = "Cải tiến Chất lượng +8 (%s)" % EconomyEngine.format_vnd(qcost, true)
		_upgrade_quality_btn.disabled = EconomyEngine.cash < qcost

	var cur_tier: Dictionary = EconomyEngine.BUSINESS_TIERS[EconomyEngine.business_tier] as Dictionary
	_tier_label.text = "Quy mô: %s" % str(cur_tier["name"])
	if EconomyEngine.BUSINESS_TIERS.has(EconomyEngine.business_tier + 1):
		var next_t: Dictionary = EconomyEngine.BUSINESS_TIERS[EconomyEngine.business_tier + 1] as Dictionary
		var tcost: float = float(next_t["upgrade_cost"])
		_upgrade_tier_btn.text = "Mở rộng: %s (%s)" % [str(next_t["name"]), EconomyEngine.format_vnd(tcost, true)]
		_upgrade_tier_btn.disabled = EconomyEngine.cash < tcost
	else:
		_upgrade_tier_btn.text = "Quy mô đã đạt tối đa"
		_upgrade_tier_btn.disabled = true

	for mid: String in _model_btns.keys():
		var mb: Button = _model_btns[mid] as Button
		var mi: Dictionary = EconomyEngine.BUSINESS_MODELS[mid] as Dictionary
		var is_cur: bool = (EconomyEngine.business_model == mid)
		mb.text = str(mi["short_name"]).split(" ")[0] if is_cur else ("%s (%s)" % [
			str(mi["short_name"]).split(" ")[0],
			EconomyEngine.format_vnd(float(mi["switch_fee"]) if EconomyEngine.is_model_unlocked(mid) else float(mi["unlock_cost"]), true),
		])
		if is_cur:
			_style_btn(mb, Color("#2563eb"), Color("#3b82f6"), Color("#1d4ed8"), Color("#93c5fd"))
		else:
			_style_btn(mb, Color("#1e293b"), Color("#334155"), Color("#0f172a"), Color("#475569"))

	# Tab 1: Nhập Kho
	_stock_cap_label.text = "Sức chứa kho: %d / %d sản phẩm" % [EconomyEngine.inventory_units, EconomyEngine.storage_capacity]
	_stock_cap_bar.max_value = float(maxi(1, EconomyEngine.storage_capacity))
	_stock_cap_bar.value = float(EconomyEngine.inventory_units)
	for sid: String in _sup_btns.keys():
		var sb_b: Button = _sup_btns[sid] as Button
		sb_b.disabled = not uses_inv
		if sid == _selected_supplier:
			_style_btn(sb_b, Color("#1d4ed8"), Color("#2563eb"), Color("#1e40af"), Color("#93c5fd"))
		else:
			_style_btn(sb_b, Color("#1e293b"), Color("#334155"), Color("#0f172a"), Color("#475569"))
	for q: int in _qty_btns.keys():
		var qb: Button = _qty_btns[q] as Button
		qb.disabled = not uses_inv
		if q == _selected_buy_qty:
			_style_btn(qb, Color("#1d4ed8"), Color("#2563eb"), Color("#1e40af"), Color("#93c5fd"))
		else:
			_style_btn(qb, Color("#1e293b"), Color("#334155"), Color("#0f172a"), Color("#475569"))
	if uses_inv:
		var sup: Dictionary = EconomyEngine.SUPPLIERS[_selected_supplier] as Dictionary
		var ocost: float = float(sup["unit_cost"]) * float(_selected_buy_qty)
		_buy_confirm_btn.text = "Nhập %d sản phẩm — %s" % [_selected_buy_qty, EconomyEngine.format_vnd(ocost)]
		_buy_confirm_btn.disabled = (EconomyEngine.cash < ocost or EconomyEngine.inventory_units + _selected_buy_qty > EconomyEngine.storage_capacity)
	else:
		_buy_confirm_btn.text = "Mô hình Dịch vụ không cần nhập kho"
		_buy_confirm_btn.disabled = true

	# Tab 2: Quảng Cáo 3 Kênh Độc Lập
	var preview: Dictionary = EconomyEngine.estimate_daily_traffic_preview()
	_ads_total_label.text = "Tổng 3 kênh: %s/ngày  |  Dự kiến hôm nay: ~%d đơn  |  Đã bán: %d đơn" % [
		EconomyEngine.format_vnd(EconomyEngine.get_total_daily_ad_budget(), true),
		int(preview["expected_orders"]),
		EconomyEngine.today_completed_orders,
	]
	for cid: String in _ad_val_labels.keys():
		(_ad_val_labels[cid] as Label).text = EconomyEngine.format_vnd(EconomyEngine.get_channel_ad_budget(cid), true)
	var fat: Dictionary = EconomyEngine.get_ad_fatigue_status()
	_creative_info_label.text = "Mẫu: %s (Chất lượng %.0f/100) — %s" % [
		EconomyEngine.creative_name, EconomyEngine.creative_quality, str(fat["status_label"])
	]
	var hr_mkt: Dictionary = HRManager.get_marketing_performance()
	var pro_cost: float = 1000000.0 if bool(hr_mkt["has_marketing_staff"]) else 1600000.0
	_refresh_diy_btn.text = "Tự quay (250k | -25 Thể lực)"
	_refresh_diy_btn.disabled = (EconomyEngine.cash < 250000.0 or EconomyEngine.player_energy < 25.0)
	_refresh_pro_btn.text = "Chuyên nghiệp (%s)" % EconomyEngine.format_vnd(pro_cost, true)
	_refresh_pro_btn.disabled = (EconomyEngine.cash < pro_cost or EconomyEngine.player_energy < 10.0)

	# Tab 3: Nhân Sự & Vốn
	_hr_title_label.text = "NHÂN SỰ (%d/%d) — %s/ngày" % [
		HRManager.get_employee_count(), EconomyEngine.max_employees,
		EconomyEngine.format_vnd(HRManager.get_total_daily_payroll(), true),
	]
	for c: Node in _hr_list_vbox.get_children():
		c.queue_free()
	for emp: HRManager.Employee in HRManager.employees:
		var erow: HBoxContainer = HBoxContainer.new()
		var el: Label = Label.new()
		el.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		el.add_theme_font_size_override("font_size", 8)
		var role_vi: String = "Tiếp thị" if emp.role == HRManager.ROLE_MARKETING else "Bán hàng & Kho"
		el.text = "%s (%s) — Lương %s" % [emp.emp_name, role_vi, EconomyEngine.format_vnd(emp.daily_salary, true)]
		erow.add_child(el)
		var fbtn: Button = Button.new()
		fbtn.text = "Sa thải"
		fbtn.add_theme_font_size_override("font_size", 8)
		var eid: String = emp.id
		fbtn.pressed.connect(func() -> void:
			_emit_toast(HRManager.fire_employee(eid))
			refresh_ui()
		)
		erow.add_child(fbtn)
		_hr_list_vbox.add_child(erow)

	for cand: HRManager.Employee in HRManager.candidates:
		var crow: HBoxContainer = HBoxContainer.new()
		var cl: Label = Label.new()
		cl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cl.add_theme_font_size_override("font_size", 8)
		var role_vi2: String = "Tiếp thị" if cand.role == HRManager.ROLE_MARKETING else "Bán hàng & Kho"
		cl.text = "[Ứng viên] %s (%s) — %s/ngày" % [cand.emp_name, role_vi2, EconomyEngine.format_vnd(cand.daily_salary, true)]
		crow.add_child(cl)
		var hbtn: Button = Button.new()
		hbtn.text = "Thuê"
		hbtn.add_theme_font_size_override("font_size", 8)
		_style_btn(hbtn, Color("#15803d"), Color("#16a34a"), Color("#166534"), Color("#86efac"))
		var cid2: String = cand.id
		hbtn.pressed.connect(func() -> void:
			_emit_toast(HRManager.hire_candidate(cid2))
			refresh_ui()
		)
		crow.add_child(hbtn)
		_hr_list_vbox.add_child(crow)

	_fin_summary_label.text = (
		"• Tiền mặt: %s\n"
		+ "• Giá trị tồn kho: %s\n"
		+ "• Dư nợ vay: %s (lãi 6%%/ngày)\n"
		+ "• Chi phí cố định: %s/ngày\n"
		+ "• Tài sản ròng: %s"
	) % [
		EconomyEngine.format_vnd(EconomyEngine.cash),
		EconomyEngine.format_vnd(EconomyEngine.get_inventory_value()),
		EconomyEngine.format_vnd(EconomyEngine.loan_balance),
		EconomyEngine.format_vnd(EconomyEngine.get_fixed_daily_burn_rate()),
		EconomyEngine.format_vnd(EconomyEngine.get_net_worth()),
	]
	_repay_all_btn.text = "Trả hết nợ (%s)" % EconomyEngine.format_vnd(EconomyEngine.loan_balance, true)
	_repay_all_btn.disabled = (EconomyEngine.loan_balance <= 0.0 or EconomyEngine.cash < EconomyEngine.loan_balance)
	_liq_10_btn.disabled = (not uses_inv or EconomyEngine.inventory_units <= 0)
	_liq_all_btn.disabled = (not uses_inv or EconomyEngine.inventory_units <= 0)


# ==============================================================================
# HELPERS
# ==============================================================================

func _emit_toast(res: Dictionary) -> void:
	var msg: String = str(res.get("message", ""))
	if not msg.is_empty():
		EventBus.notification_pushed.emit(msg, "success" if bool(res.get("success", false)) else "warn")


func _make_card() -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	p.add_theme_stylebox_override("panel", _make_box(Color("#152033"), Color("#2c3e5a"), 1, 8, 9, 8))
	return p


func _make_section_title(txt: String) -> Label:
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
	btn.add_theme_stylebox_override("normal", _make_box(normal_col, border_col, 1, 5, 6, 3))
	btn.add_theme_stylebox_override("hover", _make_box(hover_col, border_col, 1, 5, 6, 3))
	btn.add_theme_stylebox_override("pressed", _make_box(press_col, border_col, 1, 5, 6, 3))
	btn.add_theme_stylebox_override("disabled", _make_box(Color("#1f2937aa"), Color("#475569"), 1, 5, 6, 3))
	btn.add_theme_color_override("font_color", Color("#ffffff"))
	btn.add_theme_color_override("font_disabled_color", Color("#94a3b8"))
