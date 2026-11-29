class_name GameHUD
extends CanvasLayer
## Mobile-first HUD (640x360 logical viewport) with iPhone/Android Safe Area support.
## Top-left: Day/Time, Cash, Reputation, Stock/Model & Energy.
## Top-center: Toast Notification queue for market/HR/fatigue incidents.
## Bottom-right: Large thumb-friendly buttons for Freelance, Dashboard (Laptop), and Next Day.

signal open_dashboard_pressed()

var _toast_queue: Array[Dictionary] = []
var _toast_timer: float = 0.0
var _toast_style: StyleBoxFlat = null

@onready var root_control: Control = $Root
@onready var top_left_panel: PanelContainer = $Root/TopLeftPanel
@onready var day_label: Label = $Root/TopLeftPanel/StatsVBox/Row1/DayLabel
@onready var cash_label: Label = $Root/TopLeftPanel/StatsVBox/Row1/CashLabel
@onready var rep_label: Label = $Root/TopLeftPanel/StatsVBox/Row2/RepLabel
@onready var stock_label: Label = $Root/TopLeftPanel/StatsVBox/Row2/StockLabel
@onready var energy_label: Label = $Root/TopLeftPanel/StatsVBox/Row2/EnergyLabel

@onready var toast_panel: PanelContainer = $Root/ToastPanel
@onready var toast_label: Label = $Root/ToastPanel/ToastLabel

@onready var freelance_popup: PanelContainer = $Root/FreelancePopup
@onready var freelance_energy_label: Label = $Root/FreelancePopup/PopupVBox/HeaderRow/EnergyInfo
@onready var btn_job_shift: Button = $Root/FreelancePopup/PopupVBox/JobShiftBtn
@onready var btn_job_design: Button = $Root/FreelancePopup/PopupVBox/JobDesignBtn
@onready var btn_job_ads: Button = $Root/FreelancePopup/PopupVBox/JobAdsBtn
@onready var btn_freelance_close: Button = $Root/FreelancePopup/PopupVBox/HeaderRow/CloseFreelanceBtn

@onready var freelance_button: Button = $Root/BottomRightBar/FreelanceButton
@onready var dashboard_button: Button = $Root/BottomRightBar/DashboardButton
@onready var next_day_button: Button = $Root/BottomRightBar/NextDayButton


func _ready() -> void:
	_apply_styles()
	_apply_safe_area()
	get_viewport().size_changed.connect(_apply_safe_area)
	_connect_ui_buttons()
	_connect_event_bus()
	freelance_popup.visible = false
	toast_panel.visible = false
	refresh_stats()


func _apply_safe_area() -> void:
	if root_control == null:
		return
	var insets: Dictionary = GameManager.get_safe_area_insets()
	root_control.offset_left = float(insets["left"])
	root_control.offset_top = float(insets["top"])
	root_control.offset_right = -float(insets["right"])
	root_control.offset_bottom = -float(insets["bottom"])


func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			toast_panel.visible = false
			_show_next_toast()


func _connect_ui_buttons() -> void:
	freelance_button.pressed.connect(_on_freelance_button_pressed)
	dashboard_button.pressed.connect(_on_dashboard_button_pressed)
	next_day_button.pressed.connect(_on_next_day_button_pressed)
	btn_freelance_close.pressed.connect(func() -> void: freelance_popup.visible = false)

	btn_job_shift.pressed.connect(func() -> void: _do_freelance("part_time_shift"))
	btn_job_design.pressed.connect(func() -> void: _do_freelance("freelance_design"))
	btn_job_ads.pressed.connect(func() -> void: _do_freelance("ads_consulting"))


func _connect_event_bus() -> void:
	EventBus.cash_changed.connect(_on_cash_changed)
	EventBus.business_updated.connect(refresh_stats)
	EventBus.time_updated.connect(_on_time_updated)
	EventBus.day_started.connect(_on_day_started)
	EventBus.game_loaded.connect(refresh_stats)

	EventBus.market_event.connect(_on_market_event)
	EventBus.employee_incident.connect(_on_employee_incident)
	EventBus.bankruptcy_warning.connect(_on_bankruptcy_warning)
	EventBus.freelance_completed.connect(_on_freelance_completed)
	EventBus.notification_pushed.connect(push_toast)


# ==============================================================================
# STATS & FREELANCE POPUP
# ==============================================================================

func refresh_stats() -> void:
	if day_label == null:
		return

	day_label.text = GameManager.get_formatted_day_clock()
	cash_label.text = EconomyEngine.format_vnd(EconomyEngine.cash)
	if EconomyEngine.cash < 0.0:
		cash_label.add_theme_color_override("font_color", Color("#f87171"))
	elif EconomyEngine.cash < EconomyEngine.get_fixed_daily_burn_rate():
		cash_label.add_theme_color_override("font_color", Color("#fbbf24"))
	else:
		cash_label.add_theme_color_override("font_color", Color("#4ade80"))

	rep_label.text = "Uy tín: %d" % int(roundf(EconomyEngine.brand_reputation))
	if EconomyEngine.is_inventory_used():
		stock_label.text = "Kho: %d/%d" % [EconomyEngine.inventory_units, EconomyEngine.storage_capacity]
		if EconomyEngine.inventory_units <= 3:
			stock_label.add_theme_color_override("font_color", Color("#f87171"))
		else:
			stock_label.add_theme_color_override("font_color", Color("#cbd5e1"))
	else:
		stock_label.text = "Dịch vụ (0 Kho)"
		stock_label.add_theme_color_override("font_color", Color("#a5f3fc"))

	energy_label.text = "Thể lực: %d%%" % int(roundf(EconomyEngine.player_energy))
	next_day_button.disabled = GameManager.is_waiting_for_next_day

	if freelance_popup.visible:
		_refresh_freelance_popup()


func _refresh_freelance_popup() -> void:
	freelance_energy_label.text = "Làm thuê (Thể lực: %d%%)" % int(roundf(EconomyEngine.player_energy))
	var en: float = EconomyEngine.player_energy
	var rep: float = EconomyEngine.brand_reputation

	btn_job_shift.text = "Chạy xe / Phục vụ (+700k-1tr | -35 TL)"
	btn_job_shift.disabled = (en < 35.0)

	btn_job_design.text = "Thiết kế / Viết bài (+1,2-1,8tr | -50 TL | UT>=25)"
	btn_job_design.disabled = (en < 50.0 or rep < 25.0)

	btn_job_ads.text = "Chạy quảng cáo thuê (+1,8-2,6tr | -65 TL | UT>=55)"
	btn_job_ads.disabled = (en < 65.0 or rep < 55.0)


func _do_freelance(job_id: String) -> void:
	var res: Dictionary = EconomyEngine.do_freelance_work(job_id)
	if not bool(res.get("success", false)):
		push_toast(str(res.get("message", "Không thể làm việc lúc này.")), "warn")
	_refresh_freelance_popup()
	refresh_stats()


func _on_freelance_button_pressed() -> void:
	freelance_popup.visible = not freelance_popup.visible
	if freelance_popup.visible:
		_refresh_freelance_popup()


func _on_dashboard_button_pressed() -> void:
	freelance_popup.visible = false
	open_dashboard_pressed.emit()


func _on_next_day_button_pressed() -> void:
	freelance_popup.visible = false
	GameManager.end_day_now()


# ==============================================================================
# TOAST NOTIFICATION QUEUE
# ==============================================================================

func push_toast(message: String, severity: String = "info") -> void:
	if message.is_empty():
		return
	# Cap queue to avoid stale backlog
	if _toast_queue.size() >= 4:
		_toast_queue.pop_front()
	_toast_queue.append({"message": message, "severity": severity})
	if _toast_timer <= 0.0:
		_show_next_toast()


func _show_next_toast() -> void:
	if _toast_queue.is_empty():
		toast_panel.visible = false
		return

	var item: Dictionary = _toast_queue.pop_front() as Dictionary
	var msg: String = str(item.get("message", ""))
	var sev: String = str(item.get("severity", "info"))

	toast_label.text = msg
	if _toast_style != null:
		match sev:
			"danger":
				_toast_style.bg_color = Color("#3b1219ee")
				_toast_style.border_color = Color("#f87171")
				toast_label.add_theme_color_override("font_color", Color("#fecaca"))
			"warn":
				_toast_style.bg_color = Color("#36260eee")
				_toast_style.border_color = Color("#fbbf24")
				toast_label.add_theme_color_override("font_color", Color("#fef08a"))
			"success":
				_toast_style.bg_color = Color("#102e1eee")
				_toast_style.border_color = Color("#4ade80")
				toast_label.add_theme_color_override("font_color", Color("#bbf7d0"))
			_:
				_toast_style.bg_color = Color("#132238ee")
				_toast_style.border_color = Color("#38bdf8")
				toast_label.add_theme_color_override("font_color", Color("#e0f2fe"))

	toast_panel.visible = true
	_toast_timer = 4.0


# ==============================================================================
# EVENTBUS HANDLERS
# ==============================================================================

func _on_cash_changed(_new_cash: float) -> void:
	refresh_stats()


func _on_time_updated(_day: int, _hour: int, _minute: int) -> void:
	if day_label != null:
		day_label.text = GameManager.get_formatted_day_clock()


func _on_day_started(day_number: int) -> void:
	refresh_stats()
	var fatigue: Dictionary = EconomyEngine.get_ad_fatigue_status()
	if EconomyEngine.daily_ad_budget > 0.0 and bool(fatigue["is_fatigued"]):
		push_toast("Mẫu quảng cáo đang bị bão hòa (%d ngày)! Hãy đổi mẫu mới." % int(fatigue["age_days"]), "warn")
	elif day_number > 1:
		push_toast("Ngày %d: %s" % [day_number, EconomyEngine.today_market_headline], "info")


func _on_market_event(title: String, description: String) -> void:
	push_toast("%s — %s" % [title, description], "warn")


func _on_employee_incident(message: String) -> void:
	push_toast(message, "danger")


func _on_bankruptcy_warning(deficit: float, consecutive_days: int) -> void:
	push_toast("CẢNH BÁO VỠ NỢ! Âm %s (Ngày %d/3). Hãy làm thuê, thanh lý kho hoặc vay vốn!" % [
		EconomyEngine.format_vnd(deficit), consecutive_days
	], "danger")


func _on_freelance_completed(job_title: String, earned: float, _energy_spent: float) -> void:
	push_toast("Làm thêm '%s': +%s tiền mặt!" % [job_title, EconomyEngine.format_vnd(earned)], "success")
	refresh_stats()


# ==============================================================================
# MOBILE-FRIENDLY PIXEL UI STYLING
# ==============================================================================

func _apply_styles() -> void:
	var card_style: StyleBoxFlat = _make_box(Color("#141a26e6"), Color("#4c6085"), 2, 4, 8, 5)
	top_left_panel.add_theme_stylebox_override("panel", card_style)

	var popup_style: StyleBoxFlat = _make_box(Color("#141a26f2"), Color("#f4a261"), 2, 4, 8, 6)
	freelance_popup.add_theme_stylebox_override("panel", popup_style)

	_toast_style = _make_box(Color("#132238ee"), Color("#38bdf8"), 2, 4, 8, 5)
	toast_panel.add_theme_stylebox_override("panel", _toast_style)

	_style_button(freelance_button, Color("#b45309"), Color("#d97706"), Color("#92400e"), Color("#fcd34d"))
	_style_button(dashboard_button, Color("#1d4ed8"), Color("#2563eb"), Color("#1e40af"), Color("#93c5fd"))
	_style_button(next_day_button, Color("#15803d"), Color("#16a34a"), Color("#166534"), Color("#86efac"))

	_style_button(btn_job_shift, Color("#26334a"), Color("#334563"), Color("#1c2638"), Color("#64748b"))
	_style_button(btn_job_design, Color("#26334a"), Color("#334563"), Color("#1c2638"), Color("#64748b"))
	_style_button(btn_job_ads, Color("#26334a"), Color("#334563"), Color("#1c2638"), Color("#64748b"))
	_style_button(btn_freelance_close, Color("#7f1d1d"), Color("#991b1b"), Color("#450a0a"), Color("#f87171"))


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
	btn.add_theme_stylebox_override("normal", _make_box(normal_col, border_col, 1, 4, 6, 4))
	btn.add_theme_stylebox_override("hover", _make_box(hover_col, border_col, 1, 4, 6, 4))
	btn.add_theme_stylebox_override("pressed", _make_box(press_col, border_col, 1, 4, 6, 4))
	btn.add_theme_stylebox_override("disabled", _make_box(Color("#1f2937aa"), Color("#475569"), 1, 4, 6, 4))
	btn.add_theme_color_override("font_color", Color("#ffffff"))
	btn.add_theme_color_override("font_disabled_color", Color("#94a3b8"))
