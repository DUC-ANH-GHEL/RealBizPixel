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


## 16x16 warm sunlit cobblestone sidewalk tile (Stardew Valley Pelican Town vibe).
func get_sidewalk_tile() -> ImageTexture:
	var cache_key: String = "sidewalk_cozy_tile"
	if _texture_cache.has(cache_key):
		return _texture_cache[cache_key] as ImageTexture

	var img: Image = Image.create_empty(16, 16, false, Image.FORMAT_RGBA8)
	var base: Color = Color("#d6c7a9")
	var hi: Color = Color("#e8dcc4")
	var mid: Color = Color("#c4b293")
	var grout: Color = Color("#9b896c")

	img.fill(grout)
	# Warm interlocking cobblestone bricks
	_fill_rect(img, 1, 1, 6, 6, base)
	_fill_rect(img, 1, 1, 6, 1, hi)
	_fill_rect(img, 1, 6, 6, 1, mid)

	_fill_rect(img, 8, 1, 7, 6, base)
	_fill_rect(img, 8, 1, 7, 1, hi)
	_fill_rect(img, 8, 6, 7, 1, mid)

	_fill_rect(img, 0, 8, 3, 7, base)
	_fill_rect(img, 0, 8, 3, 1, hi)
	_fill_rect(img, 4, 8, 7, 7, base)
	_fill_rect(img, 4, 8, 7, 1, hi)
	_fill_rect(img, 4, 14, 7, 1, mid)
	_fill_rect(img, 12, 8, 4, 7, base)
	_fill_rect(img, 12, 8, 4, 1, hi)

	img.set_pixel(3, 3, hi)
	img.set_pixel(11, 4, mid)
	img.set_pixel(7, 11, hi)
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


## 32x40 lush round Stardew-Valley-style sunlit leafy tree with warm ground shadow.
func get_tree_texture() -> ImageTexture:
	var cache_key: String = "tree_stardew_lush"
	if _texture_cache.has(cache_key):
		return _texture_cache[cache_key] as ImageTexture

	var img: Image = Image.create_empty(32, 40, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	# Soft ground shadow
	_fill_rect(img, 5, 33, 22, 5, Color(0.08, 0.14, 0.06, 0.32))
	_fill_rect(img, 8, 32, 16, 7, Color(0.08, 0.14, 0.06, 0.22))
	# Warm sturdy bark trunk with roots
	_fill_rect(img, 12, 23, 8, 13, Color("#3a2314"))
	_fill_rect(img, 13, 24, 6, 11, Color("#7c4a2a"))
	_fill_rect(img, 14, 24, 3, 10, Color("#9e6238"))
	_fill_rect(img, 11, 33, 10, 3, Color("#5c351c"))
	# Layered round Stardew canopy (deep forest -> rich emerald -> warm sunlit lime)
	_fill_rect(img, 4, 8, 24, 18, Color("#1b4332"))
	_fill_rect(img, 2, 12, 28, 11, Color("#1b4332"))
	_fill_rect(img, 7, 4, 18, 22, Color("#1b4332"))
	# Mid emerald foliage
	_fill_rect(img, 5, 8, 22, 15, Color("#2d6a4f"))
	_fill_rect(img, 3, 12, 26, 9, Color("#2d6a4f"))
	_fill_rect(img, 8, 5, 16, 18, Color("#2d6a4f"))
	# Sunlit leaf clusters
	_fill_rect(img, 6, 7, 18, 11, Color("#40916c"))
	_fill_rect(img, 4, 11, 12, 7, Color("#40916c"))
	_fill_rect(img, 16, 10, 11, 7, Color("#40916c"))
	# Warm golden-green highlights on top-left crown
	_fill_rect(img, 8, 6, 14, 6, Color("#52b788"))
	_fill_rect(img, 6, 10, 8, 4, Color("#52b788"))
	_fill_rect(img, 10, 6, 8, 3, Color("#74c69d"))
	_fill_rect(img, 11, 7, 4, 2, Color("#a3e635"))
	# A few tiny pink blossoms nestled in the canopy for poetic charm
	img.set_pixel(9, 13, Color("#fbcfe8"))
	img.set_pixel(10, 13, Color("#f472b6"))
	img.set_pixel(20, 11, Color("#fbcfe8"))
	img.set_pixel(21, 11, Color("#f472b6"))
	img.set_pixel(15, 16, Color("#fde047"))
	return _finalize_texture(cache_key, img)


## 16x36 cozy vintage wrought-iron lantern post with warm golden lamp glass.
func get_street_lamp_texture() -> ImageTexture:
	var cache_key: String = "street_lamp_cozy"
	if _texture_cache.has(cache_key):
		return _texture_cache[cache_key] as ImageTexture

	var img: Image = Image.create_empty(16, 36, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	_fill_rect(img, 4, 32, 8, 3, Color(0, 0, 0, 0.28))
	# Wrought-iron base & decorative post
	_fill_rect(img, 5, 29, 6, 4, Color("#27272a"))
	_fill_rect(img, 6, 30, 4, 2, Color("#3f3f46"))
	_fill_rect(img, 7, 12, 2, 18, Color("#27272a"))
	_fill_rect(img, 7, 14, 1, 15, Color("#52525b"))
	# Lantern crossbar & warm golden glass
	_fill_rect(img, 4, 11, 8, 2, Color("#27272a"))
	_fill_rect(img, 4, 4, 8, 7, Color("#27272a"))
	_fill_rect(img, 5, 5, 6, 5, Color("#f59e0b"))
	_fill_rect(img, 6, 5, 4, 5, Color("#fde047"))
	_fill_rect(img, 7, 6, 2, 3, Color("#fffbeb"))
	# Pointed Victorian lantern cap
	_fill_rect(img, 3, 3, 10, 2, Color("#27272a"))
	_fill_rect(img, 5, 2, 6, 1, Color("#3f3f46"))
	_fill_rect(img, 7, 1, 2, 1, Color("#52525b"))
	return _finalize_texture(cache_key, img)


## 16x16 cozy flowering bush / garden flower patch for Stardew Valley charm.
func get_flower_patch_texture(variant: int = 0) -> ImageTexture:
	var idx: int = abs(variant) % 3
	var cache_key: String = "flower_patch_%d" % idx
	if _texture_cache.has(cache_key):
		return _texture_cache[cache_key] as ImageTexture

	var img: Image = Image.create_empty(16, 16, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var bush_dark: Color = Color("#1e5631")
	var bush_mid: Color = Color("#3a7d44")
	var bush_hi: Color = Color("#63a355")
	# Soft leafy cushion
	_fill_rect(img, 2, 6, 12, 8, bush_dark)
	_fill_rect(img, 1, 8, 14, 5, bush_dark)
	_fill_rect(img, 3, 5, 10, 8, bush_mid)
	_fill_rect(img, 2, 8, 12, 4, bush_mid)
	_fill_rect(img, 4, 6, 8, 4, bush_hi)
	# Blossom colors per variant (pink cherry, sunny daisy, lavender)
	var petal_a: Color = Color("#f472b6") if idx == 0 else (Color("#facc15") if idx == 1 else Color("#c084fc"))
	var petal_b: Color = Color("#fce7f3") if idx == 0 else (Color("#fef9c3") if idx == 1 else Color("#f3e8ff"))
	var spots: Array[Vector2i] = [Vector2i(4, 7), Vector2i(10, 6), Vector2i(7, 10), Vector2i(11, 10)]
	for sp: Vector2i in spots:
		img.set_pixel(sp.x, sp.y, petal_a)
		img.set_pixel(sp.x + 1, sp.y, petal_b)
		img.set_pixel(sp.x, sp.y + 1, petal_b)
	return _finalize_texture(cache_key, img)


## 32x16 cozy wooden park bench for the sidewalk.
func get_park_bench_texture() -> ImageTexture:
	var cache_key: String = "park_bench_cozy"
	if _texture_cache.has(cache_key):
		return _texture_cache[cache_key] as ImageTexture

	var img: Image = Image.create_empty(32, 16, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	_fill_rect(img, 3, 13, 26, 3, Color(0, 0, 0, 0.25))
	# Iron legs
	_fill_rect(img, 4, 4, 2, 10, Color("#27272a"))
	_fill_rect(img, 26, 4, 2, 10, Color("#27272a"))
	# Warm cedar slats
	_fill_rect(img, 2, 3, 28, 3, Color("#78350f"))
	_fill_rect(img, 3, 3, 26, 2, Color("#b45309"))
	_fill_rect(img, 3, 3, 26, 1, Color("#d97706"))
	_fill_rect(img, 2, 8, 28, 4, Color("#78350f"))
	_fill_rect(img, 3, 8, 26, 3, Color("#b45309"))
	_fill_rect(img, 3, 8, 26, 1, Color("#f59e0b"))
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


## Giường ngủ ấm cúng trong Phòng Trọ (khung gỗ, gối trắng, chăn xanh ngọc).
func get_bed_texture() -> ImageTexture:
	var cache_key: String = "bed_cozy_v2"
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


## Composite a warm, cozy Stardew-Valley-inspired architectural exterior
## (shingled pitched roof, wooden eaves, chimney, timber-framed facade, warm glowing windows & flower boxes).
func build_kenney_building_exterior(building_id: String, size_px: Vector2) -> ImageTexture:
	var w_px: int = maxi(64, int(size_px.x))
	var h_px: int = maxi(64, int(size_px.y))
	var cache_key: String = "cozy_bldg_%s_%d_%d" % [building_id, w_px, h_px]
	if _texture_cache.has(cache_key):
		return _texture_cache[cache_key] as ImageTexture

	var img: Image = Image.create_empty(w_px, h_px, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))

	# Chọn bảng màu ấm áp, nên thơ kiểu Stardew Valley cho từng ngôi nhà
	var roof_base: Color = Color("#b84a39")
	var roof_hi: Color = Color("#d96b52")
	var roof_dark: Color = Color("#7d2e24")
	var wall_base: Color = Color("#f3e3c3")
	var wall_shade: Color = Color("#dec69b")
	var timber: Color = Color("#5c3a21")
	var timber_hi: Color = Color("#875632")
	var win_glow: Color = Color("#fde68a")
	var has_awning: bool = false
	var awning_a: Color = Color("#c93b2b")
	var awning_b: Color = Color("#fff3d6")
	var is_south_facing: bool = true

	match building_id:
		"phong_tro":
			# Nhà trọ mái ngói đỏ ấm cúng, tường kem khung gỗ nâu
			roof_base = Color("#b84a39")
			roof_hi = Color("#d96b52")
			roof_dark = Color("#7a2c20")
			wall_base = Color("#f2e2c4")
			wall_shade = Color("#dcc399")
		"cua_hang":
			# Cửa Hàng / Văn Phòng: Nhà phố cổ điển mái xanh rêu đá phiến, mặt kính gỗ sáng ấm áp
			roof_base = Color("#2f6659")
			roof_hi = Color("#458777")
			roof_dark = Color("#1d4239")
			wall_base = Color("#f6ebd4")
			wall_shade = Color("#dfd0b2")
			win_glow = Color("#fef08a")
		"quan_co_ba":
			# Quán Ăn Cô Ba: Mái ngói nâu cam, mái hiên sọc đỏ-kem & đèn lồng ấm
			roof_base = Color("#b5442e")
			roof_hi = Color("#db674b")
			roof_dark = Color("#752719")
			wall_base = Color("#f5dfb8")
			wall_shade = Color("#dec08f")
			has_awning = true
			awning_a = Color("#c83228")
			awning_b = Color("#fff4d6")
			is_south_facing = false
		"chung_cu":
			# Chung Cư Hạnh Phúc: Mái ngói xanh dương dịu, tường kem-đào ấm áp, bồn hoa ban công
			roof_base = Color("#496a8c")
			roof_hi = Color("#6a8eb3")
			roof_dark = Color("#2d455e")
			wall_base = Color("#efe5d5")
			wall_shade = Color("#d6c7b0")
			win_glow = Color("#fde68a")
			is_south_facing = false
		"cho_dau_moi":
			# Chợ Đầu Mối: Mái ngói gỗ ấm, mái hiên sọc xanh lá-kem tươi mát
			roof_base = Color("#a86432")
			roof_hi = Color("#cc8349")
			roof_dark = Color("#6e3e1c")
			wall_base = Color("#f3e5c8")
			wall_shade = Color("#dbc7a0")
			has_awning = true
			awning_a = Color("#2e7d4f")
			awning_b = Color("#fff8e7")
			is_south_facing = false

	var outline: Color = Color("#261a14")
	var roof_h: int = int(h_px * 0.56) if is_south_facing else int(h_px * 0.64)
	var roof_y0: int = 0 if is_south_facing else 28
	var roof_y1: int = roof_y0 + roof_h

	# 1. Nền tường toàn bộ tòa nhà + viền tối pixel sắc nét
	_fill_rect_clipped(img, 0, 0, w_px, h_px, outline)
	_fill_rect_clipped(img, 2, 2, w_px - 4, h_px - 4, wall_base)
	# Chân tường đá ấm áp
	_fill_rect_clipped(img, 2, h_px - 14, w_px - 4, 12, Color("#8b7965"))
	_fill_rect_clipped(img, 2, h_px - 14, w_px - 4, 2, Color("#a89680"))

	# Nếu là nhà hàng dưới (mặt tiền quay lên đường), vẽ mặt tiền & mái hiên ở cạnh trên (y=2..28)
	if not is_south_facing:
		_fill_rect_clipped(img, 2, 2, w_px - 4, 26, wall_base)
		_fill_rect_clipped(img, 2, 2, w_px - 4, 3, timber)
		_fill_rect_clipped(img, 2, 24, w_px - 4, 4, wall_shade)
		if has_awning:
			# Mái hiên vải sọc rủ mềm mại ngay mép vỉa hè
			var sx: int = 6
			var s_idx: int = 0
			while sx < w_px - 16:
				var sw: int = mini(14, w_px - 6 - sx)
				var sc: Color = awning_a if (s_idx % 2 == 0) else awning_b
				_fill_rect_clipped(img, sx, 4, sw, 14, sc)
				_fill_rect_clipped(img, sx, 16, sw, 3, sc.darkened(0.22))
				_fill_rect_clipped(img, sx + 1, 19, sw - 2, 2, sc.darkened(0.32))
				sx += 14
				s_idx += 1
		else:
			# Hàng cửa sổ kính ấm + bồn hoa ban công trên mặt tiền Chung Cư
			var wx_t: int = 20
			while wx_t < w_px - 36:
				if abs((wx_t + 10) - int(w_px / 2)) > 26:
					_fill_rect_clipped(img, wx_t, 6, 20, 14, timber)
					_fill_rect_clipped(img, wx_t + 2, 8, 16, 10, win_glow)
					_fill_rect_clipped(img, wx_t + 9, 8, 2, 10, timber)
					_fill_rect_clipped(img, wx_t + 2, 12, 16, 2, timber)
					# Bồn hoa nhỏ dưới cửa sổ
					_fill_rect_clipped(img, wx_t - 1, 19, 22, 4, Color("#5c3a21"))
					_fill_rect_clipped(img, wx_t + 1, 17, 18, 3, Color("#3a7d44"))
					img.set_pixel(wx_t + 4, 17, Color("#f472b6"))
					img.set_pixel(wx_t + 10, 17, Color("#facc15"))
					img.set_pixel(wx_t + 15, 17, Color("#f472b6"))
				wx_t += 36

	# 2. Mái ngói vảy cá Stardew Valley nhiều lớp có chiều sâu
	_fill_rect_clipped(img, 0, roof_y0, w_px, roof_h, outline)
	_fill_rect_clipped(img, 2, roof_y0 + 2, w_px - 4, roof_h - 4, roof_base)
	# Đỉnh mái sáng ấm
	_fill_rect_clipped(img, 4, roof_y0 + 3, w_px - 8, 5, roof_hi)
	# Các hàng ngói vảy cá so le nhau
	var ry: int = roof_y0 + 10
	var row_i: int = 0
	while ry < roof_y1 - 8:
		_fill_rect_clipped(img, 3, ry, w_px - 6, 2, roof_dark)
		_fill_rect_clipped(img, 3, ry + 2, w_px - 6, 1, roof_hi)
		var rx_off: int = 0 if (row_i % 2 == 0) else 7
		var rx: int = 6 + rx_off
		while rx < w_px - 8:
			_fill_rect_clipped(img, rx, ry - 7, 2, 7, roof_dark)
			rx += 14
		ry += 11
		row_i += 1
	# Diềm mái gỗ nâu chạm khắc (eaves)
	_fill_rect_clipped(img, 2, roof_y1 - 6, w_px - 4, 5, timber)
	_fill_rect_clipped(img, 4, roof_y1 - 5, w_px - 8, 2, timber_hi)
	# Ống khói gạch nhỏ dễ thương trên mái
	_fill_rect_clipped(img, w_px - 42, roof_y0 + 10, 18, 20, outline)
	_fill_rect_clipped(img, w_px - 40, roof_y0 + 12, 14, 16, Color("#9e4a3b"))
	_fill_rect_clipped(img, w_px - 42, roof_y0 + 8, 18, 5, Color("#5c3a21"))
	_fill_rect_clipped(img, w_px - 38, roof_y0 + 10, 10, 2, Color("#261a14"))

	# 3. Mặt tiền phía nam (cho Phòng Trọ & Cửa Hàng/Văn Phòng quay ra đường!)
	if is_south_facing:
		var fy0: int = roof_y1
		var fy1: int = h_px - 2
		var fh: int = fy1 - fy0
		# Bóng đổ mềm từ mái hiên xuống tường
		_fill_rect_clipped(img, 2, fy0, w_px - 4, 5, wall_shade)
		# Cột gỗ trang trí chia gian kiểu nhà phố cổ điển
		var col_step: int = 56 if building_id == "cua_hang" else 64
		var cx: int = 4
		while cx < w_px - 6:
			_fill_rect_clipped(img, cx, fy0, 5, fh, timber)
			_fill_rect_clipped(img, cx + 1, fy0, 2, fh, timber_hi)
			cx += col_step
		_fill_rect_clipped(img, w_px - 9, fy0, 5, fh, timber)

		# Cửa sổ kính ấm áp + bồn hoa đầy màu sắc dưới từng cửa sổ!
		var win_y: int = fy0 + 12
		var win_w: int = 34 if building_id == "cua_hang" else 24
		var win_h: int = mini(26, fh - 26)
		var win_step: int = 56 if building_id == "cua_hang" else 48
		var wx: int = 18
		while wx < w_px - win_w - 14:
			var win_cx: int = wx + int(win_w / 2)
			# Không vẽ đè lên vị trí cửa ra vào chính giữa
			if abs(win_cx - int(w_px / 2)) > 30:
				# Cửa chớp gỗ hai bên
				_fill_rect_clipped(img, wx - 4, win_y, 4, win_h, roof_base)
				_fill_rect_clipped(img, wx + win_w, win_y, 4, win_h, roof_base)
				# Khung cửa sổ & kính sáng vàng ấm
				_fill_rect_clipped(img, wx, win_y, win_w, win_h, timber)
				_fill_rect_clipped(img, wx + 2, win_y + 2, win_w - 4, win_h - 4, win_glow)
				_fill_rect_clipped(img, wx + 4, win_y + 3, 4, win_h - 8, Color("#fffbeb")) # Ánh phản chiếu
				# Thanh chia ô cửa sổ
				_fill_rect_clipped(img, wx + int(win_w / 2) - 1, win_y + 2, 2, win_h - 4, timber)
				_fill_rect_clipped(img, wx + 2, win_y + int(win_h / 2) - 1, win_w - 4, 2, timber)
				# Bồn hoa nhỏ cực nên thơ ngay dưới bậu cửa sổ
				_fill_rect_clipped(img, wx - 2, win_y + win_h, win_w + 4, 5, timber)
				_fill_rect_clipped(img, wx, win_y + win_h - 2, win_w, 4, Color("#3a7d44"))
				for fx: int in range(wx + 2, wx + win_w - 3, 6):
					var fcol: Color = Color("#f472b6") if ((fx / 6) % 2 == 0) else Color("#facc15")
					_fill_rect_clipped(img, fx, win_y + win_h - 3, 3, 2, fcol)
			wx += win_step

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
	var idx: int = abs(variant) % 6
	var cache_key: String = "vehicle_%d" % idx
	if _texture_cache.has(cache_key):
		return _texture_cache[cache_key] as ImageTexture

	var img: Image = Image.create_empty(32, 16, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var outline: Color = Color("#181c24")
	var body_cols: Array[Color] = [
		Color("#ef4444"), Color("#3b82f6"), Color("#eab308"), Color("#22c55e")
	]
	# Dùng xe ô tô thật từ Kenney Roguelike Modern City (lật ngang sẵn để TẤT CẢ xe đều hướng PHẢI!)
	if idx == 0 or idx == 1 or idx == 2:
		var r_row: int = 16 if idx == 0 else (20 if idx == 1 else 24)
		var kn_key: String = "kn_car_right_%d" % idx
		if _texture_cache.has(kn_key):
			return _texture_cache[kn_key] as ImageTexture
		var kn_raw: ImageTexture = get_kenney_city_tile(31, r_row, 3, 2)
		if kn_raw != null:
			var c_img: Image = kn_raw.get_image().duplicate()
			c_img.flip_x()
			return _finalize_texture(kn_key, c_img)
	elif idx == 4:
		# Xe buýt thành phố 48x24 (hướng PHẢI)
		var bus_key: String = "vehicle_city_bus"
		if _texture_cache.has(bus_key):
			return _texture_cache[bus_key] as ImageTexture
		var bimg: Image = Image.create_empty(48, 24, false, Image.FORMAT_RGBA8)
		bimg.fill(Color(0, 0, 0, 0))
		_fill_rect(bimg, 3, 19, 42, 4, Color(0, 0, 0, 0.28))
		_fill_rect(bimg, 2, 3, 44, 16, Color("#1e293b"))
		_fill_rect(bimg, 3, 4, 42, 14, Color("#f59e0b"))
		_fill_rect(bimg, 3, 4, 42, 3, Color("#fde047"))
		_fill_rect(bimg, 3, 13, 42, 5, Color("#0284c7"))
		for wx: int in [6, 13, 20, 27, 34]:
			_fill_rect(bimg, wx, 6, 5, 5, Color("#bae6fd"))
		_fill_rect(bimg, 41, 6, 4, 6, Color("#e0f2fe")) # Kính lái phía trước (bên phải)
		_fill_rect(bimg, 44, 14, 2, 3, Color("#fef08a")) # Đèn pha
		_fill_rect(bimg, 2, 14, 2, 3, Color("#ef4444"))  # Đèn hậu
		_fill_rect(bimg, 8, 17, 7, 5, Color("#0f172a"))
		_fill_rect(bimg, 33, 17, 7, 5, Color("#0f172a"))
		_fill_rect(bimg, 10, 18, 3, 3, Color("#94a3b8"))
		_fill_rect(bimg, 35, 18, 3, 3, Color("#94a3b8"))
		return _finalize_texture(bus_key, bimg)
	elif idx == 5:
		# Xe tải nhỏ chở hàng 44x24 (hướng PHẢI)
		var tr_key: String = "vehicle_cargo_truck"
		if _texture_cache.has(tr_key):
			return _texture_cache[tr_key] as ImageTexture
		var timg: Image = Image.create_empty(44, 24, false, Image.FORMAT_RGBA8)
		timg.fill(Color(0, 0, 0, 0))
		_fill_rect(timg, 3, 19, 38, 4, Color(0, 0, 0, 0.28))
		# Thùng hàng trắng-xanh bên trái
		_fill_rect(timg, 2, 3, 27, 15, Color("#1e293b"))
		_fill_rect(timg, 3, 4, 25, 13, Color("#f8fafc"))
		_fill_rect(timg, 3, 12, 25, 4, Color("#3b82f6"))
		# Cabin xe bên phải (hướng chạy)
		_fill_rect(timg, 29, 7, 13, 11, Color("#1e293b"))
		_fill_rect(timg, 30, 8, 11, 9, Color("#2563eb"))
		_fill_rect(timg, 34, 9, 6, 4, Color("#bae6fd"))
		_fill_rect(timg, 40, 14, 2, 3, Color("#fef08a"))
		_fill_rect(timg, 7, 17, 7, 5, Color("#0f172a"))
		_fill_rect(timg, 31, 17, 7, 5, Color("#0f172a"))
		_fill_rect(timg, 9, 18, 3, 3, Color("#94a3b8"))
		_fill_rect(timg, 33, 18, 3, 3, Color("#94a3b8"))
		return _finalize_texture(tr_key, timg)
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


## Top-down vertical vehicle sprite (North/South lanes) using Kenney Roguelike Modern City.
func get_vertical_vehicle_texture(variant: int = 0, going_down: bool = true) -> ImageTexture:
	var idx: int = abs(variant) % 3
	var cache_key: String = "kn_vcar_%d_%s" % [idx, "dn" if going_down else "up"]
	if _texture_cache.has(cache_key):
		return _texture_cache[cache_key] as ImageTexture
	var r_row: int = 18 if idx == 0 else (22 if idx == 1 else 26)
	var kn_raw: ImageTexture = get_kenney_city_tile(31, r_row, 2, 2)
	if kn_raw != null:
		var v_img: Image = kn_raw.get_image().duplicate()
		if not going_down:
			v_img.flip_y()
		return _finalize_texture(cache_key, v_img)
	return get_vehicle_texture(idx)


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


## 32x20 pixel vehicle sprite shown under the player when riding outdoors (bicycle / motorbike / car).
func get_player_vehicle_texture(vehicle_id: String) -> ImageTexture:
	if vehicle_id == "walk" or vehicle_id.is_empty():
		return null
	if vehicle_id == "car":
		return get_vehicle_texture(2) # Xe ô tô cam Kenney sắc nét
	if vehicle_id == "motorbike":
		return get_vehicle_texture(3) # Xe máy giao hàng Việt Nam
	# Xe đạp thành phố 24x16 gọn xinh
	var cache_key: String = "player_bicycle"
	if _texture_cache.has(cache_key):
		return _texture_cache[cache_key] as ImageTexture
	var img: Image = Image.create_empty(24, 16, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))
	var wheel: Color = Color("#1e293b")
	var rim: Color = Color("#cbd5e1")
	var frame: Color = Color("#0ea5e9")
	var seat: Color = Color("#78350f")
	# Bánh trước & bánh sau
	_fill_rect(img, 2, 9, 6, 6, wheel)
	_fill_rect(img, 4, 11, 2, 2, rim)
	_fill_rect(img, 16, 9, 6, 6, wheel)
	_fill_rect(img, 18, 11, 2, 2, rim)
	# Khung xe đạp xanh sáng + yên + ghi-đông
	_fill_rect(img, 5, 11, 14, 2, frame)
	_fill_rect(img, 9, 6, 2, 6, frame)
	_fill_rect(img, 15, 5, 2, 7, frame)
	_fill_rect(img, 10, 7, 6, 2, frame)
	_fill_rect(img, 7, 5, 5, 2, seat)
	_fill_rect(img, 14, 4, 5, 2, Color("#334155"))
	return _finalize_texture(cache_key, img)
func get_hud_icon_texture(icon_id: String) -> ImageTexture:
	var key: String = icon_id.to_lower()
	var cache_key: String = "hud_icon_%s" % key
	if _texture_cache.has(cache_key):
		return _texture_cache[cache_key] as ImageTexture

	var img: Image = Image.create_empty(32, 32, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))
	var out: Color = Color("#1b1512")

	match key:
		"phone":
			# Smartphone sắc nét có màn hình sáng xanh + icon ứng dụng + chấm thông báo
			_fill_rect(img, 8, 3, 16, 26, out)
			_fill_rect(img, 9, 4, 14, 24, Color("#334155"))
			_fill_rect(img, 10, 5, 12, 22, Color("#475569"))
			_fill_rect(img, 10, 6, 12, 18, Color("#0ea5e9"))
			_fill_rect(img, 11, 7, 10, 16, Color("#38bdf8"))
			_fill_rect(img, 11, 7, 4, 12, Color("#7dd3fc")) # Phản chiếu kính
			# Các icon app nhỏ trên màn hình
			_fill_rect(img, 12, 9, 3, 3, Color("#facc15"))
			_fill_rect(img, 17, 9, 3, 3, Color("#4ade80"))
			_fill_rect(img, 12, 14, 3, 3, Color("#fb7185"))
			_fill_rect(img, 17, 14, 3, 3, Color("#fef08a"))
			# Nút home & loa thoại
			_fill_rect(img, 14, 4, 4, 1, Color("#94a3b8"))
			_fill_rect(img, 14, 25, 4, 2, Color("#e2e8f0"))
			# Chấm thông báo đỏ góc trên phải
			_fill_rect(img, 21, 3, 5, 5, out)
			_fill_rect(img, 22, 4, 3, 3, Color("#ef4444"))

		"desk":
			# Máy tính điều hành doanh nghiệp với biểu đồ tăng trưởng màu xanh
			_fill_rect(img, 4, 5, 24, 17, out)
			_fill_rect(img, 5, 6, 22, 15, Color("#334155"))
			_fill_rect(img, 6, 7, 20, 12, Color("#0f172a"))
			# Biểu đồ cột tăng trưởng trên màn hình
			_fill_rect(img, 8, 14, 3, 4, Color("#38bdf8"))
			_fill_rect(img, 13, 11, 3, 7, Color("#4ade80"))
			_fill_rect(img, 18, 9, 3, 9, Color("#facc15"))
			# Chân đế màn hình & bàn phím
			_fill_rect(img, 13, 22, 6, 3, out)
			_fill_rect(img, 14, 22, 4, 3, Color("#64748b"))
			_fill_rect(img, 9, 25, 14, 3, out)
			_fill_rect(img, 10, 26, 12, 1, Color("#94a3b8"))

		"sleep":
			# Mặt trăng lưỡi liềm vàng ấm + chữ Zzz (Đi ngủ hết ngày)
			_fill_rect(img, 7, 6, 12, 20, out)
			_fill_rect(img, 6, 9, 14, 14, out)
			_fill_rect(img, 8, 7, 10, 18, Color("#f59e0b"))
			_fill_rect(img, 7, 10, 12, 12, Color("#facc15"))
			_fill_rect(img, 9, 8, 6, 16, Color("#fef08a"))
			# Khoét lòng trăng khuyết
			_fill_rect(img, 13, 8, 8, 15, Color(0.0, 0.0, 0.0, 0.0))
			_fill_rect(img, 12, 10, 6, 11, Color(0.0, 0.0, 0.0, 0.0))
			# Ngôi sao & Zzz lấp lánh
			_fill_rect(img, 20, 7, 6, 2, Color("#fef08a"))
			_fill_rect(img, 23, 9, 2, 2, Color("#fef08a"))
			_fill_rect(img, 20, 11, 6, 2, Color("#fef08a"))
			_fill_rect(img, 22, 17, 4, 2, Color("#bae6fd"))
			_fill_rect(img, 23, 19, 2, 2, Color("#bae6fd"))
			_fill_rect(img, 22, 21, 4, 2, Color("#bae6fd"))

		"pickup":
			# Thùng hàng giao đồ màu cam nổi bật có băng keo & mũi tên lấy hàng
			_fill_rect(img, 5, 8, 22, 19, out)
			_fill_rect(img, 6, 9, 20, 17, Color("#ea580c"))
			_fill_rect(img, 6, 9, 20, 5, Color("#fb923c"))
			_fill_rect(img, 14, 9, 4, 17, Color("#fed7aa"))
			_fill_rect(img, 6, 14, 20, 2, Color("#9a3412"))
			# Mũi tên xanh lá đi lên ở góc
			_fill_rect(img, 19, 3, 9, 9, out)
			_fill_rect(img, 20, 4, 7, 7, Color("#22c55e"))
			_fill_rect(img, 23, 5, 1, 5, Color("#ffffff"))
			_fill_rect(img, 22, 6, 3, 1, Color("#ffffff"))

		"dropoff":
			# Thùng hàng + đồng tiền vàng VNĐ (Giao hàng nhận tiền)
			_fill_rect(img, 4, 11, 18, 16, out)
			_fill_rect(img, 5, 12, 16, 14, Color("#d97706"))
			_fill_rect(img, 5, 12, 16, 4, Color("#fbbf24"))
			_fill_rect(img, 11, 12, 4, 14, Color("#fef3c7"))
			# Đồng tiền vàng nổi bật góc phải
			_fill_rect(img, 16, 4, 12, 12, out)
			_fill_rect(img, 17, 5, 10, 10, Color("#f59e0b"))
			_fill_rect(img, 18, 6, 8, 8, Color("#fde047"))
			_fill_rect(img, 21, 7, 2, 6, Color("#92400e"))
			_fill_rect(img, 20, 8, 4, 1, Color("#92400e"))

		"food":
			# Tô phở nóng bốc khói (Quán Ăn Cô Ba)
			_fill_rect(img, 5, 14, 22, 10, out)
			_fill_rect(img, 7, 22, 18, 4, out)
			_fill_rect(img, 6, 15, 20, 8, Color("#dc2626"))
			_fill_rect(img, 8, 22, 16, 3, Color("#991b1b"))
			_fill_rect(img, 7, 13, 18, 4, Color("#fef3c7")) # Nước phở & bánh phở
			_fill_rect(img, 10, 14, 4, 2, Color("#22c55e")) # Hành lá
			_fill_rect(img, 16, 14, 5, 2, Color("#92400e")) # Thịt bò
			# Khói trắng bay lên
			_fill_rect(img, 10, 7, 2, 5, Color("#f8fafc"))
			_fill_rect(img, 15, 5, 2, 6, Color("#f8fafc"))
			_fill_rect(img, 20, 7, 2, 5, Color("#f8fafc"))

		"market":
			# Sạp thùng gỗ đầy rau quả tươi (Chợ Đầu Mối)
			_fill_rect(img, 5, 13, 22, 14, out)
			_fill_rect(img, 6, 14, 20, 12, Color("#b45309"))
			_fill_rect(img, 6, 18, 20, 2, Color("#78350f"))
			_fill_rect(img, 6, 22, 20, 2, Color("#78350f"))
			# Hoa quả đầy ắp bên trên
			_fill_rect(img, 7, 8, 6, 6, Color("#ef4444"))
			_fill_rect(img, 13, 7, 6, 7, Color("#22c55e"))
			_fill_rect(img, 19, 8, 6, 6, Color("#facc15"))
			_fill_rect(img, 9, 9, 2, 2, Color("#fecaca"))
			_fill_rect(img, 15, 8, 2, 2, Color("#bbf7d0"))

		"shop":
			# Cửa hàng mái hiên sọc xinh xắn
			_fill_rect(img, 5, 6, 22, 21, out)
			_fill_rect(img, 6, 13, 20, 13, Color("#f5ebd4"))
			# Mái hiên sọc đỏ-trắng
			for sx: int in range(6, 26, 4):
				var col_s: Color = Color("#dc2626") if (((sx - 6) / 4) % 2 == 0) else Color("#fffbeb")
				_fill_rect(img, sx, 7, 4, 6, col_s)
			_fill_rect(img, 8, 16, 7, 7, Color("#38bdf8")) # Cửa sổ trưng bày
			_fill_rect(img, 17, 16, 7, 10, Color("#92400e")) # Cửa ra vào

		"apartment":
			# Tòa chung cư ấm áp nhiều ô cửa sáng
			_fill_rect(img, 7, 4, 18, 24, out)
			_fill_rect(img, 8, 5, 16, 22, Color("#64748b"))
			_fill_rect(img, 8, 5, 16, 3, Color("#94a3b8"))
			for wy: int in [10, 15, 20]:
				_fill_rect(img, 10, wy, 4, 3, Color("#fde047"))
				_fill_rect(img, 18, wy, 4, 3, Color("#fde047"))
			_fill_rect(img, 14, 22, 4, 5, Color("#38bdf8"))

		_:
			# Bàn tay chạm tương tác thân thiện
			_fill_rect(img, 9, 6, 14, 20, out)
			_fill_rect(img, 10, 7, 12, 18, Color("#fde68a"))
			_fill_rect(img, 13, 10, 6, 6, Color("#f59e0b"))

	return _finalize_texture(cache_key, img)


## Thùng hàng tồn kho hiển thị ngay trong Phòng Trọ (18x18 pixel art: đế thùng carton/gỗ + hình sản phẩm đặc trưng bên trên).
func get_product_sprite_texture(pid: String) -> ImageTexture:
	var cache_key: String = "sku_crate_%s" % pid
	if _texture_cache.has(cache_key):
		return _texture_cache[cache_key] as ImageTexture

	var img: Image = Image.create(18, 18, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var out: Color = Color("#1e1b24")

	# Đế thùng hàng carton/gỗ phía dưới (y: 10..17)
	_fill_rect(img, 1, 10, 16, 8, out)
	_fill_rect(img, 2, 11, 14, 6, Color("#b9834b"))
	_fill_rect(img, 2, 11, 14, 2, Color("#d4a36a"))
	_fill_rect(img, 8, 11, 2, 6, Color("#e8cfa6")) # Băng keo dán thùng

	# Hình sản phẩm đặc trưng đặt nổi bật trên thùng (y: 1..11)
	match pid:
		"ao_phong":
			# Áo phông xanh da trời
			_fill_rect(img, 4, 2, 10, 9, out)
			_fill_rect(img, 5, 3, 8, 7, Color("#38bdf8"))
			_fill_rect(img, 2, 3, 3, 4, Color("#38bdf8"))
			_fill_rect(img, 13, 3, 3, 4, Color("#38bdf8"))
			_fill_rect(img, 7, 3, 4, 2, Color("#e0f2fe"))
		"ao_khoac_phao":
			# Áo khoác phao đỏ sọc ngang
			_fill_rect(img, 4, 2, 10, 9, out)
			_fill_rect(img, 5, 3, 8, 7, Color("#ef4444"))
			_fill_rect(img, 5, 5, 8, 1, Color("#b91c1c"))
			_fill_rect(img, 5, 8, 8, 1, Color("#b91c1c"))
			_fill_rect(img, 8, 3, 2, 7, Color("#fca5a5"))
		"giay_boot":
			# Đôi giày Boot nâu viền lông trắng
			_fill_rect(img, 4, 2, 10, 9, out)
			_fill_rect(img, 5, 3, 5, 2, Color("#f8fafc"))
			_fill_rect(img, 5, 5, 5, 5, Color("#92400e"))
			_fill_rect(img, 5, 8, 8, 2, Color("#78350f"))
		"ao_dai_tet":
			# Áo dài đỏ vàng Tết
			_fill_rect(img, 5, 1, 8, 10, out)
			_fill_rect(img, 6, 2, 6, 8, Color("#dc2626"))
			_fill_rect(img, 8, 4, 2, 2, Color("#facc15"))
			_fill_rect(img, 7, 7, 4, 2, Color("#fde047"))
		"tai_nghe":
			# Tai nghe chụp tai xanh đen
			_fill_rect(img, 4, 2, 10, 2, Color("#334155"))
			_fill_rect(img, 3, 4, 3, 6, Color("#0ea5e9"))
			_fill_rect(img, 12, 4, 3, 6, Color("#0ea5e9"))
			_fill_rect(img, 4, 5, 1, 4, Color("#e0f2fe"))
			_fill_rect(img, 13, 5, 1, 4, Color("#e0f2fe"))
		"quat_mini":
			# Quạt cầm tay xanh bạc hà
			_fill_rect(img, 5, 1, 8, 7, out)
			_fill_rect(img, 6, 2, 6, 5, Color("#34d399"))
			_fill_rect(img, 8, 4, 2, 2, Color("#ecfdf5"))
			_fill_rect(img, 8, 8, 2, 3, Color("#10b981"))
		"den_hoc":
			# Đèn bàn học chống cận vàng trắng
			_fill_rect(img, 5, 2, 8, 4, Color("#facc15"))
			_fill_rect(img, 6, 3, 6, 2, Color("#fef9c3"))
			_fill_rect(img, 10, 6, 2, 5, Color("#94a3b8"))
			_fill_rect(img, 6, 9, 6, 2, Color("#475569"))
		"cay_thong_noel":
			# Cây thông Noel mini + ngôi sao vàng
			_fill_rect(img, 8, 1, 2, 2, Color("#fde047"))
			_fill_rect(img, 6, 3, 6, 3, Color("#16a34a"))
			_fill_rect(img, 4, 6, 10, 4, Color("#15803d"))
			_fill_rect(img, 7, 5, 1, 1, Color("#ef4444"))
			_fill_rect(img, 10, 7, 1, 1, Color("#38bdf8"))
			_fill_rect(img, 6, 8, 1, 1, Color("#facc15"))
		"long_den_trung_thu":
			# Lồng đèn Trung Thu đỏ vàng phát sáng
			_fill_rect(img, 5, 2, 8, 8, out)
			_fill_rect(img, 6, 3, 6, 6, Color("#ef4444"))
			_fill_rect(img, 7, 4, 4, 4, Color("#facc15"))
			_fill_rect(img, 8, 1, 2, 1, Color("#f59e0b"))
		"gio_qua_tet":
			# Giỏ quà Tết nơ đỏ sang trọng
			_fill_rect(img, 4, 3, 10, 8, out)
			_fill_rect(img, 5, 4, 8, 6, Color("#f59e0b"))
			_fill_rect(img, 8, 4, 2, 6, Color("#dc2626"))
			_fill_rect(img, 6, 2, 6, 2, Color("#ef4444"))
		"kem_chong_nang":
			# Tuýp kem chống nắng vàng trắng
			_fill_rect(img, 6, 2, 6, 9, out)
			_fill_rect(img, 7, 3, 4, 6, Color("#fde047"))
			_fill_rect(img, 7, 9, 4, 1, Color("#f8fafc"))
		"may_suoi_mini":
			# Máy sưởi mini tỏa nhiệt cam ấm
			_fill_rect(img, 4, 3, 10, 8, out)
			_fill_rect(img, 5, 4, 8, 6, Color("#e2e8f0"))
			_fill_rect(img, 6, 5, 6, 4, Color("#f97316"))
			_fill_rect(img, 7, 6, 4, 2, Color("#fde047"))
		_:
			_fill_rect(img, 5, 3, 8, 7, Color("#38bdf8"))

	return _finalize_texture(cache_key, img)


## Bàn làm việc có Laptop sáng màn hình, chuột & cốc cà phê (32x24 pixel art).
func get_laptop_desk_texture() -> ImageTexture:
	var cache_key: String = "laptop_desk_v1"
	if _texture_cache.has(cache_key):
		return _texture_cache[cache_key] as ImageTexture

	var img: Image = Image.create(32, 24, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var out: Color = Color("#1e1b24")

	# Mặt bàn gỗ ấm & chân bàn
	_fill_rect(img, 1, 6, 30, 14, out)
	_fill_rect(img, 2, 7, 28, 10, Color("#9c6644"))
	_fill_rect(img, 2, 7, 28, 2, Color("#c08552"))
	_fill_rect(img, 2, 17, 28, 2, Color("#6f4518"))
	_fill_rect(img, 3, 19, 4, 4, out)
	_fill_rect(img, 4, 19, 2, 3, Color("#6f4518"))
	_fill_rect(img, 25, 19, 4, 4, out)
	_fill_rect(img, 26, 19, 2, 3, Color("#6f4518"))

	# Laptop hiện đại đặt giữa bàn (màn hình dựng sáng xanh + bàn phím bạc)
	_fill_rect(img, 8, 1, 14, 10, out)
	_fill_rect(img, 9, 2, 12, 8, Color("#0ea5e9"))
	_fill_rect(img, 10, 3, 10, 2, Color("#7dd3fc"))
	_fill_rect(img, 10, 6, 4, 3, Color("#4ade80"))
	_fill_rect(img, 15, 6, 4, 3, Color("#fde047"))
	_fill_rect(img, 7, 11, 16, 4, out)
	_fill_rect(img, 8, 12, 14, 2, Color("#cbd5e1"))
	_fill_rect(img, 9, 12, 12, 1, Color("#475569"))

	# Chuột không dây bên phải + cốc cà phê nhỏ bên trái
	_fill_rect(img, 24, 11, 3, 4, out)
	_fill_rect(img, 25, 12, 1, 2, Color("#e2e8f0"))
	_fill_rect(img, 4, 10, 3, 4, out)
	_fill_rect(img, 5, 11, 1, 2, Color("#f8fafc"))

	return _finalize_texture(cache_key, img)
