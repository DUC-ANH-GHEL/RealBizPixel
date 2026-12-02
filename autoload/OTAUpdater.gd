extends Node
## Hệ thống Cập Nhật Nóng trong game (In-App OTA Updater qua file update.pck trên GitHub Releases).
## Khi mở game trên iPhone/Android/PC, tự động kiểm tra version.json -> nếu có bản mới,
## hiện popup "Có bản cập nhật mới! [Cập nhật ngay]" -> tải về trong ~3 giây và nạp lại game ngay!

const VERSION_URL: String = "https://github.com/DUC-ANH-GHEL/RealBizPixel/releases/download/ota-latest/version.json"
const DEFAULT_PCK_URL: String = "https://github.com/DUC-ANH-GHEL/RealBizPixel/releases/download/ota-latest/update.pck"
const PATCH_PATH: String = "user://ota_patch.pck"
const META_PATH: String = "user://ota_meta.json"

## Số build nền đóng gói sẵn trong bản cài TestFlight này (tự động ghi đè khi CI build).
const BASE_BUILD_NUMBER: int = 26

var installed_build: int = BASE_BUILD_NUMBER
var latest_remote_build: int = BASE_BUILD_NUMBER
var latest_remote_notes: String = ""
var latest_pck_url: String = DEFAULT_PCK_URL

var _is_checking: bool = false
var _is_downloading: bool = false
var _manual_check: bool = false

var _http_check: HTTPRequest = null
var _http_download: HTTPRequest = null

# Popup UI Layer (Layer 100 — luôn nổi trên cùng)
var _canvas: CanvasLayer = null
var _overlay: ColorRect = null
var _panel: PanelContainer = null
var _title_lbl: Label = null
var _desc_lbl: Label = null
var _progress_bar: ProgressBar = null
var _status_lbl: Label = null
var _update_btn: Button = null
var _later_btn: Button = null


func _init() -> void:
	# Nạp gói OTA ngay trong _init() (TRƯỚC KHI các Autoload khác như PlaceholderArt, GameManager, EconomyEngine được nạp!)
	_load_local_meta_and_patch()


func _ready() -> void:
	_setup_http_nodes()
	_build_popup_ui()
	# Không gọi mạng khi chạy headless test trên CI/PC
	if DisplayServer.get_name() == "headless":
		return
	call_deferred("check_for_updates", false)


func _load_local_meta_and_patch() -> void:
	installed_build = BASE_BUILD_NUMBER
	if FileAccess.file_exists(META_PATH):
		var f: FileAccess = FileAccess.open(META_PATH, FileAccess.READ)
		if f != null:
			var parsed: Variant = JSON.parse_string(f.get_as_text())
			f.close()
			if parsed is Dictionary:
				var meta: Dictionary = parsed as Dictionary
				var saved_build: int = int(meta.get("installed_build", BASE_BUILD_NUMBER))
				if saved_build > BASE_BUILD_NUMBER and FileAccess.file_exists(PATCH_PATH):
					var ok: bool = ProjectSettings.load_resource_pack(PATCH_PATH, true)
					if ok:
						installed_build = saved_build
				elif saved_build <= BASE_BUILD_NUMBER and FileAccess.file_exists(PATCH_PATH):
					# Bản TestFlight mới hơn bản patch cũ -> xóa patch cũ cho sạch
					DirAccess.remove_absolute(PATCH_PATH)


func _setup_http_nodes() -> void:
	_http_check = HTTPRequest.new()
	_http_check.timeout = 8.0
	_http_check.request_completed.connect(_on_version_check_completed)
	add_child(_http_check)

	_http_download = HTTPRequest.new()
	_http_download.timeout = 60.0
	_http_download.download_file = PATCH_PATH
	_http_download.request_completed.connect(_on_pck_download_completed)
	add_child(_http_download)


func _process(_delta: float) -> void:
	if _is_downloading and _http_download != null and _progress_bar != null:
		var total: int = _http_download.get_body_size()
		var got: int = _http_download.get_downloaded_bytes()
		if total > 0:
			var pct: float = clampf(float(got) / float(total) * 100.0, 0.0, 100.0)
			_progress_bar.value = pct
			_status_lbl.text = "Đang tải gói cập nhật... %.0f%% (%d KB)" % [pct, int(got / 1024)]
		elif got > 0:
			_status_lbl.text = "Đang tải gói cập nhật... %d KB" % int(got / 1024)


func check_for_updates(is_manual: bool = true) -> void:
	if _is_checking or _is_downloading:
		return
	_is_checking = true
	_manual_check = is_manual
	var url: String = "%s?t=%d" % [VERSION_URL, int(Time.get_unix_time_from_system())]
	var err: Error = _http_check.request(url)
	if err != OK:
		_is_checking = false
		if _manual_check:
			EventBus.notification_pushed.emit("Không thể kết nối máy chủ cập nhật lúc này.", "warn")


func _on_version_check_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	_is_checking = false
	if result != HTTPRequest.RESULT_SUCCESS or response_code != 200:
		if _manual_check:
			EventBus.notification_pushed.emit(
				"Chưa kiểm tra được bản cập nhật (HTTP %d). Hãy đảm bảo repo GitHub đang mở Public." % response_code,
				"warn"
			)
		return

	var text: String = body.get_string_from_utf8()
	var parsed: Variant = JSON.parse_string(text)
	if not (parsed is Dictionary):
		return

	var data: Dictionary = parsed as Dictionary
	var remote_build: int = int(data.get("build", 0))
	var notes: String = str(data.get("notes", "Cập nhật tính năng & cải thiện trải nghiệm mới."))
	var pck_url: String = str(data.get("pck_url", DEFAULT_PCK_URL))

	latest_remote_build = remote_build
	latest_remote_notes = notes
	latest_pck_url = pck_url if not pck_url.is_empty() else DEFAULT_PCK_URL

	if remote_build > installed_build:
		_show_update_popup(remote_build, notes)
	elif _manual_check:
		EventBus.notification_pushed.emit(
			"Bạn đang dùng phiên bản mới nhất (Bản #%d)!" % installed_build,
			"success"
		)


func _show_update_popup(remote_build: int, notes: String) -> void:
	if _canvas == null:
		return
	_title_lbl.text = "Có bản cập nhật mới! (#%d)" % remote_build
	_desc_lbl.text = "Bản hiện tại: #%d -> Bản mới: #%d\n\n%s\n\nTải nhanh ngay trong game (~3 giây), không cần mở TestFlight!" % [
		installed_build, remote_build, notes
	]
	_progress_bar.visible = false
	_progress_bar.value = 0.0
	_status_lbl.visible = false
	_update_btn.disabled = false
	_update_btn.text = "Cập nhật ngay"
	_later_btn.disabled = false
	_canvas.visible = true


func _start_download() -> void:
	if _is_downloading:
		return
	_is_downloading = true
	_update_btn.disabled = true
	_later_btn.disabled = true
	_progress_bar.visible = true
	_progress_bar.value = 5.0
	_status_lbl.visible = true
	_status_lbl.text = "Đang kết nối tải gói cập nhật..."

	var url: String = "%s?t=%d" % [latest_pck_url, int(Time.get_unix_time_from_system())]
	var err: Error = _http_download.request(url)
	if err != OK:
		_is_downloading = false
		_update_btn.disabled = false
		_later_btn.disabled = false
		_status_lbl.text = "Lỗi bắt đầu tải xuống. Vui lòng thử lại!"


func _on_pck_download_completed(result: int, response_code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	_is_downloading = false
	if result != HTTPRequest.RESULT_SUCCESS or response_code != 200:
		_update_btn.disabled = false
		_later_btn.disabled = false
		_status_lbl.text = "Tải thất bại (HTTP %d). Hãy kiểm tra mạng và thử lại!" % response_code
		return

	_progress_bar.value = 100.0
	_status_lbl.text = "Đang áp dụng bản cập nhật mới..."

	var loaded: bool = ProjectSettings.load_resource_pack(PATCH_PATH, true)
	if not loaded:
		_update_btn.disabled = false
		_later_btn.disabled = false
		_status_lbl.text = "Không thể nạp gói cập nhật. Vui lòng thử lại!"
		return

	installed_build = latest_remote_build
	var meta: Dictionary = {
		"installed_build": installed_build,
		"updated_at": Time.get_unix_time_from_system(),
	}
	var f: FileAccess = FileAccess.open(META_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(meta))
		f.close()

	_title_lbl.text = "CẬP NHẬT THÀNH CÔNG (#%d)" % installed_build
	_desc_lbl.text = "Gói cập nhật mới đã sẵn sàng!\nBấm nút bên dưới để áp dụng và khởi động lại game ngay."
	_status_lbl.text = "Sẵn sàng áp dụng."
	_update_btn.visible = false
	_later_btn.visible = true
	_later_btn.disabled = false
	_later_btn.text = "Khởi động lại ngay"
	if not _later_btn.pressed.is_connected(_on_restart_now_pressed):
		_later_btn.pressed.connect(_on_restart_now_pressed)
	EventBus.notification_pushed.emit("Đã tải xong bản #%d — bấm 'Khởi động lại ngay'!" % installed_build, "success")


func _on_restart_now_pressed() -> void:
	_canvas.visible = false
	if OS.has_feature("pc"):
		OS.set_restart_on_exit(true)
		get_tree().quit()
		return
	# Trên iOS/Android: xóa cache hình ảnh cũ và nạp lại toàn bộ màn chơi ngay lập tức!
	if PlaceholderArt != null and PlaceholderArt.has_method("clear_cache"):
		PlaceholderArt.clear_cache()
	get_tree().change_scene_to_file("res://scenes/world/MainWorld.tscn")


func _build_popup_ui() -> void:
	_canvas = CanvasLayer.new()
	_canvas.layer = 100
	_canvas.visible = false
	add_child(_canvas)

	_overlay = ColorRect.new()
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.color = Color(0.03, 0.05, 0.09, 0.78)
	_canvas.add_child(_overlay)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.add_child(center)

	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(300.0, 190.0)
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color("#121a2bf5")
	sb.border_color = Color("#4ade80")
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12
	_panel.add_theme_stylebox_override("panel", sb)
	center.add_child(_panel)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	_panel.add_child(vbox)

	_title_lbl = Label.new()
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_font_size_override("font_size", 13)
	_title_lbl.add_theme_color_override("font_color", Color("#4ade80"))
	vbox.add_child(_title_lbl)

	_desc_lbl = Label.new()
	_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_desc_lbl.add_theme_font_size_override("font_size", 10)
	_desc_lbl.add_theme_color_override("font_color", Color("#e2e8f0"))
	vbox.add_child(_desc_lbl)

	_progress_bar = ProgressBar.new()
	_progress_bar.min_value = 0.0
	_progress_bar.max_value = 100.0
	_progress_bar.custom_minimum_size = Vector2(0.0, 14.0)
	_progress_bar.visible = false
	vbox.add_child(_progress_bar)

	_status_lbl = Label.new()
	_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_lbl.add_theme_font_size_override("font_size", 9)
	_status_lbl.add_theme_color_override("font_color", Color("#fde047"))
	_status_lbl.visible = false
	vbox.add_child(_status_lbl)

	var btn_row: HBoxContainer = HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 10)
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_child(btn_row)

	_later_btn = Button.new()
	_later_btn.text = "Để sau"
	_later_btn.custom_minimum_size = Vector2(96.0, 34.0)
	_later_btn.add_theme_font_size_override("font_size", 10)
	_later_btn.pressed.connect(func() -> void: _canvas.visible = false)
	btn_row.add_child(_later_btn)

	_update_btn = Button.new()
	_update_btn.text = "Cập nhật ngay"
	_update_btn.custom_minimum_size = Vector2(138.0, 34.0)
	_update_btn.add_theme_font_size_override("font_size", 11)
	var ub_sb: StyleBoxFlat = StyleBoxFlat.new()
	ub_sb.bg_color = Color("#16a34a")
	ub_sb.border_color = Color("#86efac")
	ub_sb.set_border_width_all(1)
	ub_sb.set_corner_radius_all(6)
	_update_btn.add_theme_stylebox_override("normal", ub_sb)
	_update_btn.add_theme_color_override("font_color", Color("#ffffff"))
	_update_btn.pressed.connect(_start_download)
	btn_row.add_child(_update_btn)
