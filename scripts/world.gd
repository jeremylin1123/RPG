extends Node2D

const MAP = preload("res://scripts/map_data.gd")
const PROP = preload("res://scenes/Prop.tscn")
const SPAWNER = preload("res://scripts/spawner.gd")
const SHADOW_TEX = preload("res://assets/meadow/shadow_soft.png")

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
}

var map_data: Dictionary = {}
var editing := false
var editor_module: CanvasLayer
@onready var ground: TileMapLayer = $GroundLayer
@onready var decals_layer: Node2D = $GroundDecalsLayer
@onready var cliff_layer: TileMapLayer = $CliffLayer
@onready var shadows_layer: Node2D = $ShadowsLayer
@onready var entities: Node2D = $EntitiesLayer
@onready var player: CharacterBody2D = $EntitiesLayer/Player

func _ready() -> void:
	build_tileset()
	var result := MAP.read("res://data/maps/meadow.json")
	if result.has("error"):
		push_error(result.error)
		return
	rebuild(result.data)
	if editor_allowed():
		# Dynamic path prevents a production dependency on the excluded module.
		var path := "res://" + "editor_tools/level_editor.gd"
		if ResourceLoader.exists(path):
			editor_module = CanvasLayer.new()
			editor_module.set_script(load(path))
			editor_module.world = self
			add_child(editor_module)

func editor_allowed() -> bool:
	return (OS.has_feature("editor") or OS.has_feature("level_editor")) and OS.get_environment("ENABLE_LEVEL_EDITOR").to_lower() == "true"

func _unhandled_key_input(event: InputEvent) -> void:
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

func rebuild(data: Dictionary) -> void:
	map_data = data.duplicate(true)
	for node in entities.get_children():
		if node != player:
			entities.remove_child(node)
			node.queue_free()
	for container in [decals_layer, shadows_layer, $Spawners, $Collisions, $Bounds]:
		for node in container.get_children():
			container.remove_child(node)
			node.queue_free()
	ground.clear()
	cliff_layer.clear()

	var tile_overrides := {}
	if data.ground.has("tiles"):
		for cell in data.ground.tiles:
			tile_overrides[Vector2i(int(cell.x), int(cell.y))] = int(cell.tile)

	for y in range(int(data.ground.height)):
		for x in range(int(data.ground.width)):
			var coord := Vector2i(x, y)
			var source_id: int = tile_overrides.get(coord, _default_grass_variant(x, y))
			ground.set_cell(coord, source_id, Vector2i.ZERO)

	for item in data.get("decals", []):
		var decal := Sprite2D.new()
		decal.name = str(item.id)
		decal.texture = DECAL_TEXTURES[item.type]
		decal.position = Vector2(item.x, item.y)
		decal.rotation = deg_to_rad(float(item.get("rotation", 0.0)))
		var sc := float(item.get("scale", 1.0))
		decal.scale = Vector2(sc, sc)
		decals_layer.add_child(decal)

	for item in data.get("cliffs", []):
		var source_id := MAP.CLIFF_TYPES.find(item.type)
		if source_id >= 0:
			cliff_layer.set_cell(Vector2i(int(item.x), int(item.y)), source_id, Vector2i.ZERO)

	for item in data.props:
		var prop: StaticBody2D = PROP.instantiate()
		prop.position = Vector2(item.x, item.y)
		prop.name = str(item.id)
		var cfg: Dictionary = PROP_CONFIG[item.type]
		var tex: Texture2D = cfg.texture
		var sprite: Sprite2D = prop.get_node("Sprite2D")
		sprite.texture = tex
		var anchor_y: float = cfg.anchor_y
		sprite.offset = Vector2(0.0, -float(tex.get_height()) * (anchor_y - 0.5))

		var collider: CollisionShape2D = prop.get_node("CollisionShape2D")
		var col_kind: String = cfg.collision
		if col_kind == "none":
			collider.disabled = true
			collider.shape = null
			prop.collision_layer = 0
			prop.collision_mask = 0
		elif col_kind == "capsule":
			var cap := CapsuleShape2D.new()
			var sz: Vector2 = cfg.size
			cap.radius = sz.y * 0.5
			cap.height = sz.x
			collider.shape = cap
			collider.rotation = PI * 0.5
		else:
			var rect_shape := RectangleShape2D.new()
			rect_shape.size = cfg.size
			collider.shape = rect_shape

		entities.add_child(prop)

		# Separate soft shadow on ShadowsLayer (does NOT participate in Y-sort!)
		var shadow := Sprite2D.new()
		shadow.name = str(item.id) + "_shadow"
		shadow.texture = SHADOW_TEX
		shadow.position = Vector2(item.x, item.y) + cfg.shadow_offset
		shadow.scale = cfg.shadow_scale
		shadow.modulate = Color(1.0, 1.0, 1.0, cfg.shadow_alpha)
		shadows_layer.add_child(shadow)

	for item in data.collisions:
		var rect := MAP.collision_rect(item)
		add_block(rect)

	# Invisible map perimeter, separate from authored collision count.
	var extent := Vector2(data.ground.width, data.ground.height) * 128.0
	$Camera2D.limit_left = 0
	$Camera2D.limit_top = 0
	$Camera2D.limit_right = int(extent.x)
	$Camera2D.limit_bottom = int(extent.y)
	for rect in [Rect2(-32, -32, extent.x + 64, 32), Rect2(-32, extent.y, extent.x + 64, 32), Rect2(-32, 0, 32, extent.y), Rect2(extent.x, 0, 32, extent.y)]:
		add_block(rect, $Bounds)

	player.position = Vector2(data.playerSpawn.x, data.playerSpawn.y)
	for item in data.spawners:
		var spawner := Node2D.new()
		spawner.set_script(SPAWNER)
		$Spawners.add_child(spawner)
		spawner.configure(item, entities)
	set_editing(editing)
	player.reset_combat()

func _process(_delta: float) -> void:
	$Camera2D.position = player.position

func add_block(rect: Rect2, container: Node = null) -> void:
	if container == null:
		container = $Collisions
	var body := StaticBody2D.new()
	body.position = rect.get_center()
	var collider := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	collider.shape = shape
	body.add_child(collider)
	container.add_child(body)

func set_editing(active: bool) -> void:
	editing = active
	player.controls_enabled = not active
	for node in $Spawners.get_children():
		node.frozen = active
	# Corpses have already left the spawner's live population.
	for node in entities.get_children():
		if node.get_script() == load("res://scripts/monster.gd"):
			node.frozen = active

func retry_combat() -> void:
	if editing or not player.dead or not player.death_finished:
		return
	# Retain the player's trial settings, including the stun slider value.
	rebuild(map_data)
