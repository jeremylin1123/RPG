extends RefCounted

const TILE_SIZE := 128
const GRASS_TILE_COUNT := 4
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
]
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
	return {"data": parser.data}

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
	return ""

static func serialize(data: Dictionary) -> String:
	return JSON.stringify(data, "\t", true) + "\n"

static func collision_rect(item: Dictionary) -> Rect2:
	if item.type == "cell":
		return Rect2(Vector2(item.x, item.y) * TILE_SIZE, Vector2.ONE * TILE_SIZE)
	return Rect2(item.x, item.y, item.width, item.height)

static func cliff_rect(item: Dictionary) -> Rect2:
	return Rect2(Vector2(item.x, item.y) * TILE_SIZE, Vector2.ONE * TILE_SIZE)
