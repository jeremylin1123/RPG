extends StaticBody2D
## A resizable, recolourable house drawn from tiling textures plus free-placed parts.
## Origin is the middle of the wall's foot, which is also its Y-sort position.

const STYLES := {
	"walls": {
		"logs": preload("res://assets/building/wall_logs.png"),
		"planks": preload("res://assets/building/wall_planks.png"),
		"stone": preload("res://assets/building/wall_stone.png"),
	},
	"roofs": {
		"shingles": preload("res://assets/building/roof_shingles.png"),
		"straw": preload("res://assets/building/roof_straw.png"),
	},
}
const TRIM_TEX = preload("res://assets/building/trim_wood.png")
const PARTS := {
	"door_wood": preload("res://assets/building/door_wood.png"),
	"door_red": preload("res://assets/building/door_red.png"),
	"door_iron": preload("res://assets/building/door_iron.png"),
	"window_square": preload("res://assets/building/window_square.png"),
	"window_arch": preload("res://assets/building/window_arch.png"),
	"window_round": preload("res://assets/building/window_round.png"),
	"window_small": preload("res://assets/building/window_small.png"),
	"shutter": preload("res://assets/building/shutter.png"),
	"hatch": preload("res://assets/building/hatch.png"),
	"dormer": preload("res://assets/building/dormer.png"),
	"dormer_shutters": preload("res://assets/building/dormer_shutters.png"),
	"chimney": preload("res://assets/building/chimney.png"),
	"flower_box": preload("res://assets/building/flower_box.png"),
	"lantern": preload("res://assets/building/lantern.png"),
	"sign": preload("res://assets/building/sign.png"),
	"clock": preload("res://assets/building/clock.png"),
	"weathervane": preload("res://assets/building/weathervane.png"),
	"finial": preload("res://assets/building/finial.png"),
	"plank": preload("res://assets/building/plank.png"),
	"beam": preload("res://assets/building/beam.png"),
}
# Part textures are stored at twice their shown size.
const PART_SCALE := 0.5
const OUTLINE := Color("3a2413")
const DEFAULTS := {
	"width": 352, "wallHeight": 144, "roofHeight": 150,
	"wall": "logs", "roof": "shingles",
	"wallColor": "b98a5a", "roofColor": "b4553c", "trimColor": "7c5233",
}
const PRESETS := {
	"cabin": {"wall": "logs", "roof": "shingles", "wallColor": "b98a5a", "roofColor": "b4553c", "trimColor": "7c5233", "door": "door_wood", "window": "window_square"},
	"cottage": {"wall": "stone", "roof": "shingles", "wallColor": "cfc3a8", "roofColor": "4f8f8c", "trimColor": "6b4630", "door": "door_red", "window": "window_arch"},
	"hut": {"wall": "planks", "roof": "straw", "wallColor": "a98357", "roofColor": "d9b45a", "trimColor": "66472e", "door": "door_wood", "window": "window_round"},
}

var item := {}

## A new building's data for one of the presets.
static func make(preset: String, id: String, at: Vector2) -> Dictionary:
	var look: Dictionary = PRESETS[preset]
	var data := DEFAULTS.duplicate()
	for key in ["wall", "roof", "wallColor", "roofColor", "trimColor"]:
		data[key] = look[key]
	data.merge({"id": id, "x": at.x, "y": at.y})
	var door: Vector2 = PARTS[look.door].get_size() * PART_SCALE
	data["parts"] = [
		{"type": look.door, "x": 0.0, "y": -door.y * 0.5},
		{"type": look.window, "x": -112.0, "y": -78.0},
		{"type": look.window, "x": 112.0, "y": -78.0},
		{"type": "chimney", "x": 104.0, "y": -284.0},
	]
	return data

static func value(data: Dictionary, key: String) -> Variant:
	return data.get(key, DEFAULTS[key])

## Everything visible, relative to the origin.
static func bounds(data: Dictionary) -> Rect2:
	var w := float(value(data, "width"))
	var top := float(value(data, "wallHeight")) + float(value(data, "roofHeight"))
	return Rect2(-w * 0.5 - 30.0, -top - 8.0, w + 60.0, top + 12.0)

static func footprint(data: Dictionary) -> Rect2:
	var w := float(value(data, "width"))
	# The covered ground behind the front wall grows with the roof.
	var depth := maxf(64.0, float(value(data, "roofHeight")) * 0.75)
	return Rect2(-w * 0.5, -depth, w, depth)

static func part_rect(part: Dictionary) -> Rect2:
	var size: Vector2 = PARTS[part.type].get_size() * PART_SCALE * float(part.get("scale", 1.0))
	return Rect2(Vector2(part.x, part.y) - size * 0.5, size)

func setup(data: Dictionary) -> void:
	item = data
	position = Vector2(data.x, data.y)
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	for child in get_children():
		child.free()
	if data.get("block", true):
		var box := footprint(data)
		var collider := CollisionShape2D.new()
		var shape := RectangleShape2D.new()
		shape.size = box.size
		collider.shape = shape
		collider.position = box.get_center()
		add_child(collider)
	else:
		collision_layer = 0
		collision_mask = 0
	for part in data.get("parts", []):
		var sprite := Sprite2D.new()
		sprite.texture = PARTS[part.type]
		sprite.position = Vector2(part.x, part.y)
		sprite.scale = Vector2.ONE * PART_SCALE * float(part.get("scale", 1.0))
		sprite.flip_h = part.get("flip", false)
		sprite.modulate = Color(part.get("color", "ffffff"))
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		add_child(sprite)
	queue_redraw()

func color_of(key: String) -> Color:
	return Color(value(item, key))

## Textures are painted light, so a tint multiplies through them.
func tint_of(key: String) -> Color:
	return color_of(key).lightened(0.12)

func _draw() -> void:
	var w := float(value(item, "width"))
	var h := float(value(item, "wallHeight"))
	var rh := float(value(item, "roofHeight"))
	var wall := Rect2(-w * 0.5, -h, w, h)
	draw_texture_rect(STYLES.walls[value(item, "wall")], wall, true, tint_of("wallColor"))
	# Weight at the sides and foot, and the shade under the eaves.
	shade_quad(Rect2(wall.position, Vector2(34, h)), Color(0, 0, 0, 0.22), Color(0, 0, 0, 0), true)
	shade_quad(Rect2(Vector2(wall.end.x - 34, wall.position.y), Vector2(34, h)), Color(0, 0, 0, 0), Color(0, 0, 0, 0.3), true)
	shade_quad(Rect2(wall.position, Vector2(w, 58)), Color(0.08, 0.03, 0, 0.6), Color(0, 0, 0, 0), false)
	shade_quad(Rect2(Vector2(wall.position.x, -22), Vector2(w, 22)), Color(0, 0, 0, 0), Color(0.05, 0.03, 0, 0.35), false)
	for x in [wall.position.x - 4.0, wall.end.x - 14.0]:
		beam_v(Rect2(x, -h, 18, h))
	board(Rect2(wall.position.x - 8, -9, w + 16, 11), tint_of("trimColor").darkened(0.25))

	var eave := w * 0.5 + 28.0
	var ridge := w * 0.5 - minf(rh * 0.2, w * 0.16)
	var low := -h + 16.0
	var top := -h - rh
	# Slightly swept sides, like the hand-drawn houses.
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for i in 7:
		var t := i / 6.0
		var half := lerpf(ridge, eave, t * t * 0.45 + t * 0.55)
		left.append(Vector2(-half, lerpf(top, low, t)))
		right.append(Vector2(half, lerpf(top, low, t)))
	var outline := right.duplicate()
	var back := left.duplicate()
	back.reverse()
	outline.append_array(back)
	var roof_tex: Texture2D = STYLES.roofs[value(item, "roof")]
	var uvs := PackedVector2Array()
	for point in outline:
		uvs.append((point - Vector2(0, low)) / roof_tex.get_size())
	draw_colored_polygon(outline, tint_of("roofColor"), uvs, roof_tex)
	for i in 6:
		var a := Color(0, 0, 0, 0.0 + 0.045 * i)
		var b := Color(0, 0, 0, 0.0 + 0.045 * (i + 1))
		draw_polygon(PackedVector2Array([left[i], right[i], right[i + 1], left[i + 1]]), PackedColorArray([a, a, b, b]))
	var light := Color(1, 0.95, 0.75, 0.2)
	draw_polygon(PackedVector2Array([left[0], right[0], right[2], left[2]]), PackedColorArray([light, light, Color(light, 0), Color(light, 0)]))
	outline.append(outline[0])
	draw_polyline(outline, OUTLINE, 3.0, true)
	board(Rect2(-eave - 2.0, low - 5.0, eave * 2.0 + 4.0, 11.0), tint_of("trimColor"))
	board(Rect2(-ridge - 8.0, top - 7.0, ridge * 2.0 + 16.0, 15.0), tint_of("roofColor").lightened(0.1))

func board(rect: Rect2, tint: Color) -> void:
	draw_texture_rect(TRIM_TEX, rect, true, tint)
	draw_rect(rect, OUTLINE, false, 2.5)

func beam_v(rect: Rect2) -> void:
	# Rotate the plank texture so its grain runs upright.
	draw_set_transform(rect.position + Vector2(rect.size.x, 0), PI * 0.5)
	draw_texture_rect(TRIM_TEX, Rect2(0, 0, rect.size.y, rect.size.x), true, tint_of("trimColor"))
	draw_set_transform(Vector2.ZERO)
	draw_rect(rect, OUTLINE, false, 2.5)

func shade_quad(rect: Rect2, a: Color, b: Color, across: bool) -> void:
	var points := PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)])
	draw_polygon(points, PackedColorArray([a, b, b, a] if across else [a, a, b, b]))
