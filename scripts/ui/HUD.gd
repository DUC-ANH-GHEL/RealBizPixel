class_name GameHUD
extends CanvasLayer
## Giao diện HUD chuẩn Mobile (640x360, hỗ trợ Safe Area tai thỏ, 100% Tiếng Việt & VNĐ):
## - Góc trên trái: Ngày/Giờ, Tiền mặt VNĐ, Uy tín, Tồn kho, Thể lực.
## - Góc trên phải: Khung Hướng Dẫn Tân Thủ / Nhiệm Vụ Giao Hàng đang chạy.
## - Góc dưới phải: Nút Tương Tác ngữ cảnh (chỉ sáng khi đi tới tận nơi) & Nút Điện Thoại.

signal open_phone_pressed()
signal interact_pressed()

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

@onready var mission_panel: PanelContainer = $Root/MissionPanel
@onready var mission_title: Label = $Root/MissionPanel/MissionVBox/MissionHeader/MissionTitle
@onready var skip_tutorial_btn: Button = $Root/MissionPanel/MissionVBox/MissionHeader/SkipTutorialBtn
@onready var mission_desc: Label = $Root/MissionPanel/MissionVBox/MissionDesc

@onready var toast_panel: PanelContainer = $Root/ToastPanel
@onready var toast_label: Label = $Root/ToastPanel/ToastLabel

@onready var interact_slot: VBoxContainer = $Root/BottomRightBar/InteractSlot
@onready var interact_button: Button = $Root/BottomRightBar/InteractSlot/InteractButton
@onready var interact_caption: Label = $Root/BottomRightBar/InteractSlot/InteractCaption
@onready var phone_button: Button = $Root/BottomRightBar/PhoneSlot/PhoneButton

var _interact_pulse_tween: Tween = null


func _ready() -> void:
	_apply_styles()
	_apply_safe_area()
	get_viewport().size_changed.connect(_apply_safe_area)

	phone_button.pressed.connect(func() -> void: open_phone_pressed.emit())
	interact_button.pressed.connect(func() -> void: interact_pressed.emit())
	skip_tutorial_btn.pressed.connect(func() -> void: GameManager.skip_tutorial())

	_connect_event_bus()
	toast_panel.visible = false
	interact_slot.visible = false
	refresh_stats()
	refresh_mission_card()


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


func _connect_event_bus() -> void:
	EventBus.cash_changed.connect(func(_c: float) -> void: refresh_stats())
	EventBus.business_updated.connect(refresh_stats)
	EventBus.time_updated.connect(_on_time_updated)
	EventBus.day_started.connect(_on_day_started)
	EventBus.game_loaded.connect(_on_full_refresh)
	EventBus.character_created.connect(func(_p: Dictionary) -> void: _on_full_refresh())
	EventBus.delivery_updated.connect(refresh_mission_card)
	EventBus.navigation_target_changed.connect(func(_p: Vector2, _l: String, _a: bool) -> void: refresh_mission_card())
	EventBus.tutorial_updated.connect(func(_t: String, _d: String, _v: bool) -> void: refresh_mission_card())
	EventBus.interactable_changed.connect(_on_interactable_changed)

	EventBus.market_event.connect(_on_market_event)
	EventBus.employee_incident.connect(_on_employee_incident)
	EventBus.bankruptcy_warning.connect(_on_bankruptcy_warning)
	EventBus.freelance_completed.connect(_on_freelance_completed)
	EventBus.notification_pushed.connect(push_toast)


func _on_full_refresh() -> void:
	refresh_stats()
	refresh_mission_card()


func refresh_stats() -> void:
	if day_label == null:
		return

	var sinfo: Dictionary = EconomyEngine.get_season_info(GameManager.current_day)
	day_label.text = "%s | %s • %s" % [GameManager.player_name, str(sinfo["season_name"]), GameManager.get_formatted_day_clock()]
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


func refresh_mission_card() -> void:
	if mission_panel == null:
		return
	var info: Dictionary = GameManager.get_current_mission_display()
	var should_show: bool = bool(info.get("visible", false)) and GameManager.has_created_character
	mission_panel.visible = should_show
	if not should_show:
		return

	mission_title.text = str(info.get("title", ""))
	mission_desc.text = str(info.get("desc", ""))
	skip_tutorial_btn.visible = bool(info.get("is_tutorial", false))


func _on_interactable_changed(prompt_text: String, active: bool) -> void:
	var should_show: bool = active and not prompt_text.is_empty()
	var was_visible: bool = interact_slot.visible
	interact_slot.visible = should_show
	if not should_show:
		if _interact_pulse_tween != null and _interact_pulse_tween.is_valid():
			_interact_pulse_tween.kill()
		interact_button.scale = Vector2.ONE
		return

	var icon_key: String = _resolve_interact_icon(prompt_text)
	interact_button.icon = PlaceholderArt.get_hud_icon_texture(icon_key)
	interact_button.text = ""
	interact_button.tooltip_text = prompt_text
	interact_caption.text = _shorten_interact_caption(prompt_text)

	if not was_visible:
		if _interact_pulse_tween != null and _interact_pulse_tween.is_valid():
			_interact_pulse_tween.kill()
		interact_button.pivot_offset = Vector2(27.0, 27.0)
		interact_button.scale = Vector2(0.72, 0.72)
		_interact_pulse_tween = create_tween()
		_interact_pulse_tween.tween_property(interact_button, "scale", Vector2(1.06, 1.06), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_interact_pulse_tween.tween_property(interact_button, "scale", Vector2.ONE, 0.10)


func _resolve_interact_icon(prompt_text: String) -> String:
	var low: String = prompt_text.to_lower()
	if low.contains("ngủ"):
		return "sleep"
	if low.contains("điều hành") or low.contains("máy tính"):
		return "desk"
	if low.contains("lấy hàng"):
		return "pickup"
	if low.contains("giao hàng"):
		return "dropoff"
	if low.contains("cô ba") or low.contains("quán"):
		return "food"
	if low.contains("chợ") or low.contains("nhập hàng"):
		return "market"
	if low.contains("chung cư"):
		return "apartment"
	if low.contains("cửa hàng"):
		return "shop"
	return "hand"


func _shorten_interact_caption(prompt_text: String) -> String:
	var low: String = prompt_text.to_lower()
	if low.contains("ngủ"):
		return "Đi ngủ"
	if low.contains("điều hành"):
		return "Điều hành"
	if low.contains("lấy hàng"):
		return "Lấy hàng"
	if low.contains("giao hàng"):
		return "Giao hàng"
	if low.contains("cô ba"):
		return "Quán Cô Ba"
	if low.contains("chợ") or low.contains("nhập hàng"):
		return "Nhập hàng"
	if low.contains("chung cư"):
		return "Chung cư"
	if low.contains("cửa hàng"):
		return "Cửa hàng"
	return prompt_text.left(12)


# ==============================================================================
# HÀNG ĐỢI THÔNG BÁO (TOAST)
# ==============================================================================

func push_toast(message: String, severity: String = "info") -> void:
	if message.is_empty():
		return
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


func _on_time_updated(_day: int, _hour: int, _minute: int) -> void:
	if day_label != null:
		var sinfo_t: Dictionary = EconomyEngine.get_season_info(GameManager.current_day)
		day_label.text = "%s | %s • %s" % [GameManager.player_name, str(sinfo_t["season_name"]), GameManager.get_formatted_day_clock()]


func _on_day_started(day_number: int) -> void:
	refresh_stats()
	refresh_mission_card()
	if not GameManager.has_created_character:
		return
	var fatigue: Dictionary = EconomyEngine.get_ad_fatigue_status()
	if EconomyEngine.daily_ad_budget > 0.0 and bool(fatigue["is_fatigued"]):
		push_toast("Mẫu quảng cáo đang bị bão hòa (%d ngày)! Hãy về Bàn Điều Hành đổi mẫu mới." % int(fatigue["age_days"]), "warn")
	elif day_number > 1:
		push_toast("Ngày %d: %s" % [day_number, EconomyEngine.today_market_headline], "info")


func _on_market_event(title: String, description: String) -> void:
	push_toast("%s — %s" % [title, description], "warn")


func _on_employee_incident(message: String) -> void:
	push_toast(message, "danger")


func _on_bankruptcy_warning(deficit: float, consecutive_days: int) -> void:
	push_toast("CẢNH BÁO VỠ NỢ! Âm %s (Ngày %d/3). Hãy đi giao hàng kiếm tiền, thanh lý kho hoặc vay vốn!" % [
		EconomyEngine.format_vnd(deficit), consecutive_days
	], "danger")


func _on_freelance_completed(job_title: String, earned: float, _energy_spent: float) -> void:
	push_toast("Hoàn thành '%s': +%s tiền mặt!" % [job_title, EconomyEngine.format_vnd(earned)], "success")
	refresh_stats()


# ==============================================================================
# GIAO DIỆN MOBILE
# ==============================================================================

func _apply_styles() -> void:
	top_left_panel.add_theme_stylebox_override("panel", _make_box(Color("#141a26e8"), Color("#4c6085"), 2, 4, 8, 5))
	mission_panel.add_theme_stylebox_override("panel", _make_box(Color("#1a1f2ef0"), Color("#f59e0b"), 2, 4, 8, 5))

	_toast_style = _make_box(Color("#132238ee"), Color("#38bdf8"), 2, 4, 8, 5)
	toast_panel.add_theme_stylebox_override("panel", _toast_style)

	_style_icon_medallion(interact_button, Color("#3b2514e8"), Color("#52331cf0"), Color("#29190df5"), Color("#fbbf24"))
	_style_icon_medallion(phone_button, Color("#17253fe8"), Color("#1e355cf0"), Color("#0f1a2ef5"), Color("#7dd3fc"))
	phone_button.icon = PlaceholderArt.get_hud_icon_texture("phone")
	phone_button.text = ""
	phone_button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	interact_button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_style_button(skip_tutorial_btn, Color("#334155"), Color("#475569"), Color("#1e293b"), Color("#64748b"))


func _style_icon_medallion(btn: Button, normal_col: Color, hover_col: Color, press_col: Color, border_col: Color) -> void:
	btn.add_theme_stylebox_override("normal", _make_box(normal_col, border_col, 2, 27, 9, 9))
	btn.add_theme_stylebox_override("hover", _make_box(hover_col, border_col.lightened(0.15), 2, 27, 9, 9))
	btn.add_theme_stylebox_override("pressed", _make_box(press_col, border_col, 2, 27, 10, 10))
	btn.add_theme_stylebox_override("focus", _make_box(normal_col, border_col, 2, 27, 9, 9))
	btn.add_theme_stylebox_override("disabled", _make_box(Color("#1f2937aa"), Color("#475569"), 2, 27, 9, 9))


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
