extends SceneTree
## A reproducible 1x game scene. Does not save or change any map document.
const MAP = preload("res://scripts/map_data.gd")
const BUILDING = preload("res://scripts/building.gd")
var world: Node2D
var out := "C:/Users/User/rpg-stage/map-editor/"

func _initialize() -> void:
	call_deferred("run")

func prop(id: String, kind: String, x: float, y: float) -> Dictionary:
	return {"id": id, "type": kind, "x": x, "y": y}

func run() -> void:
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	root.content_scale_size = Vector2i(1920, 1080)
	world = load("res://scenes/World.tscn").instantiate()
	root.add_child(world)
	var data := MAP.blank(16, 10, MAP.Terrain.GRASS)
	data.playerSpawn = {"x": 960.0, "y": 540.0}
	var cells := MAP.filled_grid(data.ground, MAP.Terrain.GRASS)
	var size := MAP.grid_size(data.ground)
	for y in size.y:
		for x in size.x:
			var px := float(x * MAP.CELL)
			var py := float(y * MAP.CELL)
			var road := 455.0 + sin(px * 0.004) * 49.0
			var shore := 765.0 + cos(px * 0.006) * 42.0
			if absf(py - road) < 68.0:
				cells[y * size.x + x] = MAP.Terrain.DIRT
			if py > shore:
				cells[y * size.x + x] = MAP.Terrain.SAND
			if py > shore + 138.0:
				cells[y * size.x + x] = MAP.Terrain.WATER
	data.terrain = MAP.encode_grid(cells)
	data.props = [prop("trial_tree", "tree", 720, 460), prop("trial_edge_tree", "tree", 1790, 550),
		prop("trial_bush", "bush", 1055, 640), prop("trial_mushroom", "mushroom", 1230, 640),
		prop("trial_rock", "rock", 860, 700), prop("trial_pebbles", "pebble_cluster", 520, 630),
		prop("trial_flower", "flower", 565, 410), prop("trial_log", "driftwood", 1150, 770),
		prop("trial_shell", "shell", 420, 810), prop("trial_shell2", "shell", 1500, 790),
		prop("trial_star", "starfish", 640, 825), prop("trial_ground", "fruit_apple", 640, 466)]
	# Keep the earlier trial's fruit positions. No `on` field: runtime discovers host.
	for spec in [["light", 700, 194], ["pair", 735, 220], ["left", 655, 251],
		["shade", 773, 255], ["middle", 721, 286], ["low", 677, 305],
		["edge", 638, 326], ["dark", 805, 305], ["bush", 1055, 597],
		["edge2", 1756, 353], ["overlap", 1740, 448]]:
		data.props.append(prop("trial_" + spec[0], "fruit_apple", spec[1], spec[2]))
	for x in range(1, 8):
		data.fences.append({"x": x, "y": 10, "dir": "h"})
	for y in range(10, 13):
		data.fences.append({"x": 7, "y": y, "dir": "v"})
	var left := BUILDING.make("cabin", "trial_cabin", Vector2(340, 380))
	left.width = 400.0
	left.wallHeight = 136.0
	left.roofHeight = 126.0
	left.parts = left.parts.filter(func(p): return p.type != "chimney")
	var right := BUILDING.make("cabin", "trial_wide", Vector2(1350, 340))
	right.width = 640.0
	right.roofColor = "4f8f8c"
	right.parts = right.parts.filter(func(p): return p.type != "chimney")
	data.buildings = [left, right]
	world.rebuild(data)
	# The supplied screenshot is an art trial with painted cabin pieces. Reuse
	# those same existing sheets here, without touching the production building kit.
	for nodes in world.building_nodes.values():
		nodes[0].hide()
	trial_house(Vector2(340, 380), false)
	trial_house(Vector2(1350, 340), true)
	for pair in [["trial_shell", "shell"], ["trial_shell2", "shell"], ["trial_star", "starfish"], ["trial_log", "driftwood"]]:
		var sprite: Sprite2D = world.prop_nodes[pair[0]][0].get_node("Sprite2D")
		sprite.texture = trial_texture(pair[1])
		sprite.offset.y = -sprite.texture.get_height() * 0.35
	world.get_node("HUD").hide()
	world.camera.zoom = Vector2.ONE
	world.player.set_physics_process(false)
	await frames(5)
	for item in world.map_data.props:
		if item.type == "fruit_apple":
			var node: Sprite2D = world.prop_nodes[item.id][0].get_node("Sprite2D")
			print("FRUIT ", item.id, " ", node.texture.resource_path, " host=", world.find_host(item).get("id", "ground"))
	await shot("sol-full.png")
	# Two actual renderer captures prove Y sorting, not just node ordering.
	world.player.position = Vector2(1740, 549)
	await shot("sol-player-behind.png")
	world.player.position.y = 551
	await shot("sol-player-front.png")
	quit()

func trial_texture(name_: String) -> Texture2D:
	return ImageTexture.create_from_image(Image.load_from_file("res://art/source/apple/trial/" + name_ + ".png"))

func trial_piece(parent: Node2D, name_: String, at: Vector2, size: Vector2) -> void:
	var sprite := Sprite2D.new()
	sprite.texture = trial_texture(name_)
	sprite.position = at
	sprite.scale = size / sprite.texture.get_size()
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	parent.add_child(sprite)

func trial_house(at: Vector2, wide: bool) -> void:
	var house := Node2D.new()
	house.position = at
	world.entities.add_child(house)
	var width := 640.0 if wide else 426.0
	trial_piece(house, "wall", Vector2(0, -71), Vector2(width, 142))
	trial_piece(house, "roof_blue" if wide else "roof", Vector2(0, -194), Vector2(width + 16, 142))
	trial_piece(house, "door", Vector2(0, -57), Vector2(88, 106))
	for x in ([-245, -147, 147, 245] if wide else [-100, 100]):
		trial_piece(house, "window", Vector2(x, -63), Vector2(70, 70))

func frames(n: int) -> void:
	for i in n:
		await process_frame

func shot(name_: String) -> void:
	# Freeze camera for the overlap checks, keeping exactly the same 1x view.
	world.camera.position = Vector2(960, 540)
	world.set_process(false)
	await frames(3)
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	image.save_png(out + name_)
	print("CAPTURE ", name_, " ", image.get_size())
