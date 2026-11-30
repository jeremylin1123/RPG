extends Node2D

const MAP = preload("res://scripts/map_data.gd")
const PROP = preload("res://scenes/Prop.tscn")
const SPAWNER = preload("res://scripts/spawner.gd")
const BUILDING = preload("res://scripts/building.gd")
const BATTLE = preload("res://scripts/turn_battle.gd")
const SHADOW_TEX = preload("res://assets/meadow/shadow_soft.png")

const FENCE_SHADOW_H = preload("res://assets/shadow/fence_h.png")
const FENCE_SHADOW_V = preload("res://assets/shadow/fence_v.png")
const HANGING_SHADER = preload("res://shaders/hanging.gdshader")
const PROP_EDGE_SHADER = preload("res://shaders/prop_edges.gdshader")
const BUSH_FRINGE = preload("res://scripts/bush_fringe.gd")
const APPLE_CLUSTERS := [
	preload("res://assets/decor/apple/single_light.png"),
	preload("res://assets/decor/apple/double_light.png"),
	preload("res://assets/decor/apple/triple_light.png"),
	preload("res://assets/decor/apple/single_shade.png"),
	preload("res://assets/decor/apple/double_shade.png"),
	preload("res://assets/decor/apple/triple_shade.png"),
]
const TERRAIN_SHADER = preload("res://shaders/terrain.gdshader")
const DIRT_TEX = preload("res://assets/meadow/terrain_dirt.png")
const NOISE_TEX = preload("res://assets/meadow/terrain_noise.png")
const FENCE_POST = preload("res://assets/meadow/fence_post.png")
const FENCE_PICKET = preload("res://assets/meadow/fence_picket.png")
const FENCE_PICKET_SIDE = preload("res://assets/meadow/fence_picket_side.png")
const FENCE_RAIL_H = preload("res://assets/meadow/fence_rail_h.png")
const FENCE_RAIL_V = preload("res://assets/meadow/fence_rail_v.png")
const MAP_DIR := "res://data/maps/"
const START_MAP_FILE := "res://data/start_map.json"
# Physics layer bits for each MAP.Block kind. Bits 2 and 4 are monster and player bodies.
const BLOCK_LAYERS := {MAP.Block.ALL: 1, MAP.Block.PLAYER: 8, MAP.Block.MONSTER: 16}

const GRASS_TEXTURES := [
	preload("res://assets/meadow/grass_0.png"),
	preload("res://assets/meadow/grass_1.png"),
	preload("res://assets/meadow/grass_2.png"),
	preload("res://assets/meadow/grass_3.png"),
]

const CLIFF_TEXTURES := {
	"cliff_left": preload("res://assets/meadow/cliff_left.png"),
	"cliff_mid": preload("res://assets/meadow/cliff_mid.png"),
	"cliff_right": preload("res://assets/meadow/cliff_right.png"),
}

const DECAL_TEXTURES := {
	"dirt_patch_large": preload("res://assets/meadow/dirt_patch_large.png"),
	"dirt_patch_small": preload("res://assets/meadow/dirt_patch_small.png"),
	"dirt_path_straight": preload("res://assets/meadow/dirt_path_straight.png"),
	"dirt_path_curve": preload("res://assets/meadow/dirt_path_curve.png"),
}

const PROP_CONFIG := {
	"tree": {
		"texture": preload("res://assets/meadow/tree_a.png"),
		"anchor_y": 0.89,
		"collision": "capsule",
		"size": Vector2(72, 36),
		"shadow_scale": Vector2(1.85, 1.35),
		"shadow_offset": Vector2(14, 4),
		"shadow_alpha": 0.85,
	},
	"tree_b": {
		"texture": preload("res://assets/meadow/tree_b.png"),
		"anchor_y": 0.89,
		"collision": "capsule",
		"size": Vector2(72, 36),
		"shadow_scale": Vector2(1.90, 1.35),
		"shadow_offset": Vector2(14, 4),
		"shadow_alpha": 0.85,
	},
	"fence": {
		"texture": preload("res://assets/meadow/fence.png"),
		"anchor_y": 0.86,
		"collision": "rect",
		"size": Vector2(128, 24),
		"shadow_scale": Vector2(1.02, 0.34),
		"shadow_offset": Vector2(4, 4),
		"shadow_alpha": 0.68,
	},
	"fence_end": {
		"texture": preload("res://assets/meadow/fence_end.png"),
		"anchor_y": 0.86,
		"collision": "rect",
		"size": Vector2(128, 24),
		"shadow_scale": Vector2(1.02, 0.34),
		"shadow_offset": Vector2(4, 4),
		"shadow_alpha": 0.68,
	},
	"rock": {
		"texture": preload("res://assets/meadow/rock.png"),
		"anchor_y": 0.85,
		"collision": "capsule",
		"size": Vector2(104, 42),
		"shadow_scale": Vector2(1.18, 0.72),
		"shadow_offset": Vector2(8, 4),
		"shadow_alpha": 0.78,
	},
	"rock_b": {
		"texture": preload("res://assets/meadow/rock_b.png"),
		"anchor_y": 0.85,
		"collision": "capsule",
		"size": Vector2(92, 36),
		"shadow_scale": Vector2(1.02, 0.64),
		"shadow_offset": Vector2(7, 3),
		"shadow_alpha": 0.75,
	},
	"bush": {
		"texture": preload("res://assets/meadow/bush.png"),
		"anchor_y": 0.85,
		"collision": "capsule",
		"size": Vector2(116, 42),
		"shadow_scale": Vector2(1.45, 0.90),
		"shadow_offset": Vector2(10, 4),
		"shadow_alpha": 0.78,
	},
	"flower": {
		"texture": preload("res://assets/meadow/flower_cluster.png"),
		"anchor_y": 0.85,
		"collision": "none",
		"size": Vector2.ZERO,
		"shadow_scale": Vector2(0.72, 0.40),
		"shadow_offset": Vector2(3, 2),
		"shadow_alpha": 0.40,
	},
	"mushroom": {
		"texture": preload("res://assets/meadow/mushroom_cluster.png"),
		"anchor_y": 0.86,
		"collision": "none",
		"size": Vector2.ZERO,
		"shadow_scale": Vector2(0.62, 0.36),
		"shadow_offset": Vector2(3, 2),
		"shadow_alpha": 0.48,
	},
	"pebble_a": {"texture": preload("res://assets/decor/pebble_a.png"), "anchor_y": 0.84, "collision": "none", "size": Vector2.ZERO, "shadow_scale": Vector2(0.42, 0.28), "shadow_offset": Vector2(3, 1), "shadow_alpha": 0.6},
	"pebble_b": {"texture": preload("res://assets/decor/pebble_b.png"), "anchor_y": 0.84, "collision": "none", "size": Vector2.ZERO, "shadow_scale": Vector2(0.34, 0.22), "shadow_offset": Vector2(2, 1), "shadow_alpha": 0.6},
	"pebble_cluster": {"texture": preload("res://assets/decor/pebble_cluster.png"), "anchor_y": 0.82, "collision": "none", "size": Vector2.ZERO, "shadow_scale": Vector2(0.86, 0.40), "shadow_offset": Vector2(4, 1), "shadow_alpha": 0.55},
	"shell": {"texture": preload("res://assets/decor/shell.png"), "anchor_y": 0.86, "collision": "none", "size": Vector2.ZERO, "shadow_scale": Vector2(0.32, 0.20), "shadow_offset": Vector2(2, 1), "shadow_alpha": 0.5},
	"conch": {"texture": preload("res://assets/decor/conch.png"), "anchor_y": 0.86, "collision": "none", "size": Vector2.ZERO, "shadow_scale": Vector2(0.40, 0.22), "shadow_offset": Vector2(2, 1), "shadow_alpha": 0.5},
	"starfish": {"texture": preload("res://assets/decor/starfish.png"), "anchor_y": 0.8, "collision": "none", "size": Vector2.ZERO, "shadow_scale": Vector2(0.36, 0.20), "shadow_offset": Vector2(1, 0), "shadow_alpha": 0.4},
	"coral_red": {"texture": preload("res://assets/decor/coral_red.png"), "anchor_y": 0.95, "collision": "none", "size": Vector2.ZERO, "shadow_scale": Vector2(0.50, 0.26), "shadow_offset": Vector2(3, 0), "shadow_alpha": 0.5},
	"coral_pink": {"texture": preload("res://assets/decor/coral_pink.png"), "anchor_y": 0.95, "collision": "none", "size": Vector2.ZERO, "shadow_scale": Vector2(0.44, 0.24), "shadow_offset": Vector2(3, 0), "shadow_alpha": 0.5},
	"seaweed": {"texture": preload("res://assets/decor/seaweed.png"), "anchor_y": 0.95, "collision": "none", "size": Vector2.ZERO, "shadow_scale": Vector2(0.46, 0.22), "shadow_offset": Vector2(2, 0), "shadow_alpha": 0.45},
	"driftwood": {"texture": preload("res://assets/decor/driftwood.png"), "anchor_y": 0.8, "collision": "capsule", "size": Vector2(96, 22), "shadow_scale": Vector2(0.92, 0.34), "shadow_offset": Vector2(4, 2), "shadow_alpha": 0.6},
	"reef_a": {"texture": preload("res://assets/decor/reef_a.png"), "anchor_y": 0.78, "collision": "capsule", "size": Vector2(118, 44), "shadow_scale": Vector2(1.2, 0.5), "shadow_offset": Vector2(4, 2), "shadow_alpha": 0.35},
	"reef_b": {"texture": preload("res://assets/decor/reef_b.png"), "anchor_y": 0.78, "collision": "capsule", "size": Vector2(104, 40), "shadow_scale": Vector2(1.0, 0.45), "shadow_offset": Vector2(4, 2), "shadow_alpha": 0.35},
	"fruit_apple": {"texture": preload("res://assets/decor/fruit_apple.png"), "anchor_y": 0.9, "collision": "none", "size": Vector2.ZERO, "shadow_scale": Vector2(0.26, 0.18), "shadow_offset": Vector2(2, 0), "shadow_alpha": 0.55, "hangs": true},
	"fruit_green_apple": {"texture": preload("res://assets/decor/fruit_green_apple.png"), "anchor_y": 0.9, "collision": "none", "size": Vector2.ZERO, "shadow_scale": Vector2(0.26, 0.18), "shadow_offset": Vector2(2, 0), "shadow_alpha": 0.55, "hangs": true},
	"fruit_orange": {"texture": preload("res://assets/decor/fruit_orange.png"), "anchor_y": 0.9, "collision": "none", "size": Vector2.ZERO, "shadow_scale": Vector2(0.26, 0.18), "shadow_offset": Vector2(2, 0), "shadow_alpha": 0.55, "hangs": true},
	"fruit_lemon": {"texture": preload("res://assets/decor/fruit_lemon.png"), "anchor_y": 0.9, "collision": "none", "size": Vector2.ZERO, "shadow_scale": Vector2(0.26, 0.18), "shadow_offset": Vector2(2, 0), "shadow_alpha": 0.55, "hangs": true},
	"fruit_grape": {"texture": preload("res://assets/decor/fruit_grape.png"), "anchor_y": 0.94, "collision": "none", "size": Vector2.ZERO, "shadow_scale": Vector2(0.28, 0.18), "shadow_offset": Vector2(2, 0), "shadow_alpha": 0.5, "hangs": true},
	"fruit_banana": {"texture": preload("res://assets/decor/fruit_banana.png"), "anchor_y": 0.92, "collision": "none", "size": Vector2.ZERO, "shadow_scale": Vector2(0.30, 0.18), "shadow_offset": Vector2(2, 0), "shadow_alpha": 0.5, "hangs": true},
}

var map_data: Dictionary = {}
# Live painted grids, one byte per 16 px cell. map_data holds everything else.
var terrain := PackedByteArray()
var blocks := PackedByteArray()
var map_path := ""
var prop_nodes := {}
var foliage_images := {}
var building_nodes := {}
var terrain_texture: ImageTexture
var editing := false
var editor_module: CanvasLayer
var battle: CanvasLayer
var battle_active := false
var encounter_grace := 1.5
var encounter_monsters: Array[Node] = []
@onready var ground: TileMapLayer = $GroundLayer
@onready var decals_layer: Node2D = $GroundDecalsLayer
@onready var terrain_sprite: Sprite2D = $TerrainLayer
@onready var cliff_layer: TileMapLayer = $CliffLayer
@onready var shadows_layer: Node2D = $ShadowsLayer
@onready var entities: Node2D = $EntitiesLayer
@onready var fences: Node2D = $EntitiesLayer/Fences
@onready var fence_shadows: Node2D = $FenceShadows
@onready var camera: Camera2D = $Camera2D
@onready var player: CharacterBody2D = $EntitiesLayer/Player

func _ready() -> void:
	player.turn_based = true
	player.max_health = 30
	build_tileset()
	var material := ShaderMaterial.new()
	material.shader = TERRAIN_SHADER
	material.set_shader_parameter("dirt_tex", DIRT_TEX)
	material.set_shader_parameter("noise_tex", NOISE_TEX)
	terrain_sprite.material = material
	var error := load_map(start_map_path())
	if not error.is_empty():
		push_error(error)
		return
	if editor_allowed():
		# Dynamic path prevents a production dependency on the excluded module.
		var path := "res://" + "editor_tools/level_editor.gd"
		if ResourceLoader.exists(path):
			editor_module = CanvasLayer.new()
			editor_module.set_script(load(path))
			editor_module.world = self
			add_child(editor_module)
	battle = BATTLE.new()
	add_child(battle)
	battle.finished.connect(finish_encounter)

func start_map_path() -> String:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(START_MAP_FILE)) if FileAccess.file_exists(START_MAP_FILE) else null
	if parsed is Dictionary and parsed.get("map") is String and FileAccess.file_exists(MAP_DIR + parsed.map + ".json"):
		return MAP_DIR + parsed.map + ".json"
	return MAP_DIR + "meadow.json"

## Loads and shows a map; returns an error message, or "" on success.
func load_map(path: String) -> String:
	var result := MAP.read(path)
	if result.has("error"):
		return result.error
	map_path = path
	rebuild(result.data)
	return ""

## Full map document, with the live grids written back in.
func export_data() -> Dictionary:
	var data := map_data.duplicate(true)
	data["terrain"] = MAP.encode_grid(terrain)
	data["blocks"] = MAP.encode_grid(blocks)
	return data

func editor_allowed() -> bool:
	return (OS.has_feature("editor") or OS.has_feature("level_editor")) and OS.get_environment("ENABLE_LEVEL_EDITOR").to_lower() == "true"

func _unhandled_key_input(event: InputEvent) -> void:
	if battle_active:
		return
	if event.is_action_pressed("toggle_editor") and not event.is_echo() and is_instance_valid(editor_module):
		editor_module.toggle()
		get_viewport().set_input_as_handled()

func build_tileset() -> void:
	var tiles := TileSet.new()
	tiles.tile_size = Vector2i(128, 128)
	for idx in range(GRASS_TEXTURES.size()):
		var atlas := TileSetAtlasSource.new()
		atlas.texture = GRASS_TEXTURES[idx]
		atlas.texture_region_size = Vector2i(128, 128)
		atlas.create_tile(Vector2i.ZERO)
		tiles.add_source(atlas, idx)
	ground.tile_set = tiles

	var cliff_tiles := TileSet.new()
	cliff_tiles.tile_size = Vector2i(128, 128)
	cliff_tiles.add_physics_layer()
	var cliff_polygons := {
		"cliff_left": PackedVector2Array([Vector2(-32, -16), Vector2(64, -16), Vector2(64, 42), Vector2(-18, 42)]),
		"cliff_mid": PackedVector2Array([Vector2(-64, -16), Vector2(64, -16), Vector2(64, 42), Vector2(-64, 42)]),
		"cliff_right": PackedVector2Array([Vector2(-64, -16), Vector2(32, -16), Vector2(18, 42), Vector2(-64, 42)]),
	}
	for idx in range(MAP.CLIFF_TYPES.size()):
		var key: String = MAP.CLIFF_TYPES[idx]
		var atlas := TileSetAtlasSource.new()
		atlas.texture = CLIFF_TEXTURES[key]
		atlas.texture_region_size = Vector2i(128, 128)
		cliff_tiles.add_source(atlas, idx)
		atlas.create_tile(Vector2i.ZERO)
		var tile_data := atlas.get_tile_data(Vector2i.ZERO, 0)
		tile_data.set_collision_polygons_count(0, 1)
		tile_data.set_collision_polygon_points(0, 0, cliff_polygons[key])
	cliff_layer.tile_set = cliff_tiles

func _default_grass_variant(x: int, y: int) -> int:
	# Deterministic pleasant meadow variation across 4 seamless tiles
	var h := int(abs((x * 73856093) ^ (y * 19349663) ^ ((x + y) * 83492791))) % 100
	if h < 52:
		return 0
	elif h < 74:
		return 1
	elif h < 86:
		return 2
	return 3

func rebuild(data: Dictionary, keep_player := false) -> void:
	data = data.duplicate(true)
	MAP.upgrade(data)
	terrain = MAP.decode_grid(data.terrain, data.ground, MAP.Terrain.WATER)
	blocks = MAP.decode_grid(data.blocks, data.ground, MAP.Block.MONSTER)
	map_data = data
	for id in prop_nodes.keys():
		remove_prop(id)
	build_ground()
	build_decals()
	build_cliffs()
	for id in building_nodes.keys():
		remove_building(id)
	for item in map_data.props:
		add_prop(item)
	for item in map_data.buildings:
		add_building(item)
	build_fences()
	build_blocks()
	build_water()
	build_bounds()
	if not keep_player:
		player.position = Vector2(map_data.playerSpawn.x, map_data.playerSpawn.y)
	build_spawners()
	set_editing(editing)
	player.reset_combat()

func extent() -> Vector2:
	return Vector2(map_data.ground.width, map_data.ground.height) * MAP.TILE_SIZE

func clear_children(container: Node) -> void:
	for node in container.get_children():
		container.remove_child(node)
		node.queue_free()

func build_ground() -> void:
	ground.clear()
	var tile_overrides := {}
	for cell in map_data.ground.get("tiles", []):
		tile_overrides[Vector2i(int(cell.x), int(cell.y))] = int(cell.tile)
	for y in range(int(map_data.ground.height)):
		for x in range(int(map_data.ground.width)):
			var coord := Vector2i(x, y)
			ground.set_cell(coord, tile_overrides.get(coord, _default_grass_variant(x, y)), Vector2i.ZERO)
	if terrain_sprite.texture == null:
		var image := Image.create(1, 1, false, Image.FORMAT_RGBA8)
		image.fill(Color.WHITE)
		terrain_sprite.texture = ImageTexture.create_from_image(image)
	terrain_sprite.scale = extent()
	terrain_sprite.material.set_shader_parameter("map_px", extent())
	terrain_texture = null
	refresh_terrain()

## Uploads the painted terrain; cheap enough to call on every brush movement.
func refresh_terrain() -> void:
	var size := MAP.grid_size(map_data.ground)
	var image := Image.create_from_data(size.x, size.y, false, Image.FORMAT_R8, terrain)
	if terrain_texture == null:
		terrain_texture = ImageTexture.create_from_image(image)
		terrain_sprite.material.set_shader_parameter("mask", terrain_texture)
	else:
		terrain_texture.update(image)

func build_decals() -> void:
	clear_children(decals_layer)
	for item in map_data.decals:
		var decal := Sprite2D.new()
		decal.name = str(item.id)
		decal.texture = DECAL_TEXTURES[item.type]
		decal.position = Vector2(item.x, item.y)
		decal.rotation = deg_to_rad(float(item.get("rotation", 0.0)))
		decal.scale = Vector2.ONE * float(item.get("scale", 1.0))
		decals_layer.add_child(decal)

func build_cliffs() -> void:
	cliff_layer.clear()
	for item in map_data.cliffs:
		cliff_layer.set_cell(Vector2i(int(item.x), int(item.y)), MAP.CLIFF_TYPES.find(item.type), Vector2i.ZERO)

func add_prop(item: Dictionary) -> void:
	var prop: StaticBody2D = PROP.instantiate()
	prop.name = str(item.id)
	var cfg: Dictionary = PROP_CONFIG[item.type]
	var tex: Texture2D = cfg.texture
	var size := float(item.get("scale", 1.0))
	var at := Vector2(item.x, item.y)
	var host := find_host(item)
	var apple: bool = item.type == "fruit_apple"
	if apple and not host.is_empty():
		var variant := int(hash(str(item.id))) % 3
		var light := canopy_color(host, at)
		var shaded := light.get_luminance() < 0.40
		tex = APPLE_CLUSTERS[variant + (3 if shaded else 0)]
	var layer: String = item.get("layer", "auto")
	# Something hung on a tree or house sorts just in front of it, so whoever
	# walks in front of the tree still covers the fruit.
	var sort_y: float = float(host.y) + 0.5 if not host.is_empty() else at.y
	prop.position = Vector2(at.x, sort_y)
	prop.z_index = {"auto": 0, "front": 5, "ground": -1}[layer]
	var sprite: Sprite2D = prop.get_node("Sprite2D")
	sprite.texture = tex
	sprite.scale = Vector2.ONE * size
	# Painted lighting stays on the left even if the inspector has flip set.
	sprite.flip_h = item.get("flip", false) if not apple else false
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	sprite.position.y = at.y - sort_y
	sprite.offset = Vector2(0.0, -float(tex.get_height()) * (float(cfg.anchor_y) - 0.5))
	if apple and not host.is_empty():
		# Placement denotes the fruit, not the top of its leaves.
		sprite.offset.y = -tex.get_height() * 0.5 + 4.0
	if item.type in ["mushroom", "bush"]:
		var edge := ShaderMaterial.new()
		edge.shader = PROP_EDGE_SHADER
		edge.set_shader_parameter("bush", item.type == "bush")
		sprite.material = edge
		if item.type == "bush":
			var fringe := Node2D.new()
			fringe.set_script(BUSH_FRINGE)
			sprite.add_child(fringe)

	var collider: CollisionShape2D = prop.get_node("CollisionShape2D")
	if cfg.collision == "none" or not item.get("block", true) or not host.is_empty():
		collider.disabled = true
		collider.shape = null
		prop.collision_layer = 0
		prop.collision_mask = 0
	elif cfg.collision == "capsule":
		var cap := CapsuleShape2D.new()
		var sz: Vector2 = cfg.size * size
		cap.radius = sz.y * 0.5
		cap.height = sz.x
		collider.shape = cap
		collider.rotation = PI * 0.5
	else:
		var rect_shape := RectangleShape2D.new()
		rect_shape.size = cfg.size * size
		collider.shape = rect_shape
	entities.add_child(prop)

	if not host.is_empty():
		nest(sprite, item, host)

	# Baked ground shadow on ShadowsLayer (does NOT participate in Y-sort!). Its foot
	# is the picture's centre, and it never flips: the light does not move.
	var shadow := Sprite2D.new()
	shadow.name = str(item.id) + "_shadow"
	shadow.texture = load("res://assets/shadow/%s.png" % item.type)
	shadow.position = at
	shadow.scale = Vector2.ONE * 2.0 * size
	shadow.visible = host.is_empty() and layer != "front"
	shadows_layer.add_child(shadow)
	prop_nodes[item.id] = [prop, shadow]

## Settles a hanging item among its host's leaves, each one a little different.
func nest(sprite: Sprite2D, item: Dictionary, host: Dictionary) -> void:
	var luck := RandomNumberGenerator.new()
	luck.seed = hash(str(item.id))
	sprite.rotation = deg_to_rad(luck.randf_range(-8.0, 8.0))
	sprite.scale *= luck.randf_range(0.92, 1.05)
	var cfg: Dictionary = PROP_CONFIG.get(host.get("type", ""), {})
	if cfg.is_empty():
		return
	var tex: Texture2D = cfg.texture
	var host_size := tex.get_size() * float(host.get("scale", 1.0))
	var look := ShaderMaterial.new()
	look.shader = HANGING_SHADER
	look.set_shader_parameter("item_tex", sprite.texture)
	look.set_shader_parameter("host", tex)
	look.set_shader_parameter("host_size", host_size)
	look.set_shader_parameter("host_at", Vector2(host.x, host.y) - Vector2(0.5, float(cfg.anchor_y)) * host_size)
	look.set_shader_parameter("host_flip", host.get("flip", false))
	look.set_shader_parameter("cluster", item.type == "fruit_apple")
	look.set_shader_parameter("local_color", canopy_color(host, Vector2(item.x, item.y)))
	sprite.material = look

## Sample opaque foliage, caching CPU images instead of reading the GPU per item.
func canopy_color(host: Dictionary, at: Vector2) -> Color:
	var cfg: Dictionary = PROP_CONFIG.get(host.get("type", ""), {})
	if cfg.is_empty():
		return Color(0.48, 0.48, 0.18)
	var tex: Texture2D = cfg.texture
	if not foliage_images.has(tex.resource_path):
		foliage_images[tex.resource_path] = tex.get_image()
	var image: Image = foliage_images[tex.resource_path]
	var p := (at - Vector2(host.x, host.y)) / float(host.get("scale", 1.0)) + tex.get_size() * Vector2(0.5, float(cfg.anchor_y))
	if host.get("flip", false):
		p.x = image.get_width() - 1.0 - p.x
	var sum := Color(0, 0, 0, 0)
	var weight := 0.0
	for y in range(-6, 7, 3):
		for x in range(-6, 7, 3):
			var q := Vector2i(p) + Vector2i(x, y)
			if Rect2i(Vector2i.ZERO, image.get_size()).has_point(q):
				var c := image.get_pixelv(q)
				if c.a > 0.5:
					sum += c * c.a
					weight += c.a
	return Color(sum.r / weight, sum.g / weight, sum.b / weight) if weight > 0.0 else Color(0.48, 0.48, 0.18)

func foliage_at(host: Dictionary, at: Vector2) -> bool:
	if host.get("type", "") not in ["tree", "tree_b", "bush"]:
		return false
	var cfg: Dictionary = PROP_CONFIG[host.type]
	var tex: Texture2D = cfg.texture
	var p := (at - Vector2(host.x, host.y)) / float(host.get("scale", 1.0)) + tex.get_size() * Vector2(0.5, float(cfg.anchor_y))
	if host.get("flip", false):
		p.x = tex.get_width() - 1.0 - p.x
	if not Rect2(Vector2.ZERO, tex.get_size() * Vector2(1.0, 0.92 if host.type == "bush" else 0.62)).has_point(p):
		return false
	if not foliage_images.has(tex.resource_path):
		foliage_images[tex.resource_path] = tex.get_image()
	return foliage_images[tex.resource_path].get_pixelv(Vector2i(p)).a > 0.35

## The tree or building an item hangs on, or {} when it stands on its own.
func find_host(item: Dictionary) -> Dictionary:
	var id: String = item.get("on", "")
	if not id.is_empty():
		for group in ["props", "buildings"]:
			for other in map_data[group]:
				if other.id == id:
					if item.type != "fruit_apple" or foliage_at(other, Vector2(item.x, item.y)):
						return other
	if item.type == "fruit_apple":
		var best := {}
		for other in map_data.props:
			if foliage_at(other, Vector2(item.x, item.y)) and (best.is_empty() or float(other.y) > float(best.y)):
				best = other
		return best
	return {}

func add_building(item: Dictionary) -> void:
	var node := StaticBody2D.new()
	node.set_script(BUILDING)
	entities.add_child(node)
	node.setup(item)
	var shadow := Sprite2D.new()
	shadow.texture = SHADOW_TEX
	var box := BUILDING.footprint(item)
	shadow.position = Vector2(item.x, item.y) + Vector2(16, -box.size.y * 0.25)
	shadow.scale = Vector2((box.size.x + 90.0) / 128.0, (box.size.y * 0.9 + 40.0) / 64.0)
	shadow.modulate.a = 0.8
	shadows_layer.add_child(shadow)
	building_nodes[item.id] = [node, shadow]

func remove_building(id: String) -> void:
	for node in building_nodes.get(id, []):
		node.get_parent().remove_child(node)
		node.queue_free()
	building_nodes.erase(id)

func remove_prop(id: String) -> void:
	for node in prop_nodes.get(id, []):
		node.get_parent().remove_child(node)
		node.queue_free()
	prop_nodes.erase(id)

## Fence edges join 64 px grid points. Every touched point gets one post, so ends,
## corners and crossings always come out right without choosing a piece.
func build_fences() -> void:
	clear_children(fences)
	clear_children(fence_shadows)
	var body := fresh_body("FenceBody")
	var step := float(MAP.FENCE_STEP)
	var posts := {}
	for item in map_data.fences:
		var node := Vector2i(int(item.x), int(item.y))
		var at := Vector2(node) * step
		var along: bool = item.dir == "h"
		posts[node] = true
		posts[node + (Vector2i.RIGHT if along else Vector2i.DOWN)] = true
		var shadow := Sprite2D.new()
		shadow.texture = FENCE_SHADOW_H if along else FENCE_SHADOW_V
		shadow.scale = Vector2.ONE * 2.0
		shadow.position = at + (Vector2(step * 0.5, 0.0) if along else Vector2(0.0, step * 0.5))
		if along:
			fence_sprite(FENCE_RAIL_H, at + Vector2(step * 0.5, -0.5), 15.5)
			fence_sprite(FENCE_PICKET, at + Vector2(step * 0.5, 0.0))
		else:
			fence_sprite(FENCE_RAIL_V, at + Vector2(0.0, -0.5), -40.5)
			fence_sprite(FENCE_PICKET_SIDE, at + Vector2(0.0, step / 3.0))
			fence_sprite(FENCE_PICKET_SIDE, at + Vector2(0.0, step * 2.0 / 3.0))
		fence_shadows.add_child(shadow)
		if item.get("block", true):
			add_rect(body, fence_rect(item))
	for node in posts:
		fence_sprite(FENCE_POST, Vector2(node) * step)

## Places a sprite whose bottom edge sits `raise` pixels above its sort position.
func fence_sprite(texture: Texture2D, at: Vector2, raise := -4.0) -> void:
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.position = at
	sprite.offset.y = -texture.get_height() * 0.5 - raise
	fences.add_child(sprite)

static func fence_rect(item: Dictionary) -> Rect2:
	var at := Vector2(item.x, item.y) * MAP.FENCE_STEP
	return Rect2(at - Vector2(10, 10), Vector2(84, 20) if item.dir == "h" else Vector2(20, 84))

## Painted blocking, one body per audience (everyone / player / monsters).
func build_blocks() -> void:
	for kind in BLOCK_LAYERS:
		var body := fresh_body("Block%d" % kind, BLOCK_LAYERS[kind])
		for rect in block_rects(kind, blocks):
			add_rect(body, Rect2(Vector2(rect.position) * MAP.CELL, Vector2(rect.size) * MAP.CELL))

## Sea stops everyone unless the map says it can be waded through.
func build_water() -> void:
	var body := fresh_body("Water")
	if not map_data.get("waterBlocks", true):
		return
	for rect in block_rects(MAP.Terrain.WATER, terrain):
		add_rect(body, Rect2(Vector2(rect.position) * MAP.CELL, Vector2(rect.size) * MAP.CELL))

## Covers the cells holding one value with merged row runs.
func block_rects(kind: int, cells: PackedByteArray) -> Array[Rect2i]:
	var done: Array[Rect2i] = []
	if not cells.has(kind):
		return done
	var size := MAP.grid_size(map_data.ground)
	var open := {}
	for y in size.y:
		var row := cells.slice(y * size.x, (y + 1) * size.x)
		var next := {}
		var x := row.find(kind)
		while x >= 0:
			var end := x
			while end < size.x and row[end] == kind:
				end += 1
			var key := Vector2i(x, end)
			var rect: Rect2i = open.get(key, Rect2i(x, y, end - x, 0))
			rect.size.y += 1
			next[key] = rect
			open.erase(key)
			x = row.find(kind, end) if end < size.x else -1
		done.append_array(open.values())
		open = next
	done.append_array(open.values())
	return done

func fresh_body(body_name: String, layer := 1) -> StaticBody2D:
	var old := $Collisions.get_node_or_null(body_name)
	if old:
		$Collisions.remove_child(old)
		old.queue_free()
	var body := StaticBody2D.new()
	body.name = body_name
	body.collision_layer = layer
	body.collision_mask = 0
	$Collisions.add_child(body)
	return body

func add_rect(body: StaticBody2D, rect: Rect2) -> void:
	var collider := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	collider.shape = shape
	collider.position = rect.get_center()
	body.add_child(collider)

func build_bounds() -> void:
	clear_children($Bounds)
	var size := extent()
	for rect in [Rect2(-32, -32, size.x + 64, 32), Rect2(-32, size.y, size.x + 64, 32), Rect2(-32, 0, 32, size.y), Rect2(size.x, 0, 32, size.y)]:
		var body := StaticBody2D.new()
		add_rect(body, rect)
		$Bounds.add_child(body)

func apply_camera_limits() -> void:
	var size := extent()
	camera.limit_left = -1000000 if editing else 0
	camera.limit_top = -1000000 if editing else 0
	camera.limit_right = 1000000 if editing else int(size.x)
	camera.limit_bottom = 1000000 if editing else int(size.y)

func build_spawners() -> void:
	# Includes corpses, which have already left their spawner's list.
	for node in entities.get_children():
		if node.is_in_group("monsters"):
			entities.remove_child(node)
			node.queue_free()
	clear_children($Spawners)
	for item in map_data.spawners:
		var spawner := Node2D.new()
		spawner.set_script(SPAWNER)
		spawner.turn_based = true
		$Spawners.add_child(spawner)
		spawner.configure(item, entities)
		spawner.frozen = editing

func _process(_delta: float) -> void:
	encounter_grace = maxf(0.0, encounter_grace - _delta)
	if not editing:
		camera.position = player.position

func set_editing(active: bool) -> void:
	if battle_active:
		return
	editing = active
	player.controls_enabled = not active
	for node in $Spawners.get_children():
		node.frozen = active
	# Corpses have already left the spawner's live population.
	for node in entities.get_children():
		if node.get_script() == load("res://scripts/monster.gd"):
			node.frozen = active
	$HUD.visible = not active
	if not active:
		camera.zoom = Vector2.ONE
		camera.position = player.position
	apply_camera_limits()

func retry_combat() -> void:
	if editing or not player.dead or not player.death_finished:
		return
	# Retain the player's trial settings, including the stun slider value.
	rebuild(export_data())

func begin_encounter(monster: CharacterBody2D) -> bool:
	if battle_active or editing or encounter_grace > 0.0 or player.dead or not is_instance_valid(battle) or not is_instance_valid(monster) or monster.dead:
		return false
	battle_active = true
	encounter_monsters = [monster]
	for other in get_tree().get_nodes_in_group("monsters"):
		if other != monster and not other.dead and other.home == monster.home and other.position.distance_to(monster.position) < 180.0 and encounter_monsters.size() < 3:
			encounter_monsters.append(other)
	player.velocity = Vector2.ZERO
	player.controls_enabled = false
	$EntitiesLayer.process_mode = Node.PROCESS_MODE_DISABLED
	$Spawners.process_mode = Node.PROCESS_MODE_DISABLED
	if is_instance_valid(editor_module):
		editor_module.process_mode = Node.PROCESS_MODE_DISABLED
	$HUD.hide()
	battle.begin(player, encounter_monsters)
	return true

func finish_encounter(result: String, remaining_health: int) -> void:
	if result == "victory":
		for monster in encounter_monsters:
			if is_instance_valid(monster):
				monster.dead = true
				monster.queue_free()
	encounter_monsters.clear()
	battle_active = false
	encounter_grace = 3.0
	$EntitiesLayer.process_mode = Node.PROCESS_MODE_INHERIT
	$Spawners.process_mode = Node.PROCESS_MODE_INHERIT
	if is_instance_valid(editor_module):
		editor_module.process_mode = Node.PROCESS_MODE_INHERIT
	player.controls_enabled = true
	if result == "defeat":
		rebuild(export_data())
	else:
		player.health = maxi(1, remaining_health)
		player.health_changed.emit(player.health, player.max_health)
		player.update_animation()
	$HUD.show()
