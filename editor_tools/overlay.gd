extends Node2D
## Draws blocking, grid, spawn ranges and the pointer preview over the map.

const MAP = preload("res://scripts/map_data.gd")
const BUILDING = preload("res://scripts/building.gd")
const BLOCK_SHADER = preload("res://editor_tools/blocks.gdshader")
const PROP_TINT := Color(1.0, 0.55, 0.15)

var world: Node2D
var editor: CanvasLayer
var block_sprite: Sprite2D
var shapes: Node2D
var cursor: Node2D

func _ready() -> void:
	z_index = 100
	block_sprite = Sprite2D.new()
	block_sprite.centered = false
	block_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	block_sprite.material = ShaderMaterial.new()
	block_sprite.material.shader = BLOCK_SHADER
	add_child(block_sprite)
	shapes = Node2D.new()
	shapes.draw.connect(draw_shapes)
	add_child(shapes)
	cursor = Node2D.new()
	cursor.draw.connect(draw_cursor)
	add_child(cursor)

func _process(_delta: float) -> void:
	cursor.queue_redraw()

func refresh() -> void:
	if world.map_data.is_empty() or block_sprite == null:
		return
	block_sprite.visible = editor.view_blocks.button_pressed
	if block_sprite.visible:
		var size := MAP.grid_size(world.map_data.ground)
		var image := Image.create_from_data(size.x, size.y, false, Image.FORMAT_R8, world.blocks)
		var texture := block_sprite.texture as ImageTexture
		if texture == null or Vector2i(texture.get_size()) != size:
			block_sprite.texture = ImageTexture.create_from_image(image)
		else:
			texture.update(image)
		block_sprite.material.set_shader_parameter("mask", block_sprite.texture)
		block_sprite.material.set_shader_parameter("map_px", world.extent())
		block_sprite.scale = Vector2.ONE * MAP.CELL
	shapes.queue_redraw()

func line_width(px: float) -> float:
	return px / world.camera.zoom.x

func draw_shapes() -> void:
	if world.map_data.is_empty():
		return
	var extent: Vector2 = world.extent()
	if world.editing:
		shapes.draw_rect(Rect2(Vector2.ZERO, extent), Color(1, 1, 1, 0.5), false, line_width(2))
		if editor.view_grid.button_pressed:
			for i in range(1, int(extent.x / 64.0)):
				shapes.draw_line(Vector2(i * 64.0, 0), Vector2(i * 64.0, extent.y), Color(1, 1, 1, 0.28 if i % 2 == 0 else 0.1), line_width(1))
			for i in range(1, int(extent.y / 64.0)):
				shapes.draw_line(Vector2(0, i * 64.0), Vector2(extent.x, i * 64.0), Color(1, 1, 1, 0.28 if i % 2 == 0 else 0.1), line_width(1))
	if editor.view_blocks.button_pressed:
		var rects: Array[Rect2] = []
		for item in world.map_data.props:
			var cfg: Dictionary = world.PROP_CONFIG[item.type]
			if cfg.collision != "none" and item.get("block", true):
				var base: Vector2 = cfg.size * float(item.get("scale", 1.0))
				rects.append(Rect2(Vector2(item.x, item.y) - base * 0.5, base))
		for item in world.map_data.fences:
			if item.get("block", true):
				rects.append(world.fence_rect(item))
		for item in world.map_data.buildings:
			if item.get("block", true):
				var box := BUILDING.footprint(item)
				rects.append(Rect2(box.position + Vector2(item.x, item.y), box.size))
		fill_rects(rects)
		for item in world.map_data.cliffs:
			var tile: TileData = world.cliff_layer.get_cell_tile_data(Vector2i(int(item.x), int(item.y)))
			if tile:
				var points := tile.get_collision_polygon_points(0, 0)
				var middle: Vector2 = MAP.cliff_rect(item).get_center()
				for i in points.size():
					points[i] += middle
				shapes.draw_colored_polygon(points, Color(PROP_TINT, 0.4))
	if not world.editing:
		return
	if editor.view_spawns.button_pressed:
		for item in world.map_data.spawners:
			var at := Vector2(item.x, item.y)
			shapes.draw_circle(at, item.patrolRadius, Color(0.25, 1, 0.5, 0.1))
			shapes.draw_arc(at, item.patrolRadius, 0, TAU, 72, Color(0.4, 1, 0.6, 0.9), line_width(2))
			shapes.draw_circle(at, line_width(7), Color(0.4, 1, 0.6))
	var home := Vector2(world.map_data.playerSpawn.x, world.map_data.playerSpawn.y)
	shapes.draw_circle(home, line_width(9), Color(0.3, 0.75, 1.0))
	shapes.draw_arc(home, line_width(17), 0, TAU, 32, Color(0.3, 0.75, 1.0), line_width(3))
	if not editor.selected.is_empty():
		var item: Dictionary = editor.selected
		var box := Rect2(Vector2(item.x, item.y), Vector2.ZERO).grow(44)
		if editor.selected_group == "props":
			box = editor.prop_rect(item)
		elif editor.selected_group == "buildings":
			box = BUILDING.bounds(item)
			box.position += Vector2(item.x, item.y)
		shapes.draw_rect(box.grow(line_width(4)), Color.WHITE, false, line_width(3))
		var part: Dictionary = editor.selected_part()
		if not part.is_empty():
			var small := BUILDING.part_rect(part)
			small.position += Vector2(item.x, item.y)
			shapes.draw_rect(small.grow(line_width(3)), Color(1, 0.9, 0.4), false, line_width(3))

## One batch for all rectangles; thousands of separate draws would be slow.
func fill_rects(rects: Array[Rect2]) -> void:
	if rects.is_empty():
		return
	var points := PackedVector2Array()
	var indices := PackedInt32Array()
	var lines := PackedVector2Array()
	for rect in rects:
		var n := points.size()
		var corners := [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]
		for i in 4:
			points.append(corners[i])
			lines.append(corners[i])
			lines.append(corners[(i + 1) % 4])
		indices.append_array([n, n + 1, n + 2, n, n + 2, n + 3])
	RenderingServer.canvas_item_add_triangle_array(shapes.get_canvas_item(), indices, points, PackedColorArray([Color(PROP_TINT, 0.4)]))
	shapes.draw_multiline(lines, Color(PROP_TINT, 0.95), -1.0)

func draw_cursor() -> void:
	if not world.editing or editor.tool.is_empty() or get_viewport().gui_get_hovered_control() != null:
		return
	var at := get_global_mouse_position()
	var kind: String = editor.tool.kind
	var tint := Color.WHITE
	if kind == "block":
		tint = [Color.WHITE, Color(1, 0.35, 0.35), Color(0.4, 0.65, 1), Color(0.85, 0.45, 1)][editor.tool.value]
	if editor.uses_rect():
		if editor.stroke != "":
			var box := Rect2(editor.stroke_start, Vector2.ZERO).expand(at)
			cursor.draw_rect(box, Color(tint, 0.18))
			cursor.draw_rect(box, tint, false, line_width(2))
		else:
			cursor.draw_line(at - Vector2(line_width(12), 0), at + Vector2(line_width(12), 0), tint, line_width(2))
			cursor.draw_line(at - Vector2(0, line_width(12)), at + Vector2(0, line_width(12)), tint, line_width(2))
		return
	match kind:
		"terrain", "repair", "block", "erase":
			cursor.draw_arc(at, editor.brush_radius(), 0, TAU, 48, Color(0, 0, 0, 0.6), line_width(4))
			cursor.draw_arc(at, editor.brush_radius(), 0, TAU, 48, tint, line_width(2))
		"fence":
			var node := (at / MAP.FENCE_STEP).round() * MAP.FENCE_STEP
			cursor.draw_circle(node, line_width(7), Color(1, 0.9, 0.5))
		"cliff":
			var cell := (at / MAP.TILE_SIZE).floor() * MAP.TILE_SIZE
			cursor.draw_rect(Rect2(cell, Vector2.ONE * MAP.TILE_SIZE), Color(1, 0.9, 0.5), false, line_width(2))
		"prop":
			var cfg: Dictionary = world.PROP_CONFIG[editor.tool.id]
			var size: Vector2 = cfg.texture.get_size()
			cursor.draw_texture(cfg.texture, snapped_point(at) - Vector2(size.x * 0.5, size.y * cfg.anchor_y), Color(1, 1, 1, 0.6))
			if cfg.get("hangs", false):
				var host: Dictionary = editor.host_at(snapped_point(at))
				if not host.is_empty():
					cursor.draw_arc(snapped_point(at) - Vector2(0, size.y * 0.4), maxf(size.x, size.y) * 0.75, 0, TAU, 32, Color(0.6, 1.0, 0.5), line_width(2))
		"decal":
			var texture: Texture2D = world.DECAL_TEXTURES[editor.tool.id]
			cursor.draw_texture(texture, snapped_point(at) - texture.get_size() * 0.5, Color(1, 1, 1, 0.55))
		"building":
			var box := BUILDING.bounds(BUILDING.DEFAULTS)
			cursor.draw_rect(Rect2(box.position + snapped_point(at), box.size), Color(1, 0.9, 0.5), false, line_width(2))
		"spawner":
			cursor.draw_arc(snapped_point(at), 200.0, 0, TAU, 64, Color(0.4, 1, 0.6), line_width(2))
		"player":
			cursor.draw_arc(at, line_width(17), 0, TAU, 32, Color(0.3, 0.75, 1.0), line_width(3))

func snapped_point(at: Vector2) -> Vector2:
	return at.snapped(Vector2.ONE * 64.0) if editor.snap.button_pressed else at
