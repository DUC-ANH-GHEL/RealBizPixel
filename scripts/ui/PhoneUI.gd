class_name SmartphoneUI
extends Control
## Điện thoại thông minh trong game (100% Tiếng Việt):
## - Tab 1: Ứng dụng Giao Hàng (nhận đơn thực tế -> đi tới quán lấy -> đi giao tới nhà khách)
## - Tab 2: Bản Đồ Khu Phố (chọn địa điểm để bật mũi tên chỉ đường)
## - Tab 3: Hồ Sơ Nhân Vật (thống kê, bật lại hướng dẫn, tạo lại nhân vật)

signal closed()
signal recreate_character_requested()
signal open_report_requested()

@onready var phone_panel: PanelContainer = $PhonePanel
@onready var close_btn: Button = $PhonePanel/MainVBox/HeaderBar/CloseBtn
@onready var status_bar_label: Label = $PhonePanel/MainVBox/HeaderBar/StatusBarLabel
@onready var tabs: TabContainer = $PhonePanel/MainVBox/Tabs

@onready var active_job_box: PanelContainer = $"PhonePanel/MainVBox/Tabs/Giao Hàng/VBox/ActiveJobBox"
@onready var active_job_label: Label = $"PhonePanel/MainVBox/Tabs/Giao Hàng/VBox/ActiveJobBox/VBox/ActiveJobLabel"
@onready var cancel_job_btn: Button = $"PhonePanel/MainVBox/Tabs/Giao Hàng/VBox/ActiveJobBox/VBox/CancelJobBtn"
@onready var job_list_vbox: VBoxContainer = $"PhonePanel/MainVBox/Tabs/Giao Hàng/VBox/JobListVBox"

@onready var map_list_vbox: VBoxContainer = $"PhonePanel/MainVBox/Tabs/Bản Đồ/VBox/MapListVBox"
@onready var vehicle_list_vbox: VBoxContainer = $"PhonePanel/MainVBox/Tabs/Xe Cộ/VBox/VehicleListVBox"

@onready var profile_info_label: Label = $"PhonePanel/MainVBox/Tabs/Hồ Sơ/VBox/ProfileInfoLabel"
@onready var view_report_btn: Button = $"PhonePanel/MainVBox/Tabs/Hồ Sơ/VBox/ViewReportBtn"
@onready var check_update_btn: Button = $"PhonePanel/MainVBox/Tabs/Hồ Sơ/VBox/CheckUpdateBtn"
@onready var replay_tutorial_btn: Button = $"PhonePanel/MainVBox/Tabs/Hồ Sơ/VBox/ReplayTutorialBtn"
@onready var new_char_btn: Button = $"PhonePanel/MainVBox/Tabs/Hồ Sơ/VBox/NewCharBtn"


func _ready() -> void:
	_apply_styles()
	_apply_safe_area()
	get_viewport().size_changed.connect(_apply_safe_area)

	close_btn.pressed.connect(func() -> void: closed.emit())
	view_report_btn.pressed.connect(func() -> void:
		closed.emit()
		open_report_requested.emit()
	)
	check_update_btn.pressed.connect(func() -> void:
		closed.emit()
		OTAUpdater.check_for_updates(true)
	)
	cancel_job_btn.pressed.connect(func() -> void:
		GameManager.cancel_active_delivery()
		refresh_ui()
	)
	replay_tutorial_btn.pressed.connect(func() -> void:
		GameManager.tutorial_completed = false
		GameManager.tutorial_step = 1
		GameManager.advance_tutorial_if_step(-1)
		EventBus.tutorial_updated.emit(
			str(GameManager.get_current_mission_display()["title"]),
			str(GameManager.get_current_mission_display()["desc"]),
			true
		)
		closed.emit()
	)
	new_char_btn.pressed.connect(func() -> void:
		closed.emit()
		recreate_character_requested.emit()
	)

	EventBus.delivery_updated.connect(_on_refresh_if_visible)
	EventBus.business_updated.connect(_on_refresh_if_visible)
	EventBus.time_updated.connect(func(_d: int, _h: int, _m: int) -> void: _update_header())
	refresh_ui()


func _apply_safe_area() -> void:
	if phone_panel == null:
		return
	var insets: Dictionary = GameManager.get_safe_area_insets()
	var vp_size: Vector2 = get_viewport_rect().size
	var avail_w: float = maxf(440.0, vp_size.x - float(insets["left"]) - float(insets["right"]) - 20.0)
	var avail_h: float = maxf(280.0, vp_size.y - float(insets["top"]) - float(insets["bottom"]) - 16.0)
	var half_w: float = minf(286.0, avail_w * 0.5)
	var half_h: float = minf(166.0, avail_h * 0.5)
	phone_panel.offset_left = -half_w
	phone_panel.offset_right = half_w
	phone_panel.offset_top = -half_h
	phone_panel.offset_bottom = half_h


func _on_refresh_if_visible() -> void:
	if visible:
		refresh_ui()


func _update_header() -> void:
	if status_bar_label != null:
		status_bar_label.text = "ĐIỆN THOẠI  |  %s  |  Thể lực: %d%%" % [
			GameManager.get_formatted_time(),
			int(roundf(EconomyEngine.player_energy)),
		]


func refresh_ui() -> void:
	if status_bar_label == null:
		return
	_update_header()
	_refresh_delivery_tab()
	_refresh_map_tab()
	_refresh_vehicle_tab()
	_refresh_profile_tab()


func _refresh_delivery_tab() -> void:
	var has_active: bool = not GameManager.active_delivery.is_empty()
	active_job_box.visible = has_active
	if has_active:
		var job: Dictionary = GameManager.active_delivery
		var step_txt: String = (
			"Bước 1: Đi tới %s để lấy hàng!" % str(job["pickup_name"])
			if str(job["state"]) == "to_pickup"
			else "Bước 2: Đã cầm hàng! Giao tới %s." % str(job["dropoff_name"])
		)
		active_job_label.text = "ĐƠN ĐANG CHẠY: %s (+%s)\n%s" % [
			str(job["title"]),
			EconomyEngine.format_vnd(float(job["pay"]), true),
			step_txt,
		]

	for c: Node in job_list_vbox.get_children():
		c.queue_free()

	if GameManager.available_deliveries.is_empty():
		var empty_lbl: Label = Label.new()
		empty_lbl.text = "Hiện chưa có đơn giao hàng mới. Chờ thêm lát nữa hoặc qua ngày mới!"
		empty_lbl.add_theme_font_size_override("font_size", 9)
		empty_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		job_list_vbox.add_child(empty_lbl)
		return

	for job_item: Dictionary in GameManager.available_deliveries:
		var card: PanelContainer = PanelContainer.new()
		card.add_theme_stylebox_override("panel", _make_box(Color("#192334"), Color("#3b4c6b"), 1, 4, 6, 5))

		var hbox: HBoxContainer = HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 6)
		card.add_child(hbox)

		var lbl: Label = Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.add_theme_font_size_override("font_size", 9)
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.text = "%s\nLấy: %s -> Giao: %s\nTiền công: +%s | Tốn: -%.0f Thể lực" % [
			str(job_item["title"]),
			str(job_item["pickup_name"]),
			str(job_item["dropoff_name"]),
			EconomyEngine.format_vnd(float(job_item["pay"]), true),
			float(job_item["energy"]),
		]
		hbox.add_child(lbl)

		var job_id: String = str(job_item["id"])
		var accept_btn: Button = Button.new()
		accept_btn.text = "Nhận Đơn"
		accept_btn.custom_minimum_size = Vector2(74.0, 28.0)
		accept_btn.add_theme_font_size_override("font_size", 9)
		accept_btn.disabled = has_active or EconomyEngine.player_energy < float(job_item["energy"])
		_style_button(accept_btn, Color("#15803d"), Color("#16a34a"), Color("#166534"), Color("#86efac"))
		accept_btn.pressed.connect(func() -> void:
			var res: Dictionary = GameManager.accept_delivery_job(job_id)
			var ok: bool = bool(res.get("success", false))
			EventBus.notification_pushed.emit(str(res.get("message", "")), "success" if ok else "warn")
			if ok:
				closed.emit()
			else:
				refresh_ui()
		)
		hbox.add_child(accept_btn)
		job_list_vbox.add_child(card)


func _refresh_map_tab() -> void:
	for c: Node in map_list_vbox.get_children():
		c.queue_free()

	# Bản đồ trực quan toàn thành phố (chạm bất kỳ vị trí nào để ghim -> bấm nút 'Đi' để nhân vật di chuyển!)
	var map_hint: Label = Label.new()
	map_hint.text = "Chạm vào bất kỳ điểm nào trên bản đồ để ghim vị trí, rồi bấm nút 'Đi' để nhân vật tự di chuyển:"
	map_hint.add_theme_font_size_override("font_size", 9)
	map_hint.add_theme_color_override("font_color", Color("#fde047"))
	map_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	map_list_vbox.add_child(map_hint)

	var minimap: CityMinimap = CityMinimap.new()
	map_list_vbox.add_child(minimap)

	# Thanh xác nhận "Đi" chỉ hiện ra sau khi người chơi chạm ghim 1 điểm trên bản đồ
	var pin_bar: PanelContainer = PanelContainer.new()
	pin_bar.visible = false
	pin_bar.add_theme_stylebox_override("panel", _make_box(Color("#13253b"), Color("#38bdf8"), 1, 5, 8, 5))
	var pin_hbox: HBoxContainer = HBoxContainer.new()
	pin_hbox.add_theme_constant_override("separation", 6)
	pin_bar.add_child(pin_hbox)

	var pin_lbl: Label = Label.new()
	pin_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pin_lbl.add_theme_font_size_override("font_size", 9)
	pin_lbl.add_theme_color_override("font_color", Color("#e0f2fe"))
	pin_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pin_hbox.add_child(pin_lbl)

	var pinned_state: Dictionary = {"pos": Vector2.ZERO, "label": ""}

	var cancel_pin_btn: Button = Button.new()
	cancel_pin_btn.text = "Hủy"
	cancel_pin_btn.custom_minimum_size = Vector2(48.0, 26.0)
	cancel_pin_btn.add_theme_font_size_override("font_size", 9)
	_style_button(cancel_pin_btn, Color("#475569"), Color("#64748b"), Color("#334155"), Color("#94a3b8"))
	cancel_pin_btn.pressed.connect(func() -> void:
		minimap.clear_pin()
		pin_bar.visible = false
	)
	pin_hbox.add_child(cancel_pin_btn)

	var confirm_go_btn: Button = Button.new()
	confirm_go_btn.text = "Đi"
	confirm_go_btn.custom_minimum_size = Vector2(64.0, 26.0)
	confirm_go_btn.add_theme_font_size_override("font_size", 10)
	_style_button(confirm_go_btn, Color("#15803d"), Color("#16a34a"), Color("#166534"), Color("#86efac"))
	confirm_go_btn.pressed.connect(func() -> void:
		closed.emit()
		EventBus.auto_walk_point_requested.emit(pinned_state["pos"] as Vector2, str(pinned_state["label"]))
	)
	pin_hbox.add_child(confirm_go_btn)
	map_list_vbox.add_child(pin_bar)

	minimap.point_pinned.connect(func(world_pos: Vector2, label: String) -> void:
		pinned_state["pos"] = world_pos
		pinned_state["label"] = label
		pin_lbl.text = "Đã chọn: %s" % label
		pin_bar.visible = true
	)

	var ordered_places: Array[String] = [
		"phong_tro", "cua_hang", "quan_co_ba", "quan_via_he", "chung_cu", "cho_dau_moi"
	]
	for loc_id: String in ordered_places:
		var info: Dictionary = GameManager.LOCATIONS[loc_id] as Dictionary
		var card: PanelContainer = PanelContainer.new()
		card.add_theme_stylebox_override("panel", _make_box(Color("#192334"), Color("#334155"), 1, 4, 6, 4))

		var hbox: HBoxContainer = HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 6)
		card.add_child(hbox)

		var lbl: Label = Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.add_theme_font_size_override("font_size", 9)
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.text = "%s\n%s" % [str(info["name"]), str(info["desc"])]
		hbox.add_child(lbl)

		var go_btn: Button = Button.new()
		go_btn.text = "Tự đi tới"
		go_btn.custom_minimum_size = Vector2(78.0, 26.0)
		go_btn.add_theme_font_size_override("font_size", 9)
		_style_button(go_btn, Color("#15803d"), Color("#16a34a"), Color("#166534"), Color("#86efac"))
		go_btn.pressed.connect(func() -> void:
			closed.emit()
			EventBus.auto_walk_requested.emit(loc_id)
		)
		hbox.add_child(go_btn)
		map_list_vbox.add_child(card)


func _refresh_vehicle_tab() -> void:
	if vehicle_list_vbox == null:
		return
	for c: Node in vehicle_list_vbox.get_children():
		c.queue_free()

	var order: Array[String] = ["walk", "bicycle", "motorbike", "car"]
	for vid: String in order:
		var info: Dictionary = GameManager.VEHICLES[vid] as Dictionary
		var owned: bool = GameManager.owned_vehicles.has(vid)
		var equipped: bool = (GameManager.equipped_vehicle == vid)
		var price: float = float(info["price"])

		var card: PanelContainer = PanelContainer.new()
		var border_c: Color = Color("#4ade80") if equipped else Color("#334155")
		card.add_theme_stylebox_override("panel", _make_box(Color("#192334"), border_c, 1, 4, 6, 5))

		var hbox: HBoxContainer = HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 6)
		card.add_child(hbox)

		var lbl: Label = Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.add_theme_font_size_override("font_size", 9)
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.text = "%s (Tốc độ: %d km/h)\n%s" % [
			str(info["name"]),
			int(info.get("speed_kmh", 5)),
			str(info["desc"]),
		]
		hbox.add_child(lbl)

		var btn: Button = Button.new()
		btn.custom_minimum_size = Vector2(78.0, 28.0)
		btn.add_theme_font_size_override("font_size", 9)
		if equipped:
			btn.text = "Đang dùng"
			btn.disabled = true
			_style_button(btn, Color("#15803d"), Color("#16a34a"), Color("#166534"), Color("#86efac"))
		elif owned:
			btn.text = "Sử dụng"
			_style_button(btn, Color("#1d4ed8"), Color("#2563eb"), Color("#1e40af"), Color("#93c5fd"))
		else:
			btn.text = "Mua %s" % EconomyEngine.format_vnd(price, true)
			btn.disabled = EconomyEngine.cash < price
			_style_button(btn, Color("#b45309"), Color("#d97706"), Color("#92400e"), Color("#fde047"))

		var target_id: String = vid
		btn.pressed.connect(func() -> void:
			var res: Dictionary = GameManager.buy_or_equip_vehicle(target_id)
			var ok: bool = bool(res.get("success", false))
			EventBus.notification_pushed.emit(str(res.get("message", "")), "success" if ok else "warn")
			refresh_ui()
		)
		hbox.add_child(btn)
		vehicle_list_vbox.add_child(card)


func _refresh_profile_tab() -> void:
	var origin: Dictionary = GameManager.ORIGINS.get(GameManager.origin_id, GameManager.ORIGINS["merchant"]) as Dictionary
	profile_info_label.text = (
		"Tên nhân vật: %s\n"
		+ "Xuất thân: %s\n"
		+ "Ngày khởi nghiệp: Ngày %d\n"
		+ "Số đơn giao hàng đã hoàn thành: %d đơn\n"
		+ "Mô hình đang chạy: %s\n"
		+ "Tiền mặt hiện có: %s | Tài sản ròng: %s"
	) % [
		GameManager.player_name,
		str(origin["title"]),
		GameManager.current_day,
		GameManager.deliveries_completed,
		str(EconomyEngine.get_current_model_info()["name"]),
		EconomyEngine.format_vnd(EconomyEngine.cash),
		EconomyEngine.format_vnd(EconomyEngine.get_net_worth()),
	]


func _apply_styles() -> void:
	phone_panel.add_theme_stylebox_override("panel", _make_box(Color("#0f172afa"), Color("#38bdf8"), 2, 10, 10, 8))
	tabs.add_theme_stylebox_override("panel", _make_box(Color("#111927"), Color("#334155"), 1, 4, 6, 6))
	active_job_box.add_theme_stylebox_override("panel", _make_box(Color("#2a1f0e"), Color("#f59e0b"), 1, 4, 6, 5))

	_style_button(close_btn, Color("#991b1b"), Color("#b91c1c"), Color("#7f1d1d"), Color("#fca5a5"))
	_style_button(view_report_btn, Color("#15803d"), Color("#16a34a"), Color("#166534"), Color("#86efac"))
	_style_button(cancel_job_btn, Color("#7f1d1d"), Color("#991b1b"), Color("#450a0a"), Color("#fca5a5"))
	_style_button(replay_tutorial_btn, Color("#1d4ed8"), Color("#2563eb"), Color("#1e40af"), Color("#93c5fd"))
	_style_button(new_char_btn, Color("#9a3412"), Color("#c2410c"), Color("#7c2d12"), Color("#fdba74"))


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
	btn.add_theme_stylebox_override("normal", _make_box(normal_col, border_col, 1, 4, 6, 3))
	btn.add_theme_stylebox_override("hover", _make_box(hover_col, border_col, 1, 4, 6, 3))
	btn.add_theme_stylebox_override("pressed", _make_box(press_col, border_col, 1, 4, 6, 3))
	btn.add_theme_stylebox_override("disabled", _make_box(Color("#1f2937aa"), Color("#475569"), 1, 4, 6, 3))
	btn.add_theme_color_override("font_color", Color("#ffffff"))
	btn.add_theme_color_override("font_disabled_color", Color("#94a3b8"))
