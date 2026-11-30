extends RefCounted

const TILE_SIZE := 128
const GRASS_TILE_COUNT := 4
# Painted grids (terrain, blocks) use 16 px cells; fences join 64 px grid points.
const CELL := 16
const CELLS_PER_TILE := 8
const FENCE_STEP := 64
const BUILDING = preload("res://scripts/building.gd")
enum Terrain { EMPTY, GRASS, DIRT, SAND, WATER }
enum Block { NONE, ALL, PLAYER, MONSTER }
const PROP_TYPES := [
	"tree",
	"fence",
	"rock",
	"tree_b",
	"fence_end",
	"rock_b",
	"flower",
	"mushroom",
	"bush",
	"pebble_a", "pebble_b", "pebble_cluster",
	"shell", "conch", "starfish", "coral_red", "coral_pink", "seaweed", "driftwood", "reef_a", "reef_b",
	"fruit_apple", "fruit_green_apple", "fruit_orange", "fruit_lemon", "fruit_grape", "fruit_banana",
]
const PROP_LAYERS := ["auto", "front", "ground"]
const DECAL_TYPES := [
	"dirt_patch_large",
	"dirt_patch_small",
	"dirt_path_straight",
	"dirt_path_curve",
]
const CLIFF_TYPES := [
	"cliff_left",
	"cliff_mid",
	"cliff_right",
]

static func read(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {"error": "無法讀取檔案：" + path}
	return decode(file.get_as_text())

static func decode(text: String) -> Dictionary:
	var parser := JSON.new()
	if parser.parse(text) != OK:
		return {"error": "JSON 第 %d 行：%s" % [parser.get_error_line(), parser.get_error_message()]}
	var problem := validate(parser.data)
	if not problem.is_empty():
		return {"error": problem}
	upgrade(parser.data)
	return {"data": parser.data}

## Number of painted cells across and down for a ground definition.
static func grid_size(g: Dictionary) -> Vector2i:
	return Vector2i(int(g.width), int(g.height)) * CELLS_PER_TILE

static func filled_grid(g: Dictionary, value: int) -> PackedByteArray:
	var size := grid_size(g)
	var cells := PackedByteArray()
	cells.resize(size.x * size.y)
	cells.fill(value)
	return cells

static func encode_grid(cells: PackedByteArray) -> Dictionary:
	return {"cell": CELL, "data": Marshalls.raw_to_base64(cells.compress(FileAccess.COMPRESSION_DEFLATE))}

## Returns an empty array when the stored grid is damaged or has the wrong size.
static func decode_grid(stored: Variant, g: Dictionary, max_value: int) -> PackedByteArray:
	var size := grid_size(g)
	if not stored is Dictionary or not integer(stored.get("cell")) or int(stored.cell) != CELL or not stored.get("data") is String:
		return PackedByteArray()
	var packed := Marshalls.base64_to_raw(stored.data)
	if packed.is_empty():
		return PackedByteArray()
	var cells := packed.decompress(size.x * size.y, FileAccess.COMPRESSION_DEFLATE)
	if cells.size() != size.x * size.y:
		return PackedByteArray()
	var known := 0
	for value in max_value + 1:
		known += cells.count(value)
	return cells if known == cells.size() else PackedByteArray()

## Brings a validated older map up to the painted-grid format in place.
static func upgrade(data: Dictionary) -> void:
	data["version"] = 2
	for key in ["decals", "cliffs", "fences", "buildings"]:
		if not data.has(key):
			data[key] = []
	if not data.has("terrain"):
		data["terrain"] = encode_grid(filled_grid(data.ground, Terrain.GRASS))
	if not data.has("blocks"):
		data["blocks"] = encode_grid(filled_grid(data.ground, Block.NONE))
	if not data.collisions.is_empty():
		var size := grid_size(data.ground)
		var cells := decode_grid(data.blocks, data.ground, Block.MONSTER)
		for item in data.collisions:
			var rect := collision_rect(item)
			var from := Vector2i((rect.position / CELL).round()).clamp(Vector2i.ZERO, size)
			var to := Vector2i((rect.end / CELL).round()).clamp(Vector2i.ZERO, size)
			for y in range(from.y, to.y):
				for x in range(from.x, to.x):
					cells[y * size.x + x] = Block.ALL
		data["blocks"] = encode_grid(cells)
		data["collisions"] = []

static func blank(width: int, height: int, material: int) -> Dictionary:
	var ground := {"width": width, "height": height, "tileSize": TILE_SIZE, "defaultTile": 0}
	return {
		"version": 2,
		"ground": ground,
		"playerSpawn": {"x": width * TILE_SIZE / 2.0, "y": height * TILE_SIZE / 2.0},
		"terrain": encode_grid(filled_grid(ground, material)),
		"blocks": encode_grid(filled_grid(ground, Block.NONE)),
		"decals": [], "cliffs": [], "fences": [], "buildings": [], "waterBlocks": true, "props": [], "spawners": [], "collisions": [],
	}

static func number(value: Variant) -> bool:
	return (value is float or value is int) and is_finite(float(value))

static func integer(value: Variant) -> bool:
	return number(value) and float(value) == floorf(float(value))

static func validate(value: Variant) -> String:
	if not value is Dictionary:
		return "地圖必須是物件"
	for key in ["ground", "props", "spawners", "collisions", "playerSpawn"]:
		if not value.has(key):
			return "缺少欄位：" + key
	var g = value.ground
	if not g is Dictionary:
		return "ground 必須是物件"
	for key in ["width", "height", "tileSize", "defaultTile"]:
		if not g.has(key) or not integer(g[key]):
			return "ground 欄位錯誤：" + key
	if g.width < 1 or g.height < 1 or g.width > 128 or g.height > 128 or g.tileSize != 128 or g.defaultTile != 0:
		return "ground 尺寸須為 1–128；tileSize=128、defaultTile=0"
	if g.has("tiles"):
		if not g.tiles is Array or g.tiles.size() > 16384:
			return "ground.tiles 必須是陣列"
		for cell in g.tiles:
			if not cell is Dictionary:
				return "ground.tiles 項目須為物件"
			if not integer(cell.get("x")) or not integer(cell.get("y")) or not integer(cell.get("tile")):
				return "ground.tiles 需要整數 x、y、tile"
			var cx := int(cell.x)
			var cy := int(cell.y)
			var tid := int(cell.tile)
			if cx < 0 or cy < 0 or cx >= int(g.width) or cy >= int(g.height) or tid < 0 or tid >= GRASS_TILE_COUNT:
				return "ground.tiles 座標或磚編號超出範圍"
	if not value.playerSpawn is Dictionary or not number(value.playerSpawn.get("x")) or not number(value.playerSpawn.get("y")):
		return "playerSpawn 需要數值 x、y"
	var ids := {}
	for key in ["props", "spawners", "collisions"]:
		if not value[key] is Array or value[key].size() > 4096:
			return key + " 必須是陣列（最多 4096 筆）"
		for item in value[key]:
			if not item is Dictionary:
				return key + " 項目須為物件"
			if not item.get("id") is String or item.id.is_empty() or ids.has(item.id):
				return "id 必須是全圖唯一的非空字串"
			ids[item.id] = true
			if not number(item.get("x")) or not number(item.get("y")):
				return "項目需要數值 x、y"
			if key == "props" and not item.get("type") in PROP_TYPES:
				return "未知道具類型"
			if key == "props":
				if not item.get("block", true) is bool or not item.get("flip", false) is bool:
					return "props block、flip 須為布林值"
				if not number(item.get("scale", 1.0)) or float(item.get("scale", 1.0)) < 0.1 or float(item.get("scale", 1.0)) > 8.0:
					return "props scale 須為 0.1–8"
				if not item.get("layer", "auto") in PROP_LAYERS or not item.get("on", "") is String:
					return "props layer 或 on 錯誤"
			if key == "spawners":
				if item.get("monsterType") != "slime" or not integer(item.get("maxCount")) or item.maxCount < 1 or item.maxCount > 32:
					return "生怪點需要 slime 與 1–32 的 maxCount"
				if not number(item.get("respawnSec")) or item.respawnSec < 0.1 or not number(item.get("patrolRadius")) or item.patrolRadius < 1 or item.patrolRadius > 4096:
					return "生怪點範圍或重生秒數錯誤"
			if key == "collisions":
				if not item.get("type") in ["cell", "rect"]:
					return "碰撞類型需要 cell 或 rect"
				if item.type == "cell" and (not integer(item.x) or not integer(item.y)):
					return "cell 使用整數格座標"
				if item.type == "rect" and (not number(item.get("width")) or not number(item.get("height")) or item.width <= 0 or item.height <= 0):
					return "rect 需要正數 width、height"
	if value.has("decals"):
		if not value.decals is Array or value.decals.size() > 4096:
			return "decals 必須是陣列（最多 4096 筆）"
		for item in value.decals:
			if not item is Dictionary:
				return "decals 項目須為物件"
			if not item.get("id") is String or item.id.is_empty() or ids.has(item.id):
				return "id 必須是全圖唯一的非空字串"
			ids[item.id] = true
			if not item.get("type") in DECAL_TYPES:
				return "未知地面貼花類型"
			if not number(item.get("x")) or not number(item.get("y")):
				return "decals 需要數值 x、y"
			if item.has("rotation") and not number(item.rotation):
				return "decals rotation 須為數值"
			if item.has("scale") and (not number(item.scale) or float(item.scale) <= 0.0):
				return "decals scale 須為正數"
	if value.has("cliffs"):
		if not value.cliffs is Array or value.cliffs.size() > 4096:
			return "cliffs 必須是陣列（最多 4096 筆）"
		for item in value.cliffs:
			if not item is Dictionary:
				return "cliffs 項目須為物件"
			if not item.get("id") is String or item.id.is_empty() or ids.has(item.id):
				return "id 必須是全圖唯一的非空字串"
			ids[item.id] = true
			if not item.get("type") in CLIFF_TYPES:
				return "未知崖壁磚類型"
			if not integer(item.get("x")) or not integer(item.get("y")):
				return "cliffs 使用整數格座標"
			var cx := int(item.x)
			var cy := int(item.y)
			if cx < 0 or cy < 0 or cx >= int(g.width) or cy >= int(g.height):
				return "cliffs 座標超出地圖範圍"
	if not value.get("waterBlocks", true) is bool:
		return "waterBlocks 須為布林值"
	if value.has("buildings"):
		if not value.buildings is Array or value.buildings.size() > 512:
			return "buildings 必須是陣列（最多 512 筆）"
		for item in value.buildings:
			if not item is Dictionary:
				return "buildings 項目須為物件"
			if not item.get("id") is String or item.id.is_empty() or ids.has(item.id):
				return "id 必須是全圖唯一的非空字串"
			ids[item.id] = true
			var problem := building_problem(item)
			if not problem.is_empty():
				return problem
	if value.has("fences"):
		if not value.fences is Array or value.fences.size() > 16384:
			return "fences 必須是陣列（最多 16384 筆）"
		for item in value.fences:
			if not item is Dictionary or not integer(item.get("x")) or not integer(item.get("y")):
				return "fences 需要整數格點 x、y"
			if not item.get("dir") in ["h", "v"] or not item.get("block", true) is bool:
				return "fences dir 須為 h 或 v，block 須為布林值"
	if value.has("terrain") and decode_grid(value.terrain, g, Terrain.WATER).is_empty():
		return "terrain 資料損壞或尺寸不符"
	if value.has("blocks") and decode_grid(value.blocks, g, Block.MONSTER).is_empty():
		return "blocks 資料損壞或尺寸不符"
	return ""

static func building_problem(item: Dictionary) -> String:
	if not number(item.get("x")) or not number(item.get("y")):
		return "buildings 需要數值 x、y"
	for limit in [["width", 160, 1280], ["wallHeight", 80, 480], ["roofHeight", 48, 480]]:
		var size: Variant = BUILDING.value(item, limit[0])
		if not number(size) or size < limit[1] or size > limit[2]:
			return "buildings %s 須為 %d–%d" % limit
	if not BUILDING.STYLES.walls.has(BUILDING.value(item, "wall")) or not BUILDING.STYLES.roofs.has(BUILDING.value(item, "roof")):
		return "未知的牆面或屋頂樣式"
	for key in ["wallColor", "roofColor", "trimColor"]:
		var color: Variant = BUILDING.value(item, key)
		if not color is String or not Color.html_is_valid(color):
			return "buildings 顏色須為 HTML 色碼"
	if not item.get("block", true) is bool:
		return "buildings block 須為布林值"
	if not item.get("parts", []) is Array or item.get("parts", []).size() > 200:
		return "buildings parts 必須是陣列（最多 200 筆）"
	for part in item.get("parts", []):
		if not part is Dictionary or not BUILDING.PARTS.has(part.get("type")) or not number(part.get("x")) or not number(part.get("y")):
			return "建築零件資料錯誤"
		if not number(part.get("scale", 1.0)) or part.get("scale", 1.0) < 0.1 or part.get("scale", 1.0) > 8 or not part.get("flip", false) is bool:
			return "建築零件縮放或翻轉錯誤"
		if not part.get("color", "ffffff") is String or not Color.html_is_valid(part.get("color", "ffffff")):
			return "建築零件顏色錯誤"
	return ""

static func serialize(data: Dictionary) -> String:
	return JSON.stringify(data, "\t", true) + "\n"

static func collision_rect(item: Dictionary) -> Rect2:
	if item.type == "cell":
		return Rect2(Vector2(item.x, item.y) * TILE_SIZE, Vector2.ONE * TILE_SIZE)
	return Rect2(item.x, item.y, item.width, item.height)

static func cliff_rect(item: Dictionary) -> Rect2:
	return Rect2(Vector2(item.x, item.y) * TILE_SIZE, Vector2.ONE * TILE_SIZE)
