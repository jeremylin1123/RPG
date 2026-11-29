extends Node2D

const MAP = preload("res://scripts/map_data.gd")
const PROP = preload("res://scenes/Prop.tscn")
const SPAWNER = preload("res://scripts/spawner.gd")
var map_data: Dictionary = {}
var editing := false
var editor_module: CanvasLayer
@onready var ground: TileMapLayer = $GroundLayer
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
	var atlas := TileSetAtlasSource.new()
	atlas.texture = preload("res://assets/ground.svg")
	atlas.texture_region_size = Vector2i(128, 128)
	atlas.create_tile(Vector2i.ZERO)
	tiles.add_source(atlas, 0)
	ground.tile_set = tiles

func rebuild(data: Dictionary) -> void:
	map_data = data.duplicate(true)
	for node in entities.get_children():
		if node != player:
			entities.remove_child(node)
			node.queue_free()
	for container in [$Spawners, $Collisions, $Bounds]:
		for node in container.get_children():
			container.remove_child(node)
			node.queue_free()
	ground.clear()
	for y in range(int(data.ground.height)):
		for x in range(int(data.ground.width)):
			ground.set_cell(Vector2i(x, y), 0, Vector2i.ZERO)
	for item in data.props:
		var prop = PROP.instantiate()
		prop.position = Vector2(item.x, item.y)
		prop.name = str(item.id)
		var size := Vector2(160, 220) if item.type == "tree" else Vector2(128, 80)
		prop.get_node("Sprite2D").texture = load("res://assets/" + item.type + ".svg")
		prop.get_node("Sprite2D").offset = size * Vector2(0.0, -0.4)
		var shape := RectangleShape2D.new()
		shape.size = Vector2(66, 24) if item.type == "tree" else Vector2(100, 24)
		prop.get_node("CollisionShape2D").shape = shape
		entities.add_child(prop)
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
