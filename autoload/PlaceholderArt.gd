extends Node
## Procedural Pixel Art generator (16x16 & 32x32 ImageTextures) for MVP.
## Decoupled via key-based lookup so real SpriteSheets from itch.io can replace
## placeholder textures in 1 minute without modifying scene scripts.

## Toggle to true to use downloaded LimeZu 16x16 SpriteSheets (with automatic procedural fallback).
var use_external_assets: bool = true

const LIMEZU_DIR: String = "res://assets/sprites/limezu/Modern tiles_Free"
const LIMEZU_ROOM_BUILDER: String = LIMEZU_DIR + "/Interiors_free/16x16/Room_Builder_free_16x16.png"
const LIMEZU_INTERIORS: String = LIMEZU_DIR + "/Interiors_free/16x16/Interiors_free_16x16.png"
const LIMEZU_CHAR_NAMES: Array[String] = ["Adam", "Alex", "Amelia", "Bob"]
const KENNEY_CITY_SHEET: String = "res://assets/sprites/kenney_modern_city/Tilemap/tilemap_packed.png"

## Optional mapping from art key -> external resource path.
const EXTERNAL_ASSET_PATHS: Dictionary = {}

var _texture_cache: Dictionary = {}
var _sheet_image_cache: Dictionary = {}


func _get_limezu_region(sheet_path: String, region: Rect2i, cache_key: String) -> ImageTexture:
	if not use_external_assets:
		return null
	if _texture_cache.has(cache_key):
		return _texture_cache[cache_key] as ImageTexture
	var sheet_img: Image = _load_sheet_image(sheet_path)
	if sheet_img == null:
		return null
	if region.position.x + region.size.x > sheet_img.get_width() or region.position.y + region.size.y > sheet_img.get_height():
		return null
	var sub: Image = sheet_img.get_region(region)
	return _finalize_texture(cache_key, sub)


func _load_sheet_image(sheet_path: String) -> Image:
	if _sheet_image_cache.has(sheet_path):
		return _sheet_image_cache[sheet_path] as Image
	if not ResourceLoader.exists(sheet_path):
		return null
	var tex: Resource = load(sheet_path)
	if tex is Texture2D:
		var img: Image = (tex as Texture2D).get_image()
		if img != null:
			if img.is_compressed():
				img.decompress()
			_sheet_image_cache[sheet_path] = img
			return img
	return null


func _ready() -> void:
	# Pre-warm commonly used textures so first frame has zero hitching.
	get_wood_floor()
	get_brick_wall()
	get_computer_desk()
	get_product_shelf()
	get_player_texture()


## Unified asset resolver. Supports 1-minute swap to real PNG assets later.
func get_art(key: String) -> Texture2D:
	if use_external_assets and EXTERNAL_ASSET_PATHS.has(key):
		var ext_path: String = str(EXTERNAL_ASSET_PATHS[key])
		if ResourceLoader.exists(ext_path):
			var loaded: Resource = load(ext_path)
			if loaded is Texture2D:
				return loaded as Texture2D

	match key:
		"wood_floor":
			return get_wood_floor()
		"brick_wall":
			return get_brick_wall()
		"sidewalk_tile":
			return get_sidewalk_tile()
		"road_tile":
			return get_road_tile()
		"doormat_tile":
			return get_doormat_tile()
		"grass_tile":
			return get_grass_tile()
		"computer_desk":
			return get_computer_desk()
		"product_shelf":
			return get_product_shelf()
		"cash_counter":
			return get_cash_counter()
		"bed":
			return get_bed_texture()
		"food_stall":
			return get_food_stall_texture()
		"market_stall":
			return get_market_stall_texture()
		"apartment_gate":
			return get_apartment_gate_texture()
		"delivery_bag":
			return get_delivery_bag_texture()
		"shipping_box":
			return get_shipping_box()
		"player":
			return get_player_texture()
		"employee_marketing":
			return get_employee_texture("marketing")
		"employee_sales_warehouse":
			return get_employee_texture("sales_warehouse")
		"customer_0":
			return get_customer_texture(0)
		"customer_1":
			return get_customer_texture(1)
		"customer_2":
			return get_customer_texture(2)
		"customer_3":
			return get_customer_texture(3)
		"emotion_happy":
			return get_emotion_icon("happy")
		"emotion_angry":
			return get_emotion_icon("angry")
		"emotion_sleepy":
			return get_emotion_icon("sleepy")
		"emotion_phone":
			return get_emotion_icon("phone")
		"emotion_money":
			return get_emotion_icon("money")
		"emotion_warning":
			return get_emotion_icon("warning")
		_:
			push_warning("PlaceholderArt: Unknown art key '%s', returning fallback." % key)
			return _get_fallback_texture()


func clear_cache() -> void:
	_texture_cache.clear()


# ==============================================================================
# ENVIRONMENT TILES (16x16)
# ==============================================================================

## 16x16 Stardew/LimeZu-style warm wooden floor planks.
func get_wood_floor() -> ImageTexture:
	var lz: ImageTexture = _get_limezu_region(LIMEZU_ROOM_BUILDER, Rect2i(176, 208, 16, 16), "lz_wood_floor")
	if lz != null:
		return lz
	var cache_key: String = "wood_floor"
	if _texture_cache.has(cache_key):
		return _texture_cache[cache_key] as ImageTexture

	var img: Image = Image.create_empty(16, 16, false, Image.FORMAT_RGBA8)
	var base_a: Color = Color("#b87c4b")
	var base_b: Color = Color("#a86e40")
	var highlight: Color = Color("#ca8f5c")
	var grain: Color = Color("#965f36")
	var seam: Color = Color("#6e4324")

	img.fill(base_a)

	# Alternate horizontal planks (4px tall each)
	for plank_idx: int in range(4):
		var y0: int = plank_idx * 4
		var plank_col: Color = base_a if (plank_idx % 2 == 0) else base_b
		_fill_rect(img, 0, y0, 16, 4, plank_col)
		# Top subtle highlight & bottom plank seam
		_fill_rect(img, 0, y0, 16, 1, highlight if plank_idx % 2 == 0 else base_a)
		_fill_rect(img, 0, y0 + 3, 16, 1, seam)

	# Vertical plank joints (staggered)
	_fill_rect(img, 7, 0, 1, 4, seam)
	_fill_rect(img, 13, 4, 1, 4, seam)
	_fill_rect(img, 3, 8, 1, 4, seam)
	_fill_rect(img, 10, 12, 1, 4, seam)

	# Subtle wood grain pixels
	var grain_coords: Array[Vector2i] = [
		Vector2i(2, 1), Vector2i(3, 1), Vector2i(11, 2), Vector2i(12, 2),
		Vector2i(4, 5), Vector2i(5, 5), Vector2i(9, 6),
		Vector2i(6, 9), Vector2i(7, 9), Vector2i(13, 10),
		Vector2i(1, 13), Vector2i(2, 13), Vector2i(13, 14)
	]
	for p: Vector2i in grain_coords:
		img.set_pixel(p.x, p.y, grain)

	return _finalize_texture(cache_key, img)


## 16x16 red-brown brick wall with mortar lines and shading.
func get_brick_wall() -> ImageTexture:
	var lz: ImageTexture = _get_limezu_region(LIMEZU_ROOM_BUILDER, Rect2i(176, 80, 16, 16), "lz_brick_wall")
	if lz != null:
		return lz
	var cache_key: String = "brick_wall"
	if _texture_cache.has(cache_key):
		return _texture_cache[cache_key] as ImageTexture

	var img: Image = Image.create_empty(16, 16, false, Image.FORMAT_RGBA8)
	var mortar: Color = Color("#594943")
	var brick_a: Color = Color("#9e4738")
	var brick_b: Color = Color("#8a3b2e")
	var brick_hi: Color = Color("#b85a48")
	var brick_sh: Color = Color("#6e2c22")

	img.fill(mortar)

	# 4 rows of bricks, 3px high + 1px mortar
	var row_offsets: Array[int] = [0, 4, 0, 4]
	for row: int in range(4):
		var y: int = row * 4
		var offset: int = row_offsets[row]
		var brick_idx: int = 0
		for bx: int in range(-4, 16, 8):
			var x: int = bx + offset
			var col: Color = brick_a if ((row + brick_idx) % 2 == 0) else brick_b
			brick_idx += 1
			_fill_rect_clipped(img, x, y, 7, 3, col)
			_fill_rect_clipped(img, x, y, 7, 1, brick_hi)
			_fill_rect_clipped(img, x, y + 2, 7, 1, brick_sh)

	return _finalize_texture(cache_key, img)


## 16x16 sidewalk stone tile for the street outside the office/shop.
func get_sidewalk_tile() -> ImageTexture:
	var lz: ImageTexture = _get_limezu_region(LIMEZU_ROOM_BUILDER, Rect2i(176, 176, 16, 16), "lz_sidewalk")
	if lz != null:
		return lz
	var cache_key: String = "sidewalk_tile"
	if _texture_cache.has(cache_key):
		return _texture_cache[cache_key] as ImageTexture

	var img: Image = Image.create_empty(16, 16, false, Image.FORMAT_RGBA8)
	var stone: Color = Color("#9ea4ab")
	var light: Color = Color("#b5bcc4")
	var dark: Color = Color("#7c828a")
	var crack: Color = Color("#636870")

	img.fill(stone)
	_fill_rect(img, 0, 0, 16, 1, light)
	_fill_rect(img, 0, 0, 1, 16, light)
	_fill_rect(img, 0, 15, 16, 1, dark)
	_fill_rect(img, 15, 0, 1, 16, dark)
	_fill_rect(img, 0, 8, 16, 1, crack)
	_fill_rect(img, 8, 0, 1, 8, crack)
	img.set_pixel(3, 4, dark)
	img.set_pixel(12, 11, light)
	img.set_pixel(5, 13, dark)

	return _finalize_texture(cache_key, img)


## 16x16 dark asphalt street tile with center yellow lane stripe.
func get_road_tile() -> ImageTexture:
	var cache_key: String = "road_tile"
	if _texture_cache.has(cache_key):
		return _texture_cache[cache_key] as ImageTexture

	var img: Image = Image.create_empty(16, 16, false, Image.FORMAT_RGBA8)
	var asphalt: Color = Color("#3b414a")
	var dark: Color = Color("#30353d")
	var light: Color = Color("#4a515c")
	var stripe: Color = Color("#facc15")

	img.fill(asphalt)
	_fill_rect(img, 3, 7, 10, 2, stripe)
	img.set_pixel(2, 3, light)
	img.set_pixel(11, 4, dark)
	img.set_pixel(6, 12, light)
	img.set_pixel(13, 13, dark)

	return _finalize_texture(cache_key, img)


## 16x16 clean asphalt lane tile (no center stripe, for outer lanes).
func get_road_plain_tile() -> ImageTexture:
	var cache_key: String = "road_plain_tile"
	if _texture_cache.has(cache_key):
		return _texture_cache[cache_key] as ImageTexture

	var img: Image = Image.create_empty(16, 16, false, Image.FORMAT_RGBA8)
	img.fill(Color("#3b414a"))
	img.set_pixel(3, 4, Color("#4a515c"))
	img.set_pixel(12, 11, Color("#30353d"))
	img.set_pixel(8, 2, Color("#30353d"))
	return _finalize_texture(cache_key, img)


## 16x32 lush Kenney Modern City cypress tree (with procedural fallback).
func get_tree_texture() -> ImageTexture:
	var kn: ImageTexture = get_kenney_city_tile(31, 10, 1, 2)
	if kn != null:
		return kn
	var cache_key: String = "tree"
	if _texture_cache.has(cache_key):
		return _texture_cache[cache_key] as ImageTexture

	var img: Image = Image.create_empty(32, 32, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	# Ground shadow
	_fill_rect(img, 7, 26, 18, 4, Color(0, 0, 0, 0.25))
	# Trunk
	_fill_rect(img, 13, 19, 6, 9, Color("#241914"))
	_fill_rect(img, 14, 20, 4, 7, Color("#7c4a2a"))
	_fill_rect(img, 15, 20, 2, 7, Color("#9a6338"))
	# Leafy canopy (layered shaded pixel ovals)
	_fill_rect(img, 6, 6, 20, 15, Color("#1b4332"))
	_fill_rect(img, 4, 9, 24, 10, Color("#1b4332"))
	_fill_rect(img, 7, 7, 18, 13, Color("#2d6a4f"))
	_fill_rect(img, 5, 10, 22, 8, Color("#2d6a4f"))
	_fill_rect(img, 8, 5, 16, 9, Color("#40916c"))
	_fill_rect(img, 10, 6, 12, 5, Color("#52b788"))
	_fill_rect(img, 11, 7, 5, 2, Color("#74c69d"))
	return _finalize_texture(cache_key, img)


## 16x48 modern Kenney city street lamp (with procedural fallback).
func get_street_lamp_texture() -> ImageTexture:
	var kn: ImageTexture = get_kenney_city_tile(5, 16, 1, 3)
	if kn != null:
		return kn
	var cache_key: String = "street_lamp"
	if _texture_cache.has(cache_key):
		return _texture_cache[cache_key] as ImageTexture

	var img: Image = Image.create_empty(16, 32, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	_fill_rect(img, 4, 28, 8, 3, Color(0, 0, 0, 0.25))
	# Pole & base
	_fill_rect(img, 5, 26, 6, 3, Color("#334155"))
	_fill_rect(img, 7, 10, 2, 17, Color("#475569"))
	# Lantern housing + warm yellow glow
	_fill_rect(img, 4, 3, 8, 8, Color("#1e293b"))
	_fill_rect(img, 5, 4, 6, 6, Color("#fde047"))
	_fill_rect(img, 6, 5, 4, 4, Color("#fef9c3"))
	_fill_rect(img, 3, 2, 10, 2, Color("#334155"))
	return _finalize_texture(cache_key, img)


## 16x16 welcoming shop entrance mat tile.
func get_doormat_tile() -> ImageTexture:
	var cache_key: String = "doormat_tile"
	if _texture_cache.has(cache_key):
		return _texture_cache[cache_key] as ImageTexture

	var img: Image = Image.create_empty(16, 16, false, Image.FORMAT_RGBA8)
	img.fill(Color("#b87c4b"))
	_fill_rect(img, 1, 2, 14, 12, Color("#5c2b29"))
	_fill_rect(img, 2, 3, 12, 10, Color("#9e3d38"))
	_fill_rect(img, 3, 4, 10, 8, Color("#c9534b"))
	_fill_rect(img, 5, 7, 6, 2, Color("#f4d35e"))

	return _finalize_texture(cache_key, img)


## 16x16 lush pixel grass tile.
func get_grass_tile() -> ImageTexture:
	var cache_key: String = "grass_tile"
	if _texture_cache.has(cache_key):
		return _texture_cache[cache_key] as ImageTexture

	var img: Image = Image.create_empty(16, 16, false, Image.FORMAT_RGBA8)
	img.fill(Color("#5c9e47"))
	var light: Color = Color("#74b859")
	var dark: Color = Color("#468036")
	var blades_light: Array[Vector2i] = [
		Vector2i(2, 3), Vector2i(3, 2), Vector2i(11, 5), Vector2i(12, 4),
		Vector2i(6, 11), Vector2i(7, 10), Vector2i(13, 13)
	]
	var blades_dark: Array[Vector2i] = [
		Vector2i(2, 4), Vector2i(11, 6), Vector2i(6, 12), Vector2i(13, 14),
		Vector2i(1, 10), Vector2i(9, 2)
	]
	for p: Vector2i in blades_light:
		img.set_pixel(p.x, p.y, light)
	for p: Vector2i in blades_dark:
		img.set_pixel(p.x, p.y, dark)

	return _finalize_texture(cache_key, img)


# ==============================================================================
# FURNITURE & PROPS (32x32 & 16x16)
# ==============================================================================

## 32x32 workspace computer desk.
func get_computer_desk() -> ImageTexture:
	var lz: ImageTexture = _get_limezu_region(LIMEZU_INTERIORS, Rect2i(80, 576, 32, 32), "lz_computer_desk")
	if lz != null:
		return lz
	var cache_key: String = "computer_desk"
	if _texture_cache.has(cache_key):
		return _texture_cache[cache_key] as ImageTexture

	var img: Image = Image.create_empty(32, 32, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))

	var outline: Color = Color("#241914")
	var wood_top: Color = Color("#c78d56")
	var wood_hi: Color = Color("#dea770")
	var wood_front: Color = Color("#8f5c34")
	var wood_dark: Color = Color("#633d20")
	var shadow: Color = Color(0.0, 0.0, 0.0, 0.25)

	# Ground shadow
	_fill_rect(img, 3, 22, 26, 4, shadow)

	# Desk legs
	_fill_rect(img, 4, 20, 3, 5, wood_dark)
	_fill_rect(img, 25, 20, 3, 5, wood_dark)

	# Desk tabletop & front apron
	_fill_rect(img, 2, 7, 28, 15, outline)
	_fill_rect(img, 3, 8, 26, 10, wood_top)
	_fill_rect(img, 3, 8, 26, 2, wood_hi)
	_fill_rect(img, 3, 18, 26, 3, wood_front)

	# Monitor stand & screen (glowing dashboard chart)
	_fill_rect(img, 10, 2, 12, 9, outline)
	_fill_rect(img, 11, 3, 10, 7, Color("#3a4352"))
	_fill_rect(img, 12, 4, 8, 5, Color("#29b6f6"))
	# Tiny chart bars on monitor
	_fill_rect(img, 13, 7, 1, 2, Color("#a5f3fc"))
	_fill_rect(img, 15, 6, 1, 3, Color("#fde047"))
	_fill_rect(img, 17, 5, 1, 4, Color("#4ade80"))
	# Stand neck + base
	_fill_rect(img, 15, 11, 2, 2, Color("#2c3340"))
	_fill_rect(img, 13, 12, 6, 1, Color("#4c576b"))

	# Keyboard & mouse
	_fill_rect(img, 11, 14, 9, 3, Color("#3d4554"))
	_fill_rect(img, 12, 15, 7, 1, Color("#cfd8e3"))
	_fill_rect(img, 22, 14, 2, 3, Color("#cfd8e3"))

	# Coffee mug on left
	_fill_rect(img, 5, 12, 4, 4, outline)
	_fill_rect(img, 6, 13, 2, 2, Color("#f5f5f5"))
	img.set_pixel(6, 13, Color("#5c3a21"))

	# Office chair tucked in front
	_fill_rect(img, 12, 22, 8, 8, outline)
	_fill_rect(img, 13, 23, 6, 4, Color("#3b5bdb"))
	_fill_rect(img, 13, 27, 6, 2, Color("#2b44a8"))

	return _finalize_texture(cache_key, img)


## 32x32 stocked retail/warehouse product shelf with colorful goods.
func get_product_shelf() -> ImageTexture:
	var lz: ImageTexture = _get_limezu_region(LIMEZU_INTERIORS, Rect2i(160, 1088, 32, 32), "lz_product_shelf")
	if lz != null:
		return lz
	var cache_key: String = "product_shelf"
	if _texture_cache.has(cache_key):
		return _texture_cache[cache_key] as ImageTexture

	var img: Image = Image.create_empty(32, 32, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))

	var outline: Color = Color("#241914")
	var frame: Color = Color("#7d4f2a")
	var plank: Color = Color("#b37846")
	var back: Color = Color("#4a2d18")
	var shadow: Color = Color(0.0, 0.0, 0.0, 0.25)

	# Ground shadow
	_fill_rect(img, 4, 28, 24, 3, shadow)

	# Outer cabinet outline & wood frame
	_fill_rect(img, 3, 2, 26, 27, outline)
	_fill_rect(img, 4, 3, 24, 25, frame)
	_fill_rect(img, 6, 5, 20, 21, back)

	# 3 Shelf ledges
	_fill_rect(img, 5, 11, 22, 2, plank)
	_fill_rect(img, 5, 18, 22, 2, plank)
	_fill_rect(img, 5, 25, 22, 2, plank)

	# Top row products (colorful boxes & bottles)
	_fill_rect(img, 7, 6, 5, 5, Color("#e05a47"))
	_fill_rect(img, 8, 7, 3, 1, Color("#ff8c7a"))
	_fill_rect(img, 13, 7, 4, 4, Color("#4ea8de"))
	_fill_rect(img, 18, 6, 6, 5, Color("#f4c430"))
	_fill_rect(img, 19, 7, 4, 1, Color("#ffe680"))

	# Middle row products (cardboard parcels & green packs)
	_fill_rect(img, 7, 13, 6, 5, Color("#d49b63"))
	_fill_rect(img, 9, 13, 2, 5, Color("#f0cfa0"))
	_fill_rect(img, 14, 14, 5, 4, Color("#52b788"))
	_fill_rect(img, 20, 13, 5, 5, Color("#9b5de5"))

	# Bottom row products (bulk inventory boxes)
	_fill_rect(img, 7, 20, 8, 5, Color("#c98a50"))
	_fill_rect(img, 10, 20, 2, 5, Color("#e8c391"))
	_fill_rect(img, 16, 20, 8, 5, Color("#c98a50"))
	_fill_rect(img, 19, 20, 2, 5, Color("#e8c391"))

	return _finalize_texture(cache_key, img)


## 32x32 checkout counter with pixel cash register.
func get_cash_counter() -> ImageTexture:
	var lz: ImageTexture = _get_limezu_region(LIMEZU_INTERIORS, Rect2i(48, 880, 32, 32), "lz_cash_counter")
	if lz != null:
		return lz
	var cache_key: String = "cash_counter"
	if _texture_cache.has(cache_key):
		return _texture_cache[cache_key] as ImageTexture

	var img: Image = Image.create_empty(32, 32, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))

	var outline: Color = Color("#241914")
	_fill_rect(img, 2, 10, 28, 18, outline)
	_fill_rect(img, 3, 11, 26, 7, Color("#d9b382"))
	_fill_rect(img, 3, 18, 26, 9, Color("#8c5e35"))
	_fill_rect(img, 5, 20, 22, 5, Color("#734b28"))

	# Cash register
	_fill_rect(img, 10, 5, 10, 9, outline)
	_fill_rect(img, 11, 6, 8, 7, Color("#495057"))
	_fill_rect(img, 12, 7, 6, 2, Color("#51cf66"))
	_fill_rect(img, 12, 10, 6, 2, Color("#adb5bd"))

	return _finalize_texture(cache_key, img)


## 16x16 cardboard shipping box.
func get_shipping_box() -> ImageTexture:
	var cache_key: String = "shipping_box"
	if _texture_cache.has(cache_key):
		return _texture_cache[cache_key] as ImageTexture

	var img: Image = Image.create_empty(16, 16, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	_fill_rect(img, 2, 3, 12, 11, Color("#241914"))
	_fill_rect(img, 3, 4, 10, 4, Color("#d9a066"))
	_fill_rect(img, 3, 8, 10, 5, Color("#b57d47"))
	_fill_rect(img, 7, 4, 2, 9, Color("#f2d4a7"))

	return _finalize_texture(cache_key, img)


## Cozy rented-room bed (uses LimeZu 48x48 bed when available).
func get_bed_texture() -> ImageTexture:
	var lz: ImageTexture = _get_limezu_region(LIMEZU_INTERIORS, Rect2i(160, 16, 48, 48), "lz_bed")
	if lz != null:
		return lz
	var cache_key: String = "bed"
	if _texture_cache.has(cache_key):
		return _texture_cache[cache_key] as ImageTexture

	var img: Image = Image.create_empty(32, 32, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var outline: Color = Color("#241914")
	_fill_rect(img, 5, 2, 22, 28, outline)
	# Headboard & wooden frame
	_fill_rect(img, 6, 3, 20, 4, Color("#8f5c34"))
	_fill_rect(img, 6, 3, 20, 1, Color("#c78d56"))
	_fill_rect(img, 6, 27, 20, 2, Color("#6e4324"))
	# White sheet & pillow
	_fill_rect(img, 6, 7, 20, 20, Color("#f1f5f9"))
	_fill_rect(img, 8, 8, 16, 5, Color("#cbd5e1"))
	_fill_rect(img, 9, 8, 14, 4, Color("#ffffff"))
	# Cozy blue-teal quilt folded over bottom half
	_fill_rect(img, 6, 14, 20, 13, Color("#2a9d8f"))
	_fill_rect(img, 6, 14, 20, 2, Color("#52c4b4"))
	_fill_rect(img, 6, 24, 20, 3, Color("#1e766b"))
	return _finalize_texture(cache_key, img)


## 32x32 Vietnamese street food stall (Quán Ăn Cô Ba) with striped awning & soup pot.
func get_food_stall_texture() -> ImageTexture:
	var cache_key: String = "food_stall"
	if _texture_cache.has(cache_key):
		return _texture_cache[cache_key] as ImageTexture

	var img: Image = Image.create_empty(32, 32, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var outline: Color = Color("#241914")
	_fill_rect(img, 2, 3, 28, 25, outline)
	# Striped red & yellow Vietnamese awning
	for i: int in range(7):
		var col: Color = Color("#dc2626") if (i % 2 == 0) else Color("#facc15")
		_fill_rect(img, 3 + i * 4, 4, 4, 7, col)
	_fill_rect(img, 3, 11, 26, 2, Color("#991b1b"))
	# Stainless steel counter + steaming pho pot & bowls
	_fill_rect(img, 3, 13, 26, 14, Color("#d4d4d8"))
	_fill_rect(img, 3, 19, 26, 8, Color("#9ca3af"))
	# Pho pot
	_fill_rect(img, 6, 14, 7, 5, Color("#475569"))
	_fill_rect(img, 7, 15, 5, 2, Color("#fde047"))
	# Takeaway bowls / drinks
	_fill_rect(img, 16, 15, 4, 3, Color("#f97316"))
	_fill_rect(img, 22, 14, 4, 4, Color("#38bdf8"))
	return _finalize_texture(cache_key, img)


## Wholesale market supply booth (uses LimeZu stocked produce stall when available).
func get_market_stall_texture() -> ImageTexture:
	var lz: ImageTexture = _get_limezu_region(LIMEZU_INTERIORS, Rect2i(0, 848, 48, 32), "lz_market_stall")
	if lz != null:
		return lz
	var cache_key: String = "market_stall"
	if _texture_cache.has(cache_key):
		return _texture_cache[cache_key] as ImageTexture

	var img: Image = Image.create_empty(32, 32, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var outline: Color = Color("#241914")
	_fill_rect(img, 2, 3, 28, 25, outline)
	# Blue & white wholesale tarp canopy
	for i: int in range(7):
		var col: Color = Color("#2563eb") if (i % 2 == 0) else Color("#e2e8f0")
		_fill_rect(img, 3 + i * 4, 4, 4, 7, col)
	# Wooden counter + wholesale cartons
	_fill_rect(img, 3, 11, 26, 16, Color("#9a6338"))
	_fill_rect(img, 5, 13, 7, 6, Color("#d9a066"))
	_fill_rect(img, 7, 13, 2, 6, Color("#f2d4a7"))
	_fill_rect(img, 13, 13, 7, 6, Color("#d9a066"))
	_fill_rect(img, 21, 14, 6, 5, Color("#22c55e"))
	_fill_rect(img, 5, 21, 22, 4, Color("#6e4324"))
	return _finalize_texture(cache_key, img)


## Apartment / customer drop-off lobby entrance (uses LimeZu glass sliding doors).
func get_apartment_gate_texture() -> ImageTexture:
	var lz: ImageTexture = _get_limezu_region(LIMEZU_INTERIORS, Rect2i(80, 448, 32, 32), "lz_apt_gate")
	if lz != null:
		return lz
	var cache_key: String = "apartment_gate"
	if _texture_cache.has(cache_key):
		return _texture_cache[cache_key] as ImageTexture

	var img: Image = Image.create_empty(32, 32, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var outline: Color = Color("#1e293b")
	_fill_rect(img, 3, 2, 26, 28, outline)
	_fill_rect(img, 4, 3, 24, 26, Color("#cbd5e1"))
	_fill_rect(img, 4, 3, 24, 5, Color("#334155"))
	# Warm glass lobby doors
	_fill_rect(img, 9, 10, 14, 18, Color("#0f172a"))
	_fill_rect(img, 10, 11, 5, 16, Color("#38bdf8"))
	_fill_rect(img, 17, 11, 5, 16, Color("#38bdf8"))
	# Delivery reception mat
	_fill_rect(img, 10, 27, 12, 3, Color("#f59e0b"))
	return _finalize_texture(cache_key, img)


## Extra LimeZu Room_Builder floor & wall tiles for distinct building interiors.
func get_limezu_room_tile(tile_id: String) -> ImageTexture:
	match tile_id:
		"floor_cream":
			return _get_limezu_region(LIMEZU_ROOM_BUILDER, Rect2i(176, 112, 16, 16), "lz_floor_cream")
		"floor_mint":
			return _get_limezu_region(LIMEZU_ROOM_BUILDER, Rect2i(176, 144, 16, 16), "lz_floor_mint")
		"floor_redbrick":
			return _get_limezu_region(LIMEZU_ROOM_BUILDER, Rect2i(176, 80, 16, 16), "lz_floor_redbrick")
		"wall_wood":
			return _get_limezu_region(LIMEZU_ROOM_BUILDER, Rect2i(16, 176, 16, 16), "lz_wall_wood")
		"wall_cream":
			return _get_limezu_region(LIMEZU_ROOM_BUILDER, Rect2i(16, 112, 16, 16), "lz_wall_cream")
		"wall_slate":
			return _get_limezu_region(LIMEZU_ROOM_BUILDER, Rect2i(16, 272, 16, 16), "lz_wall_slate")
		"wall_darkwood":
			return _get_limezu_region(LIMEZU_ROOM_BUILDER, Rect2i(16, 208, 16, 16), "lz_wall_darkwood")
		_:
			return get_wood_floor()


## Extra LimeZu interior & doorway props (doors, windows, rugs, furniture, kitchen, market, lobby).
func get_limezu_decor(prop_id: String) -> ImageTexture:
	match prop_id:
		# Cửa nẻo & Cửa sổ (tách riêng từng cánh để làm hiệu ứng đóng/mở mượt)
		"door_wood_leaf":
			return _get_limezu_region(LIMEZU_INTERIORS, Rect2i(176, 384, 16, 32), "lz_door_wood_leaf")
		"door_wood_glass_leaf":
			return _get_limezu_region(LIMEZU_INTERIORS, Rect2i(192, 384, 16, 32), "lz_door_wood_glass_leaf")
		"door_glass_left":
			return _get_limezu_region(LIMEZU_INTERIORS, Rect2i(32, 448, 16, 32), "lz_door_glass_left")
		"door_glass_right":
			return _get_limezu_region(LIMEZU_INTERIORS, Rect2i(48, 448, 16, 32), "lz_door_glass_right")
		"door_lobby_left":
			return _get_limezu_region(LIMEZU_INTERIORS, Rect2i(80, 448, 16, 32), "lz_door_lobby_left")
		"door_lobby_right":
			return _get_limezu_region(LIMEZU_INTERIORS, Rect2i(96, 448, 16, 32), "lz_door_lobby_right")
		"door_wood_double":
			return _get_limezu_region(LIMEZU_INTERIORS, Rect2i(176, 384, 32, 32), "lz_door_wood_double")
		"door_glass_double":
			return _get_limezu_region(LIMEZU_INTERIORS, Rect2i(32, 448, 32, 32), "lz_door_glass_double")
		"door_shutter":
			return _get_limezu_region(LIMEZU_INTERIORS, Rect2i(16, 416, 32, 32), "lz_door_shutter")
		"window_curtain":
			return _get_limezu_region(LIMEZU_INTERIORS, Rect2i(64, 384, 48, 32), "lz_window_curtain")
		"window_wood":
			return _get_limezu_region(LIMEZU_INTERIORS, Rect2i(112, 384, 32, 32), "lz_window_wood")
		"window_glass":
			return _get_limezu_region(LIMEZU_INTERIORS, Rect2i(144, 384, 32, 32), "lz_window_glass")
		# Thảm trải sàn
		"rug_red":
			return _get_limezu_region(LIMEZU_INTERIORS, Rect2i(112, 240, 64, 48), "lz_rug_red")
		"rug_blue":
			return _get_limezu_region(LIMEZU_INTERIORS, Rect2i(176, 256, 32, 32), "lz_rug_blue")
		"rug_green":
			return _get_limezu_region(LIMEZU_INTERIORS, Rect2i(176, 288, 32, 32), "lz_rug_green")
		# Phòng trọ & Văn phòng
		"wardrobe":
			return _get_limezu_region(LIMEZU_INTERIORS, Rect2i(112, 768, 32, 48), "lz_wardrobe")
		"potted_plant":
			return _get_limezu_region(LIMEZU_INTERIORS, Rect2i(192, 720, 16, 32), "lz_plant")
		"palm_tree":
			return _get_limezu_region(LIMEZU_INTERIORS, Rect2i(208, 688, 32, 48), "lz_palm")
		"store_fridge":
			return _get_limezu_region(LIMEZU_INTERIORS, Rect2i(32, 288, 64, 32), "lz_fridge")
		"sofa_pink":
			return _get_limezu_region(LIMEZU_INTERIORS, Rect2i(128, 288, 48, 32), "lz_sofa_pink")
		"sofa_grey":
			return _get_limezu_region(LIMEZU_INTERIORS, Rect2i(16, 1152, 48, 32), "lz_sofa_grey")
		"bookshelf":
			return _get_limezu_region(LIMEZU_INTERIORS, Rect2i(80, 224, 32, 32), "lz_bookshelf")
		"shelf_2":
			return _get_limezu_region(LIMEZU_INTERIORS, Rect2i(192, 1088, 32, 32), "lz_shelf_2")
		"shelf_3":
			return _get_limezu_region(LIMEZU_INTERIORS, Rect2i(224, 1088, 32, 32), "lz_shelf_3")
		"tv_wall":
			return _get_limezu_region(LIMEZU_INTERIORS, Rect2i(0, 224, 32, 32), "lz_tv_wall")
		"pinboard":
			return _get_limezu_region(LIMEZU_INTERIORS, Rect2i(0, 640, 32, 32), "lz_pinboard")
		"painting_land":
			return _get_limezu_region(LIMEZU_INTERIORS, Rect2i(128, 352, 32, 16), "lz_painting_land")
		"painting_trio":
			return _get_limezu_region(LIMEZU_INTERIORS, Rect2i(0, 1120, 48, 16), "lz_painting_trio")
		"world_map":
			return _get_limezu_region(LIMEZU_INTERIORS, Rect2i(160, 1056, 32, 32), "lz_world_map")
		"whiteboard":
			return _get_limezu_region(LIMEZU_INTERIORS, Rect2i(160, 640, 32, 32), "lz_whiteboard")
		"locker":
			return _get_limezu_region(LIMEZU_INTERIORS, Rect2i(192, 640, 16, 32), "lz_locker")
		"lamp_red":
			return _get_limezu_region(LIMEZU_INTERIORS, Rect2i(224, 816, 16, 32), "lz_lamp_red")
		"chair_wood":
			return _get_limezu_region(LIMEZU_INTERIORS, Rect2i(192, 992, 16, 32), "lz_chair_wood")
		# Quán Ăn Cô Ba
		"hearth_stove":
			return _get_limezu_region(LIMEZU_INTERIORS, Rect2i(64, 1088, 32, 32), "lz_hearth_stove")
		"dining_table":
			return _get_limezu_region(LIMEZU_INTERIORS, Rect2i(32, 816, 32, 32), "lz_dining_table")
		"food_plate_1":
			return _get_limezu_region(LIMEZU_INTERIORS, Rect2i(176, 208, 16, 16), "lz_food_1")
		"food_plate_2":
			return _get_limezu_region(LIMEZU_INTERIORS, Rect2i(176, 224, 16, 16), "lz_food_2")
		"food_plate_3":
			return _get_limezu_region(LIMEZU_INTERIORS, Rect2i(192, 224, 16, 16), "lz_food_3")
		# Sảnh Chung Cư & Chợ Đầu Mối
		"mailboxes":
			return _get_limezu_region(LIMEZU_INTERIORS, Rect2i(16, 256, 64, 32), "lz_mailboxes")
		"reception_desk":
			return _get_limezu_region(LIMEZU_INTERIORS, Rect2i(80, 880, 32, 32), "lz_reception_desk")
		"mirror_tall":
			return _get_limezu_region(LIMEZU_INTERIORS, Rect2i(112, 1088, 16, 32), "lz_mirror_tall")
		"market_jars":
			return _get_limezu_region(LIMEZU_INTERIORS, Rect2i(0, 1056, 48, 32), "lz_market_jars")
		"market_shelf":
			return _get_limezu_region(LIMEZU_INTERIORS, Rect2i(80, 256, 32, 32), "lz_market_shelf")
		"crates_pile":
			return _get_limezu_region(LIMEZU_INTERIORS, Rect2i(96, 976, 32, 32), "lz_crates_pile")
		_:
			return null


## Slice any (col, row, w_tiles, h_tiles) region from Kenney Roguelike Modern City (16x16 grid).
func get_kenney_city_tile(col: int, row: int, w_tiles: int = 1, h_tiles: int = 1) -> ImageTexture:
	var cache_key: String = "kn_city_%d_%d_%d_%d" % [col, row, w_tiles, h_tiles]
	return _get_limezu_region(KENNEY_CITY_SHEET, Rect2i(col * 16, row * 16, w_tiles * 16, h_tiles * 16), cache_key)


## Composite a complete multi-story architectural exterior (roof + vents + facade + windows + awnings)
## for each of the 5 neighborhood buildings using Kenney Roguelike Modern City (16x16 tiles).
func build_kenney_building_exterior(building_id: String, size_px: Vector2) -> ImageTexture:
	if not use_external_assets:
		return null
	var w_px: int = int(size_px.x)
	var h_px: int = int(size_px.y)
	var cache_key: String = "kn_bldg_%s_%d_%d" % [building_id, w_px, h_px]
	if _texture_cache.has(cache_key):
		return _texture_cache[cache_key] as ImageTexture

	var sheet: Image = _load_sheet_image(KENNEY_CITY_SHEET)
	if sheet == null:
		return null

	var cols: int = maxi(4, int(round(float(w_px) / 16.0)))
	var rows: int = maxi(4, int(round(float(h_px) / 16.0)))
	var img: Image = Image.create_empty(cols * 16, rows * 16, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))

	# Helper closure via local callable
	var blit_tile: Callable = func(tc: int, tr: int, dx: int, dy: int, blend: bool = false) -> void:
		var src: Rect2i = Rect2i(tc * 16, tr * 16, 16, 16)
		var dst: Vector2i = Vector2i(dx * 16, dy * 16)
		if blend:
			img.blend_rect(sheet, src, dst)
		else:
			img.blit_rect(sheet, src, dst)

	# Helper to draw a tiled flat Kenney roof rectangle [r0..r1] using theme base column (0=red, 8=darkgrey, 16=lightgrey, 24=tan)
	var draw_roof: Callable = func(base_c: int, r0: int, r1: int) -> void:
		for r: int in range(r0, r1 + 1):
			for c: int in range(cols):
				var tc: int = base_c + 2
				var tr: int = 1
				if r == r0 and c == 0:
					tc = base_c + 0
					tr = 0
				elif r == r0 and c == cols - 1:
					tc = base_c + 1
					tr = 0
				elif r == r1 and c == 0:
					tc = base_c + 0
					tr = 2
				elif r == r1 and c == cols - 1:
					tc = base_c + 1
					tr = 2
				elif r == r0:
					tc = base_c + 2
					tr = 0
				elif r == r1:
					tc = base_c + 2
					tr = 2
				elif c == 0:
					tc = base_c + 0
					tr = 1
				elif c == cols - 1:
					tc = base_c + 1
					tr = 1
				blit_tile.call(tc, tr, c, r, false)

	match building_id:
		"phong_tro":
			# Nhà trọ gạch đỏ ấm cúng: mái ngói đỏ (0..6) + mặt tiền gạch đỏ 4 tầng nhỏ có cửa sổ gỗ (7..rows-1)
			var split_r: int = maxi(4, rows - 4)
			draw_roof.call(0, 0, split_r - 1)
			# Cửa sổ mái & quạt thông gió
			blit_tile.call(25, 14, 2, 2, true)
			blit_tile.call(26, 14, cols - 3, 2, true)
			# Mặt tiền gạch đỏ (col 1..3)
			for r: int in range(split_r, rows):
				var wr: int = 5
				if r == split_r + 1:
					wr = 7 # Gờ đá phân tầng
				elif r == rows - 1:
					wr = 10 # Chân tường
				elif r == rows - 2:
					wr = 9
				for c: int in range(cols):
					var wc: int = 1 if c == 0 else (3 if c == cols - 1 else 2)
					blit_tile.call(wc, wr, c, r, false)
			# Hàng cửa sổ khung gỗ ấm áp trên mặt tiền
			for c: int in range(2, cols - 2, 3):
				blit_tile.call(26, 16, c, split_r + 1, true)
				if abs(c - int(cols / 2)) > 2:
					blit_tile.call(25, 16, c, rows - 2, true)

		"cua_hang":
			# Tòa nhà Công Ty / Văn Phòng mặt kính hiện đại như cao ốc!
			var split_r: int = maxi(4, rows - 6)
			draw_roof.call(8, 0, split_r - 1)
			# Dàn cục nóng điều hòa & giếng trời trên sân thượng công ty
			for c: int in range(3, cols - 3, 6):
				blit_tile.call(27, 14, c, 1, true)
				blit_tile.call(29, 14, c + 2, 2, true)
			# Mặt tiền vách kính cao ốc bóng loáng (col 13..15, rows 6..12)
			for r: int in range(split_r, rows):
				var gr: int = 6 + ((r - split_r) % 3)
				if r == rows - 1:
					gr = 10
				for c: int in range(cols):
					var gc: int = 12 if c == 0 else (15 if c == cols - 1 else (13 if (c % 2 == 1) else 14))
					blit_tile.call(gc, gr, c, r, false)
			# Biển hiệu đèn ngang phong cách công ty trên mặt kính
			var mid_c: int = int(cols / 2)
			blit_tile.call(35, 8, mid_c - 1, rows - 3, true)
			blit_tile.call(36, 8, mid_c, rows - 3, true)

		"quan_co_ba":
			# Quán Ăn Cô Ba: Mái hiên sọc cam-trắng mặt phố (row 0..1) + mái đỏ + tường gạch phía sau
			draw_roof.call(0, 2, rows - 3)
			blit_tile.call(26, 14, 3, 4, true)
			blit_tile.call(27, 14, cols - 4, 4, true)
			# Mặt tiền gạch + mái hiên sọc cam-trắng nổi bật ngay mép vỉa hè
			for c: int in range(cols):
				var wc: int = 1 if c == 0 else (3 if c == cols - 1 else 2)
				blit_tile.call(wc, 5, c, 0, false)
				blit_tile.call(wc, 6, c, 1, false)
				blit_tile.call(27 + (c % 4), 9, c, 0, true)
				blit_tile.call(27 + (c % 4), 10, c, 1, true)
			# Tường gạch mặt sau
			for r: int in range(rows - 2, rows):
				for c: int in range(cols):
					var wc2: int = 1 if c == 0 else (3 if c == cols - 1 else 2)
					blit_tile.call(wc2, 9 if r == rows - 2 else 10, c, r, false)
			for c: int in range(2, cols - 2, 3):
				blit_tile.call(26, 16, c, rows - 2, true)

		"chung_cu":
			# Chung Cư Hạnh Phúc: Mái bê tông xám hiện đại + tường đá xám nhiều cửa sổ kính trắng
			draw_roof.call(16, 1, rows - 4)
			for c: int in range(3, cols - 3, 5):
				blit_tile.call(25, 14, c, 3, true)
				blit_tile.call(26, 14, c + 2, 3, true)
			# Gờ mặt tiền phía bắc tiếp giáp vỉa hè
			for c: int in range(cols):
				var sc: int = 4 if c == 0 else (7 if c == cols - 1 else 5)
				blit_tile.call(sc, 7, c, 0, false)
			# Mặt tiền tầng căn hộ đá xám (rows - 3 .. rows - 1)
			for r: int in range(rows - 3, rows):
				var sr: int = 5 if r == rows - 3 else (7 if r == rows - 2 else 10)
				for c: int in range(cols):
					var sc2: int = 4 if c == 0 else (7 if c == cols - 1 else 5)
					blit_tile.call(sc2, sr, c, r, false)
			for c: int in range(2, cols - 2, 3):
				blit_tile.call(25, 19, c, rows - 3, true)
				blit_tile.call(26, 19, c, rows - 2, true)

		"cho_dau_moi":
			# Chợ Đầu Mối: Mái hiên sọc xanh lá-trắng mặt phố + mái kho màu cát + tường gạch kem
			draw_roof.call(24, 2, rows - 3)
			blit_tile.call(27, 14, 3, 4, true)
			blit_tile.call(30, 14, cols - 4, 4, true)
			for c: int in range(cols):
				var mc: int = 8 if c == 0 else (11 if c == cols - 1 else 9)
				blit_tile.call(mc, 5, c, 0, false)
				blit_tile.call(mc, 6, c, 1, false)
				blit_tile.call(23 + (c % 4), 9, c, 0, true)
				blit_tile.call(23 + (c % 4), 10, c, 1, true)
			for r: int in range(rows - 2, rows):
				for c: int in range(cols):
					var mc2: int = 8 if c == 0 else (11 if c == cols - 1 else 9)
					blit_tile.call(mc2, 9 if r == rows - 2 else 10, c, r, false)
		_:
			draw_roof.call(8, 0, rows - 1)

	return _finalize_texture(cache_key, img)


## 16x16 bright orange shipper delivery bag held by player while delivering.
func get_delivery_bag_texture() -> ImageTexture:
	var cache_key: String = "delivery_bag"
	if _texture_cache.has(cache_key):
		return _texture_cache[cache_key] as ImageTexture

	var img: Image = Image.create_empty(16, 16, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	_fill_rect(img, 3, 4, 10, 9, Color("#241914"))
	_fill_rect(img, 4, 5, 8, 7, Color("#f97316"))
	_fill_rect(img, 4, 5, 8, 2, Color("#fdba74"))
	_fill_rect(img, 6, 3, 4, 2, Color("#241914"))
	_fill_rect(img, 6, 8, 4, 2, Color("#fef08a"))
	return _finalize_texture(cache_key, img)


# ==============================================================================
# CHARACTERS (16x16 TOP-DOWN PIXEL SPRITES)
# ==============================================================================

## Returns LimeZu 16x32 animated character frame (Adam, Alex, Amelia, Bob) when available.
## facing: "right", "up", "left", "down" | walk_frame: -1 = idle, 0..5 = 6-frame run cycle.
func get_limezu_character_frame(char_idx: int, facing: String = "down", walk_frame: int = -1) -> ImageTexture:
	if not use_external_assets:
		return null
	var idx: int = abs(char_idx) % LIMEZU_CHAR_NAMES.size()
	var char_name: String = LIMEZU_CHAR_NAMES[idx]
	var dir_idx: int = 3 # down
	match facing:
		"right":
			dir_idx = 0
		"up":
			dir_idx = 1
		"left":
			dir_idx = 2
		_:
			dir_idx = 3

	if walk_frame < 0:
		var idle_path: String = "%s/Characters_free/%s_idle_16x16.png" % [LIMEZU_DIR, char_name]
		var cache_key: String = "lz_char_%s_idle_%d" % [char_name, dir_idx]
		return _get_limezu_region(idle_path, Rect2i(dir_idx * 16, 0, 16, 32), cache_key)

	var run_path: String = "%s/Characters_free/%s_run_16x16.png" % [LIMEZU_DIR, char_name]
	var f_i: int = abs(walk_frame) % 6
	var frame_col: int = dir_idx * 6 + f_i
	var cache_key_r: String = "lz_char_%s_run_%d" % [char_name, frame_col]
	return _get_limezu_region(run_path, Rect2i(frame_col * 16, 0, 16, 32), cache_key_r)


## 16x16/16x32 protagonist sprite customized by appearance, facing ("down"/"up"/"left"/"right"/"side"), and walk frame.
func get_custom_player_frame(
	hair_idx: int = 0,
	shirt_idx: int = 0,
	skin_idx: int = 0,
	facing: String = "down",
	step_frame: int = 0
) -> ImageTexture:
	# Prefer crisp hand-drawn LimeZu character (selected by hair_idx: Adam/Alex/Amelia/Bob)
	var lz_dir: String = "right" if facing == "side" else facing
	var lz_walk: int = -1 if step_frame < 0 else step_frame
	var lz_tex: ImageTexture = get_limezu_character_frame(hair_idx, lz_dir, lz_walk)
	if lz_tex != null:
		return lz_tex

	var h_i: int = abs(hair_idx) % 4
	var c_i: int = abs(shirt_idx) % 5
	var s_i: int = abs(skin_idx) % 3
	var f_i: int = clampi(step_frame, 0, 2)
	var dir_key: String = facing if (facing == "up" or facing == "side") else "down"
	var cache_key: String = "player_%d_%d_%d_%s_%d" % [h_i, c_i, s_i, dir_key, f_i]
	if _texture_cache.has(cache_key):
		return _texture_cache[cache_key] as ImageTexture

	var hair_cols: Array[Color] = [
		Color("#2b1e19"), Color("#6b3e26"), Color("#c98b32"), Color("#3b4252")
	]
	var shirt_cols: Array[Color] = [
		Color("#2a9d8f"), Color("#2563eb"), Color("#dc2626"), Color("#d97706"), Color("#7c3aed")
	]
	var skin_cols: Array[Color] = [
		Color("#f5c6a5"), Color("#e8b08a"), Color("#c98d68")
	]

	var hair_base: Color = hair_cols[h_i]
	var shirt_base: Color = shirt_cols[c_i]
	var palette: Dictionary = {
		"O": Color("#1d1a24"),
		"H": hair_base,
		"h": hair_base.lightened(0.20),
		"S": skin_cols[s_i],
		"E": Color("#1d1a24"),
		"C": shirt_base,
		"c": shirt_base.lightened(0.20),
		"T": Color("#f1faee"),
		"P": Color("#264653"),
		"B": Color("#4a3222"),
	}

	var grid: PackedStringArray
	if dir_key == "up":
		# Nhìn từ phía sau (thấy tóc gáy & lưng áo)
		grid = PackedStringArray([
			"....OOOOOOOO....",
			"...OHHHHHHHHO...",
			"..OHHhHHHHHhHO..",
			"..OHHHHHHHHHHO..",
			"..OHHHHHHHHHHO..",
			"..OOHHHHHHHHOO..",
			"...OOHHHHHHOO...",
			"..OOCCCCCCCCOO..",
			".OOCcCCCCCCcCOO.",
			".OOSCCCCCCCCSOO.",
			".OOSSCCCCCCSSOO.",
			"...OOCPPPPCOO...",
			"...OOPPPPPPOO...",
			"...OOPPOOPPOO...",
			"...OOBBOOBBOO...",
			"....OO....OO....",
		])
	elif dir_key == "side":
		# Nhìn nghiêng sang phải (Player.gd tự flip_h khi sang trái)
		grid = PackedStringArray([
			"....OOOOOOOO....",
			"...OHHHHHHHHO...",
			"..OHHhHHHHHHO...",
			"..OHHHSSSSSHO...",
			"..OOHHSSSESOO...",
			"..OOHHSSSSSOO...",
			"...OOSSSSSOO....",
			"...OOCCCCCCOO...",
			"..OOCcCCTCCcOO..",
			"..OOCCCCCCCCSO..",
			"..OOCCCCCCCSSO..",
			"...OOPPPPPPOO...",
			"...OOPPPPPPOO...",
			"...OOPPOOPPOO...",
			"...OOBBOOBBOO...",
			"....OO....OO....",
		])
	else:
		# Nhìn thẳng phía trước
		grid = PackedStringArray([
			"....OOOOOOOO....",
			"...OHHHHHHHHO...",
			"..OHHhHHHHHhHO..",
			"..OHSSSSSSSSHO..",
			"..OOSESSSSESOO..",
			"..OOSSSSSSSSOO..",
			"...OOSSSSSSOO...",
			"..OOCCCCCCCCOO..",
			".OOCcCTTTTCCcOO.",
			".OOSCCCCCCCCSOO.",
			".OOSSCCCCCCSSOO.",
			"...OOCPPPPCOO...",
			"...OOPPPPPPOO...",
			"...OOPPOOPPOO...",
			"...OOBBOOBBOO...",
			"....OO....OO....",
		])

	# Đổi vị trí bước chân thật cho frame 1 và frame 2
	if f_i == 1:
		grid[13] = "..OOPPO..OPPOO.."
		grid[14] = "..OOBBO...OOBBO."
		grid[15] = "...OOO.....OOO.."
	elif f_i == 2:
		grid[13] = "..OOPPO..OPPOO.."
		grid[14] = ".OOBBO...OOBBO.."
		grid[15] = "..OOO.....OOO..."

	return _create_texture_from_grid(cache_key, grid, palette)


## 16x16 protagonist sprite customized by hair, shirt, and skin indices (idle front).
func get_custom_player_texture(hair_idx: int = 0, shirt_idx: int = 0, skin_idx: int = 0) -> ImageTexture:
	return get_custom_player_frame(hair_idx, shirt_idx, skin_idx, "down", -1)


## 32x16 pixel vehicle sprite (0=Red Car, 1=Blue Car, 2=Yellow Taxi, 3=Green Delivery Scooter).
func get_vehicle_texture(variant: int = 0) -> ImageTexture:
	var idx: int = abs(variant) % 4
	var cache_key: String = "vehicle_%d" % idx
	if _texture_cache.has(cache_key):
		return _texture_cache[cache_key] as ImageTexture

	var img: Image = Image.create_empty(32, 16, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var outline: Color = Color("#181c24")
	var body_cols: Array[Color] = [
		Color("#ef4444"), Color("#3b82f6"), Color("#eab308"), Color("#22c55e")
	]
	# Dùng xe ô tô thật từ Kenney Roguelike Modern City cho các biến thể 0, 1, 2 (giữ xe máy ship cho variant 3)
	if idx == 0:
		var kn_green: ImageTexture = get_kenney_city_tile(31, 16, 3, 2)
		if kn_green != null:
			return kn_green
	elif idx == 1:
		var kn_grey: ImageTexture = get_kenney_city_tile(31, 20, 3, 2)
		if kn_grey != null:
			return kn_grey
	elif idx == 2:
		var kn_orange: ImageTexture = get_kenney_city_tile(31, 24, 3, 2)
		if kn_orange != null:
			return kn_orange
	var body: Color = body_cols[idx]
	var body_hi: Color = body.lightened(0.22)
	var body_sh: Color = body.darkened(0.22)

	# Ground shadow
	_fill_rect(img, 3, 13, 26, 3, Color(0, 0, 0, 0.28))

	if idx == 3:
		# Xe máy giao hàng Việt Nam gọn đẹp (facing right)
		_fill_rect(img, 6, 8, 20, 5, outline)
		_fill_rect(img, 7, 9, 18, 3, body)
		_fill_rect(img, 8, 4, 8, 5, outline)
		_fill_rect(img, 9, 5, 6, 3, Color("#f97316")) # Thùng giao hàng sau yên
		_fill_rect(img, 18, 4, 5, 5, outline)
		_fill_rect(img, 19, 5, 3, 3, Color("#38bdf8")) # Kính chắn gió
		# Bánh xe
		_fill_rect(img, 7, 11, 5, 4, Color("#111827"))
		_fill_rect(img, 20, 11, 5, 4, Color("#111827"))
		_fill_rect(img, 25, 8, 2, 2, Color("#fef08a")) # Đèn pha
	else:
		# Ô tô con / Taxi 4 chỗ (facing right)
		_fill_rect(img, 2, 5, 28, 8, outline)
		_fill_rect(img, 7, 2, 16, 4, outline)
		_fill_rect(img, 3, 6, 26, 6, body)
		_fill_rect(img, 3, 6, 26, 2, body_hi)
		_fill_rect(img, 3, 10, 26, 2, body_sh)
		_fill_rect(img, 8, 3, 14, 3, Color("#93c5fd")) # Kính lái
		_fill_rect(img, 14, 3, 2, 3, body_sh) # Trụ cửa
		# Đèn pha trước & đèn hậu sau
		_fill_rect(img, 28, 7, 2, 3, Color("#fef08a"))
		_fill_rect(img, 2, 7, 2, 3, Color("#f87171"))
		# Bánh xe
		_fill_rect(img, 6, 11, 5, 4, Color("#111827"))
		_fill_rect(img, 21, 11, 5, 4, Color("#111827"))
		_fill_rect(img, 8, 12, 1, 2, Color("#94a3b8"))
		_fill_rect(img, 23, 12, 1, 2, Color("#94a3b8"))

	return _finalize_texture(cache_key, img)


## 64x64 soft radial glow texture for PointLight2D street lamps & cozy room lighting.
func get_light_glow_texture() -> ImageTexture:
	var cache_key: String = "light_glow_64"
	if _texture_cache.has(cache_key):
		return _texture_cache[cache_key] as ImageTexture

	var size: int = 64
	var img: Image = Image.create_empty(size, size, false, Image.FORMAT_RGBA8)
	var center: Vector2 = Vector2(31.5, 31.5)
	var max_r: float = 31.5
	for y: int in range(size):
		for x: int in range(size):
			var dist: float = Vector2(float(x), float(y)).distance_to(center)
			var t: float = clampf(1.0 - (dist / max_r), 0.0, 1.0)
			var alpha: float = t * t
			img.set_pixel(x, y, Color(1.0, 0.96, 0.85, alpha))
	return _finalize_texture(cache_key, img)


## 16x16 default protagonist sprite.
func get_player_texture() -> ImageTexture:
	return get_custom_player_texture(0, 0, 0)


## Employee sprite distinguished by role ("marketing" or "sales_warehouse").
func get_employee_texture(role: String = "marketing") -> ImageTexture:
	var norm_role: String = role.to_lower()
	var lz_emp: ImageTexture = get_limezu_character_frame(2 if norm_role == "marketing" else 3, "down", -1)
	if lz_emp != null:
		return lz_emp
	var cache_key: String = "employee_%s" % norm_role
	if _texture_cache.has(cache_key):
		return _texture_cache[cache_key] as ImageTexture

	var palette: Dictionary
	if norm_role == "marketing":
		# Purple/indigo creative hoodie + blonde/brown hair
		palette = {
			"O": Color("#1d1a24"),
			"H": Color("#c98b32"),
			"h": Color("#e8b056"),
			"S": Color("#f7cfb2"),
			"E": Color("#1d1a24"),
			"C": Color("#7b2cbf"),
			"c": Color("#9d4edd"),
			"T": Color("#e0aaff"),
			"P": Color("#2b2d42"),
			"B": Color("#3a3a4a"),
		}
	else:
		# Sales / Warehouse staff: warm orange vest over white shirt
		palette = {
			"O": Color("#1d1a24"),
			"H": Color("#2b2118"),
			"h": Color("#4a3829"),
			"S": Color("#e8b490"),
			"E": Color("#1d1a24"),
			"C": Color("#e76f51"),
			"c": Color("#f4a261"),
			"T": Color("#ffffff"),
			"P": Color("#3d5a80"),
			"B": Color("#3d2817"),
		}

	return _build_character_sprite(cache_key, palette)


## Customer sprite with 4 distinct character variants (0..3).
func get_customer_texture(variant: int = 0) -> ImageTexture:
	var idx: int = abs(variant) % 4
	var lz_cust: ImageTexture = get_limezu_character_frame(idx, "down", -1)
	if lz_cust != null:
		return lz_cust
	var cache_key: String = "customer_%d" % idx
	if _texture_cache.has(cache_key):
		return _texture_cache[cache_key] as ImageTexture

	var hair_colors: Array[Color] = [
		Color("#4a2511"), Color("#d4a359"), Color("#242424"), Color("#8d3b2f")
	]
	var shirt_colors: Array[Color] = [
		Color("#3a86ff"), Color("#ef476f"), Color("#52b788"), Color("#f4a261")
	]
	var shirt_hi: Array[Color] = [
		Color("#6ba4ff"), Color("#ff7597"), Color("#74c69d"), Color("#f7bd8b")
	]
	var skin_colors: Array[Color] = [
		Color("#f5c6a5"), Color("#e8b08a"), Color("#f7d5bc"), Color("#c98d68")
	]

	var palette: Dictionary = {
		"O": Color("#1d1a24"),
		"H": hair_colors[idx],
		"h": hair_colors[idx].lightened(0.18),
		"S": skin_colors[idx],
		"E": Color("#1d1a24"),
		"C": shirt_colors[idx],
		"c": shirt_hi[idx],
		"T": Color("#f8f9fa"),
		"P": Color("#354f52"),
		"B": Color("#2f241f"),
	}
	return _build_character_sprite(cache_key, palette)


func _build_character_sprite(cache_key: String, palette: Dictionary) -> ImageTexture:
	# Exact 16x16 top-down RPG character sprite
	var grid: PackedStringArray = PackedStringArray([
		"....OOOOOOOO....",
		"...OHHHHHHHHO...",
		"..OHHhHHHHHhHO..",
		"..OHSSSSSSSSHO..",
		"..OOSESSSSESOO..",
		"..OOSSSSSSSSOO..",
		"...OOSCSSSSOO...",
		"..OOCCCCCCCCOO..",
		".OOCcCTTTTCCcOO.",
		".OOSCCCCCCCCSOO.",
		".OOSSCCCCCCSSOO.",
		"...OOCPPPPCOO...",
		"...OOPPPPPPOO...",
		"...OOPPOOPPOO...",
		"...OOBBOOBBOO...",
		"....OO....OO....",
	])
	# Fix chin pixel on row 6 ("C" -> "S") so face stays clean
	grid[6] = "...OOSSSSSSOO..."
	return _create_texture_from_grid(cache_key, grid, palette)


# ==============================================================================
# EMOTION ICONS (16x16 SPEECH BUBBLES FOR NPC HEADS)
# ==============================================================================

## 16x16 emotion icon bubble: "happy", "angry", "sleepy", "money", "warning".
func get_emotion_icon(emotion: String) -> ImageTexture:
	var key_name: String = emotion.to_lower()
	var cache_key: String = "emotion_%s" % key_name
	if _texture_cache.has(cache_key):
		return _texture_cache[cache_key] as ImageTexture

	var grid: PackedStringArray
	var palette: Dictionary

	match key_name:
		"happy", "vui":
			# Bright white speech bubble with cheerful green-gold smiley face
			palette = {
				"O": Color("#1f2421"),
				"W": Color("#ffffff"),
				"Y": Color("#52b788"),
				"D": Color("#1b4332"),
				"R": Color("#ff758f"),
			}
			grid = PackedStringArray([
				"..OOOOOOOOOOOO..",
				".OWWWWWWWWWWWWO.",
				"OWWYYYYYYYYYYWWO",
				"OWYYYYYYYYYYYYWO",
				"OWYYDYYYYYYDYYWO",
				"OWYYDYYYYYYDYYWO",
				"OWYRYDYYYYDYRYWO",
				"OWYYYYYYYYYYYYWO",
				"OWYYDYYYYYYDYYWO",
				"OWYYYDDDDDDYYYWO",
				"OWWYYYYYYYYYYWWO",
				".OWWWWWWWWWWWWO.",
				"..OOOOOOWWOOOO..",
				"......OWWO......",
				".......OO.......",
				"................",
			])
			# Keep eyes clean on row 6 (only rosy cheeks, no extra eye pixel)
			grid[6] = "OWYRYYYYYYYYRYWO"

		"angry", "tuc_gian":
			# Red angry face bubble with furrowed brows
			palette = {
				"O": Color("#1f1619"),
				"W": Color("#fff0f3"),
				"R": Color("#e63946"),
				"D": Color("#370617"),
				"Y": Color("#ffb703"),
			}
			grid = PackedStringArray([
				"..OOOOOOOOOOOO..",
				".OWWWWWWWWWWWWO.",
				"OWWRRRRRRRRRRWWO",
				"OWRRRRRRRRRRRRWO",
				"OWRDRRRRRRRRDRWO",
				"OWRRDRRRRRRDRRWO",
				"OWRRRDRRRRDRRRWO",
				"OWRRRRRRRRRRRRWO",
				"OWRRRDDDDDDRRRWO",
				"OWRRDRRRRRRDRRWO",
				"OWWRRRRRRRRRRWWO",
				".OWWWWWWWWWWWWO.",
				"..OOOOOOWWOOOO..",
				"......OWWO......",
				".......OO.......",
				"................",
			])

		"sleepy", "ngap_ngu":
			# Cool blue-slate bubble with yawning mouth & Zzz mark
			palette = {
				"O": Color("#1d263b"),
				"W": Color("#eef4ff"),
				"B": Color("#5c7cfa"),
				"D": Color("#1c2541"),
				"Z": Color("#ffd43b"),
			}
			grid = PackedStringArray([
				"..OOOOOOOOOOOO..",
				".OWWWWWWWWWWWWO.",
				"OWWBBBBBBBZZZWWO",
				"OWBBBBBBBBBZBBWO",
				"OWBDDDDBBBZZZBWO",
				"OWBBBBBBBBBBBBWO",
				"OWBBBDDDDDBBBBWO",
				"OWBBDBBBBBDBBBWO",
				"OWBBDBBBBBDBBBWO",
				"OWBBBDDDDDBBBBWO",
				"OWWBBBBBBBBBBWWO",
				".OWWWWWWWWWWWWO.",
				"..OOOOOOWWOOOO..",
				"......OWWO......",
				".......OO.......",
				"................",
			])

		"phone", "dien_thoai":
			# Slacking employee scrolling smartphone bubble
			palette = {
				"O": Color("#1d263b"),
				"W": Color("#f1f5f9"),
				"P": Color("#334155"),
				"S": Color("#38bdf8"),
				"H": Color("#facc15"),
			}
			grid = PackedStringArray([
				"..OOOOOOOOOOOO..",
				".OWWWWWWWWWWWWO.",
				"OWWWPPPPPPPPWWWO",
				"OWWWPSSSSSSPWWWO",
				"OWWWPSHSSSHPWWWO",
				"OWWWPSSSSSSPWWWO",
				"OWWWPSSHHSSPWWWO",
				"OWWWPSSSSSSPWWWO",
				"OWWWPPPPPPPPWWWO",
				"OWWWPPPWPPPPWWWO",
				"OWWWPPPPPPPPWWWO",
				".OWWWWWWWWWWWWO.",
				"..OOOOOOWWOOOO..",
				"......OWWO......",
				".......OO.......",
				"................",
			])

		"money":
			# Đồng tiền vàng chữ đ (VNĐ)
			palette = {
				"O": Color("#261c0c"),
				"W": Color("#fffbeb"),
				"G": Color("#f59e0b"),
				"H": Color("#fde047"),
				"D": Color("#78350f"),
			}
			grid = PackedStringArray([
				"..OOOOOOOOOOOO..",
				".OWWWWWWWWWWWWO.",
				"OWWGGGGGGGGGGWWO",
				"OWGGGGGDDDGGGGWO",
				"OWGGGGGGDGGGGGWO",
				"OWGGGGGDDDGGGGWO",
				"OWGGGDDDDDGGGGWO",
				"OWGGDDGGGDGGGGWO",
				"OWGGDDGGGDGGGGWO",
				"OWGGGDDDDDGGGGWO",
				"OWWGGGGGGGGGGWWO",
				".OWWWWWWWWWWWWO.",
				"..OOOOOOWWOOOO..",
				"......OWWO......",
				".......OO.......",
				"................",
			])

		_:
			# Default / "warning": Amber exclamation alert bubble
			palette = {
				"O": Color("#1f1a17"),
				"W": Color("#fff8e1"),
				"A": Color("#f77f00"),
				"D": Color("#ffffff"),
			}
			grid = PackedStringArray([
				"..OOOOOOOOOOOO..",
				".OWWWWWWWWWWWWO.",
				"OWWAAAAAAAAAAWWO",
				"OWAAAAADDAAAAAWO",
				"OWAAAAADDAAAAAWO",
				"OWAAAAADDAAAAAWO",
				"OWAAAAADDAAAAAWO",
				"OWAAAAAAAAAAAAWO",
				"OWAAAAADDAAAAAWO",
				"OWAAAAADDAAAAAWO",
				"OWWAAAAAAAAAAWWO",
				".OWWWWWWWWWWWWO.",
				"..OOOOOOWWOOOO..",
				"......OWWO......",
				".......OO.......",
				"................",
			])

	return _create_texture_from_grid(cache_key, grid, palette)


# ==============================================================================
# INTERNAL PIXEL DRAWING HELPERS
# ==============================================================================

func _create_texture_from_grid(cache_key: String, rows: PackedStringArray, palette: Dictionary) -> ImageTexture:
	var height: int = rows.size()
	var width: int = rows[0].length() if height > 0 else 16
	var img: Image = Image.create_empty(width, height, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))

	for y: int in range(height):
		var row_str: String = rows[y]
		var max_x: int = mini(row_str.length(), width)
		for x: int in range(max_x):
			var ch: String = row_str.substr(x, 1)
			if ch == "." or ch == " ":
				continue
			if palette.has(ch):
				img.set_pixel(x, y, palette[ch] as Color)

	return _finalize_texture(cache_key, img)


func _fill_rect(img: Image, x0: int, y0: int, w: int, h: int, col: Color) -> void:
	for y: int in range(y0, y0 + h):
		for x: int in range(x0, x0 + w):
			img.set_pixel(x, y, col)


func _fill_rect_clipped(img: Image, x0: int, y0: int, w: int, h: int, col: Color) -> void:
	var img_w: int = img.get_width()
	var img_h: int = img.get_height()
	for y: int in range(maxi(0, y0), mini(img_h, y0 + h)):
		for x: int in range(maxi(0, x0), mini(img_w, x0 + w)):
			img.set_pixel(x, y, col)


func _finalize_texture(cache_key: String, img: Image) -> ImageTexture:
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_texture_cache[cache_key] = tex
	return tex


func _get_fallback_texture() -> ImageTexture:
	var cache_key: String = "_fallback"
	if _texture_cache.has(cache_key):
		return _texture_cache[cache_key] as ImageTexture
	var img: Image = Image.create_empty(16, 16, false, Image.FORMAT_RGBA8)
	for y: int in range(16):
		for x: int in range(16):
			var is_a: bool = (((x >> 2) + (y >> 2)) % 2) == 0
			img.set_pixel(x, y, Color("#ff00ff") if is_a else Color("#222222"))
	return _finalize_texture(cache_key, img)
